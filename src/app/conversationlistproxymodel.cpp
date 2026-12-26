/*
 * Copyright (C) 2021-2026 Savoir-faire Linux Inc.
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

#include "conversationlistproxymodel.h"
#include <configurationmanager_interface.h>

#include "uri.h"
#include <api/account.h>

namespace {
bool
personalRow(const QModelIndex& index)
{
    const auto* model = qobject_cast<const ConversationModel*>(index.model());
    if (!model || model->owner.profileInfo.type != profile::Type::JAMI || model->owner.profileInfo.uri.isEmpty()
        || index.data(ConversationList::Role::IsRequest).toBool()
        || !index.data(ConversationList::Role::IsCoreDialog).toBool())
        return false;
    return index.data(ConversationList::Role::Uris).toStringList() == QStringList {model->owner.profileInfo.uri};
}
} // namespace

ConversationListProxyModel::ConversationListProxyModel(QAbstractListModel* model, QObject* parent)
    : SelectableListProxyModel(model, parent)
{
    connect(this, &QAbstractProxyModel::sourceModelChanged, this, &ConversationListProxyModel::watchSelfThreads);
    watchSelfThreads();
    setSortRole(ConversationList::Role::LastInteractionTimeStamp);
    sort(0, Qt::DescendingOrder);
    setFilterCaseSensitivity(Qt::CaseSensitivity::CaseInsensitive);
}

void
ConversationListProxyModel::watchSelfThreads()
{
    for (const auto& connection : selfConnections_)
        disconnect(connection);
    selfConnections_.clear();
    if (auto* model = sourceModel()) {
        const auto observe = [this, model](auto signal) {
            selfConnections_.append(connect(model, signal, this, &ConversationListProxyModel::refreshSelfThreads));
        };
        observe(&QAbstractItemModel::rowsInserted);
        observe(&QAbstractItemModel::rowsRemoved);
        observe(&QAbstractItemModel::modelReset);
        observe(&QAbstractItemModel::dataChanged);
    }
    refreshSelfThreads();
}

void
ConversationListProxyModel::refreshSelfThreads()
{
    const auto* model = qobject_cast<const ConversationModel*>(sourceModel());
    const auto primary = model ? model->selfThreads().value(0) : QString {};
    if (primarySelf_ == primary)
        return;
    beginFilterChange();
    primarySelf_ = primary;
    endFilterChange(Direction::Rows);
    updateSelection();
    Q_EMIT countChanged();
}

bool
ConversationListProxyModel::filterAcceptsRow(int sourceRow, const QModelIndex& sourceParent) const
{
    QModelIndex index = sourceModel()->index(sourceRow, 0, sourceParent);

    auto rx = filterRegularExpression();
    auto uriStripper = URI(rx.pattern());
    bool stripScheme = (uriStripper.schemeType() < URI::SchemeType::COUNT__);
    FlagPack<URI::Section> flags = URI::Section::USER_INFO | URI::Section::HOSTNAME | URI::Section::PORT;
    if (!stripScheme) {
        flags |= URI::Section::SCHEME;
    }
    rx.setPattern(uriStripper.format(flags));

    using namespace ConversationList;
    if (index.data(Role::Uris).toStringList().isEmpty()) {
        // TODO: Find out why, and fix in libjami/libjamiclient.
        qCritical() << "Filtering 0 member conversation. Fix me" << index.data(Role::UID).toString();
        return false;
    }

    const bool personal = personalRow(index);
    if (!personal && index.data(Role::IsCoreDialog).toBool() && !index.data(Role::IsRequest).toBool()) {
        const auto* model = qobject_cast<const ConversationModel*>(index.model());
        auto peer = index.data(Role::Uris).toStringList().value(0);
        if (model && peer.size() == 40 && model->owner.profileInfo.type == profile::Type::JAMI) {
            auto details = libjami::getContactDetails(model->owner.id.toStdString(), peer.toStdString());
            auto active = QString::fromStdString(details["friendConversation"]);
            if (active.isEmpty() && index.data(Role::UID).toString() != peer) {
                if (auto first = model->getConversationForPeerUri(peer);
                    first && !first->get().isRequest && first->get().isSwarm())
                    active = first->get().uid;
            }
            if (!active.isEmpty() && active != index.data(Role::UID).toString() && model->getConversationForUid(active))
                return false;
        }
    }
    if (personal && (choosingMembers_ || index.data(Role::UID).toString() != primarySelf_))
        return false;
    QStringList toFilter;
    if (personal) {
        toFilter << QStringLiteral("发给自己") << QStringLiteral("我")
                 << qobject_cast<const ConversationModel*>(index.model())->owner.registeredName;
    }
    toFilter += index.data(Role::Title).toString();
    toFilter += index.data(Role::Uris).toStringList();
    toFilter += index.data(Role::Monikers).toStringList();

    // requests
    auto isRequest = index.data(Role::IsRequest).toBool();
    bool requestFilter = filterRequests_ ? isRequest : !isRequest;

    bool match {false};

    // banned contacts require exact match
    if (ignored_.contains(index.data(Role::UID).toString())) {
        match = true;
    } else if (index.data(Role::IsBanned).toBool()) {
        if (!rx.pattern().isEmpty() && rx.isValid()) {
            Q_FOREACH (const auto& filter, toFilter) {
                auto matchResult = rx.match(filter);
                if (matchResult.hasMatch() && matchResult.captured(0) == filter) {
                    match = true;
                    break;
                }
            }
        }
    } else {
        Q_FOREACH (const auto& filter, toFilter)
            if (rx.isValid() && rx.match(filter).hasMatch()) {
                match = true;
                break;
            }
    }

    return requestFilter && match;
}

bool
ConversationListProxyModel::lessThan(const QModelIndex& left, const QModelIndex& right) const
{
    const auto leftSelf = personalRow(left);
    if (leftSelf != personalRow(right))
        return !leftSelf; // Descending order puts the personal thread first.
    QVariant leftData = sourceModel()->data(left, sortRole());
    QVariant rightData = sourceModel()->data(right, sortRole());
    // we're assuming the sort role data type here is some integral time
    return leftData.toULongLong() < rightData.toULongLong();
}

bool
ConversationListProxyModel::hasPersonalRow() const
{
    return rowCount() > 0 && personalRow(mapToSource(index(0, 0)));
}

void
ConversationListProxyModel::setChoosingMembers(bool choosing)
{
    if (choosingMembers_ == choosing)
        return;
    beginFilterChange();
    choosingMembers_ = choosing;
    endFilterChange(Direction::Rows);
}

void
ConversationListProxyModel::setFilterRequests(bool filterRequests)
{
    beginResetModel();
    filterRequests_ = filterRequests;
    endResetModel();
    updateSelection();
};

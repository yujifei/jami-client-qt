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

#include "filestosendlistmodel.h"

#include "utils.h"
#include "regionselector.h"

#include <QApplication>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QTemporaryFile>
#include <QTimer>
#include <QImageReader>

FilesToSendListModel::FilesToSendListModel(QObject* parent)
    : QAbstractListModel(parent)
{}

int
FilesToSendListModel::rowCount(const QModelIndex& parent) const
{
    if (parent.isValid())
        return 0;
    return pendingFiles_.size();
}

QHash<int, QByteArray>
FilesToSendListModel::roleNames() const
{
    using namespace FilesToSend;
    QHash<int, QByteArray> roles;
#define X(role) roles[role] = #role;
    FS_ROLES
#undef X
    return roles;
}

Q_INVOKABLE void
FilesToSendListModel::addToPending(QString filePath)
{
    auto fileInfo = QFileInfo(filePath);
    if (!fileInfo.exists()) {
        return;
    }

    // QImageReader will treat .gz file (Jami archive) as svgz image format
    // so decideFormatFromContent is needed
    QImageReader reader;
    reader.setDecideFormatFromContent(true);
    reader.setFileName(filePath);
    bool isImage = reader.canRead();

    beginInsertRows(QModelIndex(), pendingFiles_.size(), pendingFiles_.size());
    auto item = FilesToSend::Item(filePath, fileInfo.baseName(), fileInfo.suffix(), isImage, fileInfo.size());
    pendingFiles_.append(item);
    endInsertRows();
}

void
FilesToSendListModel::removeFromPending(int index)
{
    beginRemoveRows(QModelIndex(), index, index);
    pendingFiles_.removeAt(index);
    endRemoveRows();
}

Q_INVOKABLE void
FilesToSendListModel::flush()
{
    beginRemoveRows(QModelIndex(), 0, pendingFiles_.size() - 1);
    pendingFiles_.clear();
    endRemoveRows();
}

QVariant
FilesToSendListModel::data(const QModelIndex& index, int role) const
{
    using namespace FilesToSend;

    auto item = pendingFiles_.at(index.row());

    switch (role) {
    case Role::FileName:
        return QVariant(item.fileName);
    case Role::FilePath:
        return QVariant(item.filePath);
    case Role::FileExtension:
        return QVariant(item.fileExtension);
    case Role::FileSize:
        return QVariant(Utils::humanFileSize(item.fileSizeInByte));
    case Role::IsImage:
        return QVariant(item.isImage);
    }
    return QVariant();
}

void
FilesToSendListModel::cancelCapture()
{
    if (auto* session = capture_.data()) {
        capture_.clear();
        session->deleteLater();
    }
}

void
FilesToSendListModel::captureRegion()
{
    if (capture_)
        return;
    auto* session = new QObject(this);
    capture_ = session;
    // Other open conversations must never receive a copy of this image.
    const auto finish = [this, session](QPixmap image) {
        if (capture_ != session)
            return;
        cancelCapture();
        if (image.isNull())
            return;
        // Drafts reference paths even after switching chats. Keep these
        // temporary files until normal application exit.
        static QTemporaryDir folder;
        if (!folder.isValid()) {
            Q_EMIT captureFailed();
            return;
        }
        QTemporaryFile file(folder.filePath("Screenshot_XXXXXX.png"));
        if (!file.open() || !image.save(&file, "PNG") || !file.flush()) {
            Q_EMIT captureFailed();
            return;
        }
        file.setAutoRemove(false);
        file.close();
        addToPending(file.fileName());
    };

    QList<RegionSelector*> overlays;
    for (auto* screen : QGuiApplication::screens()) {
        auto frame = screen->grabWindow(0);
        if (frame.isNull())
            continue;
        auto* overlay = new RegionSelector(screen, std::move(frame), finish);
        connect(session, &QObject::destroyed, overlay, [overlay] { delete overlay; });
        overlays.append(overlay);
    }
    if (overlays.isEmpty()) {
        cancelCapture();
        Q_EMIT captureFailed();
        return;
    }
    connect(qApp, &QGuiApplication::screenRemoved, session, [finish] { finish({}); });
    connect(qApp, &QGuiApplication::applicationStateChanged, session, [finish](Qt::ApplicationState state) {
        if (state == Qt::ApplicationInactive)
            finish({});
    });
    QTimer::singleShot(120000, session, [finish] { finish({}); });
    for (auto* overlay : overlays)
        overlay->show();
    overlays.first()->activateWindow();
}

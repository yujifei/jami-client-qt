// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QString>

namespace lrc::api {
struct SelfThread
{
    QString uid;
    qint64 rootTime;
    bool hasHistory;

    bool operator<(const SelfThread& other) const
    {
        if (hasHistory != other.hasHistory)
            return hasHistory;
        if (rootTime != other.rootTime)
            return rootTime < other.rootTime;
        return uid < other.uid;
    }
};
} // namespace lrc::api

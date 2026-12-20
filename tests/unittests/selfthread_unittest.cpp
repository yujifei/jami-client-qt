// SPDX-License-Identifier: GPL-3.0-or-later
#include "api/selfthread.h"
#include <gtest/gtest.h>

TEST(SelfThread, PreferHistoryThenOldestThenId)
{
    using lrc::api::SelfThread;
    const SelfThread empty {QStringLiteral("a"), 100, false};
    const SelfThread saved {QStringLiteral("z"), 200, true};
    const SelfThread later {QStringLiteral("b"), 300, true};
    const SelfThread tie {QStringLiteral("c"), 200, true};
    EXPECT_TRUE(saved < empty);
    EXPECT_TRUE(saved < later);
    EXPECT_TRUE(tie < saved);
    EXPECT_TRUE(!(saved < saved));
    EXPECT_TRUE(!(empty < later));
    EXPECT_TRUE(!(later < tie));
}

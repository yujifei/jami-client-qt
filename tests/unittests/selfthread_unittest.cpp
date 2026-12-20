// SPDX-License-Identifier: GPL-3.0-or-later
#include "api/selfthread.h"
#include "api/messagelistmodel.h"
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

TEST(SelfThread, CombinePagesAndLiveUpdatesOnce)
{
    using namespace lrc::api;
    MessageListModel merged(nullptr), other(nullptr);
    merged.setPersonal();
    interaction::Info a, b, c;
    a.timestamp = 30;
    b.timestamp = c.timestamp = 50;
    a.type = c.type = interaction::Type::TEXT;
    b.type = interaction::Type::DATA_TRANSFER;
    c.parentId = "a";
    ASSERT_TRUE(merged.append("z", c));
    ASSERT_TRUE(merged.insert("middle", b, 0));
    ASSERT_TRUE(merged.insert("a", a, 0));
    EXPECT_FALSE(merged.append("middle", b));
    EXPECT_EQ(merged.rowCount(), 3);
    EXPECT_EQ(merged.indexOfMessage("middle"), 1);
    EXPECT_EQ(merged.indexOfMessage("a"), 0);
    EXPECT_EQ(merged.indexOfMessage("z"), 2);
    a.type = interaction::Type::INITIAL;
    EXPECT_FALSE(merged.insert("root", a, 0));
    EXPECT_TRUE(other.append("root", a));
    EXPECT_EQ(other.rowCount(), 1);
    c.parentId = "middle";
    EXPECT_TRUE(merged.update("z", c));
    EXPECT_EQ(merged.indexOfMessage("z"), 2);
}

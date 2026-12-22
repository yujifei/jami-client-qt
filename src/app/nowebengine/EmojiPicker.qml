/*
 * Copyright (C) 2022-2026 Savoir-faire Linux Inc.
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
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */
import QtQuick

import QtQuick.Controls
import net.jami.Constants 1.1

Popup {
    id: root
    required property ListView listView
    property Item warmHost
    signal emojiIsPicked(string content)
    function openEmojiPicker() { open(); }
    function closeEmojiPicker() { close(); }

    width: Math.min(342, parent ? parent.width - 16 : 342)
    height: 216
    padding: 8
    margins: 6
    focus: true
    background: Rectangle {
        radius: 8
        border.color: JamiTheme.darkTheme ? "#454545" : "#dedede"
        color: JamiTheme.darkTheme ? "#242424" : "white"
    }
    contentItem: GridView {
        id: grid
        clip: true
        cellWidth: width / Math.max(1, Math.floor(width / 36))
        cellHeight: 40
        boundsBehavior: Flickable.StopAtBounds
        model: "😀 😃 😄 😁 😆 😅 😂 🤣 😊 😇 🙂 😉 😍 🥰 😘 😋 😎 🤩 🥲 🤔 🤫 😐 🙄 😏 😴 😷 🤒 😮 😱 😳 😢 😭 😡 🥺 🤗 🤝 👍 👎 👌 ✌ 👏 🙌 🙏 💪 👋 🤞 💯 ❤ 💕 💔 🌹 🌻 🎉 🎂 🎁 🎈 🥳 🔥 🌈 ☀ 🌙 ⭐ 🐱 🐶 🐰 🐼 🍎 🍉 🍓 🍔 🍜 ☕ 🍻 🚀 🚗 ✈ 🏠 ⏰ 💬 ✅ ❌".split(" ")
        delegate: AbstractButton {
            id: cell
            required property string modelData
            width: grid.cellWidth
            height: grid.cellHeight
            hoverEnabled: true
            Accessible.name: modelData
            background: Rectangle {
                radius: 5
                color: cell.hovered || cell.visualFocus ? "#25888888" : "transparent"
            }
            contentItem: Text {
                text: cell.modelData
                font.family: Qt.platform.os === "windows" ? "Segoe UI Emoji" : Qt.application.font.family
                font.pixelSize: 23
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            onClicked: {
                root.emojiIsPicked(modelData);
                root.close();
            }
        }
    }
}

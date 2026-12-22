/*
 * Copyright (C) 2020-2026 Savoir-faire Linux Inc.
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
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Controls

import net.jami.Adapters 1.1
import net.jami.Models 1.1
import net.jami.Enums 1.1
import net.jami.Constants 1.1
import "../../commoncomponents"
import "qrc:/js/markdownedition.js" as MDE

Rectangle {
    id: rectangle

    property alias text: messageBarTextArea.text
    property alias fileContainer: dataTransferSendContainer
    property var textAreaObj: messageBarTextArea
    property real marginSize: JamiTheme.messageBarMarginSize
    property bool sendButtonVisibility: true
    property bool canSearch: false
    signal searchRequested()
    property bool showTypo: UtilsAdapter.getAppValue(Settings.Key.ShowMardownOption)
    property bool showTypoSecond: false
    property bool showPreview: false
    property bool isEmojiPickerOpen: false
    property var convContext: CurrentConversation

    readonly property bool isFullScreen: typeof visibility !== "undefined" ? visibility === Window.FullScreen : false

    signal sendMessageButtonClicked
    signal sendFileButtonClicked
    signal audioRecordMessageButtonClicked
    signal videoRecordMessageButtonClicked
    signal showMapClicked
    signal emojiButtonClicked

    onSendMessageButtonClicked: {
        messageBarTextArea.restoreVisibilityAfterSend();
        messageBarTextArea.forceActiveFocus();
    }

    onShowTypoChanged: {
        messageBarTextArea.forceActiveFocus();
    }

    Layout.fillWidth: true
    Layout.alignment: Qt.AlignBottom
    readonly property bool compact: width < 400
    readonly property int inset: compact ? 10 : 20
    readonly property int editorHeight: Math.max(52, Math.min(118, Math.max(
        (Window.height > 0 && Window.height < 580) ? 52 : 78, messageBarTextArea.contentHeight + 6)))
    implicitHeight: colLayout.implicitHeight + 18
    height: implicitHeight
    color: JamiTheme.darkTheme ? "#202020" : "#f5f5f5"

    Rectangle {
        width: parent.width
        height: 1
        color: JamiTheme.darkTheme ? "#393939" : "#e5e5e5"
    }

    onWidthChanged: {
        if (width < JamiTheme.showTypoSecondToggleWidth) {
            showTypoSecond = false;
        } else {
            showTypoSecond = true;
        }
    }

    GridLayout {
        id: colLayout
        columns: 2
        rows: 6
        rowSpacing: 0
        columnSpacing: 0
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            topMargin: 6
        }

        Rectangle {
            id: replyOrEditContainer

            visible: MessagesAdapter.replyToId !== "" || MessagesAdapter.editId !== ""

            Layout.fillWidth: true
            Layout.preferredHeight: 50
            Layout.row: 0
            Layout.column: 0
            Layout.columnSpan: 2

            Layout.alignment: Qt.AlignTop

            color: JamiTheme.transparentColor

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 0
                anchors.right: parent.right
                anchors.rightMargin: 0
                anchors.top: parent.top
                anchors.topMargin: 0

                height: 50

                color: JamiTheme.chatViewFooterRectangleBorderColor

                topRightRadius: JamiTheme.messageBarRadius
                topLeftRadius: JamiTheme.messageBarRadius

                RowLayout {

                    anchors.fill: parent

                    Item {
                        id: containerContent

                        Layout.fillWidth: true
                        Layout.leftMargin: 16
                        Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft

                        property bool isSelf: false
                        property var author: {
                            if (MessagesAdapter.replyToId === "")
                                return "";
                            var author = MessagesAdapter.dataForInteraction(MessagesAdapter.replyToId, MessageList.Author);
                            isSelf = author === "" || author === undefined;
                            if (isSelf) {
                                containerLabelAvatar.mode = Avatar.Mode.Account;
                                containerLabelAvatar.imageId = CurrentAccount.id;
                            } else {
                                containerLabelAvatar.mode = Avatar.Mode.Contact;
                                containerLabelAvatar.imageId = author;
                            }
                            return isSelf ? CurrentAccount.uri : author;
                        }

                        Label {
                            id: containerLabel

                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter

                            text: {
                                if (MessagesAdapter.replyToId !== "") {
                                    return JamiStrings.replyTo;
                                } else if (MessagesAdapter.editId !== "") {
                                    return JamiStrings.editMessage;
                                }
                                return "";
                            }
                            textFormat: Text.MarkdownText
                            color: JamiTheme.textColor
                            opacity: 0.8

                            font.pointSize: JamiTheme.textFontSize
                            font.kerning: true
                            font.bold: true
                        }

                        Avatar {
                            id: containerLabelAvatar

                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: containerLabel.right
                            anchors.leftMargin: 12

                            visible: MessagesAdapter.replyToId !== ""

                            width: JamiTheme.messageBarReplyToAvatarSize
                            height: JamiTheme.messageBarReplyToAvatarSize

                            showPresenceIndicator: false

                            imageId: ""

                            mode: Avatar.Mode.Account
                        }

                        Label {
                            id: username

                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: containerLabelAvatar.right
                            anchors.leftMargin: 8

                            TextMetrics {
                                id: textMetricsUsername
                                text: containerContent.author === CurrentAccount.uri ? CurrentAccount.bestName : UtilsAdapter.getBestNameForUri(CurrentAccount.id, containerContent.author)
                                elideWidth: 200
                                elide: Qt.ElideMiddle
                            }

                            text: textMetricsUsername.elidedText

                            wrapMode: Text.NoWrap

                            color: JamiTheme.textColor

                            font.pointSize: JamiTheme.textFontSize
                            font.kerning: true
                            font.bold: true
                        }
                    }

                    NewIconButton {
                        id: closeContainerButton

                        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                        Layout.rightMargin: 12

                        iconSize: JamiTheme.iconButtonMedium
                        iconSource: JamiResources.close_black_24dp_svg
                        toolTipText: JamiStrings.cancel

                        onClicked: {
                            if (MessagesAdapter.replyToId !== "") {
                                MessagesAdapter.replyToId = "";
                            } else if (MessagesAdapter.editId !== "") {
                                MessagesAdapter.editId = "";
                            }
                        }

                        Shortcut {
                            sequence: "Escape"
                            onActivated: closeContainerButton.click()
                        }
                    }
                }
            }
        }

        Rectangle {
            id: messageRow

            Layout.fillWidth: true
            Layout.row: 4
            Layout.column: 0
            Layout.columnSpan: 2
            Layout.leftMargin: rectangle.inset + 3
            Layout.rightMargin: rectangle.inset
            Layout.preferredHeight: Math.min(rectangle.editorHeight, 132
                - (replyOrEditContainer.visible ? 32 : 0)
                - (dataTransferSendContainer.visible ? 32 : 0)
                - (showTypo ? 20 : 0))
            color: "transparent"

            MessageBarTextArea {
                id: messageBarTextArea
                objectName: "messageBarTextArea"

                placeholderText: convContext.isTemporary ? JamiStrings.writeToNewContact.arg(convContext.title) : ""

                anchors {
                    right: (showTypo) ? previewButton.left : messageRow.right
                    left: parent.left
                    bottom: parent.bottom
                    top: parent.top
                }

                // forward activeFocus to the actual text area object
                onActiveFocusChanged: {
                    if (activeFocus)
                        textAreaObj.forceActiveFocus();
                }

                onSendMessagesRequired: {
                    if (text.trim() || fileContainer.filesToSendCount) {
                        sendMessageButtonClicked();
                    }
                }

                property var markdownShortCut: {
                    "Bold": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(0);
                        }
                    },
                    "Italic": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(1);
                        }
                    },
                    "Strikethrough": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(2);
                        }
                    },
                    "Heading": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(3);
                        }
                    },
                    "Link": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(4);
                        }
                    },
                    "Code": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(5);
                        }
                    },
                    "Quote": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(6);
                        }
                    },
                    "Unordered list": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(7);
                        }
                    },
                    "Ordered list": function () {
                        if (!showPreview) {
                            formatRow.applyStyle(8);
                        }
                    }
                }

                Shortcut {
                    sequence: "Ctrl+B"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Bold"]()
                }

                Shortcut {
                    sequence: "Ctrl+I"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Italic"]()
                }

                Shortcut {
                    sequence: "Shift+Alt+X"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Strikethrough"]()
                }

                Shortcut {
                    sequence: "Ctrl+Alt+H"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Heading"]()
                }

                Shortcut {
                    sequence: "Ctrl+Alt+K"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Link"]()
                }

                Shortcut {
                    sequence: "Ctrl+Alt+C"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Code"]()
                }

                Shortcut {
                    sequence: "Shift+Alt+9"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Quote"]()
                }

                Shortcut {
                    sequence: "Shift+Alt+8"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Unordered list"]()
                }

                Shortcut {
                    sequence: "Shift+Alt+7"
                    context: Qt.WindowShortcut
                    enabled: messageBarTextArea.textAreaObj.activeFocus
                    onActivated: messageBarTextArea.markdownShortCut["Ordered list"]()
                }

                Shortcut {
                    sequence: "Shift+Alt+T"
                    context: Qt.WindowShortcut
                    onActivated: {
                        showTypo = !showTypo;
                        messageBarTextArea.isShowTypo = showTypo;
                        UtilsAdapter.setAppValue(Settings.Key.ShowMardownOption, showTypo);
                    }
                }

                Shortcut {
                    sequence: "Shift+Alt+P"
                    context: Qt.WindowShortcut
                    onActivated: {
                        showPreview = !showPreview;
                        messageBarTextArea.showPreview = showPreview;
                    }
                }
            }

            PushButton {
                id: previewButton

                visible: showTypo && messageBarTextArea.text
                anchors.top: parent.top
                anchors.right: parent.right
                preferredSize: JamiTheme.chatViewFooterButtonSize
                imageContainerWidth: 25
                imageContainerHeight: 25
                radius: 5
                source: JamiResources.preview_black_24dp_svg
                normalColor: showPreview ? hoveredColor : JamiTheme.primaryBackgroundColor
                imageColor: (hovered || showPreview) ? JamiTheme.chatViewFooterImgHoverColor : JamiTheme.chatViewFooterImgColor
                hoveredColor: JamiTheme.hoveredButtonColor
                pressedColor: hoveredColor
                toolTipText: showPreview ? JamiStrings.continueEditing : JamiStrings.showPreview
                Layout.margins: 0

                onClicked: {
                    showPreview = !showPreview;
                    messageBarTextArea.showPreview = showPreview;
                    messageBarTextArea.forceActiveFocus();
                }
            }
        }

        FilesToSendContainer {
            id: dataTransferSendContainer

            objectName: "dataTransferSendContainer"
            visible: filesToSendCount > 0
            height: visible ? JamiTheme.layoutWidthFileTransfer : 0
            Layout.rightMargin: 7
            Layout.leftMargin: 7
            Layout.topMargin: 7
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignBottom
            Layout.preferredHeight: filesToSendCount ? JamiTheme.layoutWidthFileTransfer : 0
            Layout.row: 1
            Layout.column: 0
            Layout.columnSpan: 2
        }

        RowLayout {
            id: composerTools
            objectName: "composerTools"
            Layout.row: 2
            Layout.column: 0
            Layout.columnSpan: 2
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            Layout.leftMargin: rectangle.inset
            Layout.rightMargin: rectangle.inset
            spacing: rectangle.compact ? 1 : 5

            ComposerTool {
                label: JamiStrings.addEmoji
                active: rectangle.isEmojiPickerOpen
                glyph: "M12 1.7A10.3 10.3 0 1 1 12 22.3A10.3 10.3 0 1 1 12 1.7 M7 13H17C16.4 19.5 7.6 19.5 7 13Z M8.5 8.6a.7 .7 0 1 0 1.4 0a.7 .7 0 1 0 -1.4 0 M14.2 8.6a.7 .7 0 1 0 1.4 0a.7 .7 0 1 0 -1.4 0"
                enabled: !rectangle.showPreview
                onClicked: rectangle.emojiButtonClicked()
            }
            ComposerTool {
                label: JamiStrings.sendFile
                glyph: "M1.6 3.5H8L11 6.4H22.4V20.6H1.6Z M1.6 9.5H22.4"
                visible: !rectangle.convContext.isSip
                onClicked: rectangle.sendFileButtonClicked()
            }
            ComposerTool {
                label: Qt.locale().name.startsWith("zh") ? "截图，完成后按 Ctrl+V 粘贴" : "Screen snip, then paste with Ctrl+V"
                glyph: "M9.5 17.7a3.4 4 0 1 1 -6.8 0a3.4 4 0 1 1 6.8 0 M20.8 17.7a3.4 4 0 1 1 -6.8 0a3.4 4 0 1 1 6.8 0 M8.9 15.5L18 2 M14.9 15.5L5.9 2"
                visible: Qt.platform.os === "windows" && !rectangle.convContext.isSip
                onClicked: {
                    messageBarTextArea.forceActiveFocus();
                    Qt.openUrlExternally("ms-screenclip:");
                }
            }
            ComposerTool {
                label: JamiStrings.search
                glyph: "M12 2.6C5.7 2.6 1.6 6.8 1.6 11.4Q1.6 16.2 6.1 18.7L5.1 22L9.6 20Q11 20.3 12 20.3C18.1 20.3 22.4 16.3 22.4 11.4C22.4 6.5 18 2.6 12 2.6Z M7.4 11.4h.5 M11.75 11.4h.5 M16.1 11.4h.5"
                visible: rectangle.canSearch
                onClicked: rectangle.searchRequested()
            }
            Item { Layout.fillWidth: true }
            ComposerTool {
                label: JamiStrings.leaveAudioMessage
                visible: !rectangle.convContext.isSip && !rectangle.compact
                glyph: "M8 6a4 4 0 1 1 8 0v6a4 4 0 1 1 -8 0Z M4.5 11a7.5 8 0 0 0 15 0 M12 19V22 M9 22H15"
                onClicked: rectangle.audioRecordMessageButtonClicked()
            }
            ComposerTool {
                id: moreTools
                label: JamiStrings.moreOptions
                glyph: "M3 12a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0 M10.8 12a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0 M18.6 12a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0"
                active: toolsMenu.opened
                onClicked: toolsMenu.open()
                Menu {
                    id: toolsMenu
                    x: moreTools.width - width
                    y: -height
                    MenuItem {
                        text: JamiStrings.leaveAudioMessage
                        height: visible ? implicitHeight : 0
                        visible: !rectangle.convContext.isSip && rectangle.compact
                        onTriggered: rectangle.audioRecordMessageButtonClicked()
                    }
                    MenuItem {
                        text: JamiStrings.leaveVideoMessage
                        height: visible ? implicitHeight : 0
                        visible: !rectangle.convContext.isSip && VideoDevices.listSize > 0
                        onTriggered: rectangle.videoRecordMessageButtonClicked()
                    }
                    MenuItem {
                        text: JamiStrings.shareLocation
                        height: visible ? implicitHeight : 0
                        visible: !rectangle.convContext.isSip && WITH_WEBENGINE
                        onTriggered: rectangle.showMapClicked()
                    }
                    MenuItem {
                        text: rectangle.showTypo ? JamiStrings.hideFormatting : JamiStrings.showFormatting
                        onTriggered: {
                            rectangle.showTypo = !rectangle.showTypo;
                            messageBarTextArea.isShowTypo = rectangle.showTypo;
                            UtilsAdapter.setAppValue(Settings.Key.ShowMardownOption, rectangle.showTypo);
                        }
                    }
                }
            }
        }

        MessageFormatBar {
            id: formatRow
            visible: rectangle.showTypo
            color: "transparent"
            Layout.row: 3
            Layout.column: 0
            Layout.columnSpan: 2
            Layout.leftMargin: rectangle.inset
            Layout.fillWidth: true
            Layout.preferredHeight: JamiTheme.chatViewFooterButtonSize
        }

        Button {
            id: sendTextButton
            objectName: "sendMessageButton"
            Layout.row: 5
            Layout.column: 0
            Layout.columnSpan: 2
            Layout.rightMargin: rectangle.compact ? 16 : 36
            Layout.alignment: Qt.AlignRight
            Layout.preferredWidth: Math.max(118, contentItem.implicitWidth + 32)
            Layout.preferredHeight: 38
            enabled: rectangle.sendButtonVisibility
            hoverEnabled: true
            text: MessagesAdapter.editId !== "" ? JamiStrings.edit
                : MessagesAdapter.replyToId !== "" ? JamiStrings.reply : JamiStrings.send + "(S)"
            contentItem: Text {
                text: sendTextButton.text
                color: sendTextButton.enabled && sendTextButton.hovered ? "white"
                    : JamiTheme.darkTheme ? "#38cf84" : "#06ad56"
                font.pixelSize: 16
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                radius: 4
                color: sendTextButton.down ? "#059c4e"
                    : sendTextButton.enabled && sendTextButton.hovered ? "#07c160"
                    : JamiTheme.darkTheme ? "#353535" : "#e9e9e9"
                border.width: sendTextButton.visualFocus ? 1 : 0
                border.color: "#07c160"
            }
            onClicked: {
                rectangle.showPreview = false;
                rectangle.sendMessageButtonClicked();
            }
            Shortcut {
                sequence: "Alt+S"
                enabled: sendTextButton.visible && sendTextButton.enabled && messageBarTextArea.textAreaObj.activeFocus
                onActivated: sendTextButton.clicked()
            }
        }
    }

    component ComposerTool: AbstractButton {
        id: tool
        required property string glyph
        required property string label
        property bool active: false
        implicitWidth: 34
        implicitHeight: 34
        hoverEnabled: true
        Accessible.name: label
        ToolTip.text: label
        ToolTip.visible: hovered
        ToolTip.delay: 480
        background: Rectangle {
            radius: 4
            color: tool.down ? "#25888888" : tool.hovered || tool.active || tool.visualFocus ? "#18888888" : "transparent"
        }
        contentItem: Item {
            Shape {
                anchors.centerIn: parent
                width: 24
                height: 24
                scale: 0.91
                ShapePath {
                    strokeColor: tool.active ? "#07b75d" : JamiTheme.darkTheme ? "#ddd" : "#505050"
                    strokeWidth: 1.45
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg { path: tool.glyph }
                }
            }
        }
    }
}

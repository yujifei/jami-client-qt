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
                iconFile: JamiTheme.darkTheme ? "lq_smile_dark.svg" : "lq_smile.svg"
                enabled: !rectangle.showPreview
                onClicked: rectangle.emojiButtonClicked()
            }
            ComposerTool {
                label: JamiStrings.sendFile
                iconFile: JamiTheme.darkTheme ? "lq_folder_dark.svg" : "lq_folder.svg"
                visible: !rectangle.convContext.isSip
                onClicked: rectangle.sendFileButtonClicked()
            }
            ComposerTool {
                label: Qt.locale().name.startsWith("zh") ? "截图，框选后加入草稿，Esc 取消" : "Drag to attach a screenshot, Esc to cancel"
                iconFile: JamiTheme.darkTheme ? "lq_cut_dark.svg" : "lq_cut.svg"
                visible: Qt.platform.os === "windows" && !rectangle.convContext.isSip
                onClicked: {
                    messageBarTextArea.forceActiveFocus();
                    rectangle.fileContainer.filesToSendListModel.captureRegion();
                }
            }
            ComposerTool {
                label: JamiStrings.search
                iconFile: JamiTheme.darkTheme ? "lq_history_dark.svg" : "lq_history.svg"
                visible: rectangle.canSearch
                onClicked: rectangle.searchRequested()
            }
            Item { Layout.fillWidth: true }
            ComposerTool {
                label: JamiStrings.leaveAudioMessage
                visible: !rectangle.convContext.isSip && !rectangle.compact
                iconFile: JamiTheme.darkTheme ? "lq_mic_dark.svg" : "lq_mic.svg"
                onClicked: rectangle.audioRecordMessageButtonClicked()
            }
            ComposerTool {
                id: moreTools
                label: JamiStrings.moreOptions
                iconFile: JamiTheme.darkTheme ? "lq_more_dark.svg" : "lq_more.svg"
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
        required property string iconFile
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
            Image {
                anchors.centerIn: parent
                width: 22
                height: 22
                source: "qrc:/icons/" + tool.iconFile
                sourceSize.width: Math.ceil(width * Screen.devicePixelRatio * 2)
                sourceSize.height: Math.ceil(height * Screen.devicePixelRatio * 2)
                smooth: true
                mipmap: true
            }
        }
    }
}

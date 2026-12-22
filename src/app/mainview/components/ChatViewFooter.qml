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
import net.jami.Models 1.1
import net.jami.Constants 1.1
import net.jami.Adapters 1.1
import "../../commoncomponents"

Rectangle {
    id: root
    property alias textInput: messageBar.textAreaObj
    property alias messageBar: messageBar
    property string previousConvId
    property string previousAccountId
    property bool showTypo: messageBar.showTypo
    property real marginSize: 0
    property alias canSearch: messageBar.canSearch
    signal searchRequested()

    // Injected conversation context; defaults to the global singleton for
    // the main window.
    property var convContext: CurrentConversation

    function setFilePathsToSend(filePaths) {
        for (var index = 0; index < filePaths.length; ++index) {
            var path = UtilsAdapter.getAbsPath(decodeURIComponent(filePaths[index]));
            messageBar.fileContainer.filesToSendListModel.addToPending(path);
        }
    }

    implicitHeight: messageBar.height + 2 * marginSize
    height: implicitHeight

    color: JamiTheme.transparentColor

    function cancelCapture() {
        messageBar.fileContainer.filesToSendListModel.cancelCapture();
    }

    onVisibleChanged: {
        if (!visible)
            cancelCapture();
    }

    Connections {
        target: root.convContext
        function onIdChanged() { root.cancelCapture(); }
    }

    Connections {
        target: CurrentAccount
        function onIdChanged() { root.cancelCapture(); }
    }

    Connections {
        target: messageBar.fileContainer.filesToSendListModel
        function onCaptureFailed() { captureWarning.open(); }
    }

    ToolTip {
        id: captureWarning
        timeout: 3500
        text: Qt.locale().name.startsWith("zh") ? "截图失败，请重试" : "Unable to capture the screen. Please try again."
    }

    function updateMessageDraft() {
        cancelCapture();
        // Store the current files that have not been sent, if any. Do the same for the message draft.
        var filePathDraft = [];
        while (messageBar.fileContainer.filesToSendCount > 0) {
            var currentIndex = messageBar.fileContainer.filesToSendListModel.index(0, 0);
            var filePath = messageBar.fileContainer.filesToSendListModel.data(currentIndex, FilesToSend.FilePath);
            filePathDraft.push(filePath);
            messageBar.fileContainer.filesToSendListModel.removeFromPending(0);
        }
        LRCInstance.setContentDraft(previousConvId, previousAccountId, messageBar.text, filePathDraft);
        previousConvId = convContext.id;
        previousAccountId = CurrentAccount.id;

        messageBar.textAreaObj.clearText();

        // restore the draft state of contents for a specific conversation
        var restoredContent = LRCInstance.getContentDraft(convContext.id, CurrentAccount.id);
        if (restoredContent) {
            messageBar.textAreaObj.insertText(restoredContent["text"]);
            for (var i = 0; i < restoredContent["files"].length; ++i) {
                messageBar.fileContainer.filesToSendListModel.addToPending(restoredContent["files"][i]);
            }
        }
    }

    Connections {
        target: MessagesAdapter

        function onNewFilePasted(filePath) {
            messageBar.fileContainer.filesToSendListModel.addToPending(filePath);
        }

        function onNewTextPasted() {
            messageBar.textAreaObj.pasteText();
        }

        function onEditIdChanged() {
            if (MessagesAdapter.editId.length > 0) {
                var editedMessageBody = MessagesAdapter.dataForInteraction(MessagesAdapter.editId, MessageList.OriginalBody);
                messageBar.textAreaObj.insertText(editedMessageBody);
                messageBar.textAreaObj.forceActiveFocus();
            } else {
                messageBar.textAreaObj.clearText();
            }
        }

        function onReplyToIdChanged() {
            if (MessagesAdapter.replyToId.length > 0)
                messageBar.textAreaObj.forceActiveFocus();
        }
    }

    RecordBox {
        id: recordBox

        visible: false
        parent: root
        x: Math.max(0, messageBar.width - 335)
        y: isVideo ? -165 : -65
    }

    MessageBar {
        id: messageBar
        convContext: root.convContext
        onSearchRequested: root.searchRequested()

        anchors.bottom: root.bottom
        anchors.bottomMargin: root.marginSize
        anchors.horizontalCenter: root.horizontalCenter

        width: root.width - 2 * root.marginSize

        property var emojiPicker

        Connections {
            target: messageBar.emojiPicker ? messageBar.emojiPicker : null
            function onEmojiIsPicked(content) {
                messageBar.textAreaObj.insertText(content);
                messageBar.isEmojiPickerOpen = false;
            }

            function onClosed() {
                messageBar.isEmojiPickerOpen = false;
            }
        }

        // Created up front and reused: the WebEngine picker spawns a render
        // process and loads the emoji data, which takes seconds on Windows.
        Component.onCompleted: Qt.callLater(createEmojiPicker)

        function openEmojiPicker() {
            if (!messageBar.emojiPicker)
                createEmojiPicker();
            if (messageBar.emojiPicker) {
                messageBar.emojiPicker.x = setXposition();
                messageBar.emojiPicker.y = setYposition();
                messageBar.emojiPicker.openEmojiPicker();
            }
        }

        Item {
            id: emojiWarmHost
            width: 1
            height: 1
            clip: true
            anchors.left: parent.left
            anchors.bottom: parent.bottom
        }

        function createEmojiPicker() {
            if (messageBar.emojiPicker)
                return;
            var component = WITH_WEBENGINE ? Qt.createComponent("qrc:/webengine/emojipicker/EmojiPicker.qml") : Qt.createComponent("qrc:/nowebengine/EmojiPicker.qml");
            messageBar.emojiPicker = component.createObject(messageBar, {
                "x": setXposition(),
                "y": setYposition(),
                "listView": null,
                "warmHost": emojiWarmHost
            });
            if (messageBar.emojiPicker === null) {
                console.log("Error creating emojiPicker in chatViewFooter");
            }
        }
        onWidthChanged: {
            if (emojiPicker)
                emojiPicker.x = setXposition();
        }

        function setXposition() {
            return 8;
        }

        function setYposition() {
            return WITH_WEBENGINE ? -JamiTheme.emojiPickerHeight : -222;
        }

        sendButtonVisibility: text.trim().length > 0 || messageBar.fileContainer.filesToSendCount > 0

        onEmojiButtonClicked: {
            if (emojiPicker && emojiPicker.opened) {
                emojiPicker.closeEmojiPicker();
                isEmojiPickerOpen = false;
            } else {
                openEmojiPicker();
                isEmojiPickerOpen = true;
            }
        }

        onShowMapClicked: {
            PositionManager.setMapActive(CurrentAccount.id);
        }

        onSendFileButtonClicked: {
            if (typeof viewCoordinator === "undefined")
                return;
            var dlg = viewCoordinator.presentDialog(appWindow, "commoncomponents/JamiFileDialog.qml", {
                "fileMode": JamiFileDialog.OpenFiles,
                "nameFilters": [JamiStrings.allFiles]
            }, true); // is a single instance
            dlg.filesAccepted.connect(function (files) {
                setFilePathsToSend(files);
            });
        }

        onVideoRecordMessageButtonClicked: {
            recordBox.openRecorder(true);
        }

        onAudioRecordMessageButtonClicked: {
            recordBox.openRecorder(false);
        }

        onSendMessageButtonClicked: {
            // Send file messages
            var fileCounts = messageBar.fileContainer.filesToSendListModel.rowCount();
            for (var i = 0; i < fileCounts; i++) {
                var currentIndex = messageBar.fileContainer.filesToSendListModel.index(i, 0);
                var filePath = messageBar.fileContainer.filesToSendListModel.data(currentIndex, FilesToSend.FilePath);
                MessagesAdapter.sendFile(filePath);
            }
            messageBar.fileContainer.filesToSendListModel.flush();
            // Send text message
            if (messageBar.text) {
                if (MessagesAdapter.editId !== "") {
                    MessagesAdapter.editMessage(convContext.id, messageBar.text);
                } else {
                    MessagesAdapter.sendMessageToUid(messageBar.text, convContext.id);
                }
            }
            messageBar.textAreaObj.clearText();
            MessagesAdapter.replyToId = "";
        }

        Keys.onShortcutOverride: function (keyEvent) {
            if (keyEvent.key === Qt.Key_Escape) {
                if (recordBox != null && recordBox.opened) {
                    recordBox.closeRecorder();
                } else if (PositionManager.isMapActive(CurrentAccount.id)) {
                    PositionManager.setMapInactive(CurrentAccount.id);
                }
            }
        }
    }
}

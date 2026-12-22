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
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import net.jami.Models 1.1
import net.jami.Adapters 1.1
import net.jami.Constants 1.1

SBSMessageBase {
    id: root

    property var confId: ConfId
    property string currentCallId: CurrentCall.id
    property bool isRemoteImage
    property color baseColor: bubble.color
    property bool isActive: LRCInstance.indexOfActiveCall(root.confId, ActionUri, DeviceId) !== -1

    visible: isActive || root.confId === "" || Duration > 0
    height: visible ? implicitHeight : 0

    isOutgoing: Author === CurrentAccount.uri && !FromOtherDevice
    author: Author
    readers: Readers
    formattedTime: MessagesAdapter.getFormattedTime(Timestamp)

    readonly property bool canRedial: !isActive && confId === "" && convContext.isCoreDialog
        && convContext.id === CurrentConversation.id && !convContext.inCall
        && !convContext.isRequest && !convContext.needsSyncing && !redialCooldown.running
    readonly property string media: CallMedia || ""
    function redial(kind) {
        if (!canRedial || (kind === "video" && !CurrentAccount.videoEnabled_Video))
            return;
        if (kind !== "audio" && kind !== "video") {
            mediaMenu.popup();
            return;
        }
        redialCooldown.start();
        if (kind === "video")
            CallAdapter.startCall();
        else
            CallAdapter.startAudioOnlyCall();
    }

    Timer { id: redialCooldown; interval: 1000 }
    Menu {
        id: mediaMenu
        MenuItem {
            text: JamiStrings.startAudioCall
            onTriggered: root.redial("audio")
        }
        MenuItem {
            text: JamiStrings.startVideoCall
            enabled: CurrentAccount.videoEnabled_Video
            onTriggered: root.redial("video")
        }
    }
    onBubbleActivated: redial(media)
    Accessible.onPressAction: redial(media)
    Accessible.role: canRedial ? Accessible.Button : Accessible.StaticText
    Accessible.name: {
        let name = Author === CurrentAccount.uri ? JamiStrings.inReplyToYou : UtilsAdapter.getBestNameForUri(CurrentAccount.id, Author);
        return name + ": " + callLabel.text + " " + formattedDay;
    }
    Accessible.description: {
        let status = "";
        if (bubble.isEdited)
            status += JamiStrings.edited + " ";
        return status + (readers.length > 0 ? JamiStrings.readBy + " " + readers.map(function (uri) {
                return UtilsAdapter.getBestNameForUri(CurrentAccount.id, uri);
            }).join(", ") : "");
    }

    bubble.border.color: convContext.color
    bubble.border.width: 0
    bubble.opacity: 1

    Connections {
        target: convContext
        function onActiveCallsChanged() {
            root.isActive = LRCInstance.indexOfActiveCall(root.confId, ActionUri, DeviceId) !== -1;
        }
    }

    innerContent.children: [
        RowLayout {
            id: msg
            layoutDirection: root.isOutgoing && !root.isActive ? Qt.RightToLeft : Qt.LeftToRight
            anchors.right: isOutgoing ? parent.right : undefined
            spacing: 0

            Image {
                id: statusIcon

                Layout.leftMargin: root.isOutgoing ? 0 : 10
                Layout.rightMargin: root.isOutgoing ? 10 : 0
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20

                verticalAlignment: Qt.AlignVCenter

                visible: !root.isActive

                source: {
                    if (root.media === "video")
                        return JamiResources.videocam_24dp_svg;
                    if (root.media === "audio" && Duration > 0)
                        return JamiResources.start_audiocall_24dp_svg;
                    if (root.isOutgoing) {
                        if (Duration > 0)
                            return JamiResources.bidirectional_outgoing_call_24dp_svg;
                        else
                            return JamiResources.bidirectional_missed_outgoing_call_24dp_svg;
                    } else {
                        if (Duration > 0)
                            return JamiResources.bidirectional_incoming_call_24dp_svg;
                        else
                            return JamiResources.bidirectional_missed_incoming_call_24dp_svg;
                    }
                }

                mirror: UtilsAdapter.isRTL && JamiResources.mirroredIcons.includes(source.toString())

                layer {
                    enabled: true
                    effect: ColorOverlay {
                        color: {
                            if (Duration > 0)
                                return UtilsAdapter.luma(root.baseColor) ? JamiTheme.chatviewTextColorLight : JamiTheme.chatviewTextColorDark;
                            return JamiTheme.redColor;
                        }
                    }
                }
            }

            Text {
                visible: root.isActive
                text: JamiStrings.callStarted
                Layout.leftMargin: 10
                color: UtilsAdapter.luma(root.baseColor) ? JamiTheme.chatviewTextColorLight : JamiTheme.chatviewTextColorDark
                font.pointSize: JamiTheme.smallFontSize
                font.hintingPreference: Font.PreferNoHinting
                renderType: Text.NativeRendering
            }

            Text {
                id: callLabel
                objectName: "callLabel"

                topPadding: 8
                bottomPadding: 8

                Layout.fillWidth: true
                Layout.rightMargin: root.isActive ? 0 : root.isOutgoing ? 6 : 12

                Layout.leftMargin: root.isOutgoing || root.isActive ? 12 : 6

                text: {
                    if (root.isActive)
                        return bubble.timestampItem.formattedTime;
                    if (Duration > 0 && root.confId === "" && Qt.locale().name.startsWith("zh")) {
                        const pad = n => String(n).padStart(2, "0");
                        const hours = Math.floor(Duration / 3600);
                        return "通话时长 " + (hours > 0 ? pad(hours) + ":" : "")
                            + pad(Math.floor(Duration / 60) % 60) + ":" + pad(Duration % 60);
                    }
                    return Body;
                }

                verticalAlignment: Qt.AlignVCenter
                horizontalAlignment: Qt.AlignHCenter

                font.pointSize: JamiTheme.smallFontSize
                font.hintingPreference: Font.PreferNoHinting
                renderType: Text.NativeRendering
                textFormat: Text.MarkdownText

                color: UtilsAdapter.luma(root.baseColor) ? JamiTheme.chatviewTextColorLight : JamiTheme.chatviewTextColorDark
            }

            JoinCallButton {
                id: joinCallWithAudio
                Layout.fillHeight: true
                Layout.topMargin: 0.5 // For better sub-pixel rendering
                Layout.leftMargin: 10
                objectName: "joinCallWithAudio"
                toolTipText: JamiStrings.joinWithAudio
                source: JamiResources.start_audiocall_24dp_svg
                onClicked: MessagesAdapter.joinCall(ActionUri, DeviceId, root.confId, true)
                visible: root.isActive && root.currentCallId !== root.confId
                roundedRight: true
            }
        }
    ]

    opacity: 0
    Behavior on opacity {
        NumberAnimation {
            duration: 100
        }
    }
    Component.onCompleted: {
        bubble.timestampItem.visible = false;
        opacity = 1;
    }
}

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
import QtQml
import QtQml.Models
import net.jami.Adapters 1.1
import net.jami.Models 1.1
import net.jami.Enums 1.1
import net.jami.Constants 1.1
import "../../commoncomponents"
import "qrc:/js/markdownedition.js" as MDE

Rectangle {
    id: messageBarRowLayout
    implicitWidth: firstRow.implicitWidth
    LayoutMirroring.enabled: UtilsAdapter.isRTL
    LayoutMirroring.childrenInherit: true

    function applyStyle(index) {
        const actions = index < 6 ? listViewTypoFirst.menuTypoActionsFirst : listViewTypoSecond.menuTypoActionsSecond;
        actions[index < 6 ? index : index - 6].trigger();
    }

    Row {
        id: firstRow

        anchors.left: messageBarRowLayout.left
        anchors.bottom: messageBarRowLayout.bottom

        Row {
            id: listViewTypo
            height: JamiTheme.chatViewFooterButtonSize

            spacing: JamiTheme.messageBarSpacing

            ListView {
                id: listViewTypoFirst
                objectName: "listViewTypoFirst"

                visible: showTypo
                width: visible ? contentWidth + 2 * leftMargin : 0

                Behavior on width {
                    NumberAnimation {
                        duration: JamiTheme.longFadeDuration / 2
                    }
                }

                height: JamiTheme.chatViewFooterButtonSize
                orientation: ListView.Horizontal
                interactive: false

                spacing: JamiTheme.messageBarSpacing

                property list<Action> menuTypoActionsFirst: [
                    Action {
                        id: boldAction
                        property string iconSrc: JamiResources.bold_black_24dp_svg
                        property string shortcutText: JamiStrings.bold
                        property string shortcutKey: "Ctrl+B"
                        property bool isStyle: MDE.isStyle(messageBarTextArea, rectangle.text, "**",
                                                           "**")
                        onTriggered: MDE.addStyle(messageBarTextArea, rectangle.text, "**", "**")
                    },
                    Action {
                        id: italicAction
                        property string iconSrc: JamiResources.italic_black_24dp_svg
                        property string shortcutText: JamiStrings.italic
                        property string shortcutKey: "Ctrl+I"
                        property bool isStyle: MDE.isStyle(messageBarTextArea, rectangle.text, "*",
                                                           "*")
                        onTriggered: MDE.addStyle(messageBarTextArea, rectangle.text, "*", "*")
                    },
                    Action {
                        id: strikethroughAction
                        property string iconSrc: JamiResources.strikethrough_s_24dp_svg
                        property string shortcutText: JamiStrings.strikethrough
                        property string shortcutKey: "Shift+Alt+X"
                        property bool isStyle: MDE.isStyle(messageBarTextArea, rectangle.text, "~~",
                                                           "~~")
                        onTriggered: MDE.addStyle(messageBarTextArea, rectangle.text, "~~", "~~")
                    },
                    Action {
                        id: titleAction
                        property string iconSrc: JamiResources.title_black_24dp_svg
                        property string shortcutText: JamiStrings.heading
                        property string shortcutKey: "Ctrl+Alt+H"
                        property bool isStyle: MDE.isPrefixSyle(messageBarTextArea, rectangle.text,
                                                                "### ", false)
                        onTriggered: MDE.addPrefixStyle(messageBarTextArea, rectangle.text, "### ",
                                                        false)
                    },
                    Action {
                        id: linkAction
                        property string iconSrc: JamiResources.link_web_black_24dp_svg
                        property string shortcutText: JamiStrings.link
                        property string shortcutKey: "Ctrl+Alt+K"
                        property bool isStyle: MDE.isStyle(messageBarTextArea, rectangle.text, "[",
                                                           "](url)")
                        onTriggered: MDE.addStyle(messageBarTextArea, rectangle.text, "[", "](url)")
                    },
                    Action {
                        id: codeAction
                        property string iconSrc: JamiResources.code_black_24dp_svg
                        property string shortcutText: JamiStrings.code
                        property string shortcutKey: "Ctrl+Alt+C"
                        property bool isStyle: MDE.isStyle(messageBarTextArea, rectangle.text, "```",
                                                           "```")
                        onTriggered: MDE.addStyle(messageBarTextArea, rectangle.text, "```", "```")
                    }
                ]

                model: menuTypoActionsFirst

                delegate: NewIconButton {
                    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

                    enabled: !showPreview

                    iconSize: JamiTheme.iconButtonSmall
                    iconSource: modelData.iconSrc
                    toolTipText: modelData.shortcutText
                    toolTipShortcutKey: modelData.shortcutKey

                    action: modelData
                }
            }

            Rectangle {
                width: 5
                height: JamiTheme.chatViewFooterButtonSize

                color: JamiTheme.primaryBackgroundColor

                visible: showTypo && showTypoSecond

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 1
                    height: JamiTheme.chatViewFooterButtonSize * 2 / 3
                    color: showPreview ? JamiTheme.chatViewFooterImgDisableColor :
                                         JamiTheme.chatViewFooterSeparateLineColor
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter

                width: JamiTheme.chatViewFooterButtonSize
                height: JamiTheme.chatViewFooterButtonSize
                radius: 0

                z: -1

                color: JamiTheme.primaryBackgroundColor

                visible: showTypo && !showTypoSecond

                ComboBox {
                    id: showMoreTypoButton

                    anchors.centerIn: parent

                    width: JamiTheme.chatViewFooterButtonSize
                    height: JamiTheme.chatViewFooterButtonSize

                    enabled: !showPreview
                    hoverEnabled: !showPreview

                    background: null

                    indicator: NewIconButton {
                        anchors.centerIn: parent
                        iconSize: JamiTheme.iconButtonSmall
                        iconSource: JamiResources.more_vert_24dp_svg
                        toolTipText: markdownPopup.visible ? JamiStrings.showLess :
                                                             JamiStrings.showMore

                        checked: markdownPopup.visible

                        onClicked: markdownPopup.visible ? markdownPopup.close() :
                                                           markdownPopup.open()
                    }

                    popup: MarkdownPopup {
                        id: markdownPopup

                        x: -parent.width * 2
                        y: 1.5 * parent.height

                        menuTypoActionsSecond: listViewTypoSecond.menuTypoActionsSecond
                    }
                }
            }

            ListView {
                id: listViewTypoSecond
                visible: showTypo && showTypoSecond
                width: contentWidth + 2 * leftMargin

                height: JamiTheme.chatViewFooterButtonSize
                orientation: ListView.Horizontal
                interactive: false

                Rectangle {
                    anchors.fill: parent
                    color: JamiTheme.transparentColor
                    z: -1
                }

                spacing: JamiTheme.messageBarSpacing

                property list<Action> menuTypoActionsSecond: [
                    Action {
                        id: quoteAction
                        property string iconSrc: JamiResources.quote_black_24dp_svg
                        property string shortcutText: JamiStrings.quote
                        property string shortcutKey: "Shift+Alt+9"
                        property bool isStyle: MDE.isPrefixSyle(messageBarTextArea, rectangle.text,
                                                                "> ", false)
                        onTriggered: MDE.addPrefixStyle(messageBarTextArea, rectangle.text, "> ",
                                                        false)
                    },
                    Action {
                        id: unorderedListAction
                        property string iconSrc: JamiResources.bidirectional_bullet_point_black_24dp_svg
                        property string shortcutText: JamiStrings.unorderedList
                        property string shortcutKey: "Shift+Alt+8"
                        property bool isStyle: MDE.isPrefixSyle(messageBarTextArea, rectangle.text,
                                                                "- ", false)
                        onTriggered: MDE.addPrefixStyle(messageBarTextArea, rectangle.text, "- ",
                                                        false)
                    },
                    Action {
                        id: orderedListAction
                        property string iconSrc: JamiResources.bidirectional_bullet_number_black_24dp_svg
                        property string shortcutText: JamiStrings.orderedList
                        property string shortcutKey: "Shift+Alt+7"
                        property bool isStyle: MDE.isPrefixSyle(messageBarTextArea, rectangle.text,
                                                                "", true)
                        onTriggered: MDE.addPrefixStyle(messageBarTextArea, rectangle.text, "",
                                                        true)
                    }
                ]

                model: menuTypoActionsSecond

                delegate: NewIconButton {

                    anchors.verticalCenter: parent.verticalCenter

                    enabled: !showPreview

                    iconSize: JamiTheme.iconButtonSmall
                    iconSource: modelData.iconSrc
                    toolTipText: modelData.shortcutText
                    toolTipShortcutKey: modelData.shortcutKey

                    action: modelData
                }
            }
        }
    }
}

/*
 * Copyright (C) 2024-2026 Savoir-faire Linux Inc.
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
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.platform
import net.jami.Adapters 1.1
import net.jami.Constants 1.1
import net.jami.Enums 1.1
import net.jami.Models 1.1
import "../../commoncomponents"

SettingsPageBase {
    id: root

    property bool inviting: false
    property string inviteCode: ""
    property string inviteStatus: ""
    function clearInvite() {
        inviting = false;
        inviteCode = "";
        inviteStatus = "";
    }
    onVisibleChanged: if (!visible) clearInvite()

    property bool savingLogin: false
    function resetLogin() {
        currentKey.clear();
        newKey.clear();
        repeatKey.clear();
        loginResult.text = "";
        savingLogin = false;
        setupPanel.visible = false;
    }
    Connections {
        target: LRCInstance
        function onCurrentAccountIdChanged() { root.resetLogin(); root.clearInvite(); }
    }
    Connections {
        target: AccountAdapter
        function onMemberInviteReady(accountId, result) {
            if (!root.inviting || !root.visible || accountId !== LRCInstance.currentAccountId)
                return;
            root.inviting = false;
            if (result.length === 39) {
                root.inviteCode = result;
                root.inviteStatus = "一次有效，24 小时后过期。关闭后无法再次查看，请仅私下分享给一人。";
            } else {
                root.inviteStatus = result === "limited" ? "已达生成上限，请稍后再试或联系管理员撤销未用码。" :
                                    result === "denied" ? "请确认账户已登录且未被停用。" : "生成失败，请检查网络后重试。";
            }
        }
        function onPasswordLoginSaved(accountId, status) {
            if (accountId !== LRCInstance.currentAccountId)
                return;
            root.savingLogin = false;
            loginResult.text = status === 0 ? "密码登录已启用。可在另一台设备上使用用户名和登录密码。" :
                               status === 1 ? "无法解锁本机账户，请检查当前账户密码。" : "保存失败，请确认用户名已注册并检查网络后重试。";
        }
    }
    property bool isSIP: CurrentAccount.type === Profile.Type.SIP
    property int itemWidth: 250
    signal navigateToMainView

    onNavigateToMainView: viewNode.dismiss()

    title: JamiStrings.manageAccountSettingsTitle

    flickableContent: ColumnLayout {
        id: manageAccountColumnLayout

        width: contentFlickableWidth
        spacing: JamiTheme.settingsBlockSpacing
        anchors.left: parent.left
        anchors.leftMargin: JamiTheme.preferredSettingsMarginSize

        ColumnLayout {
            id: enableAccount

            Layout.fillWidth: true
            spacing: JamiTheme.settingsCategorySpacing

            Text {
                id: enableAccountTitle

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true

                text: JamiStrings.enableAccountSettingsTitle
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsTitlePixelSize
                font.kerning: true
            }

            ToggleSwitch {
                id: accountEnableSwitch

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true
                labelText: JamiStrings.enableAccountDescription

                widthOfSwitch: 60
                heightOfSwitch: 30

                checked: CurrentAccount.enabled
                onSwitchToggled: CurrentAccount.enableAccount(checked)
            }
        }

        ColumnLayout {
            id: userIdentity

            Layout.fillWidth: true
            spacing: JamiTheme.settingsCategorySpacing
            visible: isSIP

            Text {
                id: userIdentityTitle

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true

                text: JamiStrings.identity
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsTitlePixelSize
                font.kerning: true
            }

            SIPUserIdentity {
                id: sipUserIdentity
                itemWidth: root.itemWidth

                Layout.fillWidth: true
            }
        }

        ColumnLayout {
            id: jamiIdentity

            Layout.fillWidth: true
            visible: !isSIP
            spacing: JamiTheme.settingsCategorySpacing

            Text {
                id: jamiIdentityTitle

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true
                text: JamiStrings.jamiIdentity
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsTitlePixelSize
                font.kerning: true
            }

            JamiIdentifier {
                id: jamiIdentifier

                Layout.alignment: Qt.AlignLeft
                Layout.topMargin: 10
                Layout.maximumWidth: Math.min(500, manageAccountColumnLayout.width - JamiTheme.preferredSettingsMarginSize)
            }

            Text {
                id: jamiIdentifierDescription

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true

                text: JamiStrings.usernameAccountDescription
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsDescriptionPixelSize
                font.kerning: true
                lineHeight: JamiTheme.wizardViewTextLineHeight
            }
        }

        ColumnLayout {
            id: linkDevice

            Layout.fillWidth: true
            visible: !isSIP && CurrentAccount.managerUri === ""
            spacing: JamiTheme.settingsCategorySpacing

            Text {
                id: linkTitle

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true

                text: JamiStrings.linkTitle
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsTitlePixelSize
                font.kerning: true
            }

            Text {
                id: linkDescription

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true

                text: JamiStrings.linkDescription
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsDescriptionPixelSize
                font.kerning: true
                lineHeight: JamiTheme.wizardViewTextLineHeight
            }

            NewMaterialButton {
                text: root.inviting ? "正在生成…" : "生成邀请码"
                objectName: "createMemberInviteButton"
                Layout.alignment: Qt.AlignLeft
                implicitHeight: JamiTheme.newMaterialButtonSettingsHeight
                filledButton: true
                enabled: !root.inviting && !root.inviteCode
                onClicked: {
                    root.inviting = true;
                    root.inviteStatus = "";
                    AccountAdapter.requestMemberInvite(LRCInstance.currentAccountId);
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.maximumWidth: 480
                visible: root.inviteStatus.length > 0
                spacing: 8
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: JamiTheme.textColor
                    textFormat: Text.PlainText
                    text: root.inviteStatus
                }
                TextField {
                    Layout.fillWidth: true
                    visible: root.inviteCode.length > 0
                    readOnly: true
                    selectByMouse: true
                    text: root.inviteCode
                }
                RowLayout {
                    visible: root.inviteCode.length > 0
                    NewMaterialButton {
                        text: "复制邀请码"
                        implicitHeight: JamiTheme.newMaterialButtonSettingsHeight
                        onClicked: {
                            UtilsAdapter.setClipboardText(root.inviteCode);
                            root.inviteStatus = "已复制。仅可使用一次，24 小时内有效，请私下分享。";
                        }
                    }
                    NewMaterialButton {
                        text: "关闭"
                        implicitHeight: JamiTheme.newMaterialButtonSettingsHeight
                        onClicked: root.clearInvite()
                    }
                }
            }

            NewMaterialButton {
                text: "设置登录密码"
                objectName: "setupPasswordLoginButton"
                Layout.alignment: Qt.AlignLeft
                implicitHeight: JamiTheme.newMaterialButtonSettingsHeight
                filledButton: true
                enabled: !root.savingLogin
                onClicked: {
                    if (setupPanel.visible) root.resetLogin();
                    else setupPanel.visible = true;
                }
            }
            ColumnLayout {
                id: setupPanel
                visible: false
                Layout.fillWidth: true
                Layout.maximumWidth: 480
                spacing: 10
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: JamiTheme.textColor
                    textFormat: Text.PlainText
                    text: CurrentAccount.registeredName ?
                          "用户名  " + CurrentAccount.registeredName + "\n登录密码用于在其他设备上恢复账户。保存后会将本机加密的身份密钥备份到私有服务器，替换旧的登录密码。原设备的本地密码不变。" :
                          "请先注册用户名并确认账户已连接。"
                }
                TextField {
                    id: currentKey
                    Layout.fillWidth: true
                    visible: CurrentAccount.hasArchivePassword
                    placeholderText: "当前本机账户密码"
                    echoMode: TextInput.Password
                }
                TextField {
                    id: newKey
                    Layout.fillWidth: true
                    placeholderText: "新登录密码，12–128 位英文、数字或符号，不含空格"
                    maximumLength: 128
                    echoMode: TextInput.Password
                }
                TextField {
                    id: repeatKey
                    Layout.fillWidth: true
                    placeholderText: "再次输入登录密码"
                    maximumLength: 128
                    echoMode: TextInput.Password
                }
                NewMaterialButton {
                    text: root.savingLogin ? "正在保存…" : "加密并保存"
                    filledButton: true
                    implicitHeight: JamiTheme.newMaterialButtonSettingsHeight
                    enabled: CurrentAccount.registeredName.length > 0 && !root.savingLogin
                    onClicked: {
                        if (!/^[!-~]{12,128}$/.test(newKey.text)) {
                            loginResult.text = "请输入 12–128 位可见英文字符、数字或符号，不含空格。";
                            return;
                        }
                        if (newKey.text !== repeatKey.text) {
                            loginResult.text = "两次输入的登录密码不一致。";
                            return;
                        }
                        root.savingLogin = true;
                        loginResult.text = "";
                        AccountAdapter.setupPasswordLogin(LRCInstance.currentAccountId, CurrentAccount.registeredName,
                                                          currentKey.visible ? currentKey.text : "", newKey.text);
                        currentKey.clear();
                        newKey.clear();
                        repeatKey.clear();
                    }
                }
                Text {
                    id: loginResult
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: JamiTheme.textColor
                    visible: text.length > 0
                }
            }
            NewMaterialButton {
                id: linkDeviceBtn

                Layout.alignment: Qt.AlignLeft

                implicitHeight: JamiTheme.newMaterialButtonSettingsHeight

                filledButton: true
                iconSource: JamiResources.devices_24dp_svg
                text: JamiStrings.linkNewDevice
                toolTipText: JamiStrings.tipLinkNewDevice

                onClicked: viewCoordinator.presentDialog(appWindow, "settingsview/components/LinkDeviceDialog.qml")
            }
        }

        ColumnLayout {
            id: encryptAccount

            Layout.fillWidth: true
            visible: !isSIP && CurrentAccount.managerUri === ""
            spacing: JamiTheme.settingsCategorySpacing

            Text {
                id: encryptTitle

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true

                text: JamiStrings.encryptTitle
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsTitlePixelSize
                font.kerning: true
            }

            Text {
                id: encryptDescription

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true

                text: JamiStrings.encryptAccountDescription
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsDescriptionPixelSize
                font.kerning: true
                lineHeight: JamiTheme.wizardViewTextLineHeight
            }

            NewMaterialButton {
                id: passwdPushButton

                Layout.alignment: Qt.AlignLeft

                implicitHeight: JamiTheme.newMaterialButtonSettingsHeight

                filledButton: true
                iconSource: JamiResources.password_24dp_svg
                text: CurrentAccount.hasArchivePassword ? JamiStrings.changePassword : JamiStrings.setPassword
                toolTipText: CurrentAccount.hasArchivePassword ? JamiStrings.changeCurrentPassword : JamiStrings.setAPassword

                onClicked: viewCoordinator.presentDialog(appWindow, "commoncomponents/PasswordDialog.qml", {
                                                             "purpose": CurrentAccount.hasArchivePassword ? PasswordDialog.ChangePassword : PasswordDialog.SetPassword
                                                         })
            }
        }

        ColumnLayout {
            id: saveAccount
            width: parent.width
            visible: !isSIP && CurrentAccount.managerUri === ""
            spacing: JamiTheme.settingsCategorySpacing

            Text {
                id: saveTitle

                Layout.alignment: Qt.AlignLeft
                Layout.preferredWidth: parent.width

                text: JamiStrings.saveAccountTitle
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsTitlePixelSize
                font.kerning: true
            }

            Text {
                id: saveDescription

                Layout.alignment: Qt.AlignLeft
                Layout.preferredWidth: parent.width

                text: JamiStrings.saveAccountDescription
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsDescriptionPixelSize
                font.kerning: true
                lineHeight: JamiTheme.wizardViewTextLineHeight
            }

            NewMaterialButton {
                id: btnExportAccount

                Layout.alignment: Qt.AlignLeft

                implicitHeight: JamiTheme.newMaterialButtonSettingsHeight

                filledButton: true
                iconSource: JamiResources.folder_zip_24dp_svg
                toolTipText: JamiStrings.tipBackupAccount
                text: JamiStrings.saveAccountTitle

                onClicked: {
                    var dlg = viewCoordinator.presentDialog(appWindow, "commoncomponents/JamiFileDialog.qml", {
                                                                "title": JamiStrings.backupAccountHere,
                                                                "fileMode": FileDialog.SaveFile,
                                                                "folder": StandardPaths.writableLocation(StandardPaths.DesktopLocation),
                                                                "nameFilters": [JamiStrings.jamiAccountFiles, JamiStrings.allFiles],
                                                                "defaultSuffix": ".jac"
                                                            });
                    dlg.fileAccepted.connect(function (file) {
                        // is there password? If so, go to password dialog, else, go to following directly
                        var exportPath = UtilsAdapter.getAbsPath(file.toString());
                        if (CurrentAccount.hasArchivePassword) {
                            viewCoordinator.presentDialog(appWindow, "commoncomponents/PasswordDialog.qml", {
                                                              "purpose": PasswordDialog.ExportAccount,
                                                              "path": exportPath
                                                          });
                            return;
                        } else if (exportPath.length > 0) {
                            var success = AccountAdapter.model.exportToFile(LRCInstance.currentAccountId, exportPath);
                            viewCoordinator.presentDialog(appWindow, "commoncomponents/SimpleMessageDialog.qml", {
                                                              "title": success ? JamiStrings.success : JamiStrings.error,
                                                              "infoText": success ? JamiStrings.backupSuccessful : JamiStrings.backupFailed,
                                                              "buttonTitles": [JamiStrings.optionOk],
                                                              "buttonStyles": [SimpleMessageDialog.ButtonStyle.TintedBlue],
                                                              "buttonRoles": [DialogButtonBox.AcceptRole]
                                                          });
                        }
                    });
                }
            }
        }

        ColumnLayout {
            id: bannedAccount
            width: parent.width
            visible: !isSIP && CurrentAccount.hasBannedContacts
            spacing: JamiTheme.settingsCategorySpacing

            Text {
                id: bannedAccountTitle

                Layout.alignment: Qt.AlignLeft
                Layout.preferredWidth: parent.width

                text: JamiStrings.blockedContacts
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsTitlePixelSize
                font.kerning: true
            }

            BannedContacts {
                id: bannedContacts
                Layout.fillWidth: true
            }
        }

        ColumnLayout {
            id: manageAccountDeleteColumnLayout
            width: parent.width
            spacing: JamiTheme.settingsCategorySpacing

            Text {
                id: deleteTitle

                Layout.alignment: Qt.AlignLeft
                Layout.preferredWidth: parent.width

                text: JamiStrings.deleteAccountTitle
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap

                font.pixelSize: JamiTheme.settingsTitlePixelSize
                font.kerning: true
            }

            Text {
                id: deleteDescription

                Layout.alignment: Qt.AlignLeft
                Layout.fillWidth: true

                text: JamiStrings.deleteAccountInfo
                color: JamiTheme.textColor
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                visible: !root.isSIP

                font.pixelSize: JamiTheme.settingsDescriptionPixelSize
                font.kerning: true
                lineHeight: JamiTheme.wizardViewTextLineHeight
            }

            NewMaterialButton {
                id: deleteAccountPushButton

                Layout.alignment: Qt.AlignLeft
                Layout.rightMargin: JamiTheme.preferredMarginSize

                implicitHeight: JamiTheme.newMaterialButtonSettingsHeight

                filledButton: true

                color: JamiTheme.buttonTintedRed
                iconSource: JamiResources.delete_forever_24dp_svg
                text: JamiStrings.deleteAccount

                onClicked: {
                    var dlg = viewCoordinator.presentDialog(appWindow, "commoncomponents/DeleteAccountDialog.qml", {
                                                                "isSIP": CurrentAccount.type === Profile.Type.SIP
                                                            });
                    dlg.accepted.connect(navigateToMainView);
                }
            }
        }
    }
}

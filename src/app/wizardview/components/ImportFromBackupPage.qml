/*
* Copyright (C) 2021-2026 Savoir-faire Linux Inc.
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
import Qt.labs.platform
import net.jami.Models 1.1
import net.jami.Adapters 1.1
import net.jami.Constants 1.1
import "../../commoncomponents"

Rectangle {
    id: root

    property int preferredHeight: importFromBackupPageColumnLayout.implicitHeight + 2
                                  * JamiTheme.preferredMarginSize

    property string fileImportBtnText: JamiStrings.archive
    readonly property bool loginMode: JamiQmlUtils.passwordLogin
    property string filePath: ""
    property string errorText: ""
    property bool spinnerTriggered: false

    signal showThisPage

    function clearAllTextFields() {
        loginName.clear();
        loginKey.clear();
        spinnerTriggered = false;
        filePath = "";
        errorText = "";
        fileImportBtnText = JamiStrings.selectArchiveFile;
    }

    function errorOccurred(errorMessage) {
        spinnerTriggered = false;
        errorText = loginMode ? "登录失败，请检查用户名、密码、网络，以及原设备是否已启用密码登录。" : errorMessage;
    }

    Connections {
        target: WizardViewStepModel

        function onMainStepChanged() {
            if (WizardViewStepModel.mainStep === WizardViewStepModel.MainSteps.AccountCreation
                    && WizardViewStepModel.accountCreationOption
                    === WizardViewStepModel.AccountCreationOption.ImportFromBackup) {
                clearAllTextFields();
                root.showThisPage();
            }
        }
    }

    color: JamiTheme.secondaryBackgroundColor

    ColumnLayout {
        id: importFromBackupPageColumnLayout

        spacing: JamiTheme.wizardViewPageLayoutSpacing

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter

        width: Math.max(508, root.width - 100)

        Text {

            text: root.loginMode ? "用户名和密码登录" : JamiStrings.importFromArchiveBackup
            Layout.alignment: Qt.AlignCenter
            Layout.topMargin: JamiTheme.preferredMarginSize
            Layout.preferredWidth: Math.min(360, root.width - JamiTheme.preferredMarginSize * 2)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            color: JamiTheme.textColor
            font.pixelSize: JamiTheme.wizardViewTitleFontPixelSize
            wrapMode: Text.WordWrap
        }

        Text {

            text: root.loginMode ? "请先在原设备的管理账户中设置登录密码。登录后，此密码也用于保护新设备的本地账户备份。" : JamiStrings.importFromArchiveBackupDescription
            Layout.alignment: Qt.AlignCenter
            Layout.topMargin: JamiTheme.wizardViewDescriptionMarginSize
            Layout.preferredWidth: Math.min(400, root.width - JamiTheme.preferredMarginSize * 2)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: JamiTheme.textColor

            font.pixelSize: JamiTheme.wizardViewDescriptionFontPixelSize
            wrapMode: Text.WordWrap
            lineHeight: JamiTheme.wizardViewTextLineHeight
        }

        NewMaterialButton {
            id: fileImportBtn
            visible: !root.loginMode

            objectName: "fileImportBtn"

            Layout.alignment: Qt.AlignCenter
            Layout.topMargin: JamiTheme.wizardViewBlocMarginSize

            implicitHeight: JamiTheme.newMaterialButtonSetupHeight

            outlinedButton: true
            text: fileImportBtnText
            toolTipText: JamiStrings.importAccountArchive

            focus: visible

            onClicked: {
                errorText = "";
                var dlg = viewCoordinator.presentDialog(appWindow,
                                                        "commoncomponents/JamiFileDialog.qml", {
                                                            "title": JamiStrings.openFile,
                                                            "fileMode": JamiFileDialog.OpenFile,
                                                            "folder": StandardPaths.writableLocation(
                                                                          StandardPaths.HomeLocation)
                                                                      + "/Desktop",
                                                            "nameFilters":
                                                                [JamiStrings.jamiAccountFiles,
                                                                JamiStrings.allFiles]
                                                        });
                dlg.fileAccepted.connect(function (file) {
                    filePath = file;
                    if (file.length !== "") {
                        fileImportBtnText = UtilsAdapter.toFileInfoName(file);
                        passwordFromBackupEdit.forceActiveFocus();
                    } else {
                        fileImportBtnText = JamiStrings.archive;
                    }
                });
                dlg.rejected.connect(function () {
                    fileImportBtn.forceActiveFocus();
                });
            }
        }

        Text {
            visible: !root.loginMode
            text: JamiStrings.passwordArchive
            Layout.alignment: Qt.AlignCenter
            Layout.topMargin: JamiTheme.wizardViewBlocMarginSize
            Layout.preferredWidth: Math.min(350, root.width - JamiTheme.preferredMarginSize * 2)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: JamiTheme.textColor

            font.pixelSize: JamiTheme.wizardViewDescriptionFontPixelSize
            wrapMode: Text.WordWrap
            lineHeight: JamiTheme.wizardViewTextLineHeight
        }

        PasswordTextEdit {
            id: passwordFromBackupEdit
            visible: !root.loginMode

            objectName: "passwordFromBackupEdit"

            Layout.alignment: Qt.AlignCenter
            Layout.topMargin: JamiTheme.wizardViewMarginSize
            Layout.maximumWidth: Math.min(440, root.width - JamiTheme.preferredMarginSize * 2)

            placeholderText: JamiStrings.enterPassword
        }

        TextField {
            id: loginName
            visible: root.loginMode
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: Math.min(380, root.width - 32)
            maximumLength: 32
            placeholderText: "用户名"
            onAccepted: loginKey.forceActiveFocus()
        }
        TextField {
            id: loginKey
            visible: root.loginMode
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: Math.min(380, root.width - 32)
            echoMode: TextInput.Password
            maximumLength: 128
            placeholderText: "登录密码"
            onAccepted: if (connectBtn.enabled) connectBtn.clicked()
        }
        TextField {
            id: backupInvite
            visible: !root.loginMode
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: Math.min(440, root.width - 32)
            placeholderText: "未加入的旧账号请填邀请码，已有成员留空"
            maximumLength: 60
            echoMode: TextInput.Password
        }

        NewMaterialButton {
            id: connectBtn

            objectName: "importFromBackupPageConnectBtn"

            Layout.alignment: Qt.AlignCenter
            Layout.bottomMargin: errorLabel.visible ? 0 : JamiTheme.wizardViewPageBackButtonMargins
            Layout.topMargin: JamiTheme.wizardViewBlocMarginSize

            implicitHeight: JamiTheme.newMaterialButtonSetupHeight

            filledButton: true
            text: root.loginMode ? "登录" : JamiStrings.importButton
            enabled: !root.spinnerTriggered && (root.loginMode ?
                     /^[a-z0-9-]{3,32}$/.test(loginName.text.trim().toLowerCase()) && loginKey.text.length >= 12 :
                     filePath.length > 0 && errorText.length === 0)

            onClicked: {
                if (root.loginMode) {
                    root.spinnerTriggered = true;
                    root.errorText = "";
                    AccountAdapter.createJamiAccount({"archivePath": "lq-login:" + loginName.text.trim().toLowerCase(),
                                                       "password": loginKey.text});
                    loginKey.clear();
                    return;
                }
                if (connectBtn.focus)
                    fileImportBtn.forceActiveFocus();
                root.spinnerTriggered = true;
                WizardViewStepModel.accountCreationInfo = JamiQmlUtils.setUpAccountCreationInputPara({
                        "inviteCode": backupInvite.text.toLowerCase().replace(/[-\s]/g, ""),
                        "archivePath": UtilsAdapter.getAbsPath(filePath),
                        "password": passwordFromBackupEdit.modifiedTextFieldContent
                    });
                WizardViewStepModel.nextStep();
            }
        }

        Button {
            id: spinnerIcon

            Layout.alignment: Qt.AlignHCenter

            padding: 0

            icon.width: JamiTheme.iconButtonMedium
            icon.height: JamiTheme.iconButtonMedium
            icon.source: JamiResources.jami_rolling_spinner_gif
            icon.color: JamiTheme.tintedBlue

            visible: root.spinnerTriggered

            background: null
            enabled: false

            RotationAnimator {
                id: rotationAnimator
                target: spinnerIcon
                running: root.spinnerTriggered
                from: 0
                to: 360
                duration: 1000
                loops: Animation.Infinite
            }
        }

        Label {
            id: errorLabel

            objectName: "errorLabel"

            Layout.alignment: Qt.AlignCenter
            Layout.bottomMargin: JamiTheme.wizardViewPageBackButtonMargins

            visible: errorText.length !== 0

            text: errorText
            font.pixelSize: JamiTheme.textEditError
            color: JamiTheme.redColor
        }
    }

    NewIconButton {
        id: backButton
        QWKSetParentHitTestVisible {}

        objectName: "importFromBackupPageBackButton"

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 20

        visible: !root.spinnerTriggered

        iconSize: JamiTheme.iconButtonMedium
        iconSource: JamiResources.bidirectional_arrow_back_24dp_svg
        toolTipText: JamiStrings.back

        onClicked: WizardViewStepModel.previousStep()
    }
}

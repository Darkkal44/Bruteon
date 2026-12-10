import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Rectangle {
    id: passwordDialogOverlay
    anchors.fill: parent
    radius: Theme.rCard
    color: Theme.withAlpha(Theme.shadow, 0.45)
    visible: opacity > 0
    opacity: panel.passwordSheetVisible ? 1.0 : 0.0

    // Config
    required property var panel
    property alias passField: passBox.input
    property alias ssidField: ssidBox.input

    Behavior on opacity { NumberAnimation { duration: Theme.durMed } }

    function dismiss() {
        passBox.text = "";
        ssidBox.text = "";
        passBox.revealed = false;
        panel.passwordSheetVisible = false;
    }

    function submit() {
        var ssid = panel.hiddenMode ? ssidBox.text.trim() : panel.selectedSsid;
        var pass = passBox.text;
        if (ssid === "") {
            panel.passwordError = "Enter the network name.";
            return;
        }
        if (pass !== "" && pass.length < 8) {
            panel.passwordError = "Wi-Fi passwords are at least 8 characters.";
            return;
        }
        if (!panel.hiddenMode && pass === "") {
            panel.passwordError = "Enter the password.";
            return;
        }
        var hidden = panel.hiddenMode;
        dismiss();
        panel.connectToWifi(ssid, pass, hidden);
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: passwordDialogOverlay.dismiss()
    }

    Item {
        anchors.centerIn: parent
        width: parent.width - 36
        height: sheetCol.implicitHeight + Theme.spLg * 2
        scale: panel.passwordSheetVisible ? 1 : 0.96
        Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }

        KeycapShadow {
            offset: 4
            radius: Theme.rPanel
        }

        Rectangle {
            id: passCard
            anchors.fill: parent
            radius: Theme.rPanel
            color: Theme.base
            border.color: Theme.lineOuter
            border.width: 2.0

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: sheetCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spLg
                spacing: Theme.spMd

                ColumnLayout {
                    spacing: 2
                    Layout.fillWidth: true

                    Text {
                        text: panel.hiddenMode ? "Join Hidden Network" : "Connect to Network"
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsTitle
                        color: Theme.ink
                    }
                    Text {
                        text: panel.hiddenMode ? "Enter the exact network name and password" : panel.selectedSsid
                        font.family: Theme.font
                        font.pixelSize: Theme.fsBody
                        color: Theme.ink
                        opacity: Theme.muted
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                Field {
                    id: ssidBox
                    visible: panel.hiddenMode
                    placeholder: "Network name (SSID)"
                    onAccepted: passBox.input.forceActiveFocus()
                    onEdited: panel.passwordError = ""
                }

                Field {
                    id: passBox
                    secret: true
                    placeholder: panel.hiddenMode ? "Password (blank if open)" : "Password"
                    trailingIcon: revealed ? "󰈉" : "󰈈"
                    invalid: panel.passwordError !== ""
                    onTrailingClicked: revealed = !revealed
                    onAccepted: passwordDialogOverlay.submit()
                    onEdited: panel.passwordError = ""
                    input.Keys.onEscapePressed: passwordDialogOverlay.dismiss()
                }

                Text {
                    Layout.fillWidth: true
                    visible: panel.passwordError !== ""
                    text: "󰀦  " + panel.passwordError
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsSmall
                    color: Theme.rose
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spMd

                    KeycapButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: Theme.rCard
                        text: "Cancel"
                        textSize: Theme.fsBody
                        color: Theme.container
                        onClicked: passwordDialogOverlay.dismiss()
                    }

                    KeycapButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: Theme.rCard
                        text: "Connect"
                        textSize: Theme.fsBody
                        color: Theme.peach
                        onClicked: passwordDialogOverlay.submit()
                    }
                }
            }
        }
    }
}

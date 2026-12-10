import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Rectangle {
    id: forgetDialogOverlay
    anchors.fill: parent
    radius: Theme.rCard
    color: Theme.withAlpha("#000000", 0.45)
    visible: panel.forgetDialogVisible
    opacity: panel.forgetDialogVisible ? 1.0 : 0.0

    // Config
    required property var panel

    Behavior on opacity { NumberAnimation { duration: Theme.durMed } }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: panel.forgetDialogVisible = false
    }

    Item {
        anchors.centerIn: parent
        width: parent.width - 36
        height: 165

        KeycapShadow {
            offset: 4
            radius: Theme.rPanel
        }

        Rectangle {
            id: forgetCard
            anchors.fill: parent
            radius: Theme.rPanel
            color: Theme.base
            border.color: Theme.lineOuter
            border.width: 2.0

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spLg
                spacing: Theme.spMd

                ColumnLayout {
                    spacing: Theme.spXs
                    Layout.fillWidth: true

                    Text {
                        text: "Forget Network?"
                        font.family: Theme.font
                        font.weight: Font.Bold
                        font.pixelSize: Theme.fsHeading
                        color: Theme.ink
                    }
                    Text {
                        text: "Remove '" + panel.selectedSsid + "' and delete saved credentials."
                        font.family: Theme.font
                        font.pixelSize: Theme.fsBody
                        color: Theme.ink
                        opacity: 0.6
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spMd

                    KeycapButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: Theme.rCard
                        text: "Cancel"
                        textSize: 12
                        color: Theme.container
                        onClicked: panel.forgetDialogVisible = false
                    }

                    KeycapButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: Theme.rCard
                        text: "Forget"
                        textSize: 12
                        color: Theme.rose
                        onClicked: {
                            panel.forgetWifi(panel.selectedSsid);
                            panel.forgetDialogVisible = false;
                        }
                    }
                }
            }
        }
    }
}

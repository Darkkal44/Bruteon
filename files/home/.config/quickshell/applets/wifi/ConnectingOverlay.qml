import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Rectangle {
    anchors.fill: parent
    radius: Theme.rCard
    color: Theme.base
    border.color: Theme.lineOuter
    border.width: 2.0
    visible: panel.isConnecting
    opacity: panel.isConnecting ? 1.0 : 0.0

    // Config
    required property var panel

    Behavior on opacity { NumberAnimation { duration: Theme.durMed } }

    MouseArea { anchors.fill: parent }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theme.spXl

        Item {
            Layout.alignment: Qt.AlignHCenter
            width: 60; height: 60

            KeycapShadow {
                offset: 3
                radius: Theme.rPanel
            }

            Rectangle {
                id: fill23
                anchors.fill: parent
                radius: Theme.rPanel
                color: Theme.peach
                border.color: Theme.lineOuter
                border.width: 2.0

                Text {
                    anchors.centerIn: parent
                    text: "󰤨"
                    font.family: Theme.font
                    font.pixelSize: 26
                    font.weight: Font.Bold
                    color: Theme.textOn(fill23.color)
                }
            }
        }

        ColumnLayout {
            spacing: Theme.spXs
            Layout.alignment: Qt.AlignHCenter

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Connecting…"
                font.family: Theme.font
                font.weight: Font.Bold
                font.pixelSize: Theme.fsHeading
                color: Theme.ink
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: panel.selectedSsid
                font.family: Theme.font
                font.pixelSize: Theme.fsTitle
                color: Theme.ink
                opacity: 0.6
            }
        }

        KeycapButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Theme.spSm
            width: 90; height: 30
            text: "Cancel"
            textSize: Theme.fsSmall
            color: Theme.container
            onClicked: panel.cancelConnect()
        }
    }
}

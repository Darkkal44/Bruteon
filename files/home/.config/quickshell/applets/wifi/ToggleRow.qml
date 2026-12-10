import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
RowLayout {
    Layout.fillWidth: true
    spacing: Theme.spSm

    // Config
    required property var panel

    Item {
        Layout.fillWidth: true
        height: 38

        KeycapShadow {
            offset: 2
            radius: Theme.rCard
        }

        Rectangle {
            id: powerCard
            anchors.fill: parent
            radius: Theme.rCard
            color: panel.wifiEnabled ? Theme.mint : (powerMouse.containsMouse ? Theme.peach : Theme.base)
            border.color: Theme.line
            border.width: 1.5

            transform: Translate {
                x: powerMouse.pressed ? 2 : (powerMouse.containsMouse ? -1 : 0)
                y: powerMouse.pressed ? 2 : (powerMouse.containsMouse ? -1 : 0)
                Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                Behavior on y { NumberAnimation { duration: Theme.durInstant } }
            }

            // Power
            Row {
                anchors.centerIn: parent
                spacing: Theme.spSm

                Text {
                    text: panel.wifiEnabled ? "󰖩" : "󰖪"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: 12
                    color: Theme.textOn(powerCard.color)
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -0.5
                }

                Text {
                    text: panel.wifiEnabled ? "Wi-Fi: ON" : "Wi-Fi: OFF"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsBody
                    color: Theme.textOn(powerCard.color)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            MouseArea {
                id: powerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: panel.toggleWifi(!panel.wifiEnabled)
            }
        }
    }

    Item {
        Layout.fillWidth: true
        height: 38

        KeycapShadow {
            offset: 2
            radius: Theme.rCard
        }

        // Scan
        Rectangle {
            id: scanCard
            anchors.fill: parent
            radius: Theme.rCard
            color: panel.isScanning ? Theme.lavender : (scanMouse.containsMouse ? Theme.peach : Theme.base)
            border.color: Theme.line
            border.width: 1.5

            SequentialAnimation on color {
                running: panel.isScanning
                loops: Animation.Infinite
                ColorAnimation { to: Theme.lavender; duration: 750; easing.type: Easing.InOutSine }
                ColorAnimation { to: Theme.container; duration: 750; easing.type: Easing.InOutSine }
            }

            transform: Translate {
                x: scanMouse.pressed ? 2 : (scanMouse.containsMouse ? -1 : 0)
                y: scanMouse.pressed ? 2 : (scanMouse.containsMouse ? -1 : 0)
                Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                Behavior on y { NumberAnimation { duration: Theme.durInstant } }
            }

            // Content
            Row {
                anchors.centerIn: parent
                spacing: Theme.spSm

                Text {
                    id: scanIcon
                    text: "󰍉"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: 13
                    color: Theme.textOn(scanCard.color)
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -0.5
                }

                Text {
                    text: panel.isScanning ? "Scanning..." : "Scan Nearby"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsBody
                    color: Theme.textOn(scanCard.color)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            MouseArea {
                id: scanMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: panel.wifiEnabled
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    panel.rescan();
                }
            }
        }
    }

    // Hidden
    KeycapButton {
        Layout.preferredWidth: 38
        Layout.preferredHeight: 38
        width: 38; height: 38
        radius: Theme.rCard
        shadowOffset: 2
        icon: "󰐕"
        iconSize: 15
        color: Theme.base
        hoverColor: Theme.peach
        enabled: panel.wifiEnabled
        opacity: enabled ? 1 : Theme.faint
        onClicked: panel.askHidden()
    }
}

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
            color: panel.btPowered ? Theme.mint : (powerMouse.containsMouse ? Theme.peach : Theme.base)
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
                    text: panel.btPowered ? "󰂯" : "󰂲"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: 12
                    color: Theme.textOn(powerCard.color)
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -0.5
                }

                Text {
                    text: panel.btPowered ? "Bluetooth: ON" : "Bluetooth: OFF"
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
                onClicked: {
                    if (panel.adapter) {
                        var newState = !panel.adapter.enabled;
                        panel.adapter.enabled = newState;
                        if (newState) panel.startScan();
                        else panel.stopScan();
                    }
                }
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
            color: panel.btDiscovering ? Theme.lavender : (scanMouse.containsMouse ? Theme.peach : Theme.base)
            border.color: Theme.line
            border.width: 1.5

            SequentialAnimation on color {
                running: panel.btDiscovering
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
                    text: panel.btDiscovering ? "󰂰" : "󰍉"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: 13
                    color: Theme.textOn(scanCard.color)
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -0.5
                }

                Text {
                    text: panel.btDiscovering ? "Scanning..." : "Scan Nearby"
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
                enabled: panel.btPowered
                cursorShape: Qt.PointingHandCursor
                onClicked: panel.toggleScan()
            }
        }
    }
}

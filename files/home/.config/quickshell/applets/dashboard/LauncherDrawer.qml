import QtQuick
import QtQuick.Controls
import Quickshell
import "../../components"
import "../../services"

// Root
Item {
    id: launcherDrawer
    width: 170
    height: 278

    // Config
    required property var dash


    KeycapShadow {
        offset: 3
        radius: Theme.rCard
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.line
        border.width: 1.5

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spMd
            spacing: Theme.spSm

            // Apps
            Repeater {
                model: [
                    { icon: "󰈹", name: "Firefox", cmd: "firefox", iconColor: Theme.rose },
                    { icon: "󰞷", name: "Terminal", cmd: "alacritty -e fish", iconColor: Theme.mint },
                    { icon: "󰉋", name: "Files", cmd: "thunar", iconColor: Theme.peach },
                    { icon: "󰓇", name: "Music", cmd: "alacritty -e ncmpcpp", iconColor: Theme.mint },
                    { icon: "󰏫", name: "Neovim", cmd: "alacritty -e nvim", iconColor: Theme.lavender },
                    { icon: "󰺢", name: "Visualizer", cmd: "alacritty -e cava", iconColor: Theme.lavender }
                ]

                delegate: Item {
                    id: appRow
                    width: 146; height: 34

                    property bool isHovered: rowMouse.containsMouse

                    KeycapShadow {
                        target: rowPlate
                        offset: 2
                        radius: Theme.rCard
                    }

                    Rectangle {
                        id: rowPlate
                        anchors.fill: parent
                        radius: Theme.rCard
                        color: Theme.base
                        border.color: Theme.line
                        border.width: 1.5

                        transform: Translate {
                            x: rowMouse.pressed ? 2 : (appRow.isHovered ? -2 : 0)
                            y: rowMouse.pressed ? 2 : (appRow.isHovered ? -2 : 0)

                            Behavior on x { NumberAnimation { duration: Theme.durInstant; easing.type: Easing.OutCubic } }
                            Behavior on y { NumberAnimation { duration: Theme.durInstant; easing.type: Easing.OutCubic } }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.rCard
                            color: modelData.iconColor
                            opacity: rowMouse.pressed ? 0.25 : (appRow.isHovered ? 0.12 : 0.0)
                            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spMd
                            spacing: Theme.spSm

                            Text {
                                text: modelData.icon
                                font.family: Theme.font
                                font.pixelSize: 15
                                color: Theme.isDark ? modelData.iconColor : Qt.darker(modelData.iconColor, 1.45)
                                anchors.verticalCenter: parent.verticalCenter
                                scale: appRow.isHovered ? 1.2 : 1.0
                                rotation: appRow.isHovered ? -8 : 0

                                Behavior on scale { NumberAnimation { duration: Theme.durFast } }
                                Behavior on rotation { NumberAnimation { duration: Theme.durFast } }
                            }

                            Text {
                                text: modelData.name
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: Theme.ink
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                launcherDrawer.dash.closePanel();
                                Quickshell.execDetached(["sh", "-c", modelData.cmd]);
                            }
                        }
                    }
                }
            }
        }
    }
}

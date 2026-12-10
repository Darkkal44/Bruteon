import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import Quickshell.Hyprland
import "../../components"
import "../../services"

// Root
Item {
    id: systemSpecs
    width: 254
    height: 232

    // Config
    required property var dash


    KeycapShadow {
        offset: 1.5
        radius: Theme.rCard
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.line
        border.width: 1.5

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spMd
            spacing: Theme.spSm

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "󰇄"
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.ink
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "System Specs"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsBody
                    color: Theme.ink
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1.5
                color: Theme.ink
                opacity: 0.25
            }

            Grid {
                id: specGrid
                Layout.fillWidth: true
                columns: 2
                spacing: 6

                Repeater {
                    model: [
                        { label: "OS", val: dash.sysOs, icon: "󰣇", color: Theme.peach, cmd: "alacritty -e sh -c 'fastfetch; read -r _'" },
                        { label: "WM", val: "Hyprland", icon: "󱂬", color: Theme.lavender, cmd: "alacritty -e nvim ~/.config/hypr/hyprland.lua" },
                        { label: "Shell", val: dash.sysShell, icon: "󰞷", color: Theme.mint, cmd: "alacritty -e fish" },
                        { label: "Host", val: dash.sysHost, icon: "󰇄", color: Theme.rose, cmd: "" },
                        { label: "Uptime", val: dash.uptimeStr, icon: "󰅐", color: Theme.peach, cmd: "" },
                        { label: "Packages", val: dash.pacmanPkgs, icon: "󰏖", color: Theme.mint, cmd: "alacritty -e sh -c 'yay || { echo; echo Failed. Press Enter to close.; read -r _; }'" }
                    ]

                    delegate: Item {
                        id: specItemWrapper
                        width: (specGrid.width - 6) / 2
                        height: 44
                        property bool isHovered: specMouse.containsMouse

                        KeycapShadow {
                            target: specPlate
                            offset: 1
                            radius: Theme.rChip
                        }

                        Rectangle {
                            id: specPlate
                            anchors.fill: parent
                            radius: Theme.rChip
                            color: Theme.base
                            border.color: Theme.line
                            border.width: 1.2

                            transform: Translate {
                                x: specMouse.pressed ? 2 : (specItemWrapper.isHovered ? -1 : 0)
                                y: specMouse.pressed ? 2 : (specItemWrapper.isHovered ? -1 : 0)
                                Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                                Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spSm; anchors.rightMargin: Theme.spSm
                                spacing: 6

                                Rectangle {
                                    id: fill18
                                    width: 22; height: 22
                                    radius: Theme.rChip
                                    color: modelData.color
                                    Layout.alignment: Qt.AlignVCenter

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.icon
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                        color: Theme.textOn(fill18.color)
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    Text {
                                        text: modelData.label
                                        font.family: Theme.fontMedium; font.weight: Font.Medium
                                        font.pixelSize: Theme.fsCaption
                                        color: Theme.ink
                                        opacity: Theme.muted
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.val
                                        font.family: Theme.fontBold; font.weight: Font.Bold
                                        font.pixelSize: Theme.fsSmall
                                        color: Theme.ink
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MouseArea {
                                id: specMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: modelData.cmd !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (modelData.cmd !== "") {
                                        dash.closePanel();
                                        Quickshell.execDetached(["sh", "-c", modelData.cmd]);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

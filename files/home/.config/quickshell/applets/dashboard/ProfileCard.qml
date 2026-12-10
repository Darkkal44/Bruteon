import QtQuick
import QtQuick.Controls
import Quickshell
import Qt5Compat.GraphicalEffects
import "../../components"
import "../../services"

// Root
Item {
    id: profileCard
    width: 170
    height: 190

    // Config
    required property var dash
    signal avatarRequested()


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
            anchors.top: parent.top
            anchors.topMargin: Theme.spLg
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Item {
                id: avatarContainer
                width: 68; height: 68
                anchors.horizontalCenter: parent.horizontalCenter

                KeycapShadow {
                    target: avatarPlate
                    offset: 3
                    radius: Theme.rPanel
                }

                Rectangle {
                    id: avatarPlate
                    anchors.fill: parent
                    radius: Theme.rPanel
                    color: avatarImg.status === Image.Ready ? Theme.line : Theme.base

                    layer.enabled: !Theme.software
                    layer.effect: OpacityMask {
                        maskSource: Rectangle {
                            width: avatarPlate.width
                            height: avatarPlate.height
                            radius: Theme.rPanel
                        }
                    }

                    Image {
                        id: avatarImg
                        anchors.fill: parent
                        anchors.margins: 1.5
                        source: dash.avatarLocalPath + "?v=" + dash.avatarVersion
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "👤"
                        font.family: Theme.font
                        font.pixelSize: 24
                        visible: avatarImg.status !== Image.Ready
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: Theme.ink
                        opacity: avatarMouse.containsMouse ? 0.45 : 0.0
                        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                        Text {
                            anchors.centerIn: parent
                            text: "󰏫"
                            font.family: Theme.font
                            font.pixelSize: 14
                            color: Theme.base
                        }
                    }

                    MouseArea {
                        id: avatarMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: profileCard.avatarRequested()
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.rPanel
                    color: "transparent"
                    border.color: Theme.line
                    border.width: 1.5
                }
            }

            Text {
                text: Quickshell.env("USER") || "User"
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsTitle
                color: Theme.ink
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Text {
                text: (Quickshell.env("USER") || "user") + "@" + dash.sysHost
                font.family: Theme.fontMedium; font.weight: Font.Medium
                font.pixelSize: Theme.fsCaption
                color: Theme.ink
                opacity: Theme.muted
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }

        // Toolbar
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: toolbar.top
            anchors.bottomMargin: 10
            anchors.leftMargin: Theme.spMd
            anchors.rightMargin: Theme.spMd
            height: 1.5
            color: Theme.line
            opacity: 0.18
        }

        Row {
            id: toolbar
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spMd
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spSm

            Repeater {
                model: [
                    { icon: "theme", act: "theme" },
                    { icon: "󰸉", act: "wallpaper" },
                    { icon: "󰒓", act: "settings" }
                ]
                delegate: KeycapButton {
                    required property var modelData
                    width: 40; height: 26
                    radius: Theme.rChip
                    shadowOffset: 1.5
                    icon: modelData.act === "theme" ? (Theme.isDark ? "󰖔" : "󰖨") : modelData.icon
                    iconSize: 12
                    hoverColor: Theme.peach
                    onClicked: {
                        if (modelData.act === "theme") { Settings.toggleDark(); return; }
                        dash.closePanel();
                        if (modelData.act === "wallpaper") AppState.wallpaperOpen = true;
                        else AppState.settingsOpen = true;
                    }
                }
            }
        }
    }
}

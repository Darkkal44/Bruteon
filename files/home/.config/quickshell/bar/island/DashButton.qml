import QtQuick
import QtQuick.Controls
import Quickshell
import Qt5Compat.GraphicalEffects
import "../../components"
import "../../services"

// Root
Item {
    id: mainIconWrapper
    width: 30
    height: 28
    anchors.verticalCenter: parent.verticalCenter
    x: 7
    opacity: Math.min(1, host.dashOpacity)
    scale: 0.9 + 0.1 * host.dashOpacity
    visible: opacity > 0.0

    // Config
    required property var host
    readonly property bool open: AppState.dashboardOpen
    readonly property bool keyed: open || !host.isMainIdle
    property real pop: keyed ? 1 : 0
    Behavior on pop { NumberAnimation { duration: mainIconWrapper.keyed ? 260 : 200; easing.type: Easing.OutCubic } }


    KeycapShadow {
        target: dashFace
        offset: 3 * mainIconWrapper.pop
        opacity: Math.min(1, mainIconWrapper.pop * 6)
        radius: Theme.rChip
    }

    Rectangle {
        id: dashFace
        anchors.fill: parent
        radius: Theme.rChip
        color: mainIconWrapper.open ? Theme.peach : Theme.base
        border.color: Theme.withAlpha(Theme.line, Math.min(1, mainIconWrapper.pop * 2))
        border.width: 1.5
        clip: true

        scale: dashMouse.pressed ? 0.94 : (dashMouse.containsMouse ? 1.04 : 1.0)
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Theme.durMed } }

        // Thumbnail
        Item {
            id: dashThumbWrapper
            anchors.fill: parent
            opacity: (!mainIconWrapper.open && !host.isMainIdle && host.smoothMusicActive && MediaService.artUrl !== "") ? 0.50 : 0.0
            visible: opacity > 0.0
            Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

            layer.enabled: !Theme.software
            layer.smooth: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: dashThumbWrapper.width
                    height: dashThumbWrapper.height
                    radius: Theme.rChip
                }
            }

            Image {
                anchors.fill: parent
                source: MediaService.artUrl
                sourceSize: Qt.size(512, 512)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.base
                opacity: 0.40
            }
        }

        // Glyph
        Item {
            id: glyph
            anchors.centerIn: parent
            width: 12
            height: 12
            property color tint: mainIconWrapper.open ? Theme.textOn(Theme.peach) : Theme.ink
            Behavior on tint { ColorAnimation { duration: Theme.durMed } }

            Rectangle { x: 0; y: 0; width: 5; height: 7; color: glyph.tint }
            Rectangle { x: 0; y: 9; width: 5; height: 3; color: glyph.tint }
            Rectangle { x: 7; y: 0; width: 5; height: 3; color: glyph.tint }
            Rectangle { x: 7; y: 5; width: 5; height: 7; color: glyph.tint }
        }

        MouseArea {
            id: dashMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                AppState.dashboardOpen = !AppState.dashboardOpen;
            }
        }
    }
}

import QtQuick
import "../../components"
import "../../services"

Item {
    id: tile
    property real value: 0
    property color tint: Theme.peach
    property string icon: ""
    property bool dim: false
    property bool dragging: drag.pressed
    signal moved(real v)
    signal iconClicked()

    width: 62
    height: 86

    KeycapShadow { offset: 2; radius: Theme.rCard }

    Rectangle {
        id: body
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.well
        border.color: Theme.line
        border.width: 1.5
    }

    Item {
        anchors.fill: parent
        anchors.margins: 2
        clip: true

        Rectangle {
            id: fill
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.height * Math.max(0, Math.min(1, tile.value))
            radius: Math.max(0, Math.min(Theme.rCard - 2, height / 2))
            color: tile.dim ? Theme.line : tile.tint
            opacity: tile.dim ? 0.4 : (drag.containsMouse || drag.pressed ? 1 : 0.9)
            Behavior on height { enabled: !drag.pressed; NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function at(m) { tile.moved(1.0 - Math.max(0, Math.min(1, m.y / height))); }
        onPressed: (m) => at(m)
        onPositionChanged: (m) => { if (pressed) at(m); }
        onWheel: (w) => tile.moved(tile.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))
    }

    Item {
        id: chip
        x: 7; y: 7
        width: 22; height: 22

        KeycapShadow { offset: chipMouse.pressed ? 0.5 : 1.5; radius: Theme.rChip }

        Rectangle {
            id: chipFace
            anchors.fill: parent
            anchors.topMargin: chipMouse.pressed ? 1 : 0
            radius: Theme.rChip
            color: Theme.base
            border.color: Theme.line; border.width: 1.2

            Text {
                anchors.centerIn: parent
                text: tile.icon
                font.family: Theme.font
                font.pixelSize: 11
                color: Theme.ink
            }
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.iconClicked()
        }
    }

    Text {
        x: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        text: tile.dim ? "off" : Math.round(tile.value * 100)
        font.family: Theme.fontBold; font.weight: Font.Bold
        font.pixelSize: 20
        color: Theme.textOn(tile.value > 0.28 && !tile.dim ? tile.tint : Theme.well)
    }
}

import QtQuick
import qs.services

// Keycap
Item {
    id: cap

    property color color: Theme.base
    property real radius: Theme.rPanel
    property real depth: 5
    property real push: 0
    property real borderWidth: 2.5
    readonly property real d: depth * Theme.shadowScale
    readonly property color ink: Theme.textOn(face.color)
    default property alias content: face.data

    // Shadow
    Rectangle {
        x: cap.d
        y: cap.d
        width: cap.width
        height: cap.height
        radius: cap.radius
        color: Theme.shadow
    }

    // Face
    Rectangle {
        id: face
        x: cap.d * cap.push
        y: cap.d * cap.push
        width: cap.width
        height: cap.height
        radius: cap.radius
        color: cap.color
        border.color: Theme.line
        border.width: cap.borderWidth

        Behavior on color { ColorAnimation { duration: Theme.durFast } }
    }
}

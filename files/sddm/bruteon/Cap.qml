import QtQuick

// Keycap
Item {
    id: cap

    property color color: "#222222"
    property color line: "#444444"
    property color shadow: "#050403"
    property real radius: 14
    property real depth: 5
    property real push: 0
    property real borderWidth: 2.5
    default property alias content: face.data

    // Shadow
    Rectangle {
        x: cap.depth
        y: cap.depth
        width: cap.width
        height: cap.height
        radius: cap.radius
        color: cap.shadow
    }

    // Face
    Rectangle {
        id: face
        x: cap.depth * cap.push
        y: cap.depth * cap.push
        width: cap.width
        height: cap.height
        radius: cap.radius
        color: cap.color
        border.color: cap.line
        border.width: cap.borderWidth

        Behavior on color { ColorAnimation { duration: 140 } }
    }
}

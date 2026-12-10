import QtQuick
import qs.services

Item {
    id: root

    // Config
    property real radius: Theme.rCard
    property color color: Theme.base
    property color borderColor: Theme.line
    property real borderWidth: 2.0
    property color shadowColor: Theme.shadow
    property real shadowOffset: 4
    property alias body: innerCard
    default property alias content: innerCard.data

    // Shadow
    Rectangle {
        anchors.fill: innerCard
        anchors.topMargin: root.shadowOffset * Theme.shadowScale
        anchors.leftMargin: root.shadowOffset * Theme.shadowScale
        anchors.bottomMargin: -root.shadowOffset * Theme.shadowScale
        anchors.rightMargin: -root.shadowOffset * Theme.shadowScale
        radius: root.radius
        color: root.shadowColor
        z: -1
    }

    // Body
    Rectangle {
        id: innerCard
        anchors.fill: parent
        radius: root.radius
        color: root.color
        border.color: root.borderColor
        border.width: root.borderWidth
    }
}

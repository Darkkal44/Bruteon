import QtQuick
import qs.services

// Lock button
Cap {
    id: btn

    property string icon: ""
    property real iconSize: 18
    property bool held: false

    signal clicked()

    radius: Theme.rCard
    depth: 4
    borderWidth: 2
    push: area.pressed || held ? 0.9 : area.containsMouse ? -0.25 : 0

    Behavior on push { NumberAnimation { duration: Theme.durInstant } }

    Text {
        anchors.centerIn: parent
        text: btn.icon
        font.family: Theme.font
        font.pixelSize: btn.iconSize
        color: btn.ink
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}

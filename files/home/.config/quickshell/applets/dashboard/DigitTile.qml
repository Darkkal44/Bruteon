import QtQuick
import "../../components"
import "../../services"

Item {
    id: tile
    property string text: ""
    property color fill: Theme.peach
    implicitWidth: 52
    implicitHeight: 50

    KeycapShadow {
        target: plate
        offset: 2
        radius: Theme.rCard
    }

    Rectangle {
        id: plate
        anchors.fill: parent
        radius: Theme.rCard
        color: tile.fill
        border.color: Theme.line
        border.width: 1.5

        Text {
            anchors.centerIn: parent
            text: tile.text
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: 26
            color: Theme.textOn(plate.color)
        }
    }
}

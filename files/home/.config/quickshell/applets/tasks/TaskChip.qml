import QtQuick
import "../../components"
import "../../services"

// Root
Item {
    id: chip

    // Config
    property string icon: ""
    property string text: ""
    property color color: Theme.container

    implicitWidth: chipRow.implicitWidth + 12
    implicitHeight: 18

    KeycapShadow {
        offset: 1
        radius: 4
    }

    Rectangle {
        id: face
        anchors.fill: parent
        radius: 4
        color: chip.color
        border.color: Theme.line
        border.width: 1.0
        Behavior on color { ColorAnimation { duration: Theme.durFast } }

        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: Theme.spXs

            Text {
                visible: chip.icon !== ""
                text: chip.icon
                font.family: Theme.font
                font.pixelSize: 8
                color: Theme.textOn(face.color)
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                visible: chip.text !== ""
                text: chip.text
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsSmall
                color: Theme.textOn(face.color)
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}

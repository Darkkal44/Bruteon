import QtQuick
import "../../components"
import "../../services"

// Root
Item {
    id: chip

    // Config
    property string text: ""
    property bool active: false
    property bool clickable: false
    property bool dashed: false
    property color activeColor: Theme.peach
    signal clicked()

    implicitWidth: Math.max(24, label.implicitWidth + 14)
    implicitHeight: 24
    width: implicitWidth
    height: implicitHeight

    KeycapShadow {
        offset: chip.dashed ? 0 : 1.5
        radius: Theme.rChip
    }

    Rectangle {
        id: face
        width: parent.width
        height: parent.height
        radius: Theme.rChip
        color: chip.active ? chip.activeColor : (mouse.containsMouse && chip.clickable ? Theme.container : Theme.base)
        border.color: Theme.line
        border.width: 1.5
        opacity: chip.dashed ? 0.7 : 1
        y: mouse.pressed && chip.clickable ? 1.5 : 0
        Behavior on color { ColorAnimation { duration: Theme.durInstant } }

        Text {
            id: label
            anchors.centerIn: parent
            text: chip.text
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsSmall
            color: Theme.textOn(face.color)
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: chip.clickable
        enabled: chip.clickable
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}

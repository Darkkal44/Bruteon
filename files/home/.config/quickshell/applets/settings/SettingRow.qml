import QtQuick
import QtQuick.Layouts
import "../../services"

// Root
Item {
    id: row

    // Config
    property string title: ""
    property string desc: ""
    property bool dimmed: false
    default property alias control: slot.data

    Layout.fillWidth: true
    implicitHeight: desc !== "" ? 54 : 44
    height: implicitHeight
    opacity: dimmed ? 0.4 : 1.0
    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

    Column {
        anchors.left: parent.left
        anchors.right: slot.left
        anchors.rightMargin: Theme.spLg
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spXs

        Text {
            width: parent.width
            text: row.title
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsTitle
            color: Theme.ink
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: row.desc !== ""
            text: row.desc
            font.family: Theme.font
            font.pixelSize: Theme.fsCaption
            color: Theme.ink
            opacity: 0.6
            elide: Text.ElideRight
        }
    }

    Item {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }

    // Divider
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.line
        opacity: 0.14
    }
}

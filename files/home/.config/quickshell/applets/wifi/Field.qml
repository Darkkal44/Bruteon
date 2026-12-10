import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: field

    // Config
    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property bool secret: false
    property bool revealed: false
    property bool invalid: false
    property string trailingIcon: ""
    signal accepted()
    signal trailingClicked()
    signal edited()

    implicitHeight: 34
    Layout.fillWidth: true
    Layout.preferredHeight: implicitHeight

    // Shadow
    KeycapShadow {
        target: box
        offset: 2
        radius: Theme.rChip
    }

    // Box
    Rectangle {
        id: box
        anchors.fill: parent
        radius: Theme.rChip
        color: Theme.container
        border.color: field.invalid ? Theme.rose : (input.activeFocus ? Theme.ink : Theme.line)
        border.width: field.invalid || input.activeFocus ? 2 : 1.5

        TextField {
            id: input
            anchors.left: parent.left
            anchors.right: trail.visible ? trail.left : parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Theme.spMd
            anchors.rightMargin: trail.visible ? 0 : Theme.spMd
            placeholderText: field.placeholder
            echoMode: field.secret && !field.revealed ? TextInput.Password : TextInput.Normal
            font.family: Theme.font
            font.pixelSize: Theme.fsBody
            color: Theme.ink
            placeholderTextColor: Theme.withAlpha(Theme.ink, 0.45)
            selectByMouse: true
            background: Item {}
            padding: 0
            onAccepted: field.accepted()
            onTextEdited: field.edited()
        }

        // Trailing
        Item {
            id: trail
            visible: field.trailingIcon !== ""
            anchors.right: parent.right
            width: 32
            height: parent.height

            Text {
                anchors.centerIn: parent
                text: field.trailingIcon
                font.family: Theme.font
                font.pixelSize: 14
                color: Theme.ink
                opacity: trailMouse.containsMouse ? 1 : Theme.muted
            }

            MouseArea {
                id: trailMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: field.trailingClicked()
            }
        }
    }
}

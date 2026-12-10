import QtQuick
import "../../components"
import "../../services"

// Root
Item {
    id: sw

    // Config
    property bool checked: false
    property color onColor: Theme.mint
    signal toggled(bool value)

    implicitWidth: 46
    implicitHeight: 24
    width: implicitWidth
    height: implicitHeight

    KeycapShadow {
        target: track
        offset: 1.5
        radius: Theme.rChip
    }

    // Track
    Rectangle {
        id: track
        anchors.fill: parent
        radius: Theme.rChip
        color: sw.checked ? sw.onColor : Theme.container
        border.color: Theme.line
        border.width: 1.5
        Behavior on color { ColorAnimation { duration: Theme.durFast } }

        // Knob
        Rectangle {
            id: knob
            width: 18; height: 18
            radius: Theme.rChip
            anchors.verticalCenter: parent.verticalCenter
            x: sw.checked ? parent.width - width - 3 : 3
            color: Theme.base
            border.color: Theme.line
            border.width: 1.5
            Behavior on x { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

            Rectangle {
                width: 6; height: 2; radius: 1
                anchors.centerIn: parent
                color: Theme.ink
                opacity: 0.55
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled(!sw.checked)
    }
}

import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: seg

    // Config
    property var options: []
    property string value: ""
    property color accent: Theme.peach
    signal picked(string value)

    implicitHeight: 28
    Layout.fillWidth: true
    Layout.preferredHeight: implicitHeight

    // Shadow
    KeycapShadow {
        target: track
        offset: 2
        radius: Theme.rChip
    }

    // Track
    Rectangle {
        id: track
        anchors.fill: parent
        radius: Theme.rChip
        color: Theme.well
        border.color: Theme.line
        border.width: 1.5

        Row {
            anchors.fill: parent
            anchors.margins: 3
            spacing: 3

            Repeater {
                model: seg.options

                Rectangle {
                    id: opt
                    required property var modelData
                    readonly property bool on: seg.value === modelData.value
                    width: (parent.width - (seg.options.length - 1) * 3) / seg.options.length
                    height: parent.height
                    radius: Theme.rChip - 2
                    color: on ? seg.accent : Theme.withAlpha(Theme.ink, optMouse.pressed ? 0.18 : (optMouse.containsMouse ? 0.1 : 0))
                    border.color: on ? Theme.line : Theme.withAlpha(Theme.ink, optMouse.containsMouse ? 0.22 : 0)
                    border.width: 1.5
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }

                    Text {
                        anchors.centerIn: parent
                        text: opt.modelData.label
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsSmall
                        color: opt.on ? Theme.textOn(opt.color) : Theme.ink
                        opacity: opt.on || optMouse.containsMouse ? 1 : Theme.muted
                        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                    }

                    MouseArea {
                        id: optMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: seg.picked(opt.modelData.value)
                    }
                }
            }
        }
    }
}

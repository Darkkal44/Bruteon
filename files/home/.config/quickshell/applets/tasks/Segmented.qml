import QtQuick
import "../../components"
import "../../services"

// Root
Item {
    id: seg

    // Config
    property var model: []
    property int currentIndex: 0
    property color accent: Theme.peach
    property real itemPad: 9
    property real fontSize: 9
    property bool stretch: false
    signal picked(int index)

    implicitWidth: row.implicitWidth
    implicitHeight: 24

    readonly property Item current: rep.count > 0 ? rep.itemAt(Math.min(currentIndex, rep.count - 1)) : null

    // Key
    Item {
        id: thumb
        height: parent.height
        x: seg.current ? seg.current.x : 0
        width: seg.current ? seg.current.width : 0
        Behavior on x { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

        KeycapShadow {
            offset: 1.2
            radius: Theme.rChip
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.rChip
            color: seg.accent
            border.color: Theme.line
            border.width: 1.2
            Behavior on color { ColorAnimation { duration: Theme.durMed } }
        }
    }

    Row {
        id: row
        height: parent.height

        Repeater {
            id: rep
            model: seg.model
            delegate: Item {
                required property var modelData
                required property int index
                implicitWidth: seg.stretch ? (seg.width / Math.max(1, rep.count)) : lbl.implicitWidth + seg.itemPad * 2
                width: implicitWidth
                height: seg.height

                Text {
                    id: lbl
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -0.5
                    text: parent.modelData
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: seg.fontSize
                    color: seg.currentIndex === parent.index ? Theme.textOn(seg.accent) : Theme.ink
                    opacity: seg.currentIndex === parent.index ? 1.0 : (hit.containsMouse ? 0.85 : 0.45)
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                }

                MouseArea {
                    id: hit
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.picked(parent.index)
                }
            }
        }
    }
}

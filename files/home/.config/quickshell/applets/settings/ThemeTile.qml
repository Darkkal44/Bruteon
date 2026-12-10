import QtQuick
import "../../components"
import "../../services"

// Root
Item {
    id: tile

    // Config
    property string label: ""
    property string icon: ""
    property int mode: 0
    property bool selected: false
    signal picked()

    readonly property bool isHovered: hit.containsMouse

    KeycapShadow {
        target: face
        offset: tile.selected ? 3 : 2
        radius: Theme.rCard
    }

    Rectangle {
        id: face
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: tile.selected ? Theme.peach : Theme.line
        border.width: tile.selected ? 2.5 : 1.5
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }

        transform: Translate {
            x: tile.isHovered && !tile.selected ? -1 : 0
            y: tile.isHovered && !tile.selected ? -1 : 0
        }

        // Preview
        Item {
            id: pv
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spMd
            height: 56

            // Halves
            Rectangle {
                id: lightHalf
                anchors.fill: parent
                radius: Theme.rChip
                color: Theme.lightBase
                border.color: Theme.lightInk
                border.width: 1.5
                visible: tile.mode !== 1
                clip: true
                Mini { ink: Theme.lightInk; edge: Theme.lightInk; fill: Theme.lightBase }
            }

            Item {
                anchors.fill: parent
                visible: tile.mode === 1 || tile.mode === 2
                clip: true
                // Auto splits diagonal
                anchors.leftMargin: tile.mode === 2 ? parent.width / 2 : 0
                Rectangle {
                    x: tile.mode === 2 ? -pv.width / 2 : 0
                    width: pv.width; height: pv.height
                    radius: Theme.rChip
                    color: Theme.darkBase
                    border.color: Theme.darkEdge
                    border.width: 1.5
                    Mini { ink: Theme.darkInk; edge: Theme.darkEdge; fill: Theme.darkBase }
                }
            }
        }

        Row {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spSm
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Text {
                text: tile.icon
                font.family: Theme.font; font.pixelSize: 12
                color: Theme.ink
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: tile.label
                font.family: Theme.fontBold; font.weight: Font.Bold; font.pixelSize: Theme.fsBody
                color: Theme.ink
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Check
        Rectangle {
            visible: opacity > 0.01
            opacity: tile.selected ? 1 : 0
            scale: tile.selected ? 1 : 0.4
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
            width: 18; height: 18; radius: 9
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: -5
            color: Theme.peach
            border.color: Theme.line
            border.width: 1.5
            Text {
                anchors.centerIn: parent
                text: "󰄬"
                font.family: Theme.font; font.pixelSize: 10
                color: Theme.textOn(Theme.peach)
            }
        }
    }

    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.picked()
    }

    // Mini
    component Mini: Item {
        id: m
        property color ink: "black"
        property color fill: "white"
        property color edge: "black"
        anchors.fill: parent
        Rectangle { x: 8; y: 8; width: 26; height: 8; radius: 3; color: Theme.peach; border.color: m.edge; border.width: 1 }
        Rectangle { x: 8; y: 22; width: 44; height: 5; radius: 2; color: m.ink; opacity: 0.55 }
        Rectangle { x: 8; y: 32; width: 32; height: 5; radius: 2; color: m.ink; opacity: 0.3 }
        Rectangle { x: parent.width - 30; y: parent.height - 22; width: 22; height: 14; radius: 4; color: Theme.mint; border.color: m.edge; border.width: 1 }
    }
}

import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../services"

// Completed header
RowLayout {
    id: bar

    // Config
    required property var board
    required property var panel
    readonly property bool foldable: panel.taskFilterMode === 0

    spacing: 6

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Text {
                visible: bar.foldable
                text: "󰅂"
                rotation: bar.panel.doneFolded ? 0 : 90
                Behavior on rotation { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
                font.family: Theme.font
                font.pixelSize: 11
                color: Theme.ink
                opacity: foldMouse.containsMouse ? 1.0 : 0.6
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: "Completed · " + bar.panel.doneCount
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsCaption
                font.letterSpacing: 0.5
                color: Theme.ink
                opacity: foldMouse.containsMouse ? 1.0 : 0.6
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            id: foldMouse
            anchors.fill: parent
            enabled: bar.foldable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: bar.board.toggleFold()
        }
    }

    KeycapButton {
        Layout.preferredWidth: 64
        Layout.preferredHeight: 22
        Layout.rightMargin: 2
        radius: Theme.rChip
        shadowOffset: 1.2
        text: "Clear"
        textSize: Theme.fsCaption
        color: Theme.base
        hoverColor: Theme.rose
        onClicked: {
            bar.panel.clearCompleted()
            bar.board.keepSelection()
        }
    }
}

import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: emptyStateContainer
    Layout.fillWidth: true
    Layout.fillHeight: true
    visible: historyModel.count === 0

    // Config
    required property var panel
    required property var historyModel


    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theme.spLg
        width: parent.width

        Item {
            id: badgeKeycap
            width: 72; height: 72
            Layout.alignment: Qt.AlignHCenter

            scale: 1.0
            SequentialAnimation on scale {
                loops: Animation.Infinite
                running: panel.isReady

                NumberAnimation {
                    to: 1.05
                    duration: 3000
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 0.95
                    duration: 3000
                    easing.type: Easing.InOutSine
                }
            }

            KeycapShadow {
                offset: 4
                radius: 18
            }

            Rectangle {
                id: fill20
                anchors.fill: parent
                radius: 18
                color: Theme.rose
                border.color: Theme.line
                border.width: 1.5

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1
                    text: "󰂛"
                    font.family: Theme.font
                    font.pixelSize: 26
                    color: Theme.textOn(fill20.color)
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spXs
            Layout.alignment: Qt.AlignHCenter

            Text {
                text: "You're all caught up!"
                font.family: Theme.font
                font.pixelSize: Theme.fsHeading
                font.weight: Font.Bold
                color: Theme.ink
                Layout.alignment: Qt.AlignHCenter
            }

            Text {
                text: "No new notifications in your history."
                font.family: Theme.font
                font.pixelSize: Theme.fsBody
                color: Theme.ink
                opacity: 0.6
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.preferredWidth: 220
            }
        }
    }
}

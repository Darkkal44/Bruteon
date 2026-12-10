import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: clockWidget
    width: 250
    height: 80

    // Config
    required property var dash

    KeycapShadow {
        offset: 3
        radius: Theme.rCard
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.line
        border.width: 1.5

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spMd
            anchors.rightMargin: Theme.spMd
            spacing: Theme.spSm

            DigitTile {
                text: dash.clockHourStr
                fill: Theme.peach
                Layout.alignment: Qt.AlignVCenter
            }

            // Colon
            Column {
                Layout.alignment: Qt.AlignVCenter
                spacing: 8
                opacity: dash.clockSeconds % 2 === 0 ? 1 : 0.3
                Behavior on opacity { NumberAnimation { duration: Theme.durMed } }

                Repeater {
                    model: 2
                    Rectangle { width: 5; height: 5; radius: 1.5; color: Theme.ink }
                }
            }

            DigitTile {
                text: dash.clockMinStr
                fill: Theme.container
                Layout.alignment: Qt.AlignVCenter
            }

            // Date
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 50
                Layout.leftMargin: 4
                Layout.alignment: Qt.AlignVCenter

                KeycapShadow {
                    target: page
                    offset: 2
                    radius: Theme.rCard
                }

                Rectangle {
                    id: page
                    anchors.fill: parent
                    radius: Theme.rCard
                    color: Theme.base
                    border.color: Theme.line
                    border.width: 1.5
                    clip: true

                    Rectangle {
                        id: band
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 1.5
                        height: 17
                        topLeftRadius: Theme.rCard - 1.5
                        topRightRadius: Theme.rCard - 1.5
                        color: Theme.lavender

                        Text {
                            anchors.centerIn: parent
                            text: dash.clockDayNameStr.toUpperCase() + (dash.clockAmPmStr !== "" ? " · " + dash.clockAmPmStr : "")
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsCaption
                            color: Theme.textOn(band.color)
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: band.bottom
                        height: 1.5
                        color: Theme.line
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: 9
                        text: dash.clockDateLongStr.slice(0, 3).toUpperCase() + " " + parseInt(dash.clockDateLongStr.split(" ")[1])
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsTitle + 1
                        color: Theme.ink
                    }
                }
            }
        }
    }
}

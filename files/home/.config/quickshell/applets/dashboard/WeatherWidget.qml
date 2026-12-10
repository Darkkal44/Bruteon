import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../components"
import "../../services"

// Root
Item {
    id: weatherWidget
    width: 250
    height: 140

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

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spMd
            spacing: Theme.spSm

            // Now
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.spMd

                Item {
                    Layout.preferredWidth: 60
                    Layout.preferredHeight: 60

                    KeycapShadow {
                        target: iconPlate
                        offset: 2
                        radius: Theme.rCard
                    }

                    Rectangle {
                        id: iconPlate
                        anchors.fill: parent
                        radius: Theme.rCard
                        color: Theme.peach
                        border.color: Theme.line
                        border.width: 1.5

                        Text {
                            anchors.centerIn: parent
                            text: dash.weatherIcon
                            font.family: Theme.font
                            font.pixelSize: 30
                            color: Theme.textOn(iconPlate.color)
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: dash.weatherTemp
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: 30
                        color: Theme.ink
                    }

                    Text {
                        Layout.fillWidth: true
                        text: dash.weatherDesc
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsSmall
                        color: Theme.ink
                        opacity: Theme.muted
                        elide: Text.ElideRight
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.rightMargin: 6
                    spacing: 4

                    Repeater {
                        model: [
                            { label: "HIGH", value: dash.weatherHi },
                            { label: "LOW", value: dash.weatherLo }
                        ]

                        delegate: Column {
                            required property var modelData
                            Layout.alignment: Qt.AlignRight
                            spacing: 0

                            Text {
                                anchors.right: parent.right
                                text: modelData.label
                                font.family: Theme.fontMedium; font.weight: Font.Medium
                                font.pixelSize: 8
                                font.letterSpacing: 1
                                color: Theme.ink
                                opacity: Theme.muted
                            }

                            Text {
                                anchors.right: parent.right
                                text: modelData.value
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsBody
                                color: Theme.ink
                            }
                        }
                    }
                }
            }

            // Details
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 26
                radius: Theme.rChip
                color: Theme.container
                border.color: Theme.line
                border.width: 1.2

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    spacing: Theme.spSm

                    Text {
                        text: "󰍎"
                        font.family: Theme.font
                        font.pixelSize: 11
                        color: Theme.ink
                        opacity: Theme.muted
                    }

                    Text {
                        Layout.fillWidth: true
                        text: dash.weatherPlace || "Local"
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsCaption
                        color: Theme.ink
                        elide: Text.ElideRight
                    }

                    Text {
                        text: "󰖎 " + dash.weatherHumidity + "   󰖝 " + dash.weatherWind
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsCaption
                        color: Theme.ink
                        opacity: Theme.muted
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            dash.closePanel();
            AppState.clockOpen = true;
        }
    }
}

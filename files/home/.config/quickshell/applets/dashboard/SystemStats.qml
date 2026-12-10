import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: systemStats
    width: 170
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

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spMd
            spacing: 6

            Repeater {
                model: [
                    { name: "CPU", icon: "󰍛", color: Theme.peach },
                    { name: "RAM", icon: "󰘚", color: Theme.lavender },
                    { name: "Disk", icon: "󰋊", color: Theme.mint }
                ]

                delegate: Item {
                    width: parent.width
                    height: 34

                    readonly property real val: {
                        if (index === 0) return dash.cpuValue;
                        if (index === 1) return dash.ramValue;
                        return dash.diskValue;
                    }
                    readonly property string usage: {
                        if (index === 0) return dash.cpuUsage;
                        if (index === 1) return dash.ramUsage;
                        return dash.diskUsage;
                    }

                    KeycapShadow {
                        target: statPlate
                        offset: 1.5
                        radius: Theme.rChip
                    }

                    Rectangle {
                        id: statPlate
                        anchors.fill: parent
                        radius: Theme.rChip
                        color: Theme.base
                        border.color: Theme.line
                        border.width: 1.2

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: Theme.spSm

                            Item {
                                width: 22; height: 22
                                Layout.alignment: Qt.AlignVCenter

                                KeycapShadow {
                                    offset: 1.5
                                    radius: Theme.rChip
                                }

                                Rectangle {
                                    id: fill19
                                    anchors.fill: parent
                                    radius: Theme.rChip
                                    color: modelData.color
                                    border.color: Theme.line
                                    border.width: 1.2

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.icon
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                        color: Theme.textOn(fill19.color)
                                    }
                                }
                            }

                            Item {
                                id: meter
                                Layout.fillWidth: true
                                Layout.preferredHeight: 14
                                Layout.alignment: Qt.AlignVCenter
                                readonly property int segs: 10
                                readonly property int lit: Math.round(Math.min(1.0, Math.max(0.0, val)) * segs)
                                readonly property color tint: val > 0.9 ? Theme.rose : modelData.color

                                Row {
                                    anchors.fill: parent
                                    spacing: 2

                                    Repeater {
                                        model: meter.segs

                                        delegate: Rectangle {
                                            required property int index
                                            width: (meter.width - (meter.segs - 1) * 2) / meter.segs
                                            height: meter.height
                                            radius: 2
                                            color: index < meter.lit ? meter.tint : Theme.well
                                            border.color: Theme.line
                                            border.width: 1
                                            Behavior on color { ColorAnimation { duration: Theme.durFast } }
                                        }
                                    }
                                }
                            }

                            Text {
                                text: usage
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsSmall
                                color: val > 0.9 ? Theme.rose : Theme.ink
                            }
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: calendarCard
    Layout.fillWidth: true
    Layout.preferredHeight: 360

    // Config
    required property var panel
    required property var calendarModel
    required property var dayMenu


    KeycapShadow {
        offset: 4
        radius: Theme.rCard
        z: -2
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.lineOuter
        border.width: 2.0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spLg
            spacing: Theme.spMd

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 2
                Text {
                    text: panel.monthYear
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: 18
                    color: Theme.ink
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.resetMonth()
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                // Navigation
                RowLayout {
                    spacing: 6

                    KeycapButton {
                        width: 24; height: 24
                        radius: Theme.rChip
                        shadowOffset: 1.2
                        icon: "󰁍"
                        iconSize: 11
                        color: Theme.base
                        hoverColor: Theme.rose
                        onClicked: panel.prevMonth()
                    }

                    // Today
                    KeycapButton {
                        width: 24; height: 24
                        radius: Theme.rChip
                        shadowOffset: 1.2
                        icon: "󰸗"
                        iconSize: 11
                        color: Theme.mint
                        visible: panel.displayMonth !== new Date().getMonth() || panel.displayYear !== new Date().getFullYear()
                        opacity: visible ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                        onClicked: panel.resetMonth()
                    }

                    KeycapButton {
                        width: 24; height: 24
                        radius: Theme.rChip
                        shadowOffset: 1.2
                        icon: "󰁔"
                        iconSize: 11
                        color: Theme.base
                        hoverColor: Theme.mint
                        onClicked: panel.nextMonth()
                    }
                }
            }

            ColumnLayout {
                spacing: Theme.spMd
                Layout.fillWidth: true
                Layout.fillHeight: true

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Repeater {
                        model: ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: 16
                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsSmall
                                color: Theme.ink
                                opacity: index === 0 || index === 6 ? 0.4 : 0.7
                            }
                        }
                    }
                }

                GridLayout {
                    columns: 7
                    rowSpacing: 6
                    columnSpacing: 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Repeater {
                        model: calendarModel
                        delegate: Item {
                            id: dayDelegate
                            Layout.fillWidth: true
                            implicitHeight: 31
                            readonly property int dNum: model.dayNum
                            readonly property bool isCur: model.isCurrent
                            readonly property bool isT: model.isToday
                            readonly property int cYear: model.cellYear
                            readonly property int cMonth: model.cellMonth

                            Item {
                                id: dayItem
                                anchors.centerIn: parent
                                width: 30
                                height: 30
                                readonly property bool isSelected: dayDelegate.isCur && dayDelegate.dNum === panel.selectedDay && panel.displayMonth === panel.selectedMonth && panel.displayYear === panel.selectedYear
                                readonly property bool hasEv: panel.hasEvent(dayDelegate.cYear, dayDelegate.cMonth, dayDelegate.dNum, panel.eventTick)
                                readonly property string evText: panel.getEventText(dayDelegate.cYear, dayDelegate.cMonth, dayDelegate.dNum, panel.eventTick)

                                KeycapShadow {
                                    offset: 2
                                    radius: Theme.rPanel
                                    visible: dayDelegate.isT || dayItem.isSelected
                                }

                                Rectangle {
                                    id: fill13
                                    anchors.fill: parent
                                    radius: Theme.rPanel
                                    color: dayDelegate.isT ? Theme.mint : (dayItem.isSelected ? Theme.peach : (dayMouse.containsMouse ? Theme.container : "transparent"))
                                    border.color: (dayDelegate.isT || dayItem.isSelected) ? Theme.line : "transparent"
                                    border.width: (dayDelegate.isT || dayItem.isSelected) ? 1.5 : 0

                                    Rectangle {
                                        width: 4
                                        height: 4
                                        radius: 2
                                        color: Theme.textOn(fill13.color)
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.bottom: parent.bottom
                                        anchors.bottomMargin: Theme.spXs
                                        visible: dayItem.hasEv
                                    }
                                    // Day
                                    Text {
                                        anchors.centerIn: parent
                                        anchors.verticalCenterOffset: dayItem.hasEv ? -2 : 0
                                        text: dayDelegate.dNum
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsBody
                                        font.bold: dayDelegate.isT || dayItem.isSelected
                                        color: (dayDelegate.isT || dayItem.isSelected) ? Theme.onAccent : (!dayDelegate.isCur ? Theme.outline : Theme.ink)
                                        opacity: !dayDelegate.isCur ? 0.40 : ((index % 7 === 0 || index % 7 === 6) && !dayDelegate.isT && !dayItem.isSelected ? 0.70 : 1.0)
                                    }
                                }

                                MouseArea {
                                    id: dayMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onClicked: (mouse) => {
                                        if (mouse.button === Qt.RightButton) {
                                            dayMenu.cY = dayDelegate.cYear
                                            dayMenu.cM = dayDelegate.cMonth
                                            dayMenu.cD = dayDelegate.dNum
                                            dayMenu.popup(dayMouse, mouse.x, mouse.y)
                                        } else {
                                            if (dayDelegate.isCur) {
                                                panel.selectedDay = dayDelegate.dNum
                                                panel.selectedMonth = panel.displayMonth
                                                panel.selectedYear = panel.displayYear
                                            } else {
                                                if (dayDelegate.dNum > 20) panel.prevMonth()
                                                else panel.nextMonth()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Note
            Rectangle {
                id: noteStrip
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: Theme.rChip
                readonly property string note: {
                    var t = panel.getEventText(panel.selectedYear, panel.selectedMonth, panel.selectedDay, panel.eventTick);
                    return (t && t !== "Marked") ? t : "";
                }
                color: note !== "" ? Theme.lavender : Theme.container
                border.color: Theme.line
                border.width: 1.5
                Behavior on color { ColorAnimation { duration: Theme.durFast } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 4
                    spacing: Theme.spSm

                    Text {
                        text: noteStrip.note !== "" ? "󰠮" : "󰐕"
                        font.family: Theme.font
                        font.pixelSize: 12
                        color: Theme.textOn(noteStrip.color)
                    }

                    Text {
                        Layout.fillWidth: true
                        text: noteStrip.note !== "" ? noteStrip.note : "Add a note for " + Qt.formatDate(new Date(panel.selectedYear, panel.selectedMonth, panel.selectedDay), "MMM d")
                        font.family: noteStrip.note !== "" ? Theme.fontBold : Theme.fontMedium
                        font.pixelSize: Theme.fsSmall
                        color: Theme.textOn(noteStrip.color)
                        opacity: noteStrip.note !== "" ? 1 : Theme.muted
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: noteStrip.note !== ""
                        text: "󰏫"
                        font.family: Theme.font
                        font.pixelSize: 12
                        color: Theme.textOn(noteStrip.color)
                        opacity: Theme.muted
                        Layout.rightMargin: 6
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.openNote(panel.selectedYear, panel.selectedMonth, panel.selectedDay)
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import Quickshell.Io
import "../../components"
import "../../services"

// Root
Item {
    id: clockFace
    Layout.fillWidth: true
    Layout.preferredHeight: upNext ? 142 : 110

    // Config
    required property var panel


    // Up next
    property var tasks: []
    readonly property var upNext: nextItem(panel.dateEvents, panel.eventTick, new Date(panel.currentTime).setHours(0, 0, 0, 0), tasks, AppState.focusTaskId)

    function nextItem(events, tick, day, list, focusId) {
        var today = new Date(day)
        var best = null
        for (var k in events) {
            var p = k.split("-")
            if (p.length !== 3) continue
            var d = new Date(+p[0], +p[1], +p[2])
            var diff = Math.round((d - today) / 86400000)
            if (diff < 0 || diff > 14 || (best && diff >= best.diff)) continue
            var note = events[k].text
            best = { diff: diff, date: d, isTask: false, text: note && note !== "Marked" ? note : "Marked date",
                     meta: diff === 0 ? "Today" : diff === 1 ? "Tomorrow" : Qt.formatDate(d, diff < 7 ? "dddd" : "MMM d") }
        }
        if (best) return best
        var open = (list || []).filter(t => t && !t.completed)
        if (open.length === 0) return null
        var focus = open.find(t => t.tid === focusId)
        var task = focus || open.slice().sort((a, b) => (b.priority || 0) - (a.priority || 0))[0]
        return { isTask: true, text: task.text, meta: focus ? "Focus" : "Task" }
    }

    function openUpNext() {
        if (upNext.isTask) {
            panel.closePanel()
            AppState.tasksOpen = true
            return
        }
        var d = upNext.date
        panel.displayMonth = d.getMonth()
        panel.displayYear = d.getFullYear()
        panel.selectedDay = d.getDate()
        panel.selectedMonth = d.getMonth()
        panel.selectedYear = d.getFullYear()
        panel.generateCalendar()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/data/tasks.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { clockFace.tasks = JSON.parse(text()).items || []; } catch (e) { clockFace.tasks = []; } }
    }

    function isoWeek(date) {
        var d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
        d.setUTCDate(d.getUTCDate() + 4 - (d.getUTCDay() || 7))
        return Math.ceil(((d - Date.UTC(d.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7)
    }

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
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spLg
            anchors.rightMargin: Theme.spLg
            anchors.topMargin: Theme.spMd
            anchors.bottomMargin: Theme.spMd
            spacing: Theme.spSm

        // Clock
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spMd

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                // Greeting
                RowLayout {
                    spacing: 6
                    Layout.fillWidth: true
                    Text {
                        text: {
                            var h = panel.currentTime.getHours()
                            if (h < 5 || h >= 19) return "󰖔"
                            if (h >= 17) return "󰖛"
                            return "󰖙"
                        }
                        font.family: Theme.font
                        font.pixelSize: 12
                        color: Theme.ink
                    }
                    Text {
                        text: panel.greetingText
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsSmall
                        color: Theme.ink
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // Time
                Row {
                    spacing: Theme.spSm
                    Text {
                        id: timeText
                        text: panel.getFormattedHour(panel.currentTime) + ":" + panel.getFormattedMinutes(panel.currentTime)
                        font.family: Theme.fontBold; font.weight: Font.ExtraBold
                        font.features: ({ "tnum": 1 })
                        font.pixelSize: 40
                        font.letterSpacing: -1
                        color: Theme.ink
                    }
                    Item {
                        visible: !Settings.clock24
                        width: amPmText.implicitWidth + 12
                        height: 17
                        anchors.bottom: timeText.baseline
                        anchors.bottomMargin: -1

                        KeycapShadow {
                            offset: 1.2
                            radius: Theme.rChip
                        }
                        Rectangle {
                            id: ampmFill
                            anchors.fill: parent
                            radius: Theme.rChip
                            color: Theme.rose
                            border.color: Theme.line
                            border.width: 1.2

                            Text {
                                id: amPmText
                                text: panel.getAmPm(panel.currentTime)
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsCaption
                                color: Theme.textOn(ampmFill.color)
                                anchors.centerIn: parent
                            }
                        }
                    }
                }

                // Date
                Row {
                    spacing: Theme.spSm
                    Text {
                        text: panel.currentDate
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsBody
                        color: Theme.ink
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Rectangle {
                        width: weekText.implicitWidth + 10
                        height: 15
                        radius: Theme.rChip
                        color: Theme.container
                        border.color: Theme.line
                        border.width: 1.2
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            id: weekText
                            text: "W" + clockFace.isoWeek(panel.currentTime)
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: 8
                            color: Theme.textOn(parent.color)
                            anchors.centerIn: parent
                        }
                    }
                }
            }

            // Dial
                Item {
                    width: 76
                    height: 76
                    Layout.alignment: Qt.AlignVCenter

                    KeycapShadow {
                        offset: 2
                        radius: 38
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Theme.base
                        border.color: Theme.line
                        border.width: 1.5
                        antialiasing: true

                        Repeater {
                            model: 12
                            Item {
                                anchors.fill: parent
                                rotation: index * 30
                                Rectangle {
                                    width: index % 3 === 0 ? 3 : 1.5
                                    height: index % 3 === 0 ? 6 : 3
                                    radius: width / 2
                                    color: Theme.ink
                                    anchors.top: parent.top
                                    anchors.topMargin: Theme.spXs
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    opacity: index % 3 === 0 ? 1.0 : 0.35
                                }
                            }
                        }

                        // Hour hand
                        Item {
                            anchors.fill: parent
                            rotation: (panel.currentTime.getHours() % 12) * 30 + panel.currentTime.getMinutes() * 0.5
                            Rectangle {
                                width: 3
                                height: 19
                                radius: 1.5
                                color: Theme.ink
                                anchors.bottom: parent.verticalCenter
                                anchors.bottomMargin: -2
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }

                        // Minute hand
                        Item {
                            anchors.fill: parent
                            rotation: panel.currentTime.getMinutes() * 6
                            Rectangle {
                                width: 2
                                height: 26
                                radius: 1
                                color: Theme.ink
                                anchors.bottom: parent.verticalCenter
                                anchors.bottomMargin: -2
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }

                        // Second hand
                        Item {
                            anchors.fill: parent
                            rotation: panel.secondRotation
                            Behavior on rotation {
                                NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
                            }

                            Rectangle {
                                width: 1.5
                                height: 29
                                radius: 0.75
                                color: Theme.rose
                                anchors.bottom: parent.verticalCenter
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                            Rectangle {
                                width: 5
                                height: 5
                                radius: 2.5
                                color: Theme.rose
                                border.color: Theme.line
                                border.width: 1.2
                                anchors.centerIn: parent
                            }
                        }
                    }
                }
        }

        // Up next
        Rectangle {
            visible: !!clockFace.upNext
            Layout.fillWidth: true
            implicitHeight: 26
            radius: Theme.rChip
            color: Theme.container
            border.color: Theme.line
            border.width: 1.5

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spSm
                anchors.rightMargin: Theme.spSm
                spacing: Theme.spSm

                Text {
                    text: clockFace.upNext && clockFace.upNext.isTask ? "󰄱" : "󰃭"
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: Theme.textOn(Theme.container)
                }
                Text {
                    Layout.fillWidth: true
                    text: clockFace.upNext ? clockFace.upNext.text.replace(/\s+/g, " ") : ""
                    textFormat: Text.PlainText
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsSmall
                    color: Theme.textOn(Theme.container)
                    elide: Text.ElideRight
                }
                Text {
                    text: clockFace.upNext ? clockFace.upNext.meta : ""
                    font.family: Theme.fontMedium; font.weight: Font.Medium
                    font.pixelSize: Theme.fsCaption
                    color: Theme.textOn(Theme.container)
                    opacity: Theme.muted
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: clockFace.openUpNext()
            }
        }
        }
    }
}

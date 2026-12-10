import QtQuick
import Quickshell
import Quickshell.Io
import "../../components"
import "../../services"

// Root
Item {
    id: upNext
    width: 306
    height: 84

    // Config
    required property var dash

    // Data
    property var tasks: []
    property var events: ({})

    readonly property var openTasks: tasks.filter(t => t && !t.completed)
    readonly property var focusTask: {
        var f = openTasks.find(t => t.tid === AppState.focusTaskId);
        if (f) return f;
        var sorted = openTasks.slice().sort((a, b) => (b.priority || 0) - (a.priority || 0));
        return sorted.length > 0 ? sorted[0] : null;
    }
    readonly property var nextEvent: {
        var now = new Date();
        var today = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
        var best = null;
        for (var k in events) {
            var p = k.split("-");
            if (p.length !== 3) continue;
            var d = new Date(+p[0], +p[1], +p[2]);
            if (d.getTime() < today) continue;
            if (!best || d < best.date) best = { date: d, text: events[k].text || "Marked" };
        }
        return best;
    }

    function dayLabel(d) {
        var now = new Date();
        var a = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        var diff = Math.round((d - a) / 86400000);
        if (diff === 0) return "Today";
        if (diff === 1) return "Tomorrow";
        if (diff < 7) return Qt.formatDate(d, "dddd");
        return Qt.formatDate(d, "MMM d");
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/data/tasks.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { upNext.tasks = JSON.parse(text()).items || []; } catch (e) { upNext.tasks = []; } }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/data/events.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { upNext.events = JSON.parse(text()).events || {}; } catch (e) { upNext.events = {}; } }
    }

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

        Text {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: Theme.spMd
            anchors.topMargin: 9
            text: "UP NEXT"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsCaption
            color: Theme.ink
            opacity: Theme.muted
        }

        Rectangle {
            id: countChip
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: Theme.spMd
            anchors.topMargin: 7
            width: countText.implicitWidth + 12
            height: 16
            radius: Theme.rChip
            color: upNext.openTasks.length > 0 ? Theme.peach : Theme.container
            border.color: Theme.line
            border.width: 1.2

            Text {
                id: countText
                anchors.centerIn: parent
                text: upNext.openTasks.length + " open"
                font.family: Theme.fontBold; font.weight: Font.Bold
                font.pixelSize: Theme.fsCaption
                color: Theme.textOn(countChip.color)
            }
        }

        Item {
            id: emptyState
            visible: !upNext.focusTask && !upNext.nextEvent
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Theme.spMd
            anchors.rightMargin: Theme.spMd
            anchors.bottomMargin: Theme.spSm
            height: 44

            Item {
                id: emptyTile
                width: 36; height: 36
                anchors.verticalCenter: parent.verticalCenter

                KeycapShadow {
                    target: emptyFace
                    offset: 1.5
                    radius: Theme.rChip
                }

                Rectangle {
                    id: emptyFace
                    anchors.fill: parent
                    radius: Theme.rChip
                    color: Theme.mint
                    border.color: Theme.line
                    border.width: 1.2

                    Text {
                        anchors.centerIn: parent
                        text: "󰄬"
                        font.family: Theme.font
                        font.pixelSize: 18
                        color: Theme.textOn(emptyFace.color)
                    }
                }
            }

            Column {
                anchors.left: emptyTile.right
                anchors.leftMargin: Theme.spMd
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    width: parent.width
                    text: "All clear"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsBody
                    color: Theme.ink
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: "No tasks or events coming up"
                    font.family: Theme.fontMedium; font.weight: Font.Medium
                    font.pixelSize: Theme.fsCaption
                    color: Theme.ink
                    opacity: Theme.muted
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: { upNext.dash.closePanel(); AppState.tasksOpen = true; }
            }
        }

        Column {
            visible: !emptyState.visible
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Theme.spSm
            anchors.rightMargin: Theme.spSm
            anchors.bottomMargin: Theme.spSm
            spacing: 2

            AgendaRow {
                icon: upNext.focusTask ? "󰄱" : "󰄲"
                accent: Theme.mint
                label: upNext.focusTask ? upNext.focusTask.text : "All caught up"
                meta: upNext.focusTask ? (upNext.focusTask.tid === AppState.focusTaskId ? "Focus" : "Task") : ""
                dimmed: !upNext.focusTask
                onActivated: { upNext.dash.closePanel(); AppState.tasksOpen = true; }
            }

            AgendaRow {
                icon: "󰃭"
                accent: Theme.lavender
                label: upNext.nextEvent ? upNext.nextEvent.text : "Nothing on the calendar"
                meta: upNext.nextEvent ? upNext.dayLabel(upNext.nextEvent.date) : ""
                dimmed: !upNext.nextEvent
                onActivated: { upNext.dash.closePanel(); AppState.clockOpen = true; }
            }
        }
    }

    // Row
    component AgendaRow: Item {
        id: ar
        property string icon: ""
        property color accent: Theme.peach
        property string label: ""
        property string meta: ""
        property bool dimmed: false
        signal activated()

        width: parent.width
        height: 24

        Rectangle {
            anchors.fill: parent
            radius: Theme.rChip
            color: Theme.container
            opacity: hit.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }

        Rectangle {
            id: dot
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 18; height: 18
            radius: Theme.rChip
            color: ar.dimmed ? Theme.container : ar.accent
            border.color: Theme.line
            border.width: 1.2

            Text {
                anchors.centerIn: parent
                text: ar.icon
                font.family: Theme.font
                font.pixelSize: 11
                color: Theme.textOn(dot.color)
            }
        }

        Text {
            anchors.left: dot.right
            anchors.leftMargin: Theme.spSm
            anchors.right: metaText.left
            anchors.rightMargin: Theme.spSm
            anchors.verticalCenter: parent.verticalCenter
            text: ar.label
            font.family: ar.dimmed ? Theme.fontMedium : Theme.fontBold
            font.pixelSize: Theme.fsSmall
            color: Theme.ink
            opacity: ar.dimmed ? Theme.muted : 1
            elide: Text.ElideRight
        }

        Text {
            id: metaText
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: ar.meta
            font.family: Theme.fontMedium; font.weight: Font.Medium
            font.pixelSize: Theme.fsCaption
            color: Theme.ink
            opacity: Theme.muted
        }

        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ar.activated()
        }
    }
}

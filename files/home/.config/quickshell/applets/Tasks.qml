import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../components"
import "../services"
import "./tasks"

ShellRoot {
    id: root

    property bool isReady: false
    property bool isSavingTasks: false
    property real currentTimestamp: Date.now()
    property int taskFilterMode: 0
    readonly property var tasksModel: todoModel
    property bool doneFolded: true
    property int activeCount: 0
    property int doneCount: 0
    property int overdueCount: 0
    property var groupFirst: ({})
    property int doneHeadTid: 0
    property string dayKey: ""
    property string focusTaskText: ""
    readonly property real maxBoardHeight: Math.max(180, contentArea.height - 38 - bottomCardItem.height)

    onTaskFilterModeChanged: recount()
    onDoneFoldedChanged: recount()


    property int localPomoTimeLeft: {
        if (AppState.pomoIsRunning && AppState.pomoEndTime > 0) {
            return Math.max(0, Math.ceil((AppState.pomoEndTime - root.currentTimestamp) / 1000))
        } else {
            if (AppState.pomoTimeLeft <= 0) {
                var focusD = AppState.pomoFocusDuration > 0 ? AppState.pomoFocusDuration : 25
                var breakD = AppState.pomoBreakDuration > 0 ? AppState.pomoBreakDuration : 5
                var longD = AppState.pomoLongDuration > 0 ? AppState.pomoLongDuration : 15
                if (AppState.pomoMode === 0) return focusD * 60
                if (AppState.pomoMode === 1) return breakD * 60
                return longD * 60
            }
            return AppState.pomoTimeLeft
        }
    }

    property int localPomoSwMs: {
        if (AppState.pomoSwRunning && AppState.swStartTime > 0) {
            return Math.max(0, root.currentTimestamp - AppState.swStartTime + AppState.pomoSwMs)
        } else {
            return AppState.pomoSwMs
        }
    }

    // State
    Connections {
        target: AppState
        function onTasksOpenChanged() {
            if (AppState.tasksOpen && !root.isReady) {
                root.openPanel()
            } else if (!AppState.tasksOpen && root.isReady) {
                root.closePanel(false)
            }

        }
        function onPomoIsRunningChanged() {
            if (AppState.pomoIsRunning) root.currentTimestamp = Date.now()

        }
        function onPomoSwRunningChanged() {
            if (AppState.pomoSwRunning) root.currentTimestamp = Date.now()

        }
        function onFocusSessionCompleted() {
            var i = root.indexOfTid(AppState.focusTaskId)
            if (i >= 0) {
                todoModel.setProperty(i, "sessions", todoModel.get(i).sessions + 1)
                root.saveTasks()
            }
        }
    }

// Tasks
    FileView {
        id: tasksFile
        path: Quickshell.env("HOME") + "/.config/quickshell/data/tasks.json"
        watchChanges: true
        onFileChanged: reload()

        onLoaded: {
            if (root.isSavingTasks) return
            if (!tasksAdapter.items) return

            todoModel.clear()
            for (var i = 0; i < tasksAdapter.items.length; i++) {
                var item = tasksAdapter.items[i]
                var tTime = item.reminderTime

                if (tTime === undefined && item.reminder !== undefined && item.reminder !== "") {
                    var d = parseDateTimeStr(item.reminder)
                    tTime = d ? d.getTime() : 0
                } else if (tTime === undefined) {
                    tTime = 0
                }

                todoModel.append({
                    "text": item.text !== undefined ? item.text : "",
                    "completed": item.completed !== undefined ? item.completed : false,
                    "reminder": item.reminder !== undefined ? item.reminder : "",
                    "reminderTime": tTime,
                    "reminderNotified": item.reminderNotified !== undefined ? item.reminderNotified : false,
                    "priority": item.priority !== undefined ? item.priority : 0,
                    "sessions": item.sessions !== undefined ? item.sessions : 0,
                    "tid": item.tid !== undefined ? item.tid : 0,
                    "group": "tasks",
                    "shown": true
                })
            }
            root.assignMissingIds()
            root.recount()
        }

        JsonAdapter {
            id: tasksAdapter
            property var items: []
        }
    }

    ListModel {
        id: todoModel
    }

    Timer {
        id: saveDebounce
        interval: 400
        onTriggered: root.isSavingTasks = false
    }

    function saveTasks() {
        root.recount()
        root.isSavingTasks = true
        var list = []
        for (var i = 0; i < todoModel.count; i++) {
            var item = todoModel.get(i)
            list.push({
                "text": item.text !== undefined ? item.text : "",
                "completed": item.completed !== undefined ? item.completed : false,
                "reminder": item.reminder !== undefined ? item.reminder : "",
                "reminderTime": item.reminderTime !== undefined ? item.reminderTime : 0,
                "reminderNotified": item.reminderNotified !== undefined ? item.reminderNotified : false,
                "priority": item.priority !== undefined ? item.priority : 0,
                "sessions": item.sessions !== undefined ? item.sessions : 0,
                "tid": item.tid !== undefined ? item.tid : 0
            })
        }
        tasksAdapter.items = list
        tasksFile.writeAdapter()
        saveDebounce.restart()
    }

    function startFocus() {
        bottomCardItem.startFocus()
    }

    // Actions
    function nextTid() {
        var m = 0
        for (var i = 0; i < todoModel.count; i++) m = Math.max(m, todoModel.get(i).tid)
        return m + 1
    }

    function assignMissingIds() {
        for (var i = 0; i < todoModel.count; i++) {
            if (!todoModel.get(i).tid) todoModel.setProperty(i, "tid", root.nextTid())
        }
    }

    function indexOfTid(tid) {
        if (!tid) return -1
        for (var i = 0; i < todoModel.count; i++) {
            if (todoModel.get(i).tid === tid) return i
        }
        return -1
    }

    function addTask(text, remindText, priority) {
        var rem = root.processReminderInput(remindText || "")
        todoModel.insert(0, {
            "text": text,
            "completed": false,
            "reminder": rem.text,
            "reminderTime": rem.time,
            "reminderNotified": false,
            "priority": priority || 0,
            "sessions": 0,
            "tid": root.nextTid(),
            "group": "tasks",
            "shown": true
        })
        var tid = todoModel.get(0).tid
        root.saveTasks()
        return tid
    }

    function toggleTask(tid) {
        var i = root.indexOfTid(tid)
        if (i < 0) return
        todoModel.setProperty(i, "completed", !todoModel.get(i).completed)
        root.saveTasks()
    }

    function removeTask(tid) {
        var i = root.indexOfTid(tid)
        if (i < 0) return
        if (AppState.focusTaskId === tid) AppState.focusTaskId = 0
        todoModel.remove(i)
        root.saveTasks()
    }

    function editTask(tid, text) {
        var i = root.indexOfTid(tid)
        if (i < 0 || text.trim() === "") return
        todoModel.setProperty(i, "text", text.trim())
        root.saveTasks()
    }

    function cyclePriority(tid) {
        var i = root.indexOfTid(tid)
        if (i < 0) return
        todoModel.setProperty(i, "priority", (todoModel.get(i).priority + 1) % 4)
        root.saveTasks()
    }

    function clearCompleted() {
        for (var i = todoModel.count - 1; i >= 0; i--) {
            if (todoModel.get(i).completed) todoModel.remove(i)
        }
        root.saveTasks()
    }

    function setFocusTask(tid) {
        AppState.focusTaskId = tid
        root.recount()
    }

    function cycleFocusTask(dir) {
        var ids = []
        for (var i = 0; i < todoModel.count; i++) {
            if (!todoModel.get(i).completed) ids.push(todoModel.get(i).tid)
        }
        if (ids.length === 0) return
        var cur = ids.indexOf(AppState.focusTaskId)
        var next = cur < 0 ? 0 : (cur + dir + ids.length) % ids.length
        root.setFocusTask(ids[next])
    }

    // Grouping
    function groupOf(item, now) {
        if (item.completed) return "done"
        if (item.reminderTime > 0) {
            if (item.reminderTime < now) return "overdue"
            var d = new Date(item.reminderTime)
            var n = new Date(now)
            if (d.getFullYear() === n.getFullYear() && d.getMonth() === n.getMonth() && d.getDate() === n.getDate()) return "today"
        }
        return "tasks"
    }

    function recount() {
        var now = Date.now()
        var rank = { "overdue": 0, "today": 1, "tasks": 2, "done": 3 }
        var n = todoModel.count
        var items = []
        for (var i = 0; i < n; i++) {
            var it = todoModel.get(i)
            items.push({ tid: it.tid, idx: i, g: root.groupOf(it, now), r: 0 })
            items[i].r = rank[items[i].g]
        }
        // Stable sort
        var order = items.slice().sort(function(a, b) { return a.r !== b.r ? a.r - b.r : a.idx - b.idx })
        for (var t = 0; t < order.length; t++) {
            var cur = -1
            for (var k = t; k < todoModel.count; k++) {
                if (todoModel.get(k).tid === order[t].tid) { cur = k; break }
            }
            if (cur > t) todoModel.move(cur, t, 1)
        }
        // Flags
        var active = 0, done = 0, overdue = 0
        var first = {}
        var focusText = ""
        var focusValid = false
        var doneHead = 0
        for (var j = 0; j < todoModel.count; j++) {
            var row = todoModel.get(j)
            var g = root.groupOf(row, now)
            if (g !== row.group) todoModel.setProperty(j, "group", g)
            if (row.completed) done++; else active++
            if (row.completed && !doneHead && root.taskFilterMode !== 1) doneHead = row.tid
            if (g === "overdue") overdue++
            var show
            if (root.taskFilterMode === 1) show = !row.completed
            else if (root.taskFilterMode === 2) show = row.completed
            else show = !(row.completed && root.doneFolded)
            if (show !== row.shown) todoModel.setProperty(j, "shown", show)
            if (show && first[g] === undefined) first[g] = row.tid
            if (row.tid === AppState.focusTaskId && !row.completed) { focusText = row.text; focusValid = true }
        }
        if (AppState.focusTaskId !== 0 && !focusValid) AppState.focusTaskId = 0
        root.activeCount = active
        root.doneCount = done
        root.overdueCount = overdue
        if (JSON.stringify(first) !== JSON.stringify(root.groupFirst)) root.groupFirst = first
        root.focusTaskText = focusText
        root.doneHeadTid = doneHead
        root.dayKey = new Date(now).toDateString()
    }

    function parseDateTimeStr(str) {
        if (!str || str.trim() === "") return null
        str = str.toLowerCase().trim()
        var now = new Date()
        var d = new Date(now.getTime())

        var relMatch = str.match(/^(?:in\s+)?(\d+)\s*(s|sec|secs|second|seconds|m|min|mins|minute|minutes|h|hr|hrs|hour|hours|d|day|days|w|week|weeks)$/)
        if (relMatch) {
            var val = parseInt(relMatch[1], 10)
            var unit = relMatch[2]
            if (unit.startsWith('s')) d.setTime(now.getTime() + val * 1000)
            else if (unit.startsWith('m')) d.setTime(now.getTime() + val * 60000)
            else if (unit.startsWith('h')) d.setTime(now.getTime() + val * 3600000)
            else if (unit.startsWith('d')) d.setDate(now.getDate() + val)
            else if (unit.startsWith('w')) d.setDate(now.getDate() + val * 7)
            return d
        }

        var timeMatch = str.match(/\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\b/)
        var hasTime = false

        if (timeMatch) {
            var hours = parseInt(timeMatch[1], 10)
            var mins = timeMatch[2] ? parseInt(timeMatch[2], 10) : 0
            var modifier = timeMatch[3]

            if (modifier === "pm" && hours < 12) hours += 12
            if (!modifier && str.includes("tonight") && hours < 12) hours += 12
            if (modifier === "am" && hours === 12) hours = 0
            if (!modifier && hours === 24) hours = 0

            d.setHours(hours, mins, 0, 0)
            hasTime = true
            str = str.replace(timeMatch[0], "").trim()
        }

        var isDateModified = false
        var daysOfWeek = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]

        if (str.includes("tomorrow")) {
            d.setDate(now.getDate() + 1)
            isDateModified = true
        } else if (str.includes("tonight")) {
            if (!hasTime) d.setHours(20, 0, 0, 0)
            if (!hasTime && d <= now) d.setTime(now.getTime() + 3600000)
            isDateModified = true
        } else if (str.includes("this weekend") || str.includes("next weekend")) {
            var diff = 6 - now.getDay()
            if (diff <= 0) diff += 7
            d.setDate(now.getDate() + diff)
            if (!hasTime) d.setHours(9, 0, 0, 0)
            isDateModified = true
        } else if (str.includes("next week")) {
            d.setDate(now.getDate() + 7)
            if (!hasTime) d.setHours(9, 0, 0, 0)
            isDateModified = true
        } else {
            for (var i = 0; i < daysOfWeek.length; i++) {
                if (str.includes(daysOfWeek[i])) {
                    var targetDay = i
                    var currentDay = now.getDay()
                    var dayDiff = targetDay - currentDay

                    if (dayDiff <= 0 || str.includes("next " + daysOfWeek[i])) {
                        dayDiff += 7
                    }
                    d.setDate(now.getDate() + dayDiff)
                    isDateModified = true
                    break
                }
            }
        }

        if (hasTime && !isDateModified) {
            if (d.getTime() < now.getTime() - 60000) {
                d.setDate(now.getDate() + 1)
            }
            return d
        } else if (hasTime || isDateModified) {
            if (isDateModified && !hasTime && !str.includes("tonight")) {
                d.setHours(9, 0, 0, 0)
            }
            return d
        }

        return null
    }

    function formatDateTime(date) {
        var now = new Date()
        var isToday = date.getDate() === now.getDate() && date.getMonth() === now.getMonth() && date.getFullYear() === now.getFullYear()

        var tomorrow = new Date(now)
        tomorrow.setDate(now.getDate() + 1)
        var isTomorrow = date.getDate() === tomorrow.getDate() && date.getMonth() === tomorrow.getMonth() && date.getFullYear() === tomorrow.getFullYear()

        var hours = date.getHours()
        var mins = date.getMinutes()
        var ampm = hours >= 12 ? 'PM' : 'AM'
        hours = hours % 12
        hours = hours ? hours : 12
        var minsStr = mins < 10 ? '0' + mins : mins

        var timeStr = Settings.clock24 ? Qt.formatDateTime(date, "HH:mm") : hours + ':' + minsStr + ' ' + ampm

        if (isToday) return timeStr
        if (isTomorrow) return "Tomorrow, " + timeStr

        var days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

        return days[date.getDay()] + ", " + months[date.getMonth()] + " " + date.getDate() + " - " + timeStr
    }

    function reminderLabel(time, text, day) {
        return time > 0 ? formatDateTime(new Date(time)) : text
    }

    function processReminderInput(inputText) {
        var d = parseDateTimeStr(inputText)
        if (d) {
            return {
                text: formatDateTime(d),
                time: d.getTime()
            }
        }
        return { text: inputText, time: 0 }
    }

    Timer {
        id: reminderWatcher
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            var now = new Date().getTime()
            var changed = false

            for (var i = 0; i < todoModel.count; i++) {
                var task = todoModel.get(i)
                if (!task.completed && task.reminderTime > 0 && !task.reminderNotified) {
                    if (now >= task.reminderTime) {
                        notificationEngine.sendNotification(task.text)
                        todoModel.setProperty(i, "reminderNotified", true)
                        changed = true
                    }
                }
            }

            if (changed) {
                root.saveTasks()
            } else {
                root.recount()
            }
        }
    }

    Component.onCompleted: {
        Qt.callLater(function() {
            if (AppState.tasksOpen) {
                root.openPanel()
            }
        })
    }

    function openPanel() {
        root.isReady = true

        if (AppState.pomoIsRunning) {
            bottomCardItem.activeTab = 0
        } else if (AppState.pomoSwRunning || AppState.pomoSwMs > 0) {
            bottomCardItem.activeTab = 1
        } else {
            bottomCardItem.activeTab = 0
        }
    }

    function closePanel(writeToFile = true) {
        if (!root.isReady) return
        root.isReady = false

        if (writeToFile && AppState.tasksOpen) {
            AppState.tasksOpen = false
        }
    }

    // Motion
    SidebarMotion {
        id: motion
        open: root.isReady
        direction: -1
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.isReady
        onActivated: {
            if (taskBoardWidget.editTid) taskBoardWidget.cancelEdit()
            else root.closePanel(true)
        }
    }

    PanelWindow {
        id: window
        color: "transparent"
        visible: true
        implicitWidth: 460
        focusable: AppState.tasksOpen && root.isReady

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: (AppState.tasksOpen && root.isReady) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
        }

        exclusionMode: ExclusionMode.Ignore

        Region {
            id: emptyMask
        }
        Region {
            id: barClear
            y: 54
            width: window.width
            height: Math.max(0, window.height - 54)
        }

        mask: motion.shown ? barClear : emptyMask

        MouseArea {
            anchors.fill: parent
            onClicked: root.closePanel(true)

            Rectangle {
                anchors.fill: parent
                color: "transparent"
                opacity: 0.0
                visible: false

                Behavior on opacity {
                    NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic }
                }
            }
        }

        HyprlandFocusGrab {
            id: grab
            windows: AppState.barWindow ? [ window, AppState.barWindow ] : [ window ]
            active: root.isReady
            onCleared: {
                if (root.isReady && grabGuard.passed) {
                    root.closePanel(true)
                }
            }
        }

        Timer {
            id: grabGuard
            property bool passed: false
            interval: 400
            running: root.isReady
            onTriggered: passed = true
        }

        Connections {
            target: root
            function onIsReadyChanged() { if (!root.isReady) grabGuard.passed = false }
        }

        Item {
            id: notificationEngine

            Component {
                id: notifySpawner
                Item {
                    id: spawnerItem
                    property string msg: ""
                    Process {
                        command: ["notify-send", "-a", "Task Board", "-u", "normal", "Task Reminder", spawnerItem.msg]
                        running: true
                    }
                    Timer {
                        interval: 3000
                        running: true
                        onTriggered: spawnerItem.destroy()
                    }
                }
            }

            function sendNotification(taskText) {
                notifySpawner.createObject(notificationEngine, { msg: taskText })
            }
        }

        Item {
            id: contentArea
            anchors.top: parent.top
            anchors.topMargin: 54
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right

            // Sidebar
            Rectangle {
                id: sidebar
                width: 320

                height: Math.min(contentArea.height - 24, sidebarLayout.implicitHeight)
                color: "transparent"
                anchors.left: parent.left
                anchors.leftMargin: Theme.spXl
                anchors.top: parent.top
                anchors.topMargin: Theme.spMd

                // Motion
                visible: motion.drawn
                scale: motion.scaleValue
                transformOrigin: Item.Left
                transform: Translate { x: motion.offsetValue }

                MouseArea {
                    anchors.fill: parent
                    onClicked: (mouse) => {}
                }

                ColumnLayout {
                    id: sidebarLayout
                    anchors.fill: parent
                    spacing: Theme.spMd
                    focus: true
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            root.closePanel(true);
                            event.accepted = true;
                        } else if (taskBoardWidget.handleKey(event)) {
                            event.accepted = true;
                        }
                    }

                    // Board
                    TaskBoard {
                        id: taskBoardWidget
                        panel: root
                        reveal: motion.stage(0.0)
                    }

                    // Timer
                    TimerCard {
                        id: bottomCardItem
                        panel: root
                        reveal: motion.stage(0.2)
                    }
                }            }
        }
    }
}

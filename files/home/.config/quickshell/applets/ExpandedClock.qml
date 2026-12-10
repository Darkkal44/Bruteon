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
import "./clock"

ShellRoot {
    id: root

    property bool isReady: false
    property var currentTime: new Date()
    property string digitalTime: "00:00 AM"
    property string currentDate: "Monday, January 1"
    property string greetingText: "Hello"
    property string monthYear: ""

    property int displayMonth: new Date().getMonth()
    property int displayYear: new Date().getFullYear()
    property int selectedDay: new Date().getDate()
    property int selectedMonth: new Date().getMonth()
    property int selectedYear: new Date().getFullYear()

    property int lastSecond: new Date().getSeconds()
    property real secondRotation: lastSecond * 6
    property int secondRevolutions: 0

    function getFormattedHour(date) {
        if (Settings.clock24) return (date.getHours() < 10 ? "0" : "") + date.getHours()
        var h = date.getHours() % 12
        return h ? h : 12
    }

    function getFormattedMinutes(date) {
        var m = date.getMinutes()
        return m < 10 ? "0" + m : m
    }

    function getAmPm(date) {
        return date.getHours() >= 12 ? "PM" : "AM"
    }

    property var dateEvents: ({})
    property int eventTick: 0

    FileView {
        id: eventsFile
        path: Quickshell.env("HOME") + "/.config/quickshell/data/events.json"
        watchChanges: true
        onFileChanged: reload()

        onLoaded: {
            if (eventsAdapter.events && typeof eventsAdapter.events === "object") {
                root.dateEvents = eventsAdapter.events
            } else {
                root.dateEvents = {}
            }
            root.eventTick++
        }

        JsonAdapter {
            id: eventsAdapter
            property var events: ({})
        }
    }

    function saveEvents() {
        eventsAdapter.events = root.dateEvents
        eventsFile.writeAdapter()
    }

    function hasEvent(y, m, d, tick) {
        return root.dateEvents && root.dateEvents[y + "-" + m + "-" + d] !== undefined
    }

    function getEventText(y, m, d, tick) {
        if (!root.dateEvents) return ""
        var ev = root.dateEvents[y + "-" + m + "-" + d]
        return ev ? ev.text : ""
    }

    function toggleEvent(y, m, d) {
        var key = y + "-" + m + "-" + d
        var temp = Object.assign({}, root.dateEvents || {})
        if (temp[key]) delete temp[key]
        else temp[key] = { text: "Marked" }
        root.dateEvents = temp
        root.eventTick++
        saveEvents()
    }

    function clearEvent(y, m, d) {
        var key = y + "-" + m + "-" + d
        var temp = Object.assign({}, root.dateEvents || {})
        if (temp[key]) delete temp[key]
        root.dateEvents = temp
        root.eventTick++
        saveEvents()
    }

    function openNote(y, m, d) {
        eventDialog.openDialog(y, m, d)
    }

    function setNote(y, m, d, text) {
        var key = y + "-" + m + "-" + d
        var temp = Object.assign({}, root.dateEvents || {})
        temp[key] = { text: text }
        root.dateEvents = temp
        root.eventTick++
        saveEvents()
    }

    // State
    Connections {
        target: AppState
        function onClockOpenChanged() {
            if (AppState.clockOpen) {
                root.isReady = true
                root.resetMonth()
            } else if (root.isReady) {
                root.closePanel()
            }
        }
    }

    Component.onCompleted: {
        root.resetMonth()
        if (AppState.clockOpen) {
            root.isReady = true
        }
    }

// Weather
    FileView {
        id: weatherCacheFile
        path: Quickshell.env("HOME") + "/.cache/quickshell-weather.json"
        watchChanges: true
        onFileChanged: reload()

        property var unitWatch: Connections {
            target: Settings
            function onTempFChanged() { weatherCacheFile.reload(); }
        }

        onLoaded: {
            if (weatherCacheAdapter.current_condition && weatherCacheAdapter.current_condition.length > 0) {
                let current = weatherCacheAdapter.current_condition[0]
                weatherCard.temp = (Settings.tempF ? current.temp_F : current.temp_C) + "°"
                weatherCard.feels = (Settings.tempF ? current.FeelsLikeF : current.FeelsLikeC) + "°"
                weatherCard.condition = current.weatherDesc[0].value.trim()
                weatherCard.days = weatherCacheAdapter.weather || []
                weatherCard.humidity = current.humidity + "%"
                weatherCard.wind = current.windspeedKmph + " km/h"

                if (weatherCacheAdapter.nearest_area && weatherCacheAdapter.nearest_area.length > 0) {
                    let area = weatherCacheAdapter.nearest_area[0]
                    if (area.areaName && area.areaName.length > 0) {
                        weatherCard.location = area.areaName[0].value
                    }
                }

                weatherCard.code = current.weatherCode
            }
        }

        JsonAdapter {
            id: weatherCacheAdapter
            property var current_condition: null
            property var nearest_area: null
            property var weather: null
        }
    }

    Timer {
        interval: 1000
        running: root.isReady
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var now = new Date()
            root.currentTime = now
            root.digitalTime = Qt.formatDateTime(now, Settings.timeFmt())
            root.currentDate = Qt.formatDateTime(now, "dddd, MMM d")

            // Greeting
            var h = now.getHours()
            var user = Quickshell.env("USER") || "user"
            user = user.charAt(0).toUpperCase() + user.slice(1)
            if (h >= 0 && h < 5) root.greetingText = "Good night, " + user
            else if (h < 12) root.greetingText = "Good morning, " + user
            else if (h < 17) root.greetingText = "Good afternoon, " + user
            else if (h < 21) root.greetingText = "Good evening, " + user
            else root.greetingText = "Good night, " + user

            var sec = now.getSeconds()
            if (root.lastSecond === 59 && sec === 0) root.secondRevolutions++
            root.lastSecond = sec
            root.secondRotation = (root.secondRevolutions * 360) + (sec * 6)
        }
    }

    ListModel {
        id: calendarModel
    }

    function prevMonth() {
        root.displayMonth--
        if (root.displayMonth < 0) { root.displayMonth = 11; root.displayYear--; }
        generateCalendar()
    }

    function nextMonth() {
        root.displayMonth++
        if (root.displayMonth > 11) { root.displayMonth = 0; root.displayYear++; }
        generateCalendar()
    }

    function resetMonth() {
        var now = new Date()
        root.displayMonth = now.getMonth()
        root.displayYear = now.getFullYear()
        root.selectedDay = now.getDate()
        root.selectedMonth = now.getMonth()
        root.selectedYear = now.getFullYear()
        generateCalendar()
    }

    function generateCalendar() {
        calendarModel.clear()
        var now = new Date()
        var year = root.displayYear
        var month = root.displayMonth

        var monthDate = new Date(year, month, 1)
        root.monthYear = Qt.formatDateTime(monthDate, "MMMM yyyy")

        var firstDay = monthDate.getDay()
        var daysInMonth = new Date(year, month + 1, 0).getDate()
        var daysInPrevMonth = new Date(year, month, 0).getDate()
        var totalSlots = 42

        var pYear = month === 0 ? year - 1 : year
        var pMonth = month === 0 ? 11 : month - 1

        for (var i = firstDay - 1; i >= 0; i--) {
            calendarModel.append({ "dayNum": daysInPrevMonth - i, "isCurrent": false, "isToday": false, "cellYear": pYear, "cellMonth": pMonth })
        }

        var today = now.getDate()
        var currentMonth = now.getMonth()
        var currentYear = now.getFullYear()

        for (var d = 1; d <= daysInMonth; d++) {
            var isT = (d === today && month === currentMonth && year === currentYear)
            calendarModel.append({ "dayNum": d, "isCurrent": true, "isToday": isT, "cellYear": year, "cellMonth": month })
        }

        var nYear = month === 11 ? year + 1 : year
        var nMonth = month === 11 ? 0 : month + 1
        var remaining = totalSlots - calendarModel.count
        for (var n = 1; n <= remaining; n++) {
            calendarModel.append({ "dayNum": n, "isCurrent": false, "isToday": false, "cellYear": nYear, "cellMonth": nMonth })
        }
    }

    function closePanel() {
        if (!isReady) return
        root.isReady = false
        AppState.clockOpen = false
    }

    // Motion
    SidebarMotion {
        id: motion
        open: root.isReady
        direction: 1
    }

    Shortcut {
        sequence: "Escape"
        enabled: AppState.clockOpen && !eventDialog.shown
        onActivated: root.closePanel()
    }

    PanelWindow {
        id: window
        focusable: AppState.clockOpen
        visible: true
        implicitWidth: 460

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: AppState.clockOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            right: true
        }

        color: "transparent"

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

        HyprlandFocusGrab {
            id: grab
            windows: AppState.barWindow ? [ window, AppState.barWindow ] : [ window ]
            active: AppState.clockOpen
            onCleared: if (clockGuard.passed) root.closePanel()
        }

        Timer {
            id: clockGuard
            property bool passed: false
            interval: 400
            running: AppState.clockOpen
            onTriggered: passed = true
        }

        Connections {
            target: AppState
            function onClockOpenChanged() { if (!AppState.clockOpen) clockGuard.passed = false }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closePanel()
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

                color: "transparent"
                anchors.top: parent.top
                anchors.topMargin: Theme.spMd
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Theme.spXl
                anchors.right: parent.right
                anchors.rightMargin: Theme.spXl
                focus: true

                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Escape) {
                        if (eventDialog.shown) eventDialog.close(); else root.closePanel();
                        event.accepted = true;
                    }
                }

                // Motion
                visible: motion.drawn
                opacity: motion.opacityValue
                scale: motion.scaleValue
                transformOrigin: Item.Right
                transform: Translate { x: motion.offsetValue }

                MouseArea {
                    anchors.fill: parent
                    onClicked: (mouse) => {}
                }

                Menu {
                    id: dayMenu
                    property int cY: -1
                    property int cM: -1
                    property int cD: -1

                    background: Rectangle {
                        implicitWidth: 160
                        color: Theme.base
                        radius: Theme.rCard
                        border.color: Theme.line
                        border.width: 1.5

                        KeycapShadow {
                            offset: 3
                            radius: parent.radius
                            z: -1
                        }
                    }

                    Action {
                        text: root.hasEvent(dayMenu.cY, dayMenu.cM, dayMenu.cD, root.eventTick) ? "Clear Event" : "Mark Date"
                        onTriggered: {
                            if (root.hasEvent(dayMenu.cY, dayMenu.cM, dayMenu.cD, root.eventTick)) root.clearEvent(dayMenu.cY, dayMenu.cM, dayMenu.cD)
                            else root.toggleEvent(dayMenu.cY, dayMenu.cM, dayMenu.cD)
                        }
                    }

                    Action {
                        text: (root.hasEvent(dayMenu.cY, dayMenu.cM, dayMenu.cD, root.eventTick) && root.getEventText(dayMenu.cY, dayMenu.cM, dayMenu.cD, root.eventTick) !== "Marked") ? "Edit Note..." : "Add Note..."
                        onTriggered: eventDialog.openDialog(dayMenu.cY, dayMenu.cM, dayMenu.cD)
                    }

                    delegate: MenuItem {
                        id: menuItem
                        contentItem: Text {
                            text: menuItem.text
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: Theme.fsTitle
                            font.bold: true
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: 8
                        }
                        background: Rectangle {
                            implicitHeight: 36
                            color: menuItem.highlighted ? Theme.container : "transparent"
                            radius: Theme.rChip
                            anchors.fill: parent
                            anchors.margins: Theme.spXs
                        }
                    }
                }

                // Note
                NoteSheet {
                    id: eventDialog
                    panel: root
                    column: clockColumn
                    cards: [clockFace, calendarCard, weatherCard]
                }

                ColumnLayout {
                    id: clockColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: Theme.spMd

                    // Fit scale
                    readonly property real fit: Math.min(1, sidebar.height / Math.max(1, implicitHeight))
                    transformOrigin: Item.TopRight
                    scale: fit

                // Clock
                ClockFace {
                    id: clockFace
                    panel: root
                }

                // Calendar
                CalendarCard {
                    id: calendarCard
                    panel: root
                    calendarModel: calendarModel
                    dayMenu: dayMenu
                }

                // Weather
                WeatherCard {
                    id: weatherCard
                    hourKey: new Date(root.currentTime).setMinutes(0, 0, 0)
                }

                // Cascade
                StaggerIn { target: clockFace; index: 0; active: root.isReady }
                StaggerIn { target: calendarCard; index: 1; active: root.isReady }
                StaggerIn { target: weatherCard; index: 2; active: root.isReady }
            }
        }
    }
}
}

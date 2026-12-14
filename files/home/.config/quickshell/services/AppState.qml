pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Layout
    property real barRightWidth: 0
    property real barLeftWidth: 0

    // Panels
    property bool clockOpen: false
    property bool dashboardOpen: false
    property bool notificationsOpen: false
    property bool tasksOpen: false
    property bool bluetoothOpen: false
    property bool wifiOpen: false
    property bool powerOpen: false
    property bool searchOpen: false
    property bool clipboardOpen: false
    property bool wallpaperOpen: false
    property bool lockOpen: false
    property bool switcherOpen: false
    property bool nowPlayingOpen: false
    property bool settingsOpen: false

    property var barWindow: null
    property var barWindows: []

    function addBarWindow(win) {
        if (!win || barWindows.indexOf(win) >= 0) return;
        barWindows = barWindows.concat([win]);
        if (!barWindow) barWindow = win;
    }

    function removeBarWindow(win) {
        barWindows = barWindows.filter(function(item) { return item !== win; });
        if (barWindow === win) barWindow = barWindows.length > 0 ? barWindows[0] : null;
    }

    // Every panel focus grab needs all bar windows, not just the primary one.
    function panelWindows(extra) {
        var list = [];
        var seed = extra || [];
        for (var i = 0; i < seed.length; i++) if (seed[i] && list.indexOf(seed[i]) < 0) list.push(seed[i]);
        for (var j = 0; j < barWindows.length; j++) if (barWindows[j] && list.indexOf(barWindows[j]) < 0) list.push(barWindows[j]);
        return list;
    }

    // Exclusive
    readonly property var panelFlags: ["clockOpen", "dashboardOpen", "notificationsOpen", "tasksOpen", "bluetoothOpen", "wifiOpen", "powerOpen", "searchOpen", "clipboardOpen", "wallpaperOpen", "switcherOpen", "nowPlayingOpen", "settingsOpen"]

    function appName(id) {
        if (!id) return "";
        var e = DesktopEntries.byId(id) || DesktopEntries.byId(id.toLowerCase()) || DesktopEntries.heuristicLookup(id);
        if (e && e.name) return e.name;
        var tail = id.split(".").pop();
        return tail.charAt(0).toUpperCase() + tail.slice(1);
    }

    function appIcon(id) {
        if (!id) return "";
        var direct = Quickshell.iconPath(id, true);
        if (direct) return direct;
        var e = DesktopEntries.byId(id) || DesktopEntries.byId(id.toLowerCase()) || DesktopEntries.heuristicLookup(id);
        if (!e || !e.icon) return "";
        return e.icon.startsWith("/") ? "file://" + e.icon : Quickshell.iconPath(e.icon, true);
    }

    function closeOthers(keep) {
        for (var i = 0; i < panelFlags.length; i++) {
            if (panelFlags[i] !== keep && root[panelFlags[i]]) root[panelFlags[i]] = false;
        }
    }

    onClockOpenChanged: if (clockOpen) closeOthers("clockOpen")
    onDashboardOpenChanged: if (dashboardOpen) closeOthers("dashboardOpen")
    onNotificationsOpenChanged: if (notificationsOpen) closeOthers("notificationsOpen")
    onTasksOpenChanged: if (tasksOpen) closeOthers("tasksOpen")
    onBluetoothOpenChanged: if (bluetoothOpen) closeOthers("bluetoothOpen")
    onWifiOpenChanged: if (wifiOpen) closeOthers("wifiOpen")
    onPowerOpenChanged: if (powerOpen) closeOthers("powerOpen")
    onSearchOpenChanged: if (searchOpen) closeOthers("searchOpen")
    onClipboardOpenChanged: if (clipboardOpen) closeOthers("clipboardOpen")
    onWallpaperOpenChanged: if (wallpaperOpen) closeOthers("wallpaperOpen")
    onSwitcherOpenChanged: if (switcherOpen) closeOthers("switcherOpen")
    onNowPlayingOpenChanged: if (nowPlayingOpen) closeOthers("nowPlayingOpen")
    onSettingsOpenChanged: if (settingsOpen) closeOthers("settingsOpen")

    // Persisted
    property alias dnd: adapter.dnd
    property alias hasUnreadDndNotifs: adapter.hasUnreadDndNotifs
    property alias avatarPath: adapter.avatarPath
    property alias pomoTimeLeft: adapter.pomoTimeLeft
    property alias pomoTotalDuration: adapter.pomoTotalDuration
    property alias pomoIsRunning: adapter.pomoIsRunning
    property alias pomoMode: adapter.pomoMode
    property alias pomoFocusDuration: adapter.pomoFocusDuration
    property alias pomoBreakDuration: adapter.pomoBreakDuration
    property alias pomoLongDuration: adapter.pomoLongDuration
    property alias pomoSwMs: adapter.pomoSwMs
    property alias pomoSwRunning: adapter.pomoSwRunning
    property alias pomoEndTime: adapter.pomoEndTime
    property alias pomoCycle: adapter.pomoCycle
    property alias focusTaskId: adapter.focusTaskId
    signal focusSessionCompleted()
    property alias swStartTime: adapter.swStartTime

    function save() {
        saveTimer.restart();
    }

    // Storage
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/quickshell/data/state.json"
        blockLoading: true
        onAdapterUpdated: root.save()
        onLoaded: root.armPomo()
        onLoadFailed: root.save()

        JsonAdapter {
            id: adapter
            property bool dnd: false
            property bool hasUnreadDndNotifs: false
            property string avatarPath: ""
            property int pomoTimeLeft: 1500
            property int pomoTotalDuration: 1500
            property bool pomoIsRunning: false
            property int pomoMode: 0
            property int pomoFocusDuration: 25
            property int pomoBreakDuration: 5
            property int pomoLongDuration: 15
            property int pomoSwMs: 0
            property bool pomoSwRunning: false
            property real pomoEndTime: 0
            property int pomoCycle: 0
            property int focusTaskId: 0
            property real swStartTime: 0
        }
    }

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: file.writeAdapter()
    }

    // Pomodoro
    onPomoIsRunningChanged: armPomo()
    onPomoEndTimeChanged: armPomo()

    function armPomo() {
        pomoTimer.stop();
        if (!pomoIsRunning) return;
        if (pomoEndTime <= 0) {
            pomoEndTime = Date.now() + pomoTimeLeft * 1000;
            return;
        }
        pomoTimer.interval = Math.max(1, pomoEndTime - Date.now());
        pomoTimer.start();
    }

    Timer {
        id: pomoTimer
        onTriggered: {
            if (!root.pomoIsRunning) return;
            if (Date.now() < root.pomoEndTime) {
                root.armPomo();
                return;
            }
            var finishedMode = root.pomoMode;
            root.pomoIsRunning = false;
            root.pomoTimeLeft = 0;
            root.pomoEndTime = 0;
            if (finishedMode === 0) {
                root.pomoCycle = root.pomoCycle + 1;
                root.focusSessionCompleted();
            } else if (finishedMode === 2) {
                root.pomoCycle = 0;
            }
            var done = finishedMode === 0 ? "Focus session finished!" : "Break is over!";
            Quickshell.execDetached(["notify-send", "-a", "Task Board", "-u", "normal", "Task Reminder", done]);
        }
    }
}

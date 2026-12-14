pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Appearance
    property alias themeMode: adapter.themeMode
    property alias darkFrom: adapter.darkFrom
    property alias darkTo: adapter.darkTo
    property alias shadowDepth: adapter.shadowDepth
    property alias uiScale: adapter.uiScale

    // Bar
    property alias barMode: adapter.barMode
    property alias barMonitors: adapter.barMonitors

    // Time
    property alias clock24: adapter.clock24
    property alias tempF: adapter.tempF

    // Notifications
    property alias notifTimeout: adapter.notifTimeout

    // Media
    property alias visualizer: adapter.visualizer
    property alias lyricsLead: adapter.lyricsLead

    // Bluetooth
    property alias btAutoConnect: adapter.btAutoConnect

    // Island
    property alias islandMusic: adapter.islandMusic
    property alias islandOsd: adapter.islandOsd
    property alias islandBluetooth: adapter.islandBluetooth
    property alias islandWifi: adapter.islandWifi
    property alias islandUpdates: adapter.islandUpdates
    property alias islandTimers: adapter.islandTimers
    property alias islandClipboard: adapter.islandClipboard
    property alias islandScreenshots: adapter.islandScreenshots
    property alias islandRecording: adapter.islandRecording
    property alias islandLockKeys: adapter.islandLockKeys
    property alias islandPrivacy: adapter.islandPrivacy
    property alias islandBattery: adapter.islandBattery
    property alias islandDownloads: adapter.islandDownloads
    property alias islandPassword: adapter.islandPassword
    property alias islandReminders: adapter.islandReminders

    // Schedule
    property int hour: new Date().getHours()
    readonly property bool scheduleDark: darkFrom > darkTo
        ? (hour >= darkFrom || hour < darkTo)
        : (hour >= darkFrom && hour < darkTo)
    readonly property bool dark: themeMode === 1 || (themeMode === 2 && scheduleDark)

    // Bar monitors
    // 0 = primary only, 1 = every monitor, 2 = the monitors picked below.
    readonly property var barScreens: {
        var screens = Quickshell.screens || [];
        if (screens.length === 0) return [];
        if (barMode === 1) return screens;
        if (barMode === 2) {
            var names = barMonitorNames();
            var picked = screens.filter(function(screen) { return names.indexOf(screen.name) >= 0; });
            return picked.length > 0 ? picked : screens.slice(0, 1);
        }
        return screens.slice(0, 1);
    }

    function barMonitorNames() {
        return (barMonitors || "").split(",").map(function(name) { return name.trim(); }).filter(function(name) { return name !== ""; });
    }

    function barMonitorEnabled(name) {
        return barMonitorNames().indexOf(name) >= 0;
    }

    function setBarMonitor(name, enabled) {
        var names = barMonitorNames();
        var at = names.indexOf(name);
        if (enabled && at < 0) names.push(name);
        if (!enabled && at >= 0) names.splice(at, 1);
        barMonitors = names.join(",");
    }

    Timer {
        interval: 30000
        running: root.themeMode === 2
        repeat: true
        triggeredOnStart: true
        onTriggered: root.hour = new Date().getHours()
    }

    // System sync
    onDarkChanged: syncTimer.restart()
    Component.onCompleted: syncTimer.restart()

    Timer {
        id: syncTimer
        interval: 250
        onTriggered: Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/scripts/apply_mode.sh", root.dark ? "dark" : "light"])
    }

    // Helpers
    function toggleDark() {
        themeMode = dark ? 0 : 1;
    }

    function saveNow() {
        file.writeAdapter();
    }

    function timeFmt(withAmPm) {
        return clock24 ? "HH:mm" : (withAmPm === false ? "h:mm" : "h:mm AP");
    }

    function reformatTime(s) {
        var m = /^\s*(\d{1,2})[:.](\d{2})\s*(?:([AaPp])\.?\s*[Mm]\.?)?\s*$/.exec(s || "");
        if (!m) return s || "";
        var h = parseInt(m[1]);
        if (m[3]) h = h % 12 + (m[3].toLowerCase() === "p" ? 12 : 0);
        var d = new Date();
        d.setHours(h, parseInt(m[2]), 0);
        return Qt.formatDateTime(d, timeFmt());
    }

    function hourLabel(h) {
        var d = new Date();
        d.setHours(h, 0, 0);
        return Qt.formatDateTime(d, clock24 ? "HH:mm" : "h AP");
    }

    function temp(c, f) {
        return tempF ? f + "°F" : c + "°C";
    }

    // Storage
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/quickshell/data/settings.json"
        blockLoading: true
        watchChanges: false
        onAdapterUpdated: saveTimer.restart()
        onLoadFailed: saveTimer.restart()

        JsonAdapter {
            id: adapter
            property int themeMode: 0
            property int darkFrom: 19
            property int darkTo: 7
            property real shadowDepth: 1.0
            property real uiScale: 1.0
            property int barMode: 0
            property string barMonitors: ""
            property bool clock24: false
            property bool tempF: false
            property int notifTimeout: 5
            property bool visualizer: true
            property real lyricsLead: 0.3
            property bool btAutoConnect: true
            property bool islandMusic: true
            property bool islandOsd: true
            property bool islandBluetooth: true
            property bool islandWifi: true
            property bool islandUpdates: true
            property bool islandTimers: true
            property bool islandClipboard: true
            property bool islandScreenshots: true
            property bool islandRecording: true
            property bool islandLockKeys: true
            property bool islandPrivacy: true
            property bool islandBattery: true
            property bool islandDownloads: true
            property bool islandPassword: true
            property bool islandReminders: true
        }
    }

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: file.writeAdapter()
    }

    // IPC
    IpcHandler {
        target: "theme"
        function toggle(): void { root.toggleDark(); }
        function dark(): void { root.themeMode = 1; }
        function light(): void { root.themeMode = 0; }
        function auto(): void { root.themeMode = 2; }
    }
}

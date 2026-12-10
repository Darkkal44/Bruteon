import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "./lock"
import "../services"

Scope {
    id: root

    // State
    property string buffer: ""
    property string pendingPassword: ""
    property string failText: ""
    property bool authFailed: false
    property bool verifying: false
    property bool accepted: false
    property bool showPassword: false
    property bool sessionLocked: false
    property bool surfaceReady: false
    property bool unlocking: false
    property string armed: ""
    property real wallTimestamp: Date.now()

    signal authFailedTriggered()

    readonly property string userName: (Quickshell.env("USER") || "user").toLowerCase()

    function reset() {
        buffer = "";
        pendingPassword = "";
        authFailed = false;
        verifying = false;
        accepted = false;
        showPassword = false;
        unlocking = false;
        armed = "";
    }

    // Clock
    property date now: new Date()
    readonly property int seconds: now.getSeconds()
    readonly property string hh: {
        var h = now.getHours();
        if (!Settings.clock24) h = h % 12 || 12;
        return (h < 10 ? "0" : "") + h;
    }
    readonly property string mm: Qt.formatDateTime(now, "mm")
    readonly property string ampm: now.getHours() >= 12 ? "PM" : "AM"
    readonly property string dayName: Qt.formatDateTime(now, "dddd")
    readonly property string dateText: Qt.formatDateTime(now, "d MMMM")
    readonly property string greeting: {
        var h = now.getHours();
        if (h < 5) return "Good night";
        if (h < 12) return "Good morning";
        if (h < 17) return "Good afternoon";
        if (h < 21) return "Good evening";
        return "Good night";
    }

    Timer {
        interval: 1000
        running: root.sessionLocked
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // Weather
    readonly property var weather: weatherAdapter.current_condition && weatherAdapter.current_condition.length > 0 ? weatherAdapter.current_condition[0] : null
    readonly property string weatherText: weather ? Settings.temp(weather.temp_C, weather.temp_F) + " " + weather.weatherDesc[0].value.trim() : ""
    readonly property string weatherIcon: {
        var d = weather ? weather.weatherDesc[0].value.toLowerCase() : "";
        if (d.includes("thunder") || d.includes("storm")) return "󰙾";
        if (d.includes("rain") || d.includes("drizzle")) return "󰖖";
        if (d.includes("snow")) return "󰼶";
        if (d.includes("fog") || d.includes("mist")) return "󰖑";
        var night = now.getHours() >= 18 || now.getHours() < 6;
        if (d.includes("partly")) return night ? "󰼱" : "󰖕";
        if (d.includes("cloud") || d.includes("overcast")) return "󰖐";
        return night ? "󰖔" : "󰖙";
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/quickshell-weather.json"
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: weatherAdapter
            property var current_condition: null
        }
    }

    // Status
    property string wifiName: ""
    property int battery: -1
    property bool charging: false
    property bool capsOn: false
    readonly property string batteryIcon: {
        if (charging) return "󰂄";
        var icons = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return icons[Math.max(0, Math.min(10, Math.round(battery / 10)))];
    }

    Process {
        id: statusProc
        command: ["sh", "-c", "for b in /sys/class/power_supply/BAT*; do [ -r $b/capacity ] && { echo \"bat $(cat $b/capacity) $(cat $b/status)\"; break; }; done; echo \"net $(nmcli -t -f TYPE,NAME connection show --active 2>/dev/null | sed -n 's/^802-11-wireless://p' | head -n1)\""]
        stdout: SplitParser {
            onRead: (line) => {
                if (line.startsWith("bat ")) {
                    var p = line.split(" ");
                    root.battery = parseInt(p[1]);
                    root.charging = p[2] === "Charging";
                } else if (line.startsWith("net ")) {
                    root.wifiName = line.slice(4).replace(/\\:/g, ":").trim();
                }
            }
        }
    }

    Timer {
        interval: 10000
        running: root.sessionLocked
        repeat: true
        triggeredOnStart: true
        onTriggered: statusProc.running = true
    }

    Process {
        id: capsProc
        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.capsOn = /[1-9]/.test(text)
        }
    }

    Timer {
        id: capsDelay
        interval: 120
        onTriggered: capsProc.running = true
    }

    function checkCaps() {
        capsDelay.restart();
    }

    // Power
    Timer {
        id: disarm
        interval: 3000
        onTriggered: root.armed = ""
    }

    function power(action) {
        if (action !== "suspend" && armed !== action) {
            armed = action;
            disarm.restart();
            return;
        }
        armed = "";
        Quickshell.execDetached(["systemctl", action]);
    }

    // Auth
    function type(text) {
        if (verifying || accepted) return;
        buffer = text;
        if (text !== "") authFailed = false;
    }

    function submit() {
        if (verifying || accepted || buffer === "") return;
        authFailed = false;
        verifying = true;
        pendingPassword = buffer;
        if (pam.active && pam.responseRequired) {
            pam.respond(pendingPassword);
            pendingPassword = "";
        } else if (!pam.start()) {
            fail("Could not start login check");
        }
    }

    function fail(reason) {
        verifying = false;
        pendingPassword = "";
        buffer = "";
        failText = reason;
        authFailed = true;
        authFailedTriggered();
    }

    PamContext {
        id: pam
        config: "system-auth"

        onResponseRequiredChanged: {
            if (responseRequired && root.pendingPassword !== "") {
                pam.respond(root.pendingPassword);
                root.pendingPassword = "";
            }
        }

        onCompleted: (result) => {
            if (result === PamResult.Success) {
                root.verifying = false;
                root.buffer = "";
                root.accepted = true;
                root.triggerUnlock();
            } else {
                root.fail(result === PamResult.MaxTries ? "Too many tries, wait a bit" : "Wrong password, try again");
            }
        }

        onError: root.fail("Login check failed")
    }

    // Session
    Connections {
        target: AppState
        function onLockOpenChanged() {
            if (AppState.lockOpen) {
                if (root.sessionLocked) return;
                root.reset();
                root.surfaceReady = false;
                root.now = new Date();
                root.wallTimestamp = Date.now();
                root.sessionLocked = true;
                root.checkCaps();
            } else {
                root.sessionLocked = false;
            }
        }
    }

    Timer {
        id: enterTimer
        interval: 60
        onTriggered: root.surfaceReady = true
    }

    Timer {
        id: exitTimer
        interval: 420
        onTriggered: {
            root.sessionLocked = false;
            AppState.lockOpen = false;
        }
    }

    function triggerUnlock() {
        Quickshell.execDetached(["hyprctl", "eval", "hl.config({ misc = { allow_session_lock_restore = true } })"]);
        Quickshell.execDetached(["loginctl", "unlock-session"]);
        leaveDelay.restart();
    }

    Timer {
        id: leaveDelay
        interval: 220
        onTriggered: {
            root.unlocking = true;
            exitTimer.start();
        }
    }

    WlSessionLock {
        id: lock
        locked: root.sessionLocked

        WlSessionLockSurface {
            color: "#0b0d10"

            LockView {
                anchors.fill: parent
                ctl: root
            }

            Component.onCompleted: enterTimer.restart()
        }
    }
}

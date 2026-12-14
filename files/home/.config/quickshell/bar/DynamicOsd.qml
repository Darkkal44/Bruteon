import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs.services

Item {
    id: osd

    property bool isReady: false
    property bool volumeActive: false
    property bool micOsdActive: false
    property bool brightnessActive: false
    property bool anyActive: volumeActive || micOsdActive || brightnessActive

    // Clipboard
    property bool clipboardActive: false
    property bool screenshotActive: false
    property bool isClipboardInitialized: false

    Timer {
        id: clipTimer
        interval: 2500
        repeat: false
        onTriggered: osd.clipboardActive = false
    }

    Timer {
        id: screenshotTimer
        interval: 2500
        repeat: false
        onTriggered: osd.screenshotActive = false
    }

    Timer {
        id: initClipboardTimer
        interval: 1000
        running: osd.isReady
        repeat: false
        onTriggered: osd.isClipboardInitialized = true
    }

    // Clipboard
    Process {
        id: clipWatchProc
        command: ["wl-paste", "--watch", "sh", "-c", "wl-paste --list-types 2>/dev/null | grep -q 'image/' && echo screenshot || echo copy"]
        running: osd.isReady
        stdout: SplitParser {
            onRead: data => {
                if (!osd.isClipboardInitialized) return;

                var event = data.trim();
                if (event === "screenshot") {
                    osd.screenshotActive = true;
                    screenshotTimer.restart();
                } else if (event === "copy") {
                    osd.clipboardActive = true;
                    clipTimer.restart();
                }
            }
        }
    }

    // Recording
    property bool screenRecordingActive: false
    property int recordingDuration: 0

    onScreenRecordingActiveChanged: {
        if (screenRecordingActive) {
            recordingDuration = 0;
        }
    }

    Timer {
        id: durationTimer
        interval: 1000
        running: osd.screenRecordingActive
        repeat: true
        onTriggered: {
            osd.recordingDuration += 1;
        }
    }

    function formatDuration(sec) {
        var m = Math.floor(sec / 60);
        var s = sec % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    Process {
        id: checkRecordProc
        command: ["pgrep", "-f", "gpu-screen-recorder -w (screen|region)"]
        running: osd.isReady
        stdout: StdioCollector {
            onStreamFinished: {
                osd.screenRecordingActive = (this.text.trim() !== "");
            }
        }
    }

    IpcHandler {
        target: "recording"
        function start(): void { osd.screenRecordingActive = true; }
        function stop(): void { osd.screenRecordingActive = false; }
    }

    // Updates
    property int pacmanUpdates: 0
    property int aurUpdates: 0
    property bool updatesActive: (pacmanUpdates + aurUpdates) > 0

    property int known: 0
    property bool silent: false

    signal updatesArrived()

    function recheck() {
        silent = true;
        updateCheckProc.running = false;
        updateCheckProc.running = true;
    }

    function dismissUpdates() {
        silent = true;
        pacmanUpdates = 0;
        aurUpdates = 0;
        recheckTimer.restart();
    }

    Timer {
        id: recheckTimer
        interval: 60000
        onTriggered: if (!IslandService.sysUpgrading) osd.recheck()
    }

    Process {
        id: updateCheckProc
        command: ["sh", "-c", "echo $(checkupdates 2>/dev/null | wc -l); echo $(yay -Qua 2>/dev/null | wc -l)"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n");
                if (lines.length >= 2) {
                    var pacCount = parseInt(lines[0].trim()) || 0;
                    var aurCount = parseInt(lines[1].trim()) || 0;
                    var arrived = !osd.silent && !IslandService.sysUpgrading && pacCount + aurCount > osd.known;
                    osd.known = pacCount + aurCount;
                    osd.silent = false;
                    osd.pacmanUpdates = pacCount;
                    osd.aurUpdates = aurCount;
                    if (arrived) osd.updatesArrived();
                }
            }
        }
    }

    Connections {
        target: IslandService
        function onUpgradeEnded() {
            osd.pacmanUpdates = 0;
            osd.aurUpdates = 0;
            recheckTimer.stop();
            osd.recheck();
        }
    }

    Timer {
        id: updateTimer
        interval: 3600000
        running: osd.isReady
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            updateCheckProc.running = true;
        }
    }

    // Modifiers
    property bool capsLockState: false
    property bool numLockState: false
    property bool modifierActive: false
    property string modifierLabel: ""
    property string modifierState: ""
    property bool isModifiersInitialized: false

    Timer {
        id: modifierTimer
        interval: 1500
        repeat: false
        onTriggered: osd.modifierActive = false
    }

    function triggerModifierOsd(label, state) {
        if (!isModifiersInitialized) return;
        osd.modifierLabel = label;
        osd.modifierState = state ? "ON" : "OFF";
        osd.modifierActive = true;
        modifierTimer.restart();
    }

    Timer {
        id: initModifiersTimer
        interval: 800
        running: osd.isReady
        repeat: false
        onTriggered: osd.isModifiersInitialized = true
    }

    GlobalShortcut {
        name: "capslock"
        description: "Caps Lock OSD"
        onPressed: lockQueryTimer.restart()
    }

    GlobalShortcut {
        name: "numlock"
        description: "Num Lock OSD"
        onPressed: lockQueryTimer.restart()
    }

    Timer {
        id: lockQueryTimer
        interval: 40
        onTriggered: lockQueryProc.running = true
    }

    Process {
        id: lockQueryProc
        command: ["hyprctl", "devices", "-j"]
        running: osd.isReady
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var kbs = JSON.parse(this.text).keyboards || [];
                    var kb = kbs.find(k => k.main) || kbs[0];
                    if (!kb) return;
                    var caps = !!kb.capsLock;
                    var num = !!kb.numLock;
                    if (caps !== osd.capsLockState) {
                        osd.capsLockState = caps;
                        osd.triggerModifierOsd("Caps Lock", caps);
                    } else if (num !== osd.numLockState) {
                        osd.numLockState = num;
                        osd.triggerModifierOsd("Num Lock", num);
                    }
                } catch (e) {}
            }
        }
    }

    // Bluetooth
    readonly property var btAdapter: Bluetooth.defaultAdapter
    property bool btActive: false
    property string btDeviceName: ""
    property string btStatusSuffix: ""
    property string btBattery: ""

    Timer {
        id: btTimer
        interval: 3000
        repeat: false
        onTriggered: osd.btActive = false
    }

    Instantiator {
        id: btMonitor
        model: osd.btAdapter ? osd.btAdapter.devices : []
        delegate: QtObject {
            property bool lastConnected: false

            readonly property bool isConnected: modelData.connected
            readonly property string deviceName: modelData.name || "Device"
            readonly property bool hasBattery: modelData.batteryAvailable
            readonly property real batteryLevel: modelData.battery

            onIsConnectedChanged: {
                if (isConnected && !lastConnected) {
                    var batteryText = hasBattery ? " • " + Math.round(batteryLevel * 100) + "%" : "";
                    osd.btDeviceName = deviceName;
                    osd.btStatusSuffix = " Connected";
                    osd.btBattery = batteryText;
                    osd.btActive = true;
                    btTimer.restart();
                } else if (!isConnected && lastConnected) {
                    osd.btDeviceName = deviceName;
                    osd.btStatusSuffix = " Disconnected";
                    osd.btBattery = "";
                    osd.btActive = true;
                    btTimer.restart();
                }
                lastConnected = isConnected;
            }

            Component.onCompleted: {
                lastConnected = isConnected;
            }
        }
    }

    // Wifi
    property bool wifiActive: false
    property string wifiSsidName: ""
    property string wifiStatusSuffix: ""
    property string wifiState: ""
    property bool isWifiInitialized: false
    property string lastWifiSsid: ""
    property bool lastWifiConnected: false

    Timer {
        id: wifiTimer
        interval: 3000
        repeat: false
        onTriggered: osd.wifiActive = false
    }

    function triggerWifiOsd(state, ssid) {
        if (!osd.isWifiInitialized) return;
        osd.wifiState = state;
        if (state === "connected") {
            osd.wifiSsidName = ssid;
            osd.wifiStatusSuffix = "Connected";
        } else {
            osd.wifiSsidName = "Wi-Fi";
            osd.wifiStatusSuffix = "Disconnected";
        }
        osd.wifiActive = true;
        wifiTimer.restart();
    }

    // Initial state
    Process {
        id: wifiInitProc
        command: ["sh", "-c", "nmcli -t -f active,ssid dev wifi | grep '^yes:' | cut -d: -f2-"]
        running: osd.isReady
        stdout: StdioCollector {
            onStreamFinished: {
                var ssid = this.text.trim();
                osd.lastWifiSsid = ssid;
                osd.lastWifiConnected = (ssid !== "");
                initDelayTimer.restart();
            }
        }
    }

    Timer {
        id: initDelayTimer
        interval: 1000
        repeat: false
        onTriggered: osd.isWifiInitialized = true
    }

    // Status
    Process {
        id: wifiStatusProc
        command: ["sh", "-c", "nmcli -t -f active,ssid dev wifi | grep '^yes:' | cut -d: -f2-"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var ssid = this.text.trim();
                var isConnected = (ssid !== "");
                if (osd.isWifiInitialized) {
                    if (isConnected && (!osd.lastWifiConnected || ssid !== osd.lastWifiSsid)) {
                        osd.triggerWifiOsd("connected", ssid);
                    } else if (!isConnected && osd.lastWifiConnected) {
                        osd.triggerWifiOsd("disconnected", "");
                    }
                }
                osd.lastWifiConnected = isConnected;
                osd.lastWifiSsid = ssid;
            }
        }
    }

    // Monitor
    Process {
        id: wifiWatchProc
        command: ["nmcli", "monitor"]
        running: osd.isWifiInitialized
        stdout: SplitParser {
            onRead: data => {
                if (osd.isWifiInitialized && (data.includes("Connectivity") || data.includes("primary connection"))) {
                    wifiStatusProc.running = true;
                }
            }
        }
    }

    property string lastActiveOsd: ""
    property string activeType: (lastActiveOsd === "volume" && volumeActive) ? "volume" :
                                (lastActiveOsd === "microphone" && micOsdActive) ? "microphone" :
                                (lastActiveOsd === "brightness" && brightnessActive) ? "brightness" :
                                volumeActive ? "volume" :
                                micOsdActive ? "microphone" :
                                brightnessActive ? "brightness" : ""

    // Volume, Microphone & Brightness
    property var activeSink: Pipewire.defaultAudioSink
    property real volumeLevel: activeSink && activeSink.audio ? activeSink.audio.volume : 0.0
    property bool isMuted: activeSink && activeSink.audio ? activeSink.audio.muted : false
    property real lastVolume: -1.0
    property bool lastMuted: false

    property var activeSource: Pipewire.defaultAudioSource
    property real micLevel: activeSource && activeSource.audio ? Math.max(0.0, Math.min(1.0, activeSource.audio.volume)) : 0.0
    property bool micMuted: activeSource && activeSource.audio ? activeSource.audio.muted : false
    property real lastMicVolume: -1.0
    property bool lastMicMuted: false

    property string backlightFolder: ""
    property real currentBrightness: 0.0
    property real maxBrightness: 100.0
    property bool isBrightnessInitialized: false

    function triggerOsd(type) {
        if (type === "volume") {
            volumeActive = true;
            volumeTimer.restart();
            lastActiveOsd = "volume";
        } else if (type === "microphone") {
            micOsdActive = true;
            micTimer.restart();
            lastActiveOsd = "microphone";
        } else if (type === "brightness") {
            brightnessActive = true;
            brightnessTimer.restart();
            lastActiveOsd = "brightness";
        }
    }

    function getVolumeIcon() {
        if (osd.isMuted) return "󰝟";
        if (osd.volumeLevel === 0.0) return "󰕿";
        if (osd.volumeLevel < 0.5) return "󰖀";
        return "󰕾";
    }

    function getMicIcon() {
        if (!osd.activeSource || !osd.activeSource.audio || osd.micMuted) return "󰍭";
        return "󰍬";
    }

    function getBrightnessIcon() {
        var bPercent = osd.currentBrightness / osd.maxBrightness;
        if (bPercent < 0.3) return "󰃞";
        if (bPercent < 0.7) return "󰃟";
        return "󰃠";
    }

    Process {
        id: findBacklight
        command: ["sh", "-c", "ls /sys/class/backlight | head -n1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var folder = this.text.trim();
                if (folder) {
                    osd.backlightFolder = folder;
                    maxReader.running = true;
                }
            }
        }
    }

    Process {
        id: maxReader
        command: ["sh", "-c", "cat /sys/class/backlight/" + osd.backlightFolder + "/max_brightness"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var maxVal = parseFloat(this.text.trim());
                if (!isNaN(maxVal) && maxVal > 0) {
                    osd.maxBrightness = maxVal;
                    brightnessWatcher.reload();
                    brightnessReader.running = true;
                }
            }
        }
    }

    FileView {
        id: brightnessWatcher
        path: osd.backlightFolder !== "" ? "/sys/class/backlight/" + osd.backlightFolder + "/actual_brightness" : ""
        watchChanges: true
        onFileChanged: {
            if (osd.backlightFolder !== "") {
                brightnessReader.running = true;
            }
        }
    }

    IpcHandler {
        target: "osd"
        function brightness(): void { brightnessReader.running = true; }
    }

    Process {
        id: brightnessReader
        command: ["sh", "-c", "cat /sys/class/backlight/" + osd.backlightFolder + "/actual_brightness"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var val = parseFloat(this.text.trim());
                if (!isNaN(val)) {
                    if (!osd.isBrightnessInitialized) {
                        osd.currentBrightness = val;
                        osd.isBrightnessInitialized = true;
                    } else {
                        osd.currentBrightness = val;
                        if (osd.isReady) {
                            osd.triggerOsd("brightness");
                        }
                    }
                }
            }
        }
    }

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink, Pipewire.defaultAudioSource ]
    }

    Connections {
        target: osd.activeSink ? osd.activeSink.audio : null
        ignoreUnknownSignals: true

        function onVolumeChanged() {
            var currentVol = osd.activeSink && osd.activeSink.audio ? osd.activeSink.audio.volume : 0.0;
            if (osd.isReady) {
                if (osd.lastVolume !== -1.0 && osd.lastVolume !== currentVol) {
                    osd.triggerOsd("volume");
                }
                osd.lastVolume = currentVol;
            } else {
                osd.lastVolume = currentVol;
            }
        }

        function onMutedChanged() {
            var currentMute = osd.activeSink && osd.activeSink.audio ? osd.activeSink.audio.muted : false;
            if (osd.isReady) {
                if (osd.lastVolume !== -1.0 && osd.lastMuted !== currentMute) {
                    osd.triggerOsd("volume");
                }
                osd.lastMuted = currentMute;
            } else {
                osd.lastMuted = currentMute;
                osd.lastVolume = osd.activeSink && osd.activeSink.audio ? osd.activeSink.audio.volume : 0.0;
            }
        }
    }

    Connections {
        target: osd.activeSource ? osd.activeSource.audio : null
        ignoreUnknownSignals: true

        function onVolumeChanged() {
            var currentVol = osd.activeSource && osd.activeSource.audio ? osd.activeSource.audio.volume : 0.0;
            if (osd.isReady) {
                if (osd.lastMicVolume !== -1.0 && osd.lastMicVolume !== currentVol) {
                    osd.triggerOsd("microphone");
                }
                osd.lastMicVolume = currentVol;
            } else {
                osd.lastMicVolume = currentVol;
            }
        }

        function onMutedChanged() {
            var currentMute = osd.activeSource && osd.activeSource.audio ? osd.activeSource.audio.muted : false;
            if (osd.isReady) {
                if (osd.lastMicVolume !== -1.0 && osd.lastMicMuted !== currentMute) {
                    osd.triggerOsd("microphone");
                }
                osd.lastMicMuted = currentMute;
            } else {
                osd.lastMicMuted = currentMute;
                osd.lastMicVolume = osd.activeSource && osd.activeSource.audio ? osd.activeSource.audio.volume : 0.0;
            }
        }
    }

    Timer {
        id: volumeTimer
        interval: 2000
        repeat: false
        onTriggered: volumeActive = false
    }

    Timer {
        id: micTimer
        interval: 2000
        repeat: false
        onTriggered: micOsdActive = false
    }

    Timer {
        id: brightnessTimer
        interval: 2000
        repeat: false
        onTriggered: brightnessActive = false
    }
}

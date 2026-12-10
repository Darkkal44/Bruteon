import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth
import "../components"
import "../services"
import "./dashboard"

// Root
ShellRoot {
    id: root

    // Slider
    property bool brightDragging: false

    // Media
    Binding {
        target: MediaService
        property: "dashboardVisualizer"
        value: root.isReady
    }

    property bool isReady: false
    property bool isClosing: false
    property bool isPickingAvatar: false

    property string wifiSsid: "Disconnected"
    property bool wifiConnected: false
    property real maxBrightness: 255.0
    property real currentBrightness: 128.0
    property real brightValue: 0.5
    property string brightUsage: "50%"

    // Metrics
    property string cpuUsage: "0%"
    property string ramUsage: "0%"
    property string diskUsage: "0%"
    property string uptimeStr: "0M"
    property real cpuValue: 0.0
    property real ramValue: 0.0
    property real diskValue: 0.0
    property real prevCpuIdle: 0
    property real prevCpuTotal: 0

    property string sysOs: "Arch Linux"
    property string sysShell: "sh"
    property string sysHost: "localhost"
    property string pacmanPkgs: "0"
    property string weatherTemp: "21°C"
    property string weatherDesc: "Clear Sky"
    property string weatherIcon: "󰖔"
    property string weatherHi: "--°"
    property string weatherLo: "--°"
    property string weatherPlace: ""
    property string weatherHumidity: "--"
    property string weatherWind: "--"

    readonly property real volumeLevel: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Math.max(0.0, Math.min(1.0, Pipewire.defaultAudioSink.audio.volume)) : 0.0

    readonly property bool bluetoothEnabled: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false
    readonly property bool bluetoothConnected: {
        if (!Bluetooth.defaultAdapter || !Bluetooth.defaultAdapter.devices) return false;
        var list = Bluetooth.defaultAdapter.devices.values || [];
        return list.some(d => d.connected);
    }

    readonly property string bluetoothConnectedDevice: {
        if (!bluetoothEnabled) return "Disabled";
        var list = Bluetooth.defaultAdapter.devices ? Bluetooth.defaultAdapter.devices.values : [];
        var hit = list.find(d => d.connected);
        return hit ? hit.name : "Enabled";
    }

    property int avatarVersion: 0
    readonly property string avatarLocalPath: "file://" + Quickshell.env("HOME") + "/.config/quickshell/assets/avatar.png"

    Process {
        id: copyAvatarProc
        running: false
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.avatarVersion += 1;
                Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/sddm_sync.py", "--avatar"]);
            }
        }
    }

    // Picker
    Process {
        id: filePickerProc
        command: ["sh", "-c", "zenity --file-selection --title='Choose Avatar' --file-filter='Images | *.png *.jpg *.jpeg *.webp' 2>/dev/null || kdialog --getopenfilename ~ 'Images (*.png *.jpg *.jpeg *.webp)' 2>/dev/null"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var selected = this.text.trim();
                if (selected !== "") {
                    root.saveAvatarDirect(selected);
                }
            }
        }
    }

    function saveAvatarDirect(src) {
        if (!src) return;
        AppState.avatarPath = src;
        if (src.startsWith("~/")) {
            src = Quickshell.env("HOME") + src.slice(1);
        }
        copyAvatarProc.command = [
            "sh", "-c",
            "mkdir -p \"$HOME/.config/quickshell/assets\" && cp \"$1\" \"$HOME/.config/quickshell/assets/avatar.png\"",
            "sh",
            src
        ];
        copyAvatarProc.running = true;
    }



    // Clock
    property string clockTimeStr: "10:30"
    property string clockDateStr: "Wednesday, May 2022"
    property string clockHourStr: "10"
    property string clockMinStr: "30"
    property string clockAmPmStr: "AM"
    property int clockSeconds: 0
    property string clockDayNameStr: "Wednesday"
    property string clockDateLongStr: "May 2022"

    Timer {
        id: clockTicker
        interval: 1000
        running: root.isReady
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var d = new Date();
            root.clockTimeStr = Qt.formatDateTime(d, Settings.timeFmt());
            root.clockDateStr = Qt.formatDateTime(d, "dddd, MMMM yyyy");

            var hours = d.getHours();
            var hours12 = hours % 12;
            hours12 = hours12 ? hours12 : 12;
            var shown = Settings.clock24 ? hours : hours12;
            root.clockHourStr = (shown < 10 ? "0" : "") + shown;

            root.clockMinStr = Qt.formatDateTime(d, "mm");
            root.clockAmPmStr = Settings.clock24 ? "" : Qt.formatDateTime(d, "ap").toUpperCase();
            root.clockSeconds = d.getSeconds();
            root.clockDayNameStr = Qt.formatDateTime(d, "dddd");
            root.clockDateLongStr = Qt.formatDateTime(d, "MMMM d, yyyy");
        }
    }

// State
    Connections {
        target: AppState
        function onDashboardOpenChanged() {
            if (AppState.dashboardOpen) {
                root.isClosing = false;
                root.isReady = true;
            } else if (root.isReady && !root.isClosing) {
                root.closePanel();
            }

        }
    }

    // Deferred polling
    property bool settled: false
    onIsReadyChanged: {
        if (isReady) settleTimer.restart()
        else { settleTimer.stop(); settled = false }
    }

    Timer {
        id: settleTimer
        interval: 450
        onTriggered: root.settled = true
    }

    Timer {
        id: statsTimer
        interval: 3000
        running: root.settled
        repeat: true
        triggeredOnStart: true
        onTriggered: root.pollStats()
    }

    Timer {
        id: diskTimer
        interval: 60000
        running: root.settled
        repeat: true
        onTriggered: diskProc.running = true
    }

    property real pkgsStamp: 0

    function refreshSlow() {
        if (Date.now() - pkgsStamp < 300000) return
        pkgsStamp = Date.now()
        diskProc.running = true
        pkgsProc.running = true
    }

    onSettledChanged: if (settled) refreshSlow()

    Connections {
        target: IslandService
        function onUpgradeEnded() { root.pkgsStamp = 0 }
    }

    function pollStats() {
        statFile.reload()
        memFile.reload()
        uptimeFile.reload()
        brightnessGetProc.running = true
    }

    function getWeatherIcon(code) {
        const c = parseInt(code)
        switch (c) {
            case 113: return "󰖙"
            case 116: return "󰖕"
            case 119: case 122: return "󰖐"
            case 176: case 263: case 266: case 293: case 296: return "󰖗"
            case 302: case 308: case 356: return "󰖖"
            case 200: case 386: case 389: return "󰙾"
            default: return "󰖐"
        }
    }

    // Metrics
    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            var cpuMatch = text().match(/^cpu\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)/m);
            if (!cpuMatch) return;
            var u = parseInt(cpuMatch[1]), n = parseInt(cpuMatch[2]), s = parseInt(cpuMatch[3]);
            var i = parseInt(cpuMatch[4]), w = parseInt(cpuMatch[5]), q = parseInt(cpuMatch[6]);
            var sq = parseInt(cpuMatch[7]), st = parseInt(cpuMatch[8]);
            var idle = i + w;
            var total = u + n + s + i + w + q + sq + st;
            if (root.prevCpuTotal > 0) {
                var diffTotal = total - root.prevCpuTotal;
                var diffIdle = idle - root.prevCpuIdle;
                var usage = diffTotal > 0 ? Math.max(0, Math.min(1.0, (diffTotal - diffIdle) / diffTotal)) : 0;
                root.cpuValue = usage;
                root.cpuUsage = Math.round(usage * 100) + "%";
            }
            root.prevCpuIdle = idle;
            root.prevCpuTotal = total;
        }
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            var raw = text();
            var memTotalMatch = raw.match(/^MemTotal:\s+(\d+)\s+kB/m);
            var memAvailMatch = raw.match(/^MemAvailable:\s+(\d+)\s+kB/m);
            if (!memTotalMatch || !memAvailMatch) return;
            var totalMem = parseInt(memTotalMatch[1]);
            var usedMem = totalMem - parseInt(memAvailMatch[1]);
            var memRatio = totalMem > 0 ? (usedMem / totalMem) : 0;
            root.ramValue = memRatio;
            root.ramUsage = Math.round(memRatio * 100) + "%";
        }
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: {
            var sec = parseInt(text());
            if (isNaN(sec)) return;
            var d = Math.floor(sec / 86400);
            var h = Math.floor((sec % 86400) / 3600);
            var m = Math.floor((sec % 3600) / 60);
            var up = "";
            if (d > 0) up += d + "D ";
            if (h > 0) up += h + "H ";
            up += m + "M";
            root.uptimeStr = up.trim();
        }
    }

    Process {
        id: diskProc
        command: ["df", "--output=pcent", "/"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var hit = this.text.match(/(\d+)%/);
                if (!hit) return;
                var diskVal = parseInt(hit[1]);
                root.diskValue = diskVal / 100.0;
                root.diskUsage = diskVal + "%";
            }
        }
    }

    Process {
        id: osProc
        command: ["sh", "-c", "grep '^NAME=' /etc/os-release | cut -d= -f2 | tr -d '\"'"]
        running: true
        stdout: SplitParser { onRead: (line) => { root.sysOs = line.trim(); } }
    }

    Process {
        id: shellProc
        command: ["sh", "-c", "echo $SHELL | awk -F/ '{print $NF}'"]
        running: true
        stdout: SplitParser { onRead: (line) => { root.sysShell = line.trim(); } }
    }

    Process {
        id: hostProc
        command: ["uname", "-n"]
        running: true
        stdout: SplitParser { onRead: (line) => { root.sysHost = line.trim(); } }
    }

    Process {
        id: pkgsProc
        command: ["sh", "-c", "pacman -Q | wc -l"]
        running: false
        stdout: SplitParser { onRead: (line) => { root.pacmanPkgs = line.trim(); } }
    }

    FileView {
        id: weatherCacheFile
        path: Quickshell.env("HOME") + "/.cache/quickshell-weather.json"
        watchChanges: true
        onFileChanged: reload()

        onLoaded: {
            if (weatherCacheAdapter.current_condition && weatherCacheAdapter.current_condition.length > 0) {
                let current = weatherCacheAdapter.current_condition[0]
                root.weatherTemp = Settings.temp(current.temp_C, current.temp_F)
                root.weatherDesc = current.weatherDesc[0].value
                root.weatherIcon = root.getWeatherIcon(current.weatherCode)
                root.weatherHumidity = current.humidity + "%"
                root.weatherWind = current.windspeedKmph + " km/h"
            }
            if (weatherCacheAdapter.weather && weatherCacheAdapter.weather.length > 0) {
                let day = weatherCacheAdapter.weather[0]
                root.weatherHi = (Settings.tempF ? day.maxtempF : day.maxtempC) + "°"
                root.weatherLo = (Settings.tempF ? day.mintempF : day.mintempC) + "°"
            }
            if (weatherCacheAdapter.nearest_area && weatherCacheAdapter.nearest_area.length > 0) {
                let area = weatherCacheAdapter.nearest_area[0]
                if (area.areaName && area.areaName.length > 0) root.weatherPlace = area.areaName[0].value
            }
        }

        property var unitWatch: Connections {
            target: Settings
            function onTempFChanged() { weatherCacheFile.reload(); }
        }

        JsonAdapter {
            id: weatherCacheAdapter
            property var current_condition: null
            property var weather: null
            property var nearest_area: null
        }
    }

    Process { id: wifiToggleProc; command: ["sh", "-c", "nmcli radio wifi | grep -q 'enabled' && nmcli radio wifi off || nmcli radio wifi on"]; running: false }
    Process { id: btToggleProc; command: ["sh", "-c", "rfkill list bluetooth | grep -q 'blocked: yes' && rfkill unblock bluetooth || rfkill block bluetooth"]; running: false }

    Process {
        id: brightnessMaxProc
        command: ["brightnessctl", "m"]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var val = parseFloat(line.trim());
                if (!isNaN(val) && val > 0) {
                    root.maxBrightness = val;
                    if (!root.brightDragging) {
                        root.brightValue = root.currentBrightness / root.maxBrightness;
                        root.brightUsage = Math.round(root.brightValue * 100) + "%";
                    }
                }
            }
        }
    }

    Process {
        id: brightnessGetProc
        command: ["brightnessctl", "g"]
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                var val = parseFloat(line.trim());
                if (!isNaN(val)) {
                    root.currentBrightness = val;
                    if (root.maxBrightness > 0 && !root.brightDragging) {
                        root.brightValue = root.currentBrightness / root.maxBrightness;
                        root.brightUsage = Math.round(root.brightValue * 100) + "%";
                    }
                }
            }
        }
    }

    Process {
        id: brightnessSetProc
        command: ["brightnessctl", "set", "0%"]
        running: false
    }

    property real targetBrightnessValue: 0.5

    function setBrightness(percentage) {
        root.targetBrightnessValue = percentage;
        brightnessTimer.restart();
    }

    Timer {
        id: brightnessTimer
        interval: 30
        repeat: false
        onTriggered: {
            brightnessSetProc.command = ["brightnessctl", "set", Math.round(root.targetBrightnessValue * 100) + "%"];
            brightnessSetProc.running = true;
        }
    }

    Component.onCompleted: {
        Qt.callLater(function() {
            if (AppState.dashboardOpen) {
                root.isReady = true;
            }
            brightnessMaxProc.running = true;
            brightnessGetProc.running = true;
            root.pollStats();
            root.refreshSlow();
        });
    }

    function closePanel() {
        if (isClosing) return;
        isClosing = true;
        root.isReady = false;
        AppState.dashboardOpen = false;
        closeTimer.start();
    }

    Timer {
        id: closeTimer
        interval: 180
        running: false
        repeat: false
        onTriggered: {
            root.isClosing = false;
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: AppState.dashboardOpen
        onActivated: root.closePanel()
    }

    PanelWindow {
        id: window
        color: "transparent"
        focusable: AppState.dashboardOpen
        visible: AppState.dashboardOpen || root.isClosing

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        exclusionMode: ExclusionMode.Ignore
        Region {
            id: barClear
            y: 54
            width: window.width
            height: Math.max(0, window.height - 54)
        }

        mask: (root.isReady && !root.isClosing) ? barClear : emptyRegion

        Region {
            id: emptyRegion
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closePanel()
        }

        HyprlandFocusGrab {
            id: focusGrab
            windows: AppState.barWindow ? [ window, AppState.barWindow ] : [ window ]
            active: root.isReady && !root.isClosing
            onCleared: {
                if (root.isReady) {
                    root.closePanel();
                }
            }
        }

        Item {
            id: contentArea
            anchors.fill: parent

            Item {
                id: dashboardContainer
                width: 840
                height: 512
                anchors.centerIn: parent

                property bool isVisible: root.isReady && !root.isClosing
                property real yOffset: 40

                opacity: 0.0
                scale: 0.90
                transform: Translate { y: dashboardContainer.yOffset }

                state: dashboardContainer.isVisible ? "visible" : "hidden"

                states: [
                    State {
                        name: "visible"
                        PropertyChanges { target: dashboardContainer; opacity: 1.0; scale: 1.0; yOffset: 0 }
                    },
                    State {
                        name: "hidden"
                        PropertyChanges { target: dashboardContainer; opacity: 0.0; scale: 0.90; yOffset: 40 }
                    }
                ]

                // Transitions
                transitions: [
                    Transition {
                        to: "visible"
                        ParallelAnimation {
                            NumberAnimation { target: dashboardContainer; property: "opacity"; from: 0.0; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
                            NumberAnimation { target: dashboardContainer; property: "scale"; from: 0.92; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
                            NumberAnimation { target: dashboardContainer; property: "yOffset"; from: 20; to: 0; duration: Theme.durMed; easing.type: Easing.OutCubic }
                        }
                    },
                    Transition {
                        to: "hidden"
                        ParallelAnimation {
                            NumberAnimation { target: dashboardContainer; property: "opacity"; to: 0.0; duration: Theme.durFast; easing.type: Easing.OutCubic }
                            NumberAnimation { target: dashboardContainer; property: "scale"; to: 0.94; duration: Theme.durFast; easing.type: Easing.OutCubic }
                            NumberAnimation { target: dashboardContainer; property: "yOffset"; to: 15; duration: Theme.durFast; easing.type: Easing.OutCubic }
                        }
                    }
                ]

                KeycapShadow {
                    offset: 6
                    radius: Theme.rPanel
                }

                // Body
                Rectangle {
                    id: dashboardBody
                    anchors.fill: parent
                    radius: Theme.rPanel
                    color: Theme.panel
                    border.color: Theme.lineOuter
                    border.width: 2.0
                    focus: true

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            root.closePanel();
                            event.accepted = true;
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: (mouse) => { mouse.accepted = true; }
                    }

                    // Profile
                    ProfileCard {
                        id: profileCard
                        dash: root
                        x: 20; y: 16
                        onAvatarRequested: avatarDialog.openDialog()
                    }

                    // Launcher
                    LauncherDrawer {
                        id: launcherDrawer
                        dash: root
                        x: 20; y: 218
                    }

                    // Clock
                    ClockWidget {
                        id: clockWidget
                        dash: root
                        x: 202; y: 16
                    }

                    // Weather
                    WeatherWidget {
                        id: weatherWidget
                        dash: root
                        x: 202; y: 108
                    }

                    // Sliders
                    SlideTubes {
                        id: slideTubes
                        dash: root
                        x: 464; y: 16
                    }

                    // Specs
                    SystemSpecs {
                        id: systemSpecs
                        dash: root
                        x: 566; y: 16
                    }

                    // Media
                    MediaDeck {
                        id: mediaDeck
                        dash: root
                        x: 202; y: 260
                    }

                    // System
                    SystemStats {
                        id: systemStats
                        dash: root
                        x: 650; y: 260
                    }

                    // Links
                    QuickLinks {
                        id: quickLinks
                        dash: root
                        x: 202; y: 412
                    }

                    // Agenda
                    UpNext {
                        id: upNext
                        dash: root
                        x: 514; y: 412
                    }

                    // Cascade
                    StaggerIn { target: profileCard; index: 0; active: dashboardContainer.isVisible }
                    StaggerIn { target: clockWidget; index: 1; active: dashboardContainer.isVisible }
                    StaggerIn { target: systemSpecs; index: 2; active: dashboardContainer.isVisible }
                    StaggerIn { target: slideTubes; index: 3; active: dashboardContainer.isVisible }
                    StaggerIn { target: launcherDrawer; index: 4; active: dashboardContainer.isVisible }
                    StaggerIn { target: weatherWidget; index: 5; active: dashboardContainer.isVisible }
                    StaggerIn { target: mediaDeck; index: 6; active: dashboardContainer.isVisible }
                    StaggerIn { target: systemStats; index: 7; active: dashboardContainer.isVisible }
                    StaggerIn { target: quickLinks; index: 8; active: dashboardContainer.isVisible }
                    StaggerIn { target: upNext; index: 9; active: dashboardContainer.isVisible }
                }
            }

            // Dialog
            Rectangle {
                id: avatarDialog
                anchors.fill: parent
                color: "transparent"
                opacity: 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                z: 110

                function openDialog() {
                    avatarInput.text = AppState.avatarPath;
                    opacity = 1;
                    avatarInput.forceActiveFocus();
                }

                function closeDialog() {
                    opacity = 0;
                    avatarInput.focus = false;
                }

                function saveAvatar() {
                    let src = avatarInput.text.trim();
                    AppState.avatarPath = src;

                    if (src.startsWith("~/")) {
                        src = Quickshell.env("HOME") + src.slice(1);
                    }

                    copyAvatarProc.command = [
                        "sh", "-c",
                        "mkdir -p \"$HOME/.config/quickshell/assets\" && cp \"$1\" \"$HOME/.config/quickshell/assets/avatar.png\"",
                        "sh",
                        src
                    ];
                    copyAvatarProc.running = true;
                    avatarDialog.closeDialog();
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: avatarDialog.closeDialog()
                }

                Item {
                    width: 360; height: 160
                    anchors.centerIn: parent

                    KeycapShadow {
                        offset: 4
                        radius: Theme.rCard
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: Theme.base
                        radius: Theme.rCard
                        border.color: Theme.lineOuter
                        border.width: 2.0

                        MouseArea { anchors.fill: parent }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.spLg
                            spacing: Theme.spMd

                            Text {
                                text: "Set Profile Picture"
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsTitle
                                color: Theme.ink
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spSm

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 38
                                    radius: Theme.rCard
                                    color: Theme.base
                                    border.color: Theme.line
                                    border.width: avatarInput.activeFocus ? 2.0 : 1.5

                                    TextField {
                                        id: avatarInput
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spMd
                                        anchors.rightMargin: Theme.spMd
                                        color: Theme.ink
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsBody
                                        placeholderText: "e.g. ~/Pictures/avatar.png"
                                        placeholderTextColor: Theme.outline
                                        background: Item {}
                                        selectByMouse: true
                                        onAccepted: avatarDialog.saveAvatar()
                                        Keys.onPressed: (event) => {
                                            if (event.key === Qt.Key_Escape) {
                                                avatarDialog.closeDialog();
                                                event.accepted = true;
                                            }
                                        }
                                    }
                                }

                                KeycapButton {
                                    width: 72; height: 38
                                    radius: Theme.rCard
                                    icon: "󰉋"
                                    text: "Browse"
                                    iconSize: 12
                                    textSize: Theme.fsSmall
                                    color: Theme.container
                                    hoverColor: Theme.lavender
                                    onClicked: {
                                        avatarDialog.closeDialog();
                                        root.closePanel();
                                        filePickerProc.running = true;
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spSm

                                Item { Layout.fillWidth: true }

                                KeycapButton {
                                    width: 74; height: 30
                                    radius: Theme.rChip
                                    text: "Cancel"
                                    textSize: Theme.fsBody
                                    color: Theme.base
                                    hoverColor: Theme.rose
                                    onClicked: avatarDialog.closeDialog()
                                }

                                KeycapButton {
                                    width: 74; height: 30
                                    radius: Theme.rChip
                                    text: "Save"
                                    textSize: Theme.fsBody
                                    color: Theme.peach
                                    hoverColor: Theme.mint
                                    onClicked: avatarDialog.saveAvatar()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

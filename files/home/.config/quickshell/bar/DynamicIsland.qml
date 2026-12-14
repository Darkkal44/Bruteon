import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs.services
import qs.components
import "./island"

// Root
Item {
    id: pill

    // Config
    property bool isReady: false
    property var parentWindow: null
    property string activeExpansion: ""
    readonly property bool isExpanded: activeExpansion !== ""
    readonly property color inkColor: Theme.ink
    readonly property real springK: 9.0
    readonly property real springDamp: 0.5

    // Sizing
    readonly property real osdBarWidth: activeOsdCount > 1 ? 80 : 110
    property real currentTimestamp: Date.now()

    // OSD States
    property bool rightUpdateActive: Settings.islandUpdates && !rightAuthActive && (IslandService.upgrading || (!IslandService.sysUpgrading && osd.updatesActive && !updatesOsdActive && displayedHudOwner !== "updates"))
    property bool rightPomoActive: pomoActiveInPill && displayedHudOwner !== "pomodoro"
    property bool rightSwActive: swActiveInPill && displayedHudOwner !== "stopwatch" && displayedHudOwner !== "pomodoro"
    property bool rightClipActive: Settings.islandClipboard && osd.clipboardActive
    property bool rightScreenshotActive: Settings.islandScreenshots && osd.screenshotActive
    property bool rightModifierActive: Settings.islandLockKeys && osd.modifierActive
    property bool rightCamActive: Settings.islandPrivacy && PrivacyService.cameraActive
    property bool rightBatActive: Settings.islandBattery && IslandService.batteryLow
    property bool rightAuthActive: Settings.islandPassword && IslandService.authNeeded
    property bool rightDlActive: Settings.islandDownloads && IslandService.downloading && !rightAuthActive
    property bool rightMicActive: Settings.islandPrivacy && PrivacyService.micActive
    property bool rightRecActive: Settings.islandRecording && osd.screenRecordingActive
    readonly property bool anyRightPillActive: rightRecActive || rightAuthActive || rightBatActive || rightDlActive || rightCamActive || rightMicActive || rightUpdateActive || rightPomoActive || rightSwActive || rightClipActive || rightScreenshotActive || rightModifierActive

    // Status
    property bool smoothMusicActive: Settings.islandMusic && MediaService.hasPlayer && MediaService.cleanTitle !== ""
    property bool pomoActiveInPill: Settings.islandTimers && AppState.pomoIsRunning && !AppState.tasksOpen
    property bool swActiveInPill: Settings.islandTimers && (AppState.pomoSwRunning || AppState.pomoSwMs > 0) && !AppState.tasksOpen
    property int activeOsdCount: (osd.volumeActive ? 1 : 0) + (osd.micOsdActive ? 1 : 0) + (osd.brightnessActive ? 1 : 0)
    property int totalUpdates: osd.pacmanUpdates + osd.aurUpdates
    property bool updatesOsdActive: false

    onTotalUpdatesChanged: {
        if (totalUpdates === 0) {
            updatesOsdActive = false;
            updatesOsdTimer.stop();
        }
    }

    Connections {
        target: osd
        function onUpdatesArrived() {
            if (!pill.isReady) return;
            pill.updatesOsdActive = true;
            updatesOsdTimer.restart();
        }
    }

    Timer {
        id: updatesOsdTimer
        interval: 3500
        repeat: false
        onTriggered: pill.updatesOsdActive = false
    }

    // HUD Priority
    property string leftHudOwner: {
        return (function() {
            if (osd.btActive && Settings.islandBluetooth) return "bluetooth";
            if (osd.wifiActive && Settings.islandWifi) return "wifi";
            if (osd.anyActive && Settings.islandOsd) return "osd";
            if (IslandService.current !== null) return "notice";
            if (pill.updatesOsdActive && Settings.islandUpdates) return "updates";
            if (pill.smoothMusicActive) return "music";
            if (pomoActiveInPill) return "pomodoro";
            if (swActiveInPill) return "stopwatch";
            return "";
        })()
    }

    property string displayedHudOwner: ""
    property real hudContentOpacity: 1.0
    property real hudContentScale: 1.0
    property real hudContentY: 0.0

    onLeftHudOwnerChanged: {
        if (leftHudOwner === "") {
            hudSettle.restart();
        } else {
            hudSettle.stop();
            syncHud();
        }
    }

    Timer {
        id: hudSettle
        interval: 80
        onTriggered: pill.syncHud()
    }

    function syncHud() {
        if (leftHudOwner === displayedHudOwner) {
            if (hudSwapAnim.running) {
                hudSwapAnim.stop();
                hudInAnim.restart();
            }
            return;
        }
        if (displayedHudOwner === "") {
            hudInAnim.stop();
            displayedHudOwner = leftHudOwner;
            hudContentOpacity = 0.0;
            hudContentScale = 0.94;
            hudContentY = 5.0;
            hudInAnim.restart();
            return;
        }
        if (!hudSwapAnim.running) {
            hudInAnim.stop();
            hudSwapAnim.restart();
        }
    }

    // Transitions
    ParallelAnimation {
        id: hudInAnim
        NumberAnimation { target: pill; property: "hudContentOpacity"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
        NumberAnimation { target: pill; property: "hudContentScale"; to: 1.0; duration: Theme.durSlow; easing.type: Easing.OutCubic }
        NumberAnimation { target: pill; property: "hudContentY"; to: 0.0; duration: Theme.durSlow; easing.type: Easing.OutCubic }
    }

    SequentialAnimation {
        id: hudSwapAnim
        onFinished: pill.syncHud()
        ParallelAnimation {
            NumberAnimation { target: pill; property: "hudContentOpacity"; to: 0.0; duration: Theme.durInstant; easing.type: Easing.OutCubic }
            NumberAnimation { target: pill; property: "hudContentScale"; to: 0.96; duration: Theme.durInstant; easing.type: Easing.OutCubic }
            NumberAnimation { target: pill; property: "hudContentY"; to: -3.0; duration: Theme.durInstant; easing.type: Easing.OutCubic }
        }
        ScriptAction {
            script: {
                pill.displayedHudOwner = pill.leftHudOwner;
                pill.hudContentScale = 0.94;
                pill.hudContentY = 5.0;
            }
        }
        ParallelAnimation {
            NumberAnimation { target: pill; property: "hudContentOpacity"; to: 1.0; duration: Theme.durMed; easing.type: Easing.OutCubic }
            NumberAnimation { target: pill; property: "hudContentScale"; to: 1.0; duration: Theme.durSlow; easing.type: Easing.OutCubic }
            NumberAnimation { target: pill; property: "hudContentY"; to: 0.0; duration: Theme.durSlow; easing.type: Easing.OutCubic }
        }
    }

    // Expansion
    property string lastExpansion: ""
    property real expand: 0

    // Lyrics
    property bool lyricsOpen: false
    property real lyr: lyricsOpen ? 1 : 0
    readonly property real lyrExtra: 170
    Behavior on lyr {
        NumberAnimation { duration: pill.lyricsOpen ? 380 : 300; easing.type: Easing.BezierSpline; easing.bezierCurve: pill.lyricsOpen ? [0.2, 0, 0, 1, 1, 1] : [0.3, 0, 0.4, 1, 1, 1] }
    }
    Binding { target: LyricsService; property: "wantedIsland"; value: pill.lyricsOpen }
    property real statusFade: isExpanded ? 1.0 : 0.0
    property real statusHide: isExpanded ? 1.0 : 0.0
    Behavior on statusFade {
        SequentialAnimation {
            PauseAnimation { duration: pill.isExpanded ? 0 : 200 }
            NumberAnimation { duration: pill.isExpanded ? 120 : 200; easing.type: Easing.OutCubic }
        }
    }
    Behavior on statusHide {
        NumberAnimation { duration: pill.isExpanded ? 300 : 280; easing.type: pill.isExpanded ? Easing.OutCubic : Easing.InOutCubic }
    }
    readonly property real expandProgress: expand
    readonly property bool dashWanted: !isExpanded && expand < 0.2
    property real dashOpacity: dashWanted ? 1.0 : 0.0
    Behavior on dashOpacity {
        NumberAnimation {
            duration: pill.dashWanted ? 220 : 60
            easing.type: Easing.OutCubic
        }
    }
    readonly property real compactOpacity: isExpanded ? Math.max(0, Math.min(1, (0.3 - expand) / 0.22)) : Math.max(0, Math.min(1, (0.52 - expand) / 0.34))

    onActiveExpansionChanged: if (activeExpansion !== "") lastExpansion = activeExpansion

    onIsExpandedChanged: {
        if (!isExpanded) lyricsOpen = false;
        expandAnim.stop();
        var target = isExpanded ? 1 : 0;
        var span = Math.abs(target - expand);
        if (span < 0.001) { expand = target; return; }
        expandAnim.to = target;
        expandAnim.duration = Math.max(110, (isExpanded ? 320 : 240) * span);
        expandAnim.easing.bezierCurve = isExpanded ? [0.2, 0, 0, 1, 1, 1] : [0.3, 0, 0.4, 1, 1, 1];
        expandAnim.start();
    }

    NumberAnimation {
        id: expandAnim
        target: pill
        property: "expand"
        easing.type: Easing.BezierSpline
    }

    // Notices
    Binding { target: IslandService; property: "onScreen"; value: pill.displayedHudOwner === "notice" && !pill.isExpanded }

    // Formatting
    function pad2(n) {
        return (n < 10 ? "0" : "") + n;
    }

    // Width
    property real leftContentWidth: {
        return (function() {
            if (displayedHudOwner === "osd") {
                var count = Math.max(1, pill.activeOsdCount);
                return count * (18 + 8 + pill.osdBarWidth) + (count - 1) * 14;
            }
            if (displayedHudOwner === "bluetooth") return compactBtRow.implicitWidth;
            if (displayedHudOwner === "wifi") return compactWifiRow.implicitWidth;
            if (displayedHudOwner === "notice") return compactNoticeRow.implicitWidth;
            if (displayedHudOwner === "pomodoro") return Math.max(130, compactPomoRow.implicitWidth);
            if (displayedHudOwner === "stopwatch") return Math.max(110, compactSwRow.implicitWidth);
            if (displayedHudOwner === "updates") return compactUpdatesRow.implicitWidth;
            if (displayedHudOwner === "music") {
                var textW = Math.max(Math.ceil(musicTitleMetrics.advanceWidth), Math.ceil(musicArtistMetrics.advanceWidth)) + 8;
                return Math.max(40, Math.min(260, textW));
            }
            return 0;
        })()
    }

    readonly property bool isMainIdle: displayedHudOwner === "" && !isExpanded

    // Dimensions
    readonly property real mainIslandWidth: {
        if (displayedHudOwner !== "") {
            return 52 + leftContentWidth + 14;
        }
        return 44;
    }

    property real compactW: mainIslandWidth
    Behavior on compactW {
        NumberAnimation {
            duration: pill.mainIslandWidth > pill.compactW ? 300 : 260
            easing.type: Easing.BezierSpline
            easing.bezierCurve: pill.mainIslandWidth > pill.compactW ? [0.2, 0, 0, 1, 1, 1] : [0.3, 0, 0.4, 1, 1, 1]
        }
    }

    width: islandRow.width
    height: islandMain.height

    // State
    Connections {
        target: AppState
        function onPomoIsRunningChanged() {
            if (AppState.pomoIsRunning) pill.currentTimestamp = Date.now()
        }
        function onPomoSwRunningChanged() {
            if (AppState.pomoSwRunning) pill.currentTimestamp = Date.now()
        }
    }

    property int localPomoTimeLeft: {
        if (AppState.pomoIsRunning && AppState.pomoEndTime > 0) {
            return Math.max(0, Math.ceil((AppState.pomoEndTime - currentTimestamp) / 1000));
        }
        return AppState.pomoTimeLeft;
    }

    property int localPomoSwMs: {
        if (AppState.pomoSwRunning && AppState.swStartTime > 0) {
            return Math.max(0, currentTimestamp - AppState.swStartTime + AppState.pomoSwMs);
        }
        return AppState.pomoSwMs;
    }

    Timer {
        id: pillTickingEngine
        interval: 100
        running: AppState.pomoIsRunning || AppState.pomoSwRunning
        repeat: true
        onTriggered: pill.currentTimestamp = Date.now()
    }

    HyprlandFocusGrab {
        id: focusGrab
        windows: [ parentWindow ]
        active: isExpanded && expand > 0.99
        onCleared: pill.activeExpansion = ""
    }

    DynamicOsd {
        id: osd
        isReady: pill.isReady
    }

    onSmoothMusicActiveChanged: {
        if (!smoothMusicActive && activeExpansion === "music") musicGoneTimer.restart();
        else musicGoneTimer.stop();
    }

    Timer {
        id: musicGoneTimer
        interval: 1500
        onTriggered: if (!pill.smoothMusicActive && pill.activeExpansion === "music") pill.activeExpansion = ""
    }

    readonly property string cleanMusicTitle: MediaService.formatTitle(MediaService.trackTitle || MediaService.rawTitle, 30)
    readonly property string cleanMusicArtist: MediaService.sourceFlash ? MediaService.sourceLabel : MediaService.formatTitle(MediaService.trackArtist || MediaService.rawArtist, 30)

    // Music metrics
    TextMetrics {
        id: musicTitleMetrics
        font.family: Theme.fontMedium
        font.bold: true
        font.pixelSize: Theme.fsBody
        text: pill.cleanMusicTitle
    }

    TextMetrics {
        id: musicArtistMetrics
        font.family: Theme.font
        font.pixelSize: Theme.fsSmall
        font.bold: true
        text: pill.cleanMusicArtist
    }

    // Islands
    Row {
        id: islandRow
        anchors.centerIn: parent
        spacing: 10 * (1 - pill.expand)

        // Main island
        Item {
            id: islandMain
            z: 2
            width: pill.compactW + (400 - pill.compactW) * pill.expand
            height: 44 + 112 * pill.expand + pill.lyrExtra * pill.lyr

            // Shadow
            KeycapShadow {
                target: islandMainBody
                offset: 3
                radius: islandMainBody.radius
                z: -1
            }

            // Body
            Rectangle {
                id: islandMainBody
                anchors.fill: parent
                radius: 12 + 4 * Math.max(0, Math.min(1, (Math.min(height, 156) - 44) / 112))
                color: Theme.base
                border.color: Theme.line
                border.width: 1.5
                clip: true

                // Backdrop
                Item {
                    id: blurryWrapper
                    anchors.fill: parent
                    anchors.margins: 1.5
                    opacity: pill.smoothMusicActive ? 0.55 : 0.0
                    visible: opacity > 0.0
                    Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

                    layer.enabled: !Theme.software
                    layer.smooth: true
                    layer.effect: OpacityMask {
                        maskSource: Rectangle {
                            width: blurryWrapper.width
                            height: blurryWrapper.height
                            radius: Math.max(0, islandMainBody.radius - 1.5)
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: Theme.base
                    }

                    Image {
                        id: coverImage
                        anchors.centerIn: parent
                        width: 400
                        height: Math.max(156, blurryWrapper.height)
                        source: MediaService.artUrl
                        sourceSize: Qt.size(512, 512)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }

                    FastBlur {
                        anchors.fill: coverImage
                        source: coverImage
                        radius: 48
                        cached: true
                    }

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Theme.withAlpha(Theme.base, 0.45) }
                            GradientStop { position: 1.0; color: Theme.base }
                        }
                    }
                }

                // Mouse controls
                MouseArea {
                    anchors.fill: parent
                    z: -1
                    enabled: true
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    cursorShape: (pill.isMainIdle || pill.smoothMusicActive || pill.displayedHudOwner === "notice") ? Qt.PointingHandCursor : Qt.ArrowCursor

                    onClicked: (mouse) => {
                        lastClickMs = Date.now();
                        var musicShown = pill.smoothMusicActive && (pill.displayedHudOwner === "music" || pill.leftHudOwner === "music");
                        if (mouse.button === Qt.RightButton) {
                            if (isExpanded ? pill.activeExpansion === "music" : musicShown) MediaService.cycleSource();
                        } else if (mouse.button === Qt.MiddleButton) {
                            if (pill.smoothMusicActive) MediaService.togglePlaying();
                        } else if (isExpanded) {
                            pill.activeExpansion = "";
                        } else if (pill.displayedHudOwner === "notice") {
                            IslandService.activate();
                        } else if (musicShown) {
                            pill.activeExpansion = "music";
                        } else if (pill.isMainIdle) {
                            AppState.dashboardOpen = !AppState.dashboardOpen;
                        }
                    }

                    property real wheelAcc: 0
                    property double lastWheelMs: 0
                    property double lastClickMs: 0

                    Timer {
                        id: wheelReset
                        interval: 220
                        onTriggered: parent.wheelAcc = 0
                    }

                    onWheel: (wheel) => {
                        wheel.accepted = true;
                        var now = Date.now();

                        // OSD scroll
                        if (osd.anyActive && Settings.islandOsd && !isExpanded) {
                            if (osd.activeType === "volume") {
                                var sink = osd.activeSink;
                                if (sink && sink.audio) {
                                    var step = 0.05;
                                    if (wheel.angleDelta.y > 0) {
                                        sink.audio.volume = Math.min(1.0, sink.audio.volume + step);
                                        if (sink.audio.muted) sink.audio.muted = false;
                                    } else if (wheel.angleDelta.y < 0) {
                                        sink.audio.volume = Math.max(0.0, sink.audio.volume - step);
                                    }
                                }
                            } else if (osd.activeType === "microphone") {
                                var source = osd.activeSource;
                                if (source && source.audio) {
                                    var micStep = 0.05;
                                    if (wheel.angleDelta.y > 0) {
                                        source.audio.volume = Math.min(1.0, source.audio.volume + micStep);
                                        if (source.audio.muted) source.audio.muted = false;
                                    } else if (wheel.angleDelta.y < 0) {
                                        source.audio.volume = Math.max(0.0, source.audio.volume - micStep);
                                    }
                                }
                            } else if (osd.activeType === "brightness") {
                                if (wheel.angleDelta.y > 0)
                                    Quickshell.execDetached(["brightnessctl", "set", "5%+"]);
                                else if (wheel.angleDelta.y < 0)
                                    Quickshell.execDetached(["brightnessctl", "set", "5%-"]);
                            }
                            return;
                        }

                        // Skip tracks
                        if (!pill.smoothMusicActive || isExpanded || now - lastClickMs < 500 || now - lastWheelMs < 450) return;
                        wheelAcc += wheel.angleDelta.y;
                        wheelReset.restart();
                        if (Math.abs(wheelAcc) < 110) return;
                        if (wheelAcc > 0) MediaService.previous();
                        else MediaService.next();
                        wheelAcc = 0;
                        lastWheelMs = now;
                    }
                }

                // Dashboard
                DashButton {
                    id: mainIconWrapper
                    host: pill
                }

                // Divider
                Rectangle {
                    id: dashDivider
                    x: !pill.isMainIdle ? 44 : 38
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 16
                    color: Theme.ink
                    opacity: (!pill.isMainIdle ? 0.2 : 0.0) * Math.min(1, pill.dashOpacity)

                    Behavior on x { SpringAnimation { spring: pill.springK; damping: pill.springDamp; epsilon: 0.25 } }
                }

                // Music
                MusicRow {
                    id: musicRow
                    host: pill
                }

                // OSD
                OsdRow {
                    id: compactOsdContainer
                    host: pill
                    osd: osd
                }

                // Bluetooth
                HudRow {
                    id: compactBtRow
                    host: pill
                    owner: "bluetooth"
                    icon: "󰂯"
                    title: osd.btDeviceName
                    subtitle: (osd.btStatusSuffix.trim() || "Connected") + (osd.btBattery !== "" ? " " + osd.btBattery.trim() : "")
                }

                // Wifi
                HudRow {
                    id: compactWifiRow
                    host: pill
                    owner: "wifi"
                    icon: osd.wifiState === "connected" ? "󰖩" : "󰖪"
                    iconColor: osd.wifiState === "connected" ? Theme.ink : Theme.rose
                    title: osd.wifiSsidName !== "" ? osd.wifiSsidName : "Wi-Fi"
                    subtitle: osd.wifiState === "connected" ? "Connected" : "Disconnected"
                }

                // Notice toast
                HudRow {
                    id: compactNoticeRow
                    host: pill
                    owner: "notice"
                    property var note: null
                    readonly property var live: IslandService.current
                    onLiveChanged: if (live) note = live
                    art: false
                    clickable: true
                    icon: note ? note.icon : ""
                    iconColor: note && note.alert ? (Theme.isDark ? Theme.rose : Theme.mix(Theme.rose, Theme.ink, 0.45)) : Theme.ink
                    title: note ? note.title : ""
                    subtitle: note ? note.subtitle : ""
                    onClicked: IslandService.activate()
                }

                // Updates toast
                HudRow {
                    id: compactUpdatesRow
                    host: pill
                    owner: "updates"
                    icon: "󰚰"
                    title: "System Updates"
                    subtitle: "Available to install"
                }

                // Pomodoro toast
                HudRow {
                    id: compactPomoRow
                    host: pill
                    owner: "pomodoro"
                    icon: "󱎫"
                    art: false
                    clickable: true
                    title: AppState.pomoMode === 0 ? "Focus Session" : (AppState.pomoMode === 1 ? "Short Break" : "Long Rest")
                    subtitle: pill.pad2(Math.floor(pill.localPomoTimeLeft / 60)) + ":" + pill.pad2(pill.localPomoTimeLeft % 60) + " remaining"
                    onClicked: AppState.tasksOpen = !AppState.tasksOpen
                }

                // Stopwatch toast
                HudRow {
                    id: compactSwRow
                    host: pill
                    owner: "stopwatch"
                    icon: "󰚗"
                    art: false
                    clickable: true
                    title: "Stopwatch"
                    subtitle: pill.pad2(Math.floor(pill.localPomoSwMs / 60000)) + ":" + pill.pad2(Math.floor((pill.localPomoSwMs % 60000) / 1000)) + " elapsed"
                    onClicked: AppState.tasksOpen = !AppState.tasksOpen
                }

                // Lyrics view
                LyricsView {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: Theme.spXxl
                    anchors.rightMargin: Theme.spXxl
                    anchors.bottomMargin: Theme.spMd
                    height: pill.lyrExtra - 14
                    opacity: Math.max(0, Math.min(1, (pill.lyr - 0.4) / 0.6))
                    visible: pill.lyr > 0.02
                    enabled: pill.lyricsOpen && pill.expand > 0.9
                }

                // Expanded
                Binding {
                    target: MediaService
                    property: "islandVisualizer"
                    value: pill.isExpanded && pill.activeExpansion === "music" && pill.expand > 0.97
                }

                Item {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -(pill.lyrExtra * pill.lyr) / 2
                    width: 376
                    height: 132
                    opacity: pill.lastExpansion === "music" ? (pill.isExpanded ? (pill.expand > 0.12 ? 1.0 : 0.0) : Math.max(0, Math.min(1, (pill.expand - 0.42) / 0.36))) : 0.0
                    scale: Math.min(islandMain.width / 400, islandMain.height / 156)
                    visible: opacity > 0.0 || pill.smoothMusicActive
                    enabled: pill.expand > 0.9
                    layer.enabled: true
                    layer.smooth: true

                    ExpandedMusic {
                        id: expandedMusicWidget
                        media: MediaService
                        active: pill.isExpanded && pill.activeExpansion === "music"
                        lyricsOpen: pill.lyricsOpen
                        onLyricsToggled: pill.lyricsOpen = !pill.lyricsOpen
                        onFullscreenRequested: { AppState.nowPlayingOpen = true; pill.activeExpansion = ""; }
                        artFromX: 22 - pill.compactW / 2
                        artFromY: 0
                        textFromX: 52 - pill.compactW / 2
                        anchors.fill: undefined
                        anchors.margins: 0
                        anchors.centerIn: parent
                        width: 360
                        height: 116
                    }
                }
            }
        }

        // Status island
        StatusIsland {
            id: islandStatus
            host: pill
            osd: osd
        }
    }
}

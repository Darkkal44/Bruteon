import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../components"
import "../services"
import "./settings"
import "./tasks"

// Root
ShellRoot {
    id: root

    // State
    property bool isReady: false
    property bool isClosing: false
    property int page: 0

    readonly property var pages: [
        { name: "Appearance", icon: "󰏘" },
        { name: "Time & Weather", icon: "󰥔" },
        { name: "Notifications", icon: "󰂚" },
        { name: "Dynamic Island", icon: "󰍹" },
        { name: "Shortcuts", icon: "󰌌" },
        { name: "System", icon: "󰒓" }
    ]

    readonly property var islandGroups: [
        { caption: "MAIN ISLAND", items: [
            { key: "islandMusic", title: "Music", desc: "Now playing, lyrics and controls" },
            { key: "islandOsd", title: "Volume, mic & brightness", desc: "Sliders when you change levels" },
            { key: "islandBluetooth", title: "Bluetooth", desc: "Device connect popups" },
            { key: "islandWifi", title: "Wi-Fi", desc: "Connect and disconnect popups" },
            { key: "islandTimers", title: "Timers", desc: "Pomodoro and stopwatch" },
            { key: "islandReminders", title: "Reminders", desc: "Tasks due soon and calendar days" }
        ] },
        { caption: "STATUS PILLS", items: [
            { key: "islandUpdates", title: "Updates", desc: "Available updates and install progress" },
            { key: "islandDownloads", title: "Downloads", desc: "Progress and finished popups" },
            { key: "islandBattery", title: "Battery", desc: "Low battery and charging" },
            { key: "islandPrivacy", title: "Camera & mic", desc: "Shows when they are in use" },
            { key: "islandClipboard", title: "Clipboard", desc: "A flash when you copy something" },
            { key: "islandScreenshots", title: "Screenshots", desc: "A flash when you take a screenshot" },
            { key: "islandRecording", title: "Screen recording", desc: "A timer while the screen is recorded" },
            { key: "islandLockKeys", title: "Lock keys", desc: "Caps Lock and Num Lock" },
            { key: "islandPassword", title: "Password prompts", desc: "A terminal waiting for sudo" }
        ] }
    ]

    Connections {
        target: AppState
        function onSettingsOpenChanged() {
            if (AppState.settingsOpen) {
                swapAnim.stop();
                flick.outPhase = false;
                flick.shownPage = root.page;
                flick.slide = 0;
                pageCol.opacity = 1;
                root.isClosing = false;
                root.isReady = true;
            } else if (root.isReady) {
                root.closePanel();
            }
        }
    }

    function closePanel() {
        if (isClosing) return;
        isClosing = true;
        isReady = false;
        AppState.settingsOpen = false;
        closeTimer.start();
    }

    Timer {
        id: closeTimer
        interval: 200
        onTriggered: root.isClosing = false
    }

    Shortcut {
        sequence: "Escape"
        enabled: AppState.settingsOpen && !shortcutsPage.capturing
        onActivated: root.closePanel()
    }

    PanelWindow {
        id: window
        color: "transparent"
        focusable: AppState.settingsOpen
        visible: AppState.settingsOpen || root.isClosing

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        Region {
            id: barClear
            y: 54
            width: window.width
            height: Math.max(0, window.height - 54)
        }

        mask: (root.isReady && !root.isClosing) ? barClear : emptyRegion

        Region { id: emptyRegion }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closePanel()
        }

        HyprlandFocusGrab {
            windows: AppState.panelWindows([ window ])
            active: root.isReady && !root.isClosing
            onCleared: if (root.isReady) root.closePanel()
        }

        Item {
            id: container
            width: Math.round(Math.min(780, window.width - 64))
            height: Math.round(Math.min(440, window.height - 120))
            anchors.centerIn: parent

            property bool shown: root.isReady && !root.isClosing
            property real yOff: shown ? 0 : 24
            opacity: shown ? 1 : 0
            scale: shown ? 1 : 0.94
            Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on yOff { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
            transform: Translate { y: container.yOff }

            KeycapShadow { offset: 6; radius: 14 }

            Rectangle {
                id: body
                anchors.fill: parent
                radius: Theme.rPanel
                color: Theme.panel
                border.color: Theme.lineOuter
                border.width: 2

                MouseArea { anchors.fill: parent }

                // Header
                Item {
                    id: header
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 56

                    Rectangle {
                        id: badge
                        width: 30; height: 30
                        radius: Theme.rCard
                        x: 20
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.peach
                        border.color: Theme.line
                        border.width: 1.5
                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            font.family: Theme.font
                            font.pixelSize: 15
                            color: Theme.textOn(Theme.peach)
                        }
                    }

                    Text {
                        anchors.left: badge.right
                        anchors.leftMargin: Theme.spMd
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Settings"
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsHeading
                        color: Theme.ink
                    }

                    KeycapButton {
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spLg
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28; height: 28
                        radius: Theme.rCard
                        icon: "󰅖"
                        iconSize: 13
                        hoverColor: Theme.rose
                        onClicked: root.closePanel()
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 40
                        height: 1.5
                        color: Theme.line
                        opacity: 0.25
                    }
                }

                // Rail
                Column {
                    id: rail
                    anchors.top: header.bottom
                    anchors.topMargin: Theme.spLg
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spXl
                    width: 168
                    spacing: Theme.spSm

                    Repeater {
                        model: root.pages
                        delegate: KeycapButton {
                            required property var modelData
                            required property int index
                            width: rail.width; height: 36
                            radius: Theme.rCard
                            shadowOffset: 2
                            horizontal: true
                            icon: modelData.icon
                            text: modelData.name
                            iconSize: 13
                            textSize: Theme.fsBody
                            active: root.page === index
                            activeColor: Theme.peach
                            color: Theme.base
                            hoverColor: Theme.container
                            onClicked: root.page = index
                        }
                    }
                }

                // Content
                Item {
                    id: stage
                    anchors.top: header.bottom
                    anchors.topMargin: Theme.spMd
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.spLg
                    anchors.left: rail.right
                    anchors.leftMargin: Theme.spXxl
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spXl

                    Flickable {
                        id: flick
                        anchors.fill: parent
                        contentHeight: pageCol.implicitHeight + 8
                        topMargin: 6
                        bottomMargin: 6
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick

                        // Swap
                        property int shownPage: root.page
                        Connections {
                            target: root
                            function onPageChanged() { if (swapAnim.running && flick.outPhase) return; swapAnim.restart(); }
                        }
                        property real slide: 0
                        property bool outPhase: false
                        SequentialAnimation {
                            id: swapAnim
                            ScriptAction { script: flick.outPhase = true }
                            ParallelAnimation {
                                NumberAnimation { target: pageCol; property: "opacity"; to: 0; duration: Theme.durFast; easing.type: Easing.InQuad }
                                NumberAnimation { target: flick; property: "slide"; to: -6; duration: Theme.durFast; easing.type: Easing.InQuad }
                            }
                            ScriptAction { script: { flick.shownPage = root.page; flick.contentY = -flick.topMargin; flick.slide = 10; flick.outPhase = false; } }
                            ParallelAnimation {
                                NumberAnimation { target: pageCol; property: "opacity"; to: 1; duration: Theme.durMed; easing.type: Easing.OutCubic }
                                NumberAnimation { target: flick; property: "slide"; to: 0; duration: Theme.durMed; easing.type: Easing.OutCubic }
                            }
                        }

                        ColumnLayout {
                            id: pageCol
                            width: flick.width - 6
                            spacing: 0
                            transform: Translate { y: flick.slide }

                            // Appearance
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                visible: flick.shownPage === 0

                                Text {
                                    text: "THEME"
                                    font.family: Theme.fontBold; font.weight: Font.Bold; font.pixelSize: Theme.fsCaption
                                    color: Theme.ink; opacity: 0.5
                                    Layout.bottomMargin: 8
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spMd

                                    Repeater {
                                        model: [
                                            { label: "Light", mode: 0, icon: "󰖨" },
                                            { label: "Dark", mode: 1, icon: "󰖔" },
                                            { label: "Auto", mode: 2, icon: "󰔟" }
                                        ]
                                        delegate: ThemeTile {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 104
                                            label: modelData.label
                                            icon: modelData.icon
                                            mode: modelData.mode
                                            selected: Settings.themeMode === modelData.mode
                                            onPicked: Settings.themeMode = modelData.mode
                                        }
                                    }
                                }

                                Item { Layout.preferredHeight: 14 }

                                Text {
                                    text: "LOOK & FEEL"
                                    font.family: Theme.fontBold; font.weight: Font.Bold; font.pixelSize: Theme.fsCaption
                                    color: Theme.ink; opacity: 0.5
                                    Layout.bottomMargin: 8
                                }

                                SettingRow {
                                    title: "Interface scale"
                                    desc: "Grows text, icons and controls; press the reload button to apply"

                                    Row {
                                        spacing: Theme.spSm

                                        Stepper {
                                            value: Math.round(Settings.uiScale * 100)
                                            from: 75; to: 175; step: 5
                                            suffix: "%"
                                            valueWidth: 64
                                            onMoved: (v) => Settings.uiScale = v / 100
                                        }

                                        KeycapButton {
                                            width: 28; height: 28
                                            radius: Theme.rChip
                                            shadowOffset: 2
                                            icon: "󰑓"
                                            iconSize: 13
                                            color: Theme.mint
                                            onClicked: root.restartShell()
                                        }
                                    }
                                }

                                SettingRow {
                                    title: "Show bar on"
                                    desc: "Primary monitor, every monitor, or a custom pick"
                                    Segmented {
                                        model: ["Primary", "All", "Pick"]
                                        currentIndex: Settings.barMode
                                        onPicked: (i) => {
                                            Settings.barMode = i;
                                            if (i === 2 && Settings.barMonitors === "" && Quickshell.screens.length > 0)
                                                Settings.barMonitors = Quickshell.screens[0].name;
                                        }
                                    }
                                }

                                Repeater {
                                    model: Settings.barMode === 2 ? Quickshell.screens : []

                                    SettingRow {
                                        required property var modelData
                                        title: modelData.name
                                        desc: modelData.width + " × " + modelData.height
                                        KeycapSwitch {
                                            checked: Settings.barMonitorEnabled(modelData.name)
                                            onToggled: (v) => Settings.setBarMonitor(modelData.name, v)
                                        }
                                    }
                                }

                                Item { Layout.preferredHeight: 14 }

                                SettingRow {
                                    title: "Auto schedule"
                                    desc: "Dark from"
                                    dimmed: Settings.themeMode !== 2
                                    Stepper {
                                        value: Settings.darkFrom; from: 0; to: 23; format: (h) => Settings.hourLabel(h); valueWidth: 60
                                        onMoved: (v) => { if (Settings.themeMode === 2) Settings.darkFrom = v; }
                                    }
                                }

                                SettingRow {
                                    title: "Until"
                                    desc: "Light again at"
                                    dimmed: Settings.themeMode !== 2
                                    Stepper {
                                        value: Settings.darkTo; from: 0; to: 23; format: (h) => Settings.hourLabel(h); valueWidth: 60
                                        onMoved: (v) => { if (Settings.themeMode === 2) Settings.darkTo = v; }
                                    }
                                }
                            }

                            // Time
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                visible: flick.shownPage === 1

                                SettingRow {
                                    title: "24-hour clock"
                                    desc: "Bar, dashboard, calendar and lock screen"
                                    KeycapSwitch {
                                        checked: Settings.clock24
                                        onToggled: (v) => Settings.clock24 = v
                                    }
                                }

                                SettingRow {
                                    title: "Temperature unit"
                                    desc: "Weather widgets"
                                    Segmented {
                                        model: ["°C", "°F"]
                                        currentIndex: Settings.tempF ? 1 : 0
                                        onPicked: (i) => Settings.tempF = (i === 1)
                                    }
                                }
                            }

                            // Notifications
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                visible: flick.shownPage === 2

                                SettingRow {
                                    title: "Do not disturb"
                                    desc: "Silence popups, keep them in the sidebar"
                                    KeycapSwitch {
                                        checked: AppState.dnd
                                        onColor: Theme.rose
                                        onToggled: (v) => AppState.dnd = v
                                    }
                                }

                                SettingRow {
                                    title: "Popup duration"
                                    desc: "How long a notification stays on screen"
                                    Stepper {
                                        value: Settings.notifTimeout; from: 2; to: 30; suffix: "s"
                                        onMoved: (v) => Settings.notifTimeout = v
                                    }
                                }
                            }

                            // Island
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                visible: flick.shownPage === 3

                                Repeater {
                                    model: root.islandGroups
                                    delegate: ColumnLayout {
                                        id: group
                                        required property var modelData
                                        required property int index
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            text: group.modelData.caption
                                            font.family: Theme.fontBold; font.weight: Font.Bold; font.pixelSize: Theme.fsCaption
                                            color: Theme.ink; opacity: 0.5
                                            Layout.topMargin: group.index === 0 ? 0 : Theme.spLg
                                            Layout.bottomMargin: 2
                                        }

                                        Repeater {
                                            model: group.modelData.items
                                            delegate: SettingRow {
                                                id: srow
                                                required property var modelData
                                                title: modelData.title
                                                desc: modelData.desc
                                                KeycapSwitch {
                                                    checked: Settings[srow.modelData.key]
                                                    onToggled: (v) => Settings[srow.modelData.key] = v
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Shortcuts
                            ShortcutsPage {
                                id: shortcutsPage
                                Layout.fillWidth: true
                                visible: flick.shownPage === 4
                                shown: visible && AppState.settingsOpen
                            }

                            // System
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spMd
                                visible: flick.shownPage === 5

                                Text {
                                    text: "QUICK ACTIONS"
                                    font.family: Theme.fontBold; font.weight: Font.Bold; font.pixelSize: Theme.fsCaption
                                    color: Theme.ink; opacity: 0.5
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    rowSpacing: 12
                                    columnSpacing: 12

                                    Repeater {
                                        model: [
                                            { icon: "󰸉", text: "Wallpaper", act: "wallpaper" },
                                            { icon: "󰌾", text: "Lock screen", act: "lock" },
                                            { icon: "󰐥", text: "Power menu", act: "power" },
                                            { icon: "󰑓", text: "Reload shell", act: "reload" },
                                            { icon: "󰏫", text: "Edit overrides", act: "custom" },
                                            { icon: "󰉋", text: "Open config folder", act: "folder" },
                                            { icon: "󰂚", text: "Notification center", act: "notifs" }
                                        ]
                                        delegate: KeycapButton {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 40
                                            radius: Theme.rCard
                                            shadowOffset: 2
                                            icon: modelData.icon
                                            text: modelData.text
                                            iconSize: 14
                                            textSize: Theme.fsBody
                                            hoverColor: Theme.peach
                                            onClicked: root.runAction(modelData.act)
                                        }
                                    }
                                }

                                Text {
                                    text: "Config lives in ~/.config/quickshell. Settings are stored in data/settings.json. Your own binds, autostarts and decorations go in ~/.config/hypr/custom.lua."
                                    font.family: Theme.font; font.pixelSize: Theme.fsCaption
                                    color: Theme.ink; opacity: 0.5
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Actions
    function restartShell() {
        Settings.saveNow();
        root.closePanel();
        Quickshell.execDetached(["/bin/bash", Quickshell.env("HOME") + "/.config/quickshell/scripts/restart_shell.sh"]);
    }

    function runAction(a) {
        if (a === "reload") { Quickshell.reload(false); return; }
        if (a === "folder") { Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/.config/quickshell"]); return; }
        if (a === "custom") {
            Quickshell.execDetached([
                "alacritty", "-e", "bash", "-c", 'nvim "$1"; hyprctl reload',
                "bash", Quickshell.env("HOME") + "/.config/hypr/custom.lua"
            ]);
            return;
        }
        root.closePanel();
        if (a === "wallpaper") AppState.wallpaperOpen = true;
        else if (a === "lock") AppState.lockOpen = true;
        else if (a === "power") AppState.powerOpen = true;
        else if (a === "notifs") AppState.notificationsOpen = true;
    }
}

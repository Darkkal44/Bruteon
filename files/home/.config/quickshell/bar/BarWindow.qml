import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Widgets
import Quickshell.DBusMenu
import "../components"
import "../services"

// One bar, attached to one screen. Bar.qml creates one per monitor.
PanelWindow {
    id: barWindow

    // Config
    property var host: null
    property var trayMenu: null

    // Shared state from Bar.qml
    readonly property bool isReady: host ? host.isReady : false
    readonly property real volumeLevel: host ? host.volumeLevel : 0.0
    readonly property bool volumeMuted: host ? host.volumeMuted : false
    readonly property real micLevel: host ? host.micLevel : 0.0
    readonly property bool micMuted: host ? host.micMuted : false
    readonly property bool hasMic: host ? host.hasMic : false
    readonly property bool bluetoothEnabled: host ? host.bluetoothEnabled : false
    readonly property bool bluetoothConnected: host ? host.bluetoothConnected : false
    readonly property bool wifiConnected: host ? host.wifiConnected : false

    property bool isMixerExpanded: false

    HyprlandFocusGrab {
        id: mixerFocusGrab
        windows: [ barWindow ]
        active: isMixerExpanded
        onCleared: { isMixerExpanded = false; }
    }

    Shortcut {
        sequence: "Escape"
        enabled: isMixerExpanded
        onActivated: isMixerExpanded = false
    }

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    Component.onCompleted: AppState.addBarWindow(barWindow)
    Component.onDestruction: AppState.removeBarWindow(barWindow)

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.keyboardFocus: isMixerExpanded ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
        right: true
    }

    // Window
    implicitHeight: 600
    exclusiveZone: 54
    color: "transparent"

    mask: Region {
        Region { item: leftBar }
        Region { item: rightBar }
        Region { item: centerBar }
    }

    Item {
        id: mainContainer
        anchors.fill: parent

        // Bar
        y: isReady ? 0 : -14
        opacity: isReady ? 1.0 : 0.0

        Behavior on y {
            NumberAnimation {
                duration: Theme.durSlow
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durMed
                easing.type: Easing.OutCubic
            }
        }

        KeycapShadow {
            target: leftBar
            offset: 3
            radius: leftBar.radius
            z: -2
        }

        KeycapShadow {
            target: rightBar
            offset: 3
            radius: rightBar.radius
            z: -2
        }

        Rectangle {
            id: leftBar
            anchors {
                left: parent.left
                top: parent.top
                topMargin: 10
                leftMargin: 20
            }
            height: 44
            width: leftLayoutRow.width + 36
            radius: Theme.rCard

            // Publish width
            onWidthChanged: if (width > 36) AppState.barLeftWidth = width

            color: Theme.base
            border.color: Theme.lineOuter
            border.width: 2.0

            Row {
                id: leftLayoutRow
                anchors.centerIn: parent
                spacing: Theme.spLg

                // Power
                KeycapButton {
                    id: powerSocket
                    width: 32; height: 28
                    anchors.verticalCenter: parent.verticalCenter
                    radius: Theme.rChip
                    shadowOffset: 3
                    icon: "󰐥"
                    iconSize: 13
                    color: Theme.peach
                    onClicked: {
                        AppState.powerOpen = !AppState.powerOpen;
                    }
                }

                // Workspaces
                Item {
                    id: workspacesSocket
                    height: 28
                    width: workspaces.width
                    anchors.verticalCenter: parent.verticalCenter

                    Workspaces {
                        id: workspaces
                        anchors.centerIn: parent

                    }
                }

                // Tasks
                KeycapButton {
                    id: tasksSocket
                    height: 28
                    width: 76
                    anchors.verticalCenter: parent.verticalCenter
                    radius: Theme.rChip
                    shadowOffset: 3
                    icon: "󰄲"
                    text: "Tasks"
                    iconSize: 13
                    textSize: Theme.fsBody
                    color: Theme.mint
                    onClicked: {
                        AppState.tasksOpen = !AppState.tasksOpen;
                    }
                }
            }
        }

        // Center
        Item {
            id: centerBar
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                topMargin: 10
            }

            height: pill.height
            width: pill.width

            DynamicIsland {
                id: pill
                parentWindow: barWindow
                anchors.centerIn: parent
                isReady: isReady
            }
        }

        // Bar
        Rectangle {
            id: rightBar
            anchors {
                right: parent.right
                top: parent.top
                topMargin: 10
                rightMargin: 20
            }
            height: isMixerExpanded ? Math.min(580, volumeMixerWidget.implicitHeight + 2 * Theme.spMd + 6) : 44
            width: isMixerExpanded ? 320 : (rightLayoutRow.width + 36)
            radius: isMixerExpanded ? 16 : 10
            clip: true

            // Publish width
            readonly property real baseWidth: rightLayoutRow.width + 36
            onBaseWidthChanged: if (!isMixerExpanded && baseWidth > 36) AppState.barRightWidth = baseWidth

            color: Theme.base
            border.color: Theme.lineOuter
            border.width: 2.0

            Behavior on height { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
            Behavior on radius { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }

            Row {
                id: rightLayoutRow
                anchors.centerIn: parent
                spacing: Theme.spMd
                opacity: !isMixerExpanded ? 1.0 : 0.0
                scale: !isMixerExpanded ? 1.0 : 0.92
                visible: opacity > 0.0

                Behavior on opacity { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

                // Status
                Item {
                    id: statusSocket
                    height: 28
                    width: statusLayout.width + 18
                    anchors.verticalCenter: parent.verticalCenter

                    KeycapShadow {
                        offset: 3
                        radius: Theme.rChip
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.rChip
                        color: Theme.base
                        border.color: Theme.line
                        border.width: 1.5

                        Row {
                            id: statusLayout
                            anchors.centerIn: parent
                            spacing: Theme.spMd

                            Row {
                                id: trayLayout
                                spacing: Theme.spMd
                                anchors.verticalCenter: parent.verticalCenter
                                visible: trayRepeater.count > 0

                                Repeater {
                                    id: trayRepeater
                                    model: SystemTray.items
                                    delegate: Item {
                                        id: trayItem
                                        width: 20; height: 20
                                        anchors.verticalCenter: parent.verticalCenter


                                        IconImage {
                                            source: modelData.icon
                                            width: 14; height: 14
                                            anchors.centerIn: parent
                                            layer.enabled: !Theme.isDark && !Theme.software
                                            layer.effect: ShaderEffect {
                                                property color ink: Theme.ink
                                                fragmentShader: Qt.resolvedUrl("shaders/tray.frag.qsb")
                                            }
                                        }

                                        MouseArea {
                                            id: trayMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            Timer {
                                                id: clickTimer
                                                interval: 250
                                                onTriggered: modelData.activate()
                                            }
                                            onClicked: (mouse) => {
                                                if (mouse.button === Qt.RightButton || modelData.onlyMenu) {
                                                    if (modelData.hasMenu) trayMenu.open(trayItem, modelData.menu);
                                                } else {
                                                    clickTimer.restart();
                                                }
                                            }
                                            onDoubleClicked: (mouse) => {
                                                if (mouse.button !== Qt.LeftButton || modelData.onlyMenu) return;
                                                clickTimer.stop();
                                                modelData.activate();
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: 1; height: 10
                                color: Theme.ink
                                opacity: 0.15
                                anchors.verticalCenter: parent.verticalCenter
                                visible: trayRepeater.count > 0
                            }

                            // Audio
                            Item {
                                width: 16; height: 20
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    id: volIcon
                                    anchors.centerIn: parent
                                    text: volumeMuted ? "󰝟" : (volumeLevel >= 0.6 ? "󰕾" : (volumeLevel >= 0.3 ? "󰖀" : "󰕿"))
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: volumeMuted ? Theme.outline : Theme.ink

                                    scale: volumeMouse.containsMouse ? 1.15 : 1.0
                                    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                                }

                                MouseArea {
                                    id: volumeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    onClicked: (mouse) => {
                                        if (mouse.button === Qt.RightButton) {
                                            let nextState = !isMixerExpanded;
                                            isMixerExpanded = nextState;
                                            if (nextState) {
                                                volumeMixerWidget.scanAudioSources();
                                            }
                                        } else {
                                            if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) {
                                                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
                                            }
                                        }
                                    }
                                    onWheel: (wheel) => {
                                        if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) {
                                            let step = 0.05;
                                            let audio = Pipewire.defaultAudioSink.audio;
                                            let currentVol = audio.volume;
                                            if (wheel.angleDelta.y > 0) {
                                                audio.volume = Math.min(1.0, currentVol + step);
                                                if (audio.muted) audio.muted = false;
                                            } else if (wheel.angleDelta.y < 0) {
                                                audio.volume = Math.max(0.0, currentVol - step);
                                            }
                                        }
                                    }
                                }
                            }

                            // Microphone
                            Item {
                                width: 16; height: 20
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    id: micIcon
                                    anchors.centerIn: parent
                                    text: micMuted ? "󰍭" : "󰍬"
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: !hasMic ? Theme.outline : (micMuted ? Theme.rose : Theme.ink)

                                    scale: micMouse.containsMouse ? 1.15 : 1.0
                                    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                                }

                                MouseArea {
                                    id: micMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    onClicked: (mouse) => {
                                        if (mouse.button === Qt.RightButton) {
                                            let nextState = !isMixerExpanded;
                                            isMixerExpanded = nextState;
                                            if (nextState) {
                                                volumeMixerWidget.scanAudioSources();
                                            }
                                        } else {
                                            PrivacyService.toggleMic();
                                        }
                                    }
                                    onWheel: (wheel) => {
                                        if (wheel.angleDelta.y > 0) {
                                            PrivacyService.adjustMic(0.05);
                                        } else if (wheel.angleDelta.y < 0) {
                                            PrivacyService.adjustMic(-0.05);
                                        }
                                    }
                                }
                            }

                            // Bluetooth
                            Item {
                                width: 16; height: 20
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    id: btIcon
                                    anchors.centerIn: parent
                                    text: bluetoothConnected ? "󰂱" : (bluetoothEnabled ? "󰂯" : "󰂲")
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: bluetoothEnabled ? Theme.ink : Theme.outline

                                    scale: btMouse.containsMouse ? 1.15 : 1.0
                                    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                                }

                                MouseArea {
                                    id: btMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                    onClicked: (mouse) => {
                                        if (mouse.button === Qt.MiddleButton) {
                                            if (Bluetooth.defaultAdapter) {
                                                Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled;
                                            }
                                        } else {
                                            AppState.bluetoothOpen = !AppState.bluetoothOpen;
                                        }
                                    }
                                }
                            }

                            // Wifi
                            Item {
                                width: 16; height: 20
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    id: wifiIcon
                                    anchors.centerIn: parent
                                    text: wifiConnected ? "󰖩" : "󰖪"
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: wifiConnected ? Theme.ink : Theme.outline

                                    scale: wifiMouse.containsMouse ? 1.15 : 1.0
                                    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                                }

                                MouseArea {
                                    id: wifiMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                    onClicked: (mouse) => {
                                        if (mouse.button === Qt.MiddleButton) {
                                            Quickshell.execDetached(["nmcli", "radio", "wifi", wifiConnected ? "off" : "on"]);
                                        } else {
                                            AppState.wifiOpen = !AppState.wifiOpen;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Clock
                Item {
                    id: clockSocket
                    height: 28

                    width: timeRow.implicitWidth + 20


                    anchors.verticalCenter: parent.verticalCenter

                    property bool showDateTemp: false

                    readonly property var currentDate: sysClock.date
                    readonly property string hoursStr: {
                        if (Settings.clock24) { var h24 = currentDate.getHours(); return (h24 < 10 ? "0" : "") + h24; }
                        var h = currentDate.getHours() % 12;
                        return (h === 0 ? 12 : h).toString();
                    }
                    readonly property string minutesStr: {
                        var m = currentDate.getMinutes();
                        return (m < 10 ? "0" : "") + m;
                    }
                    readonly property string amPmStr: currentDate.getHours() >= 12 ? "PM" : "AM"

                    Behavior on width {
                        NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                    }

                    Timer {
                        id: dateTempTimer
                        interval: 2500
                        repeat: false
                        onTriggered: clockSocket.showDateTemp = false
                    }

                    KeycapShadow {
                        target: clockCap
                        offset: 3
                        radius: Theme.rChip
                    }

                    // Keycap
                    Rectangle {
                        id: clockCap
                        width: parent.width
                        height: parent.height
                        radius: Theme.rChip
                        color: clockMouse.containsMouse || AppState.clockOpen ? Theme.peach : Theme.base
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        border.color: Theme.line
                        border.width: 1.5

                        transform: Translate {
                            x: clockMouse.pressed ? 2 : (clockMouse.containsMouse ? -1 : 0)
                            y: clockMouse.pressed ? 2 : (clockMouse.containsMouse ? -1 : 0)
                            Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                            Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                        }

                        Row {
                            id: timeRow
                            anchors.centerIn: parent
                            spacing: Theme.spXs

                            // Time
                            Text {
                                id: timeText
                                text: clockSocket.showDateTemp
                                    ? Qt.formatDateTime(sysClock.date, "ddd, d MMM")
                                    : clockSocket.hoursStr + ":" + clockSocket.minutesStr
                                font.features: ({ "tnum": 1 })
                                font.family: Theme.fontBold
                                font.bold: true
                                font.pixelSize: 12
                                color: Theme.textOn(clockCap.color)
                            }

                            // Meridiem
                            Text {
                                text: clockSocket.amPmStr
                                visible: !Settings.clock24 && !clockSocket.showDateTemp
                                font.family: Theme.fontBold
                                font.bold: true
                                font.pixelSize: Theme.fsCaption
                                color: Theme.textOn(clockCap.color)
                                opacity: 0.65
                                anchors.baseline: timeText.baseline
                            }
                        }
                    }

                    MouseArea {
                        id: clockMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        acceptedButtons: Qt.LeftButton | Qt.RightButton

                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                clockSocket.showDateTemp = true
                                dateTempTimer.restart()
                            } else {
                                AppState.clockOpen = !AppState.clockOpen;
                            }
                        }
                    }
                }

                // Notifications
                KeycapButton {
                    id: bellSocket
                    width: 30; height: 28
                    anchors.verticalCenter: parent.verticalCenter
                    radius: Theme.rChip
                    shadowOffset: 3
                    icon: AppState.dnd ? "󰂛" : "󰂚"
                    iconSize: 13
                    color: Theme.rose
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            AppState.dnd = !AppState.dnd;
                        } else {
                            let targetState = !AppState.notificationsOpen;
                            if (targetState) {
                                AppState.hasUnreadDndNotifs = false;
                            }
                            AppState.notificationsOpen = targetState;
                        }
                    }
                }
            }

            // Mixer
            VolumeMixer {
                id: volumeMixerWidget
                anchors.fill: parent
                anchors.margins: Theme.spMd

                opacity: isMixerExpanded ? 1.0 : 0.0
                scale: isMixerExpanded ? 1.0 : 0.94
                visible: opacity > 0.0

                Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }

                onCloseRequested: isMixerExpanded = false
            }
        }
    }
}

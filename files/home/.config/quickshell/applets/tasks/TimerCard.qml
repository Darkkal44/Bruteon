import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts
import "../../components"
import "../../services"

// Root
Item {
    id: bottomCardItem
    Layout.fillWidth: true
    Layout.preferredHeight: fullH
    Layout.minimumHeight: fullH

    // Config
    required property var panel
    property int activeTab: 0
    property bool showSettings: false
    readonly property real fullH: 150
    readonly property bool watch: activeTab === 1
    readonly property bool running: watch ? AppState.pomoSwRunning : AppState.pomoIsRunning
    readonly property bool hasTasks: panel.activeCount > 0
    readonly property bool hasFocus: panel.focusTaskText !== ""

    readonly property color modeColor: bottomCardItem.activeTab === 1 ? Theme.lavender : (AppState.pomoMode === 0 ? Theme.peach : (AppState.pomoMode === 1 ? Theme.mint : Theme.lavender))
    readonly property int cycleFilled: (AppState.pomoCycle > 0 && AppState.pomoCycle % 4 === 0) ? 4 : AppState.pomoCycle % 4
    readonly property real progress: AppState.pomoTotalDuration > 0 ? Math.max(0, Math.min(1, 1 - panel.localPomoTimeLeft / AppState.pomoTotalDuration)) : 0

    // Reveal
    property real reveal: 1.0
    opacity: 1 - Math.pow(1 - reveal, 2.2)
    transform: Translate { y: (1 - bottomCardItem.reveal) * 20 }

    Timer {
        id: localEngine
        interval: 100
        running: panel.isReady && (AppState.pomoIsRunning || AppState.pomoSwRunning)
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            panel.currentTimestamp = Date.now()
        }
    }

    // Actions
    function startFocus() {
        activeTab = 0
        showSettings = false
        if (AppState.pomoMode !== 0) switchMode(0)
        if (!AppState.pomoIsRunning) togglePomo()
    }

    function resetPomo() {
        AppState.pomoIsRunning = false
        var focusD = AppState.pomoFocusDuration > 0 ? AppState.pomoFocusDuration : 25
        var breakD = AppState.pomoBreakDuration > 0 ? AppState.pomoBreakDuration : 5
        var longD = AppState.pomoLongDuration > 0 ? AppState.pomoLongDuration : 15
        var dur = (AppState.pomoMode === 0) ? (focusD * 60) : ((AppState.pomoMode === 1) ? (breakD * 60) : (longD * 60))
        AppState.pomoTotalDuration = dur
        AppState.pomoTimeLeft = dur
        AppState.pomoEndTime = 0
        panel.currentTimestamp = Date.now()
    }

    function togglePomo() {
        var now = Date.now()
        if (!AppState.pomoIsRunning) {
            if (AppState.pomoSwRunning) {
                var elapsed = Math.max(0, now - AppState.swStartTime + AppState.pomoSwMs)
                AppState.pomoSwMs = elapsed
                AppState.pomoSwRunning = false
                AppState.swStartTime = 0
            }

            var timeLeft = AppState.pomoTimeLeft
            if (timeLeft <= 0) {
                var focusD = AppState.pomoFocusDuration > 0 ? AppState.pomoFocusDuration : 25
                var breakD = AppState.pomoBreakDuration > 0 ? AppState.pomoBreakDuration : 5
                var longD = AppState.pomoLongDuration > 0 ? AppState.pomoLongDuration : 15
                var dur = (AppState.pomoMode === 0) ? (focusD * 60) : ((AppState.pomoMode === 1) ? (breakD * 60) : (longD * 60))
                AppState.pomoTotalDuration = dur
                timeLeft = dur
                AppState.pomoTimeLeft = dur
            }

            AppState.pomoEndTime = now + (timeLeft * 1000)
            AppState.pomoIsRunning = true
        } else {
            var remaining = Math.max(0, Math.ceil((AppState.pomoEndTime - now) / 1000))
            AppState.pomoTimeLeft = remaining
            AppState.pomoIsRunning = false
            AppState.pomoEndTime = 0
        }
    }

    function toggleStopwatch() {
        var now = Date.now()
        if (!AppState.pomoSwRunning) {
            if (AppState.pomoIsRunning) {
                var remaining = Math.max(0, Math.ceil((AppState.pomoEndTime - now) / 1000))
                AppState.pomoTimeLeft = remaining
                AppState.pomoIsRunning = false
                AppState.pomoEndTime = 0
            }
            AppState.swStartTime = now - AppState.pomoSwMs
            AppState.pomoSwRunning = true
        } else {
            AppState.pomoSwMs = Math.max(0, now - AppState.swStartTime)
            AppState.pomoSwRunning = false
            AppState.swStartTime = 0
        }
    }

    function fmtPomo() {
        var min = Math.floor(panel.localPomoTimeLeft / 60)
        var sec = panel.localPomoTimeLeft % 60
        return (min < 10 ? "0" : "") + min + ":" + (sec < 10 ? "0" : "") + sec
    }

    function fmtWatch(withCs) {
        var min = Math.floor(panel.localPomoSwMs / 60000)
        var sec = Math.floor((panel.localPomoSwMs % 60000) / 1000)
        var cs = Math.floor((panel.localPomoSwMs % 1000) / 10)
        return (min < 10 ? "0" : "") + min + ":" + (sec < 10 ? "0" : "") + sec + (withCs ? "." + (cs < 10 ? "0" : "") + cs : "")
    }

    function duration(mode) {
        var d = mode === 0 ? AppState.pomoFocusDuration : (mode === 1 ? AppState.pomoBreakDuration : AppState.pomoLongDuration)
        return (d > 0 ? d : [25, 5, 15][mode]) * 60
    }

    function switchMode(mode) {
        AppState.pomoIsRunning = false
        AppState.pomoMode = mode
        AppState.pomoTotalDuration = duration(mode)
        AppState.pomoTimeLeft = AppState.pomoTotalDuration
        AppState.pomoEndTime = 0
    }

    function pick(i) {
        showSettings = false
        if (i === 3) {
            activeTab = 1
            return
        }
        activeTab = 0
        if (AppState.pomoMode !== i) switchMode(i)
    }

    function resetCurrent() {
        if (!watch) {
            resetPomo()
            return
        }
        AppState.pomoSwRunning = false
        AppState.pomoSwMs = 0
        AppState.swStartTime = 0
    }

    function saveDurations() {
        AppState.pomoFocusDuration = parseInt(fields.itemAt(0).value) || 25
        AppState.pomoBreakDuration = parseInt(fields.itemAt(1).value) || 5
        AppState.pomoLongDuration = parseInt(fields.itemAt(2).value) || 15
        switchMode(AppState.pomoMode)
        showSettings = false
    }

    KeycapShadow {
        offset: 3
        radius: Theme.rCard
        z: -2
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.line
        border.width: 1.8

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spLg
            spacing: Theme.spMd

            // Header
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                spacing: Theme.spSm

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    radius: Theme.rChip + 2
                    color: Qt.rgba(0, 0, 0, Theme.isDark ? 0.24 : 0.07)
                    border.color: Theme.line
                    border.width: 1.2

                    Segmented {
                        anchors.fill: parent
                        anchors.margins: 3
                        stretch: true
                        model: ["Focus", "Break", "Long", "Watch"]
                        currentIndex: bottomCardItem.watch ? 3 : AppState.pomoMode
                        accent: bottomCardItem.modeColor
                        onPicked: (i) => bottomCardItem.pick(i)
                    }
                }

                Text {
                    Layout.preferredWidth: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: bottomCardItem.showSettings ? "󰅖" : "󰒓"
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.ink
                    opacity: gear.containsMouse ? 1.0 : 0.45

                    MouseArea {
                        id: gear
                        anchors.fill: parent
                        anchors.margins: -5
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            bottomCardItem.activeTab = 0
                            bottomCardItem.showSettings = !bottomCardItem.showSettings
                        }
                    }
                }
            }

            // Body
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Timer
                ColumnLayout {
                    anchors.fill: parent
                    spacing: Theme.spSm
                    visible: !bottomCardItem.showSettings

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Theme.spSm

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            // Time
                            Row {
                                Text {
                                    id: clock
                                    text: bottomCardItem.watch ? bottomCardItem.fmtWatch(false) : bottomCardItem.fmtPomo()
                                    font.features: ({ "tnum": 1 })
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: 40
                                    font.letterSpacing: -1.5
                                    color: Theme.ink
                                }

                                Text {
                                    visible: bottomCardItem.watch
                                    anchors.baseline: clock.baseline
                                    text: bottomCardItem.fmtWatch(true).slice(-3)
                                    font.features: ({ "tnum": 1 })
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: 18
                                    color: Theme.ink
                                    opacity: 0.45
                                }
                            }

                            // Caption
                            Item {
                                id: caption
                                Layout.fillWidth: true
                                Layout.preferredHeight: 16
                                readonly property bool pickable: !bottomCardItem.watch && bottomCardItem.hasTasks
                                readonly property bool chosen: !bottomCardItem.watch && bottomCardItem.hasFocus

                                HoverHandler { id: captionHover }

                                Rectangle {
                                    id: marker
                                    x: 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 6; height: 6
                                    radius: 3
                                    color: caption.chosen || bottomCardItem.running ? bottomCardItem.modeColor : Theme.withAlpha(Theme.ink, 0.3)
                                }

                                Text {
                                    id: label
                                    x: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(implicitWidth, caption.width - x - 18)
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    text: {
                                        if (bottomCardItem.watch) return bottomCardItem.running ? "Running" : "Stopwatch"
                                        if (bottomCardItem.hasFocus) return bottomCardItem.panel.focusTaskText
                                        return bottomCardItem.hasTasks ? "Pick a task" : "No tasks yet"
                                    }
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fsSmall
                                    color: Theme.ink
                                    opacity: caption.chosen || task.containsMouse ? 0.9 : 0.5

                                    MouseArea {
                                        id: task
                                        anchors.fill: parent
                                        enabled: caption.pickable
                                        hoverEnabled: true
                                        cursorShape: caption.pickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        onClicked: (mouse) => bottomCardItem.panel.cycleFocusTask(mouse.button === Qt.RightButton ? -1 : 1)
                                        onWheel: (wheel) => bottomCardItem.panel.cycleFocusTask(wheel.angleDelta.y > 0 ? -1 : 1)
                                    }
                                }

                                Text {
                                    x: label.x + label.width + 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: caption.chosen && captionHover.hovered
                                    text: "󰅖"
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    color: Theme.ink
                                    opacity: clear.containsMouse ? 1.0 : 0.5

                                    MouseArea {
                                        id: clear
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: bottomCardItem.panel.setFocusTask(0)
                                    }
                                }
                            }
                        }

                        // Reset
                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            radius: Theme.rCard
                            color: Theme.withAlpha(Theme.ink, reset.containsMouse ? 0.10 : 0)

                            Text {
                                anchors.centerIn: parent
                                text: "󰜉"
                                font.family: Theme.font
                                font.pixelSize: 16
                                color: Theme.ink
                                opacity: reset.containsMouse ? 1.0 : 0.5
                            }

                            MouseArea {
                                id: reset
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: bottomCardItem.resetCurrent()
                            }
                        }

                        // Play
                        KeycapButton {
                            width: 48
                            height: 48
                            radius: Theme.rCard + 2
                            shadowOffset: 2.5
                            icon: bottomCardItem.running ? "󰏤" : "󰐊"
                            iconSize: 20
                            color: bottomCardItem.modeColor
                            onClicked: bottomCardItem.watch ? bottomCardItem.toggleStopwatch() : bottomCardItem.togglePomo()
                        }
                    }

                    // Sessions
                    Row {
                        id: track
                        Layout.fillWidth: true
                        Layout.preferredHeight: 8
                        spacing: 5
                        visible: !bottomCardItem.watch
                        readonly property bool rounds: AppState.pomoMode === 0
                        readonly property int done: bottomCardItem.cycleFilled === 4 ? 0 : bottomCardItem.cycleFilled

                        Repeater {
                            model: track.rounds ? 4 : 1
                            delegate: Rectangle {
                                readonly property real fill: !track.rounds ? bottomCardItem.progress : (index < track.done ? 1 : (index === track.done ? bottomCardItem.progress : 0))
                                width: track.rounds ? (track.width - 3 * track.spacing) / 4 : track.width
                                height: 8
                                radius: 4
                                color: Qt.rgba(0, 0, 0, Theme.isDark ? 0.24 : 0.07)
                                border.color: Theme.line
                                border.width: 1.2

                                Rectangle {
                                    x: 1.2; y: 1.2
                                    height: parent.height - 2.4
                                    radius: height / 2
                                    visible: parent.fill > 0
                                    width: Math.max(height, (parent.width - 2.4) * parent.fill)
                                    color: bottomCardItem.modeColor
                                }
                            }
                        }
                    }
                }

                // Settings
                ColumnLayout {
                    anchors.fill: parent
                    spacing: Theme.spSm
                    visible: bottomCardItem.showSettings

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spSm

                        Repeater {
                            id: fields
                            model: ["Focus", "Break", "Long"]
                            delegate: ColumnLayout {
                                property alias value: input.text
                                Layout.fillWidth: true
                                spacing: Theme.spXs

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData + " min"
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fsCaption
                                    color: Theme.ink
                                    opacity: Theme.muted
                                }

                                TextField {
                                    id: input
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 28
                                    text: bottomCardItem.duration(index) / 60
                                    color: Theme.ink
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: Theme.fsBody
                                    padding: 0
                                    horizontalAlignment: TextInput.AlignHCenter
                                    verticalAlignment: TextInput.AlignVCenter
                                    selectByMouse: true
                                    validator: IntValidator { bottom: 1; top: 999 }
                                    onAccepted: bottomCardItem.saveDurations()
                                    background: Rectangle {
                                        radius: Theme.rChip
                                        color: Theme.container
                                        border.color: Theme.line
                                        border.width: 1.5
                                    }
                                }
                            }
                        }
                    }

                    KeycapButton {
                        Layout.fillWidth: true
                        height: 26
                        radius: Theme.rChip
                        shadowOffset: 1.5
                        text: "Save"
                        textSize: Theme.fsSmall
                        color: Theme.peach
                        onClicked: bottomCardItem.saveDurations()
                    }
                }
            }
        }
    }
}

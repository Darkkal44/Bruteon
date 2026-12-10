import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import "../components"
import "../services"
import "./bluetooth"
import "./wifi" as Net

ShellRoot {
    id: root

    property bool isReady: false
    property bool showSettings: false
    property int activeIndex: 0
    property int settingsActiveIndex: 0

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool btPowered: root.adapter ? root.adapter.enabled : false
    readonly property bool btDiscovering: root.adapter ? root.adapter.discovering : false
    readonly property bool btDiscoverable: root.adapter ? root.adapter.discoverable : false
    readonly property bool btPairable: root.adapter ? root.adapter.pairable : false
    readonly property string btAlias: root.adapter ? (root.adapter.name || root.adapter.alias || "Bluetooth Adapter") : "No Adapter"

    // Devices
    function sortDevices(a, b) {
        if (a.connected !== b.connected) return a.connected ? -1 : 1;
        var macRegex = /^([0-9A-Fa-f]{2}[:-]){5}([0-9A-Fa-f]{2})$/;
        var aIsMac = macRegex.test(a.name || "");
        var bIsMac = macRegex.test(b.name || "");
        if (aIsMac !== bIsMac) return aIsMac ? 1 : -1;
        return (a.name || "").localeCompare(b.name || "");
    }

    readonly property var pairedDevices: {
        if (!root.adapter || !root.adapter.devices) return [];
        var list = root.adapter.devices.values || [];
        return list.filter(dev => dev.paired).sort(root.sortDevices);
    }

    readonly property var scannedDevices: {
        if (!root.adapter || !root.adapter.devices) return [];
        var list = root.adapter.devices.values || [];
        var unnamed = /^([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}$/;
        return list.filter(dev => !dev.paired && (root.jobs[dev.address] || !unnamed.test(dev.name || dev.address))).sort(root.sortDevices);
    }

    readonly property int totalSelectable: 2 + pairedDevices.length + scannedDevices.length

    // Agent
    property var prompt: null
    property var jobs: ({})
    property string errorText: ""
    readonly property string agentPath: Quickshell.shellDir + "/scripts/bt_agent.py"

    function send(msg) {
        if (agentProc.running) agentProc.write(JSON.stringify(msg) + "\n");
        else showError("Bluetooth helper isn't running.");
    }

    function showError(text) {
        root.errorText = text;
        errorTimer.restart();
    }

    function setJob(address, step) {
        var next = Object.assign({}, root.jobs);
        if (step) next[address] = step;
        else delete next[address];
        root.jobs = next;
    }

    function deviceName(address) {
        var list = root.adapter && root.adapter.devices ? root.adapter.devices.values : [];
        var d = list.find(x => x.address === address);
        return d ? (d.name || address) : address;
    }

    function pair(dev) {
        if (!dev || root.jobs[dev.address]) return;
        root.errorText = "";
        root.stopScan();
        setJob(dev.address, "pairing");
        send({ cmd: "pair", address: dev.address });
    }

    function toggleConnect(dev) {
        if (!dev || root.jobs[dev.address]) return;
        root.errorText = "";
        var off = dev.connected;
        setJob(dev.address, off ? "disconnecting" : "connecting");
        send({ cmd: off ? "disconnect" : "connect", address: dev.address });
    }

    function cancelJob(address) {
        send({ cmd: "cancel", address: address });
        setJob(address, "");
    }

    function answerPrompt(ok, value) {
        var p = root.prompt;
        if (!p) return;
        root.prompt = null;
        if (p.id > 0) send({ cmd: "reply", id: p.id, ok: ok, value: value });
        if (!ok && !p.incoming) cancelJob(p.address);
    }

    function handleAgent(line) {
        var m;
        try { m = JSON.parse(line); } catch (e) { return; }
        if (m.ev === "prompt") {
            root.prompt = m;
        } else if (m.ev === "dismiss") {
            root.prompt = null;
        } else if (m.ev === "state") {
            var finished = m.step === "done" || m.step === "failed";
            var name = deviceName(m.address);
            setJob(m.address, finished ? "" : m.step);
            if (m.step === "failed") showError(name + ": " + m.message);
            if (finished && !AppState.bluetoothOpen)
                Quickshell.execDetached(["notify-send", "-a", "Bluetooth", name, m.message]);
        } else if (m.ev === "error") {
            showError(m.message);
        }
    }

    Process {
        id: agentProc
        command: ["python3", "-u", root.agentPath]
        running: true
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => root.handleAgent(line)
        }
        onStarted: autoSync.restart()
        onExited: {
            root.jobs = ({});
            root.prompt = null;
            agentRestart.restart();
        }
    }

    Timer {
        id: agentRestart
        interval: 3000
        onTriggered: agentProc.running = true
    }

    Timer {
        id: errorTimer
        interval: 8000
        onTriggered: root.errorText = ""
    }

    // Autoconnect
    Timer {
        id: autoSync
        interval: 600
        onTriggered: if (agentProc.running) root.send({ cmd: "auto", on: Settings.btAutoConnect })
    }

    Connections {
        target: Settings
        function onBtAutoConnectChanged() { autoSync.restart(); }
    }

    // Audio
    readonly property string btSinks: {
        var list = Pipewire.nodes ? (Pipewire.nodes.values || []) : [];
        return list.filter(n => n && n.isSink && !n.isStream && (n.name || "").startsWith("bluez_output")).map(n => n.name).sort().join(" ");
    }
    property var knownSinks: []
    property bool sinksReady: false

    onBtSinksChanged: {
        var now = btSinks === "" ? [] : btSinks.split(" ");
        var fresh = now.filter(n => knownSinks.indexOf(n) === -1);
        knownSinks = now;
        if (sinksReady && Settings.btAutoConnect && fresh.length > 0) {
            sinkSwitch.target = fresh[0];
            sinkSwitch.restart();
        }
    }

    Timer {
        interval: 3000
        running: true
        onTriggered: root.sinksReady = true
    }

    Timer {
        id: sinkSwitch
        property string target: ""
        interval: 700
        onTriggered: {
            var n = (Pipewire.nodes.values || []).find(x => x.name === target);
            if (n) Pipewire.preferredDefaultAudioSink = n;
        }
    }

    PairingPrompt {
        panel: root
    }

    // Scanner
    Timer {
        id: scanTimer
        interval: 30000
        repeat: false
        onTriggered: root.stopScan()
    }

    function startScan() {
        if (!root.adapter || !root.btPowered || root.adapter.discovering) return;
        root.adapter.discovering = true;
        scanTimer.restart();
    }

    function stopScan() {
        scanTimer.stop();
        if (root.adapter && root.btPowered && root.adapter.discovering) {
            root.adapter.discovering = false;
        }
    }

    function toggleScan() {
        if (!root.adapter || !root.btPowered) return;
        if (root.btDiscovering) {
            root.stopScan();
        } else {
            root.startScan();
        }
    }

    // Lifecycle
    Component.onCompleted: {
        Qt.callLater(function() {
            root.isReady = true;
            mainCard.forceActiveFocus();
        });
    }

    Component.onDestruction: {
        root.stopScan();
    }

    function getBtIcon(name, type) {
        var n = name ? name.toLowerCase() : "";
        var t = type ? type.toLowerCase() : "";
        if (n.includes("headset") || n.includes("headphone") || n.includes("buds") || n.includes("ear") || t.includes("audio-card") || t.includes("audio-headset") || t.includes("headphones") || t.includes("headset")) return "󰋋";
        if (n.includes("speaker") || n.includes("audio") || n.includes("sound") || t.includes("audio-card") || t.includes("speaker")) return "󰓃";
        if (n.includes("keyboard") || t.includes("input-keyboard") || t.includes("keyboard")) return "󰌌";
        if (n.includes("mouse") || n.includes("touchpad") || t.includes("input-mouse") || t.includes("mouse")) return "󰍽";
        if (n.includes("phone") || t.includes("phone")) return "󰏲";
        if (n.includes("controller") || n.includes("gamepad") || n.includes("joystick")) return "󰖺";
        return "󰂯";
    }

    function triggerActiveItem() {
        var ad = root.adapter;
        if (!ad) return;

        if (root.activeIndex === 0) {
            if (ad.enabled) {
                ad.enabled = false;
                root.stopScan();
            } else {
                ad.enabled = true;
                root.startScan();
            }
        } else if (root.activeIndex === 1) {
            root.toggleScan();
        } else if (root.activeIndex >= 2 && root.activeIndex < 2 + pairedDevices.length) {
            var pairedIdx = root.activeIndex - 2;
            var dev = pairedDevices[pairedIdx];
            if (dev) root.toggleConnect(dev);
        } else if (root.activeIndex >= 2 + pairedDevices.length && root.activeIndex < root.totalSelectable) {
            var scannedIdx = root.activeIndex - 2 - pairedDevices.length;
            var sDev = scannedDevices[scannedIdx];
            if (sDev) root.pair(sDev);
        }
    }

    function triggerSettingsItem() {
        var ad = root.adapter;
        if (!ad) return;

        if (root.settingsActiveIndex === 0) {
            editNameInput.forceActiveFocus();
        } else if (root.settingsActiveIndex === 1) {
            ad.discoverable = !ad.discoverable;
        } else if (root.settingsActiveIndex === 2) {
            ad.pairable = !ad.pairable;
        } else if (root.settingsActiveIndex === 3) {
            btAction.run(["bluetoothctl", "system-alias", editNameInput.text]);
            root.showSettings = false;
        }
    }

Process {
        id: btAction
        command: []
        function run(args) {
            btAction.command = args;
            btAction.startDetached();
        }
    }

    // State
    Connections {
        target: AppState
        function onBluetoothOpenChanged() {
            if (AppState.bluetoothOpen) {
                root.isReady = true;
                if (root.btPowered) root.startScan();
            } else {
                root.stopScan();
                root.isReady = false;
            }

        }
    }

    function closeApplet() {
        root.showSettings = false;
        AppState.bluetoothOpen = false;
    }

    Shortcut {
        sequence: "Escape"
        enabled: AppState.bluetoothOpen
        onActivated: {
            if (root.showSettings) {
                root.showSettings = false;
            } else {
                root.closeApplet();
            }
        }
    }

    PanelWindow {
        id: window
        focusable: AppState.bluetoothOpen
        visible: AppState.bluetoothOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: "transparent"

        Region {
            id: barClear
            y: 54
            width: window.width
            height: Math.max(0, window.height - 54)
        }

        mask: barClear

        HyprlandFocusGrab {
            id: grab
            windows: AppState.barWindow ? [ window, AppState.barWindow ] : [ window ]
            active: root.isReady && AppState.bluetoothOpen && root.prompt === null
            onCleared: {
                if (root.isReady) root.closeApplet();
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeApplet()
        }

        // Modal
        Item {
            id: cardWrapper
            anchors.centerIn: parent
            width: 440
            height: root.showSettings ? 486 : Math.round(Math.min(486, Math.max(300, titlebar.height + contentCol.implicitHeight + 34)))
            Behavior on height { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

            scale: root.isReady ? 1.0 : 0.92
            opacity: root.isReady ? 1.0 : 0.0

            Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
            Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

            KeycapShadow {
                target: mainCard
                offset: 5
                radius: Theme.rCard
                z: -1
            }

            Rectangle {
                id: mainCard
                anchors.fill: parent
                radius: Theme.rCard
                color: Theme.panel
                border.color: Theme.lineOuter
                border.width: 2.0
                clip: true
                focus: true

                // Navigation
                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Escape) {
                        if (root.showSettings) {
                            root.showSettings = false;
                        } else {
                            root.closeApplet();
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up) {
                        if (root.showSettings) {
                            settingsActiveIndex = (settingsActiveIndex - 1 + 4) % 4;
                        } else {
                            activeIndex = (activeIndex - 1 + totalSelectable) % totalSelectable;
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down) {
                        if (root.showSettings) {
                            settingsActiveIndex = (settingsActiveIndex + 1) % 4;
                        } else {
                            activeIndex = (activeIndex + 1) % totalSelectable;
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (root.showSettings) {
                            triggerSettingsItem();
                        } else {
                            triggerActiveItem();
                        }
                        event.accepted = true;
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    propagateComposedEvents: false
                    onClicked: (mouse) => {}
                }

                // Header
                PanelHeader {
                    id: titlebar
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    icon: "󰂯"
                    accent: Theme.lavender
                    title: root.showSettings ? "Adapter" : "Bluetooth"
                    subtitle: {
                        if (!root.btPowered) return "Turned off";
                        var c = root.pairedDevices.filter(d => d.connected).length;
                        if (c > 0) return c + " connected";
                        return root.btDiscovering ? "Scanning nearby" : root.pairedDevices.length + " paired";
                    }
                    onCloseRequested: root.closeApplet()

                    KeycapButton {
                        id: settingsBtn
                        width: 28; height: 28
                        radius: Theme.rChip
                        shadowOffset: 1.5
                        icon: "󰒓"
                        iconSize: 14
                        active: root.showSettings
                        activeColor: Theme.lavender
                        onClicked: root.showSettings = !root.showSettings
                    }
                }

                // Content
                ColumnLayout {
                    id: contentCol
                    anchors.top: titlebar.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.spLg
                    anchors.rightMargin: Theme.spLg
                    anchors.topMargin: Theme.spLg
                    anchors.bottomMargin: Theme.spLg
                    spacing: Theme.spMd
                    visible: !root.showSettings

                    // Toggles
                    ToggleRow {
                        panel: root
                    }

                    // Error
                    Net.ErrorBanner {
                        panel: root
                    }

                    // Devices
                    DeviceList {
                        id: listScroll
                        panel: root
                    }
                }

                // Settings
                ColumnLayout {
                    anchors.top: titlebar.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: Theme.spSm
                    anchors.bottomMargin: Theme.spLg
                    anchors.leftMargin: Theme.spLg
                    anchors.rightMargin: Theme.spXxl
                    spacing: Theme.spMd
                    visible: root.showSettings

                    Text {
                        text: "ADAPTER SPECIFICATION"
                        font.family: Theme.font
                        font.pixelSize: Theme.fsBody
                        font.weight: Font.Bold
                        color: Theme.ink
                    }

                    Item {
                        Layout.fillWidth: true
                        height: 56

                        KeycapShadow {
                            offset: 3
                            radius: Theme.rCard
                        }

                        Rectangle {
                            id: nameCard
                            anchors.fill: parent
                            radius: Theme.rCard
                            color: Theme.base
                            border.color: editNameInput.activeFocus ? Theme.peach : Theme.line
                            border.width: 2.0

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spMd
                                anchors.rightMargin: Theme.spMd
                                spacing: Theme.spSm

                                Item {
                                    width: 32; height: 32

                                    KeycapShadow {
                                        offset: 2
                                        radius: Theme.rCard
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: Theme.rCard
                                        color: Theme.container
                                        border.color: Theme.line
                                        border.width: 1.5

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰂚"
                                            font.family: Theme.font
                                            font.pixelSize: 14
                                            font.weight: Font.Bold
                                            color: Theme.ink
                                        }
                                    }
                                }

                                ColumnLayout {
                                    spacing: 1
                                    Layout.fillWidth: true

                                    Text {
                                        text: "Adapter Name"
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsSmall
                                        font.weight: Font.Bold
                                        color: Theme.ink
                                        opacity: 0.6
                                    }

                                    TextInput {
                                        id: editNameInput
                                        Layout.fillWidth: true
                                        text: root.btAlias
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsBody
                                        font.weight: Font.Bold
                                        color: Theme.ink
                                        selectByMouse: true
                                        onAccepted: {
                                            btAction.run(["bluetoothctl", "system-alias", text]);
                                            editNameInput.focus = false;
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        text: "ADAPTER TOGGLES"
                        font.family: Theme.font
                        font.pixelSize: Theme.fsBody
                        font.weight: Font.Bold
                        color: Theme.ink
                    }

                    Item {
                        Layout.fillWidth: true
                        height: 52

                        KeycapShadow {
                            offset: 3
                            radius: Theme.rCard
                        }

                        Rectangle {
                            id: discCard
                            anchors.fill: parent
                            anchors.bottomMargin: discoverableMouse.pressed ? -3 : 0
                            anchors.topMargin: discoverableMouse.pressed ? 3 : 0
                            anchors.leftMargin: discoverableMouse.pressed ? 3 : 0
                            anchors.rightMargin: discoverableMouse.pressed ? -3 : 0
                            radius: Theme.rCard
                            color: root.btDiscoverable ? Theme.lavender : Theme.base
                            border.color: Theme.lineOuter
                            border.width: 2.0

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spMd
                                anchors.rightMargin: Theme.spMd
                                spacing: Theme.spMd

                                Text {
                                    text: "󰖩"
                                    font.family: Theme.font
                                    font.pixelSize: 16
                                    font.weight: Font.Bold
                                    color: Theme.textOn(discCard.color)
                                }

                                ColumnLayout {
                                    spacing: 0
                                    Layout.fillWidth: true

                                    Text {
                                        text: "Discoverable Mode"
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsBody
                                        font.weight: Font.Bold
                                        color: Theme.textOn(discCard.color)
                                    }

                                    Text {
                                        text: "Allow other devices to find this adapter"
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsCaption
                                        color: Theme.textOn(discCard.color)
                                        opacity: 0.6
                                    }
                                }
                            }

                            MouseArea {
                                id: discoverableMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.adapter) {
                                        root.adapter.discoverable = !root.adapter.discoverable;
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        height: 52

                        KeycapShadow {
                            offset: 3
                            radius: Theme.rCard
                        }

                        Rectangle {
                            id: pairableCard
                            anchors.fill: parent
                            anchors.bottomMargin: pairableMouse.pressed ? -3 : 0
                            anchors.topMargin: pairableMouse.pressed ? 3 : 0
                            anchors.leftMargin: pairableMouse.pressed ? 3 : 0
                            anchors.rightMargin: pairableMouse.pressed ? -3 : 0
                            radius: Theme.rCard
                            color: root.btPairable ? Theme.lavender : Theme.base
                            border.color: Theme.lineOuter
                            border.width: 2.0

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spMd
                                anchors.rightMargin: Theme.spMd
                                spacing: Theme.spMd

                                Text {
                                    text: "󰌾"
                                    font.family: Theme.font
                                    font.pixelSize: 16
                                    font.weight: Font.Bold
                                    color: Theme.textOn(pairableCard.color)
                                }

                                ColumnLayout {
                                    spacing: 0
                                    Layout.fillWidth: true

                                    Text {
                                        text: "Pairable Mode"
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsBody
                                        font.weight: Font.Bold
                                        color: Theme.textOn(pairableCard.color)
                                    }

                                    Text {
                                        text: "Allow other devices to initiate pairing"
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsCaption
                                        color: Theme.textOn(pairableCard.color)
                                        opacity: 0.6
                                    }
                                }
                            }

                            MouseArea {
                                id: pairableMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.adapter) {
                                        root.adapter.pairable = !root.adapter.pairable;
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        height: 52

                        KeycapShadow {
                            offset: 3
                            radius: Theme.rCard
                        }

                        Rectangle {
                            id: autoCard
                            anchors.fill: parent
                            anchors.bottomMargin: autoMouse.pressed ? -3 : 0
                            anchors.topMargin: autoMouse.pressed ? 3 : 0
                            anchors.leftMargin: autoMouse.pressed ? 3 : 0
                            anchors.rightMargin: autoMouse.pressed ? -3 : 0
                            radius: Theme.rCard
                            color: Settings.btAutoConnect ? Theme.lavender : Theme.base
                            border.color: Theme.lineOuter
                            border.width: 2.0

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spMd
                                anchors.rightMargin: Theme.spMd
                                spacing: Theme.spMd

                                Text {
                                    text: "󰋋"
                                    font.family: Theme.font
                                    font.pixelSize: 16
                                    color: Theme.textOn(autoCard.color)
                                }

                                ColumnLayout {
                                    spacing: 0
                                    Layout.fillWidth: true

                                    Text {
                                        text: "Auto-connect Audio"
                                        font.family: Theme.fontBold; font.weight: Font.Bold
                                        font.pixelSize: Theme.fsBody
                                        color: Theme.textOn(autoCard.color)
                                    }

                                    Text {
                                        text: "Reconnect known earphones and play sound on them"
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsCaption
                                        color: Theme.textOn(autoCard.color)
                                        opacity: 0.6
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }
                            }

                            MouseArea {
                                id: autoMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Settings.btAutoConnect = !Settings.btAutoConnect
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    KeycapButton {
                        Layout.fillWidth: true
                        height: 42
                        radius: Theme.rCard
                        shadowOffset: 3
                        text: "Save & Back"
                        textSize: 12
                        color: Theme.mint
                        onClicked: {
                            btAction.run(["bluetoothctl", "system-alias", editNameInput.text]);
                            root.showSettings = false;
                        }
                    }
                }
            }
        }
    }
}

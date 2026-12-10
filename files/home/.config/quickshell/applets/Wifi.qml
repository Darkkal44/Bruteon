import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../components"
import "../services"
import "./wifi"

ShellRoot {
    id: root

    // State
    property bool isReady: false
    property bool wifiEnabled: false
    property bool isScanning: false
    property bool isConnecting: false
    property string selectedSsid: ""
    property string selectedSecurity: ""
    property bool passwordSheetVisible: false
    property bool hiddenMode: false
    property string passwordError: ""
    property bool forgetDialogVisible: false
    property bool detailsVisible: false
    property var networks: []
    property string errorText: ""
    property int activeIndex: 0
    readonly property int totalSelectable: 2 + savedWifiList.length + discoveredWifiList.length
    readonly property string helper: Quickshell.shellDir + "/scripts/wifi.py"
    readonly property var activeNetwork: networks.find(n => n.active) || null

    // Lists
    readonly property var savedWifiList: networks.filter(n => n.active || n.saved)
    readonly property var discoveredWifiList: networks.filter(n => !n.active && !n.saved)

    // Helpers
    function openCaptivePortal() {
        Quickshell.execDetached(["xdg-open", "http://nmcheck.gnome.org/"]);
    }

    function showError(msg) {
        root.errorText = msg;
        errorTimer.restart();
    }

    Timer {
        id: errorTimer
        interval: 7000
        onTriggered: root.errorText = ""
    }

    function getWifiIcon(signal, security) {
        var strength = parseInt(signal) || 0;
        var isSecured = (security && security !== "" && security !== "--");
        if (strength >= 75) return isSecured ? "󰤪" : "󰤨";
        if (strength >= 50) return isSecured ? "󰤧" : "󰤥";
        if (strength >= 25) return isSecured ? "󰤤" : "󰤢";
        return isSecured ? "󰤡" : "󰤟";
    }

    function band(freq) {
        var f = parseInt(freq) || 0;
        if (f >= 5900) return "6 GHz";
        if (f >= 4900) return "5 GHz";
        return f > 0 ? "2.4 GHz" : "";
    }

    // Actions
    function triggerActiveWifi() {
        if (root.activeIndex === 0) {
            toggleWifi(!root.wifiEnabled);
        } else if (root.activeIndex === 1) {
            rescan();
        } else if (root.activeIndex < 2 + savedWifiList.length) {
            var sNet = savedWifiList[root.activeIndex - 2];
            if (sNet) triggerConnectFlow(sNet.ssid, sNet.security, sNet.active);
        } else {
            var dNet = discoveredWifiList[root.activeIndex - 2 - savedWifiList.length];
            if (dNet) triggerConnectFlow(dNet.ssid, dNet.security, false);
        }
    }

    function rescan() {
        if (root.wifiEnabled) refresh(true);
    }

    function closeApplet() {
        root.passwordSheetVisible = false;
        root.forgetDialogVisible = false;
        root.detailsVisible = false;
        AppState.wifiOpen = false;
    }

    function triggerConnectFlow(ssid, security, active) {
        root.errorText = "";
        if (active) {
            runAction(["disconnect"], {});
            return;
        }
        var net = root.networks.find(n => n.ssid === ssid);
        var isSaved = net ? net.saved : false;
        var isSecured = (security !== "" && security !== "--");
        if (isSaved || !isSecured) {
            connectToWifi(ssid, "");
        } else {
            askPassword(ssid, security, "");
        }
    }

    function askPassword(ssid, security, err) {
        root.hiddenMode = false;
        root.selectedSsid = ssid;
        root.selectedSecurity = security;
        root.passwordError = err;
        root.passwordSheetVisible = true;
        passwordDialogOverlay.passField.forceActiveFocus();
    }

    function askHidden() {
        root.hiddenMode = true;
        root.selectedSsid = "";
        root.passwordError = "";
        root.passwordSheetVisible = true;
        passwordDialogOverlay.ssidField.forceActiveFocus();
    }

    function connectToWifi(ssid, password, hidden) {
        root.selectedSsid = ssid;
        root.isConnecting = true;
        var env = { "WIFI_PASS": password || "", "WIFI_HIDDEN": hidden ? "1" : "" };
        runAction(["connect", ssid], env);
    }

    function cancelConnect() {
        actionProc.running = false;
        root.isConnecting = false;
        refresh(false);
    }

    function toggleWifi(enable) {
        Quickshell.execDetached(["nmcli", "radio", "wifi", enable ? "on" : "off"]);
        root.wifiEnabled = enable;
        if (!enable) { root.networks = []; root.errorText = ""; }
    }

    function forgetWifi(ssid) {
        root.detailsVisible = false;
        runAction(["forget", ssid], {});
    }

    function openDetails(ssid) {
        root.selectedSsid = ssid;
        root.detailsVisible = true;
        detailsOverlay.load(ssid);
    }

    // Helper calls
    function runAction(args, env) {
        if (actionProc.running) return;
        actionProc.lastCmd = args[0];
        actionProc.environment = env;
        actionProc.command = ["python3", root.helper].concat(args);
        actionProc.running = true;
    }

    property bool refreshPending: false
    property bool pendingRescan: false

    function refresh(rescanToo) {
        if (stateProc.running) {
            root.refreshPending = true;
            root.pendingRescan = root.pendingRescan || rescanToo;
            return;
        }
        if (rescanToo) root.isScanning = true;
        stateProc.command = ["python3", root.helper, "state", rescanToo ? "rescan" : ""];
        stateProc.running = true;
    }

    Connections {
        target: AppState
        function onWifiOpenChanged() {
            if (AppState.wifiOpen) {
                root.isReady = true;
                root.activeIndex = 0;
                root.errorText = "";
                root.refresh(false);
                rescanSoon.restart();
            } else {
                root.isReady = false;
                root.detailsVisible = false;
            }
        }
    }

    Timer {
        id: rescanSoon
        interval: 250
        onTriggered: root.refresh(true)
    }

    // Monitor
    Process {
        id: nmMonitorProc
        command: ["nmcli", "monitor"]
        running: root.isReady
        stdout: SplitParser {
            onRead: data => monitorDebounce.restart()
        }
    }

    Timer {
        id: monitorDebounce
        interval: 350
        onTriggered: if (root.isReady) root.refresh(false)
    }

    // State
    Process {
        id: stateProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var st = JSON.parse(text);
                    root.wifiEnabled = st.enabled;
                    root.networks = st.networks || [];
                } catch (e) {}
            }
        }
        onExited: {
            root.isScanning = false;
            if (root.refreshPending) {
                var r = root.pendingRescan;
                root.refreshPending = false;
                root.pendingRescan = false;
                root.refresh(r);
            }
        }
    }

    // Action
    Process {
        id: actionProc
        property string lastCmd: ""
        stdout: StdioCollector {
            onStreamFinished: {
                var res = null;
                try { res = JSON.parse(text); } catch (e) {}
                var wasConnect = actionProc.lastCmd === "connect";
                root.isConnecting = false;
                if (res && !res.ok && wasConnect) {
                    if (res.error === "password") {
                        root.askPassword(root.selectedSsid, root.selectedSecurity || "WPA2", res.message);
                    } else {
                        root.showError(res.message || "Could not connect.");
                    }
                } else if (res && !res.ok) {
                    root.showError(res.message || "Something went wrong.");
                }
                root.refresh(false);
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: AppState.wifiOpen
        onActivated: {
            if (root.passwordSheetVisible) {
                root.passwordSheetVisible = false;
            } else if (root.forgetDialogVisible) {
                root.forgetDialogVisible = false;
            } else if (root.detailsVisible) {
                root.detailsVisible = false;
            } else {
                root.closeApplet();
            }
        }
    }

    PanelWindow {
        id: window
        focusable: AppState.wifiOpen
        visible: AppState.wifiOpen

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
            active: root.isReady && AppState.wifiOpen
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
            height: root.detailsVisible ? 486 : Math.round(Math.min(486, Math.max(300, titlebar.height + contentCol.implicitHeight + 34)))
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
                        if (root.passwordSheetVisible) {
                            passwordDialogOverlay.passField.text = "";
                            root.passwordSheetVisible = false;
                        } else if (root.forgetDialogVisible) {
                            root.forgetDialogVisible = false;
                        } else if (root.detailsVisible) {
                            root.detailsVisible = false;
                        } else {
                            root.closeApplet();
                        }
                        event.accepted = true;
                        return;
                    }

                    if (root.passwordSheetVisible || root.forgetDialogVisible || root.detailsVisible) {
                        return;
                    }

                    if (event.key === Qt.Key_Up) {
                        root.activeIndex = (root.activeIndex - 1 + root.totalSelectable) % root.totalSelectable;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down) {
                        root.activeIndex = (root.activeIndex + 1) % root.totalSelectable;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.triggerActiveWifi();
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
                    icon: "󰖩"
                    accent: Theme.peach
                    title: "Wi-Fi"
                    subtitle: {
                        if (!root.wifiEnabled) return "Turned off";
                        var a = root.activeNetwork;
                        return a ? "Connected to " + a.ssid : "Not connected";
                    }
                    onCloseRequested: root.closeApplet()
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

                    // Toggles
                    ToggleRow {
                        panel: root
                    }

                    // Error
                    ErrorBanner {
                        panel: root
                    }

                    // Empty
                    EmptyState {
                        panel: root
                    }

                    // List
                    NetworkList {
                        id: listScroll
                        panel: root
                    }
                }

                // Password
                PasswordDialog {
                    id: passwordDialogOverlay
                    panel: root
                }

                // Forget
                ForgetDialog {
                    id: forgetDialogOverlay
                    panel: root
                }

                // Details
                NetworkDetails {
                    id: detailsOverlay
                    panel: root
                }

                // Connecting
                ConnectingOverlay {
                    panel: root
                }
            }
        }
    }
}

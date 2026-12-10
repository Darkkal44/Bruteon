// Imports
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../components"
import "../services"

// Root
ShellRoot {
    id: root

    // State
    property bool isReady: false
    property int activeIndex: 0
    property var mruList: []

    // MRU
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            if (AppState.switcherOpen) return;
            var cur = Hyprland.activeToplevel;
            if (!cur || !cur.address) return;

            var addr = cur.address.toString();
            var list = root.mruList.filter(function(a) { return a !== addr; });
            list.unshift(addr);
            root.mruList = list;
        }
    }

    // Windows
    readonly property var rawToplevels: Hyprland.toplevels.values || []
    readonly property var windowList: {
        var valid = [];
        for (var i = 0; i < rawToplevels.length; i++) {
            var tl = rawToplevels[i];
            if (tl && tl.title !== "" && tl.address) {
                valid.push(tl);
            }
        }
        valid.sort(function(a, b) {
            var addrA = a.address.toString();
            var addrB = b.address.toString();
            var idxA = root.mruList.indexOf(addrA);
            var idxB = root.mruList.indexOf(addrB);
            if (idxA === -1) idxA = 999;
            if (idxB === -1) idxB = 999;
            return idxA - idxB;
        });
        return valid;
    }

    // Helpers
    function getAppId(tl) {
        if (!tl) return "";
        if (tl.wayland && tl.wayland.appId) return tl.wayland.appId;
        if (tl.lastIpcObject && tl.lastIpcObject.class) return tl.lastIpcObject.class;
        return "";
    }

    function getAppName(tl) {
        var id = getAppId(tl);
        if (!id) return "Application";
        return AppState.appName(id);
    }

    function getWorkspaceId(tl) {
        if (!tl) return "1";
        if (tl.workspace && tl.workspace.id !== undefined) return tl.workspace.id.toString();
        if (tl.lastIpcObject && tl.lastIpcObject.workspace) return tl.lastIpcObject.workspace.id.toString();
        return "1";
    }

    function resolveIcon(tl) {
        var id = getAppId(tl);
        if (!id) return "";
        return AppState.appIcon(id) || "";
    }

    // Actions
    // Pointer
    property bool mouseLive: false
    property point lastPointer: Qt.point(-1, -1)

    function pointerMoved(p) {
        var seen = lastPointer.x >= 0;
        var moved = seen && (Math.abs(p.x - lastPointer.x) > 2 || Math.abs(p.y - lastPointer.y) > 2);
        if (!seen || moved) lastPointer = p;
        if (moved) mouseLive = true;
        return moved || mouseLive;
    }

    function cycleNext() {
        root.mouseLive = false;
        if (root.windowList.length > 0) {
            root.activeIndex = (root.activeIndex + 1) % root.windowList.length;
        }
    }

    function cyclePrev() {
        root.mouseLive = false;
        if (root.windowList.length > 0) {
            root.activeIndex = (root.activeIndex - 1 + root.windowList.length) % root.windowList.length;
        }
    }

    function activateWindow(tl) {
        if (!tl) {
            root.closeSwitcher();
            return;
        }

        if (tl.address) {
            var rawAddr = tl.address.toString();
            var updated = root.mruList.filter(function(a) { return a !== rawAddr; });
            updated.unshift(rawAddr);
            root.mruList = updated;
        }

        var wsId = root.getWorkspaceId(tl);
        var addr = tl.address ? (("" + tl.address).startsWith("0x") ? ("" + tl.address) : ("0x" + tl.address)) : "";

        root.closeSwitcher();

        focusTimer.targetWs = wsId;
        focusTimer.targetAddr = addr;
        focusTimer.restart();
    }

    function activateCurrent() {
        if (root.windowList.length > 0 && root.activeIndex >= 0 && root.activeIndex < root.windowList.length) {
            root.activateWindow(root.windowList[root.activeIndex]);
        } else {
            root.closeSwitcher();
        }
    }

    // Focus timer
    Timer {
        id: focusTimer
        interval: 20
        repeat: false
        property string targetWs: ""
        property string targetAddr: ""

        onTriggered: {
            var cmds = [];
            if (targetWs && targetWs !== "" && targetWs !== "0") {
                cmds.push("hl.dsp.focus({ workspace = " + targetWs + " })");
            }
            if (targetAddr && targetAddr !== "") {
                cmds.push("hl.dsp.focus({ window = \"address:" + targetAddr + "\" })");
                cmds.push("hl.dsp.window.alter_zorder({ mode = \"top\", window = \"address:" + targetAddr + "\" })");
            }
            for (var i = 0; i < cmds.length; i++) {
                Hyprland.dispatch(cmds[i]);
            }
        }
    }

    function closeWindow(tl) {
        if (!tl) return;
        var addr = "";
        if (tl.address) {
            addr = ("" + tl.address).startsWith("0x") ? ("" + tl.address) : ("0x" + tl.address);
        } else if (tl.lastIpcObject && tl.lastIpcObject.address) {
            addr = ("" + tl.lastIpcObject.address).startsWith("0x") ? ("" + tl.lastIpcObject.address) : ("0x" + tl.lastIpcObject.address);
        }

        if (addr !== "") {
            Hyprland.dispatch("hl.dsp.window.close({ window = \"address:" + addr + "\" })");
        } else if (typeof tl.close === "function") {
            tl.close();
        }

        if (root.activeIndex >= root.windowList.length - 1) {
            root.activeIndex = Math.max(0, root.windowList.length - 2);
        }
    }

    function closeSwitcher() {
        AppState.switcherOpen = false;
    }

    // Adapter
    Connections {
        target: AppState
        function onSwitcherOpenChanged() {
            if (AppState.switcherOpen) {
                root.isReady = true;
                root.mouseLive = false;
                root.lastPointer = Qt.point(-1, -1);
                root.activeIndex = root.windowList.length > 1 ? 1 : 0;
                Qt.callLater(function() {
                    mainCard.forceActiveFocus();
                });
            } else {
                root.isReady = false;
            }

        }
    }

    // Shortcuts
    Shortcut {
        sequence: "Escape"
        enabled: AppState.switcherOpen
        onActivated: root.closeSwitcher()
    }

    // Window
    PanelWindow {
        id: window
        focusable: AppState.switcherOpen
        visible: AppState.switcherOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore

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

        // Grab
        HyprlandFocusGrab {
            id: grab
            windows: AppState.barWindow ? [ window, AppState.barWindow ] : [ window ]
            active: root.isReady && AppState.switcherOpen
            onCleared: {
                if (root.isReady) root.closeSwitcher();
            }
        }

        // Backdrop
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeSwitcher()

            Rectangle {
                anchors.fill: parent
                color: "#000000"
                opacity: root.isReady ? 0.45 : 0.0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic }
                }
            }
        }

        // Modal
        Item {
            id: cardWrapper
            anchors.centerIn: parent

            property int winCount: Math.max(1, root.windowList.length)
            property int cols: winCount <= 5 ? winCount : Math.min(5, Math.ceil(winCount / 2))
            property int rows: Math.ceil(winCount / cols)

            property real cardW: {
                var maxW = Math.min(parent.width - 64, 1140);
                return Math.max(170, Math.min(215, (maxW - (cols - 1) * 10 - 36) / cols));
            }
            property real cardH: Math.round(cardW * 0.62) + 54

            width: cols * cardW + (cols - 1) * Theme.spSm + 2 * Theme.spLg
            height: titlebar.height + rows * cardH + (rows - 1) * Theme.spSm + 2 * Theme.spLg

            scale: root.isReady ? 1.0 : 0.92
            opacity: root.isReady ? 1.0 : 0.0

            Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
            Behavior on opacity { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutCubic } }

            // Shadow
            KeycapShadow {
                target: mainCard
                offset: 5
                radius: Theme.rCard
                z: -1
            }

            // Body
            Rectangle {
                id: mainCard
                anchors.fill: parent
                radius: Theme.rCard
                color: Theme.panel
                border.color: Theme.lineOuter
                border.width: 2.0
                clip: false
                focus: true

                // Navigation
                Keys.onPressed: (event) => {
                    root.mouseLive = false;
                    if (event.key === Qt.Key_Escape) {
                        root.closeSwitcher();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right) {
                        if (event.modifiers & Qt.ShiftModifier) {
                            root.cyclePrev();
                        } else {
                            root.cycleNext();
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left) {
                        root.cyclePrev();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down) {
                        if (root.activeIndex + cardWrapper.cols < root.windowList.length) {
                            root.activeIndex += cardWrapper.cols;
                        } else {
                            root.cycleNext();
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up) {
                        if (root.activeIndex - cardWrapper.cols >= 0) {
                            root.activeIndex -= cardWrapper.cols;
                        } else {
                            root.cyclePrev();
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        root.activateCurrent();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_W || event.key === Qt.Key_Q || event.key === Qt.Key_Delete) {
                        if (root.windowList.length > 0 && root.activeIndex >= 0 && root.activeIndex < root.windowList.length) {
                            root.closeWindow(root.windowList[root.activeIndex]);
                        }
                        event.accepted = true;
                    }
                }

                Keys.onReleased: (event) => {
                    if (event.key === Qt.Key_Alt || event.key === Qt.Key_Meta || event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R) {
                        root.activateCurrent();
                        event.accepted = true;
                    }
                }

                // Events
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
                    icon: "󱂬"
                    accent: Theme.peach
                    title: "Windows"
                    subtitle: root.windowList.length === 1 ? "1 open" : root.windowList.length + " open"
                    onCloseRequested: root.closeSwitcher()
                }

                // Content
                Grid {
                    id: windowGrid
                    anchors.top: titlebar.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: Theme.spLg
                    columns: cardWrapper.cols
                    spacing: Theme.spSm
                    clip: false
                    visible: root.windowList.length > 0

                    Repeater {
                        model: root.windowList
                        delegate: Item {
                            id: winDelegate
                            width: cardWrapper.cardW
                            height: cardWrapper.cardH
                            z: winDelegate.isSelected ? 20 : 1

                            property var tl: modelData
                            property bool isSelected: (index === root.activeIndex)
                            property bool isHovered: (winMouse.containsMouse && root.mouseLive) || isSelected

                            scale: winDelegate.isSelected ? 1.03 : (winDelegate.isHovered ? 1.01 : 1.0)
                            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

                            // Shadow
                            Rectangle {
                                anchors.fill: winCard
                                anchors.topMargin: winDelegate.isSelected ? 4 : 2
                                anchors.leftMargin: winDelegate.isSelected ? 4 : 2
                                anchors.bottomMargin: winDelegate.isSelected ? -4 : -2
                                anchors.rightMargin: winDelegate.isSelected ? -4 : -2
                                radius: Theme.rCard
                                color: Theme.shadow
                                z: -1

                                Behavior on anchors.topMargin { NumberAnimation { duration: Theme.durInstant } }
                                Behavior on anchors.leftMargin { NumberAnimation { duration: Theme.durInstant } }
                                Behavior on anchors.bottomMargin { NumberAnimation { duration: Theme.durInstant } }
                                Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.durInstant } }
                            }

                            // Card
                            Rectangle {
                                id: winCard
                                anchors.fill: parent
                                anchors.margins: 2
                                radius: Theme.rCard
                                color: winDelegate.isSelected ? Theme.peach : (winDelegate.isHovered ? Theme.container : Theme.base)
                                border.color: Theme.line
                                border.width: 1.5

                                transform: Translate {
                                    x: winMouse.pressed ? 2 : (winDelegate.isSelected ? -2 : (winDelegate.isHovered ? -1 : 0))
                                    y: winMouse.pressed ? 2 : (winDelegate.isSelected ? -2 : (winDelegate.isHovered ? -1 : 0))
                                    Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                                    Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                                }

                                Behavior on color { ColorAnimation { duration: Theme.durFast } }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    spacing: Theme.spXs

                                    // Titlebar
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 20
                                        spacing: 6

                                        // Icon
                                        Rectangle {
                                            width: 18; height: 18
                                            radius: 4
                                            color: winDelegate.isSelected ? Theme.base : Theme.container
                                            border.color: Theme.line
                                            border.width: 1.0
                                            Layout.alignment: Qt.AlignVCenter

                                            IconImage {
                                                anchors.fill: parent
                                                anchors.margins: 2
                                                source: root.resolveIcon(tl)
                                                visible: source !== ""
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󱂬"
                                                font.family: Theme.font
                                                font.pixelSize: 9
                                                color: Theme.ink
                                                visible: root.resolveIcon(tl) === ""
                                            }
                                        }

                                        // Name
                                        Text {
                                            text: root.getAppName(tl)
                                            font.family: Theme.fontBold; font.weight: Font.Bold
                                            font.pixelSize: Theme.fsSmall
                                            color: Theme.textOn(winCard.color)
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }

                                        // Workspace
                                        Rectangle {
                                            id: fill11
                                            width: 18; height: 18
                                            radius: 4
                                            color: winDelegate.isSelected ? Theme.base : Theme.lavender
                                            border.color: Theme.line
                                            border.width: 1.0
                                            Layout.alignment: Qt.AlignVCenter

                                            Text {
                                                anchors.centerIn: parent
                                                text: root.getWorkspaceId(tl)
                                                font.family: Theme.fontBold; font.weight: Font.Bold
                                                font.pixelSize: Theme.fsCaption
                                                color: Theme.textOn(fill11.color)
                                            }
                                        }

                                        // Close
                                        Item {
                                            width: 18; height: 18
                                            Layout.alignment: Qt.AlignVCenter
                                            visible: winDelegate.isHovered

                                            Rectangle {
                                                id: fill12
                                                anchors.fill: parent
                                                radius: 4
                                                color: closeHoverArea.containsMouse ? Theme.rose : (winDelegate.isSelected ? Theme.base : Theme.container)
                                                border.color: Theme.line
                                                border.width: 1.0

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: ""
                                                    font.family: Theme.font
                                                    font.pixelSize: 9
                                                    color: Theme.textOn(fill12.color)
                                                    horizontalAlignment: Text.AlignHCenter
                                                    verticalAlignment: Text.AlignVCenter
                                                }

                                                MouseArea {
                                                    id: closeHoverArea
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.closeWindow(tl)
                                                }
                                            }
                                        }
                                    }

                                    // Preview
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: Theme.rChip
                                        color: winDelegate.isSelected ? Theme.base : Theme.container
                                        border.color: Theme.line
                                        border.width: 1.0
                                        clip: true

                                        ScreencopyView {
                                            anchors.fill: parent
                                            anchors.margins: Theme.spXs
                                            captureSource: (AppState.switcherOpen && tl && tl.wayland) ? tl.wayland : null
                                            live: AppState.switcherOpen && !!(tl && tl.wayland)
                                            visible: !!(tl && tl.wayland)
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰖲"
                                            font.family: Theme.font
                                            font.pixelSize: 28
                                            color: Theme.ink
                                            opacity: 0.3
                                            visible: !(tl && tl.wayland)
                                        }
                                    }

                                    // Title
                                    Text {
                                        Layout.fillWidth: true
                                        text: tl.title || "Window"
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fsCaption
                                        font.bold: winDelegate.isSelected
                                        color: Theme.textOn(winCard.color)
                                        opacity: winDelegate.isSelected ? 1.0 : 0.6
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: winMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    z: -1
                                    onClicked: root.activateWindow(tl)
                                    onPositionChanged: (mouse) => {
                                        if (root.pointerMoved(winMouse.mapToItem(null, mouse.x, mouse.y))) root.activeIndex = index;
                                    }
                                }
                            }
                        }
                    }
                }

                // Empty
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Theme.spSm
                    visible: root.windowList.length === 0

                    Text {
                        text: "󱂬"
                        font.family: Theme.font
                        font.pixelSize: 28
                        color: Theme.ink
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: "No active windows"
                        font.family: Theme.fontBold; font.weight: Font.Bold
                        font.pixelSize: Theme.fsTitle
                        color: Theme.ink
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }
    }
}

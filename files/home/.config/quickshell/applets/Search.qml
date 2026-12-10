import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../components"
import "../services"

ShellRoot {
    id: root

    property bool isReady: false
    property string query: ""
    property var launchStats: ({})
    property bool mathCopied: false


    // State
    Connections {
        target: AppState
        function onSearchOpenChanged() {
            root.isReady = AppState.searchOpen;
            root.mathCopied = false;
            if (AppState.searchOpen) {
                searchInput.text = "";
                root.query = "";
                appsListView.currentIndex = 0;
                appsListView.positionViewAtBeginning();
                searchInput.forceActiveFocus();
            }

        }
    }

    function closeApplet() {
        AppState.searchOpen = false;
    }

// History
    FileView {
        id: launchFile
        path: Quickshell.env("HOME") + "/.config/quickshell/data/launch_history.json"
        onAdapterUpdated: writeAdapter()

        onLoaded: {
            if (launchAdapter.launches) {
                root.launchStats = launchAdapter.launches;
            } else {
                root.launchStats = {};
            }
        }

        onLoadFailed: {
            launchAdapter.launches = {};
            root.launchStats = {};
        }

        JsonAdapter {
            id: launchAdapter
            property var launches: ({})
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: AppState.searchOpen
        onActivated: root.closeApplet()
    }

    function recordLaunchAndExecute(app) {
        if (!app) return;

        if (app.runInTerminal) {
            Quickshell.execDetached({ command: ["alacritty", "-e"].concat(Array.from(app.command)), workingDirectory: app.workingDirectory });
        } else {
            app.execute();
        }
        root.closeApplet();

        var stats = JSON.parse(JSON.stringify(root.launchStats || {}));
        var appId = app.id || app.name;

        if (!stats[appId]) {
            stats[appId] = { "count": 0, "lastUsed": 0 };
        }

        stats[appId].count = stats[appId].count + 1;
        stats[appId].lastUsed = Date.now();

        root.launchStats = stats;
        launchAdapter.launches = stats;
        launchFile.writeAdapter();
    }

    function fuzzyScore(query, str) {
        if (!str || !query) return -1;
        var q = query.toLowerCase();
        var s = str.toLowerCase();
        if (s === q) return 100;
        if (s.startsWith(q)) return 80;
        if (s.includes(q)) return 60;
        var qIdx = 0, score = 0, consecutive = 0;
        for (var i = 0; i < s.length && qIdx < q.length; i++) {
            if (s[i] === q[qIdx]) {
                qIdx++;
                consecutive++;
                score += 10 + (consecutive * 5);
            } else {
                consecutive = 0;
            }
        }
        return qIdx === q.length ? score : -1;
    }

    // Evaluator
    function evaluateMath(expr) {
        var q = expr.trim();
        if (!q || q.length < 2 || q.startsWith("?") || q.startsWith("g ")) return null;

        var sanitized = q
            .replace(/\^/g, '**')
            .replace(/\bsqrt\b/gi, 'Math.sqrt')
            .replace(/\bsin\b/gi, 'Math.sin')
            .replace(/\bcos\b/gi, 'Math.cos')
            .replace(/\btan\b/gi, 'Math.tan')
            .replace(/\babs\b/gi, 'Math.abs')
            .replace(/\bpi\b/gi, 'Math.PI')
            .replace(/\be\b/gi, 'Math.E')
            .replace(/\blog\b/gi, 'Math.log10')
            .replace(/\bln\b/gi, 'Math.log')
            .replace(/\bpow\b/gi, 'Math.pow');

        var rest = sanitized.replace(/Math\.(sqrt|sin|cos|tan|abs|PI|E|log10|log|pow)/g, "");
        if (!/^[\d+\-*/%().\s,]*$/.test(rest)) return null;
        if (!/[+\-*/%**]|Math\./.test(sanitized)) return null;

        try {
            var res = Function('"use strict"; return (' + sanitized + ')')();
            if (typeof res === "number" && !isNaN(res) && isFinite(res)) {
                return Number(res.toFixed(8)).toString();
            }
        } catch(e) {
            return null;
        }
        return null;
    }

    // Web
    function isWebQuery(expr) {
        var q = expr.trim();
        return q.startsWith("?") || q.startsWith("g ");
    }

    function getWebQuery(expr) {
        var q = expr.trim();
        if (q.startsWith("?")) return q.substring(1).trim();
        if (q.startsWith("g ")) return q.substring(2).trim();
        return q;
    }

    // Runner
    function isCommandQuery(expr) {
        var q = expr.trim();
        return q.startsWith("/");
    }

    function getCommandQuery(expr) {
        var q = expr.trim();
        if (q.startsWith("/")) return q.substring(1).trim();
        return q;
    }

    function executeCommand(cmd) {
        if (!cmd || cmd.trim() === "") return;
        Quickshell.execDetached(["sh", "-c", cmd]);
        root.closeApplet();
    }

    // Web
    function executeWebSearch(query) {
        if (!query || query.trim() === "") return;
        var url = "https://www.google.com/search?q=" + encodeURIComponent(query);
        var toplevels = Hyprland.toplevels.values || [];
        var firefoxTl = null;

        for (var i = 0; i < toplevels.length; i++) {
            var tl = toplevels[i];
            if (!tl) continue;
            var appId = (tl.wayland && tl.wayland.appId) ? tl.wayland.appId : (tl.lastIpcObject ? tl.lastIpcObject.class : "");
            if (appId.toLowerCase().includes("firefox")) {
                firefoxTl = tl;
                break;
            }
        }

        if (firefoxTl) {
            var wsId = (firefoxTl.workspace && firefoxTl.workspace.id !== undefined) ? firefoxTl.workspace.id : (firefoxTl.lastIpcObject ? firefoxTl.lastIpcObject.workspace.id : "");
            if (wsId && wsId !== "" && wsId !== "0") {
                Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })");
            }
            if (firefoxTl.address) {
                var addr = ("" + firefoxTl.address).startsWith("0x") ? ("" + firefoxTl.address) : ("0x" + firefoxTl.address);
                Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + addr + "\" })");
            }
        }

        Quickshell.execDetached(["firefox", url]);
        root.closeApplet();
    }

    // Feedback
    Timer {
        id: copyCloseTimer
        interval: 320
        repeat: false
        onTriggered: {
            root.mathCopied = false;
            root.closeApplet();
        }
    }

    function copyMath(val) {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "sh", val]);
        root.mathCopied = true;
        copyCloseTimer.restart();
    }

    // Execution
    function launchSelected() {
        if (appsListView.currentIndex >= 0 && appsListView.currentIndex < filteredModel.values.length) {
            var item = filteredModel.values[appsListView.currentIndex];
            if (!item) return;

            if (item.type === "calc") {
                root.copyMath(item.result);
            } else if (item.type === "web") {
                root.executeWebSearch(item.query);
            } else if (item.type === "cmd") {
                root.executeCommand(item.command);
            } else {
                recordLaunchAndExecute(item);
            }
        }
    }

    function resolveAppIcon(iconName) {
        var name = iconName || "";
        if (name !== "") {
            var path = Quickshell.iconPath(name, true);
            if (path && path !== "") {
                return path;
            }
        }
        return "";
    }

    PanelWindow {
        id: window
        focusable: AppState.searchOpen
        visible: AppState.searchOpen

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: AppState.searchOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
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

        HyprlandFocusGrab {
            id: grab
            windows: AppState.barWindow ? [ window, AppState.barWindow ] : [ window ]
            active: root.isReady && AppState.searchOpen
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
            id: modalWrapper
            anchors.centerIn: parent
            width: 440
            height: 476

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
                border.color: Theme.lineOuter
                border.width: 2.0
                color: Theme.panel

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
                    icon: "󰀻"
                    accent: Theme.mint
                    title: "Apps"
                    subtitle: root.query !== "" ? filteredModel.values.length + " results" : filteredModel.values.length + " installed"
                    onCloseRequested: root.closeApplet()
                }

                // Content
                Rectangle {
                    id: contentCard
                    anchors.top: titlebar.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    color: "transparent"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.spLg
                        spacing: Theme.spMd

                        Item {
                            id: searchContainer
                            Layout.fillWidth: true
                            Layout.preferredHeight: 42

                            KeycapShadow {
                                offset: 2
                                radius: Theme.rCard
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.rCard
                                color: Theme.base
                                border.color: Theme.line
                                border.width: searchInput.activeFocus ? 2.0 : 1.5

                                Behavior on border.width { NumberAnimation { duration: Theme.durInstant } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.spMd
                                    anchors.rightMargin: Theme.spMd
                                    spacing: Theme.spSm

                                    Text {
                                        text: "󰍉"
                                        font.family: Theme.font
                                        font.pixelSize: 15
                                        color: Theme.ink
                                    }

                                    // Input
                                    TextField {
                                        id: searchInput
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        padding: 0
                                        verticalAlignment: TextInput.AlignVCenter
                                        placeholderText: "Type to search..."
                                        placeholderTextColor: Theme.withAlpha(Theme.ink, 0.45)
                                        color: Theme.ink
                                        font.family: Theme.fontBold; font.weight: Font.Bold
                                        font.pixelSize: Theme.fsTitle
                                        background: null
                                        selectByMouse: true

                                        onTextChanged: {
                                            root.query = text;
                                            appsListView.currentIndex = filteredModel.values.length > 0 ? 0 : -1;
                                        }

                                        Keys.onPressed: (event) => {
                                            if (event.key === Qt.Key_Escape) {
                                                root.closeApplet();
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Up) {
                                                appsListView.currentIndex = (appsListView.currentIndex - 1 + appsListView.count) % appsListView.count;
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Down) {
                                                appsListView.currentIndex = (appsListView.currentIndex + 1) % appsListView.count;
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                                root.launchSelected();
                                                event.accepted = true;
                                            }
                                        }
                                    }

                                    KeycapButton {
                                        width: 20
                                        height: 20
                                        Layout.preferredWidth: 20
                                        Layout.preferredHeight: 20
                                        Layout.alignment: Qt.AlignVCenter
                                        radius: 4
                                        shadowOffset: 1.5
                                        icon: ""
                                        iconSize: 9
                                        color: Theme.rose
                                        visible: searchInput.text.length > 0
                                        onClicked: {
                                            searchInput.text = "";
                                            root.query = "";
                                            searchInput.forceActiveFocus();
                                        }
                                    }
                                }
                            }
                        }

                        // List
                        ListView {
                            id: appsListView
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Theme.spXs
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            currentIndex: 0
                            visible: filteredModel.values.length > 0

                            model: ScriptModel {
                                id: filteredModel
                                values: {
                                    const q = root.query.trim();
                                    var results = [];

                                    if (root.isCommandQuery(q)) {
                                        var cmdQ = root.getCommandQuery(q);
                                        results.push({
                                            type: "cmd",
                                            command: cmdQ,
                                            name: cmdQ.length > 0 ? ('Run: "' + cmdQ + '"') : "Type a command to execute...",
                                            genericName: cmdQ.length > 0 ? "Execute background command" : "Command Runner"
                                        });
                                        return results;
                                    }

                                    if (root.isWebQuery(q)) {
                                        var webQ = root.getWebQuery(q);
                                        results.push({
                                            type: "web",
                                            query: webQ,
                                            name: webQ.length > 0 ? ('Search: "' + webQ + '"') : "Type to search on Google...",
                                            genericName: webQ.length > 0 ? "Open in default browser" : "Google Web Search"
                                        });
                                        return results;
                                    }

                                    var mathRes = root.evaluateMath(q);
                                    if (mathRes !== null) {
                                        results.push({
                                            type: "calc",
                                            result: mathRes,
                                            name: "= " + mathRes,
                                            genericName: q + " (Enter to copy)"
                                        });
                                    }

                                    const allEntries = [...DesktopEntries.applications.values];

                                    if (q === "") {
                                        var sorted = allEntries.sort((a, b) => {
                                            const idA = a.id || a.name || "";
                                            const idB = b.id || b.name || "";
                                            const statsA = (root.launchStats && idA && root.launchStats[idA]) ? root.launchStats[idA] : { count: 0, lastUsed: 0 };
                                            const statsB = (root.launchStats && idB && root.launchStats[idB]) ? root.launchStats[idB] : { count: 0, lastUsed: 0 };
                                            if ((statsA.count || 0) !== (statsB.count || 0)) return (statsB.count || 0) - (statsA.count || 0);
                                            return (a.name || "").toLowerCase().localeCompare((b.name || "").toLowerCase());
                                        });
                                        return results.concat(sorted);
                                    }

                                    var matched = allEntries
                                        .map(app => {
                                            var score = Math.max(
                                                root.fuzzyScore(q, app.name),
                                                root.fuzzyScore(q, app.genericName),
                                                root.fuzzyScore(q, app.id)
                                            );
                                            return { app: app, score: score };
                                        })
                                        .filter(item => item.score > 0)
                                        .sort((a, b) => b.score - a.score)
                                        .map(item => item.app);

                                    return results.concat(matched);
                                }
                            }

                            // Delegate
                            delegate: Item {
                                id: appWrapper
                                width: appsListView.width
                                height: 52

                                readonly property string kind: (modelData && modelData.type) ? modelData.type : ""
                                property bool isFocused: (index === appsListView.currentIndex)
                                property bool isHovered: itemMouse.containsMouse || isFocused

                                // Shadow
                                KeycapShadow {
                                    target: cardPlate
                                    offset: 2
                                    radius: Theme.rCard
                                    z: -1
                                }

                                // Card
                                Rectangle {
                                    id: cardPlate
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: Theme.rCard
                                    color: (appWrapper.kind === "calc" && root.mathCopied)
                                           ? Theme.mint
                                           : (appWrapper.isFocused
                                              ? (appWrapper.kind === "calc" ? Theme.mint : (appWrapper.kind === "web" ? Theme.lavender : (appWrapper.kind === "cmd" ? Theme.rose : Theme.peach)))
                                              : (appWrapper.isHovered ? Theme.container : Theme.base))
                                    border.color: Theme.line
                                    border.width: 1.5
                                    antialiasing: true

                                    transform: Translate {
                                        x: itemMouse.pressed ? 2 : (appWrapper.isHovered ? -1 : 0)
                                        y: itemMouse.pressed ? 2 : (appWrapper.isHovered ? -1 : 0)
                                        Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                                        Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                                    }

                                    Behavior on color { ColorAnimation { duration: Theme.durInstant } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spMd
                                        anchors.rightMargin: Theme.spMd
                                        spacing: Theme.spSm

                                        // Icon
                                        Rectangle {
                                            id: iconBox
                                            width: 30
                                            height: 30
                                            radius: Theme.rChip
                                            color: appWrapper.isFocused ? Theme.base : Theme.container
                                            border.color: Theme.line
                                            border.width: 1.2
                                            antialiasing: true

                                            IconImage {
                                                anchors.centerIn: parent
                                                width: 18
                                                height: 18
                                                source: (modelData.icon && appWrapper.kind !== "calc" && appWrapper.kind !== "web" && appWrapper.kind !== "cmd") ? resolveAppIcon(modelData.icon) : ""
                                                visible: source !== ""
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: appWrapper.kind === "calc" ? "󰃬" : (appWrapper.kind === "web" ? "󰖟" : (appWrapper.kind === "cmd" ? "󰆍" : ""))
                                                font.family: Theme.font
                                                font.pixelSize: (appWrapper.kind === "calc" || appWrapper.kind === "cmd") ? 15 : 13
                                                color: Theme.ink
                                                visible: !modelData.icon || resolveAppIcon(modelData.icon) === "" || appWrapper.kind === "calc" || appWrapper.kind === "web" || appWrapper.kind === "cmd"
                                            }
                                        }

                                        // Info
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                text: (appWrapper.kind === "calc" && root.mathCopied) ? "󰄬 " + modelData.result : modelData.name
                                                font.family: Theme.fontBold; font.weight: Font.Bold
                                                font.pixelSize: 11
                                                color: Theme.textOn(cardPlate.color)
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: (appWrapper.kind === "calc" && root.mathCopied) ? "Copied to clipboard!" : (modelData.genericName || modelData.comment || "Application")
                                                font.family: Theme.font
                                                font.pixelSize: Theme.fsCaption
                                                color: Theme.textOn(cardPlate.color)
                                                opacity: (appWrapper.kind === "calc" && root.mathCopied) ? 1.0 : 0.65
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: itemMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        z: -1
                                        onClicked: {
                                            if (modelData.type === "calc") {
                                                root.copyMath(modelData.result);
                                            } else if (modelData.type === "web") {
                                                root.executeWebSearch(modelData.query);
                                            } else if (modelData.type === "cmd") {
                                                root.executeCommand(modelData.command);
                                            } else {
                                                recordLaunchAndExecute(modelData);
                                            }
                                        }
                                        onPositionChanged: {
                                            appsListView.currentIndex = index;
                                        }
                                    }
                                }
                            }
                        }

                        // Empty
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: filteredModel.values.length === 0

                            EmptyHint {
                                anchors.centerIn: parent
                                accent: Theme.rose
                                icon: "󰍉"
                                title: root.query !== "" ? "No apps match \u201c" + root.query + "\u201d" : "No apps found"
                                body: root.query !== "" ? "Try a shorter name, or look it up on the web." : "Installed apps will show up here."
                                actionText: root.query !== "" ? "Search the web" : ""
                                actionIcon: "󰖟"
                                onAction: {
                                    Qt.openUrlExternally("https://duckduckgo.com/?q=" + encodeURIComponent(root.query));
                                    root.closeApplet();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

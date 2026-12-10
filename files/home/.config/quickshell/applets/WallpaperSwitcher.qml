import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Qt5Compat.GraphicalEffects
import "../components"
import "../services"

ShellRoot {
    id: root

    property var wallpapers: []
    property var allWallpapers: []
    property string searchQuery: ""

    property int originalCount: 0
    property bool isInitializing: true
    property int pendingIndex: -1
    property bool isTeleporting: false

    property bool wallpapersLoaded: false
    property bool thumbsReady: false
    readonly property string thumbDir: Quickshell.env("HOME") + "/.cache/quickshell_wallpapers/"

    function thumbPath(path) {
        return "file://" + thumbDir + path.substring(path.lastIndexOf("/") + 1) + ".jpg";
    }
    property bool currentWallLoaded: false
    property string pendingCurrentPath: ""
    property bool isOpened: false

    // State
    Connections {
        target: AppState
        function onWallpaperOpenChanged() {
            root.isOpened = AppState.wallpaperOpen;
            if (AppState.wallpaperOpen) {
                entryAnimation.start();
                scanProc.running = true;
                thumbProc.running = true;
                currentWallProc.running = true;
                grid.forceActiveFocus();
            }

        }
    }

    function closeApplet() {
        AppState.wallpaperOpen = false;
    }

    function getFilename(path) {
        if (!path) return "";
        var parts = path.split("/");
        return parts[parts.length - 1];
    }


    function getContrastColor(colorStr) {
        if (!colorStr) return Theme.onAccent;
        var color = Qt.color(colorStr);
        var luminance = 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b;
        return (luminance > 0.5) ? Theme.onAccent : "#ffffff";
    }

    function filterWallpapers() {
        var query = root.searchQuery.trim().toLowerCase();
        var list = [];
        if (query === "") {
            list = root.allWallpapers;
        } else {
            list = root.allWallpapers.filter(function(path) {
                return getFilename(path).toLowerCase().indexOf(query) !== -1;
            });
        }

        root.originalCount = list.length;

        if (list.length > 0) {
            grid.highlightMoveDuration = 0;
            if (query === "") {
                root.wallpapers = list.concat(list).concat(list);
                jumpTo(root.originalCount);
            } else {
                root.wallpapers = list;
                jumpTo(0);
            }
        } else {
            root.wallpapers = [];
        }
    }

    function jumpTo(i) {
        grid.highlightMoveDuration = 0;
        grid.currentIndex = i;
        grid.positionViewAtIndex(i, ListView.Center);
        settleTimer.restart();
    }

    Timer {
        id: settleTimer
        interval: 150
        onTriggered: grid.highlightMoveDuration = 150
    }

    function checkInitializationCompleted() {
        if (wallpapersLoaded && currentWallLoaded) {
            var currentPath = pendingCurrentPath;
            if (currentPath) {
                var idx = root.allWallpapers.indexOf(currentPath);
                if (idx >= 0) jumpTo(root.originalCount + idx);
            } else {
                jumpTo(root.originalCount);
            }
            root.isInitializing = false;
        }
    }

Process {
        id: setWallpaperProc
        command: []
        running: false

        function applyWallpaper(path, colorIndex) {
            setWallpaperProc.running = false;
            var idx = (colorIndex !== undefined) ? colorIndex.toString() : "0";
            setWallpaperProc.command = ["setsid", Quickshell.env("HOME") + "/.config/quickshell/scripts/apply_wallpaper.sh", path, idx];
            setWallpaperProc.running = true;
        }
    }

    // Palette
    Process {
        id: getPaletteProc
        command: []
        running: false

        property var targetDelegate: null

        function fetchColors(path, delegateItem) {
            getPaletteProc.running = false;
            getPaletteProc.targetDelegate = delegateItem;
            getPaletteProc.command = [
                "sh", "-c",
                "for i in 0 1 2 3; do c=$(matugen image \"$1\" -j hex --dry-run --source-color-index $i </dev/null 2>/dev/null | jq -r '.colors.source_color.default.color // empty'); echo \"$c\"; done",
                "sh", path
            ];
            getPaletteProc.running = true;
        }

        stdout: StdioCollector {
            onStreamFinished: {
                var colorsList = this.text.trim().split("\n");
                var parsedList = [];
                for (var i = 0; i < 4; i++) {
                    var col = (colorsList[i] && colorsList[i].match(/^#[0-9a-fA-F]{6}$/)) ? colorsList[i] : "";
                    parsedList.push(col);
                }
                if (getPaletteProc.targetDelegate) {
                    getPaletteProc.targetDelegate.optionColors = parsedList;
                }
            }
        }
    }

    // Thumbnails
    Process {
        id: thumbProc
        command: ["sh", "-c", "d=\"$HOME/.cache/quickshell_wallpapers\"; mkdir -p \"$d\"; find \"$HOME/Pictures/Wallpapers\" -maxdepth 1 -type f | while read -r f; do t=\"$d/$(basename \"$f\").jpg\"; [ \"$t\" -nt \"$f\" ] || { printf '%s\\0' \"$f\"; : > \"$d/.new\"; }; done | xargs -0 -r -P 4 -I{} sh -c 'magick \"$1[0]\" -thumbnail 320x220^ -gravity center -extent 320x220 -quality 88 \"$2/$(basename \"$1\").jpg\"' _ {} \"$d\"; [ -e \"$d/.new\" ] && { rm -f \"$d/.new\"; echo new; }; true"]
        running: true
        stdout: StdioCollector {
            id: thumbOut
        }
        onExited: {
            if (thumbOut.text.indexOf("new") >= 0 && root.thumbsReady) {
                root.thumbsReady = false;
                Qt.callLater(() => root.thumbsReady = true);
            } else {
                root.thumbsReady = true;
            }
        }
    }

    Process {
        id: scanProc
        command: ["sh", "-c", "mkdir -p $HOME/.cache/quickshell_wallpapers && find $HOME/Pictures/Wallpapers -maxdepth 1 -type f"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.split("\n");
                var list = [];
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim();
                    if (line.match(/\.(png|jpg|jpeg|webp)$/i)) {
                        list.push(line);
                    }
                }
                root.allWallpapers = list;
                root.filterWallpapers();
                root.wallpapersLoaded = true;
                root.checkInitializationCompleted();
            }
        }
    }

    Process {
        id: currentWallProc
        command: ["awww", "query"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var output = this.text.trim();
                var match = output.match(/\/home\/[^\s]*/);
                root.pendingCurrentPath = match ? match[0] : "";
                root.currentWallLoaded = true;
                root.checkInitializationCompleted();
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: AppState.wallpaperOpen
        onActivated: root.closeApplet()
    }

    PanelWindow {
        id: window
        focusable: AppState.wallpaperOpen
        visible: AppState.wallpaperOpen

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: AppState.wallpaperOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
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
            active: root.isOpened && AppState.wallpaperOpen
            onCleared: {
                if (root.isOpened) root.closeApplet();
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeApplet()

            Rectangle {
                anchors.fill: parent
                color: Theme.withAlpha("#000000", 0.45)
                opacity: root.isOpened ? 1.0 : 0.0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic }
                }
            }
        }

        // Modal
        Item {
            id: modalWrapper
            anchors.centerIn: parent
            width: 800
            height: 250

            opacity: 0.0
            scale: 0.92

            ParallelAnimation {
                id: entryAnimation
                NumberAnimation {
                    target: modalWrapper
                    property: "opacity"
                    to: 1.0
                    duration: Theme.durMed
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: modalWrapper
                    property: "scale"
                    to: 1.0
                    duration: Theme.durMed
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.15
                }
            }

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
                clip: true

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
                    icon: "󰸉"
                    accent: Theme.peach
                    title: "Wallpaper"
                    subtitle: root.searchQuery === "" ? root.originalCount + " images · colors follow your pick" : "Search: " + root.searchQuery
                    onCloseRequested: root.closeApplet()
                }

                Rectangle {
                    id: contentCard
                    anchors.top: titlebar.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    color: "transparent"

                    // List
                    Item {
                        id: listContainer
                        anchors.top: parent.top
                        anchors.bottom: bottomPill.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: Theme.spSm
                        anchors.bottomMargin: Theme.spSm
                        anchors.leftMargin: Theme.spMd
                        anchors.rightMargin: Theme.spMd
                        clip: true

                        Text {
                            anchors.centerIn: parent
                            visible: root.wallpapers.length === 0 && root.isOpened
                            text: "No wallpapers found"
                            font.family: Theme.fontMedium; font.weight: Font.Medium
                            font.pixelSize: Theme.fsTitle
                            color: Theme.ink
                        }

                        ListView {
                            id: grid
                            anchors.fill: parent
                            clip: true
                            orientation: ListView.Horizontal
                            spacing: 0
                            cacheBuffer: 280
                            reuseItems: true
                            model: root.wallpapers

                            focus: true
                            Component.onCompleted: grid.forceActiveFocus()

                            highlightRangeMode: ListView.StrictlyEnforceRange
                            preferredHighlightBegin: (width * 2) / 5
                            preferredHighlightEnd: (width * 3) / 5
                            highlightMoveDuration: 150

                            Keys.onPressed: (event) => {
                                if (event.key === Qt.Key_Escape) {
                                    root.closeApplet();
                                }
                                else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                                    event.accepted = true;
                                }
                                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    if (grid.model && grid.model.length > 0 && grid.currentIndex >= 0) {
                                        var path = grid.model[grid.currentIndex];
                                        setWallpaperProc.applyWallpaper(path, 0);
                                        event.accepted = true;
                                    }
                                }
                                else if (event.key === Qt.Key_Right) {
                                    if (root.searchQuery === "" && grid.currentIndex === grid.count - 1) {
                                        grid.highlightMoveDuration = 0;
                                        grid.currentIndex = root.originalCount;
                                        restoreTimer.start();
                                        event.accepted = true;
                                    }
                                }
                                else if (event.key === Qt.Key_Left) {
                                    if (root.searchQuery === "" && grid.currentIndex === 0) {
                                        grid.highlightMoveDuration = 0;
                                        grid.currentIndex = root.originalCount * 2 - 1;
                                        restoreTimer.start();
                                        event.accepted = true;
                                    }
                                }
                                else if (event.key === Qt.Key_Backspace) {
                                    if (root.searchQuery.length > 0) {
                                        root.searchQuery = root.searchQuery.substring(0, root.searchQuery.length - 1);
                                        root.filterWallpapers();
                                        event.accepted = true;
                                    }
                                }
                                else if (event.text !== "" && event.key !== Qt.Key_Tab) {
                                    root.searchQuery += event.text;
                                    root.filterWallpapers();
                                    event.accepted = true;
                                }
                            }

                            onCurrentIndexChanged: {
                                if (root.isInitializing) return;

                                var idx = grid.currentIndex;
                                var count = root.originalCount;

                                if (grid.highlightMoveDuration === 0) {
                                    return;
                                }

                                if (root.searchQuery === "") {
                                    if (idx < count) {
                                        root.pendingIndex = idx + count;
                                        teleportTimer.start();
                                    }
                                    else if (idx >= count * 2) {
                                        root.pendingIndex = idx - count;
                                        teleportTimer.start();
                                    }
                                }
                            }

                            delegate: Item {
                                id: delegateRoot
                                width: grid.width / 5
                                height: grid.height
                                readonly property bool isCurrent: ListView.isCurrentItem
                                readonly property string wallpaperPath: modelData
                                property bool showOptions: false
                                property var optionColors: ["", "", "", ""]

                                onIsCurrentChanged: {
                                    if (!isCurrent) {
                                        showOptions = false;
                                    }
                                }

                                KeycapShadow {
                                    target: card
                                    offset: 3
                                    radius: card.radius
                                    z: card.z - 1
                                    opacity: delegateRoot.isCurrent ? 1.0 : (hoverArea.containsMouse ? 0.6 : 0.0)
                                    visible: opacity > 0.0
                                    Behavior on opacity {
                                        NumberAnimation { duration: Theme.durInstant; easing.type: Easing.OutCubic }
                                    }
                                }

                                Rectangle {
                                    id: card
                                    width: 140
                                    height: 95
                                    radius: 15
                                    color: "transparent"
                                    anchors.centerIn: parent

                                    property bool isPressed: hoverArea.pressed
                                    property bool isHovered: hoverArea.containsMouse || delegateRoot.isCurrent

                                    transform: Translate {
                                        x: card.isPressed ? 2 : (card.isHovered ? -2 : 0)
                                        y: card.isPressed ? 2 : (card.isHovered ? -2 : 0)

                                        Behavior on x { NumberAnimation { duration: Theme.durInstant; easing.type: Easing.OutCubic } }
                                        Behavior on y { NumberAnimation { duration: Theme.durInstant; easing.type: Easing.OutCubic } }
                                    }

                                    border.color: Theme.line
                                    border.width: delegateRoot.isCurrent ? 2.5 : 1.5

                                    Behavior on border.width { NumberAnimation { duration: Theme.durInstant; easing.type: Easing.OutCubic } }

                                    Image {
                                        id: imgSource
                                        anchors.fill: parent
                                        anchors.margins: card.border.width
                                        fillMode: Image.PreserveAspectCrop
                                        cache: true
                                        asynchronous: true
                                        sourceSize.width: 320
                                        sourceSize.height: 220
                                        source: modelData && root.thumbsReady ? root.thumbPath(modelData) : ""
                                        visible: Theme.software
                                    }

                                    Rectangle {
                                        id: imageMask
                                        anchors.fill: imgSource
                                        radius: Math.max(0, card.radius - card.border.width)
                                        visible: false
                                    }

                                    Rectangle {
                                        id: placeholderBg
                                        anchors.fill: imgSource
                                        radius: imageMask.radius
                                        color: Theme.surface_variant
                                        z: 0

                                        Behavior on color {
                                            enabled: !root.isTeleporting && grid.highlightMoveDuration > 0
                                            ColorAnimation { duration: Theme.durSlow }
                                        }
                                    }

                                    OpacityMask {
                                        anchors.fill: imgSource
                                        source: imgSource
                                        maskSource: imageMask
                                        visible: !Theme.software
                                        z: 1
                                    }

                                    Rectangle {
                                        id: optionsContainer
                                        anchors.fill: parent
                                        anchors.margins: card.border.width
                                        radius: Math.max(0, card.radius - card.border.width)
                                        color: Theme.container
                                        z: 3

                                        opacity: delegateRoot.showOptions ? 1.0 : 0.0
                                        scale: delegateRoot.showOptions ? 1.0 : 0.8
                                        visible: opacity > 0

                                        Behavior on opacity { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                                        Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }

                                        GridLayout {
                                            anchors.fill: parent
                                            anchors.margins: Theme.spSm
                                            columns: 2
                                            rows: 2
                                            columnSpacing: 6
                                            rowSpacing: 6

                                            Repeater {
                                                model: [0, 1, 2, 3]
                                                delegate: Rectangle {
                                                    Layout.fillWidth: true
                                                    Layout.fillHeight: true
                                                    radius: Theme.rCard

                                                    property color btnColor: (delegateRoot.optionColors && delegateRoot.optionColors[modelData])
                                                                             ? delegateRoot.optionColors[modelData]
                                                                             : Theme.surface_variant

                                                    color: {
                                                        var hasColor = (delegateRoot.optionColors && delegateRoot.optionColors[modelData]);
                                                        if (hasColor) {
                                                            return optMouseArea.containsMouse ? Theme.withAlpha(btnColor, 0.85) : btnColor;
                                                        } else {
                                                            return Theme.base;
                                                        }
                                                    }

                                                    border.color: Theme.line
                                                    border.width: 1.5

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: (modelData + 1).toString()
                                                        font.family: Theme.fontBold; font.weight: Font.Bold
                                                        font.pixelSize: Theme.fsTitle
                                                        color: delegateRoot.optionColors[modelData]
                                                               ? root.getContrastColor(btnColor)
                                                               : Theme.ink
                                                    }

                                                    MouseArea {
                                                        id: optMouseArea
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        onClicked: {
                                                            if (delegateRoot.optionColors[0] && !delegateRoot.optionColors[modelData]) return;
                                                            setWallpaperProc.applyWallpaper(delegateRoot.wallpaperPath, modelData);
                                                            delegateRoot.showOptions = false;
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: hoverArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton

                                        onClicked: (mouse) => {
                                            if (mouse.button === Qt.RightButton) {
                                                delegateRoot.showOptions = !delegateRoot.showOptions;
                                                grid.currentIndex = index;
                                                if (delegateRoot.showOptions) {
                                                    getPaletteProc.fetchColors(delegateRoot.wallpaperPath, delegateRoot);
                                                }
                                            } else {
                                                if (delegateRoot.showOptions) {
                                                    delegateRoot.showOptions = false;
                                                } else {
                                                    grid.currentIndex = index;
                                                    setWallpaperProc.applyWallpaper(delegateRoot.wallpaperPath, 0);
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        id: bottomPill
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.spLg
                        anchors.horizontalCenter: parent.horizontalCenter
                        implicitHeight: 36
                        implicitWidth: currentWallText.implicitWidth + 36
                        visible: root.wallpapers.length > 0 && root.isOpened

                        KeycapShadow {
                            target: bottomPillBody
                            offset: 2
                            radius: bottomPillBody.radius
                        }

                        Rectangle {
                            id: bottomPillBody
                            anchors.fill: parent
                            color: Theme.base
                            radius: Theme.rCard
                            border.color: Theme.line
                            border.width: 1.5

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: Theme.spSm

                                Rectangle {
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: Theme.rose
                                    border.color: Theme.line
                                    border.width: 1
                                }

                                Text {
                                    id: currentWallText
                                    text: root.getFilename(grid.model && grid.model.length > 0 ? grid.model[grid.currentIndex] : "")
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: Theme.fsBody
                                    color: Theme.ink
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Timer {
        id: teleportTimer
        interval: 200
        repeat: false
        onTriggered: {
            if (root.pendingIndex >= 0) {
                root.isTeleporting = true;
                grid.highlightMoveDuration = 0;
                grid.currentIndex = root.pendingIndex;
                root.pendingIndex = -1;
                restoreTimer.start();
            }
        }
    }

    Timer {
        id: restoreTimer
        interval: 100
        repeat: false
        onTriggered: {
            grid.highlightMoveDuration = 150;
            root.isTeleporting = false;
        }
    }
}

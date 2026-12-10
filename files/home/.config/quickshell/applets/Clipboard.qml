import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Qt5Compat.GraphicalEffects
import "../components"
import "../services"

ShellRoot {
    id: root

    property var allClipboardItems: []
    property var filteredClipboardItems: []
    property string searchQuery: ""
    property bool isReady: false

    // State
    Connections {
        target: AppState
        function onClipboardOpenChanged() {
            root.isReady = AppState.clipboardOpen;
            if (AppState.clipboardOpen) {
                searchInput.text = "";
                root.searchQuery = "";
                listProc.running = true;
                searchInput.forceActiveFocus();
            }

        }
    }

    function closeApplet() {
        AppState.clipboardOpen = false;
    }


    function getContrastColor(colorStr) {
        if (!colorStr) return Theme.onAccent;
        var color = Qt.color(colorStr);
        var luminance = 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b;
        return (luminance > 0.5) ? Theme.onAccent : "#ffffff";
    }

    function filterItems() {
        var query = root.searchQuery.trim().toLowerCase();
        var list = [];
        if (query === "") {
            list = root.allClipboardItems;
        } else {
            list = root.allClipboardItems.filter(function(item) {
                return item.content.toLowerCase().indexOf(query) !== -1;
            });
        }
        root.filteredClipboardItems = list;

        if (list.length > 0) {
            grid.currentIndex = 0;
        }
    }

// Actions
    Process {
        id: copyProc
        command: []

        function copyItem(id) {
            copyProc.command = ["sh", "-c", "printf \"%s\\t\" \"$1\" | cliphist decode | wl-copy", "sh", id];
            copyProc.startDetached();
        }
    }

    Process {
        id: deleteProc
        command: []

        function deleteItem(rawLine) {
            deleteProc.command = ["sh", "-c", "printf \"%s\\n\" \"$1\" | cliphist delete", "sh", rawLine];
            deleteProc.startDetached();
        }
    }

    Process {
        id: wipeProc
        command: ["sh", "-c", "cliphist wipe; rm -rf /tmp/quickshell-cliphist"]

        function wipeAll() {
            wipeProc.startDetached();
        }
    }

    // Scanner
    Process {
        id: listProc
        command: ["sh", "-c", "cliphist list"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n");
                var modelList = [];
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i];
                    if (!line) continue;

                    var match = line.match(/^(\d+)\t(.*)$/);
                    if (!match) {
                        match = line.match(/^(\d+)\s+(.*)$/);
                    }

                    if (match) {
                        var id = match[1];
                        var content = match[2];
                        var isBinary = /^\[\[ binary data .*\]\]$/.test(content);
                        modelList.push({
                            "id": id,
                            "content": content,
                            "isBinary": isBinary,
                            "rawLine": line
                        });
                    }
                }
                root.allClipboardItems = modelList;
                root.filterItems();
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: AppState.clipboardOpen
        onActivated: root.closeApplet()
    }

    PanelWindow {
        id: window
        focusable: AppState.clipboardOpen
        visible: AppState.clipboardOpen

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: AppState.clipboardOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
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
            active: root.isReady && AppState.clipboardOpen
            onCleared: {
                if (root.isReady) root.closeApplet();
            }
        }

        // Backdrop
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeApplet()
        }

        // Modal
        Item {
            id: modalWrapper
            anchors.centerIn: parent
            width: 480
            height: 420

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
                    icon: "󰅇"
                    accent: Theme.lavender
                    title: "Clipboard"
                    subtitle: root.allClipboardItems.length === 1 ? "1 item" : root.allClipboardItems.length + " items"
                    onCloseRequested: root.closeApplet()

                    KeycapButton {
                        width: 68; height: 28
                        radius: Theme.rChip
                        shadowOffset: 1.5
                        icon: "󰆴"
                        text: "Clear"
                        iconSize: 11
                        textSize: Theme.fsCaption
                        hoverColor: Theme.rose
                        visible: root.allClipboardItems.length > 0
                        onClicked: {
                            wipeProc.wipeAll();
                            root.allClipboardItems = [];
                            root.filteredClipboardItems = [];
                        }
                    }
                }

                Rectangle {
                    id: contentCard
                    anchors.top: titlebar.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    color: "transparent"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spLg
                        anchors.rightMargin: Theme.spLg
                        anchors.topMargin: Theme.spLg
                        anchors.bottomMargin: Theme.spLg
                        spacing: Theme.spMd

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 42

                            KeycapShadow {
                                offset: 2
                                radius: Theme.rCard
                            }

                            Rectangle {
                                id: inputContainer
                                anchors.fill: parent
                                radius: Theme.rCard
                                color: Theme.base
                                border.color: Theme.line
                                border.width: searchInput.activeFocus ? 2.0 : 1.5

                                transform: Translate {
                                    x: searchInput.activeFocus ? -1 : 0
                                    y: searchInput.activeFocus ? -1 : 0
                                    Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                                    Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.spMd
                                    anchors.rightMargin: Theme.spMd
                                    spacing: Theme.spSm

                                    Text {
                                        text: ""
                                        font.family: Theme.font
                                        font.pixelSize: 14
                                        color: Theme.ink
                                        opacity: searchInput.activeFocus ? 1.0 : 0.5
                                    }

                                    TextField {
                                        id: searchInput
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.fontMedium; font.weight: Font.Medium
                                        font.pixelSize: Theme.fsTitle
                                        color: Theme.ink
                                        focus: true
                                        background: null

                                        placeholderText: "Search Clipboard..."
                                        placeholderTextColor: Theme.withAlpha(Theme.ink, 0.5)

                                        onTextChanged: {
                                            root.searchQuery = text;
                                            root.filterItems();
                                        }

                                        Keys.onPressed: (event) => {
                                            if (event.key === Qt.Key_Down) {
                                                grid.incrementCurrentIndex();
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Up) {
                                                grid.decrementCurrentIndex();
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                                if (grid.model && grid.model.length > 0 && grid.currentIndex >= 0) {
                                                    var target = grid.model[grid.currentIndex];
                                                    copyProc.copyItem(target.id);
                                                    root.closeApplet();
                                                }
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Escape) {
                                                root.closeApplet();
                                                event.accepted = true;
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Empty
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: root.filteredClipboardItems.length === 0

                            EmptyHint {
                                anchors.centerIn: parent
                                accent: root.allClipboardItems.length === 0 ? Theme.lavender : Theme.container
                                icon: root.allClipboardItems.length === 0 ? "󰅇" : "󰍉"
                                title: root.allClipboardItems.length === 0 ? "Clipboard is empty" : "No matches"
                                body: root.allClipboardItems.length === 0 ? "Copy some text or an image and it lands here." : "Nothing in your history contains that text."
                                actionText: root.allClipboardItems.length === 0 ? "" : "Clear search"
                                actionIcon: "󰅖"
                                onAction: searchInput.text = ""
                            }
                        }

                        // List
                        ListView {
                            id: grid
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: root.filteredClipboardItems.length > 0
                            spacing: Theme.spXs
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            // Fade
                            Rectangle {
                                parent: grid
                                z: 5
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 36
                                opacity: grid.atYEnd ? 0 : 1
                                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: Theme.withAlpha(Theme.panel, 0) }
                                    GradientStop { position: 1.0; color: Theme.panel }
                                }
                            }

                            model: root.filteredClipboardItems

                            // Delegate
                            delegate: Item {
                                id: delegateRoot
                                width: grid.width
                                height: modelData.isBinary ? 116 : 52

                                property bool isFocused: (index === grid.currentIndex)
                                property bool isHovered: mouseArea.containsMouse || isFocused || (delBtn && delBtn.isHovered)
                                property bool isPressed: mouseArea.pressed
                                property string thumbSource: ""

                                Process {
                                    id: thumbDec
                                    running: modelData.isBinary
                                    command: [
                                        "sh", "-c",
                                        "mkdir -p /tmp/quickshell-cliphist && " +
                                        "if [ ! -f \"/tmp/quickshell-cliphist/thumb_$1\" ]; then " +
                                        "  printf \"%s\\t\" \"$1\" | cliphist decode > \"/tmp/quickshell-cliphist/thumb_$1\"; " +
                                        "fi",
                                        "sh",
                                        modelData.id
                                    ]
                                    stdout: StdioCollector {
                                        onStreamFinished: {
                                            delegateRoot.thumbSource = "file:///tmp/quickshell-cliphist/thumb_" + modelData.id;
                                        }
                                    }
                                }

                                KeycapShadow {
                                    target: card
                                    offset: 2
                                    radius: Theme.rCard
                                }

                                Rectangle {
                                    id: card
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.spXs
                                    anchors.topMargin: Theme.spXs
                                    anchors.rightMargin: 6
                                    anchors.bottomMargin: 6
                                    radius: Theme.rCard
                                    color: isFocused ? Theme.peach : Theme.base
                                    border.color: Theme.line
                                    border.width: 1.5

                                    transform: Translate {
                                        x: delegateRoot.isPressed ? 2 : (delegateRoot.isHovered ? -2 : 0)
                                        y: delegateRoot.isPressed ? 2 : (delegateRoot.isHovered ? -2 : 0)

                                        Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                                        Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                                    }

                                    Behavior on color { ColorAnimation { duration: Theme.durInstant } }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: Theme.rCard
                                        color: Theme.peach
                                        opacity: delegateRoot.isPressed ? 0.35 : (delegateRoot.isHovered ? 0.18 : 0.0)
                                        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spMd
                                        anchors.rightMargin: Theme.spMd
                                        anchors.topMargin: Theme.spXs
                                        anchors.bottomMargin: Theme.spXs
                                        spacing: Theme.spSm

                                        Item {
                                            Layout.preferredWidth: modelData.isBinary ? 110 : 24
                                            Layout.fillHeight: true

                                            Text {
                                                anchors.centerIn: parent
                                                visible: !modelData.isBinary
                                                text: "󰦨"
                                                font.family: Theme.font
                                                font.pixelSize: 15
                                                color: Theme.textOn(card.color)

                                                scale: delegateRoot.isHovered ? 1.2 : 1.0
                                                rotation: delegateRoot.isHovered ? -8 : 0

                                                Behavior on scale { NumberAnimation { duration: Theme.durFast } }
                                                Behavior on rotation { NumberAnimation { duration: Theme.durFast } }
                                            }

                                            Rectangle {
                                                anchors.fill: parent
                                                visible: modelData.isBinary
                                                radius: Theme.rChip
                                                color: Theme.textOn(card.color)
                                                border.color: Theme.line
                                                border.width: 1.5
                                                clip: true

                                                Image {
                                                    id: thumbImg
                                                    anchors.fill: parent
                                                    anchors.margins: 1.5
                                                    source: delegateRoot.thumbSource
                                                    fillMode: Image.PreserveAspectCrop
                                                    visible: Theme.software
                                                }

                                                Rectangle {
                                                    id: thumbMask
                                                    anchors.fill: parent
                                                    anchors.margins: 1.5
                                                    radius: 4
                                                    visible: false
                                                }

                                                OpacityMask {
                                                    anchors.fill: parent
                                                    source: thumbImg
                                                    maskSource: thumbMask
                                                    visible: !Theme.software && delegateRoot.thumbSource !== ""
                                                }
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 2

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.isBinary ? "Image Preview" : modelData.content
                                                font.family: Theme.fontBold; font.weight: Font.Bold
                                                font.pixelSize: Theme.fsBody
                                                elide: Text.ElideRight
                                                color: Theme.textOn(card.color)
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                visible: modelData.isBinary
                                                text: {
                                                    var match = modelData.content.match(/\d+x\d+/);
                                                    var res = match ? match[0] : "";
                                                    var sizeMatch = modelData.content.match(/\d+\s*KiB|\d+\s*MiB/i);
                                                    var size = sizeMatch ? sizeMatch[0] : "";
                                                    return (size ? size + " • " : "") + (res ? res : "Image ID: " + modelData.id);
                                                }
                                                font.family: Theme.font
                                                font.pixelSize: Theme.fsCaption
                                                color: Theme.textOn(card.color)
                                                opacity: 0.6
                                            }
                                        }

                                        // Delete
                                        KeycapButton {
                                            id: delBtn
                                            Layout.alignment: Qt.AlignVCenter
                                            width: 22
                                            height: 22
                                            radius: Theme.rChip
                                            shadowOffset: 1.2
                                            icon: "󰆴"
                                            iconSize: 10
                                            color: Theme.base
                                            hoverColor: Theme.rose
                                            scale: delegateRoot.isHovered ? 1.0 : 0.0
                                            enabled: delegateRoot.isHovered
                                            Behavior on scale { NumberAnimation { duration: Theme.durMed; easing.type: Easing.OutBack } }
                                            onClicked: {
                                                deleteProc.deleteItem(modelData.rawLine);
                                                root.allClipboardItems = root.allClipboardItems.filter(item => item.id !== modelData.id);
                                                root.filterItems();
                                            }
                                        }
                                    }

                                    // Item
                                    MouseArea {
                                        id: mouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        z: -1
                                        onClicked: {
                                            copyProc.copyItem(modelData.id);
                                            root.closeApplet();
                                        }
                                        onPositionChanged: {
                                            grid.currentIndex = index;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

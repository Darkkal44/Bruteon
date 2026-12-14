import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import qs.components
import qs.services

ColumnLayout {
    id: mixerRoot
    spacing: Theme.spMd

    property int scanTrigger: 0

    signal closeRequested()

    // Tracking
    PwObjectTracker {
        id: tracker
        objects: {
            let trigger = mixerRoot.scanTrigger;
            let count = Pipewire.nodes.count;
            return Pipewire.nodes.values;
        }
    }

    // Streams
    readonly property var activeStreams: {
        var list = [];
        var trigger = mixerRoot.scanTrigger;
        if (!Pipewire.nodes) return list;
        var objs = Pipewire.nodes.values || [];
        for (var i = 0; i < objs.length; i++) {
            var n = objs[i];
            if (n && n.isStream && n.audio && n.properties) {
                var name = (n.properties["application.name"] || n.properties["media.name"] || n.name || "").toLowerCase();
                var mediaClass = n.properties["media.class"] || "";
                if (name.includes("cava") || name.includes("recorder") || mediaClass === "Stream/Input/Audio") {
                    continue;
                }
                list.push(n);
            }
        }
        return list;
    }

    readonly property int streamCount: activeStreams.length

    // Outputs
    readonly property var outputs: {
        var trigger = mixerRoot.scanTrigger;
        var objs = Pipewire.nodes ? (Pipewire.nodes.values || []) : [];
        return objs.filter(n => n && n.isSink && !n.isStream && n.audio)
            .sort((x, y) => outputName(x).localeCompare(outputName(y)));
    }

    function outputName(n) {
        if (!n) return "Default Device";
        return n.description || n.nickname || n.name || "Output";
    }

    function outputIcon(n) {
        var id = ((n.name || "") + " " + outputName(n)).toLowerCase();
        if (id.includes("bluez") || id.includes("head") || id.includes("ear") || id.includes("bud")) return "󰋋";
        if (id.includes("hdmi") || id.includes("displayport")) return "󰍹";
        return "󰓃";
    }

    function useOutput(n) {
        Pipewire.preferredDefaultAudioSink = n;
    }

    // Inputs
    readonly property var inputs: {
        var trigger = mixerRoot.scanTrigger;
        var objs = Pipewire.nodes ? (Pipewire.nodes.values || []) : [];
        return objs.filter(n => {
                if (!n || n.isSink || n.isStream || !n.audio) return false;
                var mc = n.properties ? (n.properties["media.class"] || "") : "";
                if (mc !== "" && mc !== "Audio/Source") return false;
                return !(n.name || "").endsWith(".monitor");
            })
            .sort((x, y) => inputName(x).localeCompare(inputName(y)));
    }

    readonly property var inputStreams: PrivacyService.micStreams

    function inputName(n) {
        if (!n) return "Default Device";
        return n.description || n.nickname || n.name || "Input";
    }

    function inputIcon(n) {
        var id = ((n.name || "") + " " + inputName(n)).toLowerCase();
        if (id.includes("bluez") || id.includes("head") || id.includes("ear") || id.includes("bud")) return "󰋋";
        if (id.includes("webcam") || id.includes("camera")) return "󰄀";
        return "󰍬";
    }

    function useInput(n) {
        Pipewire.preferredDefaultAudioSource = n;
    }

    function scanAudioSources() {
        scanTrigger++;
    }

    onVisibleChanged: {
        if (visible) {
            scanAudioSources();
        }
    }

    // Header
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spSm

        Item {
            height: 26
            Layout.preferredWidth: titleRow.implicitWidth + 18
            Layout.preferredHeight: 26

            KeycapShadow {
                offset: 2
                radius: Theme.rChip
            }

            Rectangle {
                id: fill25
                anchors.fill: parent
                radius: Theme.rChip
                color: Theme.peach
                border.color: Theme.line
                border.width: 1.5

                Row {
                    id: titleRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: "󰓃"
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: Theme.textOn(fill25.color)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "Volume Mixer"
                        font.family: Theme.font
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                        color: Theme.textOn(fill25.color)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        KeycapButton {
            width: 24; height: 24
            radius: Theme.rChip
            icon: "󰅖"
            iconSize: 11
            color: Theme.rose
            onClicked: mixerRoot.closeRequested()
        }
    }

    // Output
    Column {
        Layout.fillWidth: true
        spacing: Theme.spSm

        Text {
            text: "OUTPUT DEVICE"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 0.6
            color: Theme.ink
            opacity: Theme.muted
        }

        Repeater {
            model: mixerRoot.outputs

            delegate: Item {
                id: outRow
                required property var modelData
                readonly property bool current: Pipewire.defaultAudioSink !== null && Pipewire.defaultAudioSink.id === modelData.id
                width: parent.width
                height: 34

                KeycapShadow {
                    target: outCard
                    offset: 2
                    radius: Theme.rCard
                }

                Rectangle {
                    id: outCard
                    anchors.fill: parent
                    radius: Theme.rCard
                    color: outRow.current ? Theme.mint : (outMouse.containsMouse ? Theme.container : Theme.base)
                    border.color: Theme.line
                    border.width: 1.5
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }

                    transform: Translate {
                        x: outMouse.pressed ? 2 : (outMouse.containsMouse ? -1 : 0)
                        y: outMouse.pressed ? 2 : (outMouse.containsMouse ? -1 : 0)
                        Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                        Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spMd
                        anchors.rightMargin: Theme.spMd
                        spacing: Theme.spSm

                        Text {
                            text: mixerRoot.outputIcon(outRow.modelData)
                            font.family: Theme.font
                            font.pixelSize: 14
                            color: Theme.textOn(outCard.color)
                        }

                        Text {
                            Layout.fillWidth: true
                            text: mixerRoot.outputName(outRow.modelData)
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsSmall
                            color: Theme.textOn(outCard.color)
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "󰄬"
                            visible: outRow.current
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.textOn(outCard.color)
                        }
                    }
                }

                MouseArea {
                    id: outMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mixerRoot.useOutput(outRow.modelData)
                }
            }
        }
    }

    // Streams
    Column {
        Layout.fillWidth: true
        width: mixerRoot.width
        spacing: Theme.spSm

        Repeater {
            model: mixerRoot.activeStreams

            delegate: StreamRow {
                required property var modelData
                node: modelData
            }
        }

        // Empty
        Text {
            text: "No active audio streams"
            font.family: Theme.font
            font.pixelSize: Theme.fsSmall
            color: Theme.ink
            opacity: 0.6
            visible: mixerRoot.streamCount === 0
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }

    // Input device
    Column {
        Layout.fillWidth: true
        spacing: Theme.spSm

        Text {
            text: "INPUT DEVICE"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 0.6
            color: Theme.ink
            opacity: Theme.muted
        }

        Repeater {
            model: mixerRoot.inputs

            delegate: Item {
                id: inRow
                required property var modelData
                readonly property bool current: Pipewire.defaultAudioSource !== null && Pipewire.defaultAudioSource.id === modelData.id
                width: parent.width
                height: 34

                KeycapShadow {
                    target: inCard
                    offset: 2
                    radius: Theme.rCard
                }

                Rectangle {
                    id: inCard
                    anchors.fill: parent
                    radius: Theme.rCard
                    color: inRow.current ? Theme.mint : (inMouse.containsMouse ? Theme.container : Theme.base)
                    border.color: Theme.line
                    border.width: 1.5
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }

                    transform: Translate {
                        x: inMouse.pressed ? 2 : (inMouse.containsMouse ? -1 : 0)
                        y: inMouse.pressed ? 2 : (inMouse.containsMouse ? -1 : 0)
                        Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                        Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spMd
                        anchors.rightMargin: Theme.spMd
                        spacing: Theme.spSm

                        Text {
                            text: mixerRoot.inputIcon(inRow.modelData)
                            font.family: Theme.font
                            font.pixelSize: 14
                            color: Theme.textOn(inCard.color)
                        }

                        Text {
                            Layout.fillWidth: true
                            text: mixerRoot.inputName(inRow.modelData)
                            font.family: Theme.fontBold; font.weight: Font.Bold
                            font.pixelSize: Theme.fsSmall
                            color: Theme.textOn(inCard.color)
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "󰄬"
                            visible: inRow.current
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.textOn(inCard.color)
                        }
                    }
                }

                MouseArea {
                    id: inMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mixerRoot.useInput(inRow.modelData)
                }
            }
        }

        Text {
            text: "No input devices"
            font.family: Theme.font
            font.pixelSize: Theme.fsSmall
            color: Theme.ink
            opacity: 0.6
            visible: mixerRoot.inputs.length === 0
            anchors.horizontalCenter: parent.horizontalCenter
        }

        // Default microphone level
        Item {
            width: parent.width
            height: 24
            visible: PrivacyService.hasMic

            RowLayout {
                anchors.fill: parent
                spacing: 6

                Item {
                    width: 20; height: 20
                    Layout.alignment: Qt.AlignVCenter
                    scale: micMuteMouse.pressed ? 0.85 : (micMuteMouse.containsMouse ? 1.2 : 1.0)
                    Behavior on scale { NumberAnimation { duration: Theme.durFast } }

                    Text {
                        anchors.centerIn: parent
                        text: PrivacyService.micMuted ? "󰍭" : "󰍬"
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: PrivacyService.micMuted ? Theme.rose : Theme.ink
                    }

                    MouseArea {
                        id: micMuteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: PrivacyService.toggleMic()
                    }
                }

                Item {
                    id: micSliderTrack
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignVCenter

                    property bool isHovered: micSliderMouse.containsMouse

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: micSliderTrack.isHovered ? 10 : 8
                        radius: height / 2
                        color: Theme.base
                        border.color: Theme.line
                        border.width: 1.0

                        Behavior on height { NumberAnimation { duration: Theme.durInstant } }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.margins: 1.0
                            width: Math.max(0, (parent.width - 2.0) * PrivacyService.micLevel)
                            radius: (height - 2.0) / 2
                            color: Theme.peach
                            border.color: Theme.line
                            border.width: 0.8
                        }
                    }

                    MouseArea {
                        id: micSliderMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (mouse) => PrivacyService.setMicLevel(mouse.x / width)
                        onPositionChanged: (mouse) => { if (pressed) PrivacyService.setMicLevel(mouse.x / width); }
                        onWheel: (wheel) => {
                            if (wheel.angleDelta.y > 0) PrivacyService.adjustMic(0.05);
                            else if (wheel.angleDelta.y < 0) PrivacyService.adjustMic(-0.05);
                        }
                    }
                }

                Text {
                    text: Math.round(PrivacyService.micLevel * 100) + "%"
                    font.family: Theme.fontBold; font.weight: Font.Bold
                    font.pixelSize: Theme.fsCaption
                    color: Theme.ink
                    Layout.preferredWidth: 28
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }

    // Input streams
    Column {
        Layout.fillWidth: true
        width: mixerRoot.width
        spacing: Theme.spSm
        visible: mixerRoot.inputStreams.length > 0

        Text {
            text: "INPUT STREAMS"
            font.family: Theme.fontBold; font.weight: Font.Bold
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 0.6
            color: Theme.ink
            opacity: Theme.muted
        }

        Repeater {
            model: mixerRoot.inputStreams

            delegate: StreamRow {
                required property var modelData
                node: modelData
                isInput: true
            }
        }
    }
}

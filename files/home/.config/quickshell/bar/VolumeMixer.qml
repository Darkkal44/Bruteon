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

    function getAppName(node) {
        if (!node) return "Application";
        var props = node.properties;
        if (props) {
            if (props["application.name"]) return props["application.name"];
            if (props["media.name"]) return props["media.name"];
            if (props["node.name"]) return props["node.name"];
        }
        if (node.name) return node.name;
        return "Application";
    }

    function getAppIcon(node) {
        if (!node || !node.properties) return "";
        var props = node.properties;
        if (props["application.icon-name"]) return props["application.icon-name"];
        if (props["app.icon-name"]) return props["app.icon-name"];
        if (props["device.icon_name"]) return props["device.icon_name"];
        return "";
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

            delegate: Item {
                id: streamItem
                width: parent.width
                height: 52

                property var node: modelData
                property bool isHovered: streamCardMouse.containsMouse

                KeycapShadow {
                    target: streamCard
                    offset: 2
                    radius: Theme.rCard
                }

                Rectangle {
                    id: streamCard
                    anchors.fill: parent
                    radius: Theme.rCard
                    color: Theme.base
                    border.color: Theme.line
                    border.width: 1.5

                    transform: Translate {
                        x: streamCardMouse.pressed ? 2 : (streamItem.isHovered ? -1 : 0)
                        y: streamCardMouse.pressed ? 2 : (streamItem.isHovered ? -1 : 0)
                        Behavior on x { NumberAnimation { duration: Theme.durInstant } }
                        Behavior on y { NumberAnimation { duration: Theme.durInstant } }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.rCard
                        color: Theme.peach
                        opacity: streamCardMouse.pressed ? 0.35 : (streamItem.isHovered ? 0.18 : 0.0)
                        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spSm
                        anchors.rightMargin: Theme.spMd
                        anchors.topMargin: Theme.spXs
                        anchors.bottomMargin: Theme.spXs
                        spacing: Theme.spSm

                        // Icon
                        Item {
                            width: 30
                            height: 30
                            Layout.alignment: Qt.AlignVCenter

                            scale: streamItem.isHovered ? 1.06 : 1.0
                            rotation: streamItem.isHovered ? -3 : 0
                            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                            Behavior on rotation { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }

                            KeycapShadow {
                                offset: 1.5
                                radius: Theme.rChip
                            }

                            Rectangle {
                                id: fill27
                                anchors.fill: parent
                                radius: Theme.rChip
                                color: (node && node.audio && node.audio.muted) ? Theme.container : (streamItem.isHovered ? Theme.peach : Theme.container)
                                border.color: Theme.line
                                border.width: 1.2

                                Behavior on color { ColorAnimation { duration: Theme.durFast } }

                                readonly property string resolvedIcon: {
                                    var name = mixerRoot.getAppIcon(node);
                                    return name !== "" ? Quickshell.iconPath(name, true) : "";
                                }

                                IconImage {
                                    id: appIcon
                                    anchors.fill: parent
                                    anchors.margins: Theme.spXs
                                    source: parent.resolvedIcon
                                    visible: parent.resolvedIcon !== ""
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰎆"
                                    font.family: Theme.font
                                    font.pixelSize: 14
                                    color: Theme.textOn(fill27.color)
                                    visible: !appIcon.visible
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: mixerRoot.getAppName(node)
                                font.family: Theme.fontBold; font.weight: Font.Bold
                                font.pixelSize: Theme.fsSmall
                                color: Theme.ink
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Item {
                                    width: 16; height: 16
                                    scale: muteMouse.pressed ? 0.85 : (muteMouse.containsMouse ? 1.2 : 1.0)
                                    Behavior on scale { NumberAnimation { duration: Theme.durFast } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: (node && node.audio && node.audio.muted) ? "󰝟" : "󰕾"
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                        color: (node && node.audio && node.audio.muted) ? Theme.rose : Theme.ink
                                    }

                                    MouseArea {
                                        id: muteMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (node && node.audio) {
                                                node.audio.muted = !node.audio.muted;
                                            }
                                        }
                                    }
                                }

                                // Slider
                                Item {
                                    id: sliderTrackWrapper
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 24
                                    Layout.alignment: Qt.AlignVCenter

                                    property bool isHovered: sliderMouse.containsMouse

                                    Rectangle {
                                        id: trackBg
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: sliderTrackWrapper.isHovered ? 10 : 8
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
                                            width: Math.max(0, (parent.width - 2.0) * Math.min(1.0, Math.max(0.0, (node && node.audio) ? node.audio.volume : 0)))
                                            radius: (height - 2.0) / 2
                                            color: Theme.peach
                                            border.color: Theme.line
                                            border.width: 0.8
                                        }
                                    }

                                    MouseArea {
                                        id: sliderMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        preventStealing: true
                                        cursorShape: Qt.PointingHandCursor
                                        onPressed: (mouse) => updateVol(mouse)
                                        onPositionChanged: (mouse) => { if (pressed) updateVol(mouse); }
                                        onWheel: (wheel) => {
                                            if (node && node.audio) {
                                                var step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                                                node.audio.volume = Math.max(0.0, Math.min(1.0, node.audio.volume + step));
                                                if (node.audio.muted) node.audio.muted = false;
                                            }
                                        }

                                        function updateVol(mouse) {
                                            if (node && node.audio) {
                                                let newVol = Math.max(0.0, Math.min(1.0, mouse.x / width));
                                                node.audio.volume = newVol;
                                                if (node.audio.muted) node.audio.muted = false;
                                            }
                                        }
                                    }
                                }

                                Text {
                                    text: Math.round(((node && node.audio) ? node.audio.volume : 0) * 100) + "%"
                                    font.family: Theme.fontBold; font.weight: Font.Bold
                                    font.pixelSize: Theme.fsCaption
                                    color: Theme.ink
                                    Layout.preferredWidth: 28
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: streamCardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }
                }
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
}

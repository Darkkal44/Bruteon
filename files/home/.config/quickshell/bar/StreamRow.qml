import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../components"
import "../services"

// One app stream in the mixer: icon, mute toggle, volume slider.
// Used for playback (output) streams and recording (input) streams.
Item {
    id: streamItem
    width: parent ? parent.width : 0
    height: 52

    required property var node
    property bool isInput: false
    property bool isHovered: streamCardMouse.containsMouse

    function getAppName() {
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

    function getAppIcon() {
        if (!node || !node.properties) return "";
        var props = node.properties;
        if (props["application.icon-name"]) return props["application.icon-name"];
        if (props["app.icon-name"]) return props["app.icon-name"];
        if (props["device.icon_name"]) return props["device.icon_name"];
        return "";
    }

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
                    color: (streamItem.node && streamItem.node.audio && streamItem.node.audio.muted) ? Theme.container : (streamItem.isHovered ? Theme.peach : Theme.container)
                    border.color: Theme.line
                    border.width: 1.2

                    Behavior on color { ColorAnimation { duration: Theme.durFast } }

                    readonly property string resolvedIcon: {
                        var name = streamItem.getAppIcon();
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
                        text: streamItem.isInput ? "󰍬" : "󰎆"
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
                    text: streamItem.getAppName()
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
                            text: (streamItem.node && streamItem.node.audio && streamItem.node.audio.muted) ? (streamItem.isInput ? "󰍭" : "󰝟") : (streamItem.isInput ? "󰍬" : "󰕾")
                            font.family: Theme.font
                            font.pixelSize: 11
                            color: (streamItem.node && streamItem.node.audio && streamItem.node.audio.muted) ? Theme.rose : Theme.ink
                        }

                        MouseArea {
                            id: muteMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (streamItem.node && streamItem.node.audio) {
                                    streamItem.node.audio.muted = !streamItem.node.audio.muted;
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
                                width: Math.max(0, (parent.width - 2.0) * Math.min(1.0, Math.max(0.0, (streamItem.node && streamItem.node.audio) ? streamItem.node.audio.volume : 0)))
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
                                if (streamItem.node && streamItem.node.audio) {
                                    var step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                                    streamItem.node.audio.volume = Math.max(0.0, Math.min(1.0, streamItem.node.audio.volume + step));
                                    if (streamItem.node.audio.muted) streamItem.node.audio.muted = false;
                                }
                            }

                            function updateVol(mouse) {
                                if (streamItem.node && streamItem.node.audio) {
                                    let newVol = Math.max(0.0, Math.min(1.0, mouse.x / width));
                                    streamItem.node.audio.volume = newVol;
                                    if (streamItem.node.audio.muted) streamItem.node.audio.muted = false;
                                }
                            }
                        }
                    }

                    Text {
                        text: Math.round(((streamItem.node && streamItem.node.audio) ? streamItem.node.audio.volume : 0) * 100) + "%"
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

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../components"
import "../../services"

Item {
    id: slideTubes
    width: 90
    height: 232

    required property var dash

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    function setVolume(v) {
        if (sink && sink.audio) sink.audio.volume = Math.max(0, Math.min(1, v));
    }

    function setBright(v) {
        v = Math.max(0.01, Math.min(1, v));
        dash.brightValue = v;
        dash.brightUsage = Math.round(v * 100) + "%";
        dash.setBrightness(v);
    }

    KeycapShadow {
        offset: 3
        radius: Theme.rCard
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rCard
        color: Theme.base
        border.color: Theme.line
        border.width: 1.5

        Column {
            anchors.centerIn: parent
            spacing: 12

            SliderTile {
                value: dash.volumeLevel
                tint: Theme.peach
                dim: slideTubes.muted
                icon: slideTubes.muted ? "󰝟" : "󰕾"
                onMoved: (v) => slideTubes.setVolume(v)
                onIconClicked: { if (slideTubes.sink && slideTubes.sink.audio) slideTubes.sink.audio.muted = !slideTubes.muted; }
            }

            SliderTile {
                value: dash.brightValue
                tint: Theme.mint
                icon: "󰃠"
                onDraggingChanged: dash.brightDragging = dragging
                onMoved: (v) => slideTubes.setBright(v)
                onIconClicked: slideTubes.setBright(dash.brightValue > 0.5 ? 0.3 : 1.0)
            }
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // Microphone
    readonly property var micStreams: {
        var out = [];
        var groups = Pipewire.linkGroups ? Pipewire.linkGroups.values : [];
        for (var i = 0; i < groups.length; i++) {
            var s = groups[i].source, t = groups[i].target;
            if (s && t && t.audio && t.isStream && !s.isStream && !s.isSink) out.push(t);
        }
        return out;
    }
    readonly property bool micActive: micStreams.length > 0
    readonly property string micApp: {
        var n = micActive ? micStreams[0] : null;
        if (!n) return "";
        var p = n.properties || {};
        return pretty(p["application.name"] || p["application.process.binary"] || n.name);
    }
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool hasMic: source !== null && source !== undefined
    readonly property bool micMuted: source && source.audio ? source.audio.muted : false
    readonly property real micLevel: source && source.audio ? Math.max(0.0, Math.min(1.0, source.audio.volume)) : 0.0

    function toggleMic() {
        if (source && source.audio) source.audio.muted = !source.audio.muted;
    }

    function setMicLevel(v) {
        if (source && source.audio) {
            source.audio.volume = Math.max(0.0, Math.min(1.0, v));
            if (source.audio.muted) source.audio.muted = false;
        }
    }

    function adjustMic(delta) {
        if (source && source.audio) {
            source.audio.volume = Math.max(0.0, Math.min(1.0, source.audio.volume + delta));
            if (delta > 0 && source.audio.muted) source.audio.muted = false;
        }
    }

    PwObjectTracker {
        objects: root.source ? root.micStreams.concat([root.source]) : root.micStreams
    }

    // Camera
    property var cameraApps: []
    readonly property bool cameraActive: cameraApps.length > 0
    readonly property string cameraApp: cameraActive ? pretty(cameraApps[0]) : ""

    function pretty(name) {
        var s = (name || "").replace(/^\.|-(bin|wrapped)$/g, "");
        if (s === "pipewire" || s === "wireplumber" || s === "") return "In use";
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    Process {
        id: watcher
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/camera_watch.py"]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                try { root.cameraApps = JSON.parse(line); } catch (e) {}
            }
        }
        onExited: retry.start()
    }

    Timer {
        id: retry
        interval: 5000
        onTriggered: watcher.running = true
    }
}

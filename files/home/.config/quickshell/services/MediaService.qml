pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: root

    // State
    property var activePlayer: null
    readonly property bool hasPlayer: activePlayer !== null && rawTitle !== ""
    readonly property bool isPlaying: hasPlayer && activePlayer.playbackState === MprisPlaybackState.Playing

    property string rawTitle: ""
    property string rawArtist: ""

    readonly property string trackTitle: rawTitle
    readonly property string trackArtist: rawArtist !== "" ? rawArtist : ""
    readonly property string cleanTitle: formatTitle(rawTitle, 28)

    property string artUrl: ""
    property real position: 0.0
    property real lengthFix: 0.0
    readonly property real rawLength: hasPlayer ? Math.max(0.0, activePlayer.length) : 0.0
    readonly property real length: lengthFix > 0 ? lengthFix : rawLength
    readonly property real progressRatio: length > 0 ? Math.min(1.0, Math.max(0.0, position / length)) : 0.0

    readonly property string positionStr: formatTime(position)
    readonly property string lengthStr: formatTime(length)

    property string lastTrackTitle: ""
    property real lastTrackChangeTime: 0
    property real lastRawPos: 0
    property double lastFixAt: 0
    property int skipDir: 1
    property double skipAt: 0
    property real seekTarget: 0
    property double lastTick: 0
    property double lastSync: 0
    property real seekPending: 0
    property real sentTarget: 0
    property double sentTime: 0
    property double seekAt: 0

    // Sources
    property string pinnedSource: ""
    property var playingSources: []
    property bool sourceFlash: false
    property string sourceLabel: ""

    Timer {
        id: flashTimer
        interval: 1600
        onTriggered: root.sourceFlash = false
    }

    function sources() {
        var list = Mpris.players.values || [];
        return list.filter(p => p && p.trackTitle && p.dbusName.indexOf("playerctld") < 0)
                   .sort((a, b) => a.dbusName.localeCompare(b.dbusName));
    }

    function sourceName(p) {
        if (!p) return "";
        var name = p.identity || p.dbusName.replace("org.mpris.MediaPlayer2.", "").split(".")[0];
        if (p.dbusName.endsWith(".mpd")) return "MPD";
        name = name.replace(/^Mozilla\s+/i, "");
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    function pickSource(list) {
        var playing = list.filter(p => p && p.playbackState === MprisPlaybackState.Playing);
        var started = playing.some(p => p.dbusName !== root.pinnedSource && root.playingSources.indexOf(p.dbusName) < 0);
        root.playingSources = playing.map(p => p.dbusName);
        if (root.pinnedSource !== "") {
            var pinned = list.find(p => p && p.dbusName === root.pinnedSource);
            if (pinned && !(started && pinned.playbackState !== MprisPlaybackState.Playing)) return pinned;
            root.pinnedSource = "";
        }
        if (playing.length > 0) return playing.indexOf(root.activePlayer) >= 0 ? root.activePlayer : playing[0];
        return list.indexOf(root.activePlayer) >= 0 ? root.activePlayer : list[0];
    }

    function select(p) {
        if (root.activePlayer === p) return;
        seekTimer.stop();
        queueTimer.stop();
        artClearTimer.stop();
        root.queuedSeek = -1;
        root.seekAt = 0;
        root.lengthFix = 0.0;
        root.lastTrackChangeTime = 0;
        root.lastRawPos = -1;
        root.lastSync = 0;
        root.position = 0.0;
        root.lastTrackTitle = p && p.trackTitle ? p.trackTitle : "";
        root.artUrl = "";
        root.artTitle = "";
        root.activePlayer = p;
        syncMetadata();
        if (p && p.positionSupported) p.positionChanged();
        updatePosition();
    }

    function cycleSource() {
        var list = sources();
        if (list.length === 0) return;
        var at = list.indexOf(root.activePlayer);
        var next = list[(at + 1) % list.length];
        root.pinnedSource = list.length > 1 ? next.dbusName : "";
        select(next);
        root.sourceLabel = list.length > 1 ? sourceName(next) + "  " + (list.indexOf(next) + 1) + "/" + list.length : "Only " + sourceName(next);
        root.sourceFlash = true;
        flashTimer.restart();
    }

    // Debounce
    Timer {
        id: titleDropTimer
        interval: 800
        repeat: false
        onTriggered: {
            if (!activePlayer || !activePlayer.trackTitle) {
                root.rawTitle = "";
                root.rawArtist = "";
                root.artUrl = "";
            }
        }
    }

    // Visualizer
    readonly property var flatBars: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property bool dashboardVisualizer: false
    property bool islandVisualizer: false
    readonly property bool visualizerWanted: Settings.visualizer && (dashboardVisualizer || islandVisualizer || AppState.nowPlayingOpen)
    property bool visualizerWarm: false
    property var barHeights: flatBars
    property var targetBars: flatBars

    // Bar smoothing
    FrameAnimation {
        running: cavaProc.running && root.visualizerWanted
        onTriggered: {
            var cur = root.barHeights;
            var tgt = root.targetBars;
            var rise = 1 - Math.pow(1 - 0.55, frameTime * 60);
            var fall = 1 - Math.pow(1 - 0.16, frameTime * 60);
            var out = [];
            for (var i = 0; i < 20; i++) {
                var c = cur[i], t = tgt[i];
                out.push(c + (t - c) * (t > c ? rise : fall));
            }
            root.barHeights = out;
        }
    }

    onVisualizerWantedChanged: {
        if (visualizerWanted) {
            warmTimer.stop();
            if (!visualizerWarm) startTimer.restart();
        } else {
            startTimer.stop();
            warmTimer.restart();
        }
    }

    Timer {
        id: startTimer
        interval: 260
        onTriggered: if (root.visualizerWanted) root.visualizerWarm = true
    }

    Timer {
        id: warmTimer
        interval: 60000
        onTriggered: root.visualizerWarm = false
    }

    Process {
        id: cavaProc
        command: ["bash", "-c", "exec cava -p <(printf '[general]\\nbars = 20\\nframerate = 60\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 1000\\nbar_delimiter = 59\\nframe_delimiter = 10\\n')"]
        running: root.isPlaying && root.visualizerWarm
        onRunningChanged: if (!running) { root.barHeights = root.flatBars; root.targetBars = root.flatBars; }
        stdout: SplitParser {
            onRead: (line) => {
                if (!root.visualizerWanted) return;
                var parts = line.trim().split(";");
                var temp = [];
                for (var i = 0; i < 20; i++) {
                    var val = parseInt(parts[i]);
                    temp.push(isNaN(val) ? 0 : Math.max(0, val) / 1000.0);
                }
                root.targetBars = temp;
            }
        }
    }

    // Formatting
    function formatTime(sec) {
        if (!sec || isNaN(sec) || sec < 0) return "0:00";
        var total = Math.floor(sec);
        var m = Math.floor(total / 60);
        var s = total % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    // Title cleaner
    function formatTitle(title, maxLen) {
        if (!title || title.trim() === "") return "";
        var str = title.trim();
        str = str.replace(/\s*[\(\[\{][^\)\]\}]*[\)\]\}]/gi, "").trim();

        var dashRegex = /\s+[-\u2010-\u2015\u2212\uFE63\uFF0D]+\s+/;
        if (dashRegex.test(str)) {
            str = str.split(dashRegex)[0].trim();
        }

        str = str.replace(/\s+(feat\.?|ft\.?)\s.*$/gi, "").trim();
        str = str.replace(/\s+from\s+["\u201C].*$/gi, "").trim();
        str = str.replace(/\s*"[^"]*"$/gi, "").trim();

        var limit = maxLen || 36;
        if (str.length <= limit) return str;
        var truncated = str.substring(0, limit);
        var lastSpace = truncated.lastIndexOf(" ");
        return (lastSpace > 12 ? truncated.substring(0, lastSpace) : truncated).trim();
    }

    function resolveArtUrl(p) {
        if (!p) return "";
        var art = p.trackArtUrl ? p.trackArtUrl.toString().trim() : "";
        if (art !== "") {
            if (art.startsWith("/") && !art.startsWith("//")) return "file://" + art;
            return art;
        }

        var meta = p.metadata;
        var url = meta && meta["xesam:url"] ? meta["xesam:url"].toString() : "";
        if (url.indexOf("https://www.youtube.com/watch") === 0 || url.indexOf("https://youtube.com/watch") === 0) {
            var match = url.match(/[?&]v=([\w-]{11})/);
            var id = match ? match[1] : "";
            if (id) return "https://img.youtube.com/vi/" + id + "/hqdefault.jpg";
        } else if (url.indexOf("https://youtu.be/") === 0) {
            var yid = url.substring(17, 28);
            if (yid.length === 11) return "https://img.youtube.com/vi/" + yid + "/hqdefault.jpg";
        }
        return "";
    }

    // Updates
    function fixEncoding(str) {
        if (!str || !/[Â-ÅÐÑâ][\u0080-¿Œ-˜–-›€™]/.test(str)) return str;
        var cp1252 = "€\u0081‚ƒ„…†‡ˆ‰Š‹Œ\u008dŽ\u008f\u0090‘’“”•–—˜™š›œ\u009džŸ";
        var bytes = "";
        for (var i = 0; i < str.length; i++) {
            var c = str.charCodeAt(i);
            if (c > 255) {
                var at = cp1252.indexOf(str[i]);
                if (at < 0) return str;
                c = 128 + at;
            }
            bytes += (c < 16 ? "%0" : "%") + c.toString(16);
        }
        try { return decodeURIComponent(bytes); } catch (e) { return str; }
    }

    function syncMetadata() {
        if (!activePlayer) {
            titleDropTimer.restart();
            return;
        }

        var newTitle = activePlayer.trackTitle ? activePlayer.trackTitle.trim() : "";
        var newArtist = activePlayer.trackArtist ? activePlayer.trackArtist.trim() : "";
        newTitle = root.fixEncoding(newTitle);
        newArtist = root.fixEncoding(newArtist);

        if (newTitle !== "") {
            titleDropTimer.stop();
            root.rawTitle = newTitle;
            root.rawArtist = newArtist;
            updateArt();
        } else {
            titleDropTimer.restart();
        }
    }

    function updateArt() {
        var resolved = resolveArtUrl(activePlayer);
        if (resolved !== "") {
            artClearTimer.stop();
            root.artTitle = root.rawTitle;
            if (resolved !== root.artUrl) root.artUrl = resolved;
        } else if (root.artTitle !== root.rawTitle) {
            artClearTimer.restart();
        }
    }

    // Stale art
    property string artTitle: ""
    Timer {
        id: artClearTimer
        interval: 1400
        onTriggered: if (root.artTitle !== root.rawTitle) root.artUrl = ""
    }

    function updatePosition() {
        if (!activePlayer) {
            root.position = 0.0;
            return;
        }
        var title = activePlayer.trackTitle || "";
        if (title !== "" && title !== root.lastTrackTitle) {
            root.lastTrackTitle = title;
            root.lastTrackChangeTime = Date.now();
            root.lengthFix = 0.0;
            root.position = 0.0;
            syncMetadata();
            return;
        }
        var now = Date.now();
        var dt = (now - root.lastTick) / 1000.0;
        root.lastTick = now;
        if (now - root.seekAt < 1500) {
            var held = root.seekTarget + (root.isPlaying ? (now - root.seekAt) / 1000.0 : 0.0);
            var rawNow = activePlayer.position;
            if (!isNaN(rawNow) && Math.abs(rawNow - held) < 1.0) root.seekAt = 0;
            else {
                root.position = held;
                return;
            }
        }
        if (root.isPlaying && now - root.lastSync < 2500 && dt < 1.0) {
            root.position = root.position + dt;
            if (root.length > 0 && root.position > root.length + 1.0) root.fixLength();
            return;
        }
        root.lastSync = now;
        var pos = activePlayer.position;
        if (isNaN(pos) || pos < 0) {
            root.position = 0.0;
            return;
        }
        var est = Math.max(0.0, (Date.now() - root.lastTrackChangeTime) / 1000.0);
        var frozen = Math.abs(pos - root.lastRawPos) < 0.05;
        root.lastRawPos = pos;
        if (pos > est + 2.0 && (est < 4.0 || (frozen && root.isPlaying))) {
            root.position = est;
            return;
        }
        root.position = pos;
        if (root.lengthFix > 0 && root.rawLength > pos + 1.0) root.lengthFix = 0.0;
        if (root.length > 0 && pos > root.length + 1.0) root.fixLength();
    }

    function fixLength() {
        if (lengthProc.running || !activePlayer || Date.now() - root.lastFixAt < 2000) return;
        root.lastFixAt = Date.now();
        var dbus = activePlayer.dbusName ? activePlayer.dbusName.replace("org.mpris.MediaPlayer2.", "") : "";
        var target = dbus !== "" ? "-p " + dbus : "";
        lengthProc.command = ["sh", "-c", "playerctl " + target + " metadata mpris:length; playerctl " + target + " position"];
        lengthProc.running = true;
    }

    Process {
        id: lengthProc
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n");
                var us = parseInt(lines[0]);
                var pos = parseFloat(lines[1]);
                if (!isNaN(us) && us > 0) root.lengthFix = us / 1000000.0;
                if (!isNaN(pos) && pos >= 0 && Date.now() - root.seekAt > 1500) {
                    var len = root.length;
                    root.position = len > 0 ? Math.min(pos, len) : pos;
                    root.lastSync = Date.now();
                    root.lastTick = Date.now();
                }
            }
        }
    }

    // Controls
    function togglePlaying() {
        if (activePlayer && activePlayer.canTogglePlaying) activePlayer.togglePlaying();
    }

    function previous() {
        if (activePlayer && activePlayer.canGoPrevious) {
            activePlayer.previous();
            root.skipDir = -1;
            root.skipAt = Date.now();
            activePlayer.positionChanged();
            root.position = 0.0;
        }
    }

    function next() {
        if (activePlayer && activePlayer.canGoNext) {
            activePlayer.next();
            root.skipDir = 1;
            root.skipAt = Date.now();
            activePlayer.positionChanged();
            root.position = 0.0;
        }
    }

    function seek(offsetSec) {
        if (activePlayer && activePlayer.canSeek) {
            activePlayer.seek(offsetSec);
            activePlayer.positionChanged();
            root.position = activePlayer.position;
        }
    }

    function setPosition(targetSec) {
        if (!activePlayer) return;
        var target = Math.max(0.0, root.length > 0 ? Math.min(root.length, targetSec) : targetSec);
        var now = Date.now();
        if (!seekTimer.running && now - root.seekAt > 1500) {
            root.sentTarget = root.position;
            root.sentTime = now;
        }
        root.lastTrackChangeTime = 0;
        root.seekTarget = target;
        root.seekAt = now;
        root.position = target;
        root.seekPending = target;
        if (!seekTimer.running) seekTimer.start();
    }

    function performSeek(target) {
        if (!activePlayer) return;
        var name = activePlayer.dbusName ? activePlayer.dbusName.replace("org.mpris.MediaPlayer2.", "") : "";
        if (name !== "" && name.indexOf("mpd") !== 0) {
            // Absolute seek
            Quickshell.execDetached(["playerctl", "-p", name, "position", target.toFixed(3)]);
            root.sentTarget = target;
            root.sentTime = Date.now();
            root.seekAt = Date.now();
            return;
        }
        if (posProc.running) { root.queuedSeek = target; return; }
        root.inflightTarget = target;
        var dbus = activePlayer.dbusName ? activePlayer.dbusName.replace("org.mpris.MediaPlayer2.", "") : "";
        posProc.command = dbus !== "" ? ["playerctl", "-p", dbus, "position"] : ["playerctl", "position"];
        posProc.running = true;
    }

    // Exact seek
    property real queuedSeek: -1
    property real inflightTarget: 0

    function sendSeek(target, realNow) {
        if (!activePlayer) return;
        var now = Date.now();
        var base = realNow >= 0 ? realNow : (root.sentTarget + (root.isPlaying ? (now - root.sentTime) / 1000.0 : 0.0));
        var rel = target - base;
        if (activePlayer.canSeek) {
            activePlayer.seek(rel);
        } else {
            var dbus = activePlayer.dbusName ? activePlayer.dbusName.replace("org.mpris.MediaPlayer2.", "") : "";
            var arg = Math.abs(rel).toFixed(2) + (rel >= 0 ? "+" : "-");
            if (dbus !== "") Quickshell.execDetached(["playerctl", "-p", dbus, "position", arg]);
            else Quickshell.execDetached(["playerctl", "position", arg]);
        }
        root.sentTarget = target;
        root.sentTime = now;
        root.seekAt = now;
    }

    Timer {
        id: queueTimer
        interval: 40
        onTriggered: {
            var q = root.queuedSeek;
            root.queuedSeek = -1;
            if (q >= 0) root.performSeek(q);
        }
    }

    Process {
        id: posProc
        stdout: StdioCollector {
            onStreamFinished: {
                var v = parseFloat(text);
                root.sendSeek(root.inflightTarget, isNaN(v) ? -1 : v);
                if (root.queuedSeek >= 0) {
                    queueTimer.restart();
                }
            }
        }
    }

    Timer {
        id: seekTimer
        interval: 70
        onTriggered: root.performSeek(root.seekPending)
    }

    // Poll
    Timer {
        id: syncTimer
        interval: root.isPlaying ? 250 : 1500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var plist = Mpris.players.values;
            if (!plist || plist.length === 0) {
                root.pinnedSource = "";
                root.playingSources = [];
                if (root.activePlayer !== null || (root.rawTitle !== "" && !titleDropTimer.running)) {
                    root.activePlayer = null;
                    titleDropTimer.restart();
                }
                root.position = 0.0;
                return;
            }

            var live = root.sources();
            if (live.length > 0) root.select(root.pickSource(live));
            else if (root.activePlayer && !root.activePlayer.trackTitle) root.select(root.pickSource(plist));

            if (root.activePlayer) {
                root.syncMetadata();
                if (root.activePlayer.positionSupported && root.activePlayer.playbackState !== MprisPlaybackState.Stopped && (!root.isPlaying || Date.now() - root.lastSync > 2500)) root.activePlayer.positionChanged();
                root.updatePosition();
            }
        }
    }

    // Listeners
    Connections {
        target: root.activePlayer ? root.activePlayer : null
        ignoreUnknownSignals: true

        function onPlaybackStateChanged() {
            root.syncMetadata();
            root.updatePosition();
        }
        function onTrackChanged() {
            root.lastTrackChangeTime = Date.now();
            root.position = 0.0;
            root.syncMetadata();
            root.updatePosition();
        }
        function onPostTrackChanged() {
            root.lastTrackChangeTime = Date.now();
            root.position = 0.0;
            root.syncMetadata();
            root.updatePosition();
        }
        function onTrackArtUrlChanged() { root.updateArt(); }
        function onTrackTitleChanged() {
            root.lengthFix = 0.0;
            root.lastTrackChangeTime = Date.now();
            root.position = 0.0;
            root.syncMetadata();
            root.updatePosition();
        }
        function onMetadataChanged() {
            root.syncMetadata();
            root.updatePosition();
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // State
    property bool wantedIsland: false
    readonly property bool wanted: wantedIsland || AppState.nowPlayingOpen
    property string state: "idle"
    property var lines: []
    property string plain: ""
    readonly property bool synced: lines.length > 0

    readonly property string key: MediaService.trackArtist + "|" + MediaService.trackTitle
    property string loadedKey: ""
    property string pendingKey: ""
    property var cache: ({})

    onKeyChanged: {
        if (!root.wanted) return;
        root.reset();
        settle.restart();
    }
    onWantedChanged: {
        if (root.wanted && root.loadedKey !== root.key) {
            root.reset();
            settle.restart();
        }
    }

    function reset() {
        root.pendingKey = "";
        getProc.running = false;
        searchProc.running = false;
        root.lines = [];
        root.plain = "";
        root.state = MediaService.trackTitle !== "" ? "loading" : "idle";
    }

    // Settle
    Timer {
        id: settle
        interval: 450
        onTriggered: root.fetch()
    }

    function fetch() {
        if (MediaService.trackTitle === "") { root.state = "idle"; return; }
        var k = root.key;
        if (root.cache[k]) { root.apply(root.cache[k], k); return; }
        root.pendingKey = k;
        getProc.command = ["curl", "-s", "-m", "10", "-G", "https://lrclib.net/api/get",
            "--data-urlencode", "artist_name=" + MediaService.trackArtist,
            "--data-urlencode", "track_name=" + MediaService.trackTitle,
            "--data-urlencode", "duration=" + Math.max(1, Math.round(MediaService.length))];
        getProc.running = true;
    }

    // Parse
    function parseLrc(text) {
        var out = [];
        var rows = text.split("\n");
        for (var i = 0; i < rows.length; i++) {
            var row = rows[i];
            var re = /\[(\d+):(\d+(?:\.\d+)?)\]/g;
            var m, times = [], last = 0;
            while ((m = re.exec(row)) !== null) {
                times.push(parseInt(m[1]) * 60 + parseFloat(m[2]));
                last = re.lastIndex;
            }
            if (times.length === 0) continue;
            var t = row.substring(last).trim();
            for (var j = 0; j < times.length; j++) out.push({ t: times[j], text: t });
        }
        out.sort(function(a, b) { return a.t - b.t; });
        return out;
    }

    function apply(rec, k) {
        if (k !== root.key) return;
        root.loadedKey = k;
        root.lines = rec.lines;
        root.plain = rec.plain;
        root.state = (rec.lines.length > 0 || rec.plain !== "") ? "ok" : "none";
    }

    function stale() { return root.pendingKey === "" || root.pendingKey !== root.key; }

    function handle(data, k, keep) {
        var rec = { lines: [], plain: "" };
        if (data) {
            if (data.syncedLyrics) rec.lines = root.parseLrc(data.syncedLyrics);
            if (data.plainLyrics) rec.plain = data.plainLyrics;
        }
        if (keep) root.cache[k] = rec;
        else if (k === root.key) { root.lines = []; root.plain = ""; root.state = "none"; return; }
        root.apply(rec, k);
    }

    Process {
        id: getProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.stale()) return;
                var data = null;
                try { data = JSON.parse(text); } catch (e) {}
                if (data && (data.syncedLyrics || data.plainLyrics)) {
                    root.handle(data, root.pendingKey, true);
                } else {
                    searchProc.command = ["curl", "-s", "-m", "10", "-G", "https://lrclib.net/api/search",
                        "--data-urlencode", "q=" + MediaService.trackArtist + " " + MediaService.trackTitle];
                    searchProc.running = true;
                }
            }
        }
    }

    Process {
        id: searchProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.stale()) return;
                var list = [], online = true;
                try { list = JSON.parse(text); } catch (e) { online = false; }
                var best = null, bestDiff = 1e9;
                var len = MediaService.length;
                for (var i = 0; i < list.length; i++) {
                    var it = list[i];
                    if (!it.syncedLyrics) continue;
                    var diff = len > 0 ? Math.abs((it.duration || 0) - len) : 0;
                    if (diff < bestDiff) { best = it; bestDiff = diff; }
                }
                if (!best && list.length > 0) best = list[0];
                root.handle(best, root.pendingKey, online);
            }
        }
    }
}

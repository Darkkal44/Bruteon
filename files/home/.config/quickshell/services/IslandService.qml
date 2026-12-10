pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string dataDir: home + "/.config/quickshell/data/"

    function short(s, n) {
        s = (s || "").trim();
        return s.length > n ? s.slice(0, n - 1) + "…" : s;
    }

    // Notices
    property var queue: []
    property var current: null
    property bool onScreen: false

    function allowed(k) {
        if (k === "power") return Settings.islandBattery;
        if (k === "upgrade") return Settings.islandUpdates;
        if (k === "day" || k.startsWith("task:")) return Settings.islandReminders;
        if (k.startsWith("dl")) return Settings.islandDownloads;
        return true;
    }

    property var lastPushed: ({})
    readonly property var cooldowns: ({ power: 20000 })

    function priorityOf(n) {
        if (n.priority !== undefined) return n.priority;
        if (n.alert) return 2;
        if (n.key === "day" || n.key.startsWith("dlfail")) return 0;
        return 1;
    }

    function lifetime(p) {
        return p >= 2 ? 0 : p === 1 ? 120000 : 20000;
    }

    function mergeGroup(n) {
        var old = current && current.group === n.group ? current : queue.find(q => q.group === n.group);
        if (!old) {
            n.count = 1;
            n.names = [n.name];
            return n;
        }
        var names = (old.names || [old.name]).concat([n.name]);
        var m = Object.assign({}, n, { key: n.group + ":batch", count: names.length, names: names });
        m.title = names.length + " " + n.groupTitle;
        m.subtitle = short(names.slice(-2).join(", "), 30);
        queue = queue.filter(q => q.group !== n.group);
        return m;
    }

    function push(n) {
        if (!allowed(n.key)) return;
        var now = Date.now();
        var wait = cooldowns[n.key];
        if (wait && !n.alert && lastPushed[n.key] && now - lastPushed[n.key] < wait) return;
        lastPushed[n.key] = now;
        n.priority = priorityOf(n);
        n.born = now;
        if (n.ttl === undefined) n.ttl = lifetime(n.priority);
        if (n.group) n = mergeGroup(n);
        if (current && (current.key === n.key || (n.group && current.group === n.group))) {
            n.priority = Math.max(n.priority, current.priority);
            current = n;
            hold.restart();
            return;
        }
        if (current && n.priority >= 2 && current.priority < n.priority) {
            queue = [current].concat(queue.filter(q => q.key !== n.key));
            current = n;
            hold.restart();
            return;
        }
        queue = queue.filter(q => q.key !== n.key).concat([n]);
        advance();
    }

    function advance() {
        if (current) return;
        var now = Date.now();
        queue = queue.filter(q => !q.ttl || now - q.born < q.ttl);
        if (queue.length === 0) return;
        var best = 0;
        for (var i = 1; i < queue.length; i++)
            if (queue[i].priority > queue[best].priority) best = i;
        var pick = queue[best];
        queue = queue.filter((q, i) => i !== best);
        current = pick;
    }

    function dismiss() {
        current = null;
        Qt.callLater(advance);
    }

    function activate() {
        var n = current;
        if (!n) return;
        dismiss();
        if (n.run) n.run();
    }

    Timer {
        id: hold
        interval: 5000
        running: root.current !== null && root.onScreen
        onTriggered: root.dismiss()
    }

    // Battery
    property int battery: -1
    property bool plugged: true
    readonly property bool batteryLow: battery >= 0 && !plugged && battery <= 20
    property int warned: 101

    function batteryIcon(level, charging) {
        if (charging) return "󰂄";
        var icons = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return icons[Math.max(0, Math.min(10, Math.round(level / 10)))];
    }

    function onBattery(level, isPlugged) {
        var first = battery < 0;
        var changed = isPlugged !== plugged;
        battery = level;
        plugged = isPlugged;
        if (isPlugged) {
            warned = 101;
            if (!first && changed) push({ key: "power", icon: batteryIcon(level, true), title: "Charging", subtitle: level + "% battery" });
            return;
        }
        var step = level <= 10 ? 10 : level <= 20 ? 20 : 101;
        if (step < warned) {
            warned = step;
            push({ key: "power", icon: batteryIcon(level, false), alert: true, title: step === 10 ? "Battery critical" : "Battery low", subtitle: level + "% left, plug in" });
        } else if (!first && changed) {
            push({ key: "power", icon: batteryIcon(level, false), title: "On battery", subtitle: level + "% left" });
        }
    }

    // Downloads
    property var downloads: []
    readonly property bool downloading: downloads.length > 0
    readonly property bool downloadsPaused: downloads.length > 0 && downloads.every(d => d.stalled)
    readonly property real downloadRatio: {
        var got = 0, total = 0;
        for (var i = 0; i < downloads.length; i++) {
            if (!downloads[i].total) return 0;
            got += downloads[i].size;
            total += downloads[i].total;
        }
        return total > 0 ? Math.min(1, got / total) : 0;
    }
    readonly property string downloadLabel: {
        if (!downloading) return "";
        var got = 0, total = 0;
        for (var i = 0; i < downloads.length; i++) {
            got += downloads[i].size;
            total += downloads[i].total || 0;
        }
        var s = downloadRatio > 0 ? String(Math.floor(downloadRatio * 100)).padStart(3) + "% of " + formatSize(total) : formatSize(got);
        if (downloads.length > 1) s = downloads.length + " · " + s;
        return downloadsPaused ? "Paused · " + s : s;
    }

    function formatSize(b) {
        if (b >= 1073741824) return (b / 1073741824).toFixed(2) + " GB";
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB";
        return Math.round(b / 1024) + " KB";
    }

    function openFolder(path) {
        Quickshell.execDetached(["xdg-open", path.slice(0, path.lastIndexOf("/")) || "/"]);
    }

    Process {
        id: watcher
        command: ["python3", root.home + "/.config/quickshell/scripts/island_watch.py"]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                try {
                    var e = JSON.parse(line);
                    if (e.type === "battery") root.onBattery(e.level, e.plugged);
                    else if (e.type === "downloads") root.downloads = e.active;
                    else if (e.type === "auth") root.onAuth(e.window, e.kind);
                    else if (e.type === "upgrade") {
                        root.upgradeWindow = e.window || [];
                        root.sysUpgrading = e.kind === "upgrade";
                        root.upgrade = e.quiet ? null : e;
                    }
                    else if (e.type === "upgraded") root.onUpgraded(e);
                    else if (e.type === "done") {
                        if (e.focused) return;
                        var path = e.path;
                        root.push({ key: "dl:" + path, group: "dl", groupTitle: "downloads finished", name: root.short(e.name, 24), icon: "󰄬", title: "Download finished", subtitle: root.short(e.name, 30), run: () => root.openFolder(path) });
                    }
                    else if (e.type === "failed") {
                        var failed = e.path;
                        root.push({ key: "dlfail:" + failed, icon: "󰅖", title: "Download stopped", subtitle: root.short(e.name, 30), run: () => root.openFolder(failed) });
                    }
                } catch (err) {}
            }
        }
        onExited: { root.upgrade = null; root.sysUpgrading = false; root.authWindow = []; retry.start(); }
    }

    Timer {
        id: retry
        interval: 5000
        onTriggered: watcher.running = true
    }

    // Upgrade
    property var upgrade: null
    property var upgradeWindow: []
    property var authWindow: []
    readonly property bool authNeeded: authWindow.length > 0

    function focusWindow(pids) {
        Quickshell.execDetached(["python3", home + "/.config/quickshell/scripts/focus_window.py"].concat(pids.map(String)));
    }

    property string authKind: "password"

    function onAuth(pids, kind) {
        authKind = kind || "password";
        authWindow = pids;
    }
    property bool sysUpgrading: false
    readonly property bool upgrading: upgrade !== null
    readonly property real upgradeRatio: {
        if (!upgrade || upgrade.stage === "build" || upgrade.stage === "verify") return 0;
        if (upgrade.stage === "hooks") return 1;
        if (upgrade.stage === "download") return Math.min(1, upgrade.got / upgrade.size);
        return upgrade.total > 0 ? Math.min(1, upgrade.done / upgrade.total) : 0;
    }
    readonly property string upgradeLabel: {
        if (!upgrade) return "";
        if (upgrade.stage === "install") return upgrade.total > 0 ? "Installing " + String(upgrade.done).padStart(String(upgrade.total).length) + "/" + upgrade.total : "Installing";
        if (upgrade.stage === "hooks") return "Finishing";
        if (upgrade.stage === "verify") return "Verifying";
        if (upgrade.stage === "download") return "Downloading " + (upgrade.got > 0 ? String(Math.floor(upgradeRatio * 100)).padStart(3) + "%" : formatSize(upgrade.size));
        if (upgrade.stage === "build") return "Building " + short(upgrade.package, 14);
        return "Preparing";
    }

    signal upgradeEnded()

    function onUpgraded(e) {
        upgrade = null;
        sysUpgrading = false;
        upgradeEnded();
        var name = e.kind === "upgrade" ? "Update" : "Install";
        var broken = e.broken || [];
        if (broken.length > 0 && !e.failed) push({ key: "upgrade", icon: "󰀦", alert: true, title: name + " incomplete", subtitle: short(broken.join(", "), 18) + " not installed" });
        else if (e.failed) push({ key: "upgrade", icon: "󰅖", alert: true, title: name + " failed", subtitle: "Check the terminal" });
        else if (e.count > 0 && !e.quiet) push({ key: "upgrade", icon: "󰄬", title: name + " finished", subtitle: (e.count === 1 ? short(e.package, 22) : e.count + " packages") + (e.reboot ? ", reboot soon" : "") });
    }

    // Upcoming
    property var tasks: []
    property var events: ({})
    property var told: ({})

    FileView {
        path: root.dataDir + "tasks.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.tasks = JSON.parse(text()).items || []; } catch (e) { root.tasks = []; } root.checkSoon(); }
    }

    FileView {
        path: root.dataDir + "events.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.events = JSON.parse(text()).events || {}; } catch (e) { root.events = {}; } root.checkSoon(); }
    }

    function checkSoon() {
        soon.restart();
    }

    function check() {
        var now = Date.now();
        for (var i = 0; i < tasks.length; i++) {
            var t = tasks[i];
            if (t.completed || !t.reminderTime) continue;
            var mins = Math.ceil((t.reminderTime - now) / 60000);
            var id = "task:" + t.tid + ":" + t.reminderTime;
            if (mins > 0 && mins <= 10 && !told[id]) {
                told[id] = true;
                push({ key: id, icon: "󰃰", title: short(t.text, 28), subtitle: "Due in " + mins + " min", run: () => AppState.tasksOpen = true });
            }
        }
        var d = new Date();
        var day = d.getFullYear() + "-" + d.getMonth() + "-" + d.getDate();
        var ev = events[day];
        if (ev && saved.dayTold !== day + ev.text) {
            saved.dayTold = day + ev.text;
            store.writeAdapter();
            push({ key: "day", icon: "󰸗", title: ev.text === "Marked" ? "Marked day" : short(ev.text, 28), subtitle: "On your calendar today", run: () => AppState.clockOpen = true });
        }
        reschedule();
    }

    function reschedule() {
        var now = Date.now();
        var next = now + 600000;
        for (var i = 0; i < tasks.length; i++) {
            var t = tasks[i];
            if (t.completed || !t.reminderTime) continue;
            var due = t.reminderTime - 600000;
            if (due > now && due < next) next = due;
            else if (t.reminderTime > now && t.reminderTime < next && !told["task:" + t.tid + ":" + t.reminderTime]) next = now + 30000;
        }
        var d = new Date();
        var midnight = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1).getTime();
        if (midnight < next) next = midnight;
        sched.interval = Math.max(1000, next - now + 500);
        sched.restart();
    }

    Timer {
        id: soon
        interval: 6000
        onTriggered: root.check()
    }

    Timer {
        id: sched
        interval: 60000
        onTriggered: root.check()
    }

    FileView {
        id: store
        path: root.dataDir + "island.json"
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: saved
            property string dayTold: ""
        }
    }
}

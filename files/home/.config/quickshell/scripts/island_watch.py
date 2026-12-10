#!/usr/bin/env python3
# Island watch
import ctypes
import glob
import json
import os
import re
import select
import struct
import subprocess
import threading
import time

HOME = os.path.expanduser("~")
POWER = os.environ.get("POWER_DIR", "/sys/class/power_supply")
PARTS = (".part", ".crdownload")
PROC = os.environ.get("PROC_DIR", "/proc")
LOG = os.environ.get("PACMAN_LOG", "/var/log/pacman.log")
LIMIT = int(os.environ.get("BIG_BYTES", 50 * 1000 * 1000))
CACHE = os.environ.get("CACHE_DIR", "/var/cache/pacman/pkg")
BROWSERS = ("firefox", "chromium", "chrome", "brave", "vivaldi", "zen", "librewolf", "floorp", "opera", "edge")
WATCHED = ("sudo", "pacman", "yay", "paru", "makepkg")
STALL = 8
GIVE_UP = 300
SCAN = {}
CHANGES = (" upgraded ", " installed ", " reinstalled ", " downgraded ")
MOVED_FROM, MOVED_TO, CREATE, DELETE = 0x40, 0x80, 0x100, 0x200


# Folder
def folder():
    try:
        with open(os.path.join(HOME, ".config/user-dirs.dirs")) as f:
            for line in f:
                if line.startswith("XDG_DOWNLOAD_DIR="):
                    path = line.split("=", 1)[1].strip().strip('"').replace("$HOME", HOME)
                    if os.path.isdir(path) and path.rstrip("/") != HOME:
                        return path
    except OSError:
        pass
    return os.path.join(HOME, "Downloads")


def refresh():
    global SCAN
    found = {}
    for entry in glob.iglob(PROC + "/[0-9]*"):
        name = read(entry + "/comm")
        if name in WATCHED:
            found.setdefault(name, []).append(entry)
    SCAN = found


def browser_focused():
    try:
        out = subprocess.run(["hyprctl", "activewindow", "-j"], capture_output=True, text=True, timeout=2).stdout
        cls = (json.loads(out).get("class") or "").lower()
    except (OSError, subprocess.SubprocessError, ValueError):
        return False
    return any(b in cls for b in BROWSERS)


def read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ""


# Battery
def battery():
    for b in sorted(glob.glob(POWER + "/BAT*")):
        level = read(b + "/capacity")
        if not level.isdigit():
            continue
        mains = [read(p + "/online") for p in glob.glob(POWER + "/A*")]
        plugged = "1" in mains if mains else read(b + "/status") != "Discharging"
        return {"type": "battery", "level": int(level), "plugged": plugged}
    return None


# Downloads
TOTALS = {}


def query_copy(db, sql, args):
    import shutil
    import sqlite3
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        try:
            for ext in ("", "-wal"):
                if os.path.exists(db + ext):
                    shutil.copy(db + ext, os.path.join(tmp, "db" + ext))
            con = sqlite3.connect(os.path.join(tmp, "db"))
            try:
                return con.execute(sql, args).fetchone()
            finally:
                con.close()
        except Exception:
            return None


def browser_total(path):
    uri = "file://" + path
    for db in glob.glob(HOME + "/.config/mozilla/firefox/*/places.sqlite") + glob.glob(HOME + "/.mozilla/firefox/*/places.sqlite"):
        row = query_copy(db, "SELECT p.url FROM moz_annos n JOIN moz_anno_attributes a ON a.id = n.anno_attribute_id JOIN moz_places p ON p.id = n.place_id WHERE a.name = 'downloads/destinationFileURI' AND n.content = ? ORDER BY n.dateAdded DESC LIMIT 1", (uri,))
        if row and row[0].startswith(("http://", "https://")):
            size = remote_size(row[0])
            if size:
                return size
    for db in glob.glob(HOME + "/.config/*/*/History") + glob.glob(HOME + "/.config/BraveSoftware/*/*/History"):
        row = query_copy(db, "SELECT total_bytes FROM downloads WHERE target_path = ? ORDER BY start_time DESC LIMIT 1", (path,))
        if row and row[0] and row[0] > 0:
            return int(row[0])
    return 0


def lookup(path):
    for _ in range(3):
        total = browser_total(path)
        if total:
            TOTALS[path] = total
            return
        time.sleep(3)


def downloads(root):
    out = []
    try:
        with os.scandir(root) as it:
            for e in it:
                if not e.name.endswith(PARTS):
                    continue
                st = e.stat()
                age = time.time() - st.st_mtime
                if age < GIVE_UP:
                    name = e.name.rsplit(".", 1)[0]
                    tag = re.match(r"^(.*)\.[A-Za-z0-9]{8}(\.[^.]+)?$", name)
                    if tag and os.path.exists(os.path.join(root, tag.group(1) + (tag.group(2) or ""))):
                        name = tag.group(1) + (tag.group(2) or "")
                    path = os.path.join(root, name)
                    if path not in TOTALS:
                        TOTALS[path] = 0
                        threading.Thread(target=lookup, args=(path,), daemon=True).start()
                    total = TOTALS.get(path, 0)
                    out.append({"name": name, "part": e.name, "size": st.st_size, "total": total if total >= st.st_size else 0, "stalled": age > STALL})
    except OSError:
        pass
    return sorted(out, key=lambda d: d["name"])


def emit(data):
    print(json.dumps(data), flush=True)


# Processes
def targets(args):
    out, skip = [], False
    for a in args:
        if skip:
            skip = False
        elif a in ("--config", "--dbpath", "--root", "--cachedir", "--logfile", "--gpgdir", "--hookdir", "--arch", "--sysroot", "--color", "--ask", "--ignore", "--assume-installed", "--overwrite"):
            skip = True
        elif a and not a.startswith("-"):
            out.append(a)
    return out


def classify(name, args):
    if "--dbpath" in args:
        return ""
    letters = "".join(a[1:] for a in args if a.startswith("-") and not a.startswith("--"))
    ops = [c for c in letters if c.isupper()]
    upgrade = "--sysupgrade" in args or "u" in letters
    if "U" in ops or "--upgrade" in args:
        return "install"
    if "S" in ops or "--sync" in args:
        if any(c in letters for c in "silgcp") or "--print" in args:
            return ""
        return "upgrade" if upgrade else "install" if targets(args) else ""
    if name == "pacman" or ops or "--version" in args or "--help" in args:
        return ""
    return "install" if targets(args) else "upgrade"


def processes():
    kind, building, command, owner = "", "", None, 0
    entries = [(n, e) for n in ("pacman", "yay", "paru", "makepkg") for e in SCAN.get(n, [])]
    for name, entry in sorted(entries, key=lambda x: int(os.path.basename(x[1]))):
        args = [a for a in read(entry + "/cmdline").split("\0")[1:] if a]
        if name == "makepkg":
            try:
                building = os.readlink(entry + "/cwd")
            except OSError:
                pass
            continue
        found = classify(name, args)
        if not found:
            continue
        if kind != "upgrade":
            kind = found
        if not owner or name in ("yay", "paru"):
            owner = int(os.path.basename(entry))
        if name == "pacman":
            command = args
    return kind, building, command, owner


def query(args):
    try:
        out = subprocess.run(["pacman"] + args, capture_output=True, text=True, timeout=10)
    except (OSError, subprocess.SubprocessError):
        return []
    return [line for line in out.stdout.splitlines() if line and "[ignored]" not in line]


def expected(command):
    if not command:
        return 0
    names = targets(command)
    if classify("pacman", command) == "upgrade":
        return len(query(["-Qu"]))
    files = [n for n in names if ".pkg.tar" in n]
    if files:
        return len(files)
    return len(query(["-Sp", "--print-format", "%n", "--"] + names)) if names else 0


# Windows
def parent(pid):
    fields = read("%s/%s/stat" % (PROC, pid)).rpartition(")")[2].split()
    return int(fields[1]) if len(fields) > 1 else 0


def lineage(pid):
    out = []
    while pid > 1 and pid not in out:
        out.append(pid)
        pid = parent(pid)
    return out


# Password
def prompts():
    sudos = SCAN.get("sudo", [])
    if not sudos:
        return []
    asking = {}
    parents = {parent(os.path.basename(e)) for e in glob.iglob(PROC + "/[0-9]*")}
    for entry in sudos:
        pid = os.path.basename(entry)
        args = [a for a in read(entry + "/cmdline").split("\0")[1:] if a]
        if "-n" in args or "--non-interactive" in args:
            continue
        tools = ("pacman", "yay", "paru", "makepkg")
        if any(os.path.basename(a) in tools for a in args) or read("%s/%d/comm" % (PROC, parent(pid))) in tools:
            asking[int(pid)] = True
    return [pid for pid in asking if pid not in parents]


# Prompts
IDLE = {}


def stat(pid):
    fields = read("%s/%s/stat" % (PROC, pid)).rpartition(")")[2].split()
    return fields if len(fields) > 12 else None


def prompt_waiting():
    tools = {}
    for name in ("pacman", "yay", "paru", "makepkg"):
        for entry in SCAN.get(name, []):
            tools[int(os.path.basename(entry))] = entry
    if not tools:
        IDLE.clear()
        return []
    kids = {}
    info = {}
    for entry in glob.iglob(PROC + "/[0-9]*"):
        pid = int(os.path.basename(entry))
        f = stat(pid)
        if f:
            info[pid] = f
            kids.setdefault(int(f[1]), []).append(pid)
    now = time.time()
    roots = [p for p in tools if int(info.get(p, ["", "0"])[1]) not in tools]
    live = set()
    out = []
    for root in roots:
        f = info.get(root)
        if not f or f[4] == "0" or f[2] != f[5]:
            continue
        members, todo = {root}, [root]
        while todo:
            for k in kids.get(todo.pop(), []):
                if k not in members:
                    members.add(k)
                    todo.append(k)
        ticks = sum(int(info[m][11]) + int(info[m][12]) for m in members if m in info)
        busy = any(info[m][0] in "RD" for m in members if m in info)
        live.add(root)
        last = IDLE.get(root)
        if not last or last[0] != ticks or busy:
            IDLE[root] = (ticks, now)
        elif now - last[1] >= 3.0 and not out:
            out = lineage(root)
    for gone in [p for p in IDLE if p not in live]:
        del IDLE[gone]
    return out


# Size
def package_files(command):
    names = targets(command)
    if classify("pacman", command) == "upgrade":
        flags = ["-Sup"]
    elif names and not any(".pkg.tar" in n for n in names):
        flags = ["-Sp"]
    else:
        return {}
    out = {}
    for line in query(flags + ["--print-format", "%f %s", "--"] + names):
        part = line.split()
        if len(part) == 2 and part[1].isdigit() and int(part[1]):
            out[os.path.join(CACHE, part[0])] = int(part[1])
    return out


def sources(folder):
    arch = ("source", "source_" + os.uname().machine)
    out = []
    for line in read(os.path.join(folder, ".SRCINFO")).splitlines():
        key, _, value = line.strip().partition(" = ")
        if key not in arch:
            continue
        name, sep, url = value.partition("::")
        if not sep:
            name, url = os.path.basename(value.split("?")[0].split("#")[0]), value
        if url.startswith(("https://", "http://")) and name and "/" not in name:
            out.append((os.path.join(folder, name), url))
    return out


def remote_size(url):
    try:
        out = subprocess.run(["curl", "-sIL", "--max-time", "8", "--", url], capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.SubprocessError):
        return 0
    size, ok = 0, False
    for line in out.lower().splitlines():
        if line.startswith("http/"):
            ok, size = " 200" in line, 0
        elif ok and line.startswith("content-length:"):
            value = line.split(":", 1)[1].strip()
            size = int(value) if value.isdigit() else 0
    return size or ranged_size(url)


def ranged_size(url):
    try:
        out = subprocess.run(["curl", "-sL", "--max-time", "8", "-r", "0-0", "-D", "-", "-o", "/dev/null", "--", url], capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.SubprocessError):
        return 0
    size = 0
    for line in out.lower().splitlines():
        if line.startswith("content-range:") and "/" in line:
            value = line.rsplit("/", 1)[1].strip()
            size = int(value) if value.isdigit() else 0
    return size


def plan_sources(folder, since, plan):
    for path, url in sources(folder):
        try:
            if os.path.getmtime(path) < since:
                continue
        except OSError:
            pass
        size = remote_size(url)
        if size:
            plan[path] = size


NET = {"base": 0}


def rx():
    total = 0
    for entry in glob.iglob("/sys/class/net/*/statistics/rx_bytes"):
        if "/lo/" not in entry:
            try:
                total += int(read(entry) or 0)
            except ValueError:
                pass
    return total


def received(plan):
    got = 0
    for path, size in list(plan.items()):
        if os.path.isfile(path):
            got += size
            continue
        try:
            got += min(size, os.path.getsize(path + ".part"))
        except OSError:
            pass
    if got == 0 and plan:
        got = min(sum(plan.values()), int(max(0, rx() - NET["base"]) * 0.97))
    return got


def fetched(folder, since):
    total = 0
    try:
        with os.scandir(folder) as it:
            for e in it:
                if e.is_file() and ".pkg.tar" not in e.name:
                    st = e.stat()
                    if st.st_mtime >= since:
                        total += st.st_size
    except OSError:
        pass
    return total


# Builds
def unfinished(folders, installed):
    out = []
    for folder in folders:
        names = [line.split(" = ", 1)[1] for line in read(os.path.join(folder, ".SRCINFO")).splitlines() if line.startswith("pkgname = ")]
        if names and not installed.intersection(names):
            out.append(os.path.basename(folder))
    return sorted(out)


# Upgrade
class Upgrade:
    def __init__(self):
        self.reset()

    def reset(self):
        NET["base"] = rx()
        self.active = False
        self.offset = 0
        self.done = 0
        self.total = 0
        self.count = 0
        self.stage = "prepare"
        self.package = ""
        self.kernel = False
        self.failed = False
        self.kind = "install"
        self.guess = 0
        self.command = None
        self.gone = 0
        self.big = False
        self.checked = 0
        self.since = time.time() - 5
        self.packages = {}
        self.aur = {}
        self.folders = set()
        self.window = []
        self.installed = set()
        self.fresh = False

    def follow(self):
        try:
            with open(LOG, "rb") as f:
                f.seek(self.offset)
                data = f.read()
        except OSError:
            return
        end = data.rfind(b"\n") + 1
        self.offset += end
        for line in data[:end].decode(errors="replace").splitlines():
            if "[ALPM] transaction started" in line:
                self.stage = "install"
                self.done = 0
                self.total = self.guess
                self.fresh = True
            elif "[ALPM] transaction completed" in line:
                self.stage = "hooks"
            elif "[ALPM] transaction failed" in line or "[ALPM] transaction interrupted" in line:
                self.failed = True
            elif "[ALPM] " in line:
                rest = line.split("[ALPM]", 1)[1]
                if rest.startswith(CHANGES):
                    self.done += 1
                    self.count += 1
                    self.package = rest.split()[1]
                    self.installed.add(self.package)
                    self.kernel = self.kernel or self.package in ("linux", "linux-lts", "linux-zen", "linux-hardened", "systemd")

    def tick(self):
        kind, building, command, owner = processes()
        if not self.active:
            if not kind:
                return
            self.reset()
            self.active = True
            try:
                self.offset = os.path.getsize(LOG)
            except OSError:
                pass
        if owner:
            self.window = lineage(owner)
        if kind == "upgrade":
            self.kind = kind
        if command and command != self.command:
            self.command = command
            self.guess = expected(command)
            self.checked = 0
        if command and self.stage == "prepare" and time.time() - self.checked >= 4:
            self.checked = time.time()
            found = package_files(command)
            found.update({f: n for f, n in self.packages.items() if os.path.isfile(f)})
            self.packages = found
        if building and building not in self.folders:
            self.folders.add(building)
            threading.Thread(target=plan_sources, args=(building, self.since, self.aur), daemon=True).start()
        plan = {**self.packages, **self.aur}
        size = sum(plan.values())
        if not self.big:
            self.big = size > LIMIT or bool(building) and fetched(building, self.since) > LIMIT
        self.follow()
        if self.fresh:
            self.fresh = False
            if self.command and classify("pacman", self.command) == "upgrade" and self.stage == "install":
                self.total = max(self.total, self.done + len(query(["-Qu"])))
        if not kind and not building:
            self.gone += 1
            if self.gone < 3:
                return
            emit({"type": "upgraded", "broken": unfinished(self.folders, self.installed), "kind": self.kind, "package": self.package, "count": self.count, "reboot": self.kernel, "failed": self.failed, "quiet": not self.big})
            self.reset()
            return
        self.gone = 0
        if not self.big:
            return {"type": "upgrade", "kind": self.kind, "quiet": True, "window": self.window}
        got = received(plan)
        stage = self.stage
        if stage != "install":
            if got < size:
                stage = "download"
            elif building:
                stage = "build"
            elif stage == "prepare" and size:
                stage = "verify"
        return {"type": "upgrade", "window": self.window, "got": got, "size": size, "kind": self.kind, "stage": stage, "done": self.done, "total": max(self.total, self.done) if self.total else 0, "package": os.path.basename(building) if stage == "build" else self.package}


# Waiting
def wait(fds, seconds):
    p = select.poll()
    for fd in fds:
        p.register(fd, select.POLLIN)
    p.register(1, 0)
    ready = p.poll(None if seconds is None else seconds * 1000)
    if any(f == 1 for f, _ in ready):
        raise SystemExit
    return {f for f, _ in ready}


def power_events():
    try:
        proc = subprocess.Popen(["udevadm", "monitor", "--udev", "--subsystem-match=power_supply"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    except OSError:
        return None
    os.set_blocking(proc.stdout.fileno(), False)
    return proc


# Main
def main():
    root = folder()
    libc = ctypes.CDLL(None, use_errno=True)
    fd = libc.inotify_init1(os.O_NONBLOCK)
    libc.inotify_add_watch(fd, root.encode(), MOVED_FROM | MOVED_TO | CREATE | DELETE)
    udev = power_events()
    watching = [fd] + ([udev.stdout.fileno()] if udev else [])
    moving = {}
    tracked = {}
    last_bat = None
    last_dl = []
    upgrade = Upgrade()
    last_up = None
    seen = {}
    last_auth = ([], "")
    bat_read = 0
    dl_dirty = True
    bat_dirty = True
    while True:
        refresh()
        found = prompts()
        seen = {pid: seen.get(pid, time.time()) for pid in found}
        auth = next((lineage(pid) for pid, since in seen.items() if time.time() - since >= 1.2), [])
        kind = "password"
        if not auth:
            auth = prompt_waiting()
            kind = "input"
        if auth:
            NET["base"] = rx()
        if (auth, kind if auth else "") != last_auth:
            emit({"type": "auth", "window": auth, "kind": kind})
            last_auth = (auth, kind if auth else "")
        up = upgrade.tick()
        if up and up != last_up:
            emit(up)
        last_up = up
        if bat_dirty or time.time() - bat_read >= 30:
            bat = battery()
            bat_read = time.time()
            bat_dirty = False
            if bat and bat != last_bat:
                emit(bat)
                last_bat = bat
        if dl_dirty or last_dl:
            now = downloads(root)
            dl_dirty = False
            tracked = {d["part"]: d for d in now}
            if now != last_dl:
                emit({"type": "downloads", "active": now})
                last_dl = now
        else:
            now = last_dl
        ready = wait(watching, 1 if now or upgrade.active or seen else 2)
        if not ready:
            continue
        if udev and udev.stdout.fileno() in ready:
            try:
                os.read(udev.stdout.fileno(), 65536)
            except BlockingIOError:
                pass
            bat_dirty = True
        if fd not in ready:
            continue
        time.sleep(0.2)
        try:
            data = os.read(fd, 65536)
        except BlockingIOError:
            continue
        dl_dirty = True
        i = 0
        while i + 16 <= len(data):
            _, mask, cookie, size = struct.unpack_from("iIII", data, i)
            name = data[i + 16:i + 16 + size].split(b"\0")[0].decode(errors="replace")
            i += 16 + size
            if mask & MOVED_FROM and name.endswith(PARTS):
                moving[cookie] = name
            elif mask & MOVED_TO and moving.pop(cookie, None) and not name.endswith(PARTS):
                TOTALS.pop(os.path.join(root, name), None)
                emit({"type": "done", "name": name, "path": os.path.join(root, name), "focused": browser_focused()})
            elif mask & DELETE and name.endswith(PARTS):
                gone = tracked.pop(name, None)
                if gone and gone["size"] > 0:
                    TOTALS.pop(os.path.join(root, gone["name"]), None)
                    emit({"type": "failed", "name": gone["name"], "path": os.path.join(root, gone["name"])})


main()

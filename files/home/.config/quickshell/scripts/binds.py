#!/usr/bin/env python3
import json
import os
import re
import subprocess
import sys

CONF = os.path.expanduser("~/.config/hypr/hyprland.lua")
BIND = re.compile(r'^(\s*hl\.bind\(")([^"]+)(",\s*)(.*)$')
LOOP = re.compile(r'^\s*hl\.bind\("([^"]+)" \.\. i')
SECTION = re.compile(r"^--\s*(.+)$")

# Names
GLOBALS = {
    "wifi": "Wi-Fi menu", "bluetooth": "Bluetooth menu", "search": "App search",
    "wallpaper": "Wallpapers", "power": "Power menu", "clipboard": "Clipboard",
    "switcher": "Window switcher", "lock": "Lock screen", "capslock": "Caps Lock popup",
    "numlock": "Num Lock popup", "dashboard": "Dashboard", "settings": "Settings",
    "tasks": "Tasks", "notifications": "Notifications", "clock": "Calendar",
    "nowplaying": "Now playing",
}
EXEC = [
    ("alacritty", "Terminal"), ("Thunar", "File manager"), ("firefox", "Browser"),
    ("screenshot.sh region", "Screenshot area"), ("screenshot.sh", "Screenshot"),
    ("record-region", "Record area"), ("hypr-record", "Record screen"),
    ("set-volume -l", "Volume up"), ("5%-\"", "Volume down"), ("set-mute @DEFAULT_AUDIO_SOURCE@", "Mic mute"), ("set-mute", "Mute"),
    ("set 5%+", "Brightness up"), ("set 5%-", "Brightness down"),
]
DIRS = {"l": "left", "r": "right", "u": "up", "d": "down"}


def label(action):
    m = re.search(r'global\("quickshell:(\w+)"\)', action)
    if m:
        return GLOBALS.get(m.group(1), m.group(1).title())
    if "exec_cmd" in action:
        for needle, name in EXEC:
            if needle in action:
                return name
        m = re.search(r'exec_cmd\("([^" ]+)', action)
        return "Run " + os.path.basename(m.group(1)) if m else "Run command"
    m = re.search(r'focus\(\{ direction = "(\w)"', action)
    if m:
        return "Focus " + DIRS.get(m.group(1), m.group(1))
    if "window.close" in action:
        return "Close window"
    if "fullscreen" in action:
        return "Fullscreen"
    if "window.drag" in action:
        return "Move window"
    if "window.resize" in action:
        return "Resize window"
    if action.startswith("function"):
        return "Float and center"
    return action.split("(")[0].replace("hl.dsp.", "")


def read():
    with open(CONF) as f:
        return f.read().split("\n")


def listing():
    out, section, span = [], "", "1–9"
    for i, line in enumerate(read()):
        f = re.match(r"^\s*for i = (\d+), (\d+) do", line)
        if f:
            span = f.group(1) + "–" + f.group(2)
        s = SECTION.match(line)
        if s and not line.startswith("-- Screens"):
            section = s.group(1)
        m = BIND.match(line)
        if m:
            fixed = "mouse = true" in m.group(4) or "_Lock" in m.group(2)
            out.append({"line": i, "keys": m.group(2), "label": label(m.group(4)), "section": section, "fixed": fixed})
        loop = LOOP.match(line)
        if loop:
            name = "Move to workspace" if "window.move" in line else "Go to workspace"
            out.append({"line": i, "keys": loop.group(1) + span, "label": name, "section": section, "fixed": True})
    print(json.dumps(out))


def norm(k):
    return "+".join(sorted(p.strip().upper() for p in k.split("+")))


def set_keys(line, keys):
    lines = read()
    m = BIND.match(lines[line]) if 0 <= line < len(lines) else None
    if not m:
        print(json.dumps({"ok": False, "error": "Bind moved, reopen"}))
        return
    for i, other in enumerate(lines):
        o = BIND.match(other)
        if o and i != line and norm(o.group(2)) == norm(keys):
            print(json.dumps({"ok": False, "error": "Used by " + label(o.group(4))}))
            return
    lines[line] = m.group(1) + keys + m.group(3) + m.group(4)
    tmp = CONF + ".tmp"
    with open(tmp, "w") as f:
        f.write("\n".join(lines))
    os.replace(tmp, CONF)
    subprocess.run(["hyprctl", "reload"], capture_output=True)
    print(json.dumps({"ok": True}))


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "set":
        set_keys(int(sys.argv[2]), sys.argv[3])
    else:
        listing()

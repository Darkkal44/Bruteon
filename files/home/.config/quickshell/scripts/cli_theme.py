#!/usr/bin/env python3
# Cli theme
import colorsys
import json
import os
import re
import signal
import sys

from gtk_theme import COLORS, HOME, hexa, mix, pop, rgb, write

CAVA = os.path.join(HOME, ".config/cava/config")
ORDER = ("rose", "peach", "lavender", "yellow", "mint")


# Accents
def accents(p, mode):
    if mode == "dark":
        return [pop(p[k]) for k in ORDER]
    out = []
    for k in ORDER:
        h, l, s = colorsys.rgb_to_hls(*rgb(p[k]))
        out.append(hexa(colorsys.hls_to_rgb(h, min(l, 0.66), min(0.75, s + 0.04))))
    return out


# Cava
def cava(p, mode):
    try:
        text = open(CAVA).read()
    except OSError:
        return
    cols = accents(p, mode)
    block = ["[color]", "background = default", "gradient = 0", "horizontal_gradient = 1"]
    block += ["horizontal_gradient_color_%d = '%s'" % (i + 1, c) for i, c in enumerate(cols)]
    section = "\n".join(block) + "\n\n"
    found = re.search(r"(?ms)^\[color\].*?(?=^\[|\Z)", text)
    if found:
        text = text[:found.start()] + section + text[found.end():]
    else:
        text = text.rstrip() + "\n\n" + section
    write(CAVA, text.rstrip() + "\n")
    reload_cava()


# Reload
def reload_cava():
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            if os.stat("/proc/" + pid).st_uid != os.getuid():
                continue
            args = open("/proc/%s/cmdline" % pid, "rb").read().split(b"\0")
            if os.path.basename(args[0]) == b"cava" and not any(a.startswith(b"/dev/fd") for a in args):
                os.kill(int(pid), signal.SIGUSR2)
        except (OSError, IndexError):
            pass


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "light"
    cava(json.load(open(COLORS)), mode)


if __name__ == "__main__":
    main()

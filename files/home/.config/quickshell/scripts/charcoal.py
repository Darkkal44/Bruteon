#!/usr/bin/env python3
# Charcoal files
import colorsys
import json
import os
import re
import sys

from gtk_theme import COLORS, charcoal, rgb, soften, write

TOKEN = re.compile(r"(#|rgb\()([0-9a-fA-F]{6})(?![0-9a-fA-F])")


# Neutral
def neutral(m):
    c = "#" + m.group(2)
    if colorsys.rgb_to_hls(*rgb(c))[1] >= 0.45:
        return m.group(0)
    return m.group(1) + soften(c, 0.7)[1:]


# Windows
def terminal(text, ch):
    text = re.sub(r"(\[colors\.primary\]\s*background = ')#\w{6}", r"\g<1>" + ch["win"], text)
    return re.sub(r"(\[colors\.cursor\]\s*text = ')#\w{6}", r"\g<1>" + ch["win"], text)


def windows(text, ch):
    for key, value in (("bar_color", "bar"), ("bar_color_inactive", "card"), ("surface", "win")):
        text = re.sub(r'(\b%s = "rgb\()\w{6}' % key, r"\g<1>" + ch[value][1:], text)
    extra = "".join('    %s = "rgb(%s)",\n' % (k, ch[v][1:]) for k, v in (("border", "outer"), ("shadow", "drop"), ("button", "edge")))
    return re.sub(r"\}\s*$", extra + "}\n", text)


def main():
    src, dst = sys.argv[1:3]
    with open(COLORS) as f:
        ch = charcoal(json.load(f))
    with open(src) as f:
        text = TOKEN.sub(neutral, f.read())
    name = os.path.basename(src)
    if name == "alacritty.toml":
        text = terminal(text, ch)
    elif name == "colors.lua":
        text = windows(text, ch)
    write(dst, text)


if __name__ == "__main__":
    main()

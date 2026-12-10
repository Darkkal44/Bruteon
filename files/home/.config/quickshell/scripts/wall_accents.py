#!/usr/bin/env python3
# Wall accents
import colorsys, json, subprocess, sys

img, path = sys.argv[1], sys.argv[2]
out = subprocess.run(["magick", img, "-resize", "200x200", "-colors", "24", "-format", "%c", "histogram:info:-"],
                     capture_output=True, text=True).stdout
bins = {}
for line in out.splitlines():
    if "#" not in line or ":" not in line:
        continue
    cnt = int(line.split(":")[0])
    h = line.split("#")[1][:6]
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    hh, s, v = colorsys.rgb_to_hsv(r, g, b)
    if s < 0.1 or v < 0.2:
        continue
    k = int(hh * 36) % 36
    w = cnt * s
    e = bins.setdefault(k, [0.0, 0.0, 0.0])
    e[0] += w
    e[1] += w * hh if abs(hh - (k + 0.5) / 36) < 0.5 else w * (k + 0.5) / 36
    e[2] += w * s
cols = []
for k, (w, hs, ss) in bins.items():
    cols.append((hs / w, ss / w, 1.0, w))

def pastel(hh, s, l=0.76):
    r, g, b = colorsys.hls_to_rgb(hh, l, min(0.75, max(0.45, s)))
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))

d = json.load(open(path))

def dist(a, b):
    x = abs(a - b) % 1
    return min(x, 1 - x)

total = sum(c[3] for c in cols) or 1
ranked = [c for c in sorted(cols, key=lambda c: -c[3]) if c[3] / total >= 0.03]
main = ranked[0][0] if ranked else colorsys.rgb_to_hsv(*(int(d["peach"][i:i + 2], 16) / 255 for i in (1, 3, 5)))[0]
hues = [main]
for c in ranked[1:]:
    if all(dist(c[0], h_) > 0.07 for h_ in hues):
        hues.append(c[0])
    if len(hues) == 4:
        break

# Warm accent
if len(hues) == 1:
    hues.append(next((w for w in (0.96, 0.05, 0.58) if dist(w, main) > 0.1), (main + 0.5) % 1))

n = len(hues)
tone = [0.77] * n
while len(hues) < 4:
    hues.append(hues[(len(hues) - n) % n])
    tone.append(0.67 if len(hues) <= n * 2 else 0.85)

sat = {round(h, 3): s_ for h, s_, v, n_ in cols}
for slot, i in zip(("peach", "mint", "lavender", "yellow"), range(4)):
    d[slot] = pastel(hues[i], max(0.58, sat.get(round(hues[i], 3), 0.62)), tone[i])
json.dump(d, open(path, "w"), indent=2)

# Terminal inks
import os, re
def ink(hex_):
    h = colorsys.rgb_to_hls(*(int(hex_[i:i + 2], 16) / 255 for i in (1, 3, 5)))[0]
    r, g, b = colorsys.hls_to_rgb(h, 0.36, 0.48)
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))

soft = "#" + "".join("%02x" % round(int(d["base"][i:i + 2], 16) + (255 - int(d["base"][i:i + 2], 16)) * 0.55) for i in (1, 3, 5))
m = {"red": ink("#ffb4ab"), "green": ink(d["mint"]), "yellow": ink(d["yellow"]), "blue": ink(d["lavender"]),
     "cyan": ink(d["lavender"]), "magenta": ink(d["peach"])}
dim = "#" + "".join("%02x" % round(int(d["ink"][i:i + 2], 16) * 0.55 + int(soft[i:i + 2], 16) * 0.45) for i in (1, 3, 5))

def block(name, black):
    return "[colors.%s]\nblack   = '%s'\nred     = '%s'\ngreen   = '%s'\nyellow  = '%s'\nblue    = '%s'\nmagenta = '%s'\ncyan    = '%s'\nwhite   = '%s'\n" % (
        name, black, m["red"], m["green"], m["yellow"], m["blue"], m["magenta"], m["cyan"], d["ink"])

def mixhex(a, b, k):
    return "#" + "".join("%02x" % round(int(a[i:i + 2], 16) * (1 - k) + int(b[i:i + 2], 16) * k) for i in (1, 3, 5))

def build(bg, fg, sel, black, white, dimblack, pal, extra):
    def blk(name, k):
        return "[colors.%s]\nblack   = '%s'\nred     = '%s'\ngreen   = '%s'\nyellow  = '%s'\nblue    = '%s'\nmagenta = '%s'\ncyan    = '%s'\nwhite   = '%s'\n" % (
            name, k, pal["red"], pal["green"], pal["yellow"], pal["blue"], pal["magenta"], pal["cyan"], white)
    t = ("# Alacritty colors\n[colors.primary]\nbackground = '%s'\nforeground = '%s'\n\n"
         "[colors.cursor]\ntext = '%s'\ncursor = '%s'\n\n"
         "[colors.selection]\ntext = '%s'\nbackground = '%s'\n\n") % (bg, fg, bg, fg, d["ink"], sel)
    t += blk("normal", black) + "\n" + blk("bright", dimblack)
    for i, c in enumerate(extra):
        t += "\n[[colors.indexed_colors]]\nindex = %d\ncolor = '%s'\n" % (16 + i, c)
    return t

fills = [d["peach"], d["mint"], d["lavender"], d["yellow"], d["rose"], d["container"]]
light = build(soft, d["ink"], d["peach"], d["ink"], d["ink"], dim, m, fills + [ink(c) for c in fills[:5]])
dbg = mixhex(d["surface"], d["surface_container"], 0.6)
dpal = {"red": d["rose"], "green": d["mint"], "yellow": d["yellow"], "blue": d["lavender"], "cyan": d["lavender"], "magenta": d["peach"]}
dfills = fills[:5] + [d["surface_variant"]]
dark = build(dbg, d["on_surface"], d["peach"], d["surface_variant"], d["on_surface"], d["outline"], dpal, dfills + fills[:5])

vdir = os.path.expanduser("~/.cache/matugen/variants")
for mode, txt in (("light", light), ("dark", dark)):
    try:
        os.makedirs(os.path.join(vdir, mode), exist_ok=True)
        tmp = os.path.join(vdir, mode, "alacritty.toml.tmp")
        open(tmp, "w").write(txt)
        os.replace(tmp, tmp[:-4])
    except OSError:
        pass

# Fetch config
RESET, BOLD = "\u001b[0m", "\u001b[1m"
L, R = chr(0xE0B6), chr(0xE0B4)

def fgi(n):
    return "\u001b[38;5;%dm" % n

def bgi(n):
    return "\u001b[48;5;%dm" % n

def pill(text, n):
    return fgi(n) + L + bgi(n) + "\u001b[30m" + BOLD + text + RESET + fgi(n) + R + RESET

rows = [("title", "user", 0xF0009), ("os", "os", 0xF08C7), ("kernel", "kernel", 0xF0322),
        ("wm", "wm", 0xF10AC), ("shell", "shell", 0xF024B), ("packages", "pkgs", 0xF03D6),
        ("uptime", "uptime", 0xF13AB), ("memory", "memory", 0xF035B)]
modules = ["break", {"type": "custom", "format": pill(" ARCH LINUX ", 16) + "   " + pill(" HYPRLAND ", 17)}, "break"]
for i, (typ, name, cp) in enumerate(rows):
    key = fgi(22 + i % 5) + chr(cp) + RESET + " " + BOLD + (" " + name).ljust(9) + RESET
    m_ = {"type": typ, "key": key}
    if typ == "memory":
        m_["format"] = "{1} / {2} (" + fgi(23) + BOLD + "{3}" + RESET + ")"
    modules.append(m_)
modules += ["break", {"type": "custom", "format": "  ".join(pill("   ", 16 + i) for i in range(6))}, "break"]
cfg = {"$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
       "logo": {"type": "none"},
       "display": {"separator": "  \u001b[90m›" + RESET + "  "},
       "modules": modules}
try:
    json.dump(cfg, open(os.path.expanduser("~/.config/fastfetch/config.jsonc"), "w"), indent=4, ensure_ascii=False)
except OSError:
    pass

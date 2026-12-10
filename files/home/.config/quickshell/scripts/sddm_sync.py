#!/usr/bin/env python3
import colorsys, fcntl, json, os, subprocess, sys

HOME = os.path.expanduser("~")
Q = os.path.join(HOME, ".config/quickshell")
LIVE = "/var/lib/bruteon"
REPO = os.path.join(HOME, "GitHub/qylock/themes/bruteon")


def target():
    paths = [a for a in sys.argv[1:] if not a.startswith("--")]
    if paths:
        return paths[0]
    for path in (LIVE, REPO):
        if os.path.isdir(path) and os.access(path, os.W_OK):
            return path
    sys.exit(0)


def load(path, fallback):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return fallback


def split(c):
    return tuple(int(c[i:i + 2], 16) / 255 for i in (1, 3, 5))


def join(rgb):
    return "#" + "".join("%02x" % round(v * 255) for v in rgb)


def tone(c, k, light):
    h, _, s = colorsys.rgb_to_hls(*split(c))
    return join(colorsys.hls_to_rgb(h, light, s * k))


def pop(c):
    h, l, s = colorsys.rgb_to_hls(*split(c))
    return join(colorsys.hls_to_rgb(h, min(0.78, max(0.68, l)), min(0.85, s * 1.15 + 0.05)))


def palette(p, dark):
    accents = ("peach", "rose", "mint", "lavender")
    if dark:
        c = {
            "base": tone(p["surface_container"], 0.35, 0.145),
            "container": tone(p["surface"], 0.35, 0.075),
            "ink": p["on_surface"],
            "line": tone(p["surface_variant"], 0.45, 0.31),
            "shadow": "#050403",
            **{k: pop(p[k]) for k in accents},
        }
    else:
        c = {"base": p["base"], "container": p["container"], "ink": p["ink"], "line": p["ink"], "shadow": p["ink"],
             **{k: p[k] for k in accents}}
    c["darkText"] = p["ink"]
    c["lightText"] = p["on_surface"]
    return c


def image(source, dest, size, kind, extra=()):
    if os.path.exists(dest) and os.stat(dest).st_mtime_ns > os.stat(source).st_mtime_ns:
        return
    temp = dest + ".tmp"
    subprocess.run(["magick", source + "[0]", "-resize", size + "^", "-gravity", "center", "-extent", size,
                    *extra, kind + ":" + temp], check=True)
    os.chmod(temp, 0o644)
    os.replace(temp, dest)


def main():
    out = target()
    lock = os.open(out, os.O_RDONLY)
    fcntl.flock(lock, fcntl.LOCK_EX)

    p = load(os.path.join(Q, "data/colors.json"), None)
    if p is None:
        sys.exit("no colors.json, set a wallpaper first")
    settings = load(os.path.join(Q, "data/settings.json"), {})
    try:
        with open(os.path.join(HOME, ".cache/quickshell/theme_mode")) as f:
            dark = f.read().strip() == "dark"
    except OSError:
        dark = settings.get("themeMode") == 1

    c = palette(p, dark)
    c["clock24"] = "true" if settings.get("clock24") else "false"

    wall = os.path.join(HOME, ".cache/current_wallpaper")
    if os.path.isfile(wall):
        image(wall, os.path.join(out, "bg.jpg"), "1920x1080", "jpg", ("-quality", "90"))
    c["background"] = "bg.jpg"

    avatar = os.path.join(Q, "assets/avatar.png")
    copy = os.path.join(out, "avatar.png")
    if os.path.isfile(avatar):
        if "--avatar" in sys.argv and os.path.exists(copy):
            os.remove(copy)
        image(avatar, copy, "256x256", "png")
        c["avatar"] = "avatar.png"
    else:
        c["avatar"] = ""

    conf = os.path.join(out, "theme.conf.user" if os.path.abspath(out) == LIVE else "theme.conf")
    with open(conf + ".tmp", "w") as f:
        f.write("[General]\n" + "".join("%s=%s\n" % kv for kv in c.items()))
    os.chmod(conf + ".tmp", 0o644)
    os.replace(conf + ".tmp", conf)
    print("synced", out)


main()

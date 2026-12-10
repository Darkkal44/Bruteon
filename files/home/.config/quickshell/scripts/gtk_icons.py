#!/usr/bin/env python3
# Folder icons
import hashlib
import json
import os
import shutil

HOME = os.path.expanduser("~")
ICONS = os.path.join(HOME, ".local/share/icons")

BACK = "M5 15q0-5 5-5h13q3 0 5 2l4 4h18q5 0 5 5v26q0 5-5 5H10q-5 0-5-5z"

# Emblems
EMBLEMS = {
    "documents": '<path d="M22 33h16M22 39h16M22 45h10"/>',
    "download": '<path d="M30 31v13M23 38l7 7 7-7"/>',
    "music": '<path d="M27 44V32l11-2v12"/><circle cx="24" cy="44" r="3"/><circle cx="35" cy="42" r="3"/>',
    "pictures": '<path d="M20 45l7-9 5 6 3-3 5 6z"/><circle cx="36" cy="33" r="2"/>',
    "videos": '<path d="M25 32l13 7-13 7z"/>',
    "templates": '<path d="M22 32h16v13H22zM22 37h16"/>',
    "publicshare": '<path d="M24 39l12-6M24 39l12 6"/><circle cx="23" cy="39" r="3"/><circle cx="37" cy="33" r="3"/><circle cx="37" cy="45" r="3"/>',
    "desktop": '<path d="M20 31h20v12H20zM30 43v4M25 47h10"/>',
    "home": '<path d="M20 38l10-8 10 8M23 37v10h14V37"/>',
    "remote": '<circle cx="30" cy="39" r="8"/><path d="M22 39h16M30 31q-8 8 0 16M30 31q8 8 0 16"/>',
}

NAMES = {
    "": ["folder", "inode-directory", "gtk-directory"],
    "documents": ["folder-documents"],
    "download": ["folder-download", "folder-downloads"],
    "music": ["folder-music"],
    "pictures": ["folder-pictures", "folder-images"],
    "videos": ["folder-videos", "folder-video"],
    "templates": ["folder-templates"],
    "publicshare": ["folder-publicshare"],
    "desktop": ["user-desktop"],
    "home": ["user-home", "folder-home", "go-home"],
    "remote": ["folder-remote"],
}


# Drawing
W = 2.2
OFF = 2.5


def folder(c, emblem="", front=None):
    front = front or c["folder"]
    art = ""
    if emblem:
        art = '<g transform="translate(0 -0.5)" fill="none" stroke="%s" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round">%s</g>' % (c["mark"], EMBLEMS[emblem])
    body = "M5 23h50v26q0 5-5 5H10q-5 0-5-5z"
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
        '<path d="%(back)s" transform="translate(%(off)s %(off)s)" fill="%(shadow)s" stroke="%(shadow)s" stroke-width="%(w)s" stroke-linejoin="round"/>'
        '<path d="%(back)s" fill="%(tab)s" stroke="%(line)s" stroke-width="%(w)s" stroke-linejoin="round"/>'
        '<path d="%(body)s" fill="%(front)s" stroke="%(line)s" stroke-width="%(w)s" stroke-linejoin="round"/>'
        '%(art)s</svg>'
    ) % dict(back=BACK, body=body, off=OFF, w=W, shadow=c["shadow"], tab=c["tab"], line=c["line"], front=front, art=art)


# Files
SHEET = "M12 7q0-4 4-4h22l14 14v36q0 4-4 4H16q-4 0-4-4z"
FOLD = "M38 3v10q0 4 4 4h10z"

GLYPHS = {
    "text": '<path d="M21 33h22M21 39h22M21 45h14"/>',
    "code": '<path d="M26 33l-7 7 7 7M38 33l7 7-7 7M34 31l-4 18"/>',
    "script": '<path d="M20 33l7 6-7 6M31 46h13"/>',
    "image": '<path d="M19 48l9-12 7 8 4-4 6 8z"/><circle cx="39" cy="31" r="3"/>',
    "video": '<path d="M25 31l17 9-17 9z"/>',
    "audio": '<path d="M28 46V32l15-3v14"/><circle cx="24" cy="46" r="4"/><circle cx="39" cy="43" r="4"/>',
    "archive": '<path d="M29 25h6M29 31h6M29 37h6"/><rect x="26" y="40" width="12" height="10" rx="2"/>',
    "pdf": '<path d="M19 47V33h4q5 0 0 7h-4M29 47V33h2q8 7 0 14zM41 47V33h6M41 40h4"/>',
    "binary": '<path d="M21 31h3v8M31 31h8v8h-8zM21 43h8v8h-8zM36 43h3v8"/>',
    "log": '<path d="M18 40h7l4-9 6 18 4-9h7"/>',
    "font": '<path d="M20 47l8-17 8 17M23 41h10M45 36v11M45 40q-7-4-7 2t7 2"/>',
    "sheet": '<path d="M19 31h26v18H19zM19 40h26M32 31v18"/>',
    "slides": '<path d="M19 30h26v15H19zM32 45v6M26 51h12M25 39l5-4 4 3 5-5"/>',
    "document": '<path d="M21 31h22M21 37h22M21 43h22M21 49h12"/>',
    "blank": "",
}

TYPES = [
    ("text", "tint", ["text-x-generic", "text-plain", "application-x-zerosize"]),
    ("document", "peach", ["x-office-document", "text-markdown", "application-rtf"]),
    ("code", "mint", ["text-x-script", "text-x-python", "text-x-csrc", "text-x-c++src", "text-x-chdr", "text-html", "application-json",
                      "application-xml", "text-xml", "text-css", "application-javascript", "text-x-qml", "text-x-lua", "application-toml",
                      "application-yaml", "application-x-yaml", "text-rust", "text-x-java"]),
    ("script", "mint", ["application-x-shellscript", "text-x-shellscript", "application-x-fishscript"]),
    ("image", "lavender", ["image-x-generic"]),
    ("video", "rose", ["video-x-generic"]),
    ("audio", "lavender", ["audio-x-generic"]),
    ("archive", "peach", ["package-x-generic", "application-zip", "application-x-tar", "application-x-compressed-tar",
                          "application-x-xz-compressed-tar", "application-x-zstd-compressed-tar", "application-gzip", "application-zstd",
                          "application-vnd.rar", "application-x-7z-compressed", "application-java-archive"]),
    ("pdf", "rose", ["application-pdf"]),
    ("binary", "tint", ["application-x-executable", "application-x-sharedlib", "application-x-pie-executable", "application-x-object"]),
    ("log", "mint", ["text-x-log"]),
    ("font", "peach", ["font-x-generic"]),
    ("sheet", "mint", ["x-office-spreadsheet", "text-csv"]),
    ("slides", "rose", ["x-office-presentation"]),
    ("blank", "tint", ["application-x-generic", "application-octet-stream", "unknown"]),
]


def wrap(body):
    return '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">%s</svg>' % body


def stroke(c, inner, width=3):
    return '<g fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round">%s</g>' % (c["mark"], width, inner)


def page(c, glyph, tone):
    return wrap(
        '<path d="%s" transform="translate(%s %s)" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (SHEET, OFF, OFF, c["shadow"], c["shadow"], W)
        + '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (SHEET, c[tone], c["line"], W)
        + '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (FOLD, c["paper"], c["line"], W)
        + stroke(c, GLYPHS[glyph])
    )


# Devices
def box(c, x, y, w, h, r, fill, extra=""):
    return ('<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % (x + OFF, y + OFF, w, h, r, c["shadow"], c["shadow"], W)
            + '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % (x, y, w, h, r, fill, c["line"], W) + extra)


def devices(c):
    drive = wrap(box(c, 6, 14, 48, 36, 7, c["tint"], '<path d="M6 36h48" stroke="%s" stroke-width="2.2"/>' % c["line"]
                     + '<circle cx="45" cy="43" r="3" fill="%s"/>' % c["mark"] + stroke(c, '<path d="M14 43h16"/>')))
    usb = wrap(box(c, 21, 5, 18, 16, 3, c["paper"]) + box(c, 13, 19, 34, 36, 8, c["lavender"], stroke(c, '<path d="M30 29v16M24 35l6-6 6 6"/>')))
    disc = wrap('<circle cx="32.5" cy="32.5" r="25" fill="%s"/><circle cx="30" cy="30" r="25" fill="%s" stroke="%s" stroke-width="2.2"/>'
                '<circle cx="30" cy="30" r="7" fill="%s" stroke="%s" stroke-width="2.2"/>' % (c["shadow"], c["lavender"], c["line"], c["paper"], c["line"]))
    screen = wrap(box(c, 5, 8, 50, 36, 6, c["front"]) + box(c, 20, 49, 20, 7, 3, c["tint"]))
    globe = wrap('<circle cx="32.5" cy="32.5" r="25" fill="%s"/><circle cx="30" cy="30" r="25" fill="%s" stroke="%s" stroke-width="2.2"/>' % (c["shadow"], c["mint"], c["line"])
                 + stroke(c, '<path d="M5 30h50M30 5q-26 25 0 50M30 5q26 25 0 50"/>'))
    phone = wrap(box(c, 17, 4, 26, 52, 7, c["lavender"], stroke(c, '<path d="M26 48h8"/>')))
    lid = box(c, 8, 11, 44, 9, 3, c["rose"]) + box(c, 22, 4, 16, 7, 3, c["paper"])
    trash = wrap(box(c, 13, 20, 34, 36, 6, c["rose"], stroke(c, '<path d="M23 30v17M30 30v17M37 30v17"/>')) + lid)
    full = wrap(box(c, 13, 20, 34, 36, 6, c["rose"], stroke(c, '<path d="M23 30v17M30 30v17M37 30v17"/>')) + box(c, 20, 3, 20, 12, 3, c["paper"]) + lid)
    return [
        (drive, ["drive-harddisk", "drive-harddisk-system", "drive-harddisk-root", "drive-multidisk", "drive-harddisk-solidstate"]),
        (usb, ["drive-removable-media", "drive-removable-media-usb", "drive-harddisk-usb", "media-removable", "media-flash"]),
        (disc, ["media-optical", "drive-optical", "media-cdrom"]),
        (screen, ["computer", "video-display"]),
        (globe, ["network-workgroup", "network-server", "folder-network"]),
        (phone, ["phone", "multimedia-player"]),
        (trash, ["user-trash"]),
        (full, ["user-trash-full"]),
    ]


# Badges
def badges(c):
    def badge(tone, glyph):
        return wrap('<circle cx="32.5" cy="32.5" r="27" fill="%s"/><circle cx="30" cy="30" r="27" fill="%s" stroke="%s" stroke-width="3.5"/>' % (c["shadow"], c[tone], c["line"])
                    + stroke(c, glyph, 6))

    return [
        (badge("peach", '<rect x="19" y="28" width="22" height="17" rx="3"/><path d="M23 28v-5q7-12 14 0v5"/>'), ["emblem-readonly", "emblem-locked"]),
        (badge("rose", '<path d="M20 20l20 20M40 20L20 40"/>'), ["emblem-unreadable", "emblem-nowrite", "emblem-noread", "emblem-error", "emblem-broken", "emblem-unmounted"]),
        (badge("mint", '<path d="M30 17v16M30 42v1"/>'), ["emblem-important", "emblem-warning"]),
        (badge("lavender", '<path d="M20 40l20-20M26 20h14v14"/>'), ["emblem-symbolic-link", "emblem-link"]),
    ]


def save(folder_path, files, art):
    os.makedirs(folder_path, exist_ok=True)
    for f in files:
        with open(os.path.join(folder_path, f + ".svg"), "w") as out:
            out.write(art)


# Aliases
RULES = [
    ("pdf", ("pdf",)),
    ("archive", ("zip", "-tar", "x-tar", "compress", "package", "archive", "rar", "-7z", "bzip", "-deb", "-rpm", "-xz", "zstd")),
    ("sheet", ("spreadsheet", "excel", "csv")),
    ("slides", ("presentation", "powerpoint")),
    ("script", ("shellscript", "x-fishscript", "x-sh", "x-shell")),
    ("log", ("text-x-log",)),
    ("code", ("python", "script", "json", "xml", "yaml", "toml", "x-c", "x-h", "html", "css", "java", "php", "perl", "ruby", "rust",
              "x-go", "x-lua", "qml", "sql", "x-diff", "x-patch", "makefile", "cmake")),
    ("document", ("document", "word", "rtf", "markdown", "epub", "ebook", "x-tex")),
    ("binary", ("executable", "sharedlib", "x-object", "octet", "x-pie", "firmware", "core")),
]


def classify(n):
    for prefix, kind in (("image-", "image"), ("video-", "video"), ("audio-", "audio"), ("font-", "font")):
        if n.startswith(prefix):
            return kind
    for kind, keys in RULES:
        if any(k in n for k in keys):
            return kind
    return "text" if n.startswith("text-") else "blank"


def aliases(dest):
    found = set()
    for theme in ("Papirus", "Papirus-Dark", "Papirus-Light", "Adwaita"):
        for size in ("64x64", "48x48", "scalable"):
            d = os.path.join("/usr/share/icons", theme, size, "mimetypes")
            if os.path.isdir(d):
                found.update(f.rsplit(".", 1)[0] for f in os.listdir(d) if f.endswith((".svg", ".png")))
    canon = {glyph: files[0] for glyph, _, files in TYPES}
    for n in found:
        if n.endswith("-symbolic") or not n.startswith(("application-", "text-", "image-", "video-", "audio-", "font-", "x-office-", "package-")):
            continue
        path = os.path.join(dest, n + ".svg")
        if not os.path.exists(path):
            os.symlink(canon[classify(n)] + ".svg", path)


# Build
def build(mode, colors):
    name = "Brutal-" + mode
    parent = "Papirus-Dark" if mode == "dark" else "Papirus-Light"
    if not os.path.isdir(os.path.join("/usr/share/icons", parent)):
        parent = "Adwaita"
    root = os.path.join(ICONS, name)
    stamp = hashlib.sha1((json.dumps(colors, sort_keys=True) + parent + str(os.path.getmtime(__file__))).encode()).hexdigest()
    marker = os.path.join(root, ".stamp")
    if os.path.isfile(marker) and open(marker).read() == stamp:
        return
    tmp = root + ".tmp"
    shutil.rmtree(tmp, ignore_errors=True)
    places = os.path.join(tmp, "places")
    os.makedirs(places)
    for emblem, files in NAMES.items():
        art = folder(colors, emblem)
        for f in files:
            with open(os.path.join(places, f + ".svg"), "w") as out:
                out.write(art)
    for f in ("folder-open", "folder-drag-accept"):
        with open(os.path.join(places, f + ".svg"), "w") as out:
            out.write(folder(colors, "", colors["paper"]))
    for glyph, tone, files in TYPES:
        save(os.path.join(tmp, "mimetypes"), files, page(colors, glyph, tone))
    aliases(os.path.join(tmp, "mimetypes"))
    for art, files in devices(colors):
        save(os.path.join(tmp, "places" if files[0].startswith("user-") else "devices"), files, art)
    for art, files in badges(colors):
        save(os.path.join(tmp, "emblems"), files, art)
    contexts = {"places": "Places", "mimetypes": "MimeTypes", "devices": "Devices", "emblems": "Emblems"}
    with open(os.path.join(tmp, "index.theme"), "w") as out:
        out.write("[Icon Theme]\nName=%s\nInherits=%s,Adwaita,hicolor\nDirectories=%s\n" % (name, parent, ",".join(contexts)))
        for d, context in contexts.items():
            out.write("\n[%s]\nContext=%s\nSize=64\nMinSize=8\nMaxSize=512\nType=Scalable\n" % (d, context))
    with open(os.path.join(tmp, ".stamp"), "w") as out:
        out.write(stamp)
    old = root + ".old"
    shutil.rmtree(old, ignore_errors=True)
    if os.path.isdir(root):
        os.rename(root, old)
    os.rename(tmp, root)
    shutil.rmtree(old, ignore_errors=True)

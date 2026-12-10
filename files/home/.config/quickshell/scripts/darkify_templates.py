#!/usr/bin/env python3
# Dark templates
import os, re, sys

SRC = os.path.expanduser("~/.config/matugen/templates")
DST = os.path.join(SRC, "dark")
FILES = ["colors.fish", "starship.toml", "colors.conf", "colors.lua", "nvim_template.lua"]

ROLE = {
    "surface": "on_surface",
    "on_surface": "surface_container",
    "on_surface_variant": "surface_container_high",
    "inverse_surface": "surface_container_lowest",
    "surface_container_lowest": "surface_container_low",
    "surface_container_high": "surface_container_highest",
    "outline_variant": "surface_container_highest",
    "primary_container": "primary",
    "secondary_container": "secondary",
    "tertiary_container": "tertiary",
    "error_container": "error",
    "on_primary_container": "primary_container",
    "on_secondary_container": "secondary_container",
    "on_tertiary_container": "tertiary_container",
    "on_error_container": "error_container",
    "on_primary": "primary_fixed_dim",
    "on_secondary": "secondary_fixed_dim",
    "on_tertiary": "tertiary_fixed_dim",
    "on_error": "error",
    "secondary_fixed_dim": "secondary_container",
    "primary_fixed_dim": "primary_container",
}

TOKEN = re.compile(r"\{\{\s*colors\.([a-z_]+)\.")

def darken(text):
    return TOKEN.sub(lambda m: "{{colors.%s." % ROLE.get(m.group(1), m.group(1)), text)

os.makedirs(DST, exist_ok=True)
for f in FILES:
    p = os.path.join(SRC, f)
    if not os.path.exists(p):
        continue
    out = darken(open(p).read())
    if f == "nvim_template.lua":
        out = out.replace('M.type = "light"', 'M.type = "dark"')
    open(os.path.join(DST, f), "w").write(out)
    print("dark/" + f)

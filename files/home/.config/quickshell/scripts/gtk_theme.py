#!/usr/bin/env python3
# Gtk theme
import colorsys
import json
import os
import re
import sys

import gtk_icons

HOME = os.path.expanduser("~")
COLORS = os.path.join(HOME, ".config/quickshell/data/colors.json")
THEMES = os.path.join(HOME, ".local/share/themes")


# Color
def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def hexa(c):
    return "#%02x%02x%02x" % tuple(round(max(0, min(1, v)) * 255) for v in c)


def mix(a, b, k):
    x, y = rgb(a), rgb(b)
    return hexa(tuple(x[i] + (y[i] - x[i]) * k for i in range(3)))


def pop(c):
    h, l, s = colorsys.rgb_to_hls(*rgb(c))
    return hexa(colorsys.hls_to_rgb(h, min(0.78, max(0.68, l)), min(0.85, s * 1.15 + 0.05)))


# Charcoal
def soften(c, k, l=None):
    h, light, s = colorsys.rgb_to_hls(*rgb(c))
    return hexa(colorsys.hls_to_rgb(h, light if l is None else l, s * k))


def tint(p, light, sat):
    h = colorsys.rgb_to_hls(*rgb(p["primary"]))[0]
    return hexa(colorsys.hls_to_rgb(h, light, sat))


def charcoal(p):
    return {
        "panel": tint(p, 0.07, 0.22),
        "view": tint(p, 0.09, 0.22),
        "win": tint(p, 0.11, 0.22),
        "card": tint(p, 0.145, 0.22),
        "bar": tint(p, 0.188, 0.22),
        "edge": "#04060a",
        "outer": "#04060a",
        "drop": "#050403",
    }


# Palette
def palette(p, mode):
    if mode == "dark":
        ch = charcoal(p)
        base = ch["card"]
        panel = ch["win"]
        return {
            "panel": panel,
            "card": base,
            "view": ch["view"],
            "hover": mix(base, p["on_surface"], 0.08),
            "ink": p["on_surface"],
            "dim": mix(p["on_surface"], panel, 0.4),
            "line": ch["edge"],
            "shadow": ch["drop"],
            "edge": ch["edge"],
            "accent": pop(p["peach"]),
            "onaccent": p["ink"],
            "danger": pop(p["rose"]),
        }
    return {
        "panel": p["base"],
        "card": p["base"],
        "view": mix(p["base"], "#ffffff", 0.35),
        "hover": mix(p["base"], p["container"], 0.6),
        "ink": p["ink"],
        "dim": mix(p["ink"], p["base"], 0.35),
        "line": p["ink"],
        "shadow": p["ink"],
        "edge": p["ink"],
        "accent": p["peach"],
        "onaccent": p["ink"],
        "danger": p["rose"],
    }


# Shared
def selection(c, p):
    c["sel"] = mix(c["accent"], p["ink"], 0.46)
    c["onsel"] = "#ffffff"
    return c


def defines(c):
    names = {
        "theme_bg_color": "panel", "theme_fg_color": "ink", "theme_base_color": "view", "theme_text_color": "ink",
        "theme_selected_bg_color": "accent", "theme_selected_fg_color": "onaccent", "borders": "edge",
        "window_bg_color": "panel", "window_fg_color": "ink", "view_bg_color": "view", "view_fg_color": "ink",
        "headerbar_bg_color": "panel", "headerbar_fg_color": "ink", "sidebar_bg_color": "panel", "sidebar_fg_color": "ink",
        "card_bg_color": "card", "card_fg_color": "ink", "popover_bg_color": "card", "popover_fg_color": "ink",
        "dialog_bg_color": "panel", "dialog_fg_color": "ink", "accent_bg_color": "accent", "accent_fg_color": "onaccent",
        "accent_color": "accent",
    }
    return "".join("@define-color %s %s;\n" % (k, c[v]) for k, v in names.items())


GTK3 = """
* { outline-color: alpha(@accent, 0.6); -gtk-icon-shadow: none; text-shadow: none; transition: none; }

window, .background, dialog, messagedialog { background-color: @panel; color: @ink; }
label:disabled, .dim-label { color: @dim; }

headerbar, .titlebar, menubar, toolbar, .toolbar, .primary-toolbar, actionbar > revealer > box, statusbar {
  background: @panel; color: @ink; border-color: @edge; box-shadow: none;
}
menubar { padding: 2px 4px; }
menubar > menuitem { border-radius: 6px; padding: 3px 8px; }
menubar > menuitem:hover { background: @hover; }
toolbar, .toolbar { padding: 4px 6px 7px 6px; }

button, toolbar button, headerbar button, .path-bar button {
  background: @card; color: @ink; border: 1.5px solid @line; border-radius: 6px;
  box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0; min-height: 22px;
}
button:hover, toolbar button:hover, headerbar button:hover { background: @hover; }
button:active, button:checked, .path-bar button:checked { background: @accent; color: @onaccent; box-shadow: 0 0 0 @shadow; }
button:checked label, button:checked image, button:active label, button:active image { color: @onaccent; }
button:disabled { background: transparent; border-color: @edge; box-shadow: none; color: @dim; }
button.flat, menubar button, row button, scrollbar button, .titlebutton { box-shadow: none; border-color: transparent; background: transparent; }
button.flat:hover, row button:hover { background: @hover; }

entry, spinbutton {
  background: @card; color: @ink; border: 1.5px solid @line; border-radius: 6px;
  box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0; caret-color: @ink;
}
entry:focus, spinbutton:focus { border-color: @line; box-shadow: 2px 2px 0 @shadow; }
window > frame > border { border-style: solid; border-color: @line; border-width: 2px 4px 4px 2px; border-radius: 10px; box-shadow: none; }
window > frame entry, window > frame entry:focus {
  border: none; box-shadow: none; background: transparent; margin: 0; min-height: 26px; padding: 0 8px;
}
entry image { color: @ink; }
spinbutton entry, spinbutton button { box-shadow: none; margin: 0; border-width: 0; }

.view, iconview, treeview.view, textview text, list, viewport.frame { background-color: @view; color: @ink; }
.sidebar, .sidebar .view, .sidebar treeview.view, placessidebar, placessidebar list, stacksidebar list {
  background-color: @panel; color: @ink;
}
.view:selected, iconview:selected, .view text selection, entry selection, textview text selection,
treeview.view:selected, row:selected, .sidebar .view:selected, .sidebar row:selected, placessidebar row:selected,
.view:selected:focus, treeview.view:selected:focus {
  background-color: @theme_selected_bg_color; color: @theme_selected_fg_color; border-radius: 6px;
}
row:selected label, row:selected image { color: @theme_selected_fg_color; }
row:hover { background-color: @hover; }
row:selected:hover { background-color: @theme_selected_bg_color; }
treeview.view header button {
  background: @panel; box-shadow: none; margin: 0; border-radius: 0; border-width: 0 1px 1.5px 0; border-color: @edge;
}

treeview.view header button, treeview.view header button label { color: @dim; }
treeview.view:selected, treeview.view:selected:focus, treeview.view:selected:backdrop, iconview:selected { border-radius: 0; }

button.suggested-action, headerbar button.suggested-action {
  background: @accent; color: @onaccent; border: 1.5px solid @line; border-radius: 6px;
  box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0; text-shadow: none; background-image: none;
}
button.suggested-action label, button.suggested-action image { color: @onaccent; }
button.suggested-action:hover { background: mix(@accent, @view, 0.25); }
button.suggested-action:active { box-shadow: 0 0 0 @shadow; }
button.suggested-action:disabled { background: transparent; color: @dim; border-color: @edge; box-shadow: none; }

paned > separator { background-color: transparent; background-image: none; }
separator { background-color: @edge; }
frame > border, .frame { border-color: @edge; }
scrolledwindow { border-color: @edge; }

popover, popover.background {
  background: @card; color: @ink; border: 1.5px solid @line; border-radius: 10px; padding: 5px;
}
decoration { border-radius: 10px; }
tooltip, tooltip.background { background: @card; color: @ink; border: 1.5px solid @line; border-radius: 6px; }
tooltip label { color: @ink; }

notebook > header { background: @panel; border-color: @edge; }
notebook > stack { background: @view; }
notebook > header tab { color: @dim; padding: 3px 10px; }
notebook > header tab:checked { color: @ink; box-shadow: inset 0 -3px @accent; }

check, radio { background: @card; border: 1.5px solid @line; box-shadow: none; color: @ink; }
check:checked, radio:checked { background: @accent; color: @onaccent; }
switch { background: @view; border: 1.5px solid @line; box-shadow: none; }
switch:checked { background: @accent; }
switch slider { background: @card; border: 1.5px solid @line; box-shadow: none; }
progressbar trough, levelbar trough, scale trough { background: @view; border: 1.5px solid @line; }
progressbar progress, scale highlight, levelbar block.filled { background: @accent; border-color: @line; }

scrollbar, scrollbar.overlay-indicator, scrollbar.overlay-indicator:not(.dragging):not(.hovering) {
  background: transparent; border: none; box-shadow: none;
}
scrollbar.vertical:dir(ltr), scrollbar.vertical:dir(rtl), scrollbar.horizontal, scrollbar trough, scrolledwindow junction {
  background-color: transparent; background-image: none; border: none; box-shadow: none;
}
scrollbar slider, scrollbar.overlay-indicator:not(.dragging):not(.hovering) slider {
  background: @accent; border: 1.5px solid @line; border-radius: 8px; margin: 3px; opacity: 1;
  min-width: 6px; min-height: 6px; box-shadow: none;
}
scrollbar.overlay-indicator.hidden, scrollbar.overlay-indicator.hidden slider { opacity: 0; }
scrollbar.vertical slider { min-height: 44px; }
scrollbar.horizontal slider { min-width: 44px; }
scrollbar slider:hover, scrollbar slider:active { background: mix(@accent, @ink, 0.18); min-width: 9px; min-height: 9px; }
scrollbar button { min-width: 0; min-height: 0; padding: 0; margin: 0; border: none; box-shadow: none; }

statusbar { border-top: 1.5px solid @edge; padding: 2px 8px; color: @dim; }
infobar > revealer > box { background: @card; color: @ink; }

window.popup, window.popup.background, .csd.popup, window.menu { background-color: transparent; }
.popup decoration, .csd.popup decoration, window.popup decoration,
menubar .csd.popup decoration, .thunar menubar .csd.popup decoration {
  border-radius: 11px; box-shadow: 5px 5px 0 0 @shadow; margin: 0;
}
tooltip.csd decoration, window.tooltip decoration { box-shadow: none; }

menu, .csd menu, .context-menu, .csd .context-menu {
  background-color: @card; border: 2px solid @line; border-radius: 11px; padding: 6px 0; margin: 0;
}
menubar > menuitem menu:dir(ltr), menubar > menuitem menu:dir(rtl),
.menubar > menuitem menu:dir(ltr), .menubar > menuitem menu:dir(rtl),
.csd menu:dir(ltr), .csd menu:dir(rtl) {
  border: 2px solid @line; border-radius: 11px; padding: 6px 0;
}
menu > menuitem, .context-menu > menuitem {
  margin: 1px 6px; padding: 5px 9px; min-height: 18px; border: 1.5px solid transparent; border-radius: 7px; color: @ink;
}
menu > menuitem > label, menu > menuitem > box > label, menu > menuitem > arrow, menu > menuitem > box > image { color: @ink; }
menu > menuitem > label > accelerator, menu > menuitem > box > label > accelerator, menu > menuitem > accelerator { color: @dim; }
menu > menuitem:hover { background-color: @accent; border-color: @line; color: @onaccent; }
menu > menuitem:hover > label, menu > menuitem:hover > box > label, menu > menuitem:hover > arrow, menu > menuitem:hover > box > image { color: @onaccent; }
menu > menuitem:hover > label > accelerator, menu > menuitem:hover > box > label > accelerator, menu > menuitem:hover > accelerator { color: alpha(@onaccent, 0.7); }
menu > menuitem:disabled { background-color: transparent; border-color: transparent; }
menu > menuitem:disabled > label, menu > menuitem:disabled > box > label, menu > menuitem:disabled > box > image,
menu > menuitem:disabled > label > accelerator { color: alpha(@ink, 0.36); }
menu > separator, menu > menuitem.separator, .context-menu > separator {
  background-color: alpha(@ink, 0.13); min-height: 1px; margin: 5px 12px; padding: 0; border: none;
}
menu menuitem check, menu menuitem radio {
  min-width: 13px; min-height: 13px; margin-right: 7px; background-image: none; background-color: transparent;
  border: 1.5px solid alpha(@ink, 0.4); box-shadow: none; color: @ink;
}
menu menuitem check { border-radius: 4px; }
menu menuitem radio { border-radius: 99px; }
menu menuitem check:checked, menu menuitem radio:checked { background-color: @accent; border-color: @line; color: @onaccent; }
menu menuitem:hover check, menu menuitem:hover radio { border-color: @onaccent; }
menu > arrow { background-color: transparent; border: none; color: @ink; min-height: 14px; }

.thunar toolbar, .thunar menubar, .thunar statusbar, .thunar .sidebar, .thunar .shortcuts-pane {
  border: none; box-shadow: none;
}
.thunar paned > separator { min-width: 6px; min-height: 6px; margin: 0; padding: 0; background: transparent; }
.thunar separator { background: transparent; }
.thunar frame > border, .thunar .frame { border: none; }

.thunar .shortcuts-pane, .thunar scrolledwindow.sidebar {
  background: @panel; border: none; border-top-width: 0; margin: 0 0 4px 8px; padding: 0;
}
.thunar .shortcuts-pane .view, .thunar .sidebar .view { background-color: @panel; }
.thunar .sidebar .view:selected, .thunar .shortcuts-pane .view:selected { background-color: @accent; color: @onaccent; }

.thunar notebook, .thunar notebook > stack { background: transparent; border: none; box-shadow: none; }
.thunar menu > separator, .thunar menubar menu > separator { background-color: alpha(@ink, 0.18); min-height: 1px; }

.thunar .standard-view {
  background: @view; border: none; border-radius: 10px; padding: 6px;
  margin: 3px 13px 9px 8px; box-shadow: 0 0 0 2px @line, 3px 3px 0 2px @shadow;
}
.thunar .standard-view scrolledwindow, .thunar .standard-view > scrolledwindow { border: none; box-shadow: none; }
.thunar .standard-view.scrollbars-junction, .thunar .standard-view junction, .thunar .standard-view .scrollbars-junction {
  background: transparent; border: none; border-radius: 0; box-shadow: none; margin: 0; padding: 0;
}
.thunar .standard-view .view { background-color: @view; }
.thunar .standard-view .view:selected { background-color: @theme_selected_bg_color; color: @theme_selected_fg_color; border-radius: 6px; }

.thunar, .thunar button, .thunar entry, .thunar label, .thunar .view, menu, menuitem, tooltip {
  font-family: "JetBrainsMono Nerd Font", monospace; font-size: 12px;
}

.thunar toolbar { padding: 8px 1px 9px 8px; }
.thunar toolbar button {
  background: @card; border: 1.5px solid @line; border-radius: 7px; box-shadow: 2px 2px 0 @shadow;
  margin: 0 5px 2px 0; padding: 4px 7px; min-width: 18px; min-height: 18px;
}
.thunar toolbar.horizontal:not(.inline-toolbar):not(.osd) > toolbutton > button.flat { margin: 0 10px 3px 0; }
.thunar toolbar button:hover { background: @accent; color: @onaccent; }
.thunar toolbar button:hover image { color: @onaccent; }
.thunar toolbar button:active { box-shadow: 0 0 0 @shadow; }
.thunar toolbar.horizontal:not(.inline-toolbar):not(.osd) > toolbutton > button.flat:active { margin: 2px 8px 1px 2px; }
.thunar toolbar button:disabled { background: @panel; border-color: @line; box-shadow: 2px 2px 0 @shadow; }
.thunar toolbar button:disabled image { color: alpha(@ink, 0.28); }
.thunar toolbar entry { min-height: 28px; border-width: 2px; border-color: @line; padding: 0 8px; margin-right: 8px; }
.thunar toolbar entry:focus { border-color: @accent; box-shadow: 2px 2px 0 @shadow; }
.thunar toolbar entry image.left { -gtk-icon-transform: scale(0); background-image: -gtk-icontheme("folder"); background-size: 16px 16px; background-repeat: no-repeat; background-position: center; }
.thunar .path-bar button { margin-right: 8px; }

.thunar menubar { padding: 3px 6px; }
.thunar menubar > menuitem { padding: 3px 9px; border: 1.5px solid transparent; }
.thunar menubar > menuitem:hover { background: @accent; color: @onaccent; border-color: @line; box-shadow: none; }
.thunar menubar > menuitem:hover > label { color: @onaccent; }

.thunar .shortcuts-pane .view, .thunar .sidebar .view {
  -GtkTreeView-vertical-separator: 9; -GtkTreeView-horizontal-separator: 4;
}
.thunar .sidebar .view:hover, .thunar .shortcuts-pane .view:hover { background-color: @hover; border-radius: 7px; }
.thunar .sidebar .view:selected, .thunar .shortcuts-pane .view:selected,
.thunar .sidebar .view:selected:hover, .thunar .shortcuts-pane .view:selected:hover {
  background-color: alpha(@accent, 0.3); color: @ink; border-radius: 7px; font-weight: bold;
}

.thunar .standard-view scrollbar.vertical { margin: 4px 0; }
.thunar statusbar { padding: 0 10px 2px 10px; margin: 0; font-size: 0.92em; }

rubberband, .rubberband, .view.rubberband, .thunar .view.rubberband, .thunar .standard-view.rubberband,
.thunar .standard-view .view.rubberband, .thunar .standard-view .rubberband {
  background-color: alpha(@accent, 0.22); background-image: none; border: 1px solid @accent; border-radius: 0;
  box-shadow: none; margin: 0; padding: 0;
}

button.destructive-action, headerbar button.destructive-action {
  background: @danger; color: @onaccent; border: 1.5px solid @line; border-radius: 6px;
  box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0; text-shadow: none; background-image: none;
}
button.destructive-action label, button.destructive-action image { color: @onaccent; }
button.destructive-action:hover { background: mix(@danger, @view, 0.25); }
button.destructive-action:active { box-shadow: 0 0 0 @shadow; }
button.destructive-action:disabled { background: transparent; color: @dim; border-color: @edge; box-shadow: none; }

switch { border-radius: 99px; min-height: 26px; min-width: 52px; background-image: none; background-color: @view; }
switch:checked { background-color: @accent; border-color: @line; }
switch slider { min-width: 22px; min-height: 22px; margin: 1px; border-radius: 99px; background-color: @card; background-image: none; border: 1.5px solid @line; box-shadow: none; }
switch:checked slider { border-color: @line; }
check, radio { background-image: none; }
check:checked, radio:checked, check:indeterminate, radio:indeterminate { background-image: none; background-color: @accent; border-color: @line; color: @onaccent; }
scale slider { background-color: @card; background-image: none; border: 1.5px solid @line; border-radius: 99px; min-width: 18px; min-height: 18px; box-shadow: none; }
scale slider:hover { background-color: @hover; }
scale trough, scale highlight { border-radius: 99px; }

spinbutton, spinbutton:not(.vertical) {
  background-color: @card; background-image: none; color: @ink; border: 1.5px solid @line; border-radius: 6px;
  box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0;
}
spinbutton:not(.vertical) entry { background: transparent; background-image: none; border: none; box-shadow: none; margin: 0; color: @ink; }
spinbutton:not(.vertical) button { background: transparent; background-image: none; border: none; border-left: 1.5px solid @line; border-radius: 0; box-shadow: none; margin: 0; color: @ink; }
spinbutton:not(.vertical) button:hover { background: @hover; }

textview, textview.view, textview text, textview.view text { background-color: @view; background-image: none; color: @ink; }
notebook, notebook > stack { background-color: @view; }
notebook > header > tabs > tab { background: transparent; border-color: transparent; box-shadow: none; color: @dim; }
notebook > header > tabs > tab:checked { color: @ink; background: transparent; }
notebook > header.top > tabs > tab:checked { box-shadow: inset 0 -3px @accent; }
notebook > header.bottom > tabs > tab:checked { box-shadow: inset 0 3px @accent; }
notebook > header.left > tabs > tab:checked { box-shadow: inset -3px 0 @accent; }
notebook > header.right > tabs > tab:checked { box-shadow: inset 3px 0 @accent; }
.thunar notebook > header.top > tabs > tab { margin: 4px 3px 0; padding: 3px 12px; border: 1.5px solid transparent; border-bottom: none; border-radius: 8px 8px 0 0; }
.thunar notebook > header.top > tabs > tab:hover:not(:checked) { background-color: @hover; }
.thunar notebook > header.top > tabs > tab:checked { background-color: @card; border-color: @line; color: @ink; font-weight: bold; box-shadow: inset 0 -3px @accent; }

button:link > label, button:visited > label, button:link, button:visited, *:link, *:link:visited { color: @sel; }
button:link > label:hover, button:visited > label:hover, button:hover:link, button:hover:visited, *:link:hover { color: @ink; }
notebook > stack:not(:only-child) { background-color: @view; }
.view text, iconview text, textview text { background-color: @view; color: @ink; }
.path-bar.linked > button, .path-bar.linked > button:first-child, .path-bar.linked > button:last-child, .path-bar.linked > button:not(:first-child):not(:last-child),
.path-bar button, .path-bar button.slider-button, .path-bar button.text-button {
  border-radius: 6px; border-width: 1.5px; margin: 2px 8px 3px 0; box-shadow: 2px 2px 0 @shadow;
}
.path-bar.linked > button:checked, .path-bar button:checked { box-shadow: 2px 2px 0 @shadow; }
.path-bar { padding-left: 2px; }
filechooser .path-bar.linked > button, filechooser .path-bar.linked > button:first-child, filechooser .path-bar.linked > button:last-child,
filechooser .path-bar.linked > button:dir(ltr):first-child, filechooser .path-bar.linked > button:dir(ltr):last-child,
filechooser .path-bar.linked > button:dir(rtl):first-child, filechooser .path-bar.linked > button:dir(rtl):last-child,
filechooser .path-bar.linked > button:only-child, filechooser .path-bar.linked > button:not(:first-child):not(:last-child) {
  border-style: solid; border-width: 1.5px; border-radius: 6px; -gtk-outline-radius: 6px;
}
row.activatable:selected, row.activatable:selected:hover, row.activatable:selected:focus, row.activatable:selected:backdrop,
row.activatable:selected:hover:backdrop, placessidebar row.sidebar-row:selected, placessidebar row.sidebar-row:selected:backdrop {
  background-color: @theme_selected_bg_color; background-image: none; color: @theme_selected_fg_color; border-radius: 6px;
}
row.activatable:selected label, row.activatable:selected image { color: @theme_selected_fg_color; }
row.activatable:hover:not(:selected), placessidebar row.sidebar-row:hover:not(:selected) { background-color: @hover; border-radius: 6px; }
calendar { background-color: @view; color: @ink; border: 1.5px solid @line; border-radius: 6px; padding: 2px; }
calendar:selected { background-color: @theme_selected_bg_color; color: @theme_selected_fg_color; border-radius: 6px; }
calendar.header, calendar.button { background: transparent; color: @ink; border-color: transparent; box-shadow: none; }
calendar.highlight { color: @dim; }
flowboxchild:selected, flowbox flowboxchild:selected { background-color: @theme_selected_bg_color; color: @theme_selected_fg_color; border-radius: 6px; }
flowboxchild:selected label { color: @theme_selected_fg_color; }
infobar > revealer > box, infobar.info > revealer > box, infobar.question > revealer > box, infobar.warning > revealer > box, infobar.error > revealer > box, infobar.other > revealer > box {
  background-color: @card; color: @ink; border: 1.5px solid @line; border-radius: 6px; background-image: none; text-shadow: none;
}
infobar.warning > revealer > box, infobar.question > revealer > box { background-color: @accent; color: @onaccent; }
infobar.error > revealer > box { background-color: @danger; color: @onaccent; }
infobar.warning > revealer > box label, infobar.question > revealer > box label, infobar.error > revealer > box label { color: @onaccent; }
rubberband, .rubberband { border: 1px solid @accent; background-color: alpha(@accent, 0.22); }
treeview.view acceleditor > label { background-color: @accent; color: @onaccent; }
list row:selected, list row:selected label, listbox row:selected { background-color: @theme_selected_bg_color; color: @theme_selected_fg_color; }
"""


GTK4 = """
* { outline-color: alpha(@accent, 0.6); text-shadow: none; -gtk-icon-shadow: none; transition: none; }

window, window.background, window.dialog, dialog, messagedialog { background-color: @panel; color: @ink; }
label:disabled, .dim-label { color: @dim; }

headerbar, .titlebar, actionbar, toolbar, .toolbar, searchbar > revealer > box, statusbar {
  background: @panel; color: @ink; box-shadow: none; border-color: @edge;
}
headerbar { border-bottom: 1.5px solid @line; min-height: 40px; }
headerbar windowhandle, headerbar box { color: @ink; }

button {
  background: @card; background-image: none; color: @ink; border: 1.5px solid @line; border-radius: 6px;
  box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0; min-height: 22px; padding: 3px 10px;
}
button:hover { background: @hover; }
button:active, button:checked { background: @accent; color: @onaccent; box-shadow: none; }
button:checked label, button:checked image, button:active label, button:active image { color: @onaccent; }
button:disabled { background: transparent; border-color: @edge; box-shadow: none; color: @dim; }
button.flat, windowcontrols button, headerbar windowcontrols button, row button, scrollbar button, tab button, popover modelbutton, menubutton > button.flat {
  background: transparent; border-color: transparent; box-shadow: none; margin: 0;
}
button.flat:hover, windowcontrols button:hover, row button:hover { background: @hover; }
button.suggested-action, headerbar button.suggested-action {
  background: @accent; color: @onaccent; border: 1.5px solid @line; box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0;
}
button.suggested-action label, button.suggested-action image { color: @onaccent; }
button.suggested-action:hover { background: mix(@accent, @view, 0.25); }
button.suggested-action:active { box-shadow: none; }
button.destructive-action, headerbar button.destructive-action {
  background: @danger; color: @onaccent; border: 1.5px solid @line; box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0;
}
button.destructive-action label, button.destructive-action image { color: @onaccent; }
button.destructive-action:hover { background: mix(@danger, @view, 0.25); }
button.destructive-action:active { box-shadow: none; }
button.suggested-action:disabled, button.destructive-action:disabled { background: transparent; color: @dim; border-color: @edge; box-shadow: none; }
.linked > button { margin-right: 0; border-radius: 0; }
.path-bar > button, .path-bar button, pathbar button, .pathbar button, .path-bar.linked > button { border-radius: 6px; margin: 2px 8px 3px 0; box-shadow: 2px 2px 0 @shadow; }
.path-bar button:checked, pathbar button:checked, .pathbar button:checked { box-shadow: 2px 2px 0 @shadow; }

.linked > button:first-child { border-radius: 6px 0 0 6px; }
.linked > button:last-child { border-radius: 0 6px 6px 0; margin-right: 3px; }
.linked > button:only-child { border-radius: 6px; margin-right: 3px; }

entry, spinbutton, searchentry {
  background-color: @card; background-image: none; color: @ink; border: 1.5px solid @line; border-radius: 6px;
  box-shadow: 2px 2px 0 @shadow; margin: 0 3px 2px 0; caret-color: @ink; min-height: 26px;
}
entry:focus-within, spinbutton:focus-within, searchentry:focus-within { border-color: @line; box-shadow: 2px 2px 0 @shadow; outline: none; }
entry text, searchentry text, spinbutton text { background: transparent; color: @ink; }
entry image, searchentry image { color: @ink; }
spinbutton button { background: transparent; border: none; border-left: 1.5px solid @line; border-radius: 0; box-shadow: none; margin: 0; }
spinbutton entry { border: none; box-shadow: none; margin: 0; }
text selection, entry selection, label selection { background-color: @theme_selected_bg_color; color: @theme_selected_fg_color; }

check, radio { background: @card; background-image: none; border: 1.5px solid @line; box-shadow: none; color: @ink; }
check:checked, radio:checked, check:indeterminate, radio:indeterminate { background: @accent; border-color: @line; color: @onaccent; }
switch { background-color: @view; background-image: none; border: 1.5px solid @line; border-radius: 99px; box-shadow: none; min-height: 26px; min-width: 52px; }
switch:checked { background-color: @accent; border-color: @line; }
switch slider { background-color: @card; background-image: none; border: 1.5px solid @line; border-radius: 99px; box-shadow: none; min-width: 22px; min-height: 22px; margin: 1px; }
scale trough, progressbar trough, levelbar trough { background: @view; border: 1.5px solid @line; border-radius: 99px; min-height: 6px; box-shadow: none; }
scale highlight, progressbar progress, levelbar block.filled { background: @accent; border: 1.5px solid @line; border-radius: 99px; }
scale slider { background-color: @card; background-image: none; border: 1.5px solid @line; border-radius: 99px; min-width: 18px; min-height: 18px; box-shadow: none; }
scale slider:hover { background-color: @hover; }

.view, listview, columnview, list, textview, textview text, iconview, gridview, treeview.view { background-color: @view; color: @ink; }
.sidebar, placessidebar, placessidebar list, .navigation-sidebar, stacksidebar list { background-color: @panel; color: @ink; }
row:hover { background-color: @hover; }
row:selected, row:selected:hover, listview > row:selected, columnview > listview > row:selected, gridview > child:selected,
.view:selected, placessidebar row:selected, .navigation-sidebar > row:selected, flowboxchild:selected, calendar:selected {
  background-color: @theme_selected_bg_color; color: @theme_selected_fg_color; border-radius: 6px;
}
row:selected label, row:selected image, row:selected .dim-label { color: @theme_selected_fg_color; }
columnview > header > button, columnview > listview > header > button, treeview.view header button {
  background: @panel; color: @dim; box-shadow: none; margin: 0; border-radius: 0; border-width: 0 1px 1.5px 0; border-color: @edge; font-weight: bold;
}
columnview row cell { border-radius: 0; }

popover > contents, popover.background > contents { background: @card; color: @ink; border: 1.5px solid @line; border-radius: 10px; box-shadow: 3px 3px 0 @shadow; }
popover modelbutton { color: @ink; border-radius: 6px; padding: 3px 8px; }
popover modelbutton:hover { background-color: @accent; color: @onaccent; }
popover modelbutton:hover label, popover modelbutton:hover image { color: @onaccent; }
popover separator, menu separator { background-color: alpha(@ink, 0.13); }
tooltip, tooltip.background { background: @card; color: @ink; border: 1.5px solid @line; border-radius: 6px; }
tooltip label { color: @ink; }

notebook > header { background: @panel; border-color: @edge; }
notebook > stack { background: @view; }
notebook > header > tabs > tab { background: transparent; border-color: transparent; box-shadow: none; color: @dim; padding: 3px 10px; }
notebook > header > tabs > tab:checked { color: @ink; }
notebook > header.top > tabs > tab:checked { box-shadow: inset 0 -3px @accent; }
notebook > header.bottom > tabs > tab:checked { box-shadow: inset 0 3px @accent; }

scrollbar, scrollbar trough { background: transparent; border: none; box-shadow: none; }
scrollbar slider { background: @accent; border: 1.5px solid @line; border-radius: 8px; min-width: 6px; min-height: 6px; box-shadow: none; }
scrollbar.vertical slider { min-height: 44px; }
scrollbar.horizontal slider { min-width: 44px; }

separator { background-color: @edge; }
frame, .frame { border-color: @edge; }
.card, .boxed-list { background-color: @card; color: @ink; border: 1.5px solid @line; border-radius: 10px; box-shadow: 2px 2px 0 @shadow; }
infobar > revealer > box, .infobar { background-color: @card; color: @ink; border: 1.5px solid @line; border-radius: 6px; }
infobar.warning > revealer > box, infobar.question > revealer > box { background-color: @accent; color: @onaccent; }
infobar.error > revealer > box { background-color: @danger; color: @onaccent; }
link, *:link, *:visited, button.link, button.link label { color: @theme_selected_bg_color; }
"""


def backdrop(css):
    def widen(m):
        sels = [x.strip() for x in m.group(1).split(",") if x.strip()]
        extra = [x + ":backdrop" for x in sels if ":backdrop" not in x]
        return "\n" + ",\n".join(sels + extra) + " {" + m.group(2) + "}"
    return re.sub(r"([^{}]+)\{([^{}]*)\}", widen, css)


def names(c):
    return "".join("@define-color %s %s;\n" % (k, v) for k, v in c.items())


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + ".tmp", "w") as f:
        f.write(text)
    os.replace(path + ".tmp", path)


def icons(mode):
    name = "Papirus-Dark" if mode == "dark" else "Papirus-Light"
    return "Brutal-" + mode


def tone(c, mode):
    return pop(c) if mode == "dark" else c


def shade(c, by):
    h, l, s = colorsys.rgb_to_hls(*rgb(c))
    return hexa(colorsys.hls_to_rgb(h, l - by, s))


def folders(p, mode):
    c = palette(p, mode)
    front = c["accent"]
    return {
        "folder": front,
        "tab": shade(front, 0.13),
        "front": front,
        "back": mix(front, p["ink"], 0.34),
        "paper": mix(front, "#ffffff", 0.7),
        "line": p["ink"] if mode == "light" else c["line"],
        "shadow": p["ink"] if mode == "light" else c["shadow"],
        "mark": p["ink"],
        "tint": mix(front, "#ffffff", 0.45),
        "peach": front,
        "rose": front,
        "mint": front,
        "lavender": front,
    }


# Main
def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "dark"
    with open(COLORS) as f:
        p = json.load(f)
    for m in ("light", "dark"):
        c = selection(palette(p, m), p)
        sheet = "gtk-contained-dark.css" if m == "dark" else "gtk-contained.css"
        head = '@import url("resource:///org/gtk/libgtk/theme/Adwaita/%s");\n' % sheet
        root = os.path.join(THEMES, "Brutal-" + m)
        write(os.path.join(root, "gtk-3.0/gtk.css"), head + names(c) + defines(c) + backdrop(GTK3))
        write(os.path.join(root, "index.theme"), "[Desktop Entry]\nType=X-GNOME-Metatheme\nName=Brutal-%s\n[X-GNOME-Metatheme]\nGtkTheme=Brutal-%s\n" % (m, m))
    if "--icons" in sys.argv:
        print(icons(mode))
        return
    for m in ("light", "dark"):
        gtk_icons.build(m, folders(p, m))
        for root in (THEMES, gtk_icons.ICONS):
            twin = os.path.join(root, "Brutal-%s-b" % m)
            if not os.path.islink(twin):
                os.symlink("Brutal-" + m, twin)
    c = selection(palette(p, mode), p)
    write(os.path.join(HOME, ".config/gtk-4.0/gtk.css"), names(c) + defines(c) + GTK4)
    write(os.path.join(HOME, ".config/gtk-3.0/settings.ini"),
          "[Settings]\ngtk-theme-name=Brutal-%s\ngtk-application-prefer-dark-theme=%d\ngtk-icon-theme-name=%s\ngtk-overlay-scrolling=true\n" % (mode, mode == "dark", icons(mode)))


if __name__ == "__main__":
    main()

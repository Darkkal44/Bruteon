#!/usr/bin/env python3
# Firefox theme
import json
import os
import sys

from gtk_theme import COLORS, HOME, charcoal, mix, palette, write

ROOTS = (".config/mozilla/firefox", ".mozilla/firefox")
PREF = 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
IMPORT = '@import url("brutal.css");'
CONTENT = '@import url("brutal-content.css");'


# Palette
def chrome(p, mode):
    c = palette(p, mode)
    if mode == "dark":
        ch = charcoal(p)
        c["bar"] = ch["win"]
        c["field"] = ch["card"]
        c["card"] = ch["card"]
        c["line"] = ch["edge"]
        c["shadow"] = ch["drop"]
        c["focus"] = c["accent"]
    else:
        c["bar"] = p["base"]
        c["field"] = c["view"]
        c["card"] = c["view"]
        c["focus"] = c["line"]
    c["mark"] = c["accent"] if mode == "dark" else c["ink"]
    return c


def variables(c):
    return "".join("    --br-%s: %s;\n" % (k, c[k]) for k in ("bar", "field", "ink", "line", "shadow", "accent", "onaccent", "card", "focus", "edge", "mark"))


CSS = """
:root {
  --toolbox-bgcolor: var(--br-bar) !important;
  --toolbox-bgcolor-inactive: var(--br-bar) !important;
  --toolbox-textcolor: var(--br-ink) !important;
  --toolbox-textcolor-inactive: var(--br-ink) !important;
  --toolbar-bgcolor: var(--br-bar) !important;
  --toolbar-color: var(--br-ink) !important;
  --toolbar-text-color: var(--br-ink) !important;
  --toolbar-background-color: var(--br-bar) !important;
  --toolbarbutton-icon-fill: var(--br-ink) !important;
  --lwt-accent-color: var(--br-bar) !important;
  --lwt-text-color: var(--br-ink) !important;
  --sidebar-background-color: var(--br-bar) !important;
  --sidebar-text-color: var(--br-ink) !important;
  --tabpanel-background-color: var(--br-bar) !important;
  --chrome-content-separator-color: var(--br-line) !important;
  --toolbar-field-background-color: var(--br-field) !important;
  --toolbar-field-background-color-focus: var(--br-field) !important;
  --toolbar-field-color: var(--br-ink) !important;
  --toolbar-field-text-color: var(--br-ink) !important;
  --toolbar-field-text-color-focus: var(--br-ink) !important;
  --toolbar-field-border-color: var(--br-line) !important;
  --toolbar-field-border-color-focus: var(--br-focus) !important;
  --panel-border-color: var(--br-line) !important;
}

#navigator-toolbox, #titlebar, #TabsToolbar, #nav-bar, #PersonalToolbar, #browser, #sidebar-main, sidebar-main {
  background-color: var(--br-bar) !important;
  background-image: none !important;
  color: var(--br-ink) !important;
}

#navigator-toolbox { border-bottom: none !important; }
#nav-bar { border-top: none !important; box-shadow: none !important; padding-block: 3px 7px !important; }

/* Address bar */
#urlbar, #searchbar {
  --urlbar-background-overhang-open: 0px !important;
  --urlbar-input-growth-open-inline: 0px !important;
  --urlbar-input-growth-open-block: 0px !important;
  --urlbar-background-border-radius: 9px !important;
  --urlbar-background-border-top-radius-open: 9px !important;
  --urlbarview-border-radius: 9px !important;
  --urlbar-inner-border-radius: 6px !important;
  --urlbar-background-border: 2px solid var(--br-line) !important;
  --urlbar-background-border-open: 2px solid var(--br-focus) !important;
  --urlbar-background-border-focused: 2px solid var(--br-focus) !important;
  --urlbar-background-box-shadow-open: 3px 3px 0 0 var(--br-shadow) !important;
  --urlbar-background-outline-focused: none !important;
  --urlbar-input-container-border: 2px solid transparent !important;
  --urlbar-input-container-outline-open: none !important;
  --urlbar-input-container-outline-open-focused: none !important;
  color: var(--br-ink) !important;
}

#urlbar:not([popover-open]) > .urlbar-background { box-shadow: 2.5px 2.5px 0 var(--br-shadow) !important; }

#urlbar > .urlbarView { margin-inline: 8px !important; }
#urlbar > .urlbarView > .urlbarView-background { inset-inline: -8px !important; }
#urlbar .urlbarView-row, #urlbar .urlbarView-row-inner { border-radius: 7px !important; }

#urlbar .searchmode-switcher, #urlbar #identity-box, #urlbar #identity-icon-box, #urlbar #trust-icon-container,
#urlbar #tracking-protection-icon-container, #urlbar #urlbar-zoom-button { border-radius: 6px !important; }


#searchbar {
  background-color: var(--br-field) !important;
  border: 2px solid var(--br-line) !important;
  border-radius: 9px !important;
  box-shadow: 2.5px 2.5px 0 var(--br-shadow) !important;
  outline: none !important;
}

/* Button islands */
#nav-bar-customization-target > :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer):has(~ #urlbar-container),
#nav-bar-customization-target > #urlbar-container ~ :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer),
#nav-bar > #PanelUI-button,
#nav-bar[overflowing] > #nav-bar-overflow-button {
  background-color: var(--br-card) !important;
  border: 0 solid var(--br-line) !important;
  border-block-width: 2px !important;
  border-radius: 0 !important;
  box-shadow: 2.5px 2.5px 0 var(--br-shadow) !important;
  align-self: center !important;
  align-items: center !important;
  height: 34px !important;
  margin: 0 !important;
  opacity: 1 !important;
}

#nav-bar-customization-target > :nth-child(1 of :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer):has(~ #urlbar-container)), #nav-bar-customization-target > :nth-child(1 of #urlbar-container ~ :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer)) {
  border-left-width: 2px !important;
  border-radius: 9px 0 0 9px !important;
  margin-left: 9px !important;
}

#nav-bar-customization-target > :nth-last-child(1 of :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer):has(~ #urlbar-container)), #nav-bar > #PanelUI-button {
  border-right-width: 2px !important;
  border-radius: 0 9px 9px 0 !important;
  margin-right: 8px !important;
}

#PanelUI-button { padding-inline: 0 !important; margin-inline-start: 0 !important; border-left-width: 0 !important; }
#nav-bar-customization-target > :nth-child(1 of :is(toolbarbutton, toolbaritem):not([hidden])) { padding-inline-start: 3px !important; }
#PanelUI-menu-button { padding-inline: 2px 4px !important; margin: 0 !important; }

/* Island dividers */
#nav-bar-customization-target > :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer):has(~ #urlbar-container),
#nav-bar-customization-target > #urlbar-container ~ :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer),
#nav-bar > #PanelUI-button,
#nav-bar[overflowing] > #nav-bar-overflow-button {
  background-image: linear-gradient(var(--br-divider), var(--br-divider)) !important;
  background-size: 1px 12px !important;
  background-position: left center !important;
  background-repeat: no-repeat !important;
  box-shadow: 0 2.5px 0 var(--br-shadow) !important;
}

#nav-bar-customization-target > :nth-child(1 of :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer):has(~ #urlbar-container)), #nav-bar-customization-target > :nth-child(1 of #urlbar-container ~ :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer)) { background-image: none !important; }
#nav-bar-customization-target > :nth-last-child(1 of :is(toolbarbutton, toolbaritem):not([hidden], #urlbar-container, #vertical-spacer):has(~ #urlbar-container)), #nav-bar > #PanelUI-button { box-shadow: 2.5px 2.5px 0 var(--br-shadow), 0 2.5px 0 var(--br-shadow) !important; }
#nav-bar toolbarseparator { display: none !important; }

/* Island buttons */
#nav-bar { --br-divider: color-mix(in srgb, var(--br-ink) 17%, transparent); }
#nav-bar toolbarbutton { background-color: transparent; outline: none !important; }
#nav-bar toolbarbutton > .toolbarbutton-icon, #nav-bar toolbarbutton > .toolbarbutton-badge-stack {
  box-sizing: border-box !important;
  width: 26px !important;
  height: 26px !important;
  padding: 5px !important;
  border: 1.5px solid transparent !important;
  border-radius: 7px !important;
  background-color: transparent !important;
  transition: scale 140ms ease-out, background-color 140ms !important;
}
#nav-bar toolbarbutton > .toolbarbutton-badge-stack { padding: 3.5px !important; }
#nav-bar toolbarbutton > .toolbarbutton-badge-stack > .toolbarbutton-icon {
  width: 16px !important; height: 16px !important; padding: 0 !important; border: none !important; scale: none !important; box-shadow: none !important; background: transparent !important;
}
#nav-bar toolbarbutton[disabled] { opacity: 1 !important; }
#nav-bar toolbarbutton[disabled] > .toolbarbutton-icon { opacity: 0.35 !important; }

#nav-bar toolbarbutton:not([disabled]):hover > .toolbarbutton-icon,
#nav-bar toolbarbutton:not([disabled]):hover > .toolbarbutton-badge-stack {
  background-color: color-mix(in srgb, var(--br-ink) 11%, transparent) !important;
  scale: 1.12;
}
#nav-bar toolbarbutton:not([disabled]):active > .toolbarbutton-icon,
#nav-bar toolbarbutton:not([disabled]):active > .toolbarbutton-badge-stack { scale: 0.9; }

#nav-bar toolbarbutton:is([checked], [open]) > .toolbarbutton-icon,
#nav-bar toolbarbutton:is([checked], [open]) > .toolbarbutton-badge-stack {
  background-color: color-mix(in srgb, var(--br-ink) 15%, transparent) !important;
  color: var(--br-mark) !important;
  fill: var(--br-mark) !important;
}

/* Search button */
#urlbar .searchmode-switcher {
  box-sizing: border-box !important;
  height: 24px !important;
  min-height: 0 !important;
  align-self: center !important;
  align-items: center !important;
  margin-inline: 4px 6px !important;
  background-color: color-mix(in srgb, var(--br-ink) 9%, var(--br-field)) !important;
  border: none !important;
  border-radius: 7px !important;
  box-shadow: none !important;
  --button-background-color-muted: transparent !important;
  --button-background-color-muted-hover: transparent !important;
  --button-background-color-muted-active: transparent !important;
  --button-background-color-muted-selected: transparent !important;
  --button-text-color-muted: var(--br-ink) !important;
  --button-text-color-muted-hover: var(--br-ink) !important;
  --button-text-color-muted-active: var(--br-ink) !important;
  --button-text-color-muted-selected: var(--br-ink) !important;
  --urlbar-box-background-color: transparent !important;
  --urlbar-box-background-color-focus: transparent !important;
  --urlbar-box-background-color-hover: transparent !important;
}
#urlbar[focused] .searchmode-switcher {
  background-color: color-mix(in srgb, var(--br-ink) 15%, var(--br-field)) !important;
}
#urlbar .searchmode-switcher::part(button) { background-color: transparent !important; border: none !important; box-shadow: none !important; min-height: 0 !important; height: 100% !important; }


/* Bookmarks */
#PersonalToolbar { padding: 0 4px 5px 9px !important; }
#PersonalToolbar toolbarbutton.bookmark-item, #PersonalToolbar #import-button { border-radius: 7px !important; }

.tabbrowser-tab[selected] .tab-background, .tabbrowser-tab[visuallyselected] .tab-background {
  background-color: var(--br-card) !important;
  background-image: none !important;
  border: 1.5px solid var(--br-line) !important;
  border-radius: 8px !important;
  box-shadow: 1.5px 1.5px 0 var(--br-shadow) !important;
  outline: none !important;
}
"""


def sheet(p):
    out = ":root {\n%s}\n" % variables(chrome(p, "light"))
    out += "@media (prefers-color-scheme: dark) {\n  :root {\n%s  }\n}\n" % variables(chrome(p, "dark"))
    return out + CSS


# Pages
def pages(p):
    ch = charcoal(p)
    keys = (("--newtab-background-color", "win"), ("--newtab-background-color-secondary", "card"))
    body = "".join("      %s: %s !important;\n" % (k, ch[v]) for k, v in keys)
    return """@-moz-document url("about:newtab"), url("about:home"), url("about:privatebrowsing") {
  @media (prefers-color-scheme: dark) {
    :root, body {
%s      background-color: %s !important;
    }
  }
}
""" % (body, ch["win"])


def lines(path):
    if not os.path.isfile(path):
        return []
    with open(path) as f:
        return f.read().splitlines()


# Install
def attach(path, line):
    old = lines(path)
    if line not in old:
        write(path, "\n".join([line] + old) + "\n")


def install(profile, css, content):
    write(os.path.join(profile, "chrome/brutal.css"), css)
    write(os.path.join(profile, "chrome/brutal-content.css"), content)
    attach(os.path.join(profile, "chrome/userChrome.css"), IMPORT)
    attach(os.path.join(profile, "chrome/userContent.css"), CONTENT)
    prefs = os.path.join(profile, "user.js")
    old = lines(prefs)
    if PREF not in old:
        write(prefs, "\n".join(old + [PREF]) + "\n")


def profiles():
    for root in ROOTS:
        base = os.path.join(HOME, root)
        if not os.path.isdir(base):
            continue
        for name in sorted(os.listdir(base)):
            if os.path.isfile(os.path.join(base, name, "prefs.js")):
                yield os.path.join(base, name)


# Main
def main():
    with open(COLORS) as f:
        p = json.load(f)
    css, content = sheet(p), pages(p)
    targets = sys.argv[1:] or list(profiles())
    for profile in targets:
        install(profile, css, content)
        print(profile)


if __name__ == "__main__":
    main()

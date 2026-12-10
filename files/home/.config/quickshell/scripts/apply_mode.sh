#!/usr/bin/env bash
# Theme mode
set -u
mode="${1:-}"
force="${2:-}"
[[ "$mode" == "dark" || "$mode" == "light" ]] || exit 1

V="$HOME/.cache/matugen/variants/$mode"
state="$HOME/.cache/quickshell/theme_mode"
mkdir -p "$(dirname "$state")"

if [[ "$force" != "force" && -f "$state" && "$(cat "$state")" == "$mode" ]]; then
    exit 0
fi
[[ -d "$V" ]] || exit 0
echo "$mode" > "$state"

put() {
    [[ -f "$V/$1" ]] || return 0
    mkdir -p "$(dirname "$2")"
    if [[ "$mode" == "dark" ]]; then
        python3 "$HOME/.config/quickshell/scripts/charcoal.py" "$V/$1" "$2" && return 0
    fi
    cp -f "$V/$1" "$2.tmp" && mv -f "$2.tmp" "$2"
}

# Files
put alacritty.toml "$HOME/.config/alacritty/colors.toml"
put colors.fish "$HOME/.config/fish/conf.d/matugen_colors.fish"
put starship.toml "$HOME/.config/starship.toml"
put colors.lua "$HOME/.cache/matugen/colors.lua"
put colors.conf "$HOME/.cache/matugen/colors.conf"

# Toolkit
if command -v gsettings >/dev/null; then
    if [[ "$mode" == "dark" ]]; then
        gsettings set org.gnome.desktop.interface color-scheme prefer-dark
    else
        gsettings set org.gnome.desktop.interface color-scheme default
    fi
fi

# Gtk
if command -v gsettings >/dev/null && python3 "$HOME/.config/quickshell/scripts/gtk_theme.py" "$mode"; then
    name="Brutal-$mode"
    [[ "$(gsettings get org.gnome.desktop.interface gtk-theme)" == "'$name'" ]] && name="$name-b"
    gsettings set org.gnome.desktop.interface overlay-scrolling true 2>/dev/null
    gsettings set org.gnome.desktop.interface icon-theme "$name"
    gsettings set org.gnome.desktop.interface gtk-theme "$name"
fi

# Firefox
python3 "$HOME/.config/quickshell/scripts/firefox_theme.py" >/dev/null || true

# Terminal
python3 "$HOME/.config/quickshell/scripts/cli_theme.py" "$mode" || true

# Login screen
python3 "$HOME/.config/quickshell/scripts/sddm_sync.py" >/dev/null 2>&1 &

# Reload
fish -c "set -U MATUGEN_RELOAD $(date +%s)" 2>/dev/null || true
hyprctl reload >/dev/null 2>&1 || true

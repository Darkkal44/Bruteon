#!/usr/bin/env bash

exec > /tmp/apply_wallpaper.log 2>&1
set -euo pipefail
mkdir -p "$HOME/.cache/quickshell"

selected="${1:-}"
color_index="${2:-0}"

if [[ -z "$selected" || ! -f "$selected" ]]; then
    exit 1
fi

mkdir -p "$HOME/.cache"
cp -f "$selected" "$HOME/.cache/current_wallpaper"

read -r cx cy <<< "$(hyprctl cursorpos 2>/dev/null | tr -d ',')"
if qs ipc -p "$HOME/.config/quickshell/shell.qml" call wall reveal "$selected" "${cx:-0}" "${cy:-0}" >/dev/null 2>&1; then
    sleep 1.3
else
    awww img "$selected" --transition-type fade --transition-fps 60 &
fi

if ! matugen image "$selected" --mode dark --type scheme-tonal-spot --source-color-index "$color_index"; then
    color_index=0
    matugen image "$selected" --mode dark --type scheme-tonal-spot --source-color-index 0
fi
python3 "$HOME/.config/quickshell/scripts/wall_accents.py" "$selected" "$HOME/.config/quickshell/data/colors.json" || true

# Blur
if command -v magick &>/dev/null; then
    magick "$selected" -resize 25% -blur 0x16 "$HOME/.cache/current_wallpaper_blur.png" &
elif command -v convert &>/dev/null; then
    convert "$selected" -resize 25% -blur 0x16 "$HOME/.cache/current_wallpaper_blur.png" &
elif command -v ffmpeg &>/dev/null; then
    ffmpeg -y -i "$selected" -vf "scale=iw/4:-1,boxblur=10:5" "$HOME/.cache/current_wallpaper_blur.png" &
fi

wait
echo "$color_index" > "$HOME/.cache/quickshell/color_index"
mode=$(cat "$HOME/.cache/quickshell/theme_mode" 2>/dev/null || echo light)
"$HOME/.config/quickshell/scripts/apply_mode.sh" "$mode" force

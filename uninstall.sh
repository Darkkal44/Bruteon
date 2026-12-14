#!/usr/bin/env bash
# Bruteon uninstaller
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
FILES="$ROOT/files"
RICE="$HOME/.local/share/bruteon"
MANIFEST="$RICE/install-manifest"
BACKUPS="$HOME/.bruteon-backup"

yes=0 dry=0 system=1 walls=1 restore=0

usage() {
    cat <<'TXT'
Usage: ./uninstall.sh [options]
  --yes            no questions
  --dry-run        show what would be removed, change nothing
  --no-system      keep the login screen theme and system files
  --no-wallpapers  keep the wallpapers that came with Bruteon
  --restore        restore the newest ~/.bruteon-backup after removing
  -h, --help       show this help

Packages are never removed automatically. Your ~/.bruteon-backup folders are
kept so you can put your old configs back.
TXT
}

for arg in "$@"; do
    case "$arg" in
        --yes) yes=1 ;;
        --dry-run) dry=1 ;;
        --no-system) system=0 ;;
        --no-wallpapers) walls=0 ;;
        --restore) restore=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown option: $arg"; usage; exit 1 ;;
    esac
done

step() { printf '\n\033[1m:: %s\033[0m\n' "$1"; }
warn() { printf '\033[33m!! %s\033[0m\n' "$1"; }
die() { printf '\033[31mxx %s\033[0m\n' "$1"; exit 1; }
run() { if [[ $dry == 1 ]]; then echo "would run: $*"; else "$@"; fi; }
ask() {
    [[ $dry == 1 ]] && return 0
    [[ $yes == 1 ]] && return 0
    local reply
    read -rp "$1 [$([[ $2 == y ]] && echo Y/n || echo y/N)] " reply
    reply="${reply:-$2}"
    [[ "$reply" =~ ^[Yy] ]]
}

remove() {
    local path="$1"
    [[ -e "$path" || -L "$path" ]] || return 0
    if [[ $dry == 1 ]]; then
        echo "would remove: $path"
    else
        rm -f "$path"
    fi
}

remove_dir() {
    local path="$1"
    [[ -d "$path" ]] || return 0
    if [[ $dry == 1 ]]; then
        echo "would remove directory: $path"
    else
        rm -rf "$path"
    fi
}

[[ $EUID -ne 0 ]] || die "run this as your normal user, not root"
[[ -d "$HOME" ]] || die "no home directory"

step "Looking for an install manifest"
installed=()
if [[ -f "$MANIFEST" ]]; then
    while IFS= read -r line; do
        [[ -z "$line" || "$line" == \#* ]] && continue
        installed+=("$line")
    done < "$MANIFEST"
    echo "found $MANIFEST (${#installed[@]} files)"
elif [[ -d "$FILES/home" ]]; then
    warn "no manifest found, using the file list from the clone"
    while IFS= read -r -d '' file; do
        rel="${file#"$FILES/home/"}"
        [[ "$rel" == .config/quickshell/assets/avatar.png ]] && continue
        [[ "$rel" == .config/hypr/custom.lua ]] && continue
        installed+=("$rel")
    done < <(find "$FILES/home" \( -type f -o -type l \) -not -path "$FILES/home/Pictures/*" -print0)
    for rel in \
        .config/quickshell/data/state.json \
        .config/quickshell/data/tasks.json \
        .config/quickshell/data/events.json \
        .config/quickshell/data/notification_history.json \
        .config/quickshell/data/launch_history.json; do
        installed+=("$rel")
    done
    if [[ $walls == 1 ]]; then
        while IFS= read -r -d '' file; do
            installed+=("Pictures/Wallpapers/${file#"$FILES/home/Pictures/Wallpapers/"}")
        done < <(find "$FILES/home/Pictures/Wallpapers" -type f -print0)
    fi
else
    die "no install manifest and no files/ folder, run this from the Bruteon clone"
fi

echo
echo "Bruteon will be removed from:"
echo "  $HOME/.config (quickshell, hypr, fish, nvim, ...)"
echo "  $HOME/.local/bin and $HOME/.local/share/bruteon"
echo "  $HOME/Pictures/Wallpapers (Bruteon wallpapers only)"
if [[ $system == 1 ]]; then
    echo "  the Bruteon SDDM login theme (asks for sudo)"
fi
echo
ask "Remove Bruteon?" n || { echo "Nothing changed."; exit 0; }

step "Removing installed files"
for rel in "${installed[@]}"; do
    case "$rel" in
        Pictures/Wallpapers/*) [[ $walls == 1 ]] || continue ;;
        .config/quickshell/assets/avatar.png) continue ;;
        .config/hypr/custom.lua) continue ;;
    esac
    remove "$HOME/$rel"
done

step "Removing generated theme files"
for rel in \
    .cache/current_wallpaper \
    .cache/current_wallpaper_blur.png \
    .cache/quickshell-weather.json \
    .config/alacritty/colors.toml \
    .config/fish/conf.d/matugen_colors.fish \
    .config/starship.toml \
    .config/gtk-3.0/settings.ini \
    .config/gtk-4.0/gtk.css; do
    remove "$HOME/$rel"
done
for dir in \
    .cache/quickshell \
    .cache/matugen \
    .config/quickshell/scripts/__pycache__ \
    .local/share/bruteon \
    .local/share/themes/Brutal-dark \
    .local/share/themes/Brutal-light \
    .local/share/icons/Brutal-dark \
    .local/share/icons/Brutal-light; do
    remove_dir "$HOME/$dir"
done

step "Cleaning Firefox theme hooks"
for base in "$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox"; do
    [[ -d "$base" ]] || continue
    while IFS= read -r -d '' profile; do
        remove "$profile/chrome/brutal.css"
        remove "$profile/chrome/brutal-content.css"
        for file in userChrome.css userContent.css; do
            [[ -f "$profile/chrome/$file" ]] || continue
            if [[ $dry == 1 ]]; then
                echo "would remove Bruteon import from: $profile/chrome/$file"
            else
                sed -i '/@import url("brutal/d' "$profile/chrome/$file"
                [[ -s "$profile/chrome/$file" ]] || rm -f "$profile/chrome/$file"
            fi
        done
    done < <(find "$base" -mindepth 2 -maxdepth 2 -name prefs.js -printf '%h\0' 2>/dev/null)
done

step "Removing empty Bruteon folders"
for dir in \
    .config/quickshell \
    .config/hypr \
    .local/share/bruteon \
    .local/bin; do
    if [[ -d "$HOME/$dir" ]]; then
        if [[ $dry == 1 ]]; then
            echo "would remove if empty: $HOME/$dir"
        else
            rmdir "$HOME/$dir" 2>/dev/null || true
        fi
    fi
done

if [[ $system == 1 ]]; then
    step "Removing the login screen theme"
    theme=""
    [[ -f "$FILES/sddm_theme" ]] && theme="$(cat "$FILES/sddm_theme")"
    if command -v sudo >/dev/null; then
        run sudo rm -rf /usr/share/sddm/themes/bruteon /var/lib/bruteon
        if [[ -n "$theme" && "$theme" != bruteon ]]; then
            run sudo rm -rf "/usr/share/sddm/themes/$theme"
        fi
        run sudo rm -f /etc/sddm.conf.d/zz-bruteon.conf
        if [[ -f /etc/sddm.conf.d/theme.conf ]] && grep -q '^Current=bruteon' /etc/sddm.conf.d/theme.conf 2>/dev/null; then
            run sudo rm -f /etc/sddm.conf.d/theme.conf
        fi
        if [[ -e /etc/sddm.conf.bruteon-backup ]]; then
            run sudo mv /etc/sddm.conf.bruteon-backup /etc/sddm.conf
        fi
    else
        warn "sudo is not installed, remove /usr/share/sddm/themes/bruteon yourself"
    fi
fi

if [[ $restore == 1 ]]; then
    step "Restoring your previous configs"
    latest="$(find "$BACKUPS" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n1 | cut -d' ' -f2- || true)"
    if [[ -n "$latest" && -d "$latest" ]]; then
        echo "using $latest"
        run cp -a "$latest/." "$HOME/"
    else
        warn "no backup found in $BACKUPS"
    fi
fi

step "Done"
echo "Bruteon files are gone. Log out, or reboot, to leave the Hyprland session."
echo "Packages were left installed so other desktops keep working."
echo "Old configs are still in $BACKUPS."

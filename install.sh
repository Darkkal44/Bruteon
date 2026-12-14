#!/usr/bin/env bash
# Bruteon
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
FILES="$ROOT/files"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.bruteon-backup/$STAMP"
MANIFEST="$HOME/.local/share/bruteon/install-manifest"

yes=0 dry=0 packages=1 system=1 dev="" login=1 walls=1

usage() {
    cat <<'TXT'
Usage: ./install.sh [options]
  --yes            no questions, take the defaults
  --dry-run        show what would happen, change nothing
  --dev            also install language servers for Neovim
  --no-packages    only copy files and build the theme
  --no-system      skip services, login screen and shell change
  --no-sddm-theme  keep the current login screen theme
  --no-wallpapers  copy only the default wallpaper
TXT
}

for arg in "$@"; do
    case "$arg" in
        --yes) yes=1 ;;
        --dry-run) dry=1 ;;
        --dev) dev=1 ;;
        --no-packages) packages=0 ;;
        --no-system) system=0 ;;
        --no-sddm-theme) login=0 ;;
        --no-wallpapers) walls=0 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown option: $arg"; usage; exit 1 ;;
    esac
done

# Output
step() { printf '\n\033[1m:: %s\033[0m\n' "$1"; }
warn() { printf '\033[33m!! %s\033[0m\n' "$1"; }
die() { printf '\033[31mxx %s\033[0m\n' "$1"; exit 1; }
run() { if [[ $dry == 1 ]]; then echo "would run: $*"; else "$@"; fi; }
ask() {
    [[ $yes == 1 || $dry == 1 ]] && { [[ "$2" == y ]]; return; }
    local reply
    read -rp "$1 [$([[ $2 == y ]] && echo Y/n || echo y/N)] " reply
    reply="${reply:-$2}"
    [[ "$reply" =~ ^[Yy] ]]
}
list() { grep -vE '^\s*(#|$)' "$ROOT/packages/$1.txt"; }

# Checks
[[ $EUID -ne 0 ]] || die "run this as your normal user, not root"
[[ -d "$FILES/home" ]] || die "no files/ folder, clone the whole repository first"
if [[ $packages == 1 || $system == 1 ]]; then
    command -v pacman >/dev/null || die "this installer only supports Arch Linux"
    command -v sudo >/dev/null || die "install sudo and add your user to the wheel group first"
fi

# Virtual machine
virtual() { command -v systemd-detect-virt >/dev/null && systemd-detect-virt --vm --quiet; }
vbox() { [[ "$(systemd-detect-virt 2>/dev/null)" == oracle ]]; }
vm_note() {
    warn "Virtual machine found. In its settings: Display > Graphics Controller VMSVGA, Video Memory 128 MB, and enable 3D acceleration. Hyprland and the shell need it."
    vbox && warn "VirtualBox: the guest tools (virtualbox-guest-utils) let the screen resize with the window."
    return 0
}
if virtual; then vm_note; fi

if [[ -z "$dev" ]]; then ask "Install Neovim language servers?" n && dev=1 || dev=0; fi

# Drivers
drivers() {
    local gpu
    gpu="$(lspci 2>/dev/null | grep -Ei 'vga|3d|display' || true)"
    grep -qi intel <<<"$gpu" && printf '%s\n' mesa vulkan-intel intel-media-driver
    grep -qiE 'amd|ati ' <<<"$gpu" && printf '%s\n' mesa vulkan-radeon
    if grep -qi nvidia <<<"$gpu"; then
        printf '%s\n' mesa vulkan-nouveau
        warn "NVIDIA card found: installing the open driver. For the proprietary one see the Arch wiki." >&2
    fi
    virtual && echo mesa
    vbox && echo virtualbox-guest-utils
    return 0
}

# Helper
helper() {
    command -v yay >/dev/null && return 0
    step "Installing the yay AUR helper"
    local dir
    dir="$(mktemp -d)"
    run git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$dir/yay-bin"
    if [[ $dry == 0 ]]; then (cd "$dir/yay-bin" && makepkg -si ${flags[@]+"${flags[@]}"}); fi
}

# Packages
if [[ $packages == 1 ]]; then
    step "Updating the system and installing packages"
    flags=(--needed)
    [[ $yes == 1 ]] && flags+=(--noconfirm)
    run sudo pacman -Syu "${flags[@]}" pciutils
    mapfile -t wanted < <(list core; drivers; [[ $dev == 1 ]] && list dev; true)
    run sudo pacman -S "${flags[@]}" "${wanted[@]}"
    helper
fi

# Backup
keep() {
    [[ -e "$1" || -L "$1" ]] || return 0
    local rel="${1#"$HOME"/}"
    run mkdir -p "$BACKUP/$(dirname "$rel")"
    run cp -a "$1" "$BACKUP/$rel"
}

# Files
step "Copying the configs (old ones go to $BACKUP)"
if [[ $dry == 1 ]]; then
    echo "would write: $MANIFEST"
else
    mkdir -p "$(dirname "$MANIFEST")"
    printf '# bruteon install manifest v1\n# paths are relative to %s\n' "$HOME" > "$MANIFEST"
fi
record() { [[ $dry == 1 ]] && return 0; printf '%s\n' "$1" >> "$MANIFEST"; }
while IFS= read -r -d '' file; do
    rel="${file#"$FILES/home/"}"
    [[ "$rel" == .config/quickshell/assets/avatar.png && -e "$HOME/$rel" ]] && continue
    [[ "$rel" == .config/hypr/custom.lua && -e "$HOME/$rel" ]] && continue
    # Keep the user's settings (scale, bar monitors, theme mode, ...) on reinstall.
    [[ "$rel" == .config/quickshell/data/settings.json && -e "$HOME/$rel" ]] && { record "$rel"; continue; }
    keep "$HOME/$rel"
    run mkdir -p "$(dirname "$HOME/$rel")"
    run cp -a "$file" "$HOME/$rel"
    record "$rel"
done < <(find "$FILES/home" \( -type f -o -type l \) -not -path "$FILES/home/Pictures/*" -print0)

seed() {
    local rel=".config/quickshell/data/$1" file="$HOME/.config/quickshell/data/$1"
    if [[ -e "$file" ]]; then
        record "$rel"
        return 0
    fi
    if [[ $dry == 1 ]]; then echo "would create: $file"; else echo "$2" > "$file"; fi
    record "$rel"
}
# VM marker, read by the Hyprland config
if virtual; then
    run mkdir -p "$HOME/.local/share/bruteon"
    run touch "$HOME/.local/share/bruteon/vm"
else
    run rm -f "$HOME/.local/share/bruteon/vm"
fi

# Writes "<output> <mode> <scale>" per display for Hyprland
screens() {
    local dir name w h best_w=0 best_h=0 mode scale line m
    local out="$HOME/.local/share/bruteon/monitor"
    local -a lines=() modes
    for dir in /sys/class/drm/card*-*; do
        [[ -r "$dir/status" && "$(cat "$dir/status")" == connected && -r "$dir/modes" ]] || continue
        name="${dir#/sys/class/drm/card*-}"
        mapfile -t modes < "$dir/modes"
        [[ ${#modes[@]} -gt 0 && -n "${modes[0]}" ]] || continue
        if virtual; then
            # VM: largest mode up to 1080p
            for m in "${modes[@]}"; do
                IFS=x read -r w h <<< "$m"; h="${h%%[!0-9]*}"
                if (( w <= 1920 && h <= 1080 && w * h > best_w * best_h )); then best_w=$w best_h=$h; fi
            done
            (( best_w > 0 )) || { best_w=1920 best_h=1080; }
            mode="${best_w}x${best_h}@60"
            w=$best_w
        else
            # Real screen: first listed mode is native
            IFS=x read -r w h <<< "${modes[0]}"
            mode=preferred
        fi
        # 2x on large panels
        if (( w >= 3000 )); then scale=2; else scale=1; fi
        lines+=("$name $mode $scale")
    done
    if [[ ${#lines[@]} -gt 0 ]]; then
        if [[ $dry == 1 ]]; then
            printf 'would detect screens: %s\n' "${lines[*]}"
        else
            mkdir -p "$(dirname "$out")"
            printf '%s\n' "${lines[@]}" > "$out"
        fi
    else
        warn "no connected screen found, Hyprland will pick its own settings"
        run rm -f "$out"
    fi
}
step "Detecting screens"
screens

seed state.json '{}'
seed tasks.json '{"items": []}'
seed events.json '{"events": {}}'
seed notification_history.json '{"notifications": []}'
seed launch_history.json '{"launches": {}}'

default="$(cat "$FILES/wallpaper")"
run mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/Videos" "$HOME/Downloads" "$HOME/Music" "$HOME/.config/mpd/playlists"
if [[ $walls == 1 ]]; then
    while IFS= read -r -d '' wall; do
        rel="${wall#"$FILES/home/Pictures/Wallpapers/"}"
        dest="$HOME/Pictures/Wallpapers/$rel"
        if [[ ! -e "$dest" ]]; then
            run cp -a "$wall" "$dest"
            record "Pictures/Wallpapers/$rel"
        elif cmp -s "$wall" "$dest"; then
            record "Pictures/Wallpapers/$rel"
        fi
    done < <(find "$FILES/home/Pictures/Wallpapers" -type f -print0)
fi
if [[ ! -e "$HOME/Pictures/Wallpapers/$default" ]]; then
    run cp "$FILES/home/Pictures/Wallpapers/$default" "$HOME/Pictures/Wallpapers/"
    record "Pictures/Wallpapers/$default"
elif [[ $walls == 0 ]] && cmp -s "$FILES/home/Pictures/Wallpapers/$default" "$HOME/Pictures/Wallpapers/$default"; then
    record "Pictures/Wallpapers/$default"
fi
run chmod +x "$HOME"/.local/bin/fetch "$HOME"/.local/bin/hypr-record.sh "$HOME"/.local/bin/hypr-record-region.sh "$HOME"/.config/quickshell/scripts/apply_mode.sh "$HOME"/.config/quickshell/scripts/apply_wallpaper.sh "$HOME"/.config/quickshell/scripts/start_shell.sh "$HOME"/.config/quickshell/scripts/restart_shell.sh

# Theme
theme() {
    local wall="$HOME/Pictures/Wallpapers/$default" index mode=light q="$HOME/.config/quickshell"
    index="$(cat "$FILES/color_index")"
    grep -q '"themeMode": *1' "$q/data/settings.json" && mode=dark
    mkdir -p "$HOME/.cache/quickshell" "$HOME/.config/alacritty" "$HOME/.config/fish/conf.d" "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"
    cp -f "$wall" "$HOME/.cache/current_wallpaper"
    matugen image "$wall" --mode dark --type scheme-tonal-spot --source-color-index "$index" </dev/null ||
        { index=0; matugen image "$wall" --mode dark --type scheme-tonal-spot --source-color-index 0 </dev/null; }
    echo "$index" > "$HOME/.cache/quickshell/color_index"
    python3 "$q/scripts/wall_accents.py" "$wall" "$q/data/colors.json" || warn "wallpaper accents failed"
    magick "$wall" -resize 25% -blur 0x16 "$HOME/.cache/current_wallpaper_blur.png" || true
    env -u HYPRLAND_INSTANCE_SIGNATURE -u WAYLAND_DISPLAY dbus-run-session -- "$q/scripts/apply_mode.sh" "$mode" force
}

step "Building the colour theme from the wallpaper"
if [[ $dry == 1 ]]; then
    echo "would generate colours from $default"
else
    for rel in \
        .config/alacritty/colors.toml \
        .config/fish/conf.d/matugen_colors.fish \
        .config/starship.toml \
        .config/gtk-3.0/settings.ini \
        .config/gtk-4.0/gtk.css \
        .local/share/themes/Brutal-dark \
        .local/share/themes/Brutal-light \
        .local/share/icons/Brutal-dark \
        .local/share/icons/Brutal-light; do
        keep "$HOME/$rel"
    done
    theme
    command -v fc-cache >/dev/null && fc-cache -f >/dev/null
    echo "$HOME/Pictures/Wallpapers/$default" > "$HOME/.local/share/bruteon/pending"
fi

# Services
enable() { run sudo systemctl enable "$1" || warn "could not enable $1"; }

if [[ $system == 1 ]]; then
    step "Enabling services"
    for other in systemd-networkd.service iwd.service dhcpcd.service; do
        if systemctl is-enabled --quiet "$other" 2>/dev/null; then
            if ask "$other is enabled and can fight with NetworkManager. Disable it from the next boot?" n; then
                run sudo systemctl disable "$other"
            fi
        fi
    done
    enable NetworkManager.service
    enable bluetooth.service
    enable fstrim.timer
    run systemctl --user enable mpd.service mpd-mpris.service || warn "enable mpd later: systemctl --user enable mpd mpd-mpris"
    if vbox; then enable vboxservice.service; fi

    step "Setting up the login screen"
    if [[ -e /etc/systemd/system/display-manager.service ]] && ! systemctl is-enabled --quiet sddm.service 2>/dev/null; then
        warn "another login manager is already enabled, leaving it alone"
    else
        enable sddm.service
    fi
    if [[ $login == 1 && -f "$FILES/sddm_theme" ]]; then
        name="$(cat "$FILES/sddm_theme")"
        run sudo mkdir -p /usr/share/sddm/themes /etc/sddm.conf.d
        if [[ "$name" == bruteon ]]; then
            run sudo bash "$FILES/sddm/bruteon/setup.sh" || warn "login theme setup failed"
        else
            run sudo cp -r "$FILES/sddm/$name" /usr/share/sddm/themes/
        fi
        if [[ -f /etc/sddm.conf ]] && grep -q '^Current=' /etc/sddm.conf; then
            run sudo sed -i.bruteon-backup "s/^Current=.*/Current=$name/" /etc/sddm.conf
        else
            run sudo sh -c "printf '[Theme]\nCurrent=%s\n' '$name' > /etc/sddm.conf.d/zz-bruteon.conf"
        fi
    fi

    if [[ "$(getent passwd "$USER" | cut -d: -f7)" != */fish ]] && ask "Make fish your default shell?" y; then
        run chsh -s /usr/bin/fish || warn "change it later with: chsh -s /usr/bin/fish"
    fi
fi

step "Done"
if virtual; then vm_note; fi
echo "Reboot, choose Hyprland on the login screen and sign in."
echo "A terminal opens once to build the title bars and theme Firefox."

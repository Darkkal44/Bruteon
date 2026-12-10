#!/usr/bin/env bash
# First login
RICE="$HOME/.local/share/bruteon"
Q="$HOME/.config/quickshell"
ok=1

step() { printf '\n\033[1m:: %s\033[0m\n' "$1"; }

# Wallpaper
step "Setting the wallpaper"
sleep 2
awww img "$(cat "$RICE/pending")" || ok=0

# Title bars
step "Building window title bars (asks for your password)"
if hyprpm update; then
    hyprpm list | grep -q hyprland-plugins || hyprpm add https://github.com/hyprwm/hyprland-plugins || ok=0
    hyprpm enable hyprbars || ok=0
    hyprpm reload || ok=0
else
    ok=0
fi

# Browser
step "Theming Firefox"
roots=("$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox")
profiles() { find "${roots[@]}" -mindepth 2 -maxdepth 2 -name prefs.js 2>/dev/null; }
if [[ -z "$(profiles)" ]]; then
    timeout 25 firefox --headless about:blank >/dev/null 2>&1
fi
python3 "$Q/scripts/firefox_theme.py" || ok=0
while read -r prefs; do
    user="$(dirname "$prefs")/user.js"
    for line in 'user_pref("sidebar.revamp", true);' 'user_pref("sidebar.verticalTabs", true);'; do
        grep -qxF "$line" "$user" 2>/dev/null || echo "$line" >> "$user"
    done
done < <(profiles)

hyprctl reload >/dev/null 2>&1

# Finish
if [[ $ok == 1 ]]; then
    rm -f "$RICE/pending"
    step "All set"
else
    step "Something failed above. This runs again at the next login."
fi
read -rp "Press Enter to close "

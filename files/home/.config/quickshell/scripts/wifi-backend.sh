#!/usr/bin/env bash
# Wifi backend
set -u
[ "$EUID" -eq 0 ] || exec sudo "$0" "$@"

CONF=/etc/NetworkManager/conf.d/wifi_backend.conf
BAK=/etc/NetworkManager/wifi_backend.conf.iwd-backup

wait_online() {
    for _ in $(seq 1 45); do
        [ "$(nmcli -t -f STATE general 2>/dev/null)" = "connected" ] && return 0
        sleep 1
    done
    return 1
}

to_iwd() {
    echo "==> Restoring NetworkManager + iwd"
    [ -f "$BAK" ] && mv "$BAK" "$CONF"
    systemctl stop wpa_supplicant 2>/dev/null
    systemctl mask wpa_supplicant
    systemctl enable --now iwd
    systemctl restart NetworkManager
    wait_online && echo "==> Back online (iwd)." || echo "!! Still offline. Run: nmcli device wifi connect <ssid> --ask"
}

to_wpa() {
    echo "==> Switching NetworkManager to wpa_supplicant"
    [ -f "$CONF" ] && mv "$CONF" "$BAK"
    systemctl unmask wpa_supplicant
    systemctl disable --now iwd
    systemctl restart NetworkManager
    sleep 2
    nmcli radio wifi on
    echo "==> Waiting up to 45s for Wi-Fi to reconnect..."
    if wait_online; then
        echo "==> Online with wpa_supplicant."
        nmcli -t -f DEVICE,STATE,CONNECTION device | grep -i wifi || nmcli device
        ip -4 -br addr | grep -v '^lo' || true
        echo "    Undo any time with: $0 iwd"
    else
        echo "!! No connection after 45s, rolling back."
        to_iwd
        exit 1
    fi
}

case "${1:-wpa}" in
    wpa) to_wpa ;;
    iwd) to_iwd ;;
    *) echo "usage: $0 [wpa|iwd]"; exit 2 ;;
esac

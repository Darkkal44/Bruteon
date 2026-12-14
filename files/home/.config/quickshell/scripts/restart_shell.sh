#!/usr/bin/env bash
# Restarts Quickshell so environment changes (interface scale) take effect.
set -u

Q="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

sleep 0.4

if command -v pkill >/dev/null; then
    pkill -x quickshell 2>/dev/null || true
    for _ in $(seq 1 25); do
        pgrep -x quickshell >/dev/null 2>&1 || break
        sleep 0.1
    done
fi

exec "$Q/scripts/start_shell.sh"

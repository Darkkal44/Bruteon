#!/usr/bin/env bash
# Starts Quickshell with the interface scale from Settings > Appearance.
set -euo pipefail

Q="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

scale="$(python3 - "$Q/data/settings.json" <<'PY'
import json, sys
try:
    with open(sys.argv[1]) as f:
        value = float(json.load(f).get("uiScale", 1.0))
except Exception:
    value = 1.0
print(max(0.75, min(2.0, value)))
PY
)"

# Clear any scale inherited from the previous shell process (also keeps a
# reset back to 100% working after a restart). Setting QT_SCALE_FACTOR=1
# unconditionally would override Wayland's per-monitor scaling.
unset QT_SCALE_FACTOR QT_SCALE_FACTOR_ROUNDING_POLICY

if [[ "$scale" != "1" && "$scale" != "1.0" ]]; then
    export QT_SCALE_FACTOR="$scale"
    export QT_SCALE_FACTOR_ROUNDING_POLICY=PassThrough
fi

# Software rendering in a VM.
if [[ -e "$HOME/.local/share/bruteon/vm" ]]; then
    export QT_QUICK_BACKEND=software
    export LIBGL_ALWAYS_SOFTWARE=1
fi

exec quickshell -p "$Q/shell.qml"

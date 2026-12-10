#!/usr/bin/env python3
# Focus window
import json
import subprocess
import sys


def main():
    out = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout
    windows = {c["pid"]: c["address"] for c in json.loads(out)}
    for pid in (int(a) for a in sys.argv[1:] if a.isdigit()):
        if pid in windows:
            subprocess.run(["hyprctl", "dispatch", 'hl.dsp.focus({ window = "address:%s" })' % windows[pid]])
            return


main()

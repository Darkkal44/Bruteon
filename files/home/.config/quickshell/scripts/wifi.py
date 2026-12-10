#!/usr/bin/env python3
import ipaddress
import json
import os
import subprocess
import sys
from typing import NoReturn


# Helpers
def nm(*args, secrets=False, timeout=40):
    cmd = ["nmcli"] + (["-s"] if secrets else []) + [str(a) for a in args]
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return r.returncode, r.stdout, r.stderr.strip()
    except subprocess.TimeoutExpired:
        return 124, "", "timed out"


def split_t(line):
    out, cur, esc = [], "", False
    for ch in line:
        if esc:
            cur += ch
            esc = False
        elif ch == "\\":
            esc = True
        elif ch == ":":
            out.append(cur)
            cur = ""
        else:
            cur += ch
    out.append(cur)
    return out


def fields(text):
    d = {}
    for line in text.splitlines():
        if ":" in line:
            k, v = line.split(":", 1)
            d.setdefault(k, v)
    return d


def out(obj) -> NoReturn:
    print(json.dumps(obj))
    sys.exit(0)


# Device
def wifi_device():
    _, o, _ = nm("-t", "-f", "DEVICE,TYPE,STATE", "device")
    for line in o.splitlines():
        p = split_t(line)
        if len(p) >= 3 and p[1] == "wifi":
            return p[0], p[2]
    return "", ""


# Profiles
def profiles():
    _, o, _ = nm("-t", "-f", "UUID,TYPE,NAME,ACTIVE", "connection", "show")
    rows = []
    for line in o.splitlines():
        p = split_t(line)
        if len(p) >= 4 and p[1] == "802-11-wireless":
            rows.append({"uuid": p[0], "name": p[2], "active": p[3] == "yes"})
    if not rows:
        return []
    _, o, _ = nm("-t", "-f", "connection.uuid,802-11-wireless.ssid,connection.timestamp", "connection", "show", *[r["uuid"] for r in rows])
    ssid_by_uuid, ts_by_uuid, cur = {}, {}, None
    for line in o.splitlines():
        if line.startswith("connection.uuid:"):
            cur = line.split(":", 1)[1]
        elif line.startswith("802-11-wireless.ssid:") and cur:
            ssid_by_uuid[cur] = line.split(":", 1)[1]
        elif line.startswith("connection.timestamp:") and cur:
            try:
                ts_by_uuid[cur] = int(line.split(":", 1)[1] or 0)
            except ValueError:
                ts_by_uuid[cur] = 0
    for r in rows:
        r["ssid"] = ssid_by_uuid.get(r["uuid"], r["name"])
        r["ts"] = ts_by_uuid.get(r["uuid"], 0)
    return rows


def profile_for(ssid, rows=None):
    rows = rows if rows is not None else profiles()
    match = [r for r in rows if r["ssid"] == ssid]
    if not match:
        return None
    match.sort(key=lambda r: (r["active"], r["ts"]), reverse=True)
    return match[0]


# State
def cmd_state(rescan):
    _, o, _ = nm("radio", "wifi")
    enabled = o.strip() == "enabled"
    dev, dstate = wifi_device()
    res = {"enabled": enabled, "device": dev, "deviceState": dstate, "networks": [], "saved": []}
    rows = profiles()
    res["saved"] = [{"ssid": r["ssid"], "uuid": r["uuid"], "active": r["active"]} for r in rows]
    if not enabled or not dev:
        out(res)
    _, o, _ = nm("-t", "-f", "IN-USE,SSID,BSSID,SIGNAL,SECURITY,FREQ,RATE", "device", "wifi", "list", "--rescan", "yes" if rescan else "no", timeout=25)
    best = {}
    for line in o.splitlines():
        p = split_t(line)
        if len(p) < 7 or not p[1]:
            continue
        net = {
            "active": p[0].strip() == "*",
            "ssid": p[1],
            "bssid": p[2],
            "signal": int(p[3] or 0),
            "security": "" if p[4] in ("", "--") else p[4],
            "freq": p[5],
            "rate": p[6],
        }
        prev = best.get(net["ssid"])
        if prev is None or net["active"] or (not prev["active"] and net["signal"] > prev["signal"]):
            best[net["ssid"]] = net
    for net in best.values():
        prof = profile_for(net["ssid"], rows)
        net["saved"] = prof is not None
        net["uuid"] = prof["uuid"] if prof else ""
        if prof and prof["active"]:
            net["active"] = True
    nets = sorted(best.values(), key=lambda n: (not n["active"], -n["signal"]))
    res["networks"] = nets
    out(res)


# Errors
def classify(err):
    e = err.lower()
    if "secrets were required" in e or "no secrets" in e or "802-1x supplicant" in e or "psk" in e and "invalid" in e or "password" in e and ("wrong" in e or "invalid" in e):
        return "password", "Wrong password, or the network needs one."
    if "no network with ssid" in e:
        return "notfound", "Network is out of range."
    if "timed out" in e or "timeout" in e:
        return "timeout", "Took too long to connect."
    if "ip configuration could not be reserved" in e or "dhcp" in e:
        return "dhcp", "Joined, but couldn't get an IP address."
    msg = err.splitlines()[-1] if err else "Could not connect."
    if msg.lower().startswith("error: "):
        msg = msg[7:]
    return "failed", msg[:120]


# Connect
def cmd_connect(ssid):
    password = os.environ.get("WIFI_PASS", "")
    hidden = os.environ.get("WIFI_HIDDEN", "") == "1"
    before = {r["uuid"] for r in profiles()}
    prof = profile_for(ssid)
    if prof and password:
        nm("connection", "modify", prof["uuid"], "wifi-sec.key-mgmt", "wpa-psk", "wifi-sec.psk", password)
    if prof:
        code, _, err = nm("--wait", "25", "connection", "up", prof["uuid"])
    else:
        args = ["--wait", "25", "device", "wifi", "connect", ssid]
        if password:
            args += ["password", password]
        if hidden:
            args += ["hidden", "yes"]
        code, _, err = nm(*args)
    if code == 0:
        out({"ok": True})
    kind, msg = classify(err)
    if not prof:
        for r in profiles():
            if r["uuid"] not in before and r["ssid"] == ssid:
                nm("connection", "delete", r["uuid"])
    out({"ok": False, "error": kind, "message": msg})


# Disconnect
def cmd_disconnect():
    for r in profiles():
        if r["active"]:
            nm("connection", "down", r["uuid"])
    out({"ok": True})


# Forget
def cmd_forget(ssid):
    for r in profiles():
        if r["ssid"] == ssid:
            nm("connection", "delete", r["uuid"])
    out({"ok": True})


# Details
def cmd_details(ssid):
    prof = profile_for(ssid)
    if not prof:
        out({"ok": False, "message": "Not a saved network."})
    keys = ",".join([
        "connection.autoconnect", "connection.autoconnect-priority", "connection.metered",
        "802-11-wireless.cloned-mac-address", "802-11-wireless.hidden",
        "802-11-wireless-security.key-mgmt",
        "ipv4.method", "ipv4.addresses", "ipv4.gateway", "ipv4.dns", "ipv4.ignore-auto-dns",
        "ipv6.method",
    ])
    _, o, _ = nm("-t", "-f", keys, "connection", "show", prof["uuid"])
    f = fields(o)
    d = {
        "ok": True,
        "uuid": prof["uuid"],
        "ssid": ssid,
        "active": prof["active"],
        "autoconnect": f.get("connection.autoconnect") == "yes",
        "priority": int(f.get("connection.autoconnect-priority") or 0),
        "metered": f.get("connection.metered", "unknown"),
        "mac": f.get("802-11-wireless.cloned-mac-address", "") or "",
        "hidden": f.get("802-11-wireless.hidden") == "yes",
        "security": f.get("802-11-wireless-security.key-mgmt", ""),
        "ipv4Method": f.get("ipv4.method", "auto"),
        "address": (f.get("ipv4.addresses", "") or "").split(",")[0].strip(),
        "gateway": f.get("ipv4.gateway", "") or "",
        "dns": (f.get("ipv4.dns", "") or "").replace(",", ", "),
        "ignoreAutoDns": f.get("ipv4.ignore-auto-dns") == "yes",
        "ipv6Method": f.get("ipv6.method", "auto"),
        "live": {},
    }
    if d["active"]:
        dev, _ = wifi_device()
        _, o, _ = nm("-t", "-f", "GENERAL.HWADDR,IP4,IP6", "device", "show", dev)
        live = {"mac": "", "ip": "", "gateway": "", "dns": [], "ip6": ""}
        for line in o.splitlines():
            k, _, v = line.partition(":")
            if k == "GENERAL.HWADDR":
                live["mac"] = v
            elif k.startswith("IP4.ADDRESS") and not live["ip"]:
                live["ip"] = v
            elif k == "IP4.GATEWAY":
                live["gateway"] = v
            elif k.startswith("IP4.DNS"):
                live["dns"].append(v)
            elif k.startswith("IP6.ADDRESS") and not live["ip6"] and not v.startswith("fe80"):
                live["ip6"] = v
        _, o, _ = nm("-t", "-f", "IN-USE,SIGNAL,FREQ,RATE,SECURITY,BSSID", "device", "wifi", "list", "--rescan", "no")
        for line in o.splitlines():
            p = split_t(line)
            if p and p[0].strip() == "*":
                live.update({"signal": int(p[1] or 0), "freq": p[2], "rate": p[3], "securityLabel": p[4], "bssid": p[5]})
                break
        d["live"] = live
    out(d)


def cmd_secret(ssid):
    prof = profile_for(ssid)
    if not prof:
        out({"ok": False})
    _, o, _ = nm("-s", "-g", "802-11-wireless-security.psk", "connection", "show", prof["uuid"])
    out({"ok": True, "psk": o.strip()})


# Apply
def valid_cidr(s):
    try:
        ipaddress.IPv4Interface(s if "/" in s else s + "/24")
        return True
    except ValueError:
        return False


def valid_ip(s):
    try:
        ipaddress.IPv4Address(s)
        return True
    except ValueError:
        return False


def cmd_apply(ssid):
    prof = profile_for(ssid)
    if not prof:
        out({"ok": False, "message": "Not a saved network."})
    try:
        s = json.loads(os.environ.get("WIFI_SET", "{}"))
    except json.JSONDecodeError:
        out({"ok": False, "message": "Bad settings."})
    args = [
        "connection.autoconnect", "yes" if s.get("autoconnect", True) else "no",
        "connection.metered", s.get("metered", "unknown"),
        "802-11-wireless.cloned-mac-address", s.get("mac", "") or "",
        "ipv6.method", s.get("ipv6Method", "auto"),
    ]
    dns = [x.strip() for x in (s.get("dns", "") or "").replace(";", ",").split(",") if x.strip()]
    for x in dns:
        if not valid_ip(x):
            out({"ok": False, "field": "dns", "message": "DNS \"" + x + "\" isn't a valid IPv4 address."})
    if s.get("ipv4Method") == "manual":
        addr = (s.get("address") or "").strip()
        gw = (s.get("gateway") or "").strip()
        if not valid_cidr(addr):
            out({"ok": False, "field": "address", "message": "Enter an address like 192.168.1.50/24."})
        if "/" not in addr:
            addr += "/24"
        if gw and not valid_ip(gw):
            out({"ok": False, "field": "gateway", "message": "Gateway isn't a valid IPv4 address."})
        if not dns:
            out({"ok": False, "field": "dns", "message": "Static IP needs at least one DNS server."})
        args += ["ipv4.method", "manual", "ipv4.addresses", addr, "ipv4.gateway", gw, "ipv4.dns", ",".join(dns), "ipv4.ignore-auto-dns", "yes"]
    else:
        args += ["ipv4.method", "auto", "ipv4.addresses", "", "ipv4.gateway", "", "ipv4.dns", ",".join(dns), "ipv4.ignore-auto-dns", "yes" if dns else "no"]
    psk = s.get("psk")
    if psk:
        if len(psk) < 8:
            out({"ok": False, "field": "psk", "message": "Passwords are at least 8 characters."})
        args += ["wifi-sec.psk", psk]
    code, _, err = nm("connection", "modify", prof["uuid"], *args)
    if code != 0:
        out({"ok": False, "message": classify(err)[1]})
    if prof["active"]:
        code, _, err = nm("--wait", "25", "connection", "up", prof["uuid"])
        if code != 0:
            out({"ok": False, "message": "Saved, but reconnecting failed: " + classify(err)[1]})
    out({"ok": True})


# Main
def main():
    a = sys.argv[1:]
    if not a:
        out({"ok": False, "message": "usage"})
    c = a[0]
    arg = a[1] if len(a) > 1 else ""
    if c == "state":
        cmd_state(arg == "rescan")
    elif c == "connect":
        cmd_connect(arg)
    elif c == "disconnect":
        cmd_disconnect()
    elif c == "forget":
        cmd_forget(arg)
    elif c == "details":
        cmd_details(arg)
    elif c == "secret":
        cmd_secret(arg)
    elif c == "apply":
        cmd_apply(arg)
    out({"ok": False, "message": "unknown command"})


main()

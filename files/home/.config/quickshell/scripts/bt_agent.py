#!/usr/bin/env python3
import json
import os
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

try:
    gi.require_version("GLibUnix", "2.0")
    from gi.repository import GLibUnix
    fd_add = GLibUnix.fd_add_full
except (ValueError, ImportError, AttributeError):
    fd_add = GLib.unix_fd_add_full

BLUEZ = "org.bluez"
DEVICE = "org.bluez.Device1"
ADAPTER = "org.bluez.Adapter1"
PROPS = "org.freedesktop.DBus.Properties"
PATH = "/org/quickshell/btagent"

XML = """
<node>
  <interface name="org.bluez.Agent1">
    <method name="Release"/>
    <method name="RequestPinCode"><arg type="o" direction="in"/><arg type="s" direction="out"/></method>
    <method name="DisplayPinCode"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
    <method name="RequestPasskey"><arg type="o" direction="in"/><arg type="u" direction="out"/></method>
    <method name="DisplayPasskey"><arg type="o" direction="in"/><arg type="u" direction="in"/><arg type="q" direction="in"/></method>
    <method name="RequestConfirmation"><arg type="o" direction="in"/><arg type="u" direction="in"/></method>
    <method name="RequestAuthorization"><arg type="o" direction="in"/></method>
    <method name="AuthorizeService"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
    <method name="Cancel"/>
  </interface>
</node>
"""


# Output
def emit(**data):
    sys.stdout.write(json.dumps(data) + "\n")
    sys.stdout.flush()


# State
bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
pending = {}
outgoing = {}
counter = [0]
auto = {"on": False, "timer": 0, "delay": 15, "busy": None, "turn": 0}
manual_off = set()


# Dbus
def call(path, iface, method, args=None, timeout=30000, done=None):
    if done is None:
        return bus.call_sync(BLUEZ, path, iface, method, args, None, Gio.DBusCallFlags.NONE, timeout, None)

    def finish(conn, res):
        try:
            conn.call_finish(res)
            done(None)
        except GLib.Error as e:
            done(e)

    bus.call(BLUEZ, path, iface, method, args, None, Gio.DBusCallFlags.NONE, timeout, None, finish)


def objects():
    return call("/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects").unpack()[0]


def get_all(path, iface):
    try:
        return call(path, PROPS, "GetAll", GLib.Variant("(s)", (iface,))).unpack()[0]
    except GLib.Error:
        return {}


def set_prop(path, iface, name, value):
    try:
        call(path, PROPS, "Set", GLib.Variant("(ssv)", (iface, name, value)))
        return True
    except GLib.Error as e:
        emit(ev="log", message=name + ": " + e.message)
        return False


def device_path(address):
    for path, ifaces in objects().items():
        if DEVICE in ifaces and ifaces[DEVICE].get("Address") == address:
            return path
    return None


def adapter_paths():
    return [p for p, i in objects().items() if ADAPTER in i]


def describe(path):
    p = get_all(path, DEVICE)
    return {
        "address": p.get("Address", path.rsplit("dev_", 1)[-1].replace("_", ":")),
        "name": p.get("Alias") or p.get("Address", "Unknown device"),
        "paired": bool(p.get("Paired", False)),
        "trusted": bool(p.get("Trusted", False)),
        "incoming": path not in outgoing,
    }


# Errors
def explain(err):
    text = Gio.DBusError.get_remote_error(err) or ""
    msg = err.message or ""
    low = (text + " " + msg).lower()
    if "authenticationfailed" in low:
        return "Pairing failed. Check the code and try again."
    if "authenticationcanceled" in low:
        return "Pairing was cancelled."
    if "authenticationrejected" in low:
        return "The device rejected pairing."
    if "authenticationtimeout" in low or "timeout" in low:
        return "Timed out waiting for the device."
    if "connectionattemptfailed" in low or "page-timeout" in low or "host is down" in low:
        return "Device didn't respond. Is it on, nearby and in pairing mode?"
    if "profile-unavailable" in low:
        return "No usable service on this device."
    if "inprogress" in low or "busy" in low:
        return "Another Bluetooth action is still running."
    if "notready" in low or "not-powered" in low:
        return "Bluetooth isn't ready yet."
    if "doesnotexist" in low or "unknownobject" in low:
        return "Device disappeared. Scan again."
    tail = msg.split(":")[-1].strip()
    return tail or "Bluetooth action failed."


# Actions
def state(address, step, message=""):
    emit(ev="state", address=address, step=step, message=message)


def connect(address, path, after_pair=False):
    state(address, "connecting")

    def done(err):
        if err is not None and auto["busy"] == path and "InProgress" in (Gio.DBusError.get_remote_error(err) or "") + err.message:
            GLib.timeout_add(3000, lambda: connect(address, path, after_pair) or False)
            return
        outgoing.pop(path, None)
        if err is None or "AlreadyConnected" in err.message:
            state(address, "done", "Connected")
        elif after_pair:
            state(address, "done", "Paired")
        else:
            state(address, "failed", explain(err))

    call(path, DEVICE, "Connect", timeout=40000, done=done)


def pair(address):
    path = device_path(address)
    if not path:
        state(address, "failed", "Device disappeared. Scan again.")
        return
    adapter = get_all(path, DEVICE).get("Adapter")
    if adapter:
        set_prop(adapter, ADAPTER, "Pairable", GLib.Variant("b", True))
    outgoing[path] = address
    state(address, "pairing")

    def done(err):
        dismiss(path)
        if err is None or "AlreadyExists" in err.message:
            set_prop(path, DEVICE, "Trusted", GLib.Variant("b", True))
            GLib.timeout_add(700, lambda: connect(address, path, True) or False)
        else:
            outgoing.pop(path, None)
            state(address, "failed", explain(err))

    call(path, DEVICE, "Pair", timeout=70000, done=done)


def simple(address, method, label):
    path = device_path(address)
    if not path:
        state(address, "failed", "Device disappeared. Scan again.")
        return
    if method == "Disconnect":
        manual_off.add(address)
    if method == "Connect":
        manual_off.discard(address)
        set_prop(path, DEVICE, "Trusted", GLib.Variant("b", True))
        connect(address, path)
        return

    def done(err):
        if err is None:
            state(address, "done", label)
        else:
            state(address, "failed", explain(err))

    call(path, DEVICE, method, done=done)


def cancel(address):
    path = device_path(address)
    if not path:
        return
    outgoing.pop(path, None)
    dismiss(path)
    call(path, DEVICE, "CancelPairing", done=lambda err: state(address, "failed", "Pairing was cancelled."))


def forget(address):
    path = device_path(address)
    if not path:
        return
    adapter = get_all(path, DEVICE).get("Adapter")
    if not adapter:
        return

    def done(err):
        state(address, "done" if err is None else "failed", "Removed" if err is None else explain(err))

    call(adapter, ADAPTER, "RemoveDevice", GLib.Variant("(o)", (path,)), done=done)


# Reconnect
def schedule(seconds):
    if auto["timer"]:
        GLib.source_remove(auto["timer"])
        auto["timer"] = 0
    if auto["on"]:
        auto["timer"] = GLib.timeout_add_seconds(seconds, tick)


def restart_auto(seconds):
    auto["delay"] = 15
    schedule(seconds)


def candidates():
    tree = objects()
    ready = {p for p, i in tree.items() if ADAPTER in i and i[ADAPTER].get("Powered") and not i[ADAPTER].get("Discovering")}
    audio = [(p, i[DEVICE]) for p, i in tree.items() if DEVICE in i and str(i[DEVICE].get("Icon", "")).startswith("audio")]
    if any(d.get("Connected") for _, d in audio):
        return []
    return [p for p, d in audio if d.get("Adapter") in ready and d.get("Paired") and d.get("Trusted") and d.get("Address") not in manual_off]


def tick():
    auto["timer"] = 0
    try:
        if auto["busy"] is None and not outgoing and not pending:
            found = candidates()
            if found:
                path = found[auto["turn"] % len(found)]
                auto["turn"] += 1
                auto["busy"] = path

                def done(err):
                    auto["busy"] = None

                call(path, DEVICE, "Connect", timeout=20000, done=done)
    except GLib.Error as e:
        emit(ev="log", message=e.message)
    auto["delay"] = min(60, auto["delay"] * 2)
    schedule(auto["delay"])
    return False


def on_props(conn, sender, path, iface, signal, params):
    name, changed, _ = params.unpack()
    if name == ADAPTER and "Powered" in changed:
        if changed["Powered"]:
            manual_off.clear()
            restart_auto(2)
    elif name == DEVICE and "Connected" in changed:
        if changed["Connected"]:
            manual_off.discard(get_all(path, DEVICE).get("Address", ""))
        else:
            restart_auto(15)


# Prompts
def ask(kind, invocation, path, **extra):
    counter[0] += 1
    pid = counter[0]
    pending[pid] = (kind, invocation, path)
    emit(ev="prompt", id=pid, kind=kind, **describe(path), **extra)


def show(kind, path, **extra):
    emit(ev="prompt", id=0, kind=kind, **describe(path), **extra)


def dismiss(path=None):
    for pid, (_, invocation, p) in list(pending.items()):
        if path is None or p == path:
            pending.pop(pid)
            invocation.return_dbus_error("org.bluez.Error.Canceled", "Canceled")
    emit(ev="dismiss")


def reply(pid, ok, value):
    entry = pending.pop(pid, None)
    if not entry:
        return
    kind, invocation, path = entry
    if not ok:
        invocation.return_dbus_error("org.bluez.Error.Rejected", "Rejected")
        return
    if kind == "pin":
        invocation.return_value(GLib.Variant("(s)", (value,)))
    elif kind == "passkey":
        digits = "".join(c for c in value if c.isdigit())[:6]
        invocation.return_value(GLib.Variant("(u)", (int(digits or 0),)))
    else:
        invocation.return_value(None)
    if path not in outgoing and kind in ("confirm", "authorize", "pin", "passkey"):
        watch_incoming(path)


def watch_incoming(path):
    count = [0]

    def check():
        count[0] += 1
        p = get_all(path, DEVICE)
        if p.get("Paired"):
            set_prop(path, DEVICE, "Trusted", GLib.Variant("b", True))
            state(p.get("Address", ""), "done", "Paired with " + p.get("Alias", "device"))
            emit(ev="dismiss")
            return False
        return count[0] < 30

    GLib.timeout_add(1000, check)


# Agent
def on_call(conn, sender, obj, iface, method, params, invocation):
    args = params.unpack()
    if method == "Release":
        invocation.return_value(None)
    elif method == "Cancel":
        for pid in list(pending):
            pending.pop(pid)
        emit(ev="dismiss")
        invocation.return_value(None)
    elif method == "RequestPinCode":
        ask("pin", invocation, args[0])
    elif method == "RequestPasskey":
        ask("passkey", invocation, args[0])
    elif method == "RequestConfirmation":
        ask("confirm", invocation, args[0], code="%06d" % args[1])
    elif method == "RequestAuthorization":
        if args[0] in outgoing:
            invocation.return_value(None)
        else:
            ask("authorize", invocation, args[0])
    elif method == "AuthorizeService":
        info = get_all(args[0], DEVICE)
        if args[0] in outgoing or info.get("Trusted") or info.get("Paired"):
            invocation.return_value(None)
        else:
            ask("service", invocation, args[0])
    elif method == "DisplayPinCode":
        invocation.return_value(None)
        show("display", args[0], code=args[1], entered=0)
    elif method == "DisplayPasskey":
        invocation.return_value(None)
        show("display", args[0], code="%06d" % args[1], entered=args[2])


# Register
def register():
    try:
        call("/org/bluez", "org.bluez.AgentManager1", "RegisterAgent", GLib.Variant("(os)", (PATH, "KeyboardDisplay")))
        call("/org/bluez", "org.bluez.AgentManager1", "RequestDefaultAgent", GLib.Variant("(o)", (PATH,)))
        for a in adapter_paths():
            if get_all(a, ADAPTER).get("Powered"):
                set_prop(a, ADAPTER, "Pairable", GLib.Variant("b", True))
        emit(ev="ready")
    except GLib.Error as e:
        emit(ev="error", message=explain(e))


# Input
buffer = [b""]


def on_input(fd, condition):
    chunk = os.read(fd, 4096)
    if not chunk:
        loop.quit()
        return False
    buffer[0] += chunk
    while b"\n" in buffer[0]:
        line, buffer[0] = buffer[0].split(b"\n", 1)
        try:
            msg = json.loads(line)
            handle(msg)
        except Exception as e:
            emit(ev="error", message=str(e))
    return True


def handle(msg):
    cmd = msg.get("cmd")
    address = msg.get("address", "")
    if cmd == "pair":
        pair(address)
    elif cmd == "connect":
        simple(address, "Connect", "Connected")
    elif cmd == "disconnect":
        simple(address, "Disconnect", "Disconnected")
    elif cmd == "cancel":
        cancel(address)
    elif cmd == "forget":
        forget(address)
    elif cmd == "auto":
        auto["on"] = bool(msg.get("on"))
        restart_auto(3)
    elif cmd == "reply":
        reply(int(msg.get("id", 0)), bool(msg.get("ok")), str(msg.get("value", "")))


# Main
node = Gio.DBusNodeInfo.new_for_xml(XML)
bus.register_object(PATH, node.interfaces[0], on_call, None, None)
loop = GLib.MainLoop()
bus.signal_subscribe(BLUEZ, PROPS, "PropertiesChanged", None, None, Gio.DBusSignalFlags.NONE, on_props)
Gio.bus_watch_name_on_connection(bus, BLUEZ, Gio.BusNameWatcherFlags.NONE, lambda *a: register(), None)
fd_add(GLib.PRIORITY_DEFAULT, 0, GLib.IOCondition.IN | GLib.IOCondition.HUP, on_input)
loop.run()

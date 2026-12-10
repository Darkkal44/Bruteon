#!/usr/bin/env python3
# Camera watch
import ctypes
import glob
import json
import os
import select
import struct
import time

OPEN = 0x20
CLOSE = 0x08 | 0x10
CREATE = 0x100

libc = ctypes.CDLL(None, use_errno=True)
fd = libc.inotify_init1(os.O_NONBLOCK)
watched = {}


# Watches
def watch(path, mask):
    wd = libc.inotify_add_watch(fd, path.encode(), mask)
    if wd >= 0:
        watched[path] = wd


def devices():
    for path in glob.glob("/dev/video*"):
        watch(path, OPEN | CLOSE)


# Users
def users():
    names = set()
    for entry in glob.iglob("/proc/[0-9]*/fd/*"):
        try:
            if not os.readlink(entry).startswith("/dev/video"):
                continue
            pid = entry.split("/")[2]
            with open("/proc/%s/comm" % pid) as f:
                names.add(f.read().strip())
        except OSError:
            continue
    return sorted(names)


def drain():
    new = False
    try:
        data = os.read(fd, 4096)
    except BlockingIOError:
        return False
    i = 0
    while i + 16 <= len(data):
        _, mask, _, size = struct.unpack_from("iIII", data, i)
        new = new or bool(mask & CREATE)
        i += 16 + size
    return new


# Waiting
def wait(fd, seconds):
    p = select.poll()
    p.register(fd, select.POLLIN)
    p.register(1, 0)
    ready = p.poll(None if seconds is None else seconds * 1000)
    if any(f == 1 for f, _ in ready):
        raise SystemExit
    return bool(ready)


# Main
def main():
    watch("/dev", CREATE)
    devices()
    last = None
    while True:
        now = users()
        if now != last:
            print(json.dumps(now), flush=True)
            last = now
        if wait(fd, 3 if now else None):
            time.sleep(0.4)
            if drain():
                time.sleep(0.6)
                devices()


main()

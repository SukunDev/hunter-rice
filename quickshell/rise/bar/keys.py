#!/usr/bin/env python3
# bongo: на нажатие печатает "l1"/"r1" (левая или правая половина клавиатуры; левая и правая кнопка мыши), а "l0"/"r0" —
# когда на этой стороне отпущено последнее зажатое. Автоповтор (value 2) и прочие кнопки мыши пропускаются.
# Сами коды клавиш никуда не уходят. Нужен доступ к /dev/input (группа input). Клавиатуры пересканируются раз в 3 с.
import os, re, select, struct, sys, time

EV_KEY = 1
FMT = "llHHi"
SIZE = struct.calcsize(FMT)
# esc, 1-5, tab, q-t, lctrl, a-g, `, lshift, z-b, lalt, caps
LEFT = {1, 2, 3, 4, 5, 6, 15, 16, 17, 18, 19, 20, 29, 30, 31, 32, 33, 34, 41, 42, 44, 45, 46, 47, 48, 56, 58}
BTN_LEFT, BTN_RIGHT = 0x110, 0x111
LEFT.add(BTN_LEFT)


def wanted(code):
    # клавиши — да; из кнопок (0x100…0x15f, 0x220…0x2ff) только левая и правая мыши
    if code in (BTN_LEFT, BTN_RIGHT):
        return True
    return not (0x100 <= code < 0x160 or 0x220 <= code < 0x300)


def has(words, bit):
    words = words[::-1]  # в /proc старшие слова первыми
    i = bit // 64
    return i < len(words) and words[i] >> bit % 64 & 1


def keyboards():
    found = set()
    try:
        text = open("/proc/bus/input/devices").read()
    except OSError:
        return found
    for block in text.split("\n\n"):
        h = re.search(r"^H: Handlers=(.*)$", block, re.M)
        k = re.search(r"^B: KEY=(.*)$", block, re.M)
        if not h or not k:
            continue
        words = [int(w, 16) for w in k.group(1).split()]
        # клавиатура — есть KEY_A (не кнопки питания и хоткеи); мышь или тачпад — есть BTN_LEFT
        if not has(words, 30) and not has(words, BTN_LEFT):
            continue
        ev = re.search(r"\bevent(\d+)\b", h.group(1))
        if ev:
            found.add("/dev/input/event" + ev.group(1))
    return found


fds = {}  # fd -> path
held = {}  # fd -> {код: "l"|"r"} зажатые сейчас


def release(fd):
    gone = held.pop(fd, {})
    for side in set(gone.values()):
        if not any(side in h.values() for h in held.values()):
            sys.stdout.write(side + "0\n")


def sync():
    want = keyboards()
    have = set(fds.values())
    for fd, path in list(fds.items()):
        if path not in want:
            os.close(fd)
            del fds[fd]
            release(fd)
    for path in want - have:
        try:
            fds[os.open(path, os.O_RDONLY | os.O_NONBLOCK)] = path
        except OSError:
            pass


last = 0.0
while True:
    if time.monotonic() - last > 3:
        sync()
        last = time.monotonic()
    ready, _, _ = select.select(list(fds), [], [], 3)
    for fd in ready:
        try:
            data = os.read(fd, SIZE * 64)
        except OSError:
            os.close(fd)
            fds.pop(fd, None)
            release(fd)
            continue
        for i in range(0, len(data) - SIZE + 1, SIZE):
            _, _, typ, code, value = struct.unpack_from(FMT, data, i)
            if typ != EV_KEY or value == 2 or not wanted(code):
                continue
            side = "l" if code in LEFT else "r"
            keys = held.setdefault(fd, {})
            if value == 1:
                keys[code] = side
                sys.stdout.write(side + "1\n")
            elif keys.pop(code, None) and not any(side in h.values() for h in held.values()):
                sys.stdout.write(side + "0\n")
    sys.stdout.flush()

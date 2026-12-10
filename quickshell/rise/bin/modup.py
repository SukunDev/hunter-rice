#!/usr/bin/env python3
# rise · modup — prints "up" once the given modifier is let go (Super for the Hunting Map, Alt for Alt-Tab).
# Hyprland sends no release bind for a modifier once another key (Tab) was pressed while it was held, so the shell asks
# the kernel instead. Runs only while those panels are open; reads key events from /dev/input (needs the `input` group)
# and looks at nothing but the key codes it was given — every other key is ignored and never printed.
#   modup.py 125 126      → "up" when Super (left/right) is released, or at once if it isn't held right now
import fcntl, glob, os, select, struct, sys

codes = {int(c) for c in sys.argv[1:]}
EV_KEY, FMT = 1, "llHHi"
SIZE = struct.calcsize(FMT)
EVIOCGKEY = (2 << 30) | (96 << 16) | (ord("E") << 8) | 0x18   # current key state, KEY_MAX/8+1 bytes

fds = []
for path in glob.glob("/dev/input/event*"):
    try:
        fds.append(os.open(path, os.O_RDONLY | os.O_NONBLOCK))
    except OSError:
        pass
if not fds:
    print("noaccess", flush=True)
    sys.exit(1)

def held(fd):
    try:
        state = fcntl.ioctl(fd, EVIOCGKEY, bytes(96))
    except OSError:
        return False
    return any(state[c // 8] >> (c % 8) & 1 for c in codes)

# already let go before we got here (a quick Alt+Tab tap): answer straight away
if not any(held(fd) for fd in fds):
    print("up", flush=True)

while fds:
    ready, _, _ = select.select(fds, [], [])
    for fd in ready:
        try:
            data = os.read(fd, SIZE * 64)
        except BlockingIOError:
            continue
        except OSError:
            fds.remove(fd)
            continue
        for i in range(0, len(data) - SIZE + 1, SIZE):
            _, _, kind, code, value = struct.unpack_from(FMT, data, i)
            if kind == EV_KEY and value == 0 and code in codes:
                print("up", flush=True)

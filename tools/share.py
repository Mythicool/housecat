"""Shares the processor fairly between the games of the tests, the shells of the agents and the user. One runs for all sessions, tools/turn.py starts it, and it ends when no game ran for 15 minutes.
Every game of this project runs below normal, also one with a window, which Godot puts above normal by itself.
(24 Dec 2026: on a full processor the games with a window took everything, tests without one got 18 seconds in 5 minutes and died at their time limit. Normal priority for all brought the games nothing, measured twice.)
usage: share.py, or share.py once: looks one time and prints what it does."""
import ctypes, os, sys, time
from ctypes import wintypes as w
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import turn
K, NT, BELOW, NAMES = turn.K, ctypes.WinDLL("ntdll"), 0x4000, {0x20: "normal", 0x4000: "below normal", 0x8000: "above normal", 0x40: "idle", 0x80: "high", 0x100: "realtime"}


def command(h):
    """The command line of a process."""
    b, n = ctypes.create_string_buffer(8192), w.ULONG()
    if NT.NtQueryInformationProcess(h, 60, b, 8192, ctypes.byref(n)):
        return ""
    size = int.from_bytes(b.raw[:2], "little")
    return b.raw[16:16 + size].decode("utf-16-le", "replace")


def look(tell=False):
    """Puts every game of this project below normal. Returns how many games run."""
    n = 0
    for pid, (_, name) in turn.processes().items():
        if not name.startswith("godot") or "console" in name:
            continue
        h = K.OpenProcess(0x1200, False, pid)
        if not h:
            continue
        h = w.HANDLE(h)
        c = command(h)
        if "housecat" in c.lower():      # other games made with Godot are none of our business
            n += 1
            now = K.GetPriorityClass(h)
            if now != BELOW:
                K.SetPriorityClass(h, BELOW)
            if tell:
                print("%6d  %s -> %s   %s" % (pid, NAMES.get(now, now), NAMES[K.GetPriorityClass(h)], c[c.find("--auto"):][:80]))
        K.CloseHandle(h)
    return n


if __name__ == "__main__":
    if "once" in sys.argv:
        look(True)
        sys.exit()
    K.CreateMutexW(None, False, turn.SHARE)
    if ctypes.get_last_error() == 183:      # another one does it already
        sys.exit()
    quiet, last = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "shots", ".turns", "quiet"), time.monotonic()
    while time.monotonic() - last < 900:
        if not os.path.isdir(quiet) and look():      # a speed test runs as it would for a player
            last = time.monotonic()
        time.sleep(3)

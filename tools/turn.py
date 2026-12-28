"""The queue of the tests, see take_turn in tools/env.sh. One of these waits for one test, and it starts no other program while it waits.
(24 Dec 2026: 40 waiting tests asked for a place with mkdir, sleep, python and tasklist, about 100 new programs per second. The games got 1.6 of 8 threads.)

usage: turn.py <folder of the places> <window|blind|bench|quiet> <MiB it needs or auto for a window> <pid of the bash> <its pid in Windows> <time of arrival> <seconds>
Prints the place that it took, or "wait <reason>" when the seconds are over. The script then clears away dead places and asks again with the same time of arrival.

A place is a folder with the files pid, win, need and, for a live bench, bench. A ticket is a file in shots/.queue: <arrival>_<kind>_<pid in Windows>.
First come, first served, for each kind on its own: a test with a window that waits for memory does not hold up a small one."""
import ctypes, os, shutil, subprocess, sys, time
from ctypes import wintypes as w

# Which places a kind may use, the best one first. At most four games at once: a fifth one was tried on 24 Dec 2026, all together were no faster (4 cores), and the page file grew by 4 GB in half an hour.
PLACES = {"window": "321", "blind": "432", "bench": "12", "quiet": ""}
# 26 Dec: 4.5 GB of Windows commit after the snow shader fix. Allow another half GiB.
# For older builds (8.4 GB) use NEED=9216. The system margin in room() is separate.
WINDOW_MB = 5 * 1024
K = ctypes.WinDLL("kernel32", use_last_error=True)
K.OpenProcess.restype = w.HANDLE
K.CreateToolhelp32Snapshot.restype = w.HANDLE
K.OpenMutexW.restype = w.HANDLE
K.CreateFileW.restype = w.HANDLE
SHARE = "Local\\housecat_share"
FAKE = os.environ.get("TURN_FAKE", "")      # for tools/t_turn.sh: "<MB of memory>,<MB on C:>,<seconds since a person plays, or ->"


class Memory(ctypes.Structure):
    _fields_ = [("dwLength", w.DWORD), ("dwMemoryLoad", w.DWORD)] + [(n, ctypes.c_ulonglong) for n in ("total", "avail", "totalPage", "availPage", "totalVirtual", "availVirtual", "ext")]


class Entry(ctypes.Structure):
    _fields_ = [("dwSize", w.DWORD), ("usage", w.DWORD), ("pid", w.DWORD), ("heap", ctypes.c_size_t), ("module", w.DWORD), ("threads", w.DWORD), ("parent", w.DWORD), ("pri", w.LONG), ("flags", w.DWORD), ("exe", w.WCHAR * 260)]


def processes():
    """{pid: (pid of the parent, name)} of everything that runs."""
    s, e, r = w.HANDLE(K.CreateToolhelp32Snapshot(2, 0)), Entry(), {}
    e.dwSize = ctypes.sizeof(Entry)
    ok = K.Process32FirstW(s, ctypes.byref(e))
    while ok:
        r[e.pid] = (e.parent, e.exe.lower())
        ok = K.Process32NextW(s, ctypes.byref(e))
    K.CloseHandle(s)
    return r


def born(pid):
    """When a process began, in seconds since 1970. 0 when it does not run any more."""
    h = K.OpenProcess(0x1000, False, int(pid))
    if not h:
        return 0.0
    h, t, code = w.HANDLE(h), [w.FILETIME() for _ in range(4)], w.DWORD()
    ok = K.GetExitCodeProcess(h, ctypes.byref(code)) and code.value == 259 and K.GetProcessTimes(h, *[ctypes.byref(x) for x in t])
    K.CloseHandle(h)
    return ((t[0].dwHighDateTime << 32) + t[0].dwLowDateTime) / 1e7 - 11644473600 if ok else 0.0


def read(path):
    """The text of a small file. It is opened so that its owner can delete it at the same moment (open() of Python would forbid that)."""
    h = K.CreateFileW(path, 0x80000000, 7, None, 3, 0, None)
    if h in (None, w.HANDLE(-1).value):
        return ""
    b, n = ctypes.create_string_buffer(64), w.DWORD()
    K.ReadFile(w.HANDLE(h), b, 64, ctypes.byref(n), None)
    K.CloseHandle(w.HANDLE(h))
    return b.raw[:n.value].decode("ascii", "ignore").strip()


def memory():
    """What Windows can still promise to programs, and what is free on C:, both in MB."""
    if FAKE:
        return tuple(int(x) for x in FAKE.split(",")[:2])
    m = Memory()
    m.dwLength = ctypes.sizeof(Memory)
    K.GlobalMemoryStatusEx(ctypes.byref(m))
    return m.availPage // 1048576, shutil.disk_usage("C:/").free // 1048576


def person():
    """For how many seconds somebody has had the finished game open, or None."""
    if FAKE:
        s = FAKE.split(",")[2]
        return None if s == "-" else float(s)
    since = [born(p) for p, (_, n) in processes().items() if n == "housecat.exe"]
    return time.time() - max(since) if any(since) else None


def share():
    """Starts tools/share.py when it does not run. It keeps the games from starving, and the user from waiting for the games."""
    h = K.OpenMutexW(0x100000, False, SHARE)
    if h:
        K.CloseHandle(w.HANDLE(h))
    elif not FAKE:
        subprocess.Popen([sys.executable, "-S", os.path.join(os.path.dirname(os.path.abspath(__file__)), "share.py")], stdin=-3, stdout=-3, stderr=-3, creationflags=0x08000208, close_fds=True)      # no window, a group of its own, lives on without its parent


class Turns:
    def __init__(self, folder):
        self.dir, self.line = folder, os.path.join(os.path.dirname(folder), ".queue")
        os.makedirs(self.dir, exist_ok=True)
        os.makedirs(self.line, exist_ok=True)

    def taken(self, place):
        d = os.path.join(self.dir, place)
        pid = read(os.path.join(d, "win"))      # places of older versions have no such file, the script looks after them
        try:
            made = os.path.getmtime(d)
        except OSError:
            return os.path.isdir(d)
        if pid and not 0 < born(pid) <= made + 2:      # the owner is gone, or Windows has given its number to a younger program
            shutil.rmtree(d, ignore_errors=True)
            return os.path.isdir(d)
        return True

    def tests(self):
        """The places on which a test runs. A live bench is none."""
        return [p for p in "123456789" if self.taken(p) and not os.path.exists(os.path.join(self.dir, p, "bench"))]

    def ahead(self, ticket):
        """How many living tickets of the same kind came before this one."""
        arrival, kind, _ = ticket.split("_")
        n = 0
        for t in sorted(os.listdir(self.line)):
            p = t.split("_")
            if len(p) != 3 or p[1] != kind or t == ticket or (p[0], p[2]) > (arrival, ticket.split("_")[2]):
                continue
            try:
                made = os.path.getmtime(os.path.join(self.line, t))
            except OSError:
                continue
            if 0 < born(p[2]) <= made + 2:      # the same again: a younger program with this number is not the one that waits
                n += 1
            else:
                self.drop(t)
        return n

    def drop(self, ticket):
        try:
            os.remove(os.path.join(self.line, ticket))
        except OSError:
            pass

    def promised(self):
        """Places that an old waiting loop was sent to in the last seconds, but has not taken yet (tools/room.py)."""
        n = 0
        for t in os.listdir(self.line):
            if t.startswith("sent_"):
                if time.time() - float(t.split("_")[1]) < 8:
                    n += 1
                else:
                    self.drop(t)
        return n

    def room(self, need, own=None):
        """Allow for starts whose full cost is not yet visible in Windows' available commit."""
        a, c = memory()
        others = False
        for p in "123456789":
            if p == own or not self.taken(p):
                continue
            d = os.path.join(self.dir, p)
            try:
                age = time.time() - os.path.getmtime(d)
            except OSError:
                continue
            others = True      # even a resting bench still uses memory
            if age < 90:       # a window took 73 to 80 s to finish starting on 26 Dec
                text = read(os.path.join(d, "need"))
                reserved = (int(text) if text.isdecimal() else 0) or WINDOW_MB
                if reserved >= 1500:
                    a -= reserved
                elif age < 60:
                    a -= reserved * 2 // 3
        return a >= need + (2000 if others else 300) and c >= (1200 if others else 250)

    def why_not(self, kind, need, ticket):
        """(reason to wait or None, free places)"""
        if kind != "quiet" and self.taken("quiet"):
            return "a speed test runs, this one waits", []
        free = [p for p in PLACES[kind] if not self.taken(p)]
        n = self.ahead(ticket)
        if kind == "quiet":
            if n or self.taken("quiet"):
                return "another speed test is first", []
        else:
            if len(free) - self.promised() <= n:
                return "all places are taken, %d of this kind %s first" % (n, "is" if n == 1 else "are"), []
            t = person()
            if t is not None and (t < 1500 or self.tests()):      # or their game stutters. After 25 minutes one at a time, perhaps it was only left open
                return "somebody plays the finished game, this test waits", []
        if not self.room(need):
            return "waits for memory: %d MB of memory, %d MB on C: free" % memory(), []
        return None, free

    def take(self, place, need, pid, win, bench):
        d = os.path.join(self.dir, place)
        try:
            os.mkdir(d)
        except OSError:
            return False
        for name, text in (("win", win), ("pid", pid), ("need", need)) + ((("bench", ""),) if bench else ()):
            with open(os.path.join(d, name), "w", newline="\n") as f:
                f.write("%s\n" % text)
        return True


def main():
    folder, kind, need, pid, win, arrival, seconds = sys.argv[1:8]
    need = WINDOW_MB if need == "auto" else int(need)
    q, end, why = Turns(os.path.abspath(folder)), time.monotonic() + float(seconds), ""
    ticket = "%020d_%s_%s" % (int(arrival), kind, win)
    open(os.path.join(q.line, ticket), "a").close()
    share()
    while born(win):      # nobody waits for a place any more when the script has gone
        why, free = q.why_not(kind, need, ticket)
        if not why:
            for p in (free if kind != "quiet" else ["quiet"]):
                if q.take(p, need, pid, win, kind == "bench"):
                    if p == "quiet":
                        while born(win):
                            while q.tests() and born(win):
                                time.sleep(0.5)
                            time.sleep(2)
                            if not q.tests():      # one that had looked just before may have begun meanwhile
                                break
                    # Two different places may have been claimed together, or memory may
                    # have filled up while quiet waited for the other tests to finish.
                    if not q.room(need, p):
                        d = os.path.join(q.dir, p)
                        if read(os.path.join(d, "win")) == win:
                            shutil.rmtree(d)
                        why = "waits for memory: %d MB of memory, %d MB on C: free" % memory()
                        break
                    q.drop(ticket)
                    print(p, flush=True)
                    return
            else:
                why = "all places are taken"
        if time.monotonic() > end:
            print("wait " + why, flush=True)
            return
        time.sleep(1.0 if q.ahead(ticket) < 2 else 2.5)
    q.drop(ticket)


if __name__ == "__main__":
    sys.stdout.reconfigure(newline="\n")
    main()

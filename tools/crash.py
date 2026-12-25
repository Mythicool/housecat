"""Runs a program as its debugger and says where it crashed: thread, module and the way there. For crashes that say nothing (exit 139 in Git Bash is an access violation in another thread than the first one).
usage: python -S tools/crash.py <program> <arguments ..>          or   CRASH=1 bash tools/gd.sh ..          The output of the program goes through as it is, the report comes behind it."""
import ctypes, os, subprocess, sys
from ctypes import wintypes as w

K, D = ctypes.WinDLL("kernel32", use_last_error=True), ctypes.WinDLL("dbghelp", use_last_error=True)
P, Q = ctypes.c_void_p, ctypes.c_ulonglong
K.OpenThread.restype = w.HANDLE
K.GetThreadContext.argtypes = [w.HANDLE, P]
K.ReadProcessMemory.argtypes = [w.HANDLE, P, P, ctypes.c_size_t, P]
K.GetThreadDescription.argtypes = [w.HANDLE, P]
K.GetFinalPathNameByHandleW.argtypes = [w.HANDLE, w.LPWSTR, w.DWORD, w.DWORD]
D.SymInitializeW.argtypes = [w.HANDLE, P, w.BOOL]
D.SymFromAddrW.argtypes = [w.HANDLE, Q, P, P]
D.StackWalk64.argtypes = [w.DWORD, w.HANDLE, w.HANDLE, P, P, P, P, P, P]


class Startup(ctypes.Structure):
    _fields_ = [("cb", w.DWORD), ("a", P * 3), ("b", w.DWORD * 8), ("c", w.WORD * 2), ("d", P), ("i", w.HANDLE), ("o", w.HANDLE), ("e", w.HANDLE)]


class Info(ctypes.Structure):
    _fields_ = [("process", w.HANDLE), ("thread", w.HANDLE), ("pid", w.DWORD), ("tid", w.DWORD)]


class Event(ctypes.Structure):
    _fields_ = [("code", w.DWORD), ("pid", w.DWORD), ("tid", w.DWORD), ("u", Q * 20)]


class Symbol(ctypes.Structure):
    _fields_ = [("size", w.ULONG), ("type", w.ULONG), ("r", Q * 2), ("index", w.ULONG), ("len", w.ULONG), ("base", Q), ("flags", w.ULONG), ("value", Q), ("addr", Q), ("reg", w.ULONG), ("scope", w.ULONG), ("tag", w.ULONG), ("n", w.ULONG), ("max", w.ULONG), ("name", w.WCHAR * 300)]


def main():
    os.environ["_NO_DEBUG_HEAP"] = "1"          # else everything is several times slower
    line = subprocess.list2cmdline(sys.argv[1:])
    s, i = Startup(), Info()
    s.cb = ctypes.sizeof(s)
    if not K.CreateProcessW(None, ctypes.create_unicode_buffer(line), None, None, True, 1, None, None, ctypes.byref(s), ctypes.byref(i)):
        sys.exit("crash.py: the program does not start (%d)" % ctypes.get_last_error())
    procs, code = {}, 0          # the console program of Godot is only a small one that starts the real one: all children are watched

    class Proc:
        def __init__(self, h, name):
            self.h, self.name, self.mods, self.threads, self.told, self.ready, self.first = h, name, {}, {}, [], False, True

        def where(self, a):
            b = max((m for m in self.mods if m <= a), default=None)
            if b is None or a - b > 0x20000000:
                return "%x" % a
            name = ""
            if self.ready:
                y, off = Symbol(), Q()
                y.size, y.max = 88, 299
                if D.SymFromAddrW(self.h, a, ctypes.byref(off), ctypes.byref(y)) and off.value < 0x4000:
                    name = "  " + y.name + "+%x" % off.value
            return "%s+%x%s" % (os.path.basename(self.mods[b]), a - b, name)

        def stack(self, h):
            raw = ctypes.create_string_buffer(1232 + 16)
            at = (ctypes.addressof(raw) + 15) & ~15
            ctypes.c_ulong.from_address(at + 0x30).value = 0x10000B
            if not K.GetThreadContext(h, at):
                return ["(no context, %d)" % ctypes.get_last_error()]
            q = lambda o: Q.from_address(at + o).value
            f = (Q * 40)()          # STACKFRAME64: AddrPC, AddrReturn, AddrFrame, AddrStack, .. each one offset, segment, mode (3 = flat)
            for n, o in ((0, 0xF8), (4, 0xA0), (6, 0x98)):
                f[n], f[n + 1] = q(o), 3 << 32
            out = []
            for _ in range(28):
                if not D.StackWalk64(0x8664, self.h, h, f, at, None, D.SymFunctionTableAccess64, D.SymGetModuleBase64, None) or not f[0]:
                    break
                out.append(self.where(f[0]))
            return out

        def tell(self, tid, x, u):
            if not self.ready:
                D.SymSetOptions(0x10 | 0x4 | 0x2)
                self.ready = bool(D.SymInitializeW(self.h, None, True))
            n, h, start = self.threads.get(tid, ("?", None, 0))
            kind = {0: "reads", 1: "writes", 8: "runs"}.get(u[4], "?")
            self.told.append("%x %s %x at %s\n   thread %d %s '%s' started at %s, %d threads alive\n      %s" % (x, kind, u[5], self.where(u[2]), tid, n, name_of(h) if h else "", self.where(start) if start else "-", len(self.threads), "\n      ".join(self.stack(h)) if h else ""))

    def name_of(h):
        t = w.LPWSTR()
        return (t.value or "") if K.GetThreadDescription(h, ctypes.byref(t)) >= 0 else ""

    def file_name(h):
        b = ctypes.create_unicode_buffer(400)
        K.GetFinalPathNameByHandleW(h, b, 400, 0)
        K.CloseHandle(h)
        return b.value

    e, crashed = Event(), False
    while K.WaitForDebugEvent(ctypes.byref(e), 0xFFFFFFFF):
        go, u, o = 0x00010002, e.u, procs.get(e.pid)
        if e.code == 3:          # a program begins
            o = procs[e.pid] = Proc(w.HANDLE(u[1]), file_name(w.HANDLE(u[0])))
            o.mods[u[3]] = o.name
            o.threads[e.tid] = ("first thread", w.HANDLE(u[2]), 0)
        elif e.code == 2:
            o.threads[e.tid] = ("", w.HANDLE(u[0]), u[2])
        elif e.code == 4:
            o.threads.pop(e.tid, None)
        elif e.code == 6:
            o.mods[u[1]] = file_name(w.HANDLE(u[0]))
        elif e.code == 7:
            o.mods[u[0]] = o.mods.get(u[0], "?") + " (unloaded)"
        elif e.code == 1:
            x = u[0] & 0xFFFFFFFF
            go = 0x80010001
            if x == 0x80000003 and o.first:
                go, o.first = 0x00010002, False
            elif x in (0xC0000005, 0xC000001D, 0xC0000409, 0xC0000374, 0xC00000FD, 0xC0000094) and len(o.told) < 6:
                o.tell(e.tid, x, u)
        elif e.code == 5:
            c = u[0] & 0xFFFFFFFF
            if e.pid == i.pid:
                code = c
            if c >= 0xC0000000:
                crashed = True
                print("CRASH of %s, exit code %x" % (os.path.basename(o.name), c))
                for t in o.told:
                    print("  " + t)
                sys.stdout.flush()
            procs.pop(e.pid)
        K.ContinueDebugEvent(e.pid, e.tid, go)
        if not procs:
            break
    os._exit(139 if crashed else code & 0xFF)


main()

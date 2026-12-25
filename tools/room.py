# Prints how much memory Windows can still promise to programs, and how much of drive C: is free, both in MB. Used by tools/env.sh before a test starts.
import ctypes, shutil
class M(ctypes.Structure):
    _fields_ = [("dwLength", ctypes.c_ulong), ("dwMemoryLoad", ctypes.c_ulong)] + [(n, ctypes.c_ulonglong) for n in ("total", "avail", "totalPage", "availPage", "totalVirtual", "availVirtual", "ext")]
m = M(); m.dwLength = ctypes.sizeof(M); ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m))
print(m.availPage // 1048576, shutil.disk_usage("C:/").free // 1048576)

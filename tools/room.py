# Only for waiting loops that began before 24 Dec 2026, 21:40 (and for copies of older commits). They ask here every 10 seconds and start a dozen programs in each round.
# So they are held here until a place is free, the oldest first. New loops use tools/turn.py. Prints as before what Windows can still promise to programs and what is free on C:, in MB.
import os, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import turn

if not os.environ.get("QUIET"):
    need = int(os.environ.get("NEED") or 2900)
    kind = "bench" if os.environ.get("BENCH") else "blind" if need < 1500 else "window"
    turn.PLACES["blind"] = "43"      # the old loops know no fifth place
    q, end, all_, p = turn.Turns(os.path.join(os.path.dirname(HERE), "shots", ".turns")), time.monotonic() + 120, turn.processes(), os.getpid()
    while all_.get(all_[p][0], (0, ""))[1] == "bash.exe":      # the script that waits is the highest bash above this process
        p = all_[p][0]
    ticket = "%020d_%s_%d" % (turn.born(p) * 1e6, kind, os.getpid())
    open(os.path.join(q.line, ticket), "a").close()
    turn.share()
    while time.monotonic() < end:
        if not q.why_not(kind, need, ticket)[0]:
            open(os.path.join(q.line, "sent_%.1f_%d" % (time.time(), os.getpid())), "a").close()
            break
        time.sleep(1.5)
    q.drop(ticket)
print(*turn.memory())

#!/usr/bin/env bash
# Tests the queue of the tests (tools/turn.py, take_turn in tools/env.sh) with small scripts in place of games, in a folder of its own. Use bash tools/t_turn.sh memory for the reservation checks alone. It waits for events, so a busy computer does not make it red.
HERE="$(cd "$(dirname "$0")" && pwd)"; T=$(mktemp -d) || exit 1; trap 'rm -rf "$T"' EXIT; export TURN_FAKE=60000,9000,-
unset NEED BLIND QUIET FIRST LAST TURNS_DIR SHOT_DIR TOOLS CRASH
waiter() {  # waiter <folder> <name> <seconds, or a file to wait for> [bench]: waits, holds its place, writes down when
  TURNS_DIR="$1/.turns" bash -c 'source "$0/env.sh"; echo $$ > "$1/pid_$2"; take_turn $4 >> "$1/said_$2"; echo "$EPOCHREALTIME + $2 $TURN" >> "$1/log"; case "$3" in /*) until [ -f "$3" ]; do sleep 0.3; done;; *) sleep "$3";; esac; echo "$EPOCHREALTIME - $2 $TURN" >> "$1/log"' "${TOOLS:-$HERE}" "$1" "$2" "$3" "$4"
}
ask() { local w; read -r w < /proc/$$/winpid; python -S "$HERE/turn.py" "$1/.turns" "$2" "$3" $$ "$w" "${EPOCHREALTIME/[.,]/}" "$4"; }
say() { if [ "$1" = 0 ]; then echo "  ok    $2"; else echo "  RED   $2   $3"; fi; }
till() { local t=$SECONDS; until eval "$1"; do [ $((SECONDS-t)) -gt 45 ] && return 1; sleep 0.3; done; }      # till "<condition>"
has() { case "$1" in $2) say 0 "$3";; *) say 1 "$3" "($1)";; esac; }
line() {      # first come, first served, at most two small ones and four in all. The first ones hold their places until everybody is there
  local d=$T/line i; mkdir -p "$d"; for i in 1 2 3 4 5; do NEED=900 waiter "$d" "b$i" "$d/go" & till "[ -f $d/pid_b$i ]"; done; for i in 1 2 3; do waiter "$d" "w$i" "$d/go" & till "[ -f $d/pid_w$i ]"; done
  till '[ $(ls "'"$d"'/.turns" | wc -l) = 4 ]'; sleep 3; : > "$d/go"; wait
  python - "$(cygpath -m "$d/log")" <<'P'
import sys
ev = sorted((float(a), s, n) for a, s, n, *_ in (l.split() for l in open(sys.argv[1])))
def ok(c, t, more=""): print(("  ok    " if c else "  RED   ") + t + ("" if c else "   (%s)" % more))
def most(f):
    now = top = 0
    for _, s, n in ev:
        if f(n): now += 1 if s == "+" else -1; top = max(top, now)
    return top
order = lambda k: [n for _, s, n in ev if s == "+" and n[0] == k]
swaps = lambda o: max((abs(i - (int(n[1:]) - 1)) for i, n in enumerate(o)), default=99)
ok(len(ev) == 16, "8 tests have begun and ended", len(ev))
ok(most(lambda n: 1) == 4, "four at once, never more", most(lambda n: 1))
ok(most(lambda n: n[0] == "b") == 3, "three small ones at once", most(lambda n: n[0] == "b"))
for k in "bw": ok(swaps(order(k)) <= 1, "first come, first served: " + " ".join(order(k)), "out of order")
P
}
dead() {      # the place and the ticket of a killed script are given on
  local d=$T/dead t; mkdir -p "$d"; waiter "$d" one "$d/go" bench & waiter "$d" two "$d/go" bench & till "[ -d $d/.turns/1 ] && [ -d $d/.turns/2 ]"
  waiter "$d" gone 1 bench & till "compgen -G '$d/.queue/*_bench_*' > /dev/null"; waiter "$d" next 1 bench & till '[ $(compgen -G "'"$d"'/.queue/*_bench_*" | wc -l) = 2 ]'
  kill -9 "$(cat "$d/pid_gone")" "$(cat "$d/pid_one")"; t=$SECONDS; till "grep -q '+ next' $d/log 2>/dev/null"; say $? "a killed test gives its place on ($((SECONDS-t)) s)"
  till "[ -z \"\$(ls $d/.queue)\" ]"; say $? "no ticket is left over" "$(ls "$d/.queue")"; ! grep -q "+ gone" "$d/log"; say $? "a killed waiting test takes no place"; : > "$d/go"
}
quiet() {     # a speed test waits for those that run, all others wait for the speed test
  local d=$T/quiet; mkdir -p "$d"; NEED=900 waiter "$d" a "$d/go" & till "[ -d $d/.turns/4 ]"; QUIET=1 waiter "$d" q 3 & till "[ -d $d/.turns/quiet ]"; NEED=900 waiter "$d" b 1 & waiter "$d" c 1 & till "[ -f $d/pid_b ] && [ -f $d/pid_c ]"; sleep 3; : > "$d/go"; wait
  local o; o=$(sort "$d/log" | awk '{printf "%s%s ", $2, $3}'); has "$o" "+a -a +q -q +[bc] *" "a speed test runs alone: $o"
}
memory() {    # no place without memory, and none when drive C: is full
  local d=$T/memory k; mkdir -p "$d"; has "$(TURN_FAKE=1100,9000,- ask "$d/1" blind 900 1)" "wait waits for memory*" "waits when there is no memory"
  has "$(TURN_FAKE=60000,100,- ask "$d/2" blind 900 1)" "wait waits for memory*" "waits when C: is full"; has "$(TURN_FAKE=1250,9000,- ask "$d" blind 900 1)" 4 "a small one fits into 1250 MB"
  # 5120 for the window, 600 still to come for the blind test, 2000 spare.
  has "$(TURN_FAKE=7719,9000,- ask "$d" window auto 0)" "wait waits for memory*" "what the first one still will take counts"
  has "$(TURN_FAKE=60000,1000,- ask "$d" window auto 0)" "wait waits for memory*" "no second test when C: is nearly full"
  has "$(TURN_FAKE=7720,9000,- ask "$d" window auto 0)" 3 "a second one when there is room"
  for k in window bench quiet; do
    has "$(TURN_FAKE=5419,9000,- ask "$d/$k" "$k" auto 0)" "wait waits for memory*" "$k needs 5120 MiB plus the spare"
  done
  has "$(TURN_FAKE=60000,249,- ask "$d/disk" quiet auto 0)" "wait waits for memory*" "quiet respects the disk limit"
  has "$(TURN_FAKE=5420,9000,- ask "$d/fit" window auto 0)" 3 "one window fits at the limit"
  mkdir -p "$d/stale/.turns/4"; echo 0 > "$d/stale/.turns/4/win"
  has "$(TURN_FAKE=5420,9000,- ask "$d/stale" window auto 0)" 3 "a dead headless test no longer counts against a window"
  mkdir -p "$d/new/.turns/1"; : > "$d/new/.turns/1/bench"
  has "$(TURN_FAKE=12239,9000,- ask "$d/new" window auto 0)" "wait waits for memory*" "a starting bench with no need file counts as a full window"
  echo 6500 > "$d/new/.turns/1/need"; touch -d "65 seconds ago" "$d/new/.turns/1"
  has "$(TURN_FAKE=13000,9000,- ask "$d/new" quiet auto 0)" "wait waits for memory*" "a bench still starting after a minute keeps its override"
}
budgets() {   # read the actual reservations from take_turn, including quiet benches
  local d=$T/budgets
  reservation() {
    TURNS_DIR="$d/.turns" bash -c 'source "$0/env.sh"; take_turn "$1" > /dev/null; echo "$TURN $(<"$TURNS/$TURN/need")"' "$HERE" "$1"
  }
  has "$(reservation)" "3 5120" "window default"
  has "$(reservation bench)" "1 5120" "bench default"
  has "$(QUIET=1 reservation bench)" "quiet 5120" "quiet bench default"
  has "$(QUIET=1 reservation blind)" "quiet 900" "quiet headless default"
  has "$(NEED=9216 reservation)" "3 9216" "larger window override"
  has "$(NEED=3200 reservation bench)" "1 3200" "smaller bench override"
  has "$(NEED=1100 reservation blind)" "4 1100" "headless override"
}
fallback() {  # enough memory beside a starting bench for the headless run only
  local d=$T/fallback runner
  mkdir -p "$d/tools" "$d/game" "$d/shots"; : > "$d/game/override.cfg"
  cp "$HERE"/{gd.sh,env.sh,turn.py} "$d/tools/" || return 1
  echo 'GDEXE="$ROOT/engine.sh"; export TURN TURNS' >> "$d/tools/env.sh" || return 1
  cat > "$d/engine.sh" <<'MOCK'
#!/usr/bin/env bash
echo "$TURN $(<"$TURNS/$TURN/need")" >> "$SHOT_DIR/calls"
if [[ " $* " == *" --headless "* ]]; then echo "storage_buffer_create' on a null"; exit 1; fi
echo "RESULT ok"
MOCK
  chmod +x "$d/engine.sh"
  waiter "$d/shots" bench "$d/go" bench &
  till '[ -f "$d/shots/.turns/1/bench" ]' || say 1 "bench did not start"
  TURN_FAKE=9500,9000,- BLIND=1 TAG=turn_retry timeout 90 bash "$d/tools/gd.sh" 15 -- --auto=t_mock > "$d/out" 2>&1 & runner=$!
  till 'compgen -G "$d/shots/.queue/*_window_*" > /dev/null' && [ ! -d "$d/shots/.turns/4" ] && [ ! -d "$d/shots/.shapes" ] && [ "$(cat "$d/shots/calls")" = "4 900" ]
  say $? "a retry waits for window memory without holding its old place or the cache lock"
  : > "$d/go"; wait "$runner"; say $? "the retry runs once memory is free" "$(cat "$d/out")"
  has "$(cat "$d/shots/calls")" $'4 900\n3 5120' "the retry takes a window place with the window budget"
  wait
}
pressure() {  # commit falls between asking for a place and actually starting
  python -B -S - "$HERE" "$T/pressure" <<'P'
import contextlib, io, os, sys
from pathlib import Path
sys.path.insert(0, sys.argv[1])
import turn
root = Path(sys.argv[2])
for kind in ("window", "quiet"):
    folder = root / kind / ".turns"
    sys.argv = ["turn.py", str(folder), kind, "auto", "1", str(os.getpid()), "1", "0"]
    turn.memory = lambda: (1000 if any(folder.iterdir()) else 10000, 9000)
    with contextlib.redirect_stdout(io.StringIO()) as out:
        turn.main()
    ok = out.getvalue().startswith("wait waits for memory") and not any(folder.iterdir())
    print("  ok   " if ok else "  RED  ", kind, "rechecks available memory and returns its place when it no longer fits")
P
}
person() {    # somebody plays the finished game
  local d=$T/person; mkdir -p "$d"; has "$(TURN_FAKE=60000,9000,100 ask "$d" window auto 1)" "wait somebody plays*" "no test begins while somebody plays"
  has "$(TURN_FAKE=60000,9000,2000 ask "$d" window auto 1)" 3 "after 25 minutes one test may run"; has "$(TURN_FAKE=60000,9000,2000 ask "$d" window auto 1)" "wait somebody plays*" "but only one"
}
old() {       # loops of before (commit dfec4ea) and new ones in one queue
  local d=$T/old i; mkdir -p "$d/tools" "$d/game" "$d/shots"; git -C "$HERE/.." show dfec4ea:tools/env.sh > "$d/tools/env.sh"; cp "$HERE/turn.py" "$HERE/room.py" "$d/tools/"; : > "$d/game/override.cfg"
  for i in 1 2 3 4; do (export NEED=900; TOOLS=$d/tools waiter "$d/shots" "o$i" 2) & sleep 0.3; done; for i in 1 2 3; do NEED=900 waiter "$d/shots" "n$i" 2 & sleep 0.3; done; wait
  [ "$(grep -c -- " - " "$d/shots/log")" = 7 ]; say $? "old and new loops together: $(sort "$d/shots/log" | awk '$2=="+"{printf "%s ", $3}')"
}
numbers() {   # Windows gives the number of an ended program to a new one: it neither waits nor holds a place
  local d=$T/numbers w s; mkdir -p "$d/.queue" "$d/.turns/3"; sleep 60 & s=$!; read -r w < /proc/$s/winpid; echo "$w" > "$d/.turns/3/win"; echo 5120 > "$d/.turns/3/need"
  for i in 1 2; do : > "$d/.queue/0000000000000000000${i}_bench_$w"; done; touch -d "1 hour ago" "$d/.queue/"* "$d/.turns/3"
  has "$(ask "$d" window auto 1)" 3 "a place whose number has a new owner is free"; has "$(ask "$d" bench auto 1)" 1 "a ticket whose number has a new owner does not count"; kill $s
}
silent() {    # python does not answer: nobody plays without a place. And nobody gives back the place of somebody else
  local d=$T/silent i; mkdir -p "$d/tools" "$d/game" "$d/shots/.turns/4"; cp "$HERE/env.sh" "$d/tools/"; echo 'raise SystemExit(1)' > "$d/tools/turn.py"; : > "$d/game/override.cfg"
  TURN_NAP=0 TURN_TRIES=4 TOOLS=$d/tools waiter "$d/shots" x 1; [ ! -f "$d/shots/log" ] && grep -q "NOT played" "$d/shots/said_x"; say $? "without an answer of the queue the test is not played"
  echo 1 > "$d/shots/.turns/4/pid"; ( source "$d/tools/env.sh"; TURN=4; _give ); [ -d "$d/shots/.turns/4" ]; say $? "the place of somebody else stays"
}
copies() {    # copy.sh: the script that made a copy was ended in the middle, two others want the same copy
  local d=$T/copies c w i; mkdir -p "$d/tools" "$d/game/src" "$d/game/tests" "$d/shots"; echo "extends Node" > "$d/game/tests/t.gd"; cp "$HERE/env.sh" "$HERE/copy.sh" "$d/tools/"; echo 'GDEXE=/usr/bin/true' >> "$d/tools/env.sh"; echo "class_name X" > "$d/game/src/x.gd"
  git -C "$d" init -q 2>/dev/null; git -C "$d" add game tools 2>/dev/null; git -C "$d" -c user.name=t -c user.email=t@t commit -qm t; c=$(git -C "$d" rev-parse --short HEAD); w="$d/build/copies/$c"; mkdir -p "$w"; echo 9999999 > "$w/.pid"
  for i in 1 2; do bash "$d/tools/copy.sh" > "$d/out$i" 2>&1 & done; wait; [ -f "$w/.ready" ] && [ -f "$w/game/src/x.gd" ] && [ "$(cat "$d/out1")" = "$(cat "$d/out2")" ] && [ -n "$(cat "$d/out1")" ]; say $? "an unfinished copy is finished by the next one" "$(cat "$d"/out*)"
}
SITUATIONS="quiet memory budgets fallback pressure"
[ "$1" = memory ] || SITUATIONS="$SITUATIONS line dead person old numbers silent copies"
for s in $SITUATIONS; do ( $s > "$T/$s.txt" 2>&1 || echo "  RED   $s did not finish" >> "$T/$s.txt" ) & done; wait
for s in $SITUATIONS; do cat "$T/$s.txt"; done | tee "$T/all"; echo "RESULT $(grep -q RED "$T/all" && echo fail || echo ok), $(grep -c "  ok " "$T/all") ok, $(grep -c RED "$T/all") red, $SECONDS s"
! grep -q RED "$T/all"

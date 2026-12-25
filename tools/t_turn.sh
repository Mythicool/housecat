#!/usr/bin/env bash
# Tests the queue of the tests (tools/turn.py, take_turn in tools/env.sh) with small scripts in place of games, in a folder of its own. Nine situations side by side, about a minute. It waits for events, so a busy computer does not make it red.
HERE="$(cd "$(dirname "$0")" && pwd)"; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; export TURN_FAKE=60000,9000,-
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
  local d=$T/memory; mkdir -p "$d"; has "$(TURN_FAKE=1100,9000,- ask "$d/1" blind 900 1)" "wait waits for memory*" "waits when there is no memory"
  has "$(TURN_FAKE=60000,100,- ask "$d/2" blind 900 1)" "wait waits for memory*" "waits when C: is full"; has "$(TURN_FAKE=1250,9000,- ask "$d" blind 900 1)" 4 "a small one fits into 1250 MB"
  has "$(TURN_FAKE=5300,9000,- ask "$d" window 2900 1)" "wait waits for memory*" "what the first one still will take counts"
  has "$(TURN_FAKE=60000,1000,- ask "$d" window 2900 1)" "wait waits for memory*" "no second test when C: is nearly full"; has "$(TURN_FAKE=5600,9000,- ask "$d" window 2900 1)" 3 "a second one when there is room"
}
person() {    # somebody plays the finished game
  local d=$T/person; mkdir -p "$d"; has "$(TURN_FAKE=60000,9000,100 ask "$d" window 2900 1)" "wait somebody plays*" "no test begins while somebody plays"
  has "$(TURN_FAKE=60000,9000,2000 ask "$d" window 2900 1)" 3 "after 25 minutes one test may run"; has "$(TURN_FAKE=60000,9000,2000 ask "$d" window 2900 1)" "wait somebody plays*" "but only one"
}
old() {       # loops of before (commit dfec4ea) and new ones in one queue
  local d=$T/old i; mkdir -p "$d/tools" "$d/game" "$d/shots"; git -C "$HERE/.." show dfec4ea:tools/env.sh > "$d/tools/env.sh"; cp "$HERE/turn.py" "$HERE/room.py" "$d/tools/"; : > "$d/game/override.cfg"
  for i in 1 2 3 4; do (export NEED=900; TOOLS=$d/tools waiter "$d/shots" "o$i" 2) & sleep 0.3; done; for i in 1 2 3; do NEED=900 waiter "$d/shots" "n$i" 2 & sleep 0.3; done; wait
  [ "$(grep -c -- " - " "$d/shots/log")" = 7 ]; say $? "old and new loops together: $(sort "$d/shots/log" | awk '$2=="+"{printf "%s ", $3}')"
}
numbers() {   # Windows gives the number of an ended program to a new one: it neither waits nor holds a place
  local d=$T/numbers w s; mkdir -p "$d/.queue" "$d/.turns/3"; sleep 60 & s=$!; read -r w < /proc/$s/winpid; echo "$w" > "$d/.turns/3/win"; echo 2900 > "$d/.turns/3/need"
  for i in 1 2; do : > "$d/.queue/0000000000000000000${i}_bench_$w"; done; touch -d "1 hour ago" "$d/.queue/"* "$d/.turns/3"
  has "$(ask "$d" window 2900 1)" 3 "a place whose number has a new owner is free"; has "$(ask "$d" bench 2900 1)" 1 "a ticket whose number has a new owner does not count"; kill $s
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
SITUATIONS="line dead quiet memory person old numbers silent copies"; for s in $SITUATIONS; do ( $s > "$T/$s.txt" 2>&1 ) & done; wait
for s in $SITUATIONS; do cat "$T/$s.txt"; done | tee "$T/all"; echo "RESULT $(grep -q RED "$T/all" && echo fail || echo ok), $(grep -c "  ok " "$T/all") ok, $(grep -c RED "$T/all") red, $SECONDS s"

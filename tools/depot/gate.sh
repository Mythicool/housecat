#!/usr/bin/env bash
# Keeps the order of the tasks of the Depot without programs that wait (waiting sessions cost memory). One small file for each task in shots/depot/gates holds its state.
#   bash tools/depot/gate.sh begin D1     first command of a task: says "D1 may begin", or what it still waits for (then end your turn, somebody writes to you)
#   bash tools/depot/gate.sh done D1      last command of a task: says who may begin now, and the session to write to
#   bash tools/depot/gate.sh show         who is done, who runs, who waits
#   bash tools/depot/gate.sh session D1 local_...     the lead writes down which session has which task
{ cd "$(dirname "$0")/../.." || exit 1
G=shots/depot/gates; mkdir -p "$G"; MOST=${MOST:-4}
declare -A NEEDS=([D0a]="" [D0b]="" [D1]="D0a D0b" [D2]="D0a D0b" [D3]="D0a D0b" [D4]="D0a D0b" [D5]="D0a D0b D1" [D6]="D0a D0b D4" [D7]="D0a D0b D3" [D8]="D0a D2 D3" [D9]="D1 D2 D3 D4 D5 D6 D7" [D10]="D1 D2 D3 D4 D5 D6 D7 D8 D9")
ALL="D0a D0b D1 D2 D3 D4 D5 D6 D7 D8 D9 D10"
state() { cat "$G/$1.state" 2>/dev/null || echo waits; }
missing() { local t; for t in ${NEEDS[$1]}; do [ "$(state "$t")" = done ] || printf ' %s' "$t"; done; }
runs() { local t n=0; for t in $ALL; do [ "$(state "$t")" = runs ] && n=$((n+1)); done; echo $n; }
who() { cat "$G/$1.session" 2>/dev/null || echo "none yet: start a new one with its brief"; }
[ "$1" = show ] || [ -n "${NEEDS[$2]+x}" ] || { sed -n 2,6p "$0"; exit 2; }
case "$1" in
  session) echo "$3" > "$G/$2.session";;
  begin) case "$(state "$2")" in done) echo "$2 is done already"; exit 0;; runs) echo "$2 may begin (it had begun already: read STATE in its brief)"; exit 0;; esac
    m=$(missing "$2"); [ -z "$m" ] || { echo "$2 waits for:$m. End your turn now, somebody writes to you when it is time."; exit 1; }
    [ "$(runs)" -lt "$MOST" ] || { echo "$2 waits: $MOST tasks run already. End your turn now, somebody writes to you when a place is free."; exit 1; }
    echo runs > "$G/$2.state"; echo "$2 may begin";;
  done) echo done > "$G/$2.state"; echo "$2 is done."; free=$((MOST - $(runs)))
    for t in $ALL; do [ $free -gt 0 ] || break; [ "$(state "$t")" = waits ] && [ -z "$(missing "$t")" ] || continue
      echo "may begin now: $t, session $(who "$t"). If it has one, SendMessage to it: \"$t: your gate is open, begin.\""; free=$((free - 1)); done;;
  show) for t in $ALL; do s=$(state "$t"); m=$(missing "$t"); [ "$s" = waits ] && { [ -z "$m" ] && s="may begin" || s="waits for$m"; }; echo "$t $s · $(who "$t")"; done;;
  *) sed -n 2,6p "$0"; exit 2;;
esac
exit; }

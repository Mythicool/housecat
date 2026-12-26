#!/usr/bin/env bash
# Lets the sessions of the Under begin one after the other: a task begins when all tasks that it needs are done, at most MOST (4) run at once, and the lead does not hold the line.
#   bash tools/under/gate.sh T6 T0a T0b     waits, run it in the background: its end is the start signal. While it waits no program starts, so it costs nothing
#   bash tools/under/gate.sh done T6        the work is committed, the next ones may begin
#   bash tools/under/gate.sh show           who runs, who is done, who waits
#   bash tools/under/gate.sh hold | go      the lead stops the line (running ones go on) and lets it go again
{ cd "$(dirname "$0")/../.." || exit 1
G=shots/under/gates; mkdir -p "$G"; MOST=${MOST:-4}
_names() { local f l=; for f in "$G"/*."$1"; do [ -e "$f" ] && { f=${f##*/}; l="$l ${f%.*}"; }; done; echo "$l"; }
case "$1" in
  show) echo "done:$(_names done)"; echo "run: $(_names run)"; echo "wait:$(_names wait)"; [ -e "$G/HOLD" ] && echo "the lead holds the line"; exit 0;;
  done) : > "$G/$2.done"; rm -f "$G/$2.run" "$G/$2.wait"; echo "$2 is done"; exit 0;;
  hold) : > "$G/HOLD"; echo "held"; exit 0;;
  go) rm -f "$G/HOLD"; echo "goes on"; exit 0;;
  '') sed -n 2,6p "$0"; exit 2;;
esac
me=$1; shift
[ -e "$G/$me.run" ] && { echo "$me may begin (it had begun already: read STATE in its brief)"; exit 0; }
echo "$*" > "$G/$me.wait"
f="${TMPDIR:-/tmp}/gate_$$"; mkfifo "$f" && exec 9<>"$f"; rm -f "$f"
while :; do
  ok=1; for t in "$@"; do [ -e "$G/$t.done" ] || ok=; done
  [ -e "$G/HOLD" ] && ok=
  if [ -n "$ok" ] && mkdir "$G/lock" 2>/dev/null; then
    n=0; for r in "$G"/*.run; do [ -e "$r" ] && n=$((n+1)); done
    if [ $n -lt "$MOST" ]; then : > "$G/$me.run"; rm -f "$G/$me.wait"; rmdir "$G/lock"; echo "$me may begin"; exit 0; fi
    rmdir "$G/lock"
  fi
  read -rt 15 -u 9 _
done; }

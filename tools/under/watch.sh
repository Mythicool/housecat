#!/usr/bin/env bash
# For the lead: ends as soon as one more task of the Under is done, or at the given time of today. Run it in the background, its end wakes you up. usage: bash tools/under/watch.sh 13:07
{ cd "$(dirname "$0")/../.." || exit 1
G=shots/under/gates; end=$(date -d "today ${1:?time HH:MM}" +%s) || exit 2; old=$(ls "$G"/*.done 2>/dev/null | sort)
f="${TMPDIR:-/tmp}/watch_$$"; mkfifo "$f" && exec 9<>"$f"; rm -f "$f"
while :; do
  new=$(ls "$G"/*.done 2>/dev/null | sort)
  [ "$new" != "$old" ] && { echo "$(date +%H:%M) new: $(comm -13 <(echo "$old") <(echo "$new") | sed 's#.*/##; s#\.done##' | tr '\n' ' ')"; break; }
  [ "$(date +%s)" -ge "$end" ] && { echo "$(date +%H:%M) time is up"; break; }
  read -rt 10 -u 9 _
done
bash tools/under/gate.sh show; exit 0; }

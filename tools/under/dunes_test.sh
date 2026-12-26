#!/usr/bin/env bash
# The parts of t_under_dunes side by side on the HP, only with the files of the dunes. usage: bash tools/under/dunes_test.sh dunes,bounce,look:a,look:b   (look:a = the pictures of view a, in a window of their own)
# AT=<folder of an earlier call> sends only these files again. Everything runs at the same time, the script waits for all of it.
cd "$(dirname "$0")/../.." || exit 1
MINE="src/under/dunes src/under/parts/dunes.gd tests/t_under_dunes.gd $(cd game && ls -d shaders/under/wool* shaders/under/steam* 2>/dev/null | tr '\n' ' ')"
if [ -n "$AT" ]; then export AT PATCH="$MINE"; else export WITH="$MINE"; fi
export JOBS="${JOBS:-3}"          # five games with the place at once used up the memory of the HP
export AT="$(bash tools/hp.sh <<< "check" | tee /dev/stderr | sed -n 's/^(AT=\([^,]*\),.*/\1/p')"; unset WITH PATCH
line() { local p=$1 v=; case $p in *:*) v="--views=${p#*:}"; p=${p%%:*};; esac; echo "du_${1/:/} ${SECS:-110} --auto=t_under_dunes --mods=core,gen,house,props,cat --only=$p $v"; }
for p in ${1//,/ }; do case $p in look*) line "$p";; esac; done > shots/.dunes_win; for p in ${1//,/ }; do case $p in look*) ;; *) line "$p";; esac; done > shots/.dunes_blind
[ -s shots/.dunes_win ] && WIN=1 SIZE=${SIZE:-640x360} bash tools/hp.sh < shots/.dunes_win &
[ -s shots/.dunes_blind ] && bash tools/hp.sh < shots/.dunes_blind &
wait; rm -f shots/.dunes_win shots/.dunes_blind
for p in ${1//,/ }; do echo "== $p"; grep -aE "^  (ok|FAIL|say|[a-z0-9])" "shots/gd_du_${p/:/}.log" | grep -avE "at: |^  GD|the Under is loaded" | cut -c1-240 | tail -30; done

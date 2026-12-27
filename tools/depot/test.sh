#!/usr/bin/env bash
# Plays tests of the Depot on the second computer (HP): the last commit plus all files of the Depot as they lie here. Each part gets a game of its own, so parts must not need each other.
#   bash tools/depot/test.sh belts ride,stop,chute        three games side by side: t_depot_belts --only=ride and so on
#   bash tools/depot/test.sh belts look                   parts named look or film are played with a window, the pictures come to shots/
#   ONLY_MINE="src/depot/parts/belts.gd src/depot/belts tests/t_depot_belts.gd" bash tools/depot/test.sh belts ride     only these files on top of the last commit, when files of others do not load
#   AT=<folder> bash tools/depot/test.sh belts ride       in the folder that the call before has printed, with the files as they are now: 20 seconds faster
#   CHECK=1 ..                                            all scripts are checked too
#   SECS=150 a longer limit for one part (110). MODS=.. other modules. SIZE=960x540 other pictures
# At most three games at once for all sessions together (JOBS=3): the 16 GB of the HP were used up on 26 December and it restarted.
{ cd "$(dirname "$0")/../.." || exit 1
T=${1:?name of the test, without t_depot_}; P=${2:?parts, with commas}
M=${MODS:-core,gen,house,props,cat}; OWN=${ONLY_MINE:-"src/depot shaders/depot depot.tscn $(cd game && ls tests/*depot*.gd 2>/dev/null | tr '\n' ' ')"}; KEEP_=
for p in $OWN; do [ -e "game/$p" ] && KEEP_="$KEEP_ $p"; done
L=; for p in ${P//,/ }; do w=; case "$p" in look*|film*) w=" --window"; WINDOW=1;; esac; L="$L${T:0:6}_${p}_$$ ${SECS:-110} --auto=t_depot_$T --mods=$M --only=$p$w"$'\n'; done
[ -n "$CHECK" ] && L="${L}check"$'\n'
export JOBS=${JOBS:-3}; [ -n "$WINDOW" ] && export WIN=1 SIZE=${SIZE:-640x360}
if [ -n "$AT" ]; then PATCH="$KEEP_" bash tools/hp.sh <<< "$L"; else WITH="$KEEP_" bash tools/hp.sh <<< "$L"; fi
exit; }

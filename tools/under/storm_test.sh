#!/usr/bin/env bash
# The parts of t_under_storm side by side on the HP, only with the files of the great suck. usage: bash tools/under/storm_test.sh keys,ring,rise   (WIN=1 brings pictures, CHECK=1 reads all scripts too)
# AT=<folder of an earlier call> sends only these files again.
cd "$(dirname "$0")/../.." || exit 1
MINE="src/under/storm src/under/parts/storm.gd tests/t_under_storm.gd $(cd game && ls -d shaders/under/storm* | tr '\n' ' ')"
if [ -n "$AT" ]; then export AT PATCH="$MINE"; else export WITH="$MINE"; fi
export JOBS="${JOBS:-3}"
{ [ -n "$CHECK" ] && echo check; for p in ${1//,/ }; do echo "st_$p ${SECS:-150} --auto=t_under_storm --mods=core,gen,house,props,cat --only=$p"; done; } | bash tools/hp.sh
for p in ${1//,/ }; do echo "== $p"; grep -aE "^  (ok|FAIL|say)|SCRIPT ERROR|SHADER ERROR" "shots/gd_st_$p.log" | cut -c1-230 | head -30; done

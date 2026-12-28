#!/usr/bin/env bash
# The parts of t_under_lost side by side on the HP, the last commit plus the files of the lost things. usage: bash tools/under/lost_test.sh fall,heap,door      (WIN=1 brings pictures: look, five, home. CHECK=1 reads all scripts too)
# AT=<folder of an earlier call> sends only these files again.
cd "$(dirname "$0")/../.." || exit 1
MINE="src/under/lost src/under/parts/lost.gd tests/t_under_lost.gd"
if [ -n "$AT" ]; then export AT PATCH="$MINE"; else export WITH="$MINE"; fi
{ [ -n "$CHECK" ] && echo check; for p in ${1//,/ }; do echo "lost_$p ${SECS:-120} --auto=t_under_lost --mods=core,gen,house,props,cat,human,sim,goat --mind --only=$p"; done; } | JOBS=${JOBS:-3} bash tools/hp.sh
for p in ${1//,/ }; do echo "== $p"; grep -aE "^  (ok|FAIL|the dearest|in the way)|RESULT" "shots/gd_lost_$p.log" | cut -c1-220 | tail -30; done

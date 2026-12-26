#!/usr/bin/env bash
# The parts of t_under_vinyl side by side on the HP, only with the files of the records. usage: bash tools/under/vinyl_test.sh stand,spin,fling   (WIN=1 brings pictures, CHECK=1 reads all scripts too)
# AT=<folder of an earlier call> sends only these files again (3 s instead of 40). MORE="--views=ab" goes to the test.
cd "$(dirname "$0")/../.." || exit 1
MINE="src/under/vinyl src/under/parts/vinyl.gd tests/t_under_vinyl.gd $(cd game && ls -d shaders/under/vinyl* shaders/under/coin_sea* | tr '\n' ' ')"
if [ -n "$AT" ]; then export AT PATCH="$MINE"; else export WITH="$MINE"; fi
{ [ -n "$CHECK" ] && echo check; for p in ${1//,/ }; do echo "vy_$p ${SECS:-100} --auto=t_under_vinyl --mods=core,gen,house,props,cat --only=$p $MORE"; done; } | bash tools/hp.sh
for p in ${1//,/ }; do echo "== $p"; grep -aE "^  (ok|FAIL|say|[a-z0-9])" "shots/gd_vy_$p.log" | grep -avE "at: |^  GD|the Under is loaded|records are there|never lost|the cat is in the Under" | cut -c1-240 | tail -25; done

#!/usr/bin/env bash
# The parts of t_under_metronome side by side on the HP, only with the files of the metronome. usage: bash tools/under/metronome_test.sh swing,ride,sling   (WIN=1 brings pictures, CHECK=1 reads all scripts too)
# AT=<folder of an earlier call> sends only these files again.
cd "$(dirname "$0")/../.." || exit 1
MINE="src/under/metronome src/under/parts/metronome.gd tests/t_under_metronome.gd"
if [ -n "$AT" ]; then export AT PATCH="$MINE"; else export WITH="$MINE"; fi
{ [ -n "$CHECK" ] && echo check; for p in ${1//,/ }; do echo "mt_$p ${SECS:-110} --auto=t_under_metronome --mods=core,gen,house,props,cat --only=$p"; done; } | bash tools/hp.sh
for p in ${1//,/ }; do echo "== $p"; grep -aE "^  (ok|FAIL|say|[a-z0-9])" "shots/gd_mt_$p.log" | grep -avE "at: |^  GD|the Under is loaded|metronome is there|the cat is in the Under" | cut -c1-260 | tail -25; done

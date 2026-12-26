#!/usr/bin/env bash
# The parts of t_under_above side by side on the HP, only with the files of the house above. usage: bash tools/under/above_test.sh steps,stop,cushion   (WIN=1 brings pictures, CHECK=1 reads all scripts too)
# AT=<folder of an earlier call> sends only these files again (3 s instead of 200).
cd "$(dirname "$0")/../.." || exit 1
MINE="src/under/above src/under/parts/above.gd tests/t_under_above.gd $(cd game && ls -d shaders/under/eye* shaders/under/finger* 2>/dev/null | tr '\n' ' ')"
if [ -n "$AT" ]; then export AT PATCH="$MINE"; else export WITH="$MINE"; fi
{ [ -n "$CHECK" ] && echo check; for p in ${1//,/ }; do echo "ab_$p ${SECS:-110} --auto=t_under_above --mods=core,gen,house,props,cat --only=$p"; done; } | bash tools/hp.sh
for p in ${1//,/ }; do echo "== $p"; grep -aE "^  (ok|FAIL|say)|SCRIPT ERROR|SHADER ERROR" "shots/gd_ab_$p.log" | cut -c1-230 | head -30; done

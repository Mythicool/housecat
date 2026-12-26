#!/usr/bin/env bash
# The parts of t_under_vinyl side by side on the HP, only with the files of the records. usage: bash tools/under/vinyl_test.sh stand,spin,fling   (WIN=1 brings pictures, CHECK=1 reads all scripts too)
cd "$(dirname "$0")/../.." || exit 1
{ [ -n "$CHECK" ] && echo check; for p in ${1//,/ }; do echo "vy_$p ${SECS:-100} --auto=t_under_vinyl --mods=core,gen,house,props,cat --only=$p"; done; } |
  WITH="src/under/vinyl src/under/parts/vinyl.gd tests/t_under_vinyl.gd $(cd game && ls -d shaders/under/vinyl* shaders/under/coin_sea* 2>/dev/null | tr '\n' ' ')" bash tools/hp.sh
for p in ${1//,/ }; do echo "== $p"; grep -aE "^  (ok|FAIL|say|[a-z0-9])" "shots/gd_vy_$p.log" | grep -avE "at: |^  GD|the Under is loaded|records are there" | cut -c1-240 | tail -25; done

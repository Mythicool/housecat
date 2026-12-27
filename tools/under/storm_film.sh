#!/usr/bin/env bash
# The film of the great suck on this computer, from a clean copy of the last commit plus the files of the storm. usage: bash tools/under/storm_film.sh     The sheets come to shots/under/storm_{ring,fly,rain}.jpg
cd "$(dirname "$0")/../.." || exit 1
W=$(bash tools/copy.sh --with t11 src/under/storm src/under/parts/storm.gd tests/t_under_storm.gd $(cd game && ls -d shaders/under/storm*)) || exit 1
FPS=60 TAG=st_film bash "$W/tools/gd.sh" "${SECS:-560}" --resolution 960x540 -- --auto=t_under_storm --mods=core,gen,house,props,cat --only=film

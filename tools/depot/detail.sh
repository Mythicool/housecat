#!/usr/bin/env bash
# Matched photos in the real Depot, or one exclusive all-module tour.
# bash tools/depot/detail.sh <run-name> [ride,hall,tube,desk,cartons,wall,stop,dock | tour]
set -eu
cd "$(dirname "$0")/../.."
name=${1:?Give the run a short name}
[[ $name =~ ^[a-zA-Z0-9_-]+$ ]] || exit 2
only=${2:-ride,hall,tube,desk,cartons,wall,stop,dock}
root=$(pwd -W)
export APPDATA="$root/build/depot27/roaming" TAG="detail_$name"
export SHOT_DIR="$root/shots/depot/quality/$name"
mkdir -p "$APPDATA" "$root/shots/depot/quality"
mkdir "$SHOT_DIR" || { echo "Use a fresh name for the next comparison."; exit 2; }
unset BLIND QUIET
# Match play.sh. The tour measures real throughput with Time.get_ticks_usec,
# but its paw presses and pressure-ring photos count rendered frames.
export FPS=60
test=t_depot_detail
opts=(--mods=core,gen,house,props,cat)
if [[ $only == tour ]]; then
  export QUIET=1
  test=t_depot_tour
  only=cost,look,chains,gifts
  opts=(--ui --mind)
  size=${SIZE:-2560x1440}
else
  size=${SIZE:-1440x810}
fi
bash tools/gd.sh 780 --audio-driver Dummy --resolution "$size" res://depot.tscn -- \
  --auto="$test" --dir="$SHOT_DIR" --life="depot_detail_$name" --fresh --fps=0 "${opts[@]}" --only="$only"
log="$SHOT_DIR/gd_$TAG.log"
if grep -aE '^(SCRIPT |SHADER )?ERROR:|^ERROR [0-9]+:' "$log"; then exit 1; fi
if [[ $test != t_depot_detail ]] && grep -aE 'ObjectDB instances.*leaked|RID allocations.*leaked' "$log"; then exit 1; fi

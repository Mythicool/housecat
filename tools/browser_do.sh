#!/usr/bin/env bash
# A piece for the open Chrome of `TAG=x bash tools/browser.sh --live=1 ...` (run that in the background):   TAG=x bash tools/browser_do.sh <<< 'await shot("a"); await fps(5)'     bash tools/browser_do.sh <<< 'end()'
D="$(dirname "$0")/../shots/${TAG:-web}"; rm -f "$D/done.txt"; cat > "$D/do.tmp"; mv "$D/do.tmp" "$D/do.js"; for i in $(seq ${WAIT:-600}); do [ -f "$D/done.txt" ] && { cat "$D/done.txt"; exit; }; sleep 0.5; done; echo "no answer"

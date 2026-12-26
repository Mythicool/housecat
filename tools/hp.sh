#!/usr/bin/env bash
# Runs tests on the second computer of the house (HP mini, 8 cores, Quadro P600 with 2 GB, ssh alias "hp"). Nobody waits for a place there, and it is three to ten times faster than a full computer here.
# The same lines as tools/side.sh, <tag> <seconds> <game arguments>. Five play at once, the whole list tools/desk_all.txt takes about 20 minutes. The whole text of each lies in shots/gd_<tag>.log:
#   bash tools/hp.sh <<'X'
#   p1 90 --auto=t_props --mods=core,gen,house,props,cat --only=calm,fall
#   p2 90 --auto=t_props --mods=core,gen,house,props,cat --only=push
#   check
#   X
# A line "check" checks all scripts, as tools/check.sh does. Speed and sound cannot be tested there.
# It sends the files into a folder of their own, so nobody disturbs a test by writing:
#   nothing set                              the files as they are at this moment, also the half finished ones of the others
#   WITH="src/goat/porch tests/t_porch.gd"   the last commit plus these (paths below game/). That is what a commit of them would give: use it before a commit
#   TREE=<commit or tree>                    exactly this state of Git, for example what lies in an index of your own (git write-tree)
#   AT=<folder>                              the files of an earlier call again (each call prints its folder)
#   AT=<folder> PATCH="src/goat/porch"       the same, but these files as they are now. Takes 3 seconds (a new class_name needs a new folder)
# bash tools/hp.sh piece [game arguments] <<'X' ... X    runs these lines of GDScript there as a test: t is the Bench (t.say, t.look, await t.wait(20), await t.snap("name")). With WIN=1 the pictures come back.
#   The arguments are --mods=core,gen,house,props,cat,human,sim,goat --mind when none are given. AT=<folder> saves the time to send.
# Two words in a line belong to this script: --window plays this one line with a window, --rate=240 with so many fixed pictures per second.
# FIRST=1 goes before all others that wait over there, for the few parts of what you build right now.
# WIN=1 plays with a window (SIZE=960x540, at most three at once) and brings the pictures to shots/. KEEP=1 goes on after a script error. JOBS=5 blind games at once over there, those of all others count too: with JOBS=2 yours begin only when the others are nearly done. FULL=1 prints everything that a test said.
{ # bash reads up to the closing bracket before it begins
source "$(dirname "$0")/env.sh" || exit 1
OUT="${SHOT_DIR:-$ROOT/shots}"; mkdir -p "$OUT"; FAR="C:/offload/housecat"; SSH="ssh -o BatchMode=yes -o ConnectTimeout=8 -o ServerAliveInterval=20"
PIECE=; LINES=()
if [ "$1" = piece ]; then
  shift; PIECE="piece_$$"; { echo 'extends Bench'; echo 'var t: Bench'; echo 'func say(v: Variant) -> void: print("  say   ", v)'; echo 'func go() -> void:'; echo '	t = self'; while IFS= read -r l; do printf '\t%s\n' "$l"; done; } > "$ROOT/shots/.$PIECE.gd"
  [ $# -gt 0 ] || set -- --mods=core,gen,house,props,cat,human,sim,goat --mind; LINES=("$PIECE ${SECS:-200} --auto=t_$PIECE $*"); FULL=1
else while read -r l; do [ -n "$l" ] && LINES+=("$l"); done; fi
[ ${#LINES[@]} -gt 0 ] || { sed -n 2,21p "$0"; exit 2; }
send() {
  local t="$ROOT/shots/.hp_$1"; mkdir -p "$t"
  if [ -n "$TREE" ]; then git -C "$ROOT" archive --format=tar "$TREE" game | gzip -1 > "$t/base.tgz"
  elif [ -n "$WITH" ]; then
    git -C "$ROOT" archive --format=tar HEAD game | gzip -1 > "$t/base.tgz"
    (cd "$ROOT" && for p in $WITH; do p=game/${p#game/}; [ -e "$p" ] || echo "no such file: $p" >&2; find "$p" -type f 2>/dev/null; done | tar -cf - -T - | gzip -1) > "$t/mine.tgz"
  else (cd "$ROOT" && git ls-files -co --exclude-standard -- game | while IFS= read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done | tar -cf - -T - | gzip -1) > "$t/base.tgz"; fi
  $SSH hp "New-Item -ItemType Directory -Force '$FAR/runs/$1' | Out-Null" < /dev/null && scp -q -o BatchMode=yes "$t"/*.tgz "hp:$FAR/runs/$1/" && scp -q -o BatchMode=yes "$ROOT/tools/hp_run.ps1" "hp:$FAR/run.ps1" || return 1
  rm -rf "$t"; $SSH hp "& '$FAR/run.ps1' -Prepare -Dir '$FAR/runs/$1'" < /dev/null 2>&1 | tr -d '\r'
}
one() {
  local tag=$1 secs=$2 log="$OUT/gd_$1.log" t0=$SECONDS win=$WIN; shift 2
  [ "$tag" = check ] && { log="$OUT/gd_check_$AT.log"; win=; set -- --auto=t_check --mods=none; }
  case " $* " in *" --window "*) win=1;; esac          # parts that prove nothing without pictures
  case " $* " in *" --rate="*) local words="$*"; FPS="${words##*--rate=}"; FPS="${FPS%% *}";; esac          # so many fixed pictures per second
  $SSH hp "& '$FAR/run.ps1' -Dir '$FAR/runs/$AT' -Tag '$tag' -Secs $secs -Places ${JOBS:-5} -Fps ${FPS:-60} -Size '${SIZE:-640x360}' -Line '$* --side' ${win:+-Win} ${KEEP:+-Keep} ${FIRST:+-First}" 2>&1 < /dev/null | tr -d '\r' > "$log"
  echo "$tag  $((SECONDS-t0)) s  $(grep -a '^RESULT' "$log" | tail -1)  $(tail -1 "$log")"
  if [ -n "$FULL" ]; then clean_log "$log"; else grep -aA1 -E "FAIL|SCRIPT ERROR|SHADER ERROR|Parse Error|on a null|\(waited|\(a body" "$log" | grep -av '^--' | awk '!s[$0]++' | cut -c1-260 | head -${LINES_MAX:-14}; fi
  [ "$tag" = check ] && rm -f "$log"
}
if [ -z "$AT" ]; then AT="$(date +%d%H%M%S)_$$"; send "$AT" || { echo "the HP does not answer, use tools/side.sh"; exit 1; }; fi
[ -n "$PATCH" ] && (cd "$ROOT" && for p in $PATCH; do p=game/${p#game/}; find "$p" -type f; done | tar -czf - -T -) > "$ROOT/shots/.hp_patch_$$" && scp -q -o BatchMode=yes "$ROOT/shots/.hp_patch_$$" "hp:$FAR/runs/$AT/patch_$$.tgz" && $SSH hp "tar -xzf '$FAR/runs/$AT/patch_$$.tgz' -C '$FAR/runs/$AT'; Remove-Item '$FAR/runs/$AT/patch_$$.tgz'" < /dev/null
rm -f "$ROOT/shots/.hp_patch_$$"
[ -n "$PIECE" ] && { scp -q -o BatchMode=yes "$ROOT/shots/.$PIECE.gd" "hp:$FAR/runs/$AT/game/tests/t_$PIECE.gd"; rm -f "$ROOT/shots/.$PIECE.gd"; }
echo "(AT=$AT, ready after $SECONDS s)"
for l in "${LINES[@]}"; do      # a few more than there are places, so that the next one stands ready. Each waiting one costs memory over there
  while [ "$(jobs -rp | wc -l)" -ge $((${JOBS:-5}+2)) ]; do wait -n; done
  read -r tag secs args <<< "$l"; one "$tag" "${secs:-200}" $args &
done
wait
[ -n "$WIN" ] && { scp -q -r -o BatchMode=yes "hp:$FAR/runs/$AT/shots/*" "$OUT/" 2>/dev/null; $SSH hp "Get-ChildItem '$FAR/runs/$AT/shots' -Recurse -File | ForEach-Object { '  got  ' + \$_.Name }; Remove-Item -Recurse -Force '$FAR/runs/$AT/shots'" < /dev/null 2>/dev/null | tr -d '\r'; }
exit; }

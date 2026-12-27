#!/usr/bin/env bash
# The ruler for pictures of The Under: Gemini marks them beside two pictures of the house and does not know which is which.
# usage: bash tools/under/blind.sh shots/under/a.jpg [b.jpg ..]      up to four pictures, taken WITHOUT hints and score on the screen (the house pictures have none)
# First measure, 26 December 21:35, realism of 10: house 7 and 7. The Under: arrival 3, records 4, dunes 4. Wanted: no picture of the hall more than one mark below the house.
# One call costs Gemini allowance, not Claude's: ask when a step is finished, not after every change. The two house pictures lie in shots/under/ruler/ (not in Git).
{
cd "$(dirname "$0")/../.." || exit 1
R=shots/under/ruler; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
[ $# -ge 1 ] && [ $# -le 4 ] || { sed -n 2,5p "$0"; exit 2; }
for f in "$R/house_a.jpg" "$R/house_b.jpg" "$@"; do [ -s "$f" ] || { echo "no such picture: $f" >&2; exit 1; }; done
n=0; key=
while IFS= read -r f; do
  n=$((n + 1)); magick "$f" -resize 960x -strip -quality 88 "$T/p$n.jpg" || exit 1; key="$key  p$n = $f"$'\n'
done < <(printf '%s\n' "$R/house_a.jpg" "$R/house_b.jpg" "$@" | shuf)
LIMIT=${LIMIT:-330} bash tools/ask_gemini.sh "$n pictures (p1.jpg to p$n.jpg) from one realistic 3D game in which a small gray cat plays. Some show an ordinary house, some a made-up hall where things are as big as houses. Everything is made by code. Be a strict art director and judge the making, not the idea. For each picture give two marks from 1 to 10: realism (would it pass for a photograph) and craft (detail, light, composition), then the one thing that hurts it most and exactly where in the picture. Then put all in order from best to worst. Then the three repairs that would help the weakest pictures most. At most 25 lines." "$T"/p*.jpg
printf '\nkey\n%s' "$key"
exit; }

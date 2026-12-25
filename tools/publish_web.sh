#!/usr/bin/env bash
# Puts a built page online (only the lead session does that) and turns the Netlify badge off.   usage: bash tools/publish_web.sh [folder, else build/web]
# The first time, without tools/web_site.txt (the id of the site), it makes the site NAME. Name lookup on this PC fails from time to time, so each step has three tries.
cd "$(dirname "$0")/.." || exit 1; ROOT=$PWD; FROM="$ROOT/${1:-build/web}"; ID_FILE="$ROOT/tools/web_site.txt"; NAME=${NAME:-housecat-game}
V=27.33.0
# the stored tool started directly answers in 32 s, npx needed 100 s and more on the full computer
RUN=$(for d in "$(cygpath -u "$LOCALAPPDATA")"/npm-cache/_npx/*/node_modules/netlify-cli; do grep -qs "\"version\": \"$V\"" "$d/package.json" && { cygpath -m "$d/bin/run.js"; break; }; done)
ntl() { if [ -n "$RUN" ]; then node "$RUN" "$@"; else npx -y --prefer-offline netlify-cli@$V "$@"; fi; }
for f in index.html page.js index.js version.txt; do [ -s "$FROM/$f" ] || { echo "no $f in $FROM: build the page first"; exit 1; }; done
if grep -rqE "/Users/|johnvargin|Mythicool" "$FROM/index.html" "$FROM/page.js" "$FROM/version.txt"; then echo "a personal name or path is in the page, not published"; exit 1; fi
D="${TEMP:-/tmp}/claude/housecat-dist"; rm -rf "$D"; mkdir -p "$D"; cp -r "$FROM"/. "$D/"; du -sh "$D" | cut -f1; cd "$D" || exit 1
three() { local i; for i in 1 2 3; do "$@" && return 0; echo "try $i failed" >&2; sleep 8; done; return 1; }
if [ -s "$ID_FILE" ]; then three ntl deploy --prod --no-build --dir . --site "$(cat "$ID_FILE")" --json > "$D.json" || exit 1
else ntl deploy --prod --no-build --dir . --site-name "$NAME" --team johnvargin --json > "$D.json" || { tail -c 600 "$D.json"; exit 1; }; fi      # one try: a second one could make a second site
node -e 'const s=require("fs").readFileSync(process.argv[1],"utf8"),j=JSON.parse(s.slice(s.indexOf("{")));require("fs").writeFileSync(process.argv[2],j.site_id+"\n");console.log(j.url||j.deploy_url,j.site_id)' "$(cygpath -m "$D.json")" "$(cygpath -m "$ID_FILE")" || { tail -c 600 "$D.json"; exit 1; }
three ntl api updateSite --data "{\"site_id\":\"$(cat "$ID_FILE")\",\"body\":{\"built_with_badge_enabled\":false}}" | grep -oE '"built_with_badge_enabled": ?(true|false)'
cd "$ROOT"; rm -rf "$D"; echo "online: https://$NAME.netlify.app"

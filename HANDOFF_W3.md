# Handover of session w3: the browser version gets the porch (25 December 2026, 06:10)

Work only in `F:/CLAUDE PROJECTS/housecat/browser` (git worktree, branch `browser`). Never change `game/` of `main`, never push to GitHub. The user sleeps: ask nothing, decide, note it.

## Goal
The user: "push this project to github and make it playable online", and "i don't want to change the current game, simply make a version of it that can be deplooyed and playable in the browser". So: the newest state of the main game, above all the porch with its deep snow, runs in Chrome from https://housecat-game.netlify.app, at least as good as the page that is online now. The brief is `docs/briefs/W3.md`.

## Current state
- **Online: still the page of `cdac3a3`**, without the porch. Nothing was published in this session. Numbers to beat: ready after 60 to 63 s with the download, 36 to 55 pictures per second at 1280 x 720.
- `main` up to `e8048ba` is merged (`e000c99`). The porch was made fit for the browser in `0e71572`, what exactly stands in `docs/briefs/W1.md`, section "STATE of the day". **The scripts are not checked** (the check ran out of time twice on the full computer), **and nothing of it was seen in a picture yet.**
- Sounds and spoken lines of the porch are baked (`build/web_pack/sound.bin`, from `e000c99`). The picture pack is not baked yet, the export does it by itself.
- A chain runs in the background: `build/w3_chain.sh`, its log is `build/w3_chain.txt`. It checks the scripts, commits, bakes and exports, records the shaders and takes the pictures `shots/porch/*.jpg`. When the session was closed it may have stopped: look at the last line of the log, and go on by hand from there.

## Next 3 steps
1. `cat build/w3_chain.txt`. Red check: repair, `bash tools/check.sh`, commit your paths. No export yet: `FIRST=1 SKIP=test bash tools/export_web.sh > build/export_run.txt 2>&1` (in the background, 10 to 25 minutes), then `bash tools/shaders_web.sh`, then `TAG=porch WIDE=300 LINES_MAX=120 bash tools/browser.sh --args="--auto=t_page" --time=290 < web/porch.js`.
2. Look at `shots/porch/*.jpg` and compare with `shots/w3_h6_ref.jpg` (the Windows game). To look into: the stripes of the rail on the snow, the trench, snow in the fur, the ball, the evening with the lamp, the snow of the roof, and that rooms are drawn when one looks in through the glass. Also cat, living room, kitchen, evening and Robin's face. Repair here in `browser/`. `gd()` in a step runs GDScript in the open page, so most looks need no new export.
3. `TAG=play LINES_MAX=120 bash tools/browser.sh --time=600 < web/play.js`: seconds until ready, pictures per second, memory. As good as the numbers above: `bash tools/publish_web.sh build/web`, then the same with `--url=https://housecat-game.netlify.app/`. Worse: leave the page and say why.

## After that
- Ten minutes with sound: `TAG=ten WIDE=300 LINES_MAX=200 bash tools/browser.sh --time=800 < web/ten.js`. Saved life: `web/again.js` (its first lines say how). Both are written and were never run.
- **Firefox is not on this computer** (Chrome, Edge and Internet Explorer are). Installing it needs the user, so this point stays open.
- When `docs/briefs/H6b.md` on `main` has the line `REPAIRS IN:`, merge `main` once more, run the import once (below), and do steps 1 to 3 again.
- Numbers into STATE of `docs/briefs/W1.md`, an entry of at most 12 lines into `docs/LOG.md` on `main` (only that file, `git commit -- docs/LOG.md` in the main folder), report to the lead of at most 20 lines.

## Decisions
- Slope, depth and the shadow of the snow on itself are worked out for the corners of the mesh, not for each pixel. Weak graphics cards stay fast.
- From outside only the rooms behind the panes are drawn (`visible_rooms.gd`), or the porch would draw the whole house.
- The page prepares rare shaders one after the other after the start (`more()` in `web/warm.js`), the common ones before it as till now. `web/shader_porch.js` records them all, `tools/shaders_web.sh` joins both lists.
- The code from `Porch` that only the Windows renderer uses stays where the bake needs it (the bake runs with the Windows renderer).

## Known errors (exact text)
- `Parse Error: Identifier "PorchMake" not declared in the current scope.`: Godot has not registered the class names of a merge. `source tools/env.sh; "$GDEXE" --headless --path "$GAME" --import` once.
- The computer is at 100 percent while five sessions test: a check took 3 minutes and more instead of 10 seconds. Run everything long in the background.
- `python tools/room.py` waits up to two minutes for a place, it is no quick question.
- A uniform called like a local variable of `gi.gdshaderinc` (for example `high`) ends Godot at the start with signal 4, and the check does not see it.

## Files
`game/src/goat/porch/` the porch. `game/src/house/bounce_web.gd`, `game/shaders/house/gi*.gdshader*` the light of the page. `web/` the page and the visits in Chrome. `tools/browser.mjs` drives Chrome, `tools/export_web.sh` builds, `tools/publish_web.sh` publishes. `game/tests/t_page.gd` the bench in the page.

## Assets
None, and none are wanted: everything is made by code.

## Open questions for the user
- May Firefox be installed for one test?

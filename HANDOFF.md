# Housecat interiors and assets, 25 December 2026

**Desktop optimization pass, separate from the interiors work.** The user asked for a review and one fresh session per task. O1, O2 and O3 landed locally as `18fc775`, `e90c546` and `9aeffe6`. See [the optimization report](docs/reviews/runtime_optimizations.md) for the files, checks, limits and frame measurements. The room cache, targeted toy groups and shadow sweep preserve quality settings. No assets, browser changes, export or push. No questions are pending for this pass.

The standard check loaded 490 scripts. The rendered `t_boot --ui --mind` and 62 focused checks passed. For another timing pass, use Git Bash in the repository root and run `QUIET=1 TAG=runtime bash tools/gd.sh 360 --resolution 2560x1440 -- --auto=t_rooms --fresh --ui --mind --only=speed --look=kitchen,kitchen,kitchen --hours=19`. Compare runs on an idle workstation. The isolated review skill now covers paired snapshots and work counts. Preserve the other sessions' edits below.

**Goal and preferences.** The user wants a trio of agents to keep improving the environment and assets until told to stop. The local heartbeat “Keep refining Housecat interiors and assets” belongs to the interiors thread. Pause it when the user stops this task. Check for an active pass first. The separate Smokey effort below has its own owner. This work stays in the main Godot project in F:\CLAUDE PROJECTS\housecat. No external art, no new asset credits, no changes to controls, collisions or game rules. No new build or publication requested.

**State.** T05c has three coordinated lanes. Furnishings owns the living room seating, tables, bed and bedroom prints. Architecture owns the trim, windows, radiators, bath and hall prints. Kitchen owns the cabinetry, appliances, table, paper goods and office furniture. The lead checks integrated views and owns floor and stone materials, glass, the winter garden, living room art and `game/tests/t_interiors.gd`. Other sessions are changing unrelated files including lighting, shadow batching, the cat, gameplay, tools and docs. Preserve them all. No resets, stashes or broad staging.

**Local checkpoints.** `4ce06c2` for architecture, kitchen and materials, `09090c9` for furnishings, bath and office, `506cea3` for the winter garden and fixed cameras, `70f14db` for wall art and kitchen prints. The earlier launch needed an explicit float type on a loop in `cat_body_extras.gd` alongside the model session's edits. Leave that shared file to its owner.

**Verification complete.** Open `shots/interiors/index.html` to compare 37 camera positions at 10 and 19. All 74 game images loaded in desktop Chrome, the slider and buttons worked and the mobile layout fit. `shots/interiors/gd_interior_winter.log` passed 149 renderer, capture and contrast checks. Earlier `studio` and `detail` passed 53 and 73 checks. The later `winter` run supersedes `prints` and `snow`, both interrupted by a new porch class before its import. The final project check loaded all 491 scripts. Four texture compute shaders passed spirv-val. The full `t_boot --ui --mind` passed. `shots/gd_{arch_fidelity,furniture_living,artkit_reach}.log` passed 45, 35 and 26 checks. Godot reported 13 ObjectDB instances at shutdown of the render test. No clean before measurement. No tests left running from this pass. Preserve other sessions' queue tickets and reservations.

**Skills.** Used godot-2d-verify with this project's 3D bench, session-handoff and publish-toolkit. Saved godot-procedural-interiors in the user's Codex skills folder. An offline copy is at `shots/interiors/godot-procedural-interiors.html`. Both catalog links redirect to an unrelated host. No upload was made.

**T05d in review.** The three agents revised the neighbour façades and roofs, the study shelves and printer, and the window seat and drawer. The lead revised `_fir`, `_needles`, `far_window.gdshader` and twelve cameras in `t_interiors.gd`. `9c22d99` saves the exterior. The nook and treeline renders passed 65 and 73 checks. Look at treeline for the final tree placement. Godot loaded 491 scripts. The browser test opened all 49 pairs and twelve 5 PM captures in the local gallery. The boot, living and office tests are queued under `shots/interiors/gd_interior_nook_*.log`. Do not start duplicates.

**Next steps**
1. The study becomes very dark at 19 by design, so compare the additional 17 views too. For a future trio consider the landing and shadows at the base of the distant houses, the plain kitchen window blind and the piano and its stool. Respect the separate porch work in `garden.gd`. Avoid changing the office lamp schedule.
2. Use Git Bash for new views. For example, `TAG=interior_review SHOT_DIR="$PWD/shots/interiors" bash tools/gd.sh 280 --resolution 1280x720 -- --auto=t_interiors --mods=core,gen,house,props --hours=10,19 --pass=review --views=living,sofa,kitchen,bed,desk,bath`. Omit the views option for all angles. Use `QUIET=1` and `--measure` only for isolated timing. Follow the Godot verification skill and use the game's Forward+ renderer for visual checks.
3. Start with `bash tools/check.sh` and review any new files to catch concurrent changes. Use a fresh pass name so the gallery stays usable. Repeat the boot and affected room tests after edits. Report visible improvements, tests and the next priority. No user questions pending.

# Housecat model work, 25 December 2026

**Goal.** The user asked for a more realistic, lifelike, detailed cat and then said “run persistently until i stop, ignore the 2 hour limit”. Keep the same playable blue-gray shorthair. No follow-up questions. A local heartbeat in the original Codex chat continues the work. Pause it if the user stops the task. Check for an active pass before starting another.

**Decisions and assets.** Godot 4.7.2, procedural meshes, hair and shaders. No external art. Keep the original rig and the player controls. The existing G10 flow edits in `game/shaders/cat/` and the unfinished visitor and porch work predate this pass. Preserve them. Never stage or undo someone else's edits. The original cat files from this worktree are in `shots/smokey/source/`, with comparison views under `shots/smokey/before/`. Snapshots in `shots/smokey/checkpoints/` are local and include the original G10 shader calls.

**Current state.** Checkpoint `shots/smokey/checkpoints/05_focus` includes the revised head, eye tracking, blink, jaw, coat, body, paws and shadows. `studio2` passed all 26 checks with a 2.58 s build, a 0.19 s reload, zero black pixels and GPU costs of 2.46 ms close and 0.83 ms in play at 1440p. `house2` passed eight brightness and colour checks under sun, shade, lamps and fridge light. `detail2` passed six checks including zero exposed eye or claw pixels when closed or retracted. See `shots/smokey/detail2/smokey.jpg` and `greeting.jpg` for full-size previews.

**Files and checks.** The mesh comes from `game/shaders/cat/shape.gdshaderinc` in millimetres. `marks.gdshaderinc` and `eye_shape.gdshaderinc` are shared with surface shaders. CatBodyMake and CatBodyFace cache the mesh source. On the live bench reload the changed includes, then `src/cat/cat_body_face.gd` and `src/cat/cat_body_make.gd` in that order, then rebuild the body. A changed material alone can still be on an old mesh. Use the project checks with Git Bash from the root.

```bash
SHOT_DIR="$PWD/shots/smokey/catportrait" TAG=catportrait bash tools/gd.sh 420 --resolution 1600x900 -- --mods=core --auto=t_cat_portrait --poses --hero --perf
QUIET=1 TAG=catstudio bash tools/gd.sh 210 --resolution 1920x1080 -- --mods=core --auto=t_cat_studio
TAG=catlooks bash tools/gd.sh 280 --resolution 1280x720 -- --auto=t_cat_looks --name=smokey
bash tools/check.sh
BLIND=1 TAG=catboot bash tools/gd.sh 120 -- --auto=t_boot --ui --mind
```

**Next steps**

1. The live tests under `shots/smokey/lab3` cover the finer grain on the face, rounder tongue, iris pigment, and the corrected sit and loaf stills. The new ground test skins paw vertices. The largest floor distance is 2.19 mm in the loaf pose. The live pose system uses CatMotionPoses, independent of CatBodyPoses.
2. Compare the knee views in `lab3/leg0_haunch.jpg` and later variants. The thigh can crease when tucked. Retest the final files with the studio, portraits and motion. Check the all-module boot. Wait for the shared queue. Never clear turns manually.
3. Keep the project-wide handoff below intact. The model work uses the Godot verification and session handoff skills. There are no open user questions.

---

# Handoff: Housecat (25 December 2026, 08:55, written by the lead)

**Play it in the browser: https://housecat-game.netlify.app** (public, still without the porch; the code stays private at `github.com/Mythicool/housecat`). Windows build: `build/Housecat/Housecat.exe` (`9c22d99`, 08:55, with the porch, `play_build.sh` ok).

The project lives in `F:\CLAUDE PROJECTS\housecat`. `D:\CLAUDE PROJECTS\housecat` is only a link to it: never delete it with a recursive command.

## Next 3 steps
1. **The four tasks run already**, since 09:10, as agents of a workflow inside of the lead session ("Extra agents setup"): `j4b` (red tests), `w3` (porch in the browser version), `g10` (doors, the liquid cat), `h5` (plumber and guest). Do not start them again while that session lives. When it has ended: `git log`, then STATE in each brief says how far they came, orders for a new start in `docs/briefs/START.md`. They never push and never publish.
2. **When a package has landed**: `check` and `t_boot --ui --mind` on the HP, read its report, then `bash tools/push.sh` (only the lead pushes; `main` is 14 commits ahead of GitHub, among them commits of the user's Codex chats).
3. Then the next round: G14 and G12, then G13, then P4 (speed). `src/goat/boot.gd` needs the folders `deed`, `rival`, `ghosts` in `PARTS`. Small: the magpie of the porch.

## Who works now
- The lead ("Extra agents setup", `local_14e7eea8-3c14-4e23-842f-57c0da95a2b2`) with four agents, one for each task above.
- The user's own Codex chats work in the same folder: interiors and assets, the look of the cat, speed (sections above, rows T02r, T05c, T05d, O1 to O3 in `docs/TASKS.md`). They commit to `main` themselves. Do not touch their open files, do not stop their tests.
- Work without a commit: g10 (`cat_squeeze.gd`, `flow.gdshaderinc`, a few lines in `cat*.gd`, `door.gd`), h5 (`src/goat/visitors/`, `callers.*`, `t_visitors.gd`, a line each in `prop_kinds.gd`, `prop_looks.gd`, `mind.gd`, `comments.gd`, `director.gd`, `mischief.gd`), Codex (`save.gd`, `sim.gd`, `t_fix*.gd` and more). Never reset, clean or stash this folder.

## Goal
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets." Then: "continue to add features that are fun to play. somewhat like Goat Simulator but for cats." Then: "push this project to github and make it playable online." Then: "continue the development of the main game. enlist gemini and codex and yourself to get it done. start new sessions for each new task." All words of the user and the decisions made for them: `docs/HOW_WE_WORK.md`.

## Current state
- **The porch is done** (H6 and H6b, `bfcc1b3`): every snowball ride reaches the kitchen, Gerald the snowman, ice in tune, Robin with the shovel, the ski jump in a box. 195 checks of `t_porch` green, all scripts clean, the whole game starts.
- **`tools/hp.sh` plays tests on the HP mini** (Windows, 8 cores, Quadro P600, `ssh hp`). All scripts 20 s, a whole start 16 s, the porch 1 minute, all 121 parts of `tools/desk_all.txt` about 45 minutes. It makes bodies and small pictures too. Before this, one test waited up to an hour here.
- First round of all old tests: 64 parts green, 52 not, 10 of them only because of Gerald (repaired). List: `docs/reviews/hp_r1.md`. A second round of the red ones was still running at 08:55: `shots/h6/hp_r2_out.txt`, `hp_r2w_out.txt` (with a window).
- Speed of the porch at 1920x1080: 51 to 99 pictures per second, but 33 from the rail into the whole house. Aim 60, belongs to P4.

## Known errors (exact text)
- `The 'gpt-6.3-astra' model is not supported when using Codex with a ChatGPT account.`: Codex was started without a model. Use `codex-delegate` with a tier, or `-m gpt-6-astra`.
- `(a body was missing in the cache: once more, with a window)` in a log of the HP: normal after somebody has changed the shape of the cat.
- `SCRIPT ERROR: Invalid access to property or key 'to' on a base object of type 'Dictionary'.` at `t_goat.gd:407`, and `Cannot call method 'get_instance_id' on a previously freed instance.` at `t_secrets.gd:632`: faults of the old tests, for j4b.
- All others: `docs/HOW_WE_WORK.md`, section "Known errors".

## Run and test (Git Bash, from the project folder)
```
bash tools/hp.sh <<< check                                                       # all scripts, on the HP
TREE=HEAD bash tools/hp.sh <<< "boot 240 --auto=t_boot --ui --mind"              # the last commit starts
WITH="src/goat/porch tests/t_porch.gd" bash tools/hp.sh < shots/h6/hp_full.txt   # the whole porch and its neighbours
bash tools/export.sh && LIMIT=240 bash tools/play_build.sh                       # Windows build, here
```
To test exactly what you are about to commit while others change the same files, build an index of your own (`GIT_INDEX_FILE`), example: `shots/h6/stage.sh`, then `TREE=$(bash shots/h6/stage.sh) bash tools/hp.sh ...`.

## Files
`docs/DESIGN.md` what the game is. `docs/ARCHITECTURE.md` how the parts fit. `docs/HOW_WE_WORK.md` words of the user, rules of this PC, known errors. `docs/TASKS.md` the board. `docs/LOG.md` the diary. `docs/briefs/` one brief for each task, `COMMON.md` for all, `START.md` the orders for the next sessions. `game/src/goat/` the nonsense layer. `game/tests/` one test for each part.

## Open questions for the user
Push `main` to GitHub? Publish the browser version with the porch when w3 has proven it?

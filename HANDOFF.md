# Housecat interiors and assets, 25 December 2026

**Desktop optimization pass, separate from the interiors work.** The user asked for a review and one fresh session per task. O1, O2 and O3 landed locally as `18fc775`, `e90c546` and `9aeffe6`. See [the optimization report](docs/reviews/runtime_optimizations.md) for the files, checks, limits and frame measurements. The room cache, targeted toy groups and shadow sweep preserve quality settings. No assets, browser changes, export or push. No questions are pending for this pass.

The standard check loaded 490 scripts. The rendered `t_boot --ui --mind` and 62 focused checks passed. For another timing pass, use Git Bash in the repository root and run `QUIET=1 TAG=runtime bash tools/gd.sh 360 --resolution 2560x1440 -- --auto=t_rooms --fresh --ui --mind --only=speed --look=kitchen,kitchen,kitchen --hours=19`. Compare runs on an idle workstation. The isolated review skill now covers paired snapshots and work counts. Preserve the other sessions' edits below.

**Goal and preferences.** The user wants a trio of agents to keep improving the environment and assets until told to stop. The local heartbeat “Keep refining Housecat interiors and assets” belongs to the interiors thread. Pause it when the user stops this task. Check for an active pass first. The separate Smokey effort below has its own owner. This work stays in the main Godot project in F:\CLAUDE PROJECTS\housecat. No external art, no new asset credits, no changes to controls, collisions or game rules. No new build or publication requested.

**State.** T05c has three coordinated lanes. Furnishings owns the living room seating, tables, bed and bedroom prints. Architecture owns the trim, windows, radiators, bath and hall prints. Kitchen owns the cabinetry, appliances, table, paper goods and office furniture. The lead checks integrated views and owns floor and stone materials, glass, the winter garden, living room art and `game/tests/t_interiors.gd`. Other sessions are changing unrelated files including lighting, shadow batching, the cat, gameplay, tools and docs. Preserve them all. No resets, stashes or broad staging.

**Local checkpoints.** `4ce06c2` for architecture, kitchen and materials, `09090c9` for furnishings, bath and office, `506cea3` for the winter garden and fixed cameras, `70f14db` for wall art and kitchen prints. The earlier launch needed an explicit float type on a loop in `cat_body_extras.gd` alongside the model session's edits. Leave that shared file to its owner.

**Verification complete.** Open `shots/interiors/index.html` to compare 37 camera positions at 10 and 19. All 74 game images loaded in desktop Chrome, the slider and buttons worked and the mobile layout fit. `shots/interiors/gd_interior_winter.log` passed 149 renderer, capture and contrast checks. Earlier `studio` and `detail` passed 53 and 73 checks. The later `winter` run supersedes `prints` and `snow`, both interrupted by a new porch class before its import. The final project check loaded all 491 scripts. Four texture compute shaders passed spirv-val. The full `t_boot --ui --mind` passed. `shots/gd_{arch_fidelity,furniture_living,artkit_reach}.log` passed 45, 35 and 26 checks. Godot reported 13 ObjectDB instances at shutdown of the render test. No clean before measurement. No tests left running from this pass. Preserve other sessions' queue tickets and reservations.

**Skills.** Used godot-2d-verify with this project's 3D bench, session-handoff and publish-toolkit. Saved godot-procedural-interiors in the user's Codex skills folder. An offline copy is at `shots/interiors/godot-procedural-interiors.html`. Both catalog links redirect to an unrelated host. No upload was made.

**T05k in review.** The trio is working on the cat tree and bed, the dish rack and kitchen paper, and the bath fittings. The lead is checking the bath doorway, recording matched views and testing the combined art. See `shots/interiors/gd_interior_linen*.log` and check the queue before taking overlapping work.

**T05j complete.** Local checkpoint `36ae563` covers ten files. The trio fitted the coats and satchel to brass hooks, dressed the mantel with knitted stockings, rebuilt the tools and log basket details, and fitted five knives and two boards. The lead reworked flames, embers, soot and bark, corrected a 2.5 mm overlap between the hall runner and floor, and added 14 matched cameras plus checks for landing, climbing, warmth and light. Gameplay code and collisions are unchanged. No workers or tests left from this pass.

**T05j gallery.** Open `shots/interiors/index.html` for 125 daylight and evening pairs, 97 dusk images, and 26 before and after comparisons in both lights. Five fireplace angles also show the change from 7 PM to 3 AM. Try `#fireplace/changes`, `#grate/embers`, `#pegs/changes` and `#knives/changes`. Desktop Chrome decoded all 404 images. The controls also fit at 390 px. The matched mantel close-up crops one stocking toe. Use By the fire to see all three stockings. The collars still look fairly stiff.

**T05j checks.** Godot loaded 495 scripts. Logs under `shots/interiors/gd_interior_` for chalk, sable, cinder, pepper, heather, tinder and chestnut passed 57, 35, 172, 18, 172, 93 and 66 checks. Use chestnut for the fireplace, tinder for the hall floor and heather for the remaining details. Wide room views ran at 109–227 fps under shared load at 1280 × 720 on the RX 6800 XT. No isolated timing comparison. Hall passed 15,829 checks after the runner fix. Kitchen passed 26. Both full boots passed before the final bark shader, which passed the chestnut render. Fresh boot logged geometry and light cleanup errors after success that did not recur on cached boot. ObjectDB and audio buffer warnings persist at shutdown.

**Jump regression for the gameplay lead.** `t_living` passed 44/45. The cat chose the window seat above the blanket drawer. An isolated copy with the earlier art and the current finder failed identically. The new art with the previous finder passed 45/45 before the final bark and rug refinements. Reported `5cba51a` in `docs/reviews/open_faults.md` for the lead to verify against both the drawer and the wardrobe. No edits to the finder or the test. Logs end in `pepper_living`, `heather_preart` and `heather_control`.

**T05i complete.** Local checkpoint `fe2eb11` covers seven files. The trio rebuilt the winter shrubs, coiled toy basket and espresso machine. The lead added leaf shading, rounded berry clusters and snow edges, closed the gap below the brick house and moved the milk carton 7.7 cm along the counter so it clears the machine. Gameplay code and collisions are unchanged. The local gallery at `shots/interiors/index.html` has 111 daylight and evening pairs plus 82 dusk views. Select Before & after for 12 angles with both versions by day and evening. Try `#espresso/changes`, `#hedge/changes` and `#toybin/changes`. No workers or tests left from this pass.

**T05i checks.** Godot loaded 495 scripts after a concurrent PaperBag edit was resolved. Capture logs at `shots/interiors/gd_interior_{bud,osier,flax,bramble}.log` show 49, 151, 152 and 64 checks. Use bramble for the shrubs and flax for the close interior views. New automated checks cover the basket base and eight walls, coffee machine landing height, milk clearance and 15 planted pairs of shrub meshes. House and living passed 45 each, rendered kitchen 26 and full boot one. Chrome checked 328 images, split controls, jumps and mobile layout. The wide room views ran at 80–128 fps at 1280 × 720 under shared load on the RX 6800 XT. No isolated comparison. The closest leaves and berries still have angular edges. The usual ObjectDB and audio buffer warnings remain on exit.

**T05h complete.** Local checkpoint `efdde99` covers six files. The trio rebuilt the snow-laden fir boughs, both living room lamps and the enamel kettle. The lead shaded the needles and linen, rounded the snow, tapered the treetops and added 13 cameras plus clock and light checks. No changes to gameplay. Open `shots/interiors/index.html` for 99 paired views, including 65 with dusk. Inspect `crown_10_needles.jpg`, `crown_19_eastfir.jpg`, `taiga_19_tablelamp.jpg`, `taiga_10_chain.jpg` and `wick_17_kettle.jpg`. No workers or tests left from this pass.

**T05h checks.** Godot loaded 495 scripts. Find the four capture runs in `shots/interiors/gd_interior_{wick,taiga,spray,crown}.log` with 163, 127, 61 and 61 checks respectively. Crown contains the final fir tips. House and living passed 45 each. Kitchen doors and reach passed 26 under Forward+ after the headless run logged RID errors. Full boot passed one with UI and mind. Existing ObjectDB and audio buffer warnings remain on exit. The gallery decoded all 263 images on desktop and fit at 390 px. The closest fir sprays still look stylized at grazing angles. Shared GPU load precludes a performance comparison.

**T05g complete.** The trio fitted the pointed garden fence to the snow, detailed the media furniture and rebuilt the stove controls and open oven. The lead added the contact shading, record jacket print and 15 cameras. The five files are saved locally in `c6494bf`. No tests or workers left from this pass. Open `shots/interiors/index.html` for 86 paired views and the new Dusk button on 51 of them. Inspect `beech_10_caps.jpg`, `ridge_19_sleeves.jpg`, `vinyl_19_burner.jpg` and `groove_19_oven.jpg`.

**T05g checks.** Godot loaded 495 scripts. See `shots/interiors/gd_interior_{groove,vinyl,beech}.log` for 157, 97 and 73 checks, including the actual oven and dishwasher hinges. See `gd_interior_groove_{kitchen,living,machines,boot}.log` for 26, 45, 9 and 1 checks. The final snow profile is in beech. The new record print was missing there, so the lead inspected the mesh in press (5 checks) and verified the print in ridge (25 checks) with normal caching. Use the ridge media shots. No isolated timing. The existing ObjectDB and audio buffer warnings at shutdown remain.

**T05f complete.** The trio revised the bare trees, fern by the upright and dishwasher. The lead revised the bark shader, snow at the roots, living room west rod and inspection cameras. All six files are saved locally in `e23b05c`. The gallery at `shots/interiors/index.html` has 71 pairs and 36 dusk images. Open `rime_19_fronds.jpg` for the corrected curtain, `thaw_10_roots.jpg` for the final drift and `thaw_19_tines.jpg` for the loaded baskets. No tests or workers remain active from this pass.

**T05f checks.** The first `sprig` run found the parent named Dishwasher instead of its Leaf child. The corrected test drives the hinge, verifies visibility in both states and closes it before the next shot. The `rack`, `rime` and `thaw` logs passed 43, 73 and 85 checks. See `shots/interiors/gd_interior_{sprig_kitchen,sprig_living,rime_curtain,rime_boot}.log` for 26, 45, 9 and 1 passing checks. The final script check loaded 494 scripts. Room samples in `rime` ran under shared load. The last basket and drift adjustments were verified in `thaw`. No isolated timing. The same ObjectDB and audio shutdown warnings remain.

**T05e complete.** The three agents fitted the walnut upright and stool, the two Roman blinds and six snowbound approaches. The lead added shading under walls, steps and gates, corrected brick orientation and added 13 cameras. All five code files are saved locally in `e81d9cf`. Use `shots/interiors/index.html` for 62 daylight/evening pairs and 27 views at 17. Use `lantern` for final piano and neighbour images, `hearth` for the two blinds. The gallery passed desktop controls, image loading and mobile layout checks.

**T05e checks.** No work or tests remain in flight from this pass. The 493-script check passed. See `shots/interiors/gd_interior_{hearth,lantern}.log` for 121 and 97 render checks, including the second pass over the revised pedal tips, lower panel, gates, walks and masonry. The early partial edit in garden.gd prevented two starts. Both reruns passed. Logs `gd_interior_hearth_{machines,living,kitchen,boot}.log` show 9, 45, 26 and 1 passing checks. The cat played 24 notes and all keys came up. The render tests still report ObjectDB instances at exit and Forward+ boot still reports the audio storage buffer. The speed sample in hearth ran under shared load. No isolated final measurement. Wait for a short queue before scheduling another exclusive run.

**T05d complete.** The three agents revised the neighbour façades and roofs, the study shelves and printer, and the window seat and drawer. The lead revised the firs, window shader and twelve cameras. `9c22d99` saves the exterior, `984307b` the furniture and cameras, and `9cfb9a6` the office audit. The nook and treeline renders passed 65 and 73 checks. Look at treeline for the final tree placement. Godot loaded 491 scripts. The browser test opened all 49 pairs and twelve 5 PM captures in `shots/interiors/index.html`. All checks have finished.

**Test notes.** The three updated logs are `shots/interiors/gd_interior_nook_{living,office2,liveboot}.log`. Living passed 45 checks. The original office audit assumed every collider was a box and still looked for the open carton at its old site. It now measures the chair cylinders too, checks the current carton, and reads ToyBody contact metadata from its solids. It passed 20,258 checks. Headless boot showed dummy renderer RID errors. The actual Forward+ boot passed with just the existing audio storage-buffer warning at shutdown. No game code changed to address the test.

**Next steps**
1. For the next trio inspect the bath doorway clearance reported in `docs/reviews/open_faults.md` (`bath_parts.gd` and `t_rooms --only=places`), the cat tree in `chestnut_19_mantel` (`living_cat.gd`) and the paper roll and dish rack in `heather_10_boards` (`KitchenSmall.paper_roll`). Check the issue with the bath first and keep any correction local to the furnishing. Inspect the coat rail shoe bench in `tinder_17_pegs` if the bath has another owner. Capture matching close views first. Keep the T05i and T05j comparisons and the 3 AM fireplace views. See `docs/briefs/DAY.md` for current owners. Leave jump targeting to the gameplay lead.
2. Use Git Bash for new views. For example, `TAG=interior_review SHOT_DIR="$PWD/shots/interiors" bash tools/gd.sh 280 --resolution 1280x720 -- --auto=t_interiors --mods=core,gen,house,props --hours=10,19 --pass=review --views=living,sofa,kitchen,bed,desk,bath`. Omit the views option for all angles. Use `QUIET=1` and `--measure` only for isolated timing. Follow the Godot verification skill and use the game's Forward+ renderer for visual checks.
3. Start with `bash tools/check.sh` and review any new files to catch concurrent changes. Use a fresh pass name so the gallery stays usable. Repeat the boot and affected room tests after edits. Report visible improvements, tests and the next priority. No user questions pending.

# Housecat model work, 25 December 2026

**Goal.** The user asked for a more realistic, lifelike, detailed cat and then said “run persistently until i stop, ignore the 2 hour limit”. Keep the same playable blue-gray shorthair. No follow-up questions. A local heartbeat in the original Codex chat continues the work. Pause it if the user stops the task. Check for an active pass before starting another.

**Decisions and assets.** Godot 4.7.2, procedural meshes, hair and shaders. No external art. Keep the original rig and the player controls. The existing G10 flow edits in `game/shaders/cat/` and the unfinished visitor and porch work predate this pass. Preserve them. Never stage or undo someone else's edits. The original cat files from this worktree are in `shots/smokey/source/`, with comparison views under `shots/smokey/before/`. Snapshots in `shots/smokey/checkpoints/` are local. They include G10 shader calls and may include concurrent work in shared files. For follow-up edits work from the current source.

**Current state.** Checkpoint `shots/smokey/checkpoints/12_foreleg` changes only the foreleg weights from 11. The ribs share more of the bend, the inner foreleg moves with the elbow and the paw stays on its original bones. The dark bald patch under the tucked foreleg is gone in the matched side views. Compare `shots/smokey/compare.html#arm` with 11, `#thigh` with 10 and `#shoulder` with 08. Checked 24 views, 11 links, the slider and phone layout. `Smokey.mp4` is the gaze study from 08. `tkstudio` passed 26 checks. All 50,019 points have normalized weights, with no black pixels, a 2.07 s build and a 0.18 s reload. The Radeon RX 6800 XT took 1.93 ms close and 0.84 ms in play at 1440p. `tkboot` passed 124 startup steps. `house5` and `detail5` are earlier lighting and portrait checks. The old Godot shutdown warnings remain.

**Files and checks.** The mesh comes from `game/shaders/cat/shape.gdshaderinc` in millimetres. `marks.gdshaderinc` and `eye_shape.gdshaderinc` are shared with surface shaders. CatBodyMake and CatBodyFace cache the mesh source. On the live bench reload the changed includes, then `src/cat/cat_body_face.gd` and `src/cat/cat_body_make.gd` in that order, then rebuild the body. A changed material alone can still be on an old mesh. Use the project checks with Git Bash from the root.

```bash
SHOT_DIR="$PWD/shots/smokey/catportrait" TAG=catportrait bash tools/gd.sh 420 --resolution 1600x900 -- --mods=core --auto=t_cat_portrait --poses --hero --perf
QUIET=1 TAG=catstudio bash tools/gd.sh 210 --resolution 1920x1080 -- --mods=core --auto=t_cat_studio
TAG=catlooks bash tools/gd.sh 280 --resolution 1280x720 -- --auto=t_cat_looks --name=smokey
bash tools/check.sh
BLIND=1 TAG=catboot bash tools/gd.sh 120 -- --auto=t_boot --ui --mind
```

**Next steps**

1. `QUIET=1 BLIND=1 FPS=240 SHOT_DIR="$PWD/shots/smokey/test" TAG=test bash tools/gd.sh 520 --resolution 960x540 -- --mods=core,cat --auto=t_motion --film=none --pops` passed all 29 checks on the warm cache (`tkmotion`, motion 0.35 ms average and 0.64 ms at the 95th percentile). Use the project queue for all tests. The original and 08 had the same seven gait failures at 60 Hz. Preserve test tolerances. Floor overlap is still 3 mm in loaf and 5 mm in curl. In side rest the lowest point went from 3 to 4 mm below the floor.
2. See `tkpose/motion` and `tkwalk/motion` for the animated cat. `shoulder-rig/game/tests/t_tuck_final.gd` replays the same bones on the candidate meshes, including five frames settling into loaf. Its diagnostic renders hide guard hairs and color skin red and fur blue. In `tuck7` compare `uBase` (11) with `ucInset` (12). The three elbow crops went from 4,513, 5,707 and 4,066 bare pixels to zero. The low rear view still has a small crease. Check the sharper wrist in an extreme stalk and inspect the lip corners in a wide yawn next. Do not copy the scratch project back.
3. Use `godot-procedural-character` and `session-handoff`. The first skill was saved locally with a catalog copy in `shots/smokey/toolkit`. No connected tool can update the user's existing online catalog. The skill now covers how to measure resting skin and isolate a small part of a shared mesh. No user questions pending. Wait for the shared queue. Preserve the other handoffs.

---

# Handoff: Housecat (25 December 2026, 13:00, written by the lead)

**Play it in the browser: https://housecat-game.netlify.app** (public, still without the porch and without sound; the code stays private at `github.com/Mythicool/housecat`). A better page is finished and tested, see "Open questions". Windows build: `build/Housecat/Housecat.exe` (`9c22d99`, 08:55, with the porch, without doors and visitors).

The project lives in `F:\CLAUDE PROJECTS\housecat`. `D:\CLAUDE PROJECTS\housecat` is only a link to it: never delete it with a recursive command.

## Next 3 steps
1. **Three builders have run since 12:32** as agents inside of the lead session ("Extra agents setup"): `g14` (the deed to the house), `g12` (the other cat), `g13` (things in the walls, nine lives). Orders: their briefs and `docs/briefs/DAY.md`. When that session has ended: `git log`, then STATE in each brief says how far they came. Files without a commit in `game/src/goat/deed`, `rival`, `ghosts` are theirs: read them, finish them, commit them with `bash tools/ci.sh`. The app refuses to start sessions in a turn that did not begin with a message from the user, so start fresh sessions `g14`, `g12`, `g13` at the next message of the user, `context: fresh`, `use_worktree: false`.
2. **Speed in the evening, the most important fault.** The cat runs through living room, hall and kitchen at 19:00 (2560x1440, RX 6800 XT, alone on the card): `cb679fb` (05:04) 86 pictures per second, slowest tenth 59, 899 draws, 8.1 million triangles. `b8892b2` (12:46) 46, slowest tenth 35, 2277 draws, 25.6 million. Cause not known. A workflow searches, repairs and checks it since 13:03 (run `wf_7c69cd8d-5ec`, script in the session folder `workflows/scripts/`, notes in `shots/lead/speed_notes_*.md`). **No new Windows build before this is repaired.** Count triangles on the HP: `TREE=<commit> WIN=1 SIZE=320x180 SECS=170 bash tools/hp.sh piece --mind < shots/lead/run_piece.gd`. Measure here: `build/lead_new` and `build/lead_old` are ready, the command stands in the workflow script (`QUIET=1`, `--auto=t_run_speed`).
3. **When the builders are done:** `TREE=HEAD bash tools/hp.sh < tools/desk_all.txt`, then `bash tools/export.sh && LIMIT=240 bash tools/play_build.sh` for a new Windows build. Then the magpie of the porch, and a new round of ideas.

## Who works now
- The lead with the three agents above.
- The user's own Codex chats in the same folder: interiors and garden (sections above, T05j is committed), the look of the cat (T02r, open changes in `game/src/cat/cat_body*`, `cat_motion_face.gd`, `cat_motion_poses.gd`, `game/shaders/cat/`). Never edit, stage, reset, clean or stash their files, do not stop their tests.
- Codex has 12 percent of its week left until 26 December, 15:50. Those chats need it, so give Codex nothing else.

## Goal
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets." Then: "continue to add features that are fun to play. somewhat like Goat Simulator but for cats." Then: "push this project to github and make it playable online." Then: "continue the development of the main game. enlist gemini and codex and yourself to get it done. start new sessions for each new task." All words of the user and the decisions made for them: `docs/HOW_WE_WORK.md`.

## Current state
- Doors (the liquid cat), visitors (plumber and guest), the porch, the browser version with porch and sound: done and committed. Proof on the second computer, 12:18: all scripts, start, doors 71 checks, visitors 140, porch 195, leaving the game three times.
- The 16 repairs of the review are committed (`631717d`, `f36fb63`), with one addition: a part of a life that cannot be saved is left out, and the rest is saved and still loads.
- The cat sees the top of the wardrobe again, and still jumps into an open drawer (`5cba51a`, `b8892b2`).
- Old tests: what is still red stands in `docs/reviews/hp_r3.md`, seven of the ten entries are repaired. The parts that need a window were played here: replay 1, 3, 4, 5, 6 green, shadows, coat, sound, human green, `replay2` has one red check ("0.8 moment produced a textured film").
- `main` is about 65 commits ahead of GitHub, `browser` 39. Nothing was pushed or published.

## Decisions of this session
- The three builders run as agents, because the app refuses new sessions while the user is on Remote Control and has not begun the turn.
- The repairs of the review were committed by the lead after 16 green runs. The sessions that made them had left them open.
- A part of a life that does not fit `Save.MORE` is left out with a warning, the rest is saved. Refusing the whole life would cost the player more.
- Codex gets no jobs until its week is renewed. The guard in `~/.claude/skills/codex-delegate/delegate.mjs` reads the new format of the limit again.
- No assets: everything is code. Skills used: session-handoff, workflow-authoring.

## Known errors (exact text)
- `The 'gpt-6.3-astra' model is not supported when using Codex with a ChatGPT account.`: Codex was started without a model. Use `codex-delegate` with a tier, or `-m gpt-6-astra`.
- `(a body was missing in the cache: once more, with a window)` in a log of the HP: normal after somebody has changed the shape of the cat.
- `Not started: The user is working over Remote Control, and this turn didn't begin with a message from them`: a session can only be started in a turn that the user has begun.
- All others: `docs/HOW_WE_WORK.md`, section "Known errors".

## Run and test (Git Bash, from the project folder)
```
bash tools/hp.sh <<< check                                                       # all scripts, on the HP
TREE=HEAD bash tools/hp.sh <<< "boot 240 --auto=t_boot --ui --mind"              # the last commit starts
WITH="src/goat/porch tests/t_porch.gd" bash tools/hp.sh < shots/h6/hp_full.txt   # the whole porch and its neighbours
bash tools/ci.sh "what is new" path path                                         # commits only these paths, never what others have staged
bash tools/export.sh && LIMIT=240 bash tools/play_build.sh                       # Windows build, here
```

## Files
`docs/DESIGN.md` what the game is. `docs/ARCHITECTURE.md` how the parts fit. `docs/HOW_WE_WORK.md` words of the user, rules of this PC, known errors. `docs/TASKS.md` the board. `docs/LOG.md` the diary. `docs/briefs/` one brief for each task, `COMMON.md` for all, `DAY.md` who works on what today. `game/src/goat/` the nonsense layer. `game/tests/` one test for each part. The review: `REVIEW.md`, `FIXES.md`.

## Open questions for the user
1. Publish the browser version with porch and sound? One command in `browser/`: `bash tools/publish_web.sh build/web`.
2. Push `main` and `browser` to the private GitHub repository? `bash tools/push.sh`.

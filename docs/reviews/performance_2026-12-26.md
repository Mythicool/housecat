# Speed and resource use: what costs what, and what to change first

26 December 2026. Measured on the working files of the release (on top of `f5a4f27`), Godot 4.7.2, RX 6800 XT, i7-2600K, 2560 x 1440, quality 2, cat and Robin in the picture.
All trials ran in a private copy (`build/copies/with_opt`). **This analysis changed no game file.** From 08:05 on, while the last trials ran, somebody else began to make several of these changes in the working tree (`snow_field.gdshader`, `stir_lamps.gd`, `resting_shadows.gd`, `mover_lamps.gd`, `quality.gd`, `ui.gd`, `main.gd`, `t_live.gd`, `turn.py`, `check.sh`, two new tests, an export test in `shots/pc13_*`). It was not this session and no other Claude session in the app. Look at `git diff` before you begin any of them. "Proven" means that the change was made in the copy and measured. "Measured" means that the cost was measured, but the change was not built. "Estimate" is a judgement.

## The short version

1. **One line without any visible effect costs 3.9 GB of memory and 20 seconds of every start.** Remove `SSS_STRENGTH = 0.0;` in `game/shaders/goat/snow_field.gdshader:188`. Proven.
2. **More than half of all script time is bookkeeping for the cheap shadows.** Three small changes in `stir_lamps.gd`, `resting_shadows.gd` and `mover_lamps.gd`.
3. **The graphics card spends its time on soft shadow filtering, edge smoothing and lamp shadows**, not on the bounce light, the fog or the mirror images.
4. **The game never slows down when nobody plays.** Title, pause and a hidden window all draw at full speed.
5. **The recorded start time is wrong.** It says 20 s, a person waits 73 to 97 s.

## Where a picture spends its time

| View (cat and Robin there) | Pictures per second | Card, ms | Drawing on the processor, ms | Draws (shadows) | Million triangles (shadows) |
|---|---:|---:|---:|---:|---:|
| Office 19:00 | 37 | 16.1 | 9.0 | 1716 (586) | 8.6 (4.4) |
| Living room 19:00 | 43 | 16.3 | 7.1 | 1402 (809) | 11.0 (7.5) |
| Kitchen 19:00 | 47 | 15.2 | 7.1 | 2108 (859) | 11.0 (6.7) |
| Bedroom 19:00 | 59 | 10.6 | 5.0 | 1011 (175) | 3.5 (0.7) |
| Bath 19:00 | 59 | 11.1 | 5.0 | 1009 (470) | 6.0 (3.7) |
| Hall 19:00 | 62 | 13.1 | 4.3 | 1147 (567) | 8.1 (4.9) |
| Utility 19:00 | 66 | 10.1 | 4.5 | 1090 (621) | 7.1 (5.0) |
| Living room 13:00 | 50 | 13.2 | 5.1 | 1275 (678) | 9.0 (5.6) |
| Kitchen 13:00 | 52 | 13.1 | 6.5 | 2211 (956) | 10.8 (6.4) |
| Office 13:00 | 65 | 10.7 | 4.5 | 1626 (745) | 9.2 (5.4) |
| Garden, looking home 10:00 | 46 | 13.8 | 6.2 | 2111 | 10.2 |

The target is 60. These numbers already include fix 1. One run each with 1.6 s for each room, other programs used about a third of the processor, so read them as plus or minus 10 percent.
**Both sides are the limit.** A picture in the living room takes about 18 ms on the processor (6 scripts, 1 physics scripts, 5 to 9 drawing, the rest engine) while the card needs 11 to 16 ms. Work on one side alone does not reach 60 everywhere.

### Graphics card, living room 19:00 (best of 30 pictures, whole picture 11.1 ms)

| Part switched off | Saves, ms |
|---|---:|
| Picture at 77 percent size, no other change | 2.6 |
| Soft shadow filter 3 -> 1 | 2.6 |
| Edge smoothing (MSAA 4x -> none), 4x -> 2x saves 1.0 | 2.4 |
| All lamp shadows | 2.3 |
| The cat (loose hairs 0.8, coat layers 0.5) | 1.8 |
| Shadows of sun and moon | 1.1 |
| The garden behind the windows | 1.0 |
| Bounce light lookups in the materials | 0.9 |
| Loose things | 0.7 |
| Glow 0.6, light beams 0.5, corner shade 0.4, mirror images 0.35, dust 0.3, Robin 0.3 | 2.4 together |

By pass: opaque 5 to 7 ms, depth 2 ms (4.4 in the garden), transparent 0.2 to 1.4, lamp shadows 0.5 to 2.5, SSR 0.4.

### Scripts, living room 19:00: 5.7 ms in every picture and 1.0 ms in every tick

| Script | ms | Why |
|---|---:|---|
| `room_shadows.gd` | 1.52 | 0.43 looks at 12 of 394 loose things, 0.04 asks one lamp. The rest is `StirLamps`: 56 things that lie still ask again and again which lamps light them, with rays |
| `mover_lamps.gd` | 0.80 | 0.4 for each mover, also for the robot vacuum in its dock and for the garden mice that are hidden |
| `resting_shadows.gd` | 0.74 | asks all 331 things in every picture if they still lie there. 3 of 387 were awake |
| `cat_motion.gd`, `human_motion.gd` | 0.87 | real work |
| `light.gd` | 0.36 | works through its lamps and the bounce light in every picture |
| `cat.gd` (tick), `cat_camera.gd`, `hud.gd`, `sfx.gd`, `cat_body.gd` | 1.03 | real work |
| 94 others | 1.4 | none above 0.1 |

## Memory and start

| | As released | Without the one line |
|---|---:|---:|
| Memory that Windows must promise | 8.4 GB | 4.5 GB |
| Real memory in use | 6.1 GB | 2.5 GB |
| Shader programs loaded for the 3D picture | 2,700 and more | 1,056 |
| The picture after "Letting it snow on the porch" | 20 s | 0.1 s |
| Start until ready (editor build, different window sizes) | 97 s | 73 to 80 s |

**Why one line does that.** The engine sees that a shader writes `SSS_STRENGTH`, whatever the value is. It then switches on its "advanced" group of shader variants for the whole game, loads every shader again with 20 instead of 8 variants (11 ms and about 2 MB each), and draws an extra picture for the light under the surface. It is the only shader that does this. The finished `Housecat.exe` does the same: 25 s to 46 s of its start went into it, and my guard then had to stop it, because this PC had only 0.7 GB left to promise. This is the likely reason for the seven minutes of the release test and for programs that crashed beside the game.

**The rest of the start** (editor build): 36 to 41 s before the first step, because `Sfx` as an autoload pulls in nearly all 576 scripts, which the engine reads and translates on one core. In the release program the same takes 9.6 s. Then "Putting mugs too close to the edge" (387 things built one after the other, 4.5 to 6.6 s) and about 8 s for the first loading of shaders.
**The boot log does not see the waiting.** `main.gd` counts only the steps, not the pictures between them. So `t_boot` said 20 to 27 s while 73 to 97 s went by.

**Graphics memory** 1.9 GB (2.5 GB before): 1.35 GB textures, 0.5 GB meshes. 596 MB are the 39 tiled texture sets without compression. The three cats have 853,000 triangles each, two of them are nearly always hidden. **No mesh has coarser versions for the distance** (LOD), so the fir tree in the living room draws 562,000 triangles from any distance.

**Disk.** `user://cache/sound` 710 MB (six old versions of 118 MB, `Keep.OTHERS`), cat and people 207 MB, pipelines 121 MB, 176 forgotten folders `album_test_*` and `replay_test_*`. In the project: `shots/` 4.6 GB, `build/archive` 1 GB.

## What to do, in this order

| # | Change | Gain | Proof | Work | Risk |
|---|---|---|---|---|---|
| 1 | Delete `SSS_STRENGTH = 0.0;`, and let `tools/check.sh` refuse `SSS_`, `TAA` and the like | 3.9 GB and about 20 s of every start. The effect on the frame rate in the garden is **not measured**: the released version reached my memory guard before the garden was ready, twice | proven | minutes | none, the value was zero |
| 2 | `StirLamps`: ask for a thing that lies only when it is laid down, or when a lamp or a door changes | together with 3 and 4 about 75 percent of these three scripts, that is about 2.3 of 5.7 ms in every picture (trial, see below) | trial | small | the shadow of a new thing could miss a lamp, `t_shadows --only=masks` tests that |
| 3 | `RestingShadows`: watch only things that are awake (`sleeping_state_changed`), look through the others slowly | in 2 | trial | small | a thing in a hand is not awake, so `claim` and `carried` must tell too |
| 4 | `MoverLamps`: skip hidden movers and those that stand still | in 2 | trial | small | lamps that are switched must wake it |
| 5 | Limits when nobody plays: 30 pictures per second in title and pause, 10 without focus, no 3D when minimised | most of the power use in these states | code read | small | none |
| 6 | Soft shadow filter 2 at quality "high", keep 3 for "ultra" | 1 to 2 ms of the card | 3 -> 1 measured: 2.6 ms | one number | softer edges change a little, compare pictures |
| 7 | Coarser meshes for shadows and distance: LODs for fir tree, porch, Robin, rug, counters, sofa. Not for the merged room shadows (light leaks, see `ShadowCells`) | 1 to 2 ms of the card, 1 ms of the processor | estimate | medium | the lesson of T15: shadow LODs follow the eye, not the lamp |
| 8 | MSAA 2x at "high", or let the player choose | 1.0 ms | measured | one number | thin branches flicker more |
| 9 | Low and medium quality: FSR 1 or plain scaling instead of FSR 2 | the same 3.9 GB. FSR 2 needs the same "advanced" group: at quality 1 the engine loaded 1,140 extra variants, also with fix 1 in place. So today the settings for weak computers need the most memory | proven | small | edges less smooth, so test MSAA 2x with it |
| 10 | Load the two spare cats (`SecondCat`, `WindowDuel`) only when they are needed, or let them share one mesh. `CatBodyMake.parts()` builds new meshes for every cat | not known, measure first | code read | medium | first appearance must load in the background |
| 11 | Compress the 39 texture sets on the card (BC7 and BC5) | about 450 MB of graphics memory | calculated | medium | fine grain, check wood and plaster |
| 12 | Start: count the pictures between the steps in `main.gd`, then load `Sfx` recipes and the nonsense layer in a thread | honest numbers, up to 9 s in the release | measured | medium | order of the modules |
| 13 | Export scripts as binary tokens (`script_export_mode=2`) | at most a part of the 9.6 s that the scripts take in the release. **Not measured**: the release program printed nothing in my first try, and I gave up the second one to free the test queue | open | one number | error texts of the release have no source lines |
| 14 | Keep one old sound bank instead of six, clear `album_test_*` and `replay_test_*` when a test ends | 0.6 GB on C: | measured | small | sessions of different versions make their sounds again |

With 1 to 6 I expect the evening rooms at 50 to 70 pictures per second and the garden at 60 (estimate). The office and the kitchen need 7 as well: they are limited by the number of draws.

**The trial of 2, 3 and 4.** Old and new files ran one after the other without a window (`t_optscripts`). The three scripts took 24.6 ms before and 3.1 ms after. The computer was about twice as busy in the first run: eight scripts that were not changed took 11.9 and 6.0 ms. Scaled by that, 12.4 ms became 3.1 ms. One run each. The trial files (`build/copies/with_opt/proto/`) only prove the gain. They have **not** passed `t_shadows`, and a thing that is picked up may leave its shadow behind for up to 0.13 s.

### Not worth the work now
- Bounce light (0.6 ms and 0.9 ms of lookups), fog, corner shade, mirror images, dust: already cheap.
- Lamp visibility between rooms (`_ask_lamp`, 0.04 ms): I suspected it, the measurement says no.
- A render thread of its own (`--render-thread separate`): it could take 5 to 9 ms off the main thread, but the bounce light, the textures and the sounds call the graphics card from the main thread and would have to be rebuilt. Look at it only when 60 is not reached with the list above.

## Faults of the tools that hide such things
- `tools/turn.py` plans 2.9 GB for a game with a window. It is 8.4 GB now, 4.5 GB after fix 1.
- A live bench with `QUIET=1` never runs a piece: `t_live.gd` waits for the quiet place that the bench itself holds.
- While `t_cost` switched parts off, one single picture took about four minutes. Most likely that was the change of MSAA, because all shader programs are then made again (not separated from the other switches). A player who changes the quality in the menu may see the same freeze, so test that. Better: "after the next start", or the loading page.
- `--extra-gpu-memory-tracking` ends the game at once on this driver (exit 127).

## How it was measured
`t_cost.compare` for the parts, `--gpu-profile` for the passes, own scripts for the rooms, for each script and for each start-up step, `--verbose` with a time stamp on every line for the start. The scripts lie in `build/copies/with_opt/game/tests/opt_prof.gd`, `t_optyard.gd` and `t_optscripts.gd`.

# The Under: state of 27 December 2026, 06:10

Everything below the first line of dashes is older and partly out of date.

## Goal
A finished second place "of the same quality of the game currently", made only of new files. All twelve parts are there and committed. Open: the quality of the pictures, the speed, and the faults in `REVIEW.md`.

## Who does what
- **Codex** (four chats of the user, since 26 December 21:42): "Iterate and improve the visual quality and detail fidelity in the newly added area The Under. Work until you are stopped". It owns the files of The Under now.
- **Claude**: only checks, commits and builds. The week of Claude is at 86 percent and renews on 28 December at 06:00. R1, R2, R3 and T9 have stopped and are not sent on, so that nobody writes into the files of Codex. T10 and T11 are done.
- **Finished on 27 December**: R1 (`2b07562`: the walk with keys only works from the sofa to the records in 38 s and to the crown in 37 s, a pincushion on the last step throws the cat up there), R3 (`340c74f 1f41592 3de9c2e`: velvet, ball of yarn with thread, bunny, small things). Not run since their last repair: `t_under_welcome --only=ball,clean`. Never run with the new cushion: `t_under_ways`, speed, ruler. `t_under_ways` once said that 1 of 66 values of the house differs after a visit and was cut off before it named it.
- "The Depot" is another place with its own lead and folders.

## Next 3 steps
1. **Faults**: `docs/under/REVIEW.md`, the ones that lose progress first (`life1` the program can freeze when it is closed soon after the title, `life2` a keepsake in the mouth is lost). Write `DONE` behind the title of what is repaired.
2. **Speed**: the first round of R2 (`91491c4 9315e37 a248f22 5b08154`) costs 3.5 ms of the card at 2560 x 1440 (arrival 7.8 to 11.3 ms, crown 7.5 to 11.2, east 9.2 to 12.6) and brought nothing in the blind marks. Look first at the FogVolume `Shafts`, the fog grid 192 x 128 (`air.gd`, `_lay_air`), the nine textures of `stone.gdshader`, `light()` in `cave_sun.gdshaderinc`. Limits: 100 pictures per second at the arrival, 105 crown, 80 east.
3. **Before a new build**: all scripts, `t_under_tour --ui --mind`, `t_under_all`, `t_under_look`, `t_under_ways` (the last two have not run since the new light), speed, the blind ruler `bash tools/under/blind.sh`. Commit, then `bash tools/under/export.sh` and `bash tools/under/play.sh`.

## Open changes in the folder, 27 December, 06:05
Mixed, so nobody should throw them away: second round of R2, never started by it (`cave.gdshaderinc stone.gdshader air_shafts.gdshader close.gd air.gd`), the velvet of R3, unfinished (`velvet* welcome/ overlook.gd t_under_welcome.gd`), broken things of T9 (`lost/pieces.gd heap.gd relics.gd`), coins, records and marble of R1, and the work of Codex in all parts.

## Known errors
- The program in `build/Housecat-Under` is the state of 37480dc. The Mac version (`build/mac26`) is the same state and has never run on a Mac.
- `speed vinyl: 115 fps, longest 155.0 ms`: most likely the engine stores its collection of graphics programs (`stalls1` in `REVIEW.md`).
- The first start of a program with a new name prepares all shaders and takes 5 to 8 minutes. A test with a time limit cuts it off, and it begins again.
- HP: at most three games at once (`JOBS=3`).

---

# The Under · Windows completion and Mac handoff · 26 December 2026

The user asked to finish Claude’s unfinished work, then start a new session and provide a macOS version. The dated lead notes below are historical. Do not resume gate jobs. T9, T10, T11 and the standalone integration are now present.

## Delivered Windows build

`build/Housecat-Under/Housecat.exe` and `build/Housecat-Under-Windows.zip` have been verified byte for byte. The executable SHA-256 is `086FF3F02697F44BEAA469D7111ADABAF4E099793C22EB2E7BEB7905EF04962F`. The previous foundation is in `build/final26/foundation`. The ordinary game has not been replaced. The complete packaged tour passed 48 checks and exited successfully, including 3,000 frames of random input. Two random jumps used the bellows, confirmed by the exit signal and landing point. The first tour test incorrectly treated going home that way as a failure. The final test requires that signal, re-enters and continues. See `crossing.log`. A repeat-visit count varied with the full UI and sound. A traced rerun had exactly 7,641 nodes and 390 loose things at both endpoints. The reduced-module run passed all 20 checks. The packaged process reported 23 ObjectDB instances at shutdown.

## Source of truth
- The exact Windows input is in `build/final26/ship/game` with project name **Housecat The Under** and main scene `res://under.tscn`. The original working tree includes unrelated, uncommitted improvements. The release uses them. HEAD omitted the new parts until 37480dc (26 December, 21:33). All 1,941 inputs matched `build/final26/revised.csv`. The prior manifest `ship.csv` predates only the test correction.
- For macOS, use a new staged copy of the same files without `.godot` or `override.cfg`. Keep all shaders, script UIDs and procedural synthesis. The ordinary Housecat executable, browser worktree and actual saves must stay separate. The Windows verification script in `build/final26/package.ps1` is local evidence of how the tree was staged.
- Check `game/src/under/start.gd` for first-launch save import. All 12 parts are discovered from the exported resources. Run `--auto=t_under_tour --ui --mind` on a real renderer. In tests use a disposable profile. Do not change user saves.
- Player controls and the way home are in [README](README.md). See [T9](briefs/T9.md), [T10](briefs/T10.md) and [T11](briefs/T11.md). No external assets were used.
- The Housecat verification skill gained a Windows Under section. Its reviewed offline artifact is in `build/final26/toolkit/housecat.html`. The installed toolkit generator targeted a separate Claude catalog and its artifact publishing tool is unavailable, so no online catalog was overwritten.

## Windows results and remaining limits

The release used the complete working tree, including staged and untracked game files. The timing pass on the packaged build at 2560 × 1440 High, Forward+ on the Radeon RX 6800 XT reported by Godot, gave 107 FPS at the overlook, 116 at the crown, 115 at the records, 139 at the dunes, 86 facing east and 88 in the storm. These are short, uncapped samples. The longest frame at the records was 155 ms. See `build/final26/finalcost.log`. No claim of sustained 60 FPS or Mac performance. The first trip needed nearly five minutes of startup even with some cached data. Later starts are quicker. Normal player profiles were not used to run the tests.

The scripts for reproducibility are in `build/final26`. `test.ps1` runs an editor test. `verify.ps1` uses the first test export. `tools/under/export.sh` builds only from committed files. The integrated test uses player input at the sofa and bellows, direct positioning between machines, and a controlled storm trigger. The separate storm test used jump and bite controls at the tassel. A continuous five-minute keyboard-only climb was not recorded.

## Editor checks
The project check passed 712 scripts. The normal full game boot passed seven checks. The sofa-to-storm trip passed 38. The lost-item tests passed 59 and the home-only retest passed 24. Sound passed 40, then 12 on cache reuse. The two integration regressions passed 12 and nine. The first failed storm cases were repaired and the rerun passed 16. See the raw logs in `build/final26`. Editor shutdown reported ObjectDB warnings. The isolated lifetime test for the storm timeline passed.

---

# The Under: handoff of the lead, 26 December 2026, 14:55

The root `HANDOFF.md`, `docs/LOG.md` and `docs/TASKS.md` hold open changes of the user's Codex chats. Do not write there. This file is the handoff of the Under.

## Goal
The user, word for word: "im developing the game in codex currently. don't change any of the existing code. you are to orchestrate the build of a new second location for the cats the play in. it should be a made up place that is specifically for the cat to play around and do fun events that are unique to the game. plan with gemini with its appropriate model and then execute the plan in small chunks using fresh sessions for each task. it should be of the same quality of the game currently. everything is code, no assets."
Read as: a finished place with new events, made only of new files, started as a program of its own, until the user decides whether the normal game gets it too.

## Next 3 steps
1. Read `docs/under/LEAD.md` (how the lead works, what eats context). `bash tools/under/gate.sh show`, `git log --oneline --grep "The Under" -12`, then `bash tools/under/watch.sh <HH:MM>` in the background: the next renewal of the five-hour limit plus seven minutes (13:07, then 18:07). A task under "run" whose session no longer works (`get_session`) was stopped by the limit: `SendMessage` to its id below: "Go on from STATE in your brief."
2. After each task that is done: STATE of its brief, its pictures, `guard.sh`, then good, faults, or an order (see `LEAD.md`). At the start of wave two and three: all parts together once.
3. After T12: play `build/Housecat-Under/Housecat.exe` once, `bash tools/under/guard.sh`, report to the user with the open question below. Then `publish-toolkit` (the skill `elite-plan-parallel-build` has a new part 12) and one lesson for the agent board about the gates.

## Current state
- **The foundation is done and accepted** (T0a, T0b): ways in and out, hall, light, giant things. 134 pictures per second at 2560 x 1440. Diary of the lead: `docs/under/LOG.md`.
- **Waves one and two are built** (T1 to T8). Accepted: T1 to T5, T8, the bunnies of T7. T6 (dunes, organ) is done but not looked at yet by the lead. T7 repairs the open flank of the sleeper. Verdicts: `docs/under/LOG.md`.
- **Wave three** (T9 T10 T11) runs since 14:51, **R1** works on its order as a fifth builder outside of the gate. T12 begins by itself when T1 to T11 are done. **R2** has a written order that is not open (measure the time to build first), **R3** has none.
- The five-hour limit was at 80 percent at 14:51 and renews at 18:00. Whoever is under "run" then and idle (R1 and T7 too) needs "Go on from STATE in your brief."
- **Memory is short on both computers.** Here C: had 1.1 GB free, the page file has grown (it shrinks at a restart), every open session holds about ten helper programs, only archiving ends them, and that needs the yes of the user. The HP restarted at 14:37 with five games at once: everybody uses `JOBS=3` now.
- Nothing was pushed or published.
- **A program of its own**: `bash tools/under/export.sh` builds `build/Housecat-Under/Housecat.exe` from the last commit in 90 s, `bash tools/under/play.sh` plays a test in it. It has its own folder for lives, the reason stands in the brief of T12. Its very first start prepares all shaders and takes minutes, do not cut it off.
- Two lead sessions that should wait for a handover were refused by the auto mode of the app. So the user starts each next lead.
- The old lead session "Second cat play location" (`local_feb5e30c-135e-4ffd-a0f7-89248fc36f45`) has handed over and does nothing more.

## Seen by the lead, not ordered yet
- Next thing to do after the renewal: `t_under_all --only=look,clean` with all parts (see `LEAD.md`), look at the dunes, count draws.
- The top of the bookcase (T3) is a bare board of pinkish wood without dust.
- Ideas for R3: a tour from the height of the cat through all finished zones, close up, by somebody who only looks for what is fake; the eye seen from the crown; does one see that the reel of yarn leads to the metronome.

## Sessions
| Task | Session | Waits for |
|---|---|---|
| T0a ways in and out | `local_461a3008-2ba3-44a5-80bc-87be24f78313` | done |
| T0b sky, light, giant things | `local_b60e81bb-9a79-4b26-96ef-eb01815a65bc` | done |
| T1 spire and bridge | `local_dc35af83-d447-4596-990c-277110993f04` | done |
| T3 cliffs and scale | `local_bdbc468c-ffa5-4b75-aee3-ecd298864dbb` | done |
| T4 records | `local_cdc984be-8f4b-47cf-9bc6-0dac74eba275` | done |
| T5 dust and sneeze | `local_e39f1d1a-746c-45db-9d23-56a4b2f118fd` | done |
| T2 metronome | `local_f674dec7-ee90-4a52-98e4-ae51bb9d0b74` | done |
| T6 dunes and organ | `local_fd799431-03ea-47f0-9939-610f76a45286` | done |
| T7 bunnies and sleeper | `local_65446968-6334-43e1-9bc4-de720e704e23` | repairs the sleeper |
| T8 the house above | `local_1d6ef024-df8e-4609-be8d-594274f6d8df` | done |
| T9 lost and home | `local_173f5bcd-6088-4248-8593-d0cf5ac5b39a` | runs |
| T10 sound | `local_574b0b12-2202-4487-9e0d-c1c8ebdf1fe5` | runs |
| T11 the great suck | `local_1c19fd18-6464-4cc9-930b-03527375417b` | runs |
| R1 R2 R3 spare builders | `local_de7cc65d-91c4-425c-bfeb-a73780d5a5a6` `local_b2359055-2aed-4744-b153-1683d04ef7f2` `local_a5381ebc-c10b-41a5-9bd3-dfb2cbccae1b` | an order of the lead |
| T12 all together, build | `local_d86f711b-5cf2-420a-85d4-265172ca4168` | all |

## Answers and wishes of the user
No question was put to the user, because `CLAUDE.md` says "Work alone". What they said is above. What was chosen for them: the place (the hall below the sofa), its name, an own program instead of a change in the old game, commits on `main` with new files only, no push.

## Decisions
- No old file changes. `tools/under/guard.sh` checks each commit. No `class_name` in new files. The start hooks in from outside, because the last commit and Codex' open version of `main.gd` differ.
- Gemini 4 Carbon (High) planned (strongest model of Google for planning), Neon (XHigh) audited the old code. The second round, joining Gemini's plan with the idea of the lead, did not come: the allowance ran out at 10:20. The lead joined them alone. Builders judge pictures without Gemini until about 14:55.
- The place lies at x 18 to 54 beside the house, because `Cat._stay_safe` carries the cat home beyond 60 m.
- All sessions were started at once, because with Remote Control the app starts new ones only in a turn that the user has begun. The gate keeps the order.

## Run and test
```
bash tools/under/gate.sh show                                      # who runs, who waits
bash tools/under/guard.sh                                          # no old file touched, no asset, no class_name
WITH="src/under shaders/under tests/under_bench.gd tests/t_under_ways.gd" bash tools/hp.sh <<< "u1 150 --auto=t_under_ways --mods=core,gen,house,props,cat"
```
The game with the place starts with the scene `res://under.tscn` instead of the normal one.

## Files
`game/under.tscn`, `game/src/under/` (`under.gd` the place, `away.gd` the sleeping house, `way_in.gd`, `way_out.gd`, `air.gd` light, `shell.gd` hall, `giant.gd` big things, `parts/` one file for each task), `game/shaders/under/`, `game/tests/under_bench.gd`, `game/tests/t_under_*.gd`, `tools/under/`, `docs/under/gemini/` (whole plan and audit). Pictures: `shots/under/` (not in git).

## Assets
None, and none are allowed. No `CREDITS.md` needed.

## Skills
Used: `elite-plan-parallel-build`, `session-handoff`. Extended: `elite-plan-parallel-build`, part 12 (gates, traps of the Gemini tool). Not yet on the toolkit page.

## Open question for the user (ask it at the end, not before)
May one word (`"under"`) be added to a list in the old code, so that the normal game has the place too?

## Known errors (exact text)
- `agy: no output produced — a tool required the "read_file" permission that headless mode cannot prompt for`: the folder for Gemini lay inside of the git project. Use a scratch folder outside.
- `error: Individual quota reached. Please upgrade your subscription to increase your limits. Resets in 4h30m18s.`: Gemini, 10:20.
- `The cat was lost at (200.0, 0.0, 0.0) and is back at (-2.2, 0.016667, 1.6)`: a place further away than 60 m.

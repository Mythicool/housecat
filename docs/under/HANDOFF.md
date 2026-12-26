# The Under: handoff of the lead, 26 December 2026, 10:55

The root `HANDOFF.md`, `docs/LOG.md` and `docs/TASKS.md` hold open changes of the user's Codex chats. Do not write there. This file is the handoff of the Under.

## Goal
The user, word for word: "im developing the game in codex currently. don't change any of the existing code. you are to orchestrate the build of a new second location for the cats the play in. it should be a made up place that is specifically for the cat to play around and do fun events that are unique to the game. plan with gemini with its appropriate model and then execute the plan in small chunks using fresh sessions for each task. it should be of the same quality of the game currently. everything is code, no assets."
Read as: a finished place with new events, made only of new files, started as a program of its own, until the user decides whether the normal game gets it too.

## Next 3 steps
1. `bash tools/under/gate.sh show` and `git log --oneline --grep "The Under" -20`. The line runs by itself. A task under "run" whose session no longer works (`list_sessions`) was stopped by the usage limit: `SendMessage` to its id below: "Go on from STATE in your brief." The five-hour limit renews at 13:00.
2. When T0a and T0b are done: look at `shots/under/look_*.jpg`, `film_in.jpg`, `film_out.jpg`. Something wrong with the foundation: `bash tools/under/gate.sh hold`, message to the session, then `gate.sh go`. After each later task: its pictures, its last message, `docs/under/WISHES.md`.
3. After T12: start `build/Housecat-Under/Housecat.exe` once, `bash tools/under/guard.sh`, report to the user with the open question below. Then `publish-toolkit` (the skill `elite-plan-parallel-build` has a new part 12) and one lesson for the agent board about the gates.

## Current state
- **Planned**: `PLAN.md` (eight things to do, twelve tasks after the foundation), `CONTRACTS.md`, `COMMON.md`, a brief for each task in `briefs/`.
- **T0a** (ways in and out): frame, sleeping house, way in and way out are committed (`8e5316e`, `fc48383`), open changes in its files, tests still running. **T0b** (sky, light, giant things): `giant.gd` committed (`9c13e79`), hall and light in work. `look_sky.jpg` is very good: golden light through cracks between giant boards, cobwebs, old bricks.
- **Twelve sessions wait** at the gate and begin by themselves, at most four at once. Nothing is playable for the user yet. Nothing was pushed or published.
- Usage of Claude at 10:52: 42 percent of the five hours, 33 percent of the week. Wave one will reach the limit at about 13:00.
- The old lead session "Second cat play location" (`local_feb5e30c-135e-4ffd-a0f7-89248fc36f45`) has a timer at 13:07 that sends stopped sessions on. Do not archive it before.

## Sessions
| Task | Session | Waits for |
|---|---|---|
| T0a ways in and out | `local_461a3008-2ba3-44a5-80bc-87be24f78313` | runs |
| T0b sky, light, giant things | `local_b60e81bb-9a79-4b26-96ef-eb01815a65bc` | runs |
| T1 spire and bridge | `local_dc35af83-d447-4596-990c-277110993f04` | T0a T0b |
| T3 cliffs and scale | `local_bdbc468c-ffa5-4b75-aee3-ecd298864dbb` | T0a T0b |
| T4 records | `local_cdc984be-8f4b-47cf-9bc6-0dac74eba275` | T0a T0b |
| T5 dust and sneeze | `local_e39f1d1a-746c-45db-9d23-56a4b2f118fd` | T0a T0b |
| T2 metronome | `local_f674dec7-ee90-4a52-98e4-ae51bb9d0b74` | T1 |
| T6 dunes and organ | `local_fd799431-03ea-47f0-9939-610f76a45286` | T3 |
| T7 bunnies and sleeper | `local_65446968-6334-43e1-9bc4-de720e704e23` | T3 T4 |
| T8 the house above | `local_1d6ef024-df8e-4609-be8d-594274f6d8df` | T5 |
| T9 lost and home | `local_173f5bcd-6088-4248-8593-d0cf5ac5b39a` | T1 T3 T4 T6 |
| T10 sound | `local_574b0b12-2202-4487-9e0d-c1c8ebdf1fe5` | T2 T4 T6 T8 |
| T11 the great suck | `local_1c19fd18-6464-4cc9-930b-03527375417b` | T1 T5 T7 T8 |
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

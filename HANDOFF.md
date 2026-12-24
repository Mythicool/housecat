# Handoff: Housecat (written 2026-12-24, 16:20, near the end of a five-hour window that renews at 19:30)

## Goal
In the words of the user: "Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets. I am going to bed, you should continue to iterate, expand, and refine this project until told to stop. chunk work into smaller tasks and work in new sessions for every separate task. whenever you feel it would be most helpful have gemini or codex review the project"
Newest wish (2026-12-24): "OK great, continue to add features that are fun to play. somewhat like Goat Simulator but for cats. only claude agents for work, do you planning with the elite models for gemini and codex."
What that means: a Godot 4.7.2 game for Windows. The house stays real, and the cat stops being reasonable. Rules: `CLAUDE.md`.

## What the user said (keep to it)
- "you are a master orchestrator and pllaner as well". The main session plans, starts agents, checks and joins their work.
- "dont stop burn till 100, but write a handoff for me to switch claude accounts ay 92%", of the **five-hour** limit, not the weekly one.
- 2026-12-24, 15:45: "get some more agents working, lets burn about 30%-40% faster". So about ten Claude agents at once.
- 2026-12-24, 15:50: "**push the tests to gemini and codex**". So the Claude agents build, and the test desk (`tools/desk.sh`, `tools/desk_run.sh`, see "Test desk" in `docs/briefs/COMMON.md`) plays the tests, lets Codex write tests and explain what is red, and lets Gemini judge the films.
- Before that: "only claude agents for work, do you planning with the elite models for gemini and codex."
- "Everything should be in code, no assets", said twice: no image, sound, model or font file in the project.
- No questions were put to the user. These answers were chosen for them, and all can be changed:

| Question | Answer in use |
|---|---|
| Where it runs | Windows game on this PC, started by a double-click |
| View | Low camera behind the cat, a key for the cat's own eyes |
| Look | Described in words in `docs/DESIGN.md`. The user wants no pictures in the project at all, not even as references |
| House | One floor, seven rooms, snowy December with a fir tree |
| Who lives there | One human, Robin, works from home. Speech is babble, subtitles show what a cat understands |
| Goals | Free roaming with daily wishes and big plans. Nobody dies, no fail screen |
| Length of a day | 24 minutes, naps make time fly |
| "No assets" | Said twice by the user: everything is code, no image, sound, model or font file anywhere in the project. Results made by the code may be kept on disk |

## Decisions of the nonsense layer
The plan is `docs/plans/G_PLAN.md`. It joins four plans (Codex GPT-6-Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude) that lie beside it. The important ones:
- One real body for the limp cat, no chain of joints: joints explode, and the fur follows the bones.
- Turning over in the air is only drawn, so exact jumps stay exact.
- A bad landing is a trick of its own. Nothing is ever punished, nobody is hurt.
- Every package owns its files. Packages talk through `Bus` signals and `cat.launch flop ride`.

## Current state
- **The game, rounds one and two of the nonsense (G0 to G8) and the first ten minutes (P1) are done.** Every known bug of the reviews is repaired.
- **Session `228c7ddb-3a15-49b5-a1a2-0908a09d5287` directs these agents** (Workflow tool, all in this one checkout). All commit step by step, and each brief has a STATE at its end:

| Package | What | Script and run | State at 16:15 |
|---|---|---|---|
| P2 P3 P5 | whole game played, repairs (STATE in `docs/briefs/G9.md`) | `play_all.js`, `wf_fb8ec098-298` | nearly done, last tests |
| G11 | the cat that is there when a can opens, three in the morning | `round_three.js`, `wf_6dadb9f5-bd3` | nearly done |
| H1 | **the man in the chimney**, for tonight | `round_three.js`, `wf_4c166d94-cb1` | first version in `3175c22`: comes, is stuck, is pulled out, hides, presents, goes. Cap, sack, list, morning: open |
| H3 H4 | paper bag, label, bubble wrap; Robin has only two hands, the house remembers | `build.js`, `wf_fa4aaafb-113` | first versions of nearly all parts |
| H7 H8 H9 | the pet camera; the office; exercise ball and toilet | `build.js`, `wf_59f6f61c-977` | begun at 15:55 |

- **Round four is planned** (`docs/plans/H_PLAN.md`, joined from Codex, Gemini and Claude), all briefs exist (`docs/briefs/H1.md` to `H9.md`) and are checked by Codex (`docs/plans/H_check_codex.md`, `G_check3_codex.md`). Not begun: **H2** (camera and papers, very important, needs that P2 has ended), **H6** (porch and snowball), **H5** (visitors, needs H1), G10, G14, G12, G13.
- Not done: **P4, speed and build** (nothing was measured with `QUIET=1` since round one).
- Builds: `build/Housecat/Housecat.exe` (see `version.txt` beside it), `build/Housecat_prev` (the one before), `build/Housecat_round_one` (`e28577c`). The visitor comes in the first night of play on 24 to 26 December, from 21:30 in the game, `--visitor` starts it in a test.
- While a person plays the finished game, all tests wait (`wait_person` in `tools/env.sh`, for up to 25 minutes).

Run and test (Git Bash, from the project folder):
```
bash tools/check.sh                                              # all scripts
TAG=x bash tools/gd.sh 90 --resolution 1280x720 -- --auto=t_boot   # the game starts with all modules
TAG=x bash tools/gd.sh 90 --resolution 1280x720 -- --auto=t_goat   # shared base of the nonsense
bash tools/export.sh && bash tools/play_build.sh                 # Windows build from the last commit
```
Tests have no mind and no screen without `--mind` and `--ui`.

## Next steps
1. **Look who is working.** `git log --oneline | head -20` and `git status --short`. When new commits come in or files change, agents are still at work: wait. Tests of agents that were cut off go on by themselves for up to 15 minutes, they end alone. Same session after the limit has renewed: the workflows may go on by themselves, look at `/workflows` before you start anything twice.
2. When nobody works any more: `bash tools/check.sh`. Files without a commit are half finished work. Repair them, do not throw them away.
3. **Open the test desk** when nobody sits at it: `bash tools/desk_run.sh > shots/.desk_log.txt 2>&1` in the background. All old tests stand in `tools/desk_all.txt` (`bash tools/desk_all.sh` plays them on a clean copy, Codex explains what is red, `docs/reviews/desk_all.md`).
4. **Go on with every package that has not ended with a report** (no entry in `docs/LOG.md`): Workflow tool, `scriptPath` `docs/plans/workflows/build.js`, `args` `{"only": ["H1", "H3", "H4", "H7", "H8", "H9", "G11"], "goon": true, "others": "nobody else"}`. P2, P3, P5: `play_all.js`, `args` `{"only": ["P5"], "goon": true}`.
5. Then the ones that have not begun: `{"only": ["H2", "H6"]}` as soon as P2 has ended, `H5` after H1, then `G10`, `G14`, `G12`, `G13`.
6. **P4 alone** (speed): `play_all.js`, `args` `{"only": ["P4"]}`.
7. After every hour of building: `bash tools/export.sh && bash tools/play_build.sh`, so that the user always has something new to play.
The board `docs/TASKS.md` says what is done. Each brief ends with STATE.

Test only in a clean copy while agents work, or their half written files make tests fail: `git archive <commit> game tools | tar -x -C <folder>`, import it once (`Godot --headless --path <folder>/game --import`), then a junction `<folder>/shots` to `shots` of the project, so that all tests share the three places.

## Files
`docs/DESIGN.md` what the game is. `docs/ARCHITECTURE.md` how the parts fit. `docs/TASKS.md` the board. `docs/LOG.md` the diary with all lessons. `docs/briefs/` one brief for each task, `COMMON.md` the rules for every agent. `docs/plans/` the plans and the scripts that start the agents. `game/src/goat/` the nonsense layer. `game/tests/` one test for each part, `bench.gd` is their base.

## Assets
None, and none are wanted. Everything is made by code, so there is no `CREDITS.md`.

## Skills
Used: `session-handoff`, `codex-delegate` (rules for Codex), `workflow-authoring`. Made: `resume-after-account-switch` (2026-12-23), `elite-plan-parallel-build` (2026-12-24: plans from the top models, one shared base, then agents side by side). Both are not yet on the toolkit page (`publish-toolkit`).

## How to work here
- One test: `tools/gd.sh`. Many parts at once: `tools/side.sh`. Looking again and again: `tools/live.sh`. Speed is measured with nothing else running.
- After a change to Robin: `t_human_motion` in parts side by side, `FPS=240 bash tools/side.sh` with lines like `w1 70 --auto=t_human_motion --mods=core,gen --only=walk,sit`. Parts: walk styles square turn orders bed sit lie reach plays rest cost, and cat with `--mods=core,gen,cat`. Pictures: `--fixed-fps 60 --film=walk,sit,reach,plays,lie`, all real seats with `--film=seats --mods=core,gen,house,props,human`. They land in `shots/robin`.
- After a change to furniture, cat or things: `t_cat_house`, `t_props` (parts calm, fall, push, play, land), `t_use`, and `t_gym` in parts (`--only=`). `t_exit` tests a clean end of the program.
- Several sessions at once: tests take turns by themselves, speed tests run alone with `QUIET=1`, see `docs/briefs/COMMON.md`.
- D: has about 18 GB left. **C: had only 1.8 GB free at 16:12.** Look at it (`df -h /c`) before more tests run. The big things there belong to the user (history of Codex 6.3 GB), leave them alone and tell them. Keep `shots/` small.

## Speed
At 2560 x 1440 with everything on, alone on the computer (T13): morning 78 pictures per second, evening kitchen 87, falling tree 69, two gifts at once 64 with one picture of 64 ms. Compare only with `QUIET=1`, old and new directly one after the other.

## Known errors
- A release build keeps its messages in a buffer. When it is killed, the log is empty. `tools/play_build.sh` switches that off with an `override.cfg` beside the program.
- Live bench: after a change of `shaders/human/shape.gdshaderinc` the old shape stays until `src/human/human_make.gd` is refreshed too.
- `Workspace requires trust approval before starting a session.` It stopped new sessions on 2026-12-22. On 2026-12-23 a new session started without it. If it comes back, only the user can approve the folder. Never edit the trust settings.
- Gemini answered `Individual quota reached` on 2026-12-23, twice. On 2026-12-24 it works again (65 percent of its week left in the morning).
- Codex: `gpt-6.2-astra` is refused with a ChatGPT account, `gpt-6-astra` works.
- C: had only 0.6 GB free at 11:05 while five agents tested, and 7 GB at 11:40. Look at it (`df -h /c`) before many tests run at once.
- The HP mini cannot help with tests: 0.4 GB free on its disk (2026-12-24). Tests without a window (`--headless`) run, but not faster than real time.
- Tests wait up to 20 minutes for one of the three places when five agents and a whole test set run at once. Do not start the whole set while agents build.
- Four agents reading themselves in cost 20 percent of a five-hour limit at once, after that about 0.8 percent a minute.
- `t_motion`: trot, run and stairs were not ok before the nonsense layer either (knee 50 and 62 degrees, paw 17 mm).
- `board: sync failed (non-generated conflict or network). Rebase aborted; nothing lost.` The agent board keeps new posts on this PC only.
- The dots at the edge of the sunlight on the floor come from the soft shadow of the sun. Better quality costs 2.8 ms in a window of 1280 x 720, so it stays.

## Open questions for the user
None. Nothing waits for an answer.

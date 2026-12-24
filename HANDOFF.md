# Handoff: Housecat (final, written 2026-12-24, 16:30, after the move to drive F:)

**The project lives in `F:\CLAUDE PROJECTS\housecat` now** (wish of the user, 2026-12-24). Start new sessions there and say: *Read HANDOFF.md and continue.* A session "Housecat: orchestrator on drive F:" was prepared, but its setup did not finish: only the user can start it, or open a new one in the folder. `D:\CLAUDE PROJECTS\housecat` is only a link to it, so old paths still work. Never delete the D: folder with a recursive command, it would reach through the link. A copy of the old state lies in `D:\CLAUDE PROJECTS\_housecat_old_copy` until the game has been proven from F:.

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
- **Only H1 works now** (the man in the chimney, since 16:28, started by the old session `228c7ddb` with `build.js`): do not start H1 a second time, it writes its report into `docs/LOG.md` and its STATE into `docs/briefs/H1.md`. When it has made no commit and changed no file for 20 minutes, it was cut off: then go on with it. All other agents were stopped at 16:20 for the move, at 83 percent of the five-hour window (it renews at 19:30). Their work is committed step by step, and about 40 files with open changes are their last, unproven work: each belongs to the package in the table. Each brief has a STATE at its end.

| Package | What | Script | State |
|---|---|---|---|
| P2 P3 P5 | whole game played, repairs (STATE in `docs/briefs/G9.md`) | `play_all.js` | nearly done, only last tests were missing |
| G11 | the cat that is there when a can opens, three in the morning | `build.js` | nearly done |
| H1 | **the man in the chimney**, wanted for the evening of 24 December | `build.js` | first version in `3175c22`: comes, is stuck, is pulled out, whispers, hides from Robin, lays presents, goes. Looks very good. Cap, sack, list, present for the cat, morning: open |
| H3 H4 | paper bag, label, bubble wrap; Robin has only two hands, the house remembers | `build.js` | first versions of nearly all parts |
| H7 H8 H9 | the pet camera; the office; exercise ball and toilet | `build.js` | begun at 15:55. `src/goat/office/copier.gd` (H8) and `src/goat/replay/pet_cams.gd` (H7) are half written and do not compile |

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
1. `cd "F:/CLAUDE PROJECTS/housecat"`, `bash tools/check.sh`, `git status --short`. Files without a commit are the last work of the stopped agents. Do not throw them away.
2. **Open the test desk**, in the background: `bash tools/desk_run.sh > shots/.desk_log.txt 2>&1`. The user wants the tests to be done by Codex and Gemini.
3. **Start the builders again, about ten at once.** Workflow tool:
   - `scriptPath` `docs/plans/workflows/build.js`, `args` `{"only": ["H3", "H4", "H7", "H8", "H9", "G11"], "goon": true, "others": "H1 (src/goat/visitor), P2, P3 and P5 in their last tests"}`.
   - `docs/plans/workflows/play_all.js`, `args` `{"only": ["P2", "P3", "P5"], "goon": true}`.
   - When P2 has ended: `build.js` with `{"only": ["H2", "H6"]}` (H2 is very important: camera and papers hide half of the jokes). Then `H5` after H1, `G10`, `G14`, `G12`, `G13`.
4. All old tests once an hour: `bash tools/desk_all.sh` in the background, the answer is `docs/reviews/desk_all.md`. It has not run yet.
5. After every hour of building: `bash tools/export.sh && bash tools/play_build.sh`, so that the user always has something new to play.
6. **P4 alone** (speed): `play_all.js`, `args` `{"only": ["P4"]}`.
7. The game has started from F: (`t_boot` and `t_demo` ok in the build of `f79e05c`). So the user can delete `D:\CLAUDE PROJECTS\_housecat_old_copy`.
The board `docs/TASKS.md` says what is done. Each brief ends with STATE.

Test only in a clean copy while agents work, or their half written files make tests fail: `git archive <commit> game tools | tar -x -C <folder>`, import it once (`Godot --headless --path <folder>/game --import`), then a junction `<folder>/shots` to `shots` of the project, so that all tests share the three places.

## Files
`docs/DESIGN.md` what the game is. `docs/ARCHITECTURE.md` how the parts fit. `docs/TASKS.md` the board. `docs/LOG.md` the diary with all lessons. `docs/briefs/` one brief for each task, `COMMON.md` the rules for every agent. `docs/plans/` the plans and the scripts that start the agents. `game/src/goat/` the nonsense layer. `game/tests/` one test for each part, `bench.gd` is their base.

## Assets
None, and none are wanted. Everything is made by code, so there is no `CREDITS.md`.

## Skills
Used: `resume-after-account-switch`, `codex-delegate`, `workflow-authoring`, `session-handoff`. Made or extended: `elite-plan-parallel-build` (now with the test desk), `move-project-drive` (new, with a script), `resume-after-account-switch`. None of the three is on the toolkit page yet (`publish-toolkit`).

## How to work here
- One test: `tools/gd.sh`. Many parts at once: `tools/side.sh`. Looking again and again: `tools/live.sh`. Speed is measured with nothing else running.
- After a change to Robin: `t_human_motion` in parts side by side, `FPS=240 bash tools/side.sh` with lines like `w1 70 --auto=t_human_motion --mods=core,gen --only=walk,sit`. Parts: walk styles square turn orders bed sit lie reach plays rest cost, and cat with `--mods=core,gen,cat`. Pictures: `--fixed-fps 60 --film=walk,sit,reach,plays,lie`, all real seats with `--film=seats --mods=core,gen,house,props,human`. They land in `shots/robin`.
- After a change to furniture, cat or things: `t_cat_house`, `t_props` (parts calm, fall, push, play, land), `t_use`, and `t_gym` in parts (`--only=`). `t_exit` tests a clean end of the program.
- Several sessions at once: tests take turns by themselves, speed tests run alone with `QUIET=1`, see `docs/briefs/COMMON.md`.
- F: has about 53 GB left, D: 17 GB. **C: had only 1.9 GB free at 16:18, while ten agents worked, and 6.4 GB again at 16:27, after all tests had ended.** So many tests at once take about 4 GB there. Look at it (`df -h /c`) before more tests run. The big things there belong to the user (history of Codex 6.3 GB), leave them alone and tell them. Keep `shots/` small.

## Speed
At 2560 x 1440 with everything on, alone on the computer (T13): morning 78 pictures per second, evening kitchen 87, falling tree 69, two gifts at once 64 with one picture of 64 ms. Compare only with `QUIET=1`, old and new directly one after the other.

## Known errors
- New session in `F:\CLAUDE PROJECTS\housecat`: `This session never started: its setup did not finish.` Seen on 2026-12-24, 16:26. Probably the app wants the approval of the user for the new folder (guess).
- Workflow tool in a session that was started in the D: folder: `scriptPath must be a script path this tool returned, or a file you can already read`. It does not follow the link. In a session of the F: folder it works, else pass the script inline.
- `t_visitor` was not run in the finished build, and the whole night of the visitor was not played by a person.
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

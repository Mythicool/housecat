# Handoff: Housecat (written 2026-12-25, 04:45, by the night shift lead)

**Play it in the browser: https://housecat-game.netlify.app** (public since 25 December 2026; page of `cdac3a3` since 04:38; the code stays private). Publish again: `cd browser; bash tools/publish_web.sh build/web`.

**The project lives in `F:\CLAUDE PROJECTS\housecat`**, and since 19:40 also at `github.com/Mythicool/housecat` (private, branch `main`). Start new sessions in the F: folder and say: *Read HANDOFF.md and continue.* `D:\CLAUDE PROJECTS\housecat` is only a link to it: never delete it with a recursive command.

## Who leads now
- The night shift lead (this session, `local_cc934d99-327a-421c-ab15-8f9f4d8f8eda`) stops here at half of its context. **A new session goes on with "Next steps".** Its orders are `docs/briefs/NIGHT.md`.
- The session "Extra agents setup" (`local_14e7eea8-3c14-4e23-842f-57c0da95a2b2`) builds **H6, the porch**, in the same folder. Its files: `game/src/goat/porch/**`, `garden.gd`, `openings.gd`, `t_porch.gd`, shaders `porch_*` and `snow_*`, small hooks in `props.gd`, `toy_body.gd`, `visible_rooms.gd`, `light.gd`, `cat_body.gd`, `cat_camera.gd`, `prints.gd`, `grains.gd`. Commit only your own paths, never `git add game`. Its log entry lies below STATE in `docs/briefs/H6.md`, take it over into `docs/LOG.md`.
- **H6 is in `main` since `de18005`, all of it committed at 05:05.** What is in, every file and how to look at it: `docs/briefs/H6.md`, section STATE. Next steps, in this order:
  1. Repair what the last test runs found (05:03, exact lines):
     - `FAIL  Robin is in the way, and then not any more (ball at (-3.9, 0.2, 2.3), rest)`: the ball hits Robin's capsule and stands still before `SnowBall._strike` sees its speed. Proposal: take `World.L_HUMAN` out of `collision_mask` in `SnowBall.start`, `_strike` works by distance.
     - `FAIL  1.7 m, through [], it ends with: wall`: one of three rides (0, -0.28, 0.24 m beside the middle of the heap) misses the door. See `_find_the_door`, perhaps the door opens too late (`time < 0.45`).
     - `FAIL  the key says: ` and `FAIL  a paw at the glass asks` (part `glass` after part `door`, it was green one run earlier, before the door weighed 8 instead of 26 kg): `Ask.can` says no. Perhaps Robin's hand still follows the leaf after `clean()`, so it is not shut.
     - `FAIL  as if nothing had happened ()`: the cat does not wash itself after a burst by the jump key, in the window it did.
     - `FAIL  flop: the cat stands` and `flop: and can be touched`: probably the test. After the key flop the cat is limp until the key is pressed again.
     - `FAIL  Robin opens it a hand wide (.., by )`: repaired after that run (`opened_by`), look at `shots/h6/side4.txt`.
     - `ERROR: BUG, indexing did not unpair geometries from light.` and `[exit 139]` at the end of `ball` and `wall`: only when the program ends. Look whether other tests with a window do the same.
  2. Tests: `bash tools/side.sh <<< "h6x 400 --auto=t_porch --mods=core,gen,house,props,cat,human,sim,goat --mind --only=ball,burst"`, the same for `wall,robin`, `door,glass`, `shovel`. Green: bite, roof, latch, snow, hop, dive, mole, lost, coat, night, reset, cost, `t_boot`, `t_bite --only=open`, `t_human_way --only=map`, `check.sh`. Not through yet: `t_cat_house`, `t_house`, `t_living`, `t_shadows` (`shots/h6/side3.txt`).
  3. A code review by four readers was still running (workflow `wf_4b03beab-fb1`). Its answers are in `~/.claude/projects/F--CLAUDE-PROJECTS-housecat/91083bab-0f6f-4bdf-bc96-162332bdc699/subagents/workflows/wf_4b03beab-fb1/journal.jsonl`. If it is not finished: do the review again, the two questions are in the script beside it.
     Look at the porch at night, and measure `t.perf` with `QUIET=1` (from the porch into the garden, and into the house).
  4. Then the browser page and the Windows build need the porch.
  5. Open from the brief: snowman, icicles to bat, sled on snow, magpie.
- Neither session could start new sessions (the app refuses it). Only a message of the user can.
- The browser version is a version of its own: folder `browser/`, branch `browser`. `game/` on `main` is never changed for it. The game that the user knew is the tag `windows-2026-12-24`.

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

- 2026-12-24, 18:22: "continue from handoff. get at least 2 od the 4 aetra agents running. codex and gemini and yourself can thread the testing to get it done faster". Read as: at least two builders (Claude) and at least two agents of Codex Astra, tests shared by Codex, Gemini and the main session.
- 2026-12-24, 19:35: "**push this project to github and make it playable online**". The newest and most important wish. Chosen for the user: the code is private like all their repositories (every commit carries their real mail address, so never make it public without asking and rewriting), only the playable page becomes public.

- 2026-12-24, 20:35: "ok **i don't want to change the current game, simply make a version of it that can be deplooyed and playable in the browser**".
- 2026-12-24, 20:45: "im going to sleep. i am resetting the 5 hour window so you have more usage. **once you deploy it to the browser and get it running smoothly continue the development of the main game. enlist gemini and codex and yourself to get it done. start new sessions for each new task.** your context has been getting too large". So Codex and Gemini may build too.

## Decisions of the nonsense layer
The plan is `docs/plans/G_PLAN.md`. It joins four plans (Codex GPT-6-Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude) that lie beside it. The important ones:
- One real body for the limp cat, no chain of joints: joints explode, and the fur follows the bones.
- Turning over in the air is only drawn, so exact jumps stay exact.
- A bad landing is a trick of its own. Nothing is ever punished, nobody is hurt.
- Every package owns its files. Packages talk through `Bus` signals and `cat.launch flop ride`.

## Current state (25 December, 04:45)
- **Browser version: online, smooth, picture right.** It has the game of main up to `8e83be6` (merge `110c689`: H1 H2 H7 H8 H9 and the first repairs of J4). First visit with three other games beside it: ready after 60 to 63 s with download, 36 to 55 pictures per second, no slow shader, `web/play.js` `RESULT ok`.
- Not seen in a picture yet: Robin's face after the last repair of the hair (no lines over the coat any more, the face was not in view).
- Repaired tonight: black marks (the engine hands over 1 of 4 packed numbers, `browser/web/warm.js`), the cat that vanished on the run, lines from the hair down over Robin's face.
- **Main game: J4 (join) is half done.** Finished: check, boot, merge into the browser version, log of H3 H4 G11, and these are green again: running flop, bubble wrap, baguette, paper roll, elastic line, shins, office chair, call of Mum, saved secrets, stare, rubber cat. Real faults that were repaired in the game: spark on a broken thing (script error), paws between two bubbles, limp cat on the carpet, toaster help, paper roll, grains, catnip drawer, dissolving cat.
- **Windows build: `build/Housecat/Housecat.exe` is `8c68a84` (25 December, 04:42)**, `tools/play_build.sh` `RESULT ok, 4 passed`. `build/Housecat_prev` is the one of 24 December, 19:37 (its cache fault is repaired in the new one).
- All old tests of `e1d096b` run at the desk, the answer comes into `docs/reviews/desk_j4.md` (it may stop when this session closes). What it says about the tests named above is out of date.

Run and test (Git Bash, from the project folder):
```
bash tools/check.sh                                                              # all scripts
BLIND=1 TAG=x bash tools/gd.sh 120 -- --auto=t_boot --ui --mind                  # no window, a quarter of the memory, no false reds
W=$(bash tools/copy.sh)                                                          # clean copy of the last commit, then $W/tools/gd.sh or side.sh
bash tools/desk_run.sh                                                           # the test desk (background): Codex and Gemini
bash tools/desk_all.sh '^(a_bite|a_stunt) ' teeth                                # old tests, in pieces
bash tools/export.sh && bash tools/play_build.sh                                 # Windows build
```

## Next steps
1. J4, what is left (`docs/briefs/J4.md`):
   - `t_run` ended with exit 139 (crash) in a run without a window, after "a run that goes on at bedtime". Run it with a window.
   - `t_toys --only=toaster` (give it 320 s): the first landing is green, but only 29 of 36 throws end on the cupboards (34 are asked for). All misses come when the stick is moved 0.4 to 0.5 s late: H2 throws the cat farther out (`OUT` 0.95, before 0.6). Holding it away from the wall made it worse (26) and is taken back. Try `OUT` 0.75.
   - `t_mind --only=scenes --list=spared`: Robin pets the cat instead of being grateful.
   - `t_props`: an orange or a pen moves 3 to 15 mm when woken up; blind only: old puddle, ball through the wall (`--only=push,wet`).
   - `t_use --only=knead` is red blind and green with a window. `t_goat --only=walls`, "an aimed jump", is red in two of ten runs.
   - `t_social`, `t_hours`, `t_human_way --only=map`, `t_roll` (third jet), `t_exit` on the newest commit.
   - Then all old tests again: `bash tools/desk_all.sh . j4b` (about two hours).
2. Ten minutes of play in the browser version with sound, a saved life after a reload on the public page, Firefox.
3. `docs/briefs/NIGHT.md`, part 2: H6 is at work, then G10, H5, G14, G12, G13, P4 (speed, needs the computer alone).
4. After each package: `git merge main` in `browser/`, then `FIRST=1 bash tools/export_web.sh`, `bash tools/shaders_web.sh`, `node web/shader_join.mjs`, `web/play.js`, look at the pictures, `bash tools/publish_web.sh build/web`.

## Files
`docs/DESIGN.md` what the game is. `docs/ARCHITECTURE.md` how the parts fit. `docs/TASKS.md` the board. `docs/LOG.md` the diary with all lessons. `docs/briefs/` one brief for each task, `COMMON.md` the rules for every agent. `docs/plans/` the plans and the scripts that start the agents. `game/src/goat/` the nonsense layer. `game/tests/` one test for each part, `bench.gd` is their base.

## Assets
None, and none are wanted. Everything is made by code, so there is no `CREDITS.md`.

## Skills
Used: `workflow-authoring`, `codex-delegate`, `session-handoff`, `resume-after-account-switch`. Extended today: `elite-plan-parallel-build` (test desk, tests without a window), `move-project-drive` (new). None of them is on the toolkit page yet (`publish-toolkit`). Worth a new skill when it works: how a Forward+ game with compute shaders gets into the browser.

## How to work here
- **Tests wait in line since 21:40** (`tools/turn.py`): first come, first served, four games at once, and only when Windows can promise 2 GB more than the test needs. Start all parts at once, write no waiting loops: starting a program costs about a second on the full computer. `QUIET=1` runs alone. Test of the queue: `bash tools/t_turn.sh` (24 ok).
- **The processor is the limit, not the memory.** Three or four builders at once are enough. `tools/share.py` runs once for all and keeps the games below normal priority.
- Put a changed script in place with `mv`, never with `cp`: bash reads a script while it runs it.
- For the user in the morning: the Minecraft server and the ChatGPT app were ended with their permission (world saved, copy in `Downloads/minecraftmcp/world_backup_2026-12-24`). The HP mini has 0.1 GB of disk left. About 2 GB of old scratch files of other sessions lie in `Temp/claude/s` (558523496819, 986828002714), not touched.
- One test: `tools/gd.sh`. Many parts at once: `tools/side.sh`. Looking again and again: `tools/live.sh`. Speed is measured with nothing else running.
- After a change to Robin: `t_human_motion` in parts side by side, `FPS=240 bash tools/side.sh` with lines like `w1 70 --auto=t_human_motion --mods=core,gen --only=walk,sit`. Parts: walk styles square turn orders bed sit lie reach plays rest cost, and cat with `--mods=core,gen,cat`. Pictures: `--fixed-fps 60 --film=walk,sit,reach,plays,lie`, all real seats with `--film=seats --mods=core,gen,house,props,human`. They land in `shots/robin`.
- After a change to furniture, cat or things: `t_cat_house`, `t_props` (parts calm, fall, push, play, land), `t_use`, and `t_gym` in parts (`--only=`). `t_exit` tests a clean end of the program.
- Several sessions at once: tests take turns by themselves, speed tests run alone with `QUIET=1`, see `docs/briefs/COMMON.md`.
- F: has about 53 GB left, D: 17 GB. **C: had only 1.9 GB free at 16:18, while ten agents worked, and 6.4 GB again at 16:27, after all tests had ended.** So many tests at once take about 4 GB there. Look at it (`df -h /c`) before more tests run. The big things there belong to the user (history of Codex 6.3 GB), leave them alone and tell them. Keep `shots/` small.

## Speed
At 2560 x 1440 with everything on, alone on the computer (T13): morning 78 pictures per second, evening kitchen 87, falling tree 69, two gifts at once 64 with one picture of 64 ms. Compare only with `QUIET=1`, old and new directly one after the other.

## Known errors
- `t_*: exit 124` with only the first line in the log: the game did not get past its start within the time, the computer was full. Give it 200 to 300 s. The time of `tools/side.sh` counts only the play, not the wait.
- `THE PAGE HAS CRASHED (memory?)`: once while the shaders were recorded beside three games, not seen again.
- `t_toys2 --only=soap,rug,lamp` with `--mind` is red now and then, because Robin stands in the way. Use the modules of `tools/desk_all.txt`.
- The camera turns to a better side by itself (H2). A test sets `World.cam.yaw` right before it presses "forward", not before a pause.
- White walls in the browser, no error: pictures of `web_pack` were imported (`.ctex`) and not kept. Repaired in `tools/export_web.sh` (`e067e2b`).
- `Cannot call method 'storage_buffer_create' on a null value`, `Invalid access to property or key 'material_override' on a base object of type 'Nil'`, `Out of bounds get index '0' (on base: 'Array[MeshInstance3D]')`: a test without a window found no finished cat in `user://cache`. `tools/gd.sh` then runs it once with a window. Red checks beside such lines say nothing.
- `(the queue does not answer, this test was NOT played)`: python did not start for ten minutes (no memory), or `tools/turn.py` is broken: `bash tools/t_turn.sh` shows it.
- `the bake of sound.bin failed`: the time limit on a full computer, 1200 s now (`0f28e04`).
- `board: sync failed (non-generated conflict or network)`: one lesson of 22:55 lies only on this computer. Later: `py ~/agent-board/board.py sync`.
- **Network**: since 19:50 name lookup on this PC comes and goes (a push worked at 20:12, the next one failed at 20:15): `Resolve-DnsName github.com` times out through the system, 1.1.1.1 and 127.0.0.1 (AdGuardHome), while `ping 1.1.1.1` answers in 17 ms. Six games ran on four cores then (guess: overload). `git push`, `gh`, Gemini and the publishing need it. When it stays bad: a matter for the user (AdGuardHome or router).
- **Processor**: at most four games at once (`take_turn` in `tools/env.sh`). With six of them each command took ten times as long. Do not put `exec nice` into `env.sh`, it hung; `nice` stands only before the game in `gd.sh`.
- **Memory**: a game with a window reserves 3 GB. With several of them the page file on C: grew from 6.5 to 12.7 GB, C: had 0.65 GB left and Codex died with `memory allocation of 3702784 bytes failed`. Now each test waits until there is room (`tools/room.py`, `_room` in `tools/env.sh`). Look at `python tools/room.py` (MB of memory, MB on C:).
- Gemini: `error: invalid model selection (--model "gemini-4-neon-medium"...) is not recognized`. Seen at 19:20 on the full computer, `agy models` says `timed out waiting for available models`. At 18:26 the same call worked. Try again when the computer is calm.
- A folder in `build/copies` that is still being made gives `Failed to load script "res://src/audio/sfx.gd"`. Take the path that `tools/copy.sh` prints, never the newest folder.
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
None waits for an answer. For the user to do: sign in to Gemini again ("Authentication required"), free the disk of the HP mini (0.1 GB left, so it cannot help), and start a new session.

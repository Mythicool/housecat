# Handoff: Housecat (written 2026-12-25, 02:55, by the night shift lead)

**Play it in the browser: https://housecat-game.netlify.app** (public since 25 December 2026; page of `e73dfaf` since 02:28; the code stays private). Publish again: `cd browser; bash tools/publish_web.sh build/web_try`.

**The project lives in `F:\CLAUDE PROJECTS\housecat`**, and since 19:40 also at `github.com/Mythicool/housecat` (private, branch `main`). Start new sessions in the F: folder and say: *Read HANDOFF.md and continue.* `D:\CLAUDE PROJECTS\housecat` is only a link to it: never delete it with a recursive command.

## Who leads now
- **State, 25 December, 02:55: the browser version is online and playable.** Public link, first visit: ready after 76 s with download, no standstill for shaders, longest picture 0.23 s, `web/play.js` ends with `RESULT ok`. **Only the speed is missing: 10 to 13 pictures per second on the full computer, goal 30.**
- **The brake is found (`web/draws.js`): the engine bends the bodies of cat and Robin into a buffer (transform feedback) and draws from it, Chrome needs 52 ms of each picture for that, 44 of them for the coat.** Repair, committed on `browser` but not yet seen in Chrome: `WebBones` (`src/core/web_bones.gd`, `shaders/web_bones.gdshaderinc`), the shaders bend the points themselves, bones lie in a small picture. A chain runs since 02:52: export into `build/web_fix`, list of shaders, a visit. Results: `build/export_fix.txt`, `shots/play.txt`, `shots/play/sheet.jpg`.
- Already in that version as well: 30 steps of physics a second, two questions of the engine answered by the page (`web/warm.js`), which waited for the graphics card.

### Next, exactly
1. Look at `browser/shots/play.txt` and `shots/play/sheet.jpg`: do cat and Robin stand right (own bones), how many pictures per second? When the bodies are wrong: `bend_bones`, order of the rows, `BONE_INDICES`.
2. Good: `cd browser; FIRST=1 SKIP=test bash tools/export_web.sh` (bakes what is old), `bash tools/shaders_web.sh`, `TAG=play WIDE=300 LINES_MAX=200 bash tools/browser.sh --time=300 < web/play.js`, `bash tools/publish_web.sh build/web`, play the public link with `--url=https://housecat-game.netlify.app/`.
3. **Black marks along the middle of the back of the cat, only in Chrome** (`3_begin.jpg`), not in the Windows engine with the same renderer. The `0.0 / 0.0` in the shaders was not the reason. Perhaps gone with the own bones, else look at the seam of the fur mesh.
4. **No cat in the picture while it walks** (`4_walk.jpg`, twice): `cat_camera.gd` `_fade_cat` and `_show_cat`, at few pictures per second the eye may be inside of the cat.
5. Next brakes after the bones (`web/passes.js`, ms per picture): the lamp picture 7, `bufferData` 9, twelve `texImage2D` of 256 x 1 with 4, the small pictures of the light 8. Then the ten minutes of the bot, sound and saved life on the public page.
6. Then J4 (`docs/briefs/J4.md`, H2 and H9 may have ended by now, `docs/reviews/end_reports.md`), and the table in `docs/briefs/NIGHT.md`.
- For the user in the morning: Gemini needs a sign-in; the lead could not start sessions of its own (Remote Control).

- What was learned about shaders in Chrome: prepare them in the context of the canvas of the game (`web/warm.js`), a context of its own does not help. The engine makes a general version of every surface that it never draws, they get a stand-in. After each change of a shader: `bash tools/shaders_web.sh`.
- The lead cannot start sessions (the app refuses it while the user is on Remote Control, because this session was started by another one). Briefs for two sessions lie ready: `browser/docs/briefs/W3.md` (speed, picture). W1 and W2 have ended, an unfinished step of W1 is on the branch `browser-light-step`.
- **After that:** 30 pictures per second (the processor is the limit, 18 on the full computer), measure on a calm one: `QUIET=1`.
- `FIRST=1` puts a run to the front of the line of tests. All exports of the page belong to the lead. Notes between the agents: `browser/docs/reviews/open_faults.md`.
- Main game: H1 has ended (`3f842ab`, all green, open ends in `docs/briefs/H1.md`). H7 and H8 have ended too, J4 has a brief and waits for H2 and H9; end reports: `docs/reviews/end_reports.md`. A new Windows build is due: the one of 19:37 has a cache fault that is repaired since. Gemini needs a sign-in by the user ("Authentication required"): into the message of the morning.
- **The session "Housecat: night shift (lead)" (`local_cc934d99-327a-421c-ab15-8f9f4d8f8eda`) leads since 20:45.** Its orders: `docs/briefs/NIGHT.md`. Go on from there when it has stopped.
- The browser version is a version of its own: folder `browser/`, branch `browser`. `game/` on `main` is never changed for it. The game that the user knew is the tag `windows-2026-12-24`.
- The old session `91083bab` only keeps its agents alive (H1 H2 H7 H8 H9 in `game/`, W1 W2 in `browser/`), the test desk, and until about 21:40 a watcher (`shots/m/w_move.sh`) that moves commits "W1:" and "W2:" from `main` to `browser`. At 20:54 both browser agents had moved, and `game/` was free of browser code.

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

## Current state (20:57)
Everything is committed step by step. The seven agents run as workflows inside of session `91083bab`. While it is open, start none of them a second time. When it is closed, or they have changed nothing for 20 minutes, they were cut off: their work lies in the commits, in open files and in STATE of their briefs.

| Package | What | State |
|---|---|---|
| **W1 W2** | **the browser version**, `browser/`, brief `browser/docs/briefs/W1.md` | baked pack (textures, meshes, light), sounds without compute shaders, page and export script are written. Whether it runs in Chrome is not reported yet, STATE is still empty. Not published |
| H1 | the man in the chimney | whole night playable, the nine findings of Astra repaired (`5753234`), after the build that the user has |
| H2 | camera and papers | camera done, papers at work |
| H7 H8 H9 | pet camera; office; ball and toilet | built, last tests |
| H3 H4 G11 | small things; two hands and a house that remembers; can and three o'clock | built, ten findings of Astra repaired. `t_gadgets` 37 of 41. Missing: LOG, TASKS |
| P2 P3 P5 | whole game played | done, six findings of Astra repaired. Old tests: `docs/reviews/desk_first.md`, nine small repairs open |
| not begun | J4 (join), P4 (speed), H6, H5, G10, G14, G12, G13 | order in `docs/briefs/NIGHT.md` |

- Builds: `build/Housecat/Housecat.exe` is `c45f918` with the chimney man. It starts and plays; its test `t_demo` ran out of its 90 s on the full computer before the end, so run `LIMIT=240 bash tools/play_build.sh` once more. `build/Housecat_prev` is the one before.
- Everything until 20:30 is on GitHub. Push after every hour of work: `bash tools/push.sh` (main session only, it also works when name lookup fails).
- First look with the browser renderer (`--rendering-method gl_compatibility`, log `shots/gd_web_gl.log`): the game starts, shaders with premultiplied alpha do not compile there (`'premul_alpha' : undeclared identifier`).
- The visitor comes in the first night of play on 24 to 26 December, from 21:30 of the game. A new life begins at 7:12, one hour is one minute.

Run and test (Git Bash, from the project folder):
```
bash tools/check.sh                                                              # all scripts
BLIND=1 TAG=x bash tools/gd.sh 120 -- --auto=t_boot --ui --mind                  # no window, a quarter of the memory, no false reds
W=$(bash tools/copy.sh)                                                          # clean copy of the last commit, then $W/tools/gd.sh or side.sh
bash tools/desk_run.sh                                                           # the test desk (background): Codex and Gemini
bash tools/desk_all.sh '^(a_bite|a_stunt) ' teeth                                # old tests, in pieces
bash tools/export.sh && bash tools/play_build.sh                                 # Windows build
```

## Next 3 steps
1. The browser version: `docs/briefs/NIGHT.md`, part 1 (runs in Chrome, published, smooth).
2. The main game: the table in `docs/briefs/NIGHT.md`, part 2, a new session for each task, first J4 (join and test what the old agents have left).
3. The message for the morning: part 3 there.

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
None. Nothing waits for an answer.

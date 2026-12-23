# Handoff: Housecat

## Goal, in the words of the user
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets. [...] continue to iterate, expand, and refine this project until told to stop. chunk work into smaller tasks and work in new sessions for every separate task. whenever you feel it would be most helpful have gemini or codex review the project"
On 2026-12-23 the user also said: "start a new session before starting T08".
It is a game in Godot 4.7.2. Rules: `CLAUDE.md`. The game: `docs/DESIGN.md`. The parts: `docs/ARCHITECTURE.md`. The board: `docs/TASKS.md`. The diary: `docs/LOG.md`.

## Where it stands (2026-12-23)
- Done and committed: house with seven furnished rooms, light, snow, cat body, cat motion, cat controls, all sound, 359 loose things that fall, break and spill, paw, mouth, and the key `use` (eat, drink, scratch, open, sleep, litter, knead).
- Begun: the human (T08). Body (T08a) and motion (T08b) are finished: Robin stands in the kitchen, and code can let them walk, sit, lie, bend, reach, look and do small plays. Nobody gives these orders yet: Robin only stands, shifts the weight and blinks.
- Missing: needs, score, wishes, menus, saving (T09), the mind of the human (T10), set pieces (T12), Windows build (T13).

## Who works now (2026-12-23, 15:00)
The user changed the Claude account at 14:35. One main session leads. Five sessions work side by side in this folder, each has a brief in `docs/briefs/`: T08c (Robin finds the way), T12 (set pieces), T15 (speed and stutter), T16 (the looks of the cat), T17 (28 faults from the Codex review).
The older sessions of this project, also those on the other account, must not go on. Their work was moved to these five.

## First Windows build (2026-12-23, 14:51, commit d7bc5ce)
`build/Housecat/Housecat.exe`, 106 MB, not in git. `bash tools/export.sh` builds it from the last commit in 50 s. `bash tools/play_build.sh` plays it with `t_demo`: 4 ok, the cat runs and pushes a mug off the table. The start takes 11 s. Not tried by hand: mouse and window of a person. It has no title, no menu and no key to leave it yet (T09), so one closes it with Alt+F4.

## Next 3 steps
1. When one of the five ends: check its result against its brief, then start T09 (needs, score, wishes, menus, saving), brief `docs/briefs/T09.md`, in a new session. `World.sim.take(need, amount)` is already called by the things to use.
2. When T08c is done: write the brief for T10 (the mind of Robin) and start it. A session that ends early leaves its state in its brief under "STATE", start a fresh one with the same brief.
3. Build a new Windows version after every finished task (`bash tools/export.sh`) and play it with `t_demo`. Then T13 and T14 as on the board.

## How to work here
- One test: `tools/gd.sh`. Many parts at once: `tools/side.sh`. Looking again and again: `tools/live.sh`. Speed is measured with nothing else running.
- After a change to Robin: `t_human_motion` in parts side by side, `FPS=240 bash tools/side.sh` with lines like `w1 70 --auto=t_human_motion --mods=core,gen --only=walk,sit`. Parts: walk styles square turn orders bed sit lie reach plays rest cost, and cat with `--mods=core,gen,cat`. Pictures: `--fixed-fps 60 --film=walk,sit,reach,plays,lie`, all real seats with `--film=seats --mods=core,gen,house,props,human`. They land in `shots/robin`.
- After a change to furniture, cat or things: `t_cat_house`, `t_props` (parts calm, fall, push, play, land), `t_use`, and `t_gym` in parts (`--only=`). `t_exit` tests a clean end of the program.
- Several sessions at once: tests take turns by themselves, speed tests run alone with `QUIET=1`, see `docs/briefs/COMMON.md`.
- The disk D: has 18 GB left. Keep `shots/` small.

## Speed
With all things and the cat: 56 to 101 pictures per second at 2560 x 1440 while other programs kept two cores busy. That was before T15. Now every view needs at most 1560 draws with cat and Robin (`t_shadows`), the limit is 2500. The kitchen at 19 o'clock went from 45 to 52 pictures per second, all other rooms are above 60.

## Known errors
- `Failed to compress SPIR-V into smolv`, then `Parameter "shader" is null`: one program read a file in `user://cache` while another one wrote it. Start again. T17 repairs it.
- A release build keeps its messages in a buffer. When it is killed, the log is empty. `tools/play_build.sh` switches that off with an `override.cfg` beside the program.
- Live bench: after a change of `shaders/human/shape.gdshaderinc` the old shape stays until `src/human/human_make.gd` is refreshed too.
- `Workspace requires trust approval before starting a session.` It stopped new sessions on 2026-12-22. On 2026-12-23 a new session started without it. If it comes back, only the user can approve the folder. Never edit the trust settings.
- Gemini answered `Individual quota reached` on 2026-12-23, twice (T07, T08a). No review since then.
- `board: sync failed (non-generated conflict or network). Rebase aborted; nothing lost.` The agent board keeps new posts on this PC only.
- The dots at the edge of the sunlight on the floor come from the soft shadow of the sun. Better quality costs 2.8 ms in a window of 1280 x 720, so it stays.

## Answers chosen for the user (all can be changed)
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

## Open questions for the user
None. Nothing waits for an answer.

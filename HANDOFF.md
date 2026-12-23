# Handoff: Housecat

## Goal, in the words of the user
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets. [...] continue to iterate, expand, and refine this project until told to stop. chunk work into smaller tasks and work in new sessions for every separate task. whenever you feel it would be most helpful have gemini or codex review the project"
On 2026-12-23 the user also said: "start a new session before starting T08".
It is a game in Godot 4.7.2. Rules: `CLAUDE.md`. The game: `docs/DESIGN.md`. The parts: `docs/ARCHITECTURE.md`. The board: `docs/TASKS.md`. The diary: `docs/LOG.md`.

## Where it stands (2026-12-23, 17:20)
- Done and committed: house with seven furnished rooms, light, snow, the cat (plush gray coat since T16), its motion and controls, all sound, 359 loose things, paw, mouth, things to use, Robin with body, motion, way finding, doors and hands, nine set pieces (fir tree, robot vacuum, curtains, toilet paper, taps, piano, keyboard, television, record player), 23 repaired faults, every room at 67 pictures per second or more.
- Missing: needs, score, wishes, menus, saving (T09), the mind of Robin (T10), loose ends (T18), whole game (T13), outside reviews (T14).

## Who works now
T09 and T10, side by side, briefs in `docs/briefs/`. Both wait for the new five-hour limit at 18:40 when it is needed. The sessions of this project on the other account must not go on, their work was finished here.

## Windows build (2026-12-23, 17:05, commit ebe0df6)
`build/Housecat/Housecat.exe`, 107 MB, not in git. `bash tools/export.sh` builds it from the last commit, `bash tools/play_build.sh` plays it: 4 ok. Not tried by hand: mouse and window of a person. No title, no menu, no key to leave it until T09 brings them (Alt+F4).

## Next 3 steps
1. When T09 or T10 ends: check its result against its brief (tests side by side with `tools/side.sh`, look at its sheets), then build and play a new Windows version. A session that ended early has its state in its brief under "STATE": start a fresh one with the same brief.
2. Start T18 (`docs/briefs/T18.md`), small loose ends, as soon as one of them has ended.
3. Then T13 (a bot plays the whole game) and T14 (reviews by Codex and Gemini). Stop at 80 percent of the weekly limit, the user needs the rest.

## How to work here
- One test: `tools/gd.sh`. Many parts at once: `tools/side.sh`. Looking again and again: `tools/live.sh`. Speed is measured with nothing else running.
- After a change to Robin: `t_human_motion` in parts side by side, `FPS=240 bash tools/side.sh` with lines like `w1 70 --auto=t_human_motion --mods=core,gen --only=walk,sit`. Parts: walk styles square turn orders bed sit lie reach plays rest cost, and cat with `--mods=core,gen,cat`. Pictures: `--fixed-fps 60 --film=walk,sit,reach,plays,lie`, all real seats with `--film=seats --mods=core,gen,house,props,human`. They land in `shots/robin`.
- After a change to furniture, cat or things: `t_cat_house`, `t_props` (parts calm, fall, push, play, land), `t_use`, and `t_gym` in parts (`--only=`). `t_exit` tests a clean end of the program.
- Several sessions at once: tests take turns by themselves, speed tests run alone with `QUIET=1`, see `docs/briefs/COMMON.md`.
- The disk D: has 18 GB left. Keep `shots/` small.

## Speed
At 2560 x 1440 with cat and Robin: kitchen 67 by day and 69 in the evening, all other rooms 72 to 102 (T15). Compare only with `QUIET=1`, old and new directly one after the other.

## Known errors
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

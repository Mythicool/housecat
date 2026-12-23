# Handoff: Housecat

## Goal, in the words of the user
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets. [...] continue to iterate, expand, and refine this project until told to stop. chunk work into smaller tasks and work in new sessions for every separate task. whenever you feel it would be most helpful have gemini or codex review the project"
On 2026-12-23 the user also said: "start a new session before starting T08".
It is a game in Godot 4.7.2. Rules: `CLAUDE.md`. The game: `docs/DESIGN.md`. The parts: `docs/ARCHITECTURE.md`. The board: `docs/TASKS.md`. The diary: `docs/LOG.md`.

## Where it stands (2026-12-23)
- Done and committed: house with seven furnished rooms, light, snow, cat body, cat motion, cat controls, all sound, 359 loose things that fall, break and spill, paw, mouth, and the key `use` (eat, drink, scratch, open, sleep, litter, knead).
- Begun: the human (T08). The body of Robin is finished (T08a): face with all expressions, hair, glasses, watch, three outfits, cache. It has no motion and is not in the game yet.
- Missing: needs, score, wishes, menus, saving (T09), the mind of the human (T10), set pieces (T12), Windows build (T13).

## Next 3 steps
The main session starts one session per task in this folder, one after the other, checks the result and starts the next one.
1. T08b: motion (stand, walk, sit, lie, reach) and `src/human/boot.gd`, brief `docs/briefs/T08.md`, plan with all numbers `docs/briefs/T08_plan.md`. Then T08c: finding the way, doors, holding things and the cat, public functions, round trip test.
2. T15, speed of the house (only `src/house`). By day `MoverLamps` keeps two far lamps for Robin that give almost no light, they cost 250 draws when Robin moves. Then T09, brief `docs/briefs/T09.md`. `World.sim.take(need, amount)` is already called by the things to use.
3. T10: write the brief first. Then T12, T13 and T14 as on the board. Export a Windows build in T13.

## How to work here
- One test: `tools/gd.sh`. Many parts at once: `tools/side.sh`. Looking again and again: `tools/live.sh`. Speed is measured with nothing else running.
- After a change to furniture, cat or things: `t_cat_house`, `t_props` (parts calm, fall, push, play, land), `t_use`, and `t_gym` in parts (`--only=`). `t_exit` tests a clean end of the program.
- Two sessions at once slow each other down on this computer and spoil the speed tests.
- The disk D: has 18 GB left. Keep `shots/` small.

## Speed
With all things and the cat: 56 to 101 pictures per second at 2560 x 1440 while other programs kept two cores busy. The kitchen needs 3120 draws, the limit is 2500. When the cat moves near a lamp, 870 of them are furniture shadows that are drawn again. T15 is the answer to that.

## Known errors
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

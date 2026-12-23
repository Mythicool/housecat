# Handoff: Housecat

A house-cat life simulator in Godot 4.7.2, everything made by code. The user said on 2026-12-22: keep going until told to stop, one new session per task, use Gemini or Codex for reviews when helpful. On 2026-12-23 the user said again: start a new session before starting T08. Rules are in `CLAUDE.md`, the game in `docs/DESIGN.md`, the parts in `docs/ARCHITECTURE.md`, the board in `docs/TASKS.md`, the diary in `docs/LOG.md`.

## Where it stands (2026-12-23)
Done and committed: house with seven furnished rooms, light, snow, cat body, cat motion, cat controls, sound, 359 loose things that fall, break and spill, paw, mouth, and the key `use` (eat, drink, scratch, open, sleep, litter, knead). There are no needs, no score, no menu and no saving yet.
The human (T08) is begun, not done: Robin's body stands in a test room in its rest pose with sweater, trousers, socks, face and hands. It has no hair and no glasses, it cannot move, and it is not in the game yet.

## Next 3 steps
1. T08 goes on, brief `docs/briefs/T08.md`. Read the plan with all numbers first: `C:/Users/USER/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/side-session-notes/local_a3a3c178-94cf-486e-9833-9c38ff4a1634/T08_handover.md`. It is too big for one session. Take it in three: T08a finish the body (face, hair, glasses, shadow mesh, cache, pyjama, bathrobe), T08b motion (stand, walk, sit, lie, reach), T08c way, doors, holding things and the cat, public functions.
   First action: `TAG=human bash tools/gd.sh 50 --resolution 1280x720 -- --mods=core,gen --auto=t_human`, then look at `shots/human_body.jpg` and `shots/human_near.jpg`.
2. T09, needs, mischief, wishes, screen, menus, saving: brief `docs/briefs/T09.md`. One session. `World.sim.take(need, amount)` is already called by the things to use.
3. T10, the mind of the human: no brief yet, write it first. Then T12, T13 and T14 as on the board. Export a Windows build in T13.

## Speed
With all things and the cat: 56 to 101 pictures per second at 2560 x 1440 while other programs kept two cores busy. The kitchen needs 3120 draws (limit 2500). T15 on the board says how to get them down. It can run beside T08, because it only touches `src/house`.

## How to work here
- One test: `tools/gd.sh`. Many parts at once: `tools/side.sh`. Looking again and again: `tools/live.sh`. Speed is measured with nothing else running.
- After a change to furniture, cat or things: `t_cat_house`, `t_props` (parts calm, fall, push, play), `t_use`, and `t_gym` in parts (`--only=`).
- The disk D: has 18 GB left. Keep `shots/` small.

## Known errors
- Live bench: after a change of `shaders/human/shape.gdshaderinc` the old shape stays until `src/human/human_make.gd` is refreshed too.
- `Workspace requires trust approval before starting a session.` New sessions in this folder failed with it on 2026-12-22, because `git init` made the folder its own repository. Only the user can approve the folder. Never edit the trust settings.
- Gemini answered `Individual quota reached` on 2026-12-23. No review since then.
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

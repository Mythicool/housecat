# 25 December 2026, from 12:40: who works on what (read this after CLAUDE.md and COMMON.md)

The older table of this day is over: porch, doors, visitors, old tests and the browser version are done and committed. Base of everything below: `0960673`, all scripts clean, start, doors, visitors, porch, saves and gym green on the second computer (12:28).

| Who | Task | Its files. Nobody else touches them |
|---|---|---|
| session `g14` | the deed to the house (`G14.md`) | `src/goat/deed/`, `src/human/mind_day.gd`, `mind_scene.gd`, `tests/t_deed.gd` |
| session `g12` | the other cat (`G12.md`) | `src/goat/rival/`, `tests/t_rival.gd` |
| session `g13` | nobody will believe it (`G13.md`), first part 2, then 1, then 3 | `src/goat/ghosts/`, `src/house/light.gd` (one request "lamps on"), `cat_flop.gd` and `cat_stunt.gd` (one signal), `tests/t_ghosts.gd` |
| the lead ("Extra agents setup") | red old tests, speed, builds, everything that has no owner here | `tools/`, `src/goat/porch/`, old tests |
| Codex chat of the user | the look of Smokey (T02r) | `src/cat/cat_body*.gd`, `cat_motion_face.gd`, `cat_motion_poses.gd`, `shaders/cat/`, `tests/t_cat_portrait.gd`. **Open changes without a commit. Read them, never edit, stage or undo them** |
| Codex chat of the user | the look of the rooms and the garden (T05j and later) | `src/house/furniture/`, `src/house/garden.gd`, `shell.gd`, `openings.gd`, `shaders/house/`, `tests/t_interiors.gd`. The same rule |

## Rules for today
- One checkout for all, branch `main`. **Commit with `bash tools/ci.sh "message" paths ..`**: it takes only your paths and leaves the staged files of others alone. Commit every working step at once. Never push, never publish, no branches, no stash, no reset, no clean.
- Tests go to the second computer: `WITH="src/goat/deed src/human/mind_scene.gd tests/t_deed.gd" bash tools/hp.sh <<'L'`. That is the last commit plus your files, so open files of others disturb nothing. Five places for all of us: send short parts, `FIRST=1` only for what you build right now.
- Pictures: `WIN=1 SIZE=640x360 .. bash tools/hp.sh` gives small ones without waiting here. The live bench on this computer only for a last look in full size.
- `src/goat/boot.gd`: add your one word to `PARTS` and one line to the comment, commit it at once. The folder also needs its own `boot.gd` with `steps()`.
- Saved life: register a keeper in `World.sim.keepers`. `Save.valid` checks the whole life since today. Unknown keepers may hold anything that JSON knows, only `at` has to be a list of numbers. When your data has a fixed form, add your row to `Save.MORE`. `t_chaos --only=seeds` proves that a wildly played life still fits.
- Picture layers: `1<<10` cat, `1<<11` Robin, `1<<12` robot, `1<<13` visitors. Free: `1<<14` for g12, `1<<15` for g13.
- Things that lie about are fine in `Props.INSIDE` and `Props.also` (the porch). `Bus.spells_end` ends everything of yours, `Bus.morning` begins a day.
- The user is away. Ask nothing, decide, write it into `docs/LOG.md`, go on. No subagents, no other sessions. Codex has 12 percent left until 26 December, 15:50, and the user's own chats need it: **no Codex jobs, no test desk today.** Gemini may judge a film sheet once or twice.
- A fault in a file of another owner: one line into `docs/reviews/open_faults.md`, then go on.
- Last message: at most 20 lines (what works, the proof, what is weak, what comes next).

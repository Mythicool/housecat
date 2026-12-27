# For every session that builds the Depot

The user said on 26 December 2026: "Design a new level area for the cat to play in and populate it with a fun, interactive, environment." and "do each task in a new session". You are one of these sessions. A lead has made the plan, checks your result and joins the parts.

Read in this order: this file, `docs/depot/PLAN.md`, `docs/depot/CONTRACTS.md`, your brief `docs/depot/briefs/<your task>.md`. Then use `docs/depot/CHEATS.md` as a dictionary: it lists the functions of the old code with signatures, so you need not read the old files. Look into an old file only for a line that you call. From `docs/DESIGN.md` read the part "Look".

## The one hard rule: no existing file changes
Others develop the game in this same folder at this same time, and more than 300 files hold changes that are not committed. The user said: "don't change any of the existing code."
- You write **new files only**, and only in `game/src/depot/`, `game/shaders/depot/`, `game/tests/t_depot_*.gd`, `docs/depot/`, `tools/depot/`, `shots/depot/`. Your brief names your part of them. Nobody else writes there while you work.
- Never edit, move, format, stage or undo anything else. That includes everything of the Under (`game/src/under/`, `tools/under/`, `docs/under/`: four sessions work there), `docs/LOG.md`, `docs/TASKS.md`, `HANDOFF.md`, `CLAUDE.md`, `project.godot` and `tools/*.sh`. This replaces rule 7 of `CLAUDE.md`: your diary is the part STATE of your brief.
- You may `preload` and call old scripts. You may `extends` them. You may not change them.
- Never: `git add -A`, `git commit -a`, `git stash`, `git reset`, `git clean`, `git checkout`, `git restore`, branches, push.
- `bash tools/depot/guard.sh` before every commit. It must say `guard ok`.
- What cannot be done without a change in old code: one line in `docs/depot/WISHES.md` (file, line, the smallest change, what it would give). Then build the best way around it.
- **No `class_name` in new files.** Use `const Tags := preload("res://src/depot/tags.gd")` at the top of a file, or `load()` inside of a function when two files need each other.

## How to work
- Ask nothing, wait for nobody, start no subagents and no other sessions. Decide, write the reason into STATE, go on.
- Everything is code: no image, sound, model or font file, no download, no picture from a generator.
- **Best part first.** After 30 minutes something of yours should be fun to touch, even if it is plain. Then the look, then the rest.
- One commit for each working step: `bash tools/ci.sh "The Depot: what is new" <your paths>`. It takes only these paths and adds the line about the author. The subject always begins with "The Depot:".
- Aim at 60 to 90 minutes. After each larger step write STATE into your brief, short, so that a stranger can go on from there. A limit of the account can end your work in the middle of a sentence.
- Judge each thing by one question: would you press the key again?
- Typed GDScript, tabs, one thing per file, at most 500 lines. A comment says why, or which number was measured. No dead code, no clever one-line blocks. Names and texts in plain English. The words of the cat and of the machines are short, dry and funny.

## Tests: on the second computer (HP), not on this one
The user plays and works on this computer, its memory is nearly full (2 GB left on 26 December, 21:40), and drive C: has 7 GB.
```
bash tools/depot/test.sh belts ride,stop        # each part is a game of its own, side by side. Prints AT=<folder>
AT=<folder> bash tools/depot/test.sh belts ride # the same folder with your files as they are now: 20 s faster
CHECK=1 bash tools/depot/test.sh belts ride     # reads all scripts too. Before each commit
bash tools/depot/test.sh belts look,film        # parts named look.. or film.. have a window, the pictures come to shots/
JOBS=3 AT=<folder> PATCH="src/depot" bash tools/hp.sh piece <<< 't.say(World.cat.global_position)'      # a few lines of code in 25 s
```
- **Never more than three games at once on the HP** (`JOBS=3`, the wrapper sets it). It restarted once when its memory was used up.
- Split a test into parts that do not need each other, and start them in one call. A part ends within about a minute after the start of its game. Give every such call a time limit of 600000 ms.
- Half written files of another builder can break your test: `ONLY_MINE="<your files>" bash tools/depot/test.sh ..` takes the last commit plus yours.
- The good graphics card is in this computer. For the last look in full size and for speed only: `W=$(bash tools/copy.sh --with depot_mine src/depot shaders/depot depot.tscn tests/depot_bench.gd tests/t_depot_mine.gd)`, then `QUIET=1 TAG=x bash "$W/tools/gd.sh" 110 --resolution 2560x1440 -- --auto=t_depot_mine --mods=core,gen,house,props,cat --only=cost`. Twice in your task at most, one after the other, and look at `python tools/room.py` before: with less than 3 GB free wait.
- Look at every picture you make, from the height of the cat (0.3 m) and close up. A green test does not prove that it looks right. Would a stranger take it for a photograph? Then ask Gemini once or twice: `MODEL=gemini-4-neon-high bash tools/ask_gemini.sh "What looks fake? What is not funny?" shots/depot/a.jpg`.
- Never weaken a check to make it green. A pow with a negative base makes holes on the AMD card and not on the HP: write `pow(max(x, 0.0), n)`.

## Costs
60 pictures per second at 2560 x 1440 on the RX 6800 XT with a processor of 2011. While the cat is in the Depot: below 1500 draws, all scripts together below 3 ms, one part below 0.5 ms, at most 60 loose bodies awake in the whole hall. While the cat is at home: nothing at all. Each brief names your share. Merge what stands still into few meshes. What moves the same way is one `MultiMesh`. What only has to look alive moves in a shader. Loose bodies sleep until somebody comes.

## When you are finished
Everything committed, STATE written, `guard ok`. Then your last message, at most 25 lines, because the lead reads eleven of them: what works, the proof (lines of the test, names of the pictures), how others use it, what is weak, what you did not finish. Say it plainly.

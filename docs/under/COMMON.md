# For every session that builds the second place

Read this file, then `docs/under/PLAN.md`, then your brief `docs/under/briefs/<your task>.md`. After T0 is done also `docs/under/CONTRACTS.md`: it names every function that the place offers you. From the old documents read only the part "Look" of `docs/DESIGN.md` and the parts of `docs/ARCHITECTURE.md` that you use.

## The one hard rule: no existing file changes
The user develops the game with Codex **in this same folder at this same time** and said: "don't change any of the existing code". Some 150 files there hold changes of Codex that are not committed.
- You write **new files only**, and only in: `game/src/under/`, `game/shaders/under/`, `game/tests/t_under*.gd`, `docs/under/`, `tools/under/`, `shots/under/`. Your brief names your part of them. Nobody else writes there while you work.
- Never edit, move, format, stage or undo anything else. Also not `docs/LOG.md`, `docs/TASKS.md`, `HANDOFF.md`, `CLAUDE.md`, `game/project.godot`, `tools/*.sh`. This replaces rule 7 of `CLAUDE.md`: your diary is your brief, part STATE, and `docs/under/LOG.md`.
- Never: `git add -A`, `git commit -a`, `git stash`, `git reset`, `git clean`, `git checkout`, `git restore`, branches, push.
- `bash tools/under/guard.sh` before every commit. It must say `guard ok`.
- What cannot be done without a change in old code: write one line into `docs/under/WISHES.md` (file, line, the smallest change, what it would give), build the best way around it, go on.
- **No `class_name` in the new files.** A new global name would change the class list that Codex' programs read, and a double name breaks the whole game. Use `const Air := preload("res://src/under/air.gd")` at the top of the file, or `load()` inside of a function when two files need each other. Types work with such a constant: `var air: Air`.

## How to work
- Ask nothing, wait for nobody, start no subagents and no other sessions. Decide, write the reason into STATE, go on.
- Everything is code: no image, sound, model or font file, no download.
- Best part first. One commit for each working step: `bash tools/ci.sh "The Under: what is new" <your paths>` (it takes only these paths). End your commit text as `tools/ci.sh` does it.
- Aim at 60 to 90 minutes. After each larger step write STATE into your brief, short, so that a stranger can go on from there. A limit of the account can end your work in the middle of a sentence.
- Judge each thing by one question: would you press the key again?
- Typed GDScript, tabs, one thing per file, at most 500 lines. A comment says why. No dead code, no clever one-line blocks. Names and texts in plain English. Words of the cat are short, dry and funny.

## Tests: on the second computer (HP), never on this one
Codex uses this computer for its own tests. The HP is faster, and it gets a clean copy: the last commit plus your files, so half finished files of others disturb nothing.
```
WITH="src/under shaders/under tests/under_bench.gd tests/t_under_mine.gd" bash tools/hp.sh <<'L'
check
a1 120 --auto=t_under_mine --mods=core,gen,house,props,cat --only=first
a2 120 --auto=t_under_mine --mods=core,gen,house,props,cat --only=second
L
AT=<the folder that the call before has printed> PATCH="src/under" bash tools/hp.sh piece <<< 't.say(World.cat.global_position)'      # a few lines in 25 s
WIN=1 SIZE=640x360 WITH=... bash tools/hp.sh <<< "f1 150 --auto=t_under_mine --only=film"                                       # with pictures, they come to shots/
```
- **`JOBS=3` before every call of `tools/hp.sh`** (`JOBS=3 WITH=.. bash tools/hp.sh ..`). On 26 December at 14:37 the HP restarted because its 16 GB of memory were used up: a game with the whole place needs about 3 GB, and five ran at once. `JOBS` counts the games of all sessions, so it only helps when everybody sets it. Load only the parts that your test needs (`await there([&"mine"])`).
- **Split a test into parts that do not need each other and start them in one call.** Each part should end within about a minute after the start of the game. Give every such call a time limit of 600000 ms.
- `T0` made `game/tests/under_bench.gd`: extend it, it brings the cat to the place in one line.
- The live bench on this computer (`BENCH=under_<task> bash tools/live.sh start ..`) only for the last look in full size, for speed with `QUIET=1`, and never longer than you look. Close it.
- Look at every picture you make: from the height of the cat (0.3 m), and close up. A green test does not prove that it looks right. Would a stranger take it for a photograph? Then ask Gemini once or twice (its allowance is used up on 26 December until about 15:00: until then judge alone, strictly, and say so in your report): `MODEL=gemini-4-neon-high bash tools/ask_gemini.sh "What looks fake? What is not funny?" shots/under/a.jpg`.
- Do not play the old tests, the lead does that at the end. Never weaken a check to make it green.

## Costs
60 pictures per second at 2560 x 1440 on the RX 6800 XT with an old processor. While the cat is in the place: below 1500 draws, all scripts of the place together below 3 ms, one part below 0.5 ms. While the cat is in the house: nothing at all (`process_mode` disabled, hidden). With wave one (T1 T3 T4 T5) it is 970 draws, 9 ms of the card and 13 million triangles at the worst place, so the seven parts that come share 500 draws and 5 ms: aim at 70 draws for yours, seen from the overlook. Merge what stands still into few meshes, move with shaders what only has to look alive, keep loose bodies asleep.

## When you are finished
Everything committed, STATE written: `bash tools/under/gate.sh done <your task>`. Others wait for exactly that. `bash tools/under/gate.sh show` says who runs.

## Last message
At most 20 lines: what works, the proof (lines of the test, names of pictures), how others use it, what is weak, what comes next. Say plainly what you did not finish.

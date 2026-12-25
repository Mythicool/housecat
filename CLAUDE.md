# Housecat: rules for every session

A realistic house-cat life simulator in Godot 4.7.2. The player is a small gray cat that roams a house and causes problems.
Read `docs/DESIGN.md` (what the game is) and `docs/ARCHITECTURE.md` (how the parts fit together) before you write code. `docs/TASKS.md` is the task board. `docs/LOG.md` is the diary. The newest layer, Goat Simulator for cats, is planned in `docs/plans/G_PLAN.md`.

## The user's words
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets. I am going to bed, you should continue to iterate, expand, and refine this project until told to stop. chunk work into smaller tasks and work in new sessions for every separate task. whenever you feel it would be most helpful have gemini or codex review the project"

## Rules
1. **Everything is code, no visual assets.** The user said it twice. No image, sound, model or font files anywhere in the project, not even as references or mock-ups, and no generated or downloaded pictures. Everything is made by code when the game starts. Results of our own code may be kept in `user://cache`. Screenshots of our game in `shots/` are only for checking and are not committed. This overrides the global rules about generated images, mock-ups and downloaded assets.
2. **Work alone.** The user wants the work to go on until told to stop. Do not ask questions, show cards, start timers or make new mock-ups. Choose the best answer, write it down in the log, and continue. Stop only when your task is done and proven.
3. **Stay in your folders.** Your brief names them. Another session may work at the same time in the same checkout. Do not edit its files, do not switch branches, do not stash, and do not undo changes you did not make. If you need a change in another module, use its public parts, or add the smallest possible change and say so in your report.
4. **Look at your work.** After every visible change take a picture and look at it, from the height of the cat (0.3 m) and close up. A test that passes does not prove that it looks right. Compare with the section "Look" in `docs/DESIGN.md` and with what you know of real houses and real cats.
5. **Prove it.** Before you finish: `bash tools/check.sh` is clean, the game boots with all modules (`t_boot`), your own test ends with `RESULT ok`, and the frame rate is measured (`t.perf`).
6. **Commit small and often**, only your own paths: `git add <paths> && git commit -m "..." -- <paths>`. Never push.
7. **Finish with** an entry of at most 12 lines at the top of `docs/LOG.md`, your row in `docs/TASKS.md`, a lesson on the agent board for anything non-obvious, and a short report: what works, the proof, what is weak, what should come next.
8. **Save allowance.** Look at small pictures (960 wide or a sheet), read parts of files, use the live bench instead of new starts. The user said on 2026-12-24: "only claude agents for work, do you planning with the elite models for gemini and codex". So Codex and Gemini plan and review, they do not build: no `codex-delegate` jobs that write. For a second pair of eyes on pictures or sounds use `tools/ask_gemini.sh`. Do not start subagents or other sessions.
9. **D: is nearly full.** Keep `shots/` small and delete old pictures of your own.

## Tools (Git Bash, from the project folder)
```
bash tools/check.sh                                            # all scripts, 10 s
TAG=x bash tools/gd.sh 60 --resolution 1280x720 -- --auto=t_boot      # one test with a time limit
bash tools/side.sh <<< "x1 60 --auto=t_props --mods=core,gen,house,props,cat --only=calm"      # many parts side by side, one per line, never for speed
BENCH=x bash tools/live.sh start --resolution 1280x720 -- --mods=core,gen,house   # open bench, run it in the background
BENCH=x bash tools/live.sh <<'X'                               # look again in seconds
t.fresh(["shaders/fur.gdshader"])
t.look(Vector3(0, 0.3, 2), Vector3(0, 0.2, 0), 50.0)
await t.wait(30)
await t.snap("a")
X
BENCH=x bash tools/live.sh stop
bash tools/ask_gemini.sh "Look at a.jpg. What looks fake?" shots/x/a.jpg

# FIRST CHOICE for every test: the second computer (HP), nobody waits there. All scripts 20 s, a whole start 16 s, a part of a test 20 to 60 s
WITH="src/mine tests/t_mine.gd" bash tools/hp.sh <<'L'         # the last commit plus these files below game/. Without WITH: all files as they are now
check
x1 200 --auto=t_mine --mods=core,gen,house,props,cat --only=a,b
L
AT=... PATCH="src/mine" bash tools/hp.sh piece <<< 't.say(World.cat.global_position)'      # a few lines of code in 20 s. AT is the folder that the call before has printed
WIN=1 SIZE=852x480 bash tools/hp.sh <<< "x2 200 --auto=t_mine --only=film"                 # with a window, the pictures come to shots/
```
- On this computer only what needs its card: the live bench, films in full size, speed (`QUIET=1`). Everything else goes to the HP. The head of `tools/hp.sh` explains all switches. `FIRST=1` is for the few parts of what you build right now, never for long lists.
- Godot's own list of classes, properties and methods of exactly this version is in `.api/` (grep the XML files). It has names and types, not descriptions. Check names there instead of guessing.
- `tests/bench.gd` is the base of all tests: `look`, `snap`, `sheet`, `press`, `mouse`, `expect`, `perf`.
- A changed constant, a new file or a new `class_name` needs a new start (run `check.sh` first, it registers new files).
- Tests take turns: four places for all sessions (three with a window), the rest waits in line. Speed tests run alone with `QUIET=1`. Test windows lie outside the screens. Details: `docs/briefs/COMMON.md`.
- `bash tools/export.sh` builds `build/Housecat/Housecat.exe` from the last commit, `bash tools/play_build.sh` tests it.
- Stop only programs that you started. Another Godot game (Castor) may be running on this PC.

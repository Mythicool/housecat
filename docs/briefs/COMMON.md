# For every task agent

- Read `CLAUDE.md`, `docs/DESIGN.md`, `docs/ARCHITECTURE.md`, the newest entries of `docs/LOG.md`, then your brief. Read the header comments of the modules you use (`kit.gd`, `mats.gd`, `light.gd`, `cat.gd`, `cat_body.gd`), they explain the public functions.
- Ask nothing and wait for nobody. The user may be awake and use this PC. Decide, note it in `docs/LOG.md`, and continue until DONE WHEN is met and proven.
- Everything is code: no image, sound, model or font files anywhere, not even as references. Caches go to `user://cache`.
- Other agents work in the same checkout. Touch only the files that your brief names. No branches, no stash, no reverts of changes that are not yours. Ignore mistakes that `tools/check.sh` reports in files of others. If you need a tiny change in another module, make the smallest one possible and report it.
- Use your own `TAG` and `BENCH` name (the short name of your task). Load only the modules you need with `--mods=`. The processor (i7-2600K) is shared, so frame rates are noisy: judge your scripts by the time spent inside them. Stop only programs that you started.
- Allowance is limited. Plan first, write whole files, test in batches, look at few and small pictures (one sheet instead of six pictures), and do not polish what nobody sees. Aim to finish within about 90 minutes of work.
- Look at your pictures strictly: does it look like a photograph from cat height? Then ask Gemini once or twice (`tools/ask_gemini.sh`) for the biggest faults.
- Commit small and often, only your own paths: `git add <paths> && git commit -m "..." -- <paths>`. Never push. End commit messages with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.
- At the end: `tools/check.sh` clean, `t_boot` with all modules, an entry of at most 12 lines in `docs/LOG.md`, your row in `docs/TASKS.md`, and a lesson on the agent board only for something that will surprise others.
- Your final message goes to the main session. Under 35 lines: what works, proof, how others use it, what is weak, what should come next.

## Several sessions at once
- `docs/TASKS.md` says who works on what. Write only to your files. Read `docs/LOG.md`, `docs/TASKS.md` and `HANDOFF.md` again right before you change them, change only your lines, and commit at once. When git says that `index.lock` exists, wait five seconds and try again.
- **Tests go to the HP first: `tools/hp.sh` (CLAUDE.md, Tools).** What follows about places and waiting is only about this computer.
- Tests take turns by themselves (`tools/env.sh`, `tools/turn.py`): at most four games at once for all sessions together, three of them with a window. The rest waits in line, first come, first served, and costs nothing while it waits. So start all parts that you need at once, and do not write waiting loops of your own. A test may wait, so start every command that opens Godot with a time limit of 600000 ms. Keep single tests short, and put parts that do not need each other into one `tools/side.sh`.
- Speed tests: `QUIET=1 TAG=... bash tools/gd.sh ...`. Nobody else can test meanwhile, so keep them below 90 seconds and measure rarely. Without `QUIET=1` pictures per second say nothing.
- At most two live benches are open for all sessions. Stop yours (`live.sh stop`) as soon as you do not look any more. It closes by itself after 5 minutes without a piece.
- Windows of tests lie outside the screens and do not take the keyboard. `--show` puts one on the screen, do not use it.
- A broken file of another session can make `t_boot` fail for a few minutes. Look whose file it is, load only your modules (`--mods=`), and try again later.

## Test desk (from 2026-12-24, 15:55)
The user: "push the tests to gemini and codex". **You build, the desk tests.** Codex writes tests and explains what is red, Gemini judges films, a script plays the game. It costs no Claude allowance.
- You run yourself only what you need to go on: one short look at your own part after a step (about a minute), the live bench, `tools/check.sh`.
- Everything else goes to the desk: the old tests that a brief names, the whole list of your own test, runs with many seeds, films that need a judgement, and new test files or parts.
```
bash tools/desk.sh H3 "The bag is new. What is red, and why?" --film shots/h3/bag.jpg <<'X'
h3_goat 200 --auto=t_goat --mind
h3_stunt 240 --auto=t_stunt --only=camera,slide
X
bash tools/desk.sh H3 --write game/tests/t_gadgets.gd "Part label: the label goes from paw to tail to Robin's sock to the robot, washing takes it off .." <<'X'
h3_label 120 --auto=t_gadgets --mind --only=label
X
```
- It returns at once and prints the path of the answer. Do not wait: begin the next part, and read the answer when it is there (`until [ -f <answer> ]; do sleep 5; done; cat <answer>` in the background tells you). Tags are your own, they must not be used twice at the same time.
- A test file belongs to one writer at a time: while Codex writes it, leave it alone.
- Codex is often right and sometimes wrong. Look at the line that it names before you repair, and repair the game, not the test, when the game is wrong.
- All old tests run every hour or so on a clean copy of the last commit, the main session does that. What is red there lands in `docs/reviews/open_faults.md` with an owner. So you need not prove the old tests of your brief yourself: name in your report which ones the desk has shown green.

## Tests without a window (from 2026-12-24, 19:05)
A game with a window reserves 2.8 to 3 GB, and Windows has little left. At 19:00 the page file had filled drive C: and Codex crashed. So:
- **`BLIND=1`** before `gd.sh` or `side.sh` for everything that needs no picture: no window, 0.8 GB, fixed steps of 1/60 s. A busy computer cannot make a check red there, so a red check is real. No sound, no graphics device, pictures are empty. `World.drawn()` instead of `await RenderingServer.frame_post_draw`, or a blind test waits for ever.
- `FPS=60` the same with a window, for films. Costs, slow motion (`Slow` counts the real clock) and `QUIET=1` need neither.
- A test waits by itself until there is memory. Close your live bench when you do not look.
- **Files of others do not compile, or you change something that all load?** `W=$(bash tools/copy.sh --with h8 src/goat/office tests/t_office.gd)` makes a copy of the last commit plus your files, `bash "$W/tools/gd.sh"` tests there. Your half written files stop nobody then, and theirs do not stop you.
- The desk takes a copy of the last commit, so commit before you hand in.

## The nonsense (G1 to G9, from 2026-12-24)
- The plan is `docs/plans/G_PLAN.md`, your brief is `docs/briefs/G<number>.md`. The user wants "features that are fun to play, somewhat like Goat Simulator but for cats". Judge everything you build by one question: would you press the key again?
- Only Claude agents build. Codex and Gemini may be asked for a review: once in each package show your best film sheet to Gemini (`tools/ask_gemini.sh`, "What looks wrong, what is not funny?").
- The files that you own are named in your brief, and nobody else touches them while you work. In the files of others you may add one small thing when nothing else helps (a metadata, a signal call), commit it at once and say so.
- Others build the other parts at this moment. Call their public functions only after `has_method`, and send your own signals even when nobody listens yet.
- `at` numbers of boot steps: after 700, and what stands on the floor before 600.
- Leave time for the hand: play your part with the keys of the bench in many combinations, film it, and change what feels slow. A trick that needs an explanation is not finished.

## Allowance
All sessions and agents share one five-hour limit and one weekly limit. The user said on 2026-12-24: "dont stop burn till 100, but write a handoff for me to switch claude accounts ay 92%". This replaces the older rule that stopped at 80 percent. The 92 percent are those of the **five-hour limit**: "handoff for second account should be at 92% of the 5hr limit not the weekly".
- Nobody stops because of a limit. It can end your work in the middle of a sentence, so commit every working step at once, and keep STATE in your brief current: the next account goes on from there.
- At 92 percent of the five-hour limit the main session writes `HANDOFF.md` for the change to the second account. Agents do not do this, they go on.
- Write the state of your work under "STATE" in your brief after every larger step, short, so that a stranger can go on from there.
- Five-hour limit reached: the work simply waits until it renews.

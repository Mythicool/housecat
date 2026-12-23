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
- Tests take turns by themselves (`tools/env.sh`): three places for all sessions together. A test may wait, so start every command that opens Godot with a time limit of 600000 ms. Keep single tests short, and put parts that do not need each other into one `tools/side.sh`.
- Speed tests: `QUIET=1 TAG=... bash tools/gd.sh ...`. Nobody else can test meanwhile, so keep them below 90 seconds and measure rarely. Without `QUIET=1` pictures per second say nothing.
- At most two live benches are open for all sessions. Stop yours (`live.sh stop`) as soon as you do not look any more. It closes by itself after 5 minutes without a piece.
- Windows of tests lie outside the screens and do not take the keyboard. `--show` puts one on the screen, do not use it.
- A broken file of another session can make `t_boot` fail for a few minutes. Look whose file it is, load only your modules (`--mods=`), and try again later.

## Allowance
All sessions share one five-hour limit and one weekly limit. Look with `mcp__ccd_session_mgmt__get_usage` before every larger step.
- Five-hour limit at 85 percent: commit what works, write the state into your brief under "STATE", start `sleep` in the background until the limit renews, and go on then.
- Weekly limit at 80 percent: commit, write the state into your brief under "STATE", and end with your report. The user needs the rest.
- Your memory half full: the same, commit, state, report. The main session starts a fresh session with your brief.

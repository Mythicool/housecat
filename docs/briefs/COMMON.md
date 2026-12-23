# For every task agent

- Read `CLAUDE.md`, `docs/DESIGN.md`, `docs/ARCHITECTURE.md`, the newest entries of `docs/LOG.md`, then your brief. Read the header comments of the modules you use (`kit.gd`, `mats.gd`, `light.gd`, `cat.gd`, `cat_body.gd`), they explain the public functions.
- The user is asleep. Ask nothing and wait for nobody. Decide, note it in `docs/LOG.md`, and continue until DONE WHEN is met and proven.
- Everything is code: no image, sound, model or font files anywhere, not even as references. Caches go to `user://cache`.
- Other agents work in the same checkout. Touch only the files that your brief names. No branches, no stash, no reverts of changes that are not yours. Ignore mistakes that `tools/check.sh` reports in files of others. If you need a tiny change in another module, make the smallest one possible and report it.
- Use your own `TAG` and `BENCH` name (the short name of your task). Load only the modules you need with `--mods=`. The processor (i7-2600K) is shared, so frame rates are noisy: judge your scripts by the time spent inside them. Stop only programs that you started.
- Allowance is limited. Plan first, write whole files, test in batches, look at few and small pictures (one sheet instead of six pictures), and do not polish what nobody sees. Aim to finish within about 90 minutes of work.
- Look at your pictures strictly: does it look like a photograph from cat height? Then ask Gemini once or twice (`tools/ask_gemini.sh`) for the biggest faults.
- Commit small and often, only your own paths: `git add <paths> && git commit -m "..." -- <paths>`. Never push. End commit messages with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.
- At the end: `tools/check.sh` clean, `t_boot` with all modules, an entry of at most 12 lines in `docs/LOG.md`, your row in `docs/TASKS.md`, and a lesson on the agent board only for something that will surprise others.
- Your final message goes to the main session. Under 35 lines: what works, proof, how others use it, what is weak, what should come next.

# Handoff: Housecat (25 December 2026, 06:11, five-hour limit at 91 percent)

**Play it in the browser: https://housecat-game.netlify.app** (public; the code stays private at `github.com/Mythicool/housecat`). Windows build: `build/Housecat/Housecat.exe` (`8c68a84`, still without the porch).

The project lives in `F:\CLAUDE PROJECTS\housecat`. `D:\CLAUDE PROJECTS\housecat` is only a link to it: never delete it with a recursive command.

## Next 3 steps
1. **See who still works.** `list_sessions {"linked": true}`. The limit probably ended all five sessions in the middle of their work soon after 06:11. Same account after 08:00: the app may continue them by itself, so look before you start anything twice. Other account: none of them runs, start each one again (table below), all in one message in the turn of the user, one session for each task, with its brief and this line: "The work of the session before you lies in the folder without a commit. Read it, finish it, commit it."
2. **Work without a commit** belongs to h6b (porch, snowman, icicles, sounds of snow), g10 (cat_squeeze, shaders of the cat, door, callers) and h5 (`src/goat/visitors/`, `t_visitors.gd`). Never reset, clean or stash this folder. A copy of all open files lies in Git: `git log --all --oneline refs/snapshots/20261225-0610`, one file of it: `git show refs/snapshots/20261225-0610:<path>`.
3. **When a package has landed**: `check.sh`, `t_boot --ui --mind`, its report, then `bash tools/push.sh` (only the lead pushes). When `docs/briefs/H6b.md` says `REPAIRS IN:`, w3 brings the porch online and j4b makes the Windows build. Then the next round: G14 and G12 (needs `garden.gd` from h6b), then G13 (needs the second body of G12), then P4 (speed, needs the computer alone, `docs/briefs/G9.md` part G9c). `src/goat/boot.gd` needs the folders `deed`, `rival`, `ghosts` in `PARTS`.

## Who works now (started 05:40, account two, all in this folder)
| Session | Task | Brief |
|---|---|---|
| `local_d605d3e7-c961-407e-8657-f2c1d6a4ca90` | H6b: porch repairs, then snowman, icicles, shovel | `docs/briefs/H6b.md` |
| `local_5155926a-31b9-42b7-8c98-1578db74609d` | J4b: old tests, test desk, Windows build | `docs/briefs/J4b.md` |
| `local_2942d0c6-f216-4aff-880c-d608c1c0fe39` | W3: the porch in the browser version | `docs/briefs/W3.md` |
| `local_cadd0613-69b0-4bb6-a1bd-bbf9fced4f0c` | G10: doors, the liquid cat | `docs/briefs/G10.md` |
| `local_857691fe-762d-4bb3-943e-f01c937249c1` | H5: visitors, plumber and guest | `docs/briefs/H5.md` |
| `local_891d011a-e3e0-45b5-a35e-c68bc261cdc8` | the lead (plans, checks, pushes) | `docs/briefs/NIGHT.md`, `docs/briefs/DAY.md` |

Which files belong to whom: `docs/briefs/DAY.md`.

## Goal
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets." Then: "continue to add features that are fun to play. somewhat like Goat Simulator but for cats." Then: "push this project to github and make it playable online." Then: "continue the development of the main game. enlist gemini and codex and yourself to get it done. start new sessions for each new task." All words of the user and the decisions made for them: `docs/HOW_WE_WORK.md`.

## Current state
- `cb679fb` was checked after the restart of the PC (05:09): 455 scripts clean, the whole game starts. Green since the last handoff: `t_cat_house`, `t_house`, `t_living`, `t_shadows`.
- The porch (H6) is in `main`, five checks of `t_porch` are red, the list with exact texts is in `docs/briefs/H6b.md`.
- The review of the porch is done: nine proven faults with repairs in `docs/reviews/porch_review_world.md` and `porch_review_seams.md`. h6b got them at 05:51.
- The browser version has the game up to `8e83be6`, without the porch.
- The briefs G12 G13 G14 were checked against the code of today: `docs/plans/G_check5_codex.md` (read it together with the brief).
- **State of the five at 06:11**: j4b committed (`1f656d8`), found the crash with exit 139 (a film of the pet camera was still being written when the program ended, repaired in `1ab925d`), STATE is written, the test desk plays on by itself. w3 committed on `browser` (`fe2294e`), the porch fits the browser now, not checked and not published yet, STATE in `docs/briefs/W3.md`. g10 has written STATE in `docs/briefs/G10.md`, its code has no commit yet. h6b and h5 have neither a commit nor STATE: read their files and the last words of their sessions (`py -I ~/.claude/skills/resume-after-account-switch/sessions.py`).
- **Allowance**: five sessions at the highest effort used the five-hour limit in 45 minutes (4 percent at 05:30, 31 at 05:40, 59 at 05:51, 72 at 06:00, 91 at 06:10). It is renewed at 08:00. Three sessions, or a lower effort for the ones that mostly wait for tests, last longer.

## Known errors (exact text)
- `The 'gpt-6.3-astra' model is not supported when using Codex with a ChatGPT account.`: Codex was started without a model. Use `codex-delegate` with a tier, or `-m gpt-6-astra`.
- A session cannot start new sessions in a turn that a timer or another session began (the app refuses it). It works in a turn of the user, and in the turn that the app begins when all started sessions have ended.
- `BUG, indexing did not unpair geometries from light.` and `[exit 139]` at the end of a test: a crash while the program ends, h6b and j4b look for the cause.
- All others: `docs/HOW_WE_WORK.md`, section "Known errors".

## Run and test (Git Bash, from the project folder)
```
bash tools/check.sh                                                              # all scripts
BLIND=1 TAG=x bash tools/gd.sh 120 -- --auto=t_boot --ui --mind                  # no window, no false reds
bash tools/desk_run.sh                                                           # the test desk (background), one for all
bash tools/export.sh && LIMIT=240 bash tools/play_build.sh                       # Windows build
```

## Files
`docs/DESIGN.md` what the game is. `docs/ARCHITECTURE.md` how the parts fit. `docs/HOW_WE_WORK.md` words of the user, rules of this PC, known errors. `docs/TASKS.md` the board. `docs/LOG.md` the diary. `docs/briefs/` one brief for each task, `COMMON.md` for all. `game/src/goat/` the nonsense layer. `game/tests/` one test for each part.

## Open questions for the user
None waits for an answer. For the user to do when they like: free the disk of the HP mini (0.1 GB left, so it cannot help).

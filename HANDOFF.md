# Handoff: Housecat (25 December 2026, 05:45)

**Play it in the browser: https://housecat-game.netlify.app** (public; the code stays private at `github.com/Mythicool/housecat`). Windows build: `build/Housecat/Housecat.exe` (`8c68a84`, still without the porch).

The project lives in `F:\CLAUDE PROJECTS\housecat`. `D:\CLAUDE PROJECTS\housecat` is only a link to it: never delete it with a recursive command.

## Next 3 steps
1. **See who still works.** `list_sessions {"linked": true}`, then STATE in each brief and `git log --oneline -20`. After a change of the account none of them runs any more: start each unfinished one again with its brief (table below), one new session for each task.
2. **When a package has landed**: `check.sh`, `t_boot --ui --mind`, read its report, then `bash tools/push.sh` (only the lead pushes). When `docs/briefs/H6b.md` says `REPAIRS IN:`, w3 brings the porch online and j4b makes the Windows build.
3. **Next round**: G14 (the deed), G12 (the rival, needs `garden.gd` from h6b), then G13 (nine lives, needs the second body of G12), then P4 (speed, needs the computer alone, `docs/briefs/G9.md` part G9c). After that a new plan of Astra, Gemini and Claude as in `docs/plans/H_brief.md`.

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
- The review of the porch that the old account could not finish runs again: Codex Astra reads, Claude tries to refute. The answer comes into `docs/reviews/porch_review.md`.
- The browser version has the game up to `8e83be6`, without the porch.
- Codex Astra also checks the briefs G12 G13 G14 against the code of today. The answer comes into `docs/plans/G_check5_codex.md`. Without that file: start it again with `docs/reviews/brief_codex_check5.md`.
- **Allowance**: five sessions at the highest effort used 27 percent of the five-hour limit in their first ten minutes (4 percent at 05:30, 31 at 05:40, renewed at 08:00). When it ends, the sessions stop in the middle. What counts then is the last commit and STATE in each brief. Look at `git status` for work without a commit, read it, and give it to the new session of the same task.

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

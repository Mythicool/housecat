# 25 December 2026: who works on what (read this after CLAUDE.md and COMMON.md)

**07:10: the limit ended all five sessions at 06:14, and the user is on the first account again. Each task goes on in a fresh session with the same name and the same files (table below). The work of the session before you lies in the folder without a commit (h6b, g10, h5) or in the last commits (j4b, w3). Read it, finish it, commit it. Never reset, clean, stash or check out anything: a copy of all open files is `refs/snapshots/20261225-0613`. The lead is now the session "Extra agents setup".**
**Save the allowance: commit every working step at once, look at small pictures, do not wait in long loops, start no agents. When the five-hour limit is at 90 percent, write STATE into your brief, commit and stop. The app continues you when it is renewed (12:00).**

The PC restarted at 05:09 and the user changed the account. No older session is at work any more. Base of everything below: `cb679fb`, `check.sh` clean, `t_boot --ui --mind` ok (05:26).

| Session | Task | Its files. Nobody else touches them |
|---|---|---|
| h6b | the porch: repair what is red, then snowman, icicles, sled, magpie (`H6b.md`) | `src/goat/porch/**`, `garden.gd`, `openings.gd`, shaders `porch_*` `snow_*`, `t_porch.gd` |
| j4b | old tests green, sits at the test desk (`J4b.md`) | all old tests, small repairs in every module that has no owner in this table |
| w3 | the browser version gets the porch (`W3.md`) | the folder `browser/` only |
| g10 | doors (`G10.md`, check of Codex in `docs/plans/G_check3_codex.md`) | `door.gd`, `src/goat/doors/`, `cat_squeeze.gd`, `t_doors.gd` |
| h5 | visitors (`H5.md`, check of Codex in `docs/plans/H_check_codex.md`) | `src/goat/visitors/`, `t_visitors.gd` |

The briefs G10 and H5 are older than H1 to H9. Look at the code first where a line number no longer fits.

## Rules for today
- One checkout for all, branch `main`. Commit only your own paths, early and often, never `git add game`. Never push, never publish (only w3 publishes, only the lead pushes).
- A fault in a file of another session: one line into `docs/reviews/open_faults.md` with the owner, then go on.
- The newest words of the user about Codex and Gemini (24 December, 20:45): "enlist gemini and codex and yourself to get it done". So Codex may write well described pieces (`codex-delegate`, `write`, tier `workhorse`), on files that you own, and you check each result against the code. Without `--tier` or `-m` Codex answers `The 'gpt-6.3-astra' model is not supported`: always name the tier.
- Gemini works again (05:28).
- The user sleeps or is away. Decide, write it into `docs/LOG.md`, go on.
- A limit can end you in the middle of a sentence. Commit every working step, keep STATE in your brief current.
- Your last message goes to the lead, at most 20 lines: what works, the proof, what is weak, what should come next.

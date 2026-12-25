# Orders for fresh sessions (25 December, 08:55)

h6b is done (`bfcc1b3`). `REPAIRS IN:` stands in `H6b.md`, so j4b can build for Windows and w3 can bring the porch online.
**All tests go to the HP now: `tools/hp.sh`** (CLAUDE.md, Tools). A part of a test takes 20 to 60 seconds there, and nobody waits in line.

**09:10: all four run as agents of a workflow in the session of the lead. Use this file only when that session has ended before they were done.** The app refuses to start sessions in a turn that did not begin with a message from the user. Start them at the next message of the user, each with `context: fresh`, `use_worktree: false`, h5 and g10 with effort high, j4b and w3 with effort medium. Every order begins like this:

"You are session `<name>` of Housecat. Read `CLAUDE.md`, `docs/briefs/COMMON.md`, `docs/briefs/DAY.md`, then your brief, its STATE first. The work of the session before you lies in the folder without a commit: read it, finish it, commit it. Play your tests on the HP with `tools/hp.sh`. Never reset, clean, stash or check out anything. Never push. Save the allowance: small pictures, no long waiting loops, no subagents, commit each working step. Last message: at most 20 lines (works, proof, weak, next)."

| Name | Brief | Order of the steps | Done when |
|---|---|---|---|
| `j4b` | `J4b.md` | 1. `tools/export.sh`, `tools/play_build.sh`: the Windows build with the porch. 2. The red lines of `docs/reviews/hp_r1.md`. The second round of the same parts lies in `shots/h6/hp_r2_out.txt` (without a window) and `hp_r2w_out.txt` (with a window): only what is red twice is a fault. 3. Faults of the game first, then the tests. | list worked off, Windows build new |
| `w3` | `W3.md`, `browser/HANDOFF_W3.md` | Only the folder `browser/`. 1. Merge `main`, keep `WEB_BONES` and `WEB_LIGHT_OWN`. 2. Look, play with `web/play.js`. 3. Publish only when it is as good as the page online (60 to 63 s, 36 to 55 pictures per second). | the porch is on the public page, page checked |
| `g10` | `G10.md`, section G10 of `docs/plans/G_check3_codex.md` | 1. Commit what is there when `check` and `t_boot` are green. 2. Judge the picture of the cat that flows under a shut door, repair, test green. 3. The other parts, one commit each. Keep `powder` in the fur shaders (porch). The user's Codex chat works on the same cat shaders (T02r in `docs/TASKS.md`): add only the lines of the flow. | `t_doors` ok, film sheet looked at, LOG, TASKS |
| `h5` | `H5.md`, section H5 of `docs/plans/H_check_codex.md` | 1. Commit what is there, `visitors` not yet in `PARTS`. 2. One whole visit of the plumber, then the guest, with small sheets. 3. `t_visitors` green, then the one line in `boot.gd`, `t_boot`. | both visits from the bell to the goodbye, LOG, TASKS |

Small tasks for later: the magpie of the porch (`H6b.md`, part 3, number 5). Speed: from the rail of the porch into the house 33 pictures per second at 1920x1080 (2300 draws, 12 to 15 million triangles), aim 60, belongs to P4.

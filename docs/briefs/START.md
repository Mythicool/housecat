# Orders for fresh sessions (25 December, 07:15)

The app refuses to start sessions while the user is on Remote Control and the turn did not begin with a message from them. So the lead ("Extra agents setup") does h6b itself. The other four wait. Start them in one message at the next message of the user, each with `context: fresh`, `use_worktree: false`, h5 and g10 with effort high, j4b and w3 with effort medium. Every order begins like this:

"You are session `<name>` of Housecat. Read `CLAUDE.md`, `docs/briefs/COMMON.md`, `docs/briefs/DAY.md`, then your brief, its STATE first. The work of the session before you lies in the folder without a commit: read it, finish it, commit it. Never reset, clean, stash or check out anything. Never push. Save the allowance: small pictures, no long waiting loops, no subagents, commit each working step. Last message: at most 20 lines (works, proof, weak, next)."

| Name | Brief | Order of the steps | Done when |
|---|---|---|---|
| `g10` | `G10.md`, section G10 of `docs/plans/G_check3_codex.md` | 1. `check.sh`, `t_boot`, commit what is there. 2. Judge the picture of the cat that flows under a shut door, repair, test green. 3. The other parts, one commit each. Keep `powder` in the fur shaders (porch). | `t_doors` ok, film sheet looked at, LOG, TASKS |
| `h5` | `H5.md`, section H5 of `docs/plans/H_check_codex.md` | 1. `check.sh`, commit what is there, `visitors` not yet in `PARTS`. 2. One whole visit of the plumber in the live bench, then the guest, with small sheets. 3. `t_visitors` green, then the one line in `boot.gd`, `t_boot`. | both visits from the bell to the goodbye, LOG, TASKS |
| `j4b` | `J4b.md` | 1. See what the test desk has answered (`docs/reviews/desk_r1_*.md`), do not start it twice, one list of all red lines. 2. Faults of the game first, then the tests. 3. After `REPAIRS IN:` in `H6b.md`: `tools/export.sh`, `tools/play_build.sh`. | list worked off, Windows build new |
| `w3` | `W3.md`, `browser/HANDOFF_W3.md` | Only the folder `browser/`. 1. Read `browser/build/w3_chain.txt`, or start `w3_chain.sh` once. 2. Look, play with `web/play.js`. 3. Merge `main` after `REPAIRS IN:`, keep `WEB_BONES` and `WEB_LIGHT_OWN`. 4. Publish only when it is as good as the page online (60 to 63 s, 36 to 55 pictures per second). | the porch is on the public page, page checked |

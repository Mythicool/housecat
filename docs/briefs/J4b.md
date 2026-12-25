# J4b: all old tests green (second half of J4)

Read `J4.md` first. Its points 1 to 3 and 6 are done. The user (24 December): "push the tests to gemini and codex". So you open the test desk and direct it. You think about what is really broken, Codex explains and writes small repairs, and you check them.

## Work
1. **Open the desk**: `bash tools/desk_run.sh` in the background (one for all sessions, it died with the restart). Others hand their tests in there too.
2. **Hand in all old tests on the newest commit**, in independent pieces, all at once, for example `bash tools/desk_all.sh '^a_(boot|goat|stunt|props|use) ' j4b1` and so on, each in the background. The answers land in `docs/reviews/desk_<name>.md`. The queue lets at most four games run, so nothing gets overloaded.
3. Meanwhile the ones that are known to be red:
   - `t_run` ended with exit 139 (crash) without a window, after "a run that goes on at bedtime". Run it with a window, and find out what crashes. The porch tests end with 139 as well (`BUG, indexing did not unpair geometries from light.`), h6b looks into that. Tell each other when it is the same cause (open_faults.md).
   - `t_toys --only=toaster` (give it 320 s): 29 of 36 throws end on the cupboards, 34 are asked for. All misses come when the stick is moved 0.4 to 0.5 s late: H2 throws the cat farther out (`OUT` 0.95, before 0.6). Holding it away from the wall made it worse (26) and was taken back. Try `OUT` 0.75.
   - `t_mind --only=scenes --list=spared`: Robin pets the cat instead of being grateful.
   - `t_props`: an orange or a pen moves 3 to 15 mm when woken up. Red only without a window: old puddle, ball through the wall (`--only=push,wet`).
   - `t_use --only=knead` is red without a window and green with one. `t_goat --only=walls`, "an aimed jump", is red in two of ten runs.
   - `t_set.gd:337`, "wild strokes unroll all of it": J4 changed the paper roll since then, see whether it is still red.
   - `t_social`, `t_hours`, `t_human_way --only=map`, `t_roll` (third jet), `t_exit` on the newest commit.
4. Put the tests of H1 to H9 that are missing into `tools/desk_all.txt` (`t_visitor t_frame t_gadgets t_social t_hours t_replay t_office t_roll t_porch`), so that the desk plays them too from now on.
5. When the others have committed larger parts, play the list once more, and send each red line to its owner through `open_faults.md`.

Repair the game when the game is wrong, the test when the test is wrong. Never lower a threshold to make a test green. A red check that comes and goes: say how often in ten runs.

## Done
Every test of the list with its `RESULT` line in the table below, no crash at the end of a program, everything that is still red with its cause. Then a Windows build from the last commit: `bash tools/export.sh && LIMIT=240 bash tools/play_build.sh` (the build before goes to `build/Housecat_prev`). Wait with the build for the line `REPAIRS IN:` in `H6b.md`, so that the porch is in it.

## STATE (25 December, 12:15)
- Three rounds on the HP are done. What was repaired, why old checks were wrong and what is still red: `docs/reviews/hp_r3.md`. The test desk is not needed for this any more.
- `tools/desk_all.txt`: a line may say `--window` (proves nothing without pictures) or `--rate=240` (fixed pictures per second). `tools/hp.sh` understands both.
- Open, most important first: `charms1` wardrobe (H5), `office2` green key, `social2` spare and robot, `run2` slow and fridge, `wild2` the great run, `motion` turns, `replay1 2 3 6` on a computer with a larger card.
- My scripts: `shots/j4b/ci.sh "message" paths` commits only these paths through an index of its own. `shots/j4b/put.sh <AT>` sends changed copies from `shots/j4b/w/game` to one run on the HP, so prints for a search never lie in the common folder.
- Not touched: `t_set.gd:337` (paper roll), `t_gym --only=tight`, `t_exit` that sometimes crashes while it closes.

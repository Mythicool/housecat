# Round two (G5 to G8): what was open when its agents were cut off (2026-12-24, 12:12)

The four agents of round two were in their last test runs when the limit ended them, so none of them wrote a report. The main session has collected this from their commits, tests and transcripts at 12:35. All work is committed (last commit `e9bd2b1`, and the test of G8 after it). Every part of the briefs G5 to G8 exists. What was still red, and in which test, stands here. The computer was busy with three tests and more at that time, so some of it may come from a slow computer: **look first if it is red alone.**

Nobody has written the entries in `docs/LOG.md` and the rows in `docs/TASKS.md` for G5 to G8, and G6 has no STATE in its brief. Who finishes a package writes them.

## First of all (P2): the mug
`t_demo` in the finished program is red since round two: the cat stands on the coffee table, strokes with the paw four times, and the mug beside it does not move ("0 fell, 0 broke"). It was green on `e28577c`, apart from the view of the camera. Pushing a mug over the edge is the heart of this game: the calm swat and the slow push have to work exactly as before round two. Find out if the paw (G5, wider aim) takes something else now, or if only the test stands wrong. `TEST=t_demo bash tools/play_build.sh` tests the finished program, `TAG=x bash tools/gd.sh 90 --resolution 1280x720 -- --auto=t_demo` the project. The picture is `shots/build/demo.jpg`.

## G5 teeth and claws (`t_bite`)
- `tow`: the robot tows a limp cat out of the utility room, and in a turn the cat is pressed through the floor (y -0.07), `_stay_safe` in `cat.gd` rescues it and the teeth let go ("The cat was lost at (-1.40, -0.07, -3.43)"). Red also after the repair in `2492d64`. Before, a tow through three rooms was filmed once, and a false rescue came at 19.3 m.
- `throw`: the milk carton left with 3.8 m/s after a whirl of 10.5 rad/s (wanted: up to 9). Not run again after `2492d64`.
- `air`: a rally of only one hit before `2492d64`, not run again after it.
- Not run at the end: `sock`, `cloth`, `bungee`, `calm`, `cost` on the last commit, and the old tests `t_props --only=hands,push`, `t_use`, `t_goat`, `t_stunt`.

## G6 bells and charms (`t_charms`)
- `reach`: three of the nine bells were not reached with the keys: lamp of the living room (4.62, 1.42), television, door frame of the hall. Fault of the bot or of the place: find out. The handover of G6 says that the start place in the test was bad for one of them.
- `seams` (charms while something else begins): ran into its time limit of 300 s without a word. Not proven.
- `pairs` 17 ok. `bells wear meow static toast dot` ran without FAIL, but the run ended before its result line.
- Not run at the end: `heavy`, `rubber`, `save`, `cost`, `t_ui`, `t_sim --only=save`, `t_mind --only=words,cost`.
- Codex at 11:05: the lamp bell hangs on the floor lamp, not on the swinging shade of G8. `toast.gd` gave more points every second instead of 12 (look if it is repaired).

## G7 secrets (`t_secrets`)
- Green on the last commit: `shop can council deliver stop save`, ducks once.
- `ducks`: "claws opens it" red once. Also an engine error: "Lambda capture at index 0 was freed" while the ducks pour out.
- `catnip`: "a stroke moves it, 0.5 m/s" red twice. "Round 1 and 2: off it goes" red once, green once.
- `chicken`: earlier red, then repaired. Last run: "they stand", "a meow, and it listens", "they answer each other" red in a run together with `chicken` and `save`, green when `can` ran alone. So something of the chicken or of the save leaks into the next part.
- `theft` with a real Robin: only "Robin fetches a parcel" was red at 11:34, repaired at 12:11 for `deliver`. `theft` was not run again.
- Longest picture 300 to 640 ms in films on the busy computer. Not measured with `QUIET=1`.

## G8 sounds, carpets, robot, lamps, soap (`t_toys2`, `t_sound`)
- `rug ends robot lamp soap` green (29 ok) without Robin.
- `robin` (with `--mind`): three red: "the robot takes Robin's ankles", "the carpet goes away under Robin", "Robin gets the feet off the floor" (stood at (1.0, 0, 0.3)). In one run Robin was somewhere else because the plan of the day sent them on.
- `show` (one minute of nonsense as film and sound) ran green once, the last version with toaster and lamp was not looked at.
- Not run at the end: `cost`, `t_sound`, `t_toys`, `t_set --only=robot`, `t_shadows`, `t_human_way --only=map`, `t_stutter`.

## Results of the main session on a clean copy
See `docs/reviews/round_two_tests.md` (comes about 13:00).

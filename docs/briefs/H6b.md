# H6b: the porch, second half (TAG h6)

Read `H6.md` with its STATE first (every file of the porch and how to look at it), and the section H6 of `docs/plans/H_check_codex.md`. The first half is in `main` since `de18005`.

## 1. Repair what is red (the last runs, 05:03 to 05:06)
Codex Astra and two skeptics read the porch code at this moment. The lead sends you what they have proven. Check it, repair it.
- `FAIL  Robin is in the way, and then not any more (ball at (-3.9, 0.2, 2.3), rest)` and `FAIL  Strike`: the ball hits Robin's capsule and stands still before `SnowBall._strike` sees its speed. Proposal: take `World.L_HUMAN` out of `collision_mask` in `SnowBall.start`, `_strike` works by distance.
- `FAIL  1.7 m, through [], it ends with: wall`: one of three rides (0, -0.28, 0.24 m beside the middle of the heap) misses the door. See `_find_the_door`, perhaps the door opens too late (`time < 0.45`).
- `FAIL  the key says: `, `FAIL  a paw at the glass asks`, then `Robin opens (latch)`, `and it is shut again`, `words for a cat that was out: []`: part `glass` after part `door`. `Ask.can` says no. Perhaps Robin's hand still follows the leaf after `clean()`, so it is not shut.
- `FAIL  as if nothing had happened ()`: the cat does not wash itself after a burst by the jump key. In the window it did.
- `FAIL  flop: the cat stands`, `flop: and can be touched`: probably the test. After the key flop the cat is limp until the key is pressed again.
- `[exit 139]` at the end of `ball` and `wall`, with `BUG, indexing did not unpair geometries from light.`: a crash while the program ends. A game that crashes when one leaves it is a fault. `shots/h6/log.txt` has two lines about it. Find out which node goes in the wrong order.
- Green already: bite, roof, latch, snow, hop, dive, mole, lost, coat, night, reset, cost, robin (`side4.txt`), `t_boot`, `t_bite --only=open`, `t_human_way --only=map`, `t_cat_house`, `t_house`, `t_living`, `t_shadows`.

Tests, all parts at once, they wait in line by themselves:
```
bash tools/side.sh <<'L'
h6x 400 --auto=t_porch --mods=core,gen,house,props,cat,human,sim,goat --mind --only=ball,burst
h6y 400 --auto=t_porch --mods=core,gen,house,props,cat,human,sim,goat --mind --only=wall,robin
h6z 400 --auto=t_porch --mods=core,gen,house,props,cat,human,sim,goat --mind --only=door,glass
h6s 400 --auto=t_porch --mods=core,gen,house,props,cat,human,sim,goat --mind --only=shovel
L
```
When all of it is green, write the line `REPAIRS IN: <commit>` into STATE below and commit it. The browser session waits for that line.

## 2. Look at it
The porch by day, in the evening and at night, from cat height, with the cat in the snow. Then `t.perf` with `QUIET=1`: from the porch into the garden, and into the house. Aim: 60 pictures per second at 1920 x 1080.

## 3. What is still open from the brief, one commit each
Judge each by one question: would you do it a second time?
1. **Snowman** with Robin's scarf: steal the carrot (it is a thing for the mouth), the head comes off and rolls, a cat that jumps through the body leaves a hole in the shape of a cat.
2. **Icicles**: bat them, they ring, each length with its own note, and break. A thunder meow brings all of them down.
3. **Robin with the shovel**: clears the porch, and the roof comes down on them. They look up. They begin again.
4. **The sled** that comes through the door goes twice as far on snow.
5. **The magpie**, when time is left: comes in through the open door and steals what shines, Robin runs after it with a towel. It is never hurt.

Add your states to the list of `tests/t_chaos.gd`. DONE WHEN 1 and 2 are done and at least the first three of part 3 are in, with a film sheet that you and Gemini have looked at.

## STATE (25 December, 07:10, written by the lead from the logs)
The session h6b ended at 06:14 by the limit. **Its work lies in the folder without a commit: read it, finish it, commit it.** Changed: `porch.gd porch_door.gd roof_fall.gd snow_ball.gd snow_field.gd t_porch.gd`, new: `snowman.gd icicles.gd porch_robin.gd snow_shapes.gd`, a few lines in `audio/make_snow.gd` and `audio/names.gd`. Findings of the review: `docs/reviews/porch_review_seams.md`, `porch_review_world.md` (check in the diff which of the nine are repaired already).

Last full run (06:13 to 06:18, logs `shots/gd_h6ra.log`, `gd_h6rb.log`, `gd_h6rc.log`): 140 checks green, 6 red. Hints from the session that built the porch, none of them tried:
- `FAIL  4.6 m, through [&"outside", &"living"], it ends with: rest` and `FAIL  3.1 m, through [], it ends with: rest`: a ride that dies. Print place, speed and `_floor` in every tick of the last second. Suspects: the sill (2 cm, `PorchSill`), the edge of the leaf while it still slides (`_find_the_door` opens it only 0.45 s before the ball arrives), a ball that has grown wider than the gap.
- `FAIL  it lies (0.98)`: the shovel is awake but stands. It leans 10 degrees against the wall, so it must first pass the upright: more than 1.1 in `Shovel._woke`, or its blade stands in the ground (`DECK + 0.02` against `TREAD`).
- `FAIL  flop: the cat stands`, `flop: and can be touched`: the test. The key flop during a ride makes a limp cat, and it stays limp until the key comes again. Tap it a second time before the two checks.
- `FAIL  new snow fills the trench: 0.057`: `fill()` does 12 rows in each picture, and a test without a window has few pictures. Wait until `field._more` is 0, not 1.5 seconds.

Order: green, commit, line `REPAIRS IN: <commit>` here, then part 2 and 3.

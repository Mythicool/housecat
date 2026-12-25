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

## STATE (25 December, 08:50)

REPAIRS IN: bfcc1b3

Part 1 is done, all red checks are repaired. Part 3: 1 to 4 are done (Gerald, icicles, Robin with the shovel, the box on the snow). The states of the porch are in `t_chaos` (`_on_snowman`). 195 checks of `t_porch` are green, `check` and `t_boot --ui --mind` too.
- What was wrong: the ball burst at its own cat in the first tick (now an exception for the collision), it was steered into the table (now `LANE`, x = -3.60, measured), the snow ground counted as a wall at the edges of its triangles, `Strike` came too late because Robin was solid for the ball. The shovel leaned against the wall and its push went into the wall (now it turns about the edge of its blade). The key flop made a new ball at once (`_bare`).
- `cat_in`, `sleds`, `robin`, `ice`, `snowman` hang on `Porch.now`. New parts of the test: `gerald, grief, ice, clear, sled`, and `perf` (only with a window and `QUIET=1`).
- Open: the magpie (part 3, number 5).
- Speed at 1920x1080 on the RX 6800 XT (`QUIET=1`, part `perf`): from the porch into the garden 99 pictures per second at 11:00 and 51 at 19:00, in the living room with the door open 58 and 75, from the rail into the whole house only 33 and 34 (2300 draws, 12 to 15 million triangles). The last one is below the aim of 60 and belongs to P4.
- Test it on the second computer, all of it in a minute: `WITH="src/goat/porch tests/t_porch.gd" bash tools/hp.sh < shots/h6/hp_full.txt`.

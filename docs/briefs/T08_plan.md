# T08 handover (after T08b, 2026-12-23). The body is finished and moves, Robin is in the game (`src/human/boot.gd`).
The brief is `docs/briefs/T08.md`. This file is for T08c (way, doors, hands, the cat on the arm). 

## What exists
| File | What it does |
|---|---|
| src/human/human_bones.gd | 70 bones: names, parents, places (mm), `joint() parent() id() build() binds() glsl()`, hand axes, finger tables |
| src/human/human_make.gd | `parts()` gives all surfaces, from the cache or new. `SPECS` (box, cell, triangles of each piece), `OUTFITS`, `arrays()`, `shadow()` |
| src/human/human_hair.gd | locks, loose hairs, brows, lashes. `comb()` may run in a thread, `finish(mesher)` not |
| src/human/human_extras.gd, human_face.gd | glasses, watch, teeth, tongue; the eyeballs |
| src/human/human_body.gd | `HumanBody`, the only thing that motion needs, see below |
| shaders/human/ | shape (PART 0 to 7, plus 10: plain for the shadow), face lines, moves of the face, cloth, skin, eye, hair, extras, glass |
| src/human/human.gd | `Human` (World.human): place, way, orders, solid shape, lap. See below |
| src/human/human_motion.gd | `HumanMotion`: puts everything together once per picture |
| src/human/human_motion_rig.gd | the skeleton as numbers: trunk, exact arms and legs, fingers, writes only bones that have changed |
| src/human/human_motion_feet.gd | feet in the world, step cycle, table `STYLES` (all numbers of the four ways to walk) |
| src/human/human_motion_arms.gd | the job of each arm (hang, reach, play, lap), how far the trunk helps |
| src/human/human_motion_poses.gd | still poses, bending, lying, moves through keys |
| src/human/human_motion_plays.gd, human_motion_face.gd | small plays; eyes, head, blinks, breath, moods |
| src/human/human_spring.gd | a soft value, also for what is left of an old pose |
| tests/t_human_motion.gd | films and measures, see its header |
| tests/t_human.gd | the test of the body. For the live bench: `faces(t, robin, "file")`, `sit(robin)` (a sitting pose with all helper bones), `clay(t, ["head"])`, `square(t, size)` |

## What motion uses (all on HumanBody)
- `skel`: turn the bones with `set_bone_pose_rotation(HumanBones.id("thigh_l"), ...)`. `sit()` in `t_human.gd` shows the right signs: thigh +86 degrees around x bends the hip, shin -84 bends the knee, forearm +78 bends the elbow.
- Set a bone only when its value has changed. A moving skeleton makes the two strongest lamps draw their shadows again (250 to 540 draws). When Robin stands or sits still, let the bones rest and use the values below, they cost nothing.
- `lids` (left, right: -0.4 wide open, 0 normal, 0.5 sleepy, 1 shut), `brow_up` (left, right: -1 .. 1), `brow_in` 0 .. 1, `smile` -1 .. 1 (rest 0.2), `pucker` 0 .. 1, `part` 0 .. 1 (upper lip goes up), `pupil` 0 .. 1 (rest 0.35), `gaze` (radians, right and up, up to about 0.5), `breath` 0 .. 1 (the chest), `bends` (elbow left, right, knee left, right in radians: folds in the cloth), `clock` (hour on the watch).
- The mouth opens with the bone `jaw`: -8 degrees around x for a laugh or a word, -26 for a yawn. The light in the mouth follows by itself. The table `FACES` in `t_human.gd` has eight faces that were looked at.
- `wear("day" | "pyjama" | "robe")` changes clothes and shadow at once. The watch is only worn by day. `glasses = false` takes the glasses off, for the night.
- Hair and hems lag behind by themselves (spring in `_hang`, limit 3 cm). Lower hair at the back is bound to the neck by up to 70 percent.
- `MoverLamps.add(body, World.SEE_HUMAN, 0.9)` once, after the body is in the tree. The shadow comes from the mesh `shade`, all others cast none.

Rest pose: arms 38 degrees out, legs spread, soles flat, looks along -z. No bone is turned in it, so a global turn is the way from the rest pose (as in CatMotionRig).
Standing on straight legs puts the hips about 6 mm higher than at rest (0.905).
Hand axes (right): x to the thumb, y out of the back, z along the fingers. A turn about +x bends a finger. Left hand: mirror the turn, (x, -y, -z, w).
Helper bones groin, knee, shoulder, elbow want HALF of the turn of their joint, arm1 the swing of the upper arm with half of its twist, twist1 half and twist2 all of the turn of the wrist around the forearm. Without them joints collapse.

## Traps
- Live bench: after a change of the shape also refresh `src/human/human_make.gd`, else the old text is used. `live.sh start` deletes a command that comes too early: wait for out.txt.
- The first compile of the shape takes 2.2 to 2.8 s, later 0.2 s (the driver keeps it). The body then takes 1.7 s without a cache.
- A slice function that is negative inside (`oval`) must be closed like a box, not with length() + min().
- An eye opening measured as an angle also cuts the nose: limit it by the distance from the ball.
- `HumanMake.SPECS` and `OUTFITS` are constants, so `t.fresh` changes them. A static variable would keep its old value.
- The cache looks at the texts of shape, face, cloth, bones and maker. A change there makes everything again (3 s). Shaders that only draw are not part of it.
- Cloth thinner than two cells of its grid gets holes: cuffs and hems need a finer box (`detail`).
- Robe: the skirt goes with both thighs, half of each in the middle. When Robin sits it opens over the lap. Its hem is at 0.505 m.
- Not tried yet: a head that looks far down or up (hair and collar), arms above the shoulder, fingers around a mug.

## Orders (all on `World.human`)
| Function | What it does |
|---|---|
| `walk(points, style)` | along points on free floor, `walk tired hurry tiptoe`. Corners are cut up to 0.5 m before the point, so points need that much room. Signal `arrived` |
| `stop()`, `face(direction)`, `stand()` | |
| `sit(at, lean)` | `at` as in `Plan.stations`. Robin walks STRAIGHT to the place before the seat (`Human.seat_way(height)`, 0.43 to 0.33 m), turns and sits. So lead them near first |
| `lie(at, roll)`, `turn_over(roll)`, `sleep(on)` | from the edge on which Robin sits: `sit(bed_edge)` then `lie(bed)`, `sit(sofa)` then `lie(sofa_nap)`. Alone it takes the nearer side of the bed |
| `crouch(degrees, squat)` | bend and squat until `crouch(0, 0)` or the next order |
| `reach(side, point, palm, by_tip)`, `let_go(side)`, `grip(side, how)` | point: Vector3 or a Node3D that moves. The trunk bends, squats and turns as far as needed. `false` = too far away, walk nearer first. palm: `side down up ahead` |
| `look(point)`, `mood(name)`, `play(name, spot)`, `stop_play()`, `dress(hour)`, `teleport(pos, yaw)` | plays: type drink stir wipe sweep phone point hips facepalm stretch yawn laugh |
| `busy()`, `still()`, signal `finished(order)` | a new order replaces the old one at any moment, Robin gets up first when needed |

To read on `motion`: `posture` (stand sit lie), `settled()`, `hand_at(i)`, `palm(i)` (Transform3D of the closed hand), `chest_at()`, `head_at()`, `lap()`. i: 0 left, 1 right.
`face.talk` 0 .. 1 opens the mouth for speech, `face.effort` makes the breath fast.

## For things in the hand and the cat on the arm (T08c)
- `motion.palm(i)`: -y along the fingers, -z to the thumb, x out of the back of the right hand (into the palm of the left one). It is the axis of a broom of 1 to 2 cm. A thing of radius r lies r minus 1.2 cm further from the palm. Grip 0.6 is too tight for a mug of 8 cm, try 0.4.
- `palm()` belongs to the last picture. A thing that hangs on it should be set in `_process` after priority -4, not in a physics tick.
- A held mug is not kept upright yet: turn the wrist (`arms.palm[i]`: roll, flex, dev in degrees) or let the thing hang level.
- For the cat take `carry(World.human, at)` with a fixed place in the space of Robin, and let both arms reach for the cat. Human moves before the cat (physics priority -5).
- Plays have no things yet: sweep has the hands on one line for a broom, drink brings the hand to the mouth, phone holds the hand like a phone.
- While Robin walks, `reach` does not bend the trunk.
- Solid: `solid` (legs and trunk, layer L_HUMAN), `lap` (layer L_FURNITURE, warm, only while Robin sits still). A cat on the lap jumps off when Robin gets up. A sleeping Robin is not solid yet: only the legs shape stands beside the bed.
- Robin starts in the kitchen at (-4.60, -3.20). At the station `sink` Robin would block the cupboard door below it.

## Traps of the motion
- When the goal of an arm or a pose jumps, the difference fades away (`HumanSpring`). The new goal may move too: its speed is taken off one picture later, else the hand gets a push.
- Measure at `--fixed-fps 240`. The test finds jumps of 4.5 mm per picture and turns that stand alone.
- Nothing may set bones beside `HumanMotionRig`, it remembers what it has written.

## T08c: way, doors, hands (built, `tests/t_human_way.gd` proves it)
| File | What it does |
|---|---|
| human_map.gd | the free floor as a grid (0.2 s at the start), `search().work(usec)` in pieces, `gates()`, `near()`, `room()` |
| human_trip.gd | one way through the house: legs from door to door, pushes, pulls and shuts doors, watches the cat |
| human_hands.gd | what is in the hands: loose things, handles of furniture, the broom, the cat on the arm. `spot()` finds the place to stand for a hand |

| Order on `World.human` | What it does |
|---|---|
| `go_to(where, style)` | station name, Vector3 or Transform3D. Then `arrived`, or `lost` |
| `use(station)` | goes there and stands, sits or lies down (`bed`, `sofa_nap` over their edge) |
| `pick_up(thing, side)`, `put_down(side, place)`, `put_back(side)`, `drop(side)`, `held(side)` | Robin walks near first. Cups stay level, books hang from the hand |
| `open(leaf, amount)`, `close(leaf)` | every `Leaf`: refrigerator, cupboards, drawers, lids |
| `take_cat()`, `put_cat(place)`, `stroke_cat(seconds)` | on the arm Robin walks and opens doors with the right hand. `hands.cat_left` when it jumps off |
| `sweep(place, seconds)`, `put_broom()` | fetches the broom first |
| `sees(node)`, `say(line, mood)` | view cone and free line; lips move, voice from the mouth |

Signals: `arrived`, `lost(order)` (no way, hands full, thing gone), `finished(order)`, `wait_for_cat`, `tripped(cat)`. `clumsy` 0 .. 1: how often a cat between the feet makes Robin stumble.

Traps
- `lost` also comes when the cat blocks a narrow place for 9 s. Then the mind has to do something (call it, lift it, wait).
- A new order ends the old one at any moment, but what is in the hands stays there. `drop()` or `put_down()` empties them.
- `_begin` with a new order lets go of handles. Marks of the hands hang on Human and are set in the physics tick, things in the hand in `_process` after the motion.
- The cat on the arm follows `rig.chest_at`, not Human: else it is lifted over the head of a bent Robin.
- Feet: when a foot is left farther behind than the cycle thinks, the cycle hurries (`late` in `_travel`). Without it a start in a curve slid by 6 cm.
- Tests without pictures: `get_viewport().disable_3d = true` and `--fps=0` run fast. `RenderingServer.render_loop_enabled = false` floods the log with errors of the bounce light.

- Beds: the headboard is at -z, so lying at `bed` the head points to -z. `bed_edge` faces +x. The duvet is a thick solid cloth.


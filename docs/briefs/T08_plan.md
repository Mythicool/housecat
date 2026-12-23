# T08 handover (after T08a, 2026-12-23). The body is finished and stands in its rest pose, nothing moves yet.
The brief is `docs/briefs/T08.md`. This file is the plan for T08b (motion) and T08c (way, doors, hands). Everything marked PLAN is thought through but not written.

## What exists
| File | What it does |
|---|---|
| src/human/human_bones.gd | 70 bones: names, parents, places (mm), `joint() parent() id() build() binds() glsl()`, hand axes, finger tables |
| src/human/human_make.gd | `parts()` gives all surfaces, from the cache or new. `SPECS` (box, cell, triangles of each piece), `OUTFITS`, `arrays()`, `shadow()` |
| src/human/human_hair.gd | locks, loose hairs, brows, lashes. `comb()` may run in a thread, `finish(mesher)` not |
| src/human/human_extras.gd, human_face.gd | glasses, watch, teeth, tongue; the eyeballs |
| src/human/human_body.gd | `HumanBody`, the only thing that motion needs, see below |
| shaders/human/ | shape (PART 0 to 7, plus 10: plain for the shadow), face lines, moves of the face, cloth, skin, eye, hair, extras, glass |
| tests/t_human.gd | the test. For the live bench: `faces(t, robin, "file")`, `sit(robin)` (a sitting pose with all helper bones), `clay(t, ["head"])`, `square(t, size)` |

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

## Motion (PLAN)
- `Human` (Node3D, World.human) moves in physics ticks with process_physics_priority -5, before the cat, or a carried cat lags behind. Draw with get_global_transform_interpolated(), numbers blended between ticks as in CatMotion.
- Pose = list of vectors (hips place and turn, two back bends, head, feet, arms), blended like CatMotionPoses. Legs by solver, arms by angles for swinging and by solver for reaching, mixed per joint. Clamp the wrist: 50 degrees bend, 25 sideways.
- Walk: step length 0.6 * sqrt(v), steps per second 1.67 * sqrt(v), indoors 0.9 to 1.0 m/s, stance 62 percent of a cycle. The ankle lands 0.26 of the stride ahead of the hips. Hips: 3 cm up and down (lowest just after a heel lands), 2 to 3 cm sideways over the standing foot, 4 degrees turn and tilt. Chest turns against the hips, the head stays level and turns first.
- Foot: lands with 18 degrees toes up and turns around the heel, flat from 10 to 38 percent, then turns around the toe joint up to 55 degrees while the toes stay flat. In the air the ankle is at 0.17, 0.145, 0.115, 0.098, 0.10 m (at 0, 35, 50, 70, 90 percent of the swing). A standing foot is fixed in the world, so it cannot slide.
- Normal knee to compare with: 5 degrees at landing, 18 at 15 percent, 4 at 40, 40 at 62, 60 at 72, 3 at 97.
- Sit, squat, bend: the lean of the trunk follows from balance (weight above the feet), about 40 degrees halfway down. Hip joint 8 to 9 cm above the seat. Deep squat lifts the heels.
- Reach: smallest bend of the body for which the shoulder is within 0.6 m of the point.
- Lap: a body on L_FURNITURE over the thighs only while sitting, surf fabric, meta warm, so the cat finds it as a place to jump to.
- Also: tired, hurry, tiptoe, idle weight shifts every 4 to 9 s, blinks, the plays named in the brief.

## Finding the way (PLAN)
- AStarGrid2D, cells of 5 to 6 cm, from the solid boxes between 0.06 and 1.75 m height. Weight by free space (0.30 m is comfortable, 0.19 m the least), then string pulling. Doors count as open at 88 degrees, their leaf is an obstacle there.
- Door openings are 0.85 m wide. Free gap at angle a = 2 * width * sin(a / 2). All doors swing into the rooms, so from inside one steps back.
- The cat in the way: walk round it, step over it, or stop. Stumble now and then.
- Beds: the headboard is at -z, so lying at `bed` the head points to -z. `bed_edge` faces +x. The duvet is a thick solid cloth.

## Suggested split
T08a the body: done. T08b motion with stand, walk, sit, lie, reach. T08c way, doors, holding, the cat on the arm, public functions, round trip test.
`src/human/boot.gd` (number 600) comes with T08b, as soon as Robin can stand. Let it call `HumanMake.parts()` behind the loading screen.

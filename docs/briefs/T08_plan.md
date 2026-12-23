# T08 handover (session 1, 2026-12-23). The body stands in its rest pose, nothing moves yet.
The brief is `docs/briefs/T08.md`. This file is the plan for the rest of it. State of commit 8fe2355. Everything below marked PLAN is thought through but not written.

## What exists
| File | What it does |
|---|---|
| src/human/human_bones.gd | 70 bones: names, parents, places (mm), `joint() parent() id() build() binds() glsl()`, hand axes, finger tables |
| src/human/human_make.gd | `specs` (box, cell, triangles of each piece), `arrays(pieces)`, `pack()`, `mesh()`. No cache yet |
| src/human/human_face.gd | both eyeballs in one mesh |
| src/human/human_body.gd | `HumanBody`: skin, clothes, eyes, materials, values lids brow_up brow_in smile pucker part pupil gaze breath bends |
| shaders/human/shape.gdshaderinc | the shape: PART 0 head, 1 hands, 2 sweater, 3 trousers, 4 socks (5 to 9 are planned, see its head) and the bone weights |
| shaders/human/face.gdshaderinc | lines of lids, lips, brows. Shared by shape, skin, eye |
| shaders/human/moves.gdshaderinc | blink, brows, smile, lips as formulas in the rest pose |
| shaders/human/cloth.gdshaderinc, cloth.gdshader | folds, way of the threads: knit, ribs, corduroy, Fair Isle socks |
| shaders/human/skin.gdshader, eye.gdshader | skin with warm shadow edges, iris behind the cornea |
| tests/t_human.gd | body test, 4 ok, sheets human_body and human_near. `clay(t, ["head"])` for the live bench |

Rest pose: arms 38 degrees out, legs spread, soles flat, looks along -z. No bone is turned in it, so a global turn is the way from the rest pose (as in CatMotionRig).
Standing on straight legs puts the hips about 6 mm higher than at rest (0.905).
Hand axes (right): x to the thumb, y out of the back, z along the fingers. A turn about +x bends a finger. Left hand: mirror the turn, (x, -y, -z, w).
Helper bones groin, knee, shoulder, elbow want HALF of the turn of their joint, arm1 the swing of the upper arm with half of its twist, twist1 half and twist2 all of the turn of the wrist around the forearm. Without them joints collapse.

## Traps
- Live bench: after a change of the shape also refresh `src/human/human_make.gd`, else the old text is used. `live.sh start` deletes a command that comes too early: wait for out.txt.
- The first compile of the shape takes 2.2 to 2.8 s, later 0.2 s (the driver keeps it). The body then takes 1.7 s without a cache.
- A slice function that is negative inside (`oval`) must be closed like a box, not with length() + min().
- An eye opening measured as an angle also cuts the nose: limit it by the distance from the ball.

## Left to do on the body
1. Face: still a bald mannequin. Softer between brows and nose, cheeks less lumpy, nose wings. Small marks on the chin where two grids meet.
2. Hair (PLAN): a dark cap from the shape (PART 8) and ribbons on it. About 200 locks, 8 points each, in a small float texture. Each of about 12000 ribbons (6 rows, VERTEX_ID like shaders/cat/hair.gdshader) belongs to a lock and is pulled to its tip. The locks can sway. Messy, dark brown, to the neck. Brows and lashes: ribbons that call move_face(move_lids(h)).
3. Round glasses, watch, teeth, tongue in one mesh "extras". Lenses with a thin mirror.
4. One shadow mesh (PART 9, all pieces without folds, 2.5 mm inside), the visible meshes cast none. The shaders already use LIGHT_VERTEX.
5. Cache like CatBodyMake: `SdfMesher.held/hold`, key = all texts. Limits: 4 s once, 0.6 s later. Maybe compile in a thread early.
6. Outfits: pyjama (5, 6) and bathrobe (7) reuse sweater_trunk, sleeve and trousers with other numbers. Textures cotton and terry are there.
7. MoverLamps.add(body, World.SEE_HUMAN, 0.9). Look at it in the house at 13 and 19 o'clock from 0.3 m. Measure below 1 ms.
8. boot.gd at 600 only when Robin can stand. Without motion a figure with spread arms would appear in the game.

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
T08a finish the body (points 1 to 8). T08b motion with stand, walk, sit, lie, reach. T08c way, doors, holding, the cat on the arm, public functions, round trip test.

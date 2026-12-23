# How the parts fit together

Godot 4.7.2, GDScript, Forward+ on Vulkan, Jolt physics. One main scene (`game/main.tscn`) with one script. Everything else is built by code at start.

## Modules
Each folder in `game/src/` is a module with one owner at a time. A module adds itself through its `boot.gd` (see `src/core/boot.gd` for the format). Nobody edits `main.gd` for that. Modules may be missing (tests load some with `--mods=`), so check references for null.

| Module | Boot order | Holds | Public parts |
|---|---|---|---|
| core | 0 | bus, shared references, clock, settings, controls | autoloads `Bus` `World` `Cfg`, `Clock`, `Controls` |
| gen | 100 | tools that make meshes, textures and shapes | `Kit`, `Mats`, `TexBaker`, `SdfMesher` |
| house | 200 | plan, walls, doors, windows, light, sky, garden, furniture per room (300) | `Plan`, `World.house`, `World.light` |
| props | 400 | loose things, breaking, spills, paw contact | `Props`, `Prop`, `Spills`, `Interact` |
| cat | 500 | controller, camera, body, motion, mouth, paw | `World.cat` |
| human | 600 | body, walking, mind, speech | `World.human` |
| sim | 700 | needs, mischief, wishes, events of the day, save | `World.sim` |
| audio | 800 | synth, sound names, voice, ambience, music | autoload `Sfx` |
| ui | 900 | loading, title, notes, prompts, stickers, menus | `World.ui` |

Modules send news with `Bus` signals (read `src/core/bus.gd`, every signal is explained there). They do not call into the insides of each other.

## Conventions
- Metres, kilograms, seconds, +y up. Models face -z. The floor is y = 0. The numbers of the house are in `src/house/plan.gd`.
- Physics layers are constants in `World` (`L_WORLD`, `L_FURNITURE`, `L_PROPS`, ...). `World.SOLID` is what the cat stands on.
- Every body has the metadata `surf`: wood, tile, carpet, fabric, metal, glass, ceramic, paper, plant, plastic, stone or skin. Steps, claws and impacts use it.
- Every solid box of furniture has the metadata `gi` (Color, average colour). The light module builds the bounce light from these boxes, not from the detailed meshes.
- Global shader values: `game_time sun_dir sun_color night wind cat_pos cat_sense zoomies` (in `project.godot`). Do not use `instance_index` numbers twice on one object.
- Ask for sounds with `Sfx.play("glass_break", pos)` or `Sfx.impact("ceramic", "wood", speed, pos, size)` even when the sound does not exist yet. Missing names are collected for the audio task.
- Anything loud calls `World.noise(pos, loudness, kind, source)`, so the human can hear it.

## Contracts

**Kit** (`src/gen/kit.gd`): a mesh builder. `var k := Kit.new()`, then parts such as `box(size, at, mat, bevel)`, `lathe(profile, at, mat)`, `tube(points, radius, at, mat)`, `extrude(outline, depth, at, mat)`, `pillow(size, at, mat)`, then `k.build(parent, name)` which returns the node. `at` is a Transform3D. Every edge gets a small bevel by default, because real things have no perfect edges. UVs are in metres, so textures keep their true size. `Kit.solid(parent, size, at, surf, gi_color)` adds the collision box.

**Mats** (`src/gen/mats.gd`): `Mats.of("oak_floor", tint, scale) -> Material`. Textures are made on the graphics card at start, tile without a seam, have mipmaps, and are kept in `user://cache` under a name with a hash of their source. An unknown name returns a gray material and prints one warning.

**SdfMesher** (`src/gen/sdf_mesher.gd`): turns a distance function written in GLSL into a smooth mesh with bone weights on the graphics card. Used for the cat, the human and other soft shapes.

**Cat** (`src/cat/cat.gd`, `World.cat`): a CharacterBody3D, origin on the floor between the paws.
```
pose: StringName        # stand walk trot run sneak skid jump fall land climb sit loaf lie sleep groom eat drink scratch dig stalk pounce carried push swat
speed, turn             # metres per second along the body, radians per second
ground: Vector3         # normal under the cat;  floor_surf: StringName
jump                    # {} or {from, to, t (0..1), height, time}
look_target             # Vector3 or null: what the head should follow
holding: Node3D         # thing in the mouth
is_busy() is_hidden() is_warm()
do_verb(verb, what)     # starts an action such as eat at an Interact
teleport(pos, yaw)
```
**CatBody** (`src/cat/cat_body.gd`): only the looks. Motion turns the bones of `skel` with `set_bone_pose_rotation` and sets these values every frame:
```
pupil                   # 0 slit in the sun, 0.45 wide oval in a room (default), 1 circle in the dark or when hunting
lids, wink              # lids: -0.3 wide open, 0 normal, 1 closed. wink: Vector2(left, right), is added to lids
gaze                    # Vector2 in radians from the middle, x to the right, y up. Tried up to 0.3
jaw, tongue             # 0 shut .. 1 yawn, 0 in the mouth .. 1 far out. The jaw does not open by itself for the tongue
ear_l, ear_r            # Vector2: x -1 turned back .. 1 turned ahead, y -1 flat on the head .. 1 pricked up
whiskers                # -1 flat along the cheeks, 0 at ease, 1 pushed ahead
claws puff wet breath   # 0 .. 1: claws out, every hair stands up, soaked, lungs full
coat_name, collar       # &"gray" &"solid" &"tabby" &"tuxedo", collar and bell on or off
signal jingled(strength)        # the bell was shaken, 0 .. 1. Bell and whiskers swing by themselves
```
Bones: `root hips spine1 spine2 spine3 chest neck1 neck2 head jaw ear_l ear_r eye_l eye_r`, front legs `scapula_* upperarm_* forearm_* hand_* toes_*`, hind legs `thigh_* shin_* hock_* foot_*` with `_l` and `_r`, `tail1` to `tail8`. Rest pose: standing square, looking along -z.
Axes: at rest every bone has the axes of the cat, x right, y up, z to the tail, and `_r` lies at +x. A turn about +x lifts the nose end, swings a leg forward and lowers the tail, +y turns to the left, +z leans to the left. The values above move `jaw`, `ear_*` and `eye_*`, so leave these bones alone, and keep the scale of `head` (1.07). Places of the joints in millimetres: `CatBodyBones.JOINTS`. Test poses and a leg solver: `CatBodyPoses`.

**CatMotion** (`src/cat/cat_motion.gd`): reads the controller, moves the bones. No game rules in here.

**Interact** (`src/props/interact.gd`): an Area3D (layer `L_INTERACT`) on a thing that the cat can use. `verb`, `prompt` (short words), `priority`, `spot: Transform3D` (where the cat stands or lies), `can(cat) -> bool`, `begin(cat)`, `tick(cat, delta) -> bool` (false = finished), `end(cat)`.

**Prop** (`src/props/prop.gd`): RigidBody3D for loose things. `kind title surf worth fragile holds carry home`. `Props.make("mug", at, {color = ...}) -> Prop`. `last_touch` tells who moved it last (cat, human, thing) and when, so mischief is only counted when the cat caused it.

**Human** (`src/human/human.gd`, `World.human`): `patience love activity sees(node) hear(...) go_to(station) say(line)`. Furniture registers standing and sitting places with `Plan.station(...)`.

**Light** (`src/house/light.gd`, `World.light`): follows `World.clock.hour`. `add_lamp(id, node, color, energy, reach)` and `switch(id, on)`.

## Speed limits
Target: 60 frames per second at 2560 x 1440, quality 2, on the RX 6800 XT with a weak processor (i7-2600K, 4 cores of 2011).
Graphics card: at most 14 ms in total: house and light 8, cat 2, human 1, the rest 3. Game scripts: at most 5 ms per frame in total: cat 1.5, human 1.5. Draw calls below 2500. Merge small static parts of one furniture into one mesh. Start: at most 25 s the first time, 12 s later. Do long loops in the shader, in a thread or spread over frames.

## Code
Typed GDScript, tabs, one class per file, at most about 500 lines per file. Names say what a thing is. A comment says why, or which number is measured. No dead code. No clever one-line blocks: a one-line `if` can swallow the next `else`.

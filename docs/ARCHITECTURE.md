# How the parts fit together

Godot 4.7.2, GDScript, Forward+ on Vulkan, Jolt physics. One main scene (`game/main.tscn`) with one script. Everything else is built by code at start.

## Modules
Each folder in `game/src/` is a module with one owner at a time. A module adds itself through its `boot.gd` (see `src/core/boot.gd` for the format). Nobody edits `main.gd` for that. Modules may be missing (tests load some with `--mods=`), so check references for null.

| Module | Boot order | Holds | Public parts |
|---|---|---|---|
| core | 0 | bus, shared references, clock, settings, controls | autoloads `Bus` `World` `Cfg`, `Clock`, `Controls` |
| gen | 100 | tools that make meshes, textures and shapes | `Kit`, `Mats`, `TexBaker`, `SdfMesher` |
| house | 200 | plan, walls, doors, windows, light, sky, garden, furniture per room (300) | `Plan`, `World.house`, `World.light` |
| props | 400 | loose things, breaking, spills, prints, things to use | `Props`, `Prop`, `Spills`, `Grains`, `PropShards`, `Interact`, `Uses` |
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

**Keep** (`src/gen/keep.gd`): `Keep.write(file, fill)` for every file in `user://cache`. Many programs share that folder, so nobody may see half a file.

**SdfMesher** (`src/gen/sdf_mesher.gd`): turns a distance function written in GLSL into a smooth mesh with bone weights on the graphics card. Used for the cat, the human and other soft shapes.

**Cat** (`src/cat/cat.gd`, `World.cat`): a CharacterBody3D, origin on the floor between the paws, -Z to the nose. On a climbed surface that surface is the floor (+Y away from it, -Z up). Helpers: `CatGround CatLeap CatClimb CatActs CatFinder`.
```
pose: StringName        # stand walk trot run sneak skid jump fall land climb sit loaf lie sleep groom eat drink scratch dig stalk pounce carried push swat
pose_time               # seconds since this pose began
speed, side, turn       # metres per second along the body and to its right (only while it slides), radians per second (+ = left)
skid, crouch, recover, wiggle      # 0..1: paws slide, flat under a roof, just landed (1 -> 0), hips before a pounce
draw_stride             # 0..1 place in the step cycle, driven by the way travelled. One cycle = every paw once, CatGround.stride_length(speed) metres
draw_lift draw_crouch draw_tilt    # the same values smooth at every frame rate. Draw the body draw_lift above the origin
ground: Vector3, floor_surf, floor_body, roof (free height), nose_free (metres to the thing ahead), at_edge
jump                    # {} or {kind, ready, t, from, to, height, time}. ready 0..1 = crouch before the jump, then t 0..1 = in the air
                        # kind: up down level hop pounce catch cling kick. down: the front paws slide down the edge while ready grows
air_left                # seconds until the paws touch down, in every jump and fall
climbing                # {} or {normal, up, side, reach, surf, body}. reach 0..1 = one cycle of the paws, or the pull over an edge
look_target             # Vector3 or null: what the head should follow. Others set attention (Vector3 or Node3D) to win over it
holding: Node3D         # thing in the mouth
gesture                 # "swat" or "push", set by the paw module, becomes the pose while the cat stands
pace, energy_burst, locked         # set by others: factor for all speeds, 1 = zoomies ready, true = keys do nothing
is_busy() is_hidden() is_warm()    # is_warm: metadata "warm" on the floor or on the thing of the action
do_verb(verb, what)     # walks to what.spot (Transform3D in the world), turns, what.begin(cat), what.tick(cat, delta) until false, what.end(cat). Called off before begin: what.cancel(cat)
                        # the pose is what.pose, or it follows from the verb (CatActs.POSES). what = null: on the spot, 3.5 s
carry(by, at) release(push) start_zoomies() meow(kind) teleport(pos, yaw)
signals: stepped(beat, strength) landed(fall_speed, height) clawed(body, at, strength) bumped(body, at, speed)
```
Climbable: put a body (or an Area3D on the layer interact, which can be walked through) into the group `climbable` and give it `surf`. It may move. Gives way: a RigidBody3D, or anything with `shove(at, impulse)`. After new furniture run `t_cat_house`: it walks through all rooms and checks every jump that the cat could take. The animation module gets `cat` and `body` as properties before it enters the tree.
**CatCamera** (`World.cam`): `kick(strength)`, `look_through(on)` for the cat's own eyes (key `view`), `aim_dir()` and `aim_from()` = where the player looks, `snap()`. Bodies on the layer `camera_only` stop only the eye.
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

**CatMotion** (`src/cat/cat_motion.gd`, node `Motion` of the cat): reads the controller, moves the bones. No game rules in here. Others may set `mood_happy mood_scared mood_annoyed mood_playful` (0..1). A paw at work: set `cat.gesture` to "push" (the paw follows `paw_target`) or "swat" (it strikes through `paw_target` 0.17 s after the start, then the signal `struck(side, at)` is sent). `paw_side`: 1 right, -1 left, 0 the nearer one. `paw_at(side)` tip of a paw, `mouth()` where a carried thing hangs. Extra poses for `what.pose`: `rub knead stretch`.

**Sound** (`src/audio`): `Sfx.play(name, pos, db)`, `Sfx.loop(name, node) -> handle` with `Sfx.tune` and `Sfx.stop`, `Sfx.impact(a, b, speed, pos, size)`, `Sfx.ui(name)`. All names are in `names.gd`. `Voice.say(words, mood)` returns the seconds it lasts, `Voice.mouth()` is 0..1 for the face of the human. `Music.tension`, `Music.wild` and `CatSounds.content` follow the game by themselves while they are below 0. Tests are silent, `--sound` turns the sound on.

**Interact** (`src/props/interact.gd`): an Area3D (layer `L_INTERACT`) on a thing that the cat can use with the key `use`. `verb`, `prompt` (short words), `rank`, `spot: Transform3D` (where the cat stands or lies), `mouth`, `can(cat) -> bool`, `begin(cat)`, `tick(cat, dt) -> bool` (false = finished), `end(cat)`. Ready ones in `uses.gd`: `Bowl` (`left`, `fill()`), `Sip` (a glass or mug), `Lick` (spilled milk), `Scratch`, `Open` (doors and drawers), `Litter`, `Nest`, `Knead`. They tell the needs with `Interact.give(need, amount)`, which calls `World.sim.take(need, amount)`: food water claws litter comfort.
**CatUse, CatPaw, CatMouth** (nodes `Use`, `Paw`, `Mouth` of the cat), for the prompts on the screen: `Use.best`, `Use.words()`, signal `changed`. `Paw.target`, signals `swatted(what, at)` and `pushing(what, seconds)`. `Mouth.near`, signals `took` and `dropped`, `take(prop)`, `drop()`.
Rooms name places to sleep with `Plan.nest(at, "Curl up in the box")`. A body (or the piece around it) with the metadata `scratch` can be scratched, one in the group `climbable` is allowed to be.

**CatStunt** (`World.cat.stunt`): thrown, limp, turning over, bouncing, riding. Call `cat.launch(v, by, spin)`, `cat.flop()`, `cat.ride(on, at, how)`, `cat.get_off(v, by)`. A solid body with the metadata `bounce` (1.0 = bed) is a trampoline. What to read is in STATE of `docs/briefs/G1.md`.
**Shared hooks of the nonsense** (one line of code for each in STATE of `docs/briefs/G0b.md`): `cat.weight`, `cat.pace_by(who, factor)`, `cat.look(who, {puff, pupil})`, signal `cat.hit_wall(normal, speed)`, `cat.float_on(how)` and `float_off(v)` (`CatFloat`, `Cat.Mode.FLOAT`), `prop.claim(who)` and `unclaim(who)`, `HumanMind.add_scene(name, run)`, `World.light.mood(id, tint, strength, seconds)`, `Voice.say(words, mood, speaker, 0.0, Voice.CAN)`. Everything temporary ends at `Bus.spells_end(why)`. A new day begins at `Bus.morning(day)`, not at midnight.

**Prop** (`src/props/prop.gd`): RigidBody3D for loose things. `kind title surf worth holds home room breaks_at can_carry is_toy is_broken carried`. `Props.make(&"mug", at, {"color": c, "holds": "tea"}, asleep := true) -> Prop`, kinds and weights are in `prop_kinds.gd`. Move it with `shove(at, impulse, by)`, or call `touch(by)` first: `by_cat()` says if the cat caused what happens now, also over a chain of things. `Props.all`, `Props.near(at, reach)`, `World.props.smash(prop, at)`, `World.props.pour(prop)`. A hand that carries a thing sets `carried` and `freeze`, see `CatMouth._grab`. While it carries, it calls `Props.follow_room(prop)`, or the thing disappears with its old room.
**Mess** (group `mess`): `Spills.pour(kind, from, liters, velocity, by_cat)` makes a `Puddle` or a heap of `Grains`, both have `clean(share) -> bool` (true = gone). Shards are bodies in the group `shard`, `PropShards.near(at, reach)` finds them for a broom.

**Human** (`src/human/human.gd`, `World.human`): `patience love activity sees(node) hear(...) go_to(station) say(line)`. Furniture registers standing and sitting places with `Plan.station(...)`. Ready now: `go_to use sit lie walk pick_up put_down open close take_cat put_cat stroke_cat sweep sees say look play`, see the header of `human.gd` and the tables in `docs/briefs/T08_plan.md`. `patience love activity` and `Human.mind` (`HumanMind`): Robin lives alone, so give no orders while there is a mind. In tests only with `--mind`. How to add a scene: STATE in `docs/briefs/T10.md`. The special days that Robin acts (bath day, vet, baking) are in `MindEvents`, a new one is a function there and its name in `ALL`.

**Light** (`src/house/light.gd`, `World.light`): follows `World.clock.hour`. `add_lamp(id, node, color, energy, reach)` and `switch(id, on)`.
**VisibleRooms** (`World.house.view`): hides the furniture of rooms that the eye cannot see. Things that belong to a room join it with `view.attach(room, node)`. **RoomShadows** (`World.house.shadows`): furniture built with `Kit.build` before boot step 389 throws its shadow together with its room. The shadow of a room is cut into cells of 2.4 m (`ShadowCells`), so a lamp only draws what stands in its direction. Doors, drawers and lids (`Leaf`, `Door`) share one shadow while they stand still (`LeafShadows`), loose things too (`RestingShadows`). RoomShadows owns the room bits of `shadow_caster_mask` of every lamp: change other bits only. A part that moves needs an `AnimatableBody3D` or a script above it, else its shadow stays behind. Tests: `t_shadows` (draws, pictures, `--only=who` lists what still throws its own shadow), `t_stutter` (plays and lists every slow picture with its cause, `--still=kitchen` splits the time of a usual picture). **MoverLamps**: every body that always moves needs `MoverLamps.add(root of its looks, World.SEE_CAT or World.SEE_HUMAN, height of its middle)`, else each lamp near it draws all its shadows again in every picture.

**Sim** (`src/sim/sim.gd`, `World.sim`): `take(need, amount)`, `needs.value` (0 fine .. 1 unbearable), `mischief.scored(words, points, kind, tags)`, `wishes.hear(event)`, `director.is_on(id)`. Only listens to `Bus`. New mischief needs a kind in `comments.gd`, else it is called "it was in your way". New wishes are one row in `wish_list.gd`. A module that can act a special event sets `World.sim.director.can[&"vet"] = true` and listens to `Bus.event_started` and `event_ended`. While the cat sleeps `World.clock.speed` is 24.

**The nonsense layer** (`src/goat/`, 19 folders): who to ask for what, how a part begins and ends, and which shared hooks it holds, stands in `docs/GOAT.md`. A part that joins two others reads that first.

**Tricks** (`src/goat/tricks/`, `Tricks.me`, null when it is not loaded): send `Bus.trick(id, words, points, pos)` once per trick, 10 small .. 100 great, the same id with more points within 1.5 s takes the place of the old words. `run` (points, header of `run.gd`), `innocent`, `slow` (the only place that touches `Engine.time_scale`, ask with `Bus.moment`), `records`, `dares`, `today` (for the diary). A new kind of mischief needs a word in `TrickRun.CRIMES` and lines in `Comments`. A keeper of the saved life with `count() -> [have, all]` shows on the second leaf of the notes when its name is `charms` or `secrets`. `--hear` opens all wishes of the nonsense in any test, `--slow` allows slow motion in a test.

**Ui** (`src/ui/ui.gd`, `World.ui`): `Bus.thought.emit("words", seconds)` shows a line of the cat, `Bus.human_said` a subtitle (words in CAPITALS are readable, the rest is blah). Words: `Ink.new("text", size)`, paper: `Paper.new(size, kind, torn sides)`, pages: `Page`. All sizes count on a screen that is 1080 high. Tests see no screen: `--ui` shows it, `--title` begins with the title.

## Speed limits
Target: 60 frames per second at 2560 x 1440, quality 2, on the RX 6800 XT with a weak processor (i7-2600K, 4 cores of 2011).
Graphics card: at most 14 ms in total: house and light 8, cat 2, human 1, the rest 3. Game scripts: at most 5 ms per frame in total: cat 1.5, human 1.5. Draw calls below 2500. Merge small static parts of one furniture into one mesh. Start: at most 25 s the first time, 12 s later. Do long loops in the shader, in a thread or spread over frames.

## Code
Typed GDScript, tabs, one class per file, at most about 500 lines per file. Names say what a thing is. A comment says why, or which number is measured. No dead code. No clever one-line blocks: a one-line `if` can swallow the next `else`.

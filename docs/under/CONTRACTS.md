# The Under: what the parts promise each other

Fixed by the lead before anybody builds. Who needs a change writes it into `WISHES.md` and builds with what is here. Numbers are metres, +y up, the same world as the house.

## Space
- The cat keeps its size. Old lost things have grown to 6 to 18 times their size, they are the land. Things lost lately (1 to 2.5 times) are loose and wait at the edges.
- Land: x 18 to 54, z -28 to 28. Top of the floor y = 0.5. The sky (floor boards of the house, 3.2 m wide, seen from below) y = 24. Nothing with a body outside of x 14.5 to 58, y -0.5 to 29: beyond that `Cat._stay_safe` takes the cat home.
- Zones: overlook x 18.5 to 25.5, z -6 to 6 · spire x 30.5 to 41.5, z -6.5 to 6.5 · dunes x 22 to 46, z -27 to -7 · vinyl x 22 to 46, z 7 to 27 · cliffs x 43 to 53.5, z -18 to 18. The numbers of each building stand in `gemini/PLAN_GEMINI.md`, part 2 and in the task of the same name in part 5.
- The cat arrives at (23, 2.4, 0) and looks east (+x).

## `src/under/under.gd` (T0a): the place itself
```
const Under := preload("res://src/under/under.gd")
Under.now                                  # the node World.stage/Under, null when it is not loaded
Under.is_in(p: Vector3) -> bool            # static
Under.LAND, Under.BOX                      # AABB: the land, and everything that belongs to the place
Under.FLOOR = 0.5
Under.now.inside: bool                     # the cat is here
Under.now.enter(how := &"sofa")            # await it. Also for tests: how = &"test" is there at once, without the slide
Under.now.leave(how := &"bellows")         # await it. Every other word (title, quit, test, your own) is immediate: the cat stands before the sofa, the house is awake
Under.now.is_travelling                    # on its way in or out: do not touch the cat now
Under.now.kept(&"vinyl") -> Dictionary     # your own saved values, part of the life of the cat. Ask each time, only what JSON knows
signal entered()                           # everything is awake, the cat has landed
signal left(how: StringName)
signal storm(on: bool, nozzle: Node3D)     # only the part "storm" sends it: things fall up from now on
Under.now.zone(&"spire") -> Node3D         # overlook spire dunes vinyl cliffs sky. Hang what you build below your zone
Under.now.part(&"vinyl") -> Node           # another part, null when it is missing. Ask with has_method before you call it
await Under.now.breath()                   # in every long building loop: goes on at once, or waits for the next picture when this one has had its share
```
Zones have their origin at the origin of the world, so the places of your things are world places.
The bellows (the way home) stand at (24.2, 2.4, -2.35), 0.38 m in radius: keep 0.8 m around them free. The crack in the house is at (-0.83, 0, 2.84). `air` and `shell` are built before the parts, `Under.now.air` is there in your `build`.
While the cat is in the house, loose things that lie in the place are not in `Props.all`, are hidden and have no body: `things.gd` does that, you do nothing. A thing of the house that is left down here goes back to its place in the house. A thing of the Under that is carried home stays there and counts as a thing of the house.
A run of tricks down here gets its own record ("Under") and never touches that of the garden. Zoomies are ready again after 30 s.
**No stutter while the place is built**: it is built while somebody plays in the living room. One bite between two `breath()` should take less than 5 ms on the old computer of the user (that is 2 ms on the HP). What cannot be cut goes `await under.aside(func() -> void: mesh = kit.mesh())`: it runs on another core. In there only arithmetic and meshes, no nodes, no Props, no names of materials. Measure: `QUIET=1 bash tools/gd.sh 300 --audio-driver Dummy --resolution 1920x1080 res://under.tscn -- --auto=t_under_ways --only=smooth --mods=core,gen,house,props,cat,under`. It names every picture above 40 ms and what was being built.
- Several jobs may run at once. **Never call `WorkerThreadPool` yourself**: when the game ends and nobody collects the job, the program crashes at its very end (`exit1` in `REVIEW.md`).
- **Never read a mesh back from the card** (`surface_get_arrays`, `create_trimesh_shape`, `get_mesh_arrays`), also not in `aside()`: the picture waits for it. Keep the points that you have made it from. `Giant.remade()` hands you those of a giant thing. A field of small things (`MultiMeshInstance3D`) needs `PHYSICS_INTERPOLATION_MODE_OFF`, or the engine reads it back.
- A script or a shader that is read late: `await under.read("res://src/under/shell.gd")`. `load()` on the main core stopped the picture for 0.45 s there. **Never `load()` inside `aside()`**: it waits for the main core, and whoever closed the window at that moment left a program that never ended (`exit2` in `REVIEW.md`).
- After a change in jobs, in the start or in the end: `bash tools/under/ends.sh`. It closes the program at six moments and takes four minutes.
- A new shader is read by `reader.gd` while the program loads. A material that gets old for the first time: `await Giant.age(under, [material], skin)`, then `Close.of()`.

The loose things of the place are ordinary `Prop`s in `Props.all`. Noise is told with `World.noise(pos, loudness, kind, source)` as in the house: the part "above" listens to `Bus.noise`. Tricks are paid with `Bus.trick.emit(id, words, points, pos)`, ids begin with `under_`.

## A part: `src/under/parts/<id>.gd`
Found by itself in the folder, nobody registers it. Helpers of a part lie beside it in `src/under/<id>/`.
```
extends Node3D
const ORDER := 50                          # smaller is built earlier. T1 to T4: 20 to 40
func build(under: Node3D) -> void          # once, before the first visit. May take its time with await under.breath()
func wake() -> void                        # optional: the cat arrives
func sleep() -> void                       # optional: the cat leaves. Everything of yours is back in its place, nothing of yours still acts on the cat
func at_home(under: Node3D) -> void        # optional, once at the start of the game: what you need in the HOUSE (listen to a signal, a thing that was carried home). Cheap
```
While the cat is in the house, parts are hidden and `PROCESS_MODE_DISABLED`. A part never touches another part's files or nodes, it calls `part(id)`.

**Everything that wind can move** joins the group `under_blow` and has `func blown(from: Vector3, way: Vector3, power: float) -> void` (power 0 to 1, 1 = a full nose). Loose bodies need nothing, the sneeze finds them itself. A record spins faster, a metronome swings, a bunny falls apart, a pan goes down.
**How dusty it is**: a body with the metadata `dust` (0 = clean, 1 = deep dust). Without it: 0.25 on the floor, 0 on everything else.

## `src/under/air.gd` (T0b): light, air, sky
```
var air = Under.now.air
air.spot(id, from: Vector3, to: Vector3, color: Color, energy: float, reach: float, angle_degrees: float, shadow := false) -> SpotLight3D
air.fill(id, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D          # never a shadow
air.cracks                                 # Array of {a: Vector3, b: Vector3, wide: float, bright: bool}: the cracks in the sky. Three are bright
air.shade(crack: int, share: float)        # 0 bright .. 1 dark: somebody stands on it
air.shine(boost: float, seconds: float)    # all cracks brighter for a while
air.on() / air.off()                       # only under.gd calls them
```
At most four lamps with a shadow in the whole place besides the sun of the cracks: overlook, spire, vinyl, cliffs one each. Never use `World.light.add_lamp`: `VisibleRooms` would switch it off.

## `src/under/giant.gd` (T0b): old things, very big
```
const Giant := preload("res://src/under/giant.gd")
Giant.into(k: Kit, kind: StringName, times: float, at: Transform3D, o := {}) -> AABB       # into your own Kit, merged with the rest: for scenery. Grain and weave keep their true size
Giant.stand(parent, kind, times, at, o := {}) -> StaticBody3D                              # with its mesh and body, the cat walks and climbs on it
Giant.loose(parent, kind, times, at, o := {}) -> RigidBody3D                               # can be pushed, thrown, blown. Falls slowly, because it is big
Giant.thing(kind, at: Transform3D, o := {}) -> Prop                                        # an ordinary loose thing that belongs to this place, o.times up to 2.5
Giant.block(parent, size: Vector3, at, surf: StringName, climb := false) -> StaticBody3D   # an invisible solid box. Use it instead of Kit.solid
```
Never give a body of the place the colour `gi` (the last argument of `Kit.solid`): the bounce light of the house would count it.

## `tests/under_bench.gd` (T0a)
```
extends "res://tests/under_bench.gd"
func go() -> void:
	await there()                          # loads the place when the normal start has not, builds it, brings the cat there, about 5 s
	await there([&"vinyl"])                # builds only these parts and what T0 made: faster, for a test of one part
	await home()                           # and back, at once
	if wants(&"first"): ...                # --only=first,second
```
Everything of the normal `Bench` works too: `look snap sheet press hold release mouse expect perf`.

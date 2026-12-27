# The Depot: builder reference

All paths are relative to the repository root. New work belongs below `game/src/depot/`. Signatures below preserve the code’s parameter names, defaults and return types; the receiver identifies the class or autoload.

Examples run inside a builder function after the relevant modules have loaded, except the complete `Interact` and test scripts. `World` references can be null in partial tests.

## 1. `Kit`, `Mats` and merged geometry

Metres, **+Y up, −Z forward**. A box is centred; a cylinder stands on its origin. `Kit.frame` transforms subsequent parts, `tint` multiplies their vertex colours, `grain` selects the texture axis (`-1` = longest), and `shift = false` aligns texture origins.

| Receiver | Exact signature |
|---|---|
| Kit, static | `put(x: float, y: float, z: float, yaw := 0.0, pitch := 0.0, roll := 0.0) -> Transform3D` |
| Kit | `box(size: Vector3, at: Variant, mat: Variant, bevel := -1.0) -> void` |
| Kit | `slab(size: Vector3, radius: float, at: Variant, mat: Variant, bevel := 0.003) -> void` |
| Kit | `cylinder(radius: float, height: float, at: Variant, mat: Variant, bevel := 0.0015) -> void` |
| Kit | `sphere(radius: Variant, at: Variant, mat: Variant, sides := 0) -> void` |
| Kit | `lathe(profile: Array, at: Variant, mat: Variant, round := 0.0015, sides := 0) -> void` |
| Kit | `tube(points: Array, radius: Variant, at: Variant, mat: Variant, smooth := true, cap := 1, sides := 0) -> void` |
| Kit | `rod(a: Vector3, b: Vector3, radius: Variant, mat: Variant, cap := 1) -> void` |
| Kit | `extrude(outline: Array, depth: float, at: Variant, mat: Variant, bevel := 0.002, turn_grain := false) -> void` |
| Kit, static | `round_rect(w: float, h: float, r: float, steps := 6) -> Array` |
| Kit | `trim(profile: Array, path: Array, up: Vector3, mat: Variant, closed := false, round := 0.0012) -> void` |
| Kit | `pillow(size: Vector3, at: Variant, mat: Variant, piping := 0.0, border := 0.0, plump := 1.0, piping_mat: Variant = null) -> void` |
| Kit | `sheet(nu: int, nv: int, f: Callable, at: Variant, mat: Variant, size := Vector2.ONE, thick := 0.0) -> void` |
| Kit | `quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: Variant, uv := Vector2.ZERO) -> void` |
| Kit | `add(mesh: Mesh, at: Variant, mat: Variant = null) -> void` |
| Kit | `raw(mat: Variant, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, t: PackedVector4Array, uv: PackedVector2Array, tri: PackedVector3Array) -> void` |
| Kit | `mesh() -> ArrayMesh` |
| Kit | `build(parent: Node, name := "Kit", at := HERE, shadow := true) -> MeshInstance3D` |
| Kit, static | `solid(parent: Node, size: Vector3, at: Variant, surf: StringName, gi: Variant = null, layer := World.L_FURNITURE) -> StaticBody3D` |
| Kit, static | `mark(body: Node3D, surf: StringName, gi: Variant = null, size := Vector3.ZERO) -> void` |

`at` accepts `Vector3` or `Transform3D` where typed `Variant`; `Kit.put()` angles are **degrees**. Lathe profiles are `[radius, height]`; tube caps are `0` open, `1` flat, `2` round. Extrusions use XY outlines and extend through Z; slabs lie in XZ.

Pass a `ShaderMaterial` directly as `mat`. Parts sharing the **same Material object** merge into one surface; different materials remain separate surfaces in one mesh. `add(..., null)` retains source materials. Collision is separate: build suitable `solid()` boxes, leaving crawl spaces open.

`Mats` static signatures: `of(name: Variant, tint := Color.WHITE, scale := 1.0) -> Material`; `plain(tint: Color, rough := 0.5, metal := 0.0) -> Material`; `color(name: Variant, tint := Color.WHITE) -> Color`; `surf(name: Variant) -> StringName`; `textures() -> Array[StringName]`.

Every recognised `Mats.of` name, with four words of description:

| Name | Description | Name | Description |
|---|---|---|---|
| `oak_floor` | Natural warm oak planks | `checker_tile` | Alternating square ceramic tiles |
| `hex_tile` | Small pale hexagonal tiles | `square_tile` | Pale square tiled surface |
| `subway_tile` | White rectangular wall tiles | `plaster` | Pale textured plaster finish |
| `brick` | Warm rough brick surface | `stone_counter` | Dark polished stone counter |
| `marble` | Pale veined marble surface | `terracotta` | Warm earthy ceramic surface |
| `painted_wood` | Painted textured wooden surface | `oak` | Natural warm oak grain |
| `walnut` | Dark natural walnut grain | `birch` | Light natural birch grain |
| `wicker` | Brown woven wicker strands | `cork` | Warm granular cork surface |
| `bark` | Dark rough tree bark | `linen` | Natural woven linen cloth |
| `cotton` | Soft woven cotton cloth | `curtain` | Thin light transmitting cotton |
| `velvet` | Soft directional velvet pile | `corduroy` | Ribbed directional woven cloth |
| `knit` | Looped knitted fabric pattern | `terry` | Soft looped towel fabric |
| `carpet` | Dense soft carpet fibres | `sisal` | Coarse woven sisal fibres |
| `leather` | Textured supple leather surface | `brushed_metal` | Directional brushed metallic surface |
| `chrome` | Smooth reflective cool metal | `brass` | Warm yellow metallic surface |
| `copper` | Warm reddish metallic surface | `black_metal` | Dark textured metal surface |
| `glass` | Clear smudged transparent glass | `frosted_glass` | Frosted translucent glass surface |
| `glazed_ceramic` | Smooth glazed ceramic surface | `porcelain` | Pale glossy porcelain surface |
| `gloss` | Smooth glossy tinted surface | `plastic` | Textured tintable plastic surface |
| `rubber` | Soft textured rubber surface | `paper` | Pale textured paper surface |
| `cardboard` | Brown fibrous cardboard surface | `soil` | Dark loose soil texture |
| `leaf` | Thin light transmitting foliage | `snow` | Pale textured snow surface |

Own house shaders include `res://shaders/house/gi.gdshaderinc` and use its irradiance in world coordinates; ordinary `StandardMaterial3D` misses the room’s bounce lighting. For Under lighting, use `Giant.old(name: Variant, tint := Color.WHITE, grain := 1.0, o := {}) -> Material`, or `Close.of(mat: Material, o := {}) -> Material`, with preloads from `src/under/`. `Close.need_cracks() -> void` must precede shaders using the Under crack uniform; `Close.give_maps(m: ShaderMaterial) -> void` supplies close texture maps.

```gdscript
var k := Kit.new()
var material := Mats.plain(Color("cc8833"), 0.4) as ShaderMaterial
k.box(Vector3(0.5, 0.1, 0.4), Vector3(0, 0.5, 0), material)
k.cylinder(0.04, 0.45, Vector3.ZERO, material)
k.build(World.stage, "DepotStand")
Kit.solid(World.stage, Vector3(0.5, 0.1, 0.4), Kit.put(0, 0.5, 0), &"wood", Mats.color("oak"))
```

For generated organic meshes: `SdfMesher._init(shape: String, bones := 1, extras := 1) -> void`, `mesh(spec: Dictionary) -> Array`, `dots(spec: Dictionary) -> Array`, `settle(pos: PackedVector3Array, part := 0, step := 0.0002) -> PackedVector3Array`, `paint(pos: PackedVector3Array, part := 0) -> Array`, `free_all() -> void`.
Its GLSL supplies `float map(vec3 p)` and `void paint(inout Point o)`; inside is negative. `paint` must not call `map`. Specs use `bounds`, `cell`, optional `fine`, `triangles`, `error`, `part`, and nested `detail`.
Static helpers: `joined(a: Array, b: Array) -> Array`; `flags() -> int`; `simplify(pos: PackedVector3Array, ids: PackedInt32Array, triangles: int, error: float) -> Array`; `kept(title: String, key: String, make: Callable) -> Variant`; `held(title: String, key: String) -> Variant`; `hold(title: String, key: String, v: Variant) -> void`. `flags()` describes the four-float custom channels. Generate during building, then retain the mesh.

## 2. Loose things: physics, ownership and cause

`Props.make` places the **middle of the underside**, adds the prop under `World.props`, records `home`, registers it in `Props.all`, and normally starts it asleep. Transform scale is removed.

| Receiver | Exact signature |
|---|---|
| Props, static | `make(kind: StringName, at: Transform3D, o := {}, quiet := true) -> Prop` |
| Prop | `setup(of_kind: StringName, o: Dictionary) -> void` |
| Prop | `shove(at: Vector3, impulse: Vector3, by: StringName = &"cat") -> void` |
| Prop | `touch(by: StringName, slowly := false) -> void` |
| Prop | `by_cat() -> bool` |
| Prop | `claim(by: StringName) -> bool` |
| Prop | `unclaim(by: StringName) -> void` |
| Prop | `rests() -> bool`; `center() -> Vector3`; `start_again() -> void`; `empty() -> void` |
| Props, static | `near(at: Vector3, reach: float) -> Array[Prop]`; `now() -> float` |
| Props, static | `follow_room(p: Prop) -> void`; `leave_room(p: Prop) -> void`; `later(work: Callable) -> void` |
| PropKinds, static | `of(kind: StringName) -> Array`; `has_flag(kind: StringName, flag: String) -> bool` |

`shove` takes a **world point and impulse in N·s**, records the mover and wakes the prop. For a desired velocity change, use `impulse = delta_velocity * mass`. `touch` records cause without supplying motion; it unfreezes an uncarried prop. `by_cat()` means `who == &"cat"` within the preceding **seven game seconds**. Moving props can pass that attribution to other props on contact.

`claim` returns false if unavailable; success sets `carried` and saves collision layers/masks, freeze settings, gravity, damping, interpolation and transform. `unclaim` restores physics and room tracking; a displaced prop is unfrozen. Call `touch(&"cat")` afterwards if the cat caused its release. A claim alone neither freezes nor disables collisions.

`rests()` means sleeping **or frozen**, whole and uncarried. `{"hanging": true}` starts frozen; `Props.calm()` also freezes suitable established scenery. `carried_changed` is the prop’s own signal; `sleeping_state_changed` is inherited. Falls and breaks use Bus signals.

Kinds and weight entries from `PropKinds.LIST` follow. Positive numbers are **kg**; `ρ` is **kg/m³ of the fitted bounding box**:

| Kind: weight | Kind: weight | Kind: weight | Kind: weight |
|---|---|---|---|
| `glass`: .22 | `wine_glass`: .16 | `mug`: .33 | `bowl`: ρ620 |
| `plate`: .42 | `vase`: .75 | `jar`: .60 | `cotton_jar`: .25 |
| `bottle`: .90 | `perfume`: .16 | `nail_polish`: .04 | `toothbrush_cup`: .22 |
| `snow_globe`: .45 | `figure`: .18 | `carving`: .06 | `plant_pot`: ρ900 |
| `picture_frame`: .35 | `egg`: .06 | `candle`: .14 | `alarm_clock`: .25 |
| `camera`: .60 | `phone`: .18 | `glasses`: .03 | `remote`: .11 |
| `controller`: .25 | `headphones`: .25 | `record`: .18 | `metronome`: .50 |
| `calculator`: .12 | `stapler`: .20 | `tape`: .06 | `pen_cup`: .20 |
| `scissors_case`: .10 | `book`: ρ620 | `binder`: ρ260 | `magazine`: .18 |
| `letter`: .012 | `paper`: .005 | `paper_sheet`: .005 | `sticky_notes`: .04 |
| `cereal_box`: .35 | `milk_carton`: .90 | `box`: ρ150 | `storage_box`: ρ45 |
| `parcel`: ρ70 | `light_bulb_box`: .08 | `tin_can`: .12 | `coin`: .005 |
| `bell`: .12 | `keys`: .06 | `spoon`: .045 | `knife`: .06 |
| `detergent_bottle`: .90 | `spray_bottle`: .50 | `shampoo`: .40 | `brush`: .12 |
| `button`: .002 | `clothes_peg`: .008 | `dice`: .004 | `glove`: .06 |
| `hat`: .12 | `scarf`: .18 | `shoe`: .40 | `slipper`: .18 |
| `sock`: .03 | `hand_towel`: .15 | `comb`: .03 | `hairbrush`: .09 |
| `hand_cream`: .09 | `lip_balm`: .015 | `soap`: .09 | `toothbrush`: .015 |
| `rubber_duck`: .05 | `paper_roll`: .11 | `umbrella`: .45 | `cushion`: .50 |
| `yarn_ball`: .06 | `feather`: .0015 | `toy_mouse`: .02 | `ball`: .03 |
| `spring`: .01 | `hair_tie`: .002 | `pen`: .012 | `bread`: .035 |
| `apple`: .17 | `cucumber`: .30 | `orange`: .19 | `sponge`: .015 |
| `bauble`: .028 | `tree_star`: .09 | `twigs`: .05 | `twig`: .012 |
| `plant`: .25 | `open_parcel`: .55 | `bouncy_ball`: .012 | `party_cannon`: .30 |
| `roast_chicken`: 1.10 | `chicken_bones`: .05 | `talking_can`: .55 | `catnip_tin`: .09 |
| `catnip_bag`: .02 | `paper_bag`: .07 | `baguette`: .24 | `plunger`: .34 |
| `pet_cam`: .13 | `pipe_wrench`: .55 | `toolbox`: 4.2 | `snow_head`: 3.0 |
| `carrot`: .06 | | | |

**Size is generated, not stored in that table.** `PropLooks.of(kind: StringName, o: Dictionary) -> Look` returns `box.size` in metres; a created prop exposes `p.look.box.size` and its calculated `p.mass`. `o.size: Vector3` requests dimensions; fitting has a 6% tolerance and clamps each scale factor to `.2..5`, except the `upright` path. Fixed-kg kinds retain their table mass when resized; density kinds use `max(density * x * y * z, .0015)`.

Rows also supply surface, collision form, breaking speed, worth, friction, rebound and flags. Forms are `box`, `ball`, `hull`, `round`, `roll`, `hollow`, `flat`, `soft`, `crate`; flags are `c` carry, `s` sail, `t` toy, `o` open container. Collision thickness is at least `.004 m`.

**Own shapes:** there is no public shape-registration function. The existing extension pattern in `under/lost/relics.gd:40` installs a `PropLooks.Look` under a unique options cache key, then uses `Props.make`. This is private cache coupling: keep the key consistent with `PropLooks.of`, and do not overwrite an ordinary kind’s default look.

```gdscript
var o := {"depot": "block"}; var k := Kit.new()
k.box(Vector3(0.04, 0.04, 0.04), Vector3(0, 0.02, 0), "rubber")
var l := PropLooks.Look.new(); l.mesh = k.mesh(); l.box = l.mesh.get_aabb()
var s := BoxShape3D.new(); s.size = l.box.size
l.shapes = [[s, Kit.put(0, 0.02, 0)]]
PropLooks._made["%s|%s" % [&"button", o]] = l
var p := Props.make(&"button", Kit.put(0, 0.2, 0), o); p.mass = 0.08
p.shove(p.center(), Vector3.RIGHT * p.mass)
```

Under helpers, all static: `stand(parent: Node, kind: StringName, times: float, at: Transform3D, o := {}) -> StaticBody3D`; `into(k: Kit, kind: StringName, times: float, at: Transform3D, o := {}) -> AABB`; `loose(parent: Node, kind: StringName, times: float, at: Transform3D, o := {}) -> RigidBody3D`; `thing(kind: StringName, at: Transform3D, o := {}) -> Prop`. `loose` creates an unbreakable, uncarryable Prop with `.4` gravity; `thing` creates an ordinary portable object. Use `prepare(under: Node3D, kind: StringName, times: float, o := {}) -> void` asynchronously before new giant forms.

## 3. Things to use

`Interact` extends `Area3D`. Exact lifecycle: `can(_cat: Cat) -> bool`; `begin(_cat: Cat) -> void`; `tick(_cat: Cat, dt: float) -> bool`; `end(_cat: Cat) -> void`.
Attachment: `put_on(parent: Node3D, at := Vector3.ZERO, radius := 0.10) -> Interact`.
Static helpers: `give(need: StringName, amount: float) -> void`; `around(cat: Cat, p: Vector3, far := 0.225) -> Variant`; `marked(n: Node, mark: StringName) -> Node`.

`can` is queried about ten times a second nearby. Set `spot` in **world space**, −Z towards the target. CatActs walks there, settles, calls `begin`, ticks until false, then calls `end`; player movement interrupts. `end` follows a successful `begin`; optional `cancel()` is consulted when interrupted before beginning. `around` returns a reachable transform or null.

Set `verb`, short `prompt`, `rank`, optional `pose` and optional world-space `mouth`. The base `begin` resets `time`; overriding `tick` must advance it itself. This complete script gives a brief comfortable sit; instantiate it and call `put_on`:

```gdscript
extends Interact
func can(_cat: Cat) -> bool:
	spot = _cat.global_transform; return true
func begin(_cat: Cat) -> void: time = 0.0
func tick(_cat: Cat, dt: float) -> bool:
	time += dt
	return time < 1.0
func end(_cat: Cat) -> void: Interact.give(&"comfort", 0.02)
```

`Uses.Nest.new()` already supplies `nap`, “Curl up”, reachability, comfort, loaf then sleep; assign its world `spot` and attach it. `Cat.do_verb(verb: StringName, what: Node = null) -> bool` starts an action directly.

| Mark | Where and meaning |
|---|---|
| group `climbable` | Put on the actual solid body; jump finding can choose a claw hold. |
| metadata `scratch` | On body or nearby ancestor; `Uses.Scratch` finds it. Scratch is approved when the hit body is also `climbable`. |
| metadata `surf` | Actual body’s surface name; `Kit.mark` sets it. |
| metadata `bounce` | Actual landing body’s float: roughly `1.0` bed, `.8..95` sofa, lower cushion. Landing with Jump held, or limp, can rebound. |
| metadata `warm` | Presence on floor ancestry or the active action marks warmth; use `true`. |

`Giant.block(parent: Node, size: Vector3, at: Variant, surf: StringName, climb := false) -> StaticBody3D` provides a climbable invisible box. `CatBounce.of(what: Variant) -> float` treats Prop cushions specially: `.8`; other Props return zero.

## 4. The cat

| Cat signature | Meaning |
|---|---|
| `launch(v: Vector3, by: StringName = &"", spin := Vector2.ZERO) -> void` | Velocity, m/s; spin is rad/s over nose and around long axis. Capped at `11 m/s`. |
| `flop() -> void` | Become limp while retaining motion. |
| `ride(on: Node3D, at := Transform3D.IDENTITY, how: StringName = &"loaf") -> bool` | Paw transform local to ride; false while carried or target invalid. |
| `get_off(v := Vector3.ZERO, by: StringName = &"") -> void` | Leave current ride; zero falls, nonzero launches. |
| `float_on(how := {}) -> bool` | Enter FLOAT; false while carried. |
| `float_off(v := Vector3.ZERO) -> void` | End float and retain supplied velocity. |
| `pace_by(who: StringName, factor: float) -> void` | Named factors multiply; `1.0` removes yours. |
| `full_pace() -> float` | Needs pace multiplied by named factors. |
| `look(who: StringName, values: Dictionary) -> void` | Named face request: `puff`, `pupil`, each 0..1; `{}` removes it. |
| `teleport(pos: Vector3, to_yaw := 0.0) -> void` | Reset motion, action, jump finder, interpolation and camera; yaw is radians. |
| `meow(kind: StringName = &"ask") -> void` | Sound, hearing event and meow signal. |
| `start_zoomies() -> void` | Requires `energy_burst >= 1`, not carried or already zooming. |
| `is_busy() -> bool`; `is_hidden() -> bool`; `is_warm() -> bool` | State queries. |

Modes: `Cat.Mode.GROUND`, `LEAP`, `FALL`, `GLIDE`, `CLIMB`, `CARRIED`, `FLOP`, `RIDE`, `FLOAT`, `SQUEEZE`. `GLIDE` includes pulling over an edge.

`driver: Callable` receives the cat after input reading and may alter `wish`, `running`, `sneaking`; `locked: bool` suppresses keys. `attention` is a world `Vector3`, `Node3D` or null and overrides normal head targeting. `light_bones` is `0..1`, slowing falls; restore its previous value. `weight` defaults to `Cat.MASS = 4.2 kg`.

Ride objects may implement `steer(cat, stick, dt)`, `get_off(cat) -> Vector3`, and `ride_words() -> String`; the jump path adds `CatStunt.HOP_OFF = 2.9 m/s` upward. Ride position follows the object’s transform.

Float dictionary: `kind` is `hover`, `free`, or `hang`; fields include `who`, `height`, `speed`, `rise`, `grip`, `roll`, `pose`, `on_key`, `on_end`. `on_key(key: StringName) -> bool` consumes `jump` or `flop`. `on_end()` runs once when floating ends, including external interruption. `cat.floating.sink(by: float) -> void` lowers a hanging float’s target.

| Hear | Actual signal |
|---|---|
| Swat | `CatPaw.swatted(what: Node, at: Vector3)` on cat node `Paw`; `what` can be null. |
| Slow push | `CatPaw.pushing(what: Node, seconds: float)` repeatedly; seconds is accumulated hold time. |
| Air rally | `CatPaw.batted(what: Prop, count: int)` |
| Rub | `Bus.cute(kind: StringName, pos: Vector3, amount: float)` with `kind == &"rub"` from Deed. |
| Meow | `Bus.cat_meowed(kind: StringName, pos: Vector3)` |
| Landing | `Cat.landed(fall_speed: float, height: float)` |
| Zoomies | `Bus.zoomies_changed(on: bool)` |
| Launch | `Bus.cat_launched(by: StringName, v: Vector3)` |
| Other contact | `Cat.bumped(body: Object, at: Vector3, bump_speed: float)`; `Cat.clawed(body: Object, at: Vector3, strength: float)` |
| Air wall | `Cat.hit_wall(normal: Vector3, speed: float)` after movement, safe for another launch. |

`CatMotion.struck(side: int, at: Vector3)` is animation timing, about `.17 s` into a swat. Its public readers are `paw_at(side: int) -> Vector3`, `mouth() -> Transform3D`, `head_at() -> Vector3`; `squash(speed: float) -> void` supplies landing squash.
`CatMouth` exposes `take(p: Prop) -> void`, `drop(push := Vector3.ZERO) -> void`, signals `took(what: Prop)` and `dropped(what: Prop, at: Vector3)`.

```gdscript
var cat := World.cat as Cat
cat.pace_by(&"depot", 0.8)
cat.look(&"depot", {"pupil": 0.9})
cat.launch(Vector3(0, 5, -2), &"depot", Vector2(2, 0))
cat.landed.connect(func(_speed: float, _height: float) -> void:
	cat.pace_by(&"depot", 1.0); cat.look(&"depot", {}), CONNECT_ONE_SHOT)
```

## 5. Camera: preserve the low eye

`CatCamera`: `kick(strength: float) -> void`; `snap() -> void`; `look_also(who: Node3D, seconds := 1.5) -> void`; `come_round(to: float, dt: float) -> void`; `look_through(on: bool) -> void`; `places() -> Array[Vector3]`; `aim_dir() -> Vector3`; `aim_from() -> Vector3`.

`guide: Callable` receives `dt` each rendered frame **after** ordinary camera placement; the current call ignores its returned value. Save and restore a previous guide. Static `above: Callable` maps world position to a minimum camera height for visually solid surfaces without collision.

Limits: near plane `.03 m`, collision ball `.06 m`, usual boom `1.1 m`; pitch `-.9..1.15 rad`, positive down, resting `.2`; standing eye `(0, .245, -.19)`. Camera blockers use `World.SOLID | World.L_CAMERA`. Camera motion belongs in `_process`, following interpolated transforms. `kick` obeys shake/vibration settings; `look_also` is disabled when shake is zero.

```gdscript
var cat := World.cat as Cat
cat.camera.snap()
cat.camera.look_through(false)
cat.camera.kick(0.12)
```

## 6. News: events, score, hearing and words

These are **signals**, emitted with `.emit(...)`:

| Bus signal signature | Use |
|---|---|
| `trick(id: StringName, words: String, points: int, pos: Vector3)` | Once at completion; raw points, usually 10..100. Give different achievements different ids. |
| `moment(weight: float, pos: Vector3)` | Request slow motion, weight 0..1; SlowTime decides. |
| `noise(pos: Vector3, loudness: float, kind: StringName, source: Node)` | AI hearing: `.05` step, `.2` toy, `.4` fall, `.7` glass, `1` wakes house. |
| `mischief(kind: StringName, what: Node, points: int, pos: Vector3)` | The object that knows reports wrongdoing. |
| `cute(kind: StringName, pos: Vector3, amount: float)` | Affectionate action, amount 0..1. |
| `prop_fell(prop: Node, speed: float, by_cat: bool)` | Fall attribution is already calculated. |
| `prop_broke(prop: Node, pos: Vector3, by_cat: bool)` | Break attribution is already calculated. |
| `spilled(kind: StringName, pos: Vector3, liters: float, by_cat: bool)` | Spill attribution. |
| `cat_did(verb: StringName, what: Node)` | Broad actions; not uniformly an “action finished” event. |
| `run_banked(points: int, list: Array, room: StringName)` | Final combined score. |
| `thought(text: String, seconds: float)` | Short on-screen cat thought. |
| `human_said(words: String, mood: StringName, pos: Vector3)` | Text filtered through the cat’s understood words. |
| `spells_end(why: StringName)` | Restore temporary changes; must tolerate repeated calls. |
| `state_changed(state: StringName)` | `title`, `playing`, `paused`, `sleeping`. |

`World.noise(pos: Vector3, loudness: float, kind: StringName, source: Node = null) -> void` emits hearing news; it does **not** play audio. Conversely, `Sfx.play` alone does not report AI noise. `Voice.say` does not emit `human_said`.

TrickRun handles repetition discounts, multipliers and banking; do not calculate them in a toy. `Tricks.me` can be null. `TrickRun.finish() -> void` banks; `clear() -> void` discards. SlowTime alone owns `Engine.time_scale`: moments require weight ≥ `.3`, normally have a 25 s cooldown, and are disabled in tests without `--slow`.

```gdscript
var at := World.cat.global_position
Sfx.play(&"bubble_wrap", at)
World.noise(at, 0.22, &"pop", World.cat)
Bus.trick.emit(&"pop", "One more", 2, at)
Bus.moment.emit(0.5, at)
Bus.thought.emit("Again.", 1.5)
```

## 7. Sound, including a place’s own bank

| Receiver | Exact signature |
|---|---|
| Sfx | `play(sound: StringName, pos := Vector3.ZERO, db := 0.0, pitch := 1.0) -> void` |
| Sfx | `loop(sound: StringName, on: Node3D = null, db := 0.0, pitch := 1.0) -> int` |
| Sfx | `loop_at(sound: StringName, pos: Vector3, db := 0.0, pitch := 1.0) -> int` |
| Sfx | `tune(handle: int, db: float, pitch := 1.0) -> void`; `stop(handle: int, fade := 0.2) -> void`; `is_on(handle: int) -> bool` |
| Sfx | `impact(a: StringName, b: StringName, speed: float, pos: Vector3, size := 0.3) -> void` |
| Sfx | `ui(sound: StringName, db := 0.0, pitch := 1.0) -> void` |
| Sfx | `play_stream(stream: AudioStream, own: float, loud: float, pos: Vector3, pitch := 1.0, group := &"Effects", seconds := 0.0) -> AudioStreamPlayer3D` |
| Sfx | `speak(stream: AudioStream, own: float, loud: float, on: Variant, group := &"Voice") -> int` |
| Sfx | `work(job: Callable, first := false) -> void` |
| Voice, static | `say(words: String, mood: StringName = &"calm", on: Variant = null, db := 0.0, options := {}) -> float` |
| Voice, static | `mouth(on: Variant = null) -> float`; `speaks(on: Variant = null) -> bool`; `hush(on: Variant = null) -> void` |

Named sounds come from `SoundNames.TABLE`; `ALSO`, swapped name halves and surface aliases add recognised variants. `db = 0` uses the sound’s natural level. Pools are bounded: 24 one-shots, 18 loops; repeated identical sounds have a `.04 s` gap. Tests are silent unless `--sound`.

**Add sounds from outside the shared audio code:** follow `under/sound/shop.gd` and `under/parts/sound.gd`. Keep local recipes and a local manifest; enqueue synthesis through `Sfx.work`, keep returned streams locally, and feed `play_stream` or `speak`. Do not require edits to `audio/names.gd` or shared-bank insertion.

The worker receives `Synth`; `render(s: Score) -> Array[Dictionary]` returns generated takes. `Bank.wav(pcm: PackedByteArray, looped := false) -> AudioStreamWAV` wraps samples. Worker code must not touch scene nodes; defer delivery to the main thread. Cache keys must cover recipe and synthesizer sources.

Existing Under Shop API: `build(under: Node3D) -> void`, `pick(n: StringName) -> Array`, `close() -> void`. Build returns after handing jobs over; readiness arrives later through `is_full`. `pick` returns `[stream, measured_loudness]` or `[]`. Under sound part API: `play(id: StringName, at: Vector3, db := 0.0, pitch := 1.0) -> void`; `loop(id: StringName, on: Variant = Vector3.ZERO) -> int`; `wake() -> void`; `sleep() -> void`.

The part connects machine signals from outside, temporarily switches `own_sound` off only when its replacement bank is ready, tracks every connection/loop/pooled stream, and restores fallback sound on departure. When stopping a pooled player later, verify it still contains your stream.

```gdscript
var machine := World.stage
var handle := Sfx.loop(&"clock", machine)
Sfx.tune(handle, -6.0, 0.9)
Voice.say("READY.", &"calm", machine, 0.0, Voice.CAN)
Sfx.stop(handle, 0.2)
```

`Voice.CAN` supplies a small machine voice. Third argument selects the speaker; each speaker has its own line and mouth envelope. The return value estimates duration, not audio completion.

## 8. Many moving things for little cost

`Kit.spread(parent: Node, name: String, what: Mesh, places: Array, shadow := true) -> MultiMeshInstance3D` repeats geometry with one instance transform per copy; each mesh surface still contributes drawing work. It supplies no collision.

For per-instance animation, set `MultiMesh.transform_format`, `use_colors`, and `use_custom_data` **before** `instance_count`. Custom data is four floats exposed as shader `INSTANCE_CUSTOM`. `under/bunnies/looks.gd` packs 12 transform + 4 colour + 4 custom floats per instance and submits one buffer each picture; it renders detailed looks without shadows and a separate cheap shadow mesh.

Use a few actual bodies near the cat and decorative instances elsewhere: the vinyl sea has 3,840 decorative coins and a pool of 22 loose bodies. Limit visible instances and give animated geometry adequate bounds.

`AnimatableBody3D` suits authored moving solid floors. Update physical motion on physics ticks; choose `sync_to_physics` for the update path rather than copying it blindly. Existing scale carriers retain the default, while directly driven fingers, marble and bridge pegs explicitly disable it. Account for platform velocity when launching.

**Do not build meshes, bake textures, compile/load new shaders, synthesize sound, or rebuild a large population in `_physics_process`.** Keep it to movement, bounded queries and state changes; spread work over ticks. CatMotion handles visual pose per picture.

For long builds, Under provides `breath() -> void` and `aside(work: Callable) -> void`. Await `breath` between bites; `aside` runs arithmetic/mesh work on a worker. Resolve materials before entering it; no scene nodes, Props or material-name lookup inside.
`shell_work.gd` provides static `mesh(under: Node3D, work: Callable) -> ArrayMesh` and `show(parent: Node, name: String, m: ArrayMesh, shadow := true) -> MeshInstance3D`.

`MoverLamps.add(root: Node3D, bit: int, mid: float) -> void` registers moving looks on an allocated picture layer; `MoverLamps.join(what: Node, bit: int) -> void` puts attached looks on that mover’s layer. Physics layers and picture layers are separate. Coordinate layer allocation; `World.SEE_CAT` and `SEE_HUMAN` already belong to those movers. Ordinary moving shadow casters can force every nearby lamp to redraw.

```gdscript
var mm := MultiMesh.new()
mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
mm.mesh = SphereMesh.new(); mm.instance_count = 1
mm.set_instance_transform(0, Kit.put(0, 0.5, 0))
mm.set_instance_custom_data(0, Color(0.2, 0.4, 0.6, 1))
var looks := MultiMeshInstance3D.new(); looks.multimesh = mm
looks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
World.stage.add_child(looks)
```

For Under lamps use `air.spot(id: StringName, from: Vector3, to: Vector3, color: Color, energy: float, reach: float, angle_degrees: float, shadow := false) -> SpotLight3D` or `air.fill(id: StringName, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D`. They protect coat lighting; at most four spot shadows serve the whole place.

## 9. Tests and blind runs

Extend `Bench`; override `go() -> void`. Bench runs it, prints `RESULT`, and exits with code 0 or 1.

| Bench signature | Purpose |
|---|---|
| `wait(frames := 1) -> void`; `secs(s: float) -> void` | Await process frames; await real-time timer ignoring time scale. |
| `expect(ok: bool, what: String) -> bool`; `done() -> void` | Count/report checks; terminate. |
| `look(from: Vector3, to: Vector3, fov := 60.0) -> void`; `game_view() -> void` | Free camera; restore game camera. |
| `picture(width := 960) -> Image`; `snap(file: String, width := 960) -> void` | Await a frame; capture or save JPG. |
| `sheet(file: String, views: Array, columns := 2, width := 800, settle := 30) -> void` | Camera contact sheet. |
| `paste(file: String, list: Array[Image], columns := 2) -> void` | Join images. |
| `press(action: String, seconds := 0.1, strength := 1.0) -> void` | Press, wait, release through real input dispatch. |
| `hold(action: String, strength := 1.0) -> void`; `release(action: String) -> void`; `mouse(rel: Vector2) -> void` | Input events. |
| `gpu_memory() -> Dictionary`; `perf(label: String, seconds := 4.0) -> Dictionary` | MiB counters; uncapped performance measurement. |

`under_bench.gd` extends Bench: `load_place(ids: Array = []) -> void`, `there(ids: Array = []) -> void`, `home() -> void`, `wants(id: StringName) -> bool`, `check_parts() -> void`. Only the first load chooses parts; `wants` reads comma-separated `--only`. Its `under` field is the loaded place.

Use action names from `Controls.MAP`; `Controls.label(action: String) -> String` supplies prompts. Relevant actions include `forward`, `back`, `left`, `right`, `run`, `sneak`, `jump`, `paw`, `use`, `mouth`, `meow`, `rest`, `groom`, `zoomies`, `flop`, `sense`, `view`.

`BLIND=1` in `tools/gd.sh` means headless fixed steps and no meaningful pictures. `World.drawn() -> void` safely substitutes a process frame; `Bench.picture` returns a 16×9 blank fallback. **Directly awaiting `RenderingServer.frame_post_draw` hangs headless.** Audio has no worker there: waits for sound readiness can also hang. GPU meshes/textures and visual quality require a rendered run; cached shapes are not proof of fresh generation.

```gdscript
extends Bench
func go() -> void:
	await wait(2)
	expect(Cat.RADIUS == 0.075, "cat clearance radius")
	expect(PropKinds.has_flag(&"ball", "t"), "ball is a toy")
```

Test real inputs, interrupted actions, repeated cleanup, repeated visits and return-home restoration. Check visible access as well as collision reachability. Measure performance with a window on the target GPU, without competing tests.

## 10. Traps to keep beside the editor

1. `Kit.put` takes degrees; cat teleport yaw takes radians — `game/src/gen/kit.gd:60`, `game/src/cat/cat.gd:159`.
2. A mesh is not a floor; build collision separately and preserve gaps underneath — `game/src/gen/kit.gd:17`, `game/src/gen/kit.gd:675`.
3. Equal-looking separate Material objects prevent merging — `game/src/gen/mats.gd:5`, `game/src/gen/kit.gd:710`.
4. Unknown material names silently become gray after a warning — `game/src/gen/mats.gd:85`.
5. `sheet` without thickness has one visible side unless its material disables culling — `game/src/gen/kit.gd:488`.
6. Do not opt lights or shared shadow geometry into `lod_edge` — `game/src/gen/kit.gd:44`.
7. `Props.make` strips transform scale; request size or grow actual shapes — `game/src/props/props.gd:31`, `game/src/under/giant.gd:131`.
8. Direct impulse/transform changes omit cat attribution unless you also record cause — `game/src/props/prop.gd:168`.
9. `shove` defaults to cat attribution: autonomous machines must pass their actual cause — `game/src/props/prop.gd:169`.
10. `by_cat()` expires after seven game seconds; preserve intent separately for longer mechanisms — `game/src/props/prop.gd:214`.
11. A claim is fallible and does not itself freeze a prop — `game/src/props/prop.gd:187`.
12. Unclaim restores physics but does not declare the cat responsible — `game/src/props/prop.gd:197`.
13. `carried` includes machine claims; paw, mouth and human systems intentionally leave claimed things alone — `game/src/props/prop.gd:185`.
14. Broken props retain their node; use `is_broken`, not node existence, to test wholeness — `game/src/props/prop.gd:161`.
15. An Interact’s `spot` is world-space, even when its Area is attached locally — `game/src/props/interact.gd:17`.
16. Scratch approval checks the hit body’s `climbable` group, not just its parent — `game/src/props/uses.gd:174`.
17. Warmth checks metadata presence; storing `warm = false` still leaves the mark present — `game/src/cat/cat.gd:150`.
18. A Prop’s arbitrary `bounce` metadata does not override CatBounce’s Prop special case — `game/src/cat/cat_bounce.gd:17`.
19. A swat can report null; push notifications repeat and need a latch for single awards — `game/src/cat/cat_paw.gd:217`, `game/src/cat/cat_paw.gd:456`.
20. `CatMotion.struck` is visual timing, not confirmed object contact — `game/src/cat/cat_motion.gd:15`.
21. A launch above 11 m/s is capped; increasing the requested vector alone cannot extend range — `game/src/cat/cat_stunt.gd:14`.
22. Moving floors can add their velocity to a launch twice; the scale delays beam motion two ticks — `docs/under/briefs/T3.md`, STATE.
23. Rotating floors need explicit leave-velocity accounting; vinyl handles it in its dancer — `docs/under/briefs/T4.md`, STATE.
24. Ride `get_off` receives an extra upward hop from the jump path — `game/src/cat/cat_stunt.gd:375`.
25. Named pace factors multiply; reset yours with `1.0`, and face requests with `{}` — `game/src/cat/cat.gd:218`.
26. Temporary cleanup must tolerate two consecutive `spells_end` events — `game/src/core/bus.gd:63`.
27. Directly created Under lamps can bleach the coat; use the air layer’s compensated lamps — `docs/under/briefs/T0b.md`, STATE.
28. Give the Under sun zero angular distance or light can leak through the boards — `docs/under/briefs/T0b.md`, STATE.
29. Increasing every giant shape’s subdivisions breaks builders that index fixed vertices — `docs/under/briefs/T0b.md`, STATE.
30. Do not remove sleeping house collision bodies during a visit: loose objects lose their floors — `docs/under/briefs/T0a.md`, STATE.
31. Reachable pickups can still be hidden by decorative labels, dust or other toys — `docs/under/LOG.md`, 26 December integration.
32. Shader `pow` on a negative base produced holes on AMD but not the other test machine — `docs/under/briefs/T8.md`, STATE.
33. Animation poses can fold skin inside out or sink the chest into the floor; inspect low views — `docs/under/briefs/T7.md`, STATE.
34. A successful automated route does not establish controller usability or fun — `docs/under/briefs/T4.md`, STATE.
35. Historical STATE claims about missing `light_bones` were superseded; preserve current entry/exit ownership — `docs/under/briefs/T3.md`, `T5.md`, STATE; `docs/under/LOG.md`.
36. Awaiting sound Shop build does not mean its bank is ready — `game/src/under/sound/shop.gd:3`.
37. Never wait indefinitely for audio readiness without a window/audio module — `game/src/under/sound/shop.gd:5`.
38. Scene nodes and `Mats.of` are forbidden inside Under worker arithmetic — `game/src/under/under.gd:216`.
39. Concurrent live-source tests can read half-written files; use an isolated copy for integration measurements — `docs/under/LOG.md`, 26 December 13:25.
40. The recorded remaining draw/GPU budget was shared by all later attractions, not granted to each builder — `docs/under/LOG.md`, 26 December 13:30.

Example removal of two named temporary effects:

```gdscript
var cat := World.cat as Cat
cat.pace_by(&"depot", 1.0)
cat.look(&"depot", {})
```
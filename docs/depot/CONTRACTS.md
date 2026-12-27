# The Depot: what the parts promise each other

Fixed by the lead before anybody builds. Who needs a change writes it into `WISHES.md` and builds with what is here. Metres, kilograms, seconds, +y up, the same world as the house. The Under works in the same way, so its code is the best example (`game/src/under/`), but never change it.

## Space
- `Depot.at(x, y, z) -> Vector3` turns the hall numbers of `PLAN.md` into places of the world. The middle of the floor is (-39, 0, 0) in the world, the top of the floor y = 0, z is the same in both.
- `LAND`: x -57 to -21, y 0 to 12.5, z -21 to 21. `BOX` (everything with a body): x -58.5 to -20.4, y -0.5 to 14, z -22 to 26. There is no body of the house or garden in there (asked the running game on 26 December). Beyond 60 m `Cat._stay_safe` takes the cat home. What is only seen (the yard behind the van door) may reach z 41 without a body.
- Zone nodes have their origin at the origin of the world, so the places of your things are world places.

## `src/depot/depot.gd` (D0a): the place itself
```
const Depot := preload("res://src/depot/depot.gd")
Depot.now                                  # the node World.stage/Depot, null when it is not loaded
Depot.at(x, y, z) -> Vector3               # static
Depot.is_in(p) -> bool                     # static
Depot.LAND  Depot.BOX  Depot.FLOOR = 0.0
Depot.now.inside: bool                     # the cat is here
Depot.now.enter(how := &"box")             # await it. &"test" is there at once, without the ride
Depot.now.leave(how := &"van")             # await it. Every other word (title, quit, test) is immediate: the cat stands beside the box at the front door, the house is awake
Depot.now.is_travelling                    # on its way in or out: do not touch the cat now
Depot.now.kept(&"movers") -> Dictionary    # your own saved values, part of the life of the cat. Ask each time, only what JSON knows
signal entered()   signal left(how)   signal restored()      # restored: another life was loaded, read kept() again
signal arrived(label, thing)               # at home again after the van, the cat stands in the box at the front door: the label it wore before RETURN (&"" none), the Prop in its mouth or null. D8 begins here
Depot.HERE                                 # where a test arrives: Depot.at(0, 0, 8.6) on the free floor
Depot.now.way_in  Depot.now.way_out        # home_box (in the house), hall_box (rides in on the belt, waits in the van afterwards)
Depot.now.zone(&"grid") -> Node3D          # gate infeed stage tower grid city pool packing fits rack den control roof. Hang what you build below your zone
Depot.now.part(&"movers") -> Node          # another part, null when it is missing. Ask with has_method before you call it
await Depot.now.breath()                   # in every long building loop: goes on at once, or waits for the next picture
await Depot.now.aside(func() -> void: mesh = k.mesh())      # heavy arithmetic on another core: no nodes, no Props, no names of materials in there
Depot.now.tags     Depot.now.pulse     Depot.now.light       # see below. They are there in your build()
Depot.now.disguise: StringName             # what the machines take the cat for: &"" a cat, &"box" (under a box), or a word of the scanner (&"bread" &"scarf" &"vase" ..)
Depot.now.stare(at, seconds)               # everybody in the group depot_look turns to it: a Node3D or a Vector3. The red button calls it
```
**A part** is a file `src/depot/parts/<id>.gd`, found by itself. Its helpers lie in `src/depot/<id>/`.
```
extends Node3D
const ORDER := 50                          # smaller is built earlier
func build(depot: Node3D) -> void          # once, before the first visit. May take its time with await depot.breath()
func wake() -> void                        # optional: the cat arrives
func sleep() -> void                       # optional: the cat leaves. Everything of yours is back in its place, nothing of yours still acts on the cat
func at_home(depot: Node3D) -> void        # optional, once at the start of the game: what you need in the HOUSE. Cheap
```
While the cat is at home, parts are hidden and `PROCESS_MODE_DISABLED`. One bite between two `breath()` takes less than 5 ms on the old computer (2 ms on the HP). A part never touches the files or nodes of another part, it calls `part(id)`.

**Groups with a method**, so that machines find each other without names:
| Group | Method | Who |
|---|---|---|
| `depot_look` | `stare(at: Variant, seconds: float)` | whoever has a face: movers (their dots), arm, scanner lamp, cameras on the walls |
| `depot_mover` | the body of a mover, metadata `mover` = its script node | D3 |
| `depot_arm` | the hand of the arm, metadata `arm` | D4 |
| `depot_print` | `fire(kind := &"")` prints and shoots one label | D2, all printers |
| `depot_tidy` | `tidy(seconds: float)` puts everything of yours back, a little at a time, while somebody may watch | everybody with loose things |

## `src/depot/tags.gd` (D0a the rule, D2 the looks): labels
```
var tags = Depot.now.tags
KINDS = [&"express", &"fragile", &"dangerous", &"heavy", &"cat", &"return"]
tags.put(bearer: Node3D, kind: StringName, by_cat := false, at := Vector3.INF, normal := Vector3.UP) -> bool     # false: nothing sticks (peanuts, no bearer, too many)
tags.of(bearer) -> StringName              # the newest, &"" none
tags.has(bearer, kind) -> bool
tags.off(bearer, why := &"done", kind := &"")     # its job is done, or it fell off: all of its labels, or only this kind
tags.kinds(bearer) -> Array[StringName]    # all of them, the oldest first. At most two on one bearer, a third pushes out the oldest
tags.place_of(bearer, kind) -> Dictionary  # {at, normal, left}: where it sticks, in the space of the bearer (at is INF when nobody said it), and the seconds that are left
tags.can_wear(bearer) -> bool
tags.bearers(kind := &"") -> Array[Node3D]
tags.orders(bearer) -> Dictionary          # {goal: StringName, pace: float, distance: float, crew: int}: the row of PLAN.md, two labels already joined. Empty without a label
tags.bump(a: Node3D, b: Node3D, speed: float) -> bool      # two things have hit each other: above 1 m/s the label goes over. For 1 s not back to where it came from, but on to a third one at once
tags.slippery(bearer, on: bool)            # nothing sticks to it (peanuts in the fur)
signal put_on(bearer, kind, by_cat)   signal taken_off(bearer, kind, why)
```
Goals: `tube` (express), `table` (fragile), `away` (dangerous), `scale` (heavy), `box` (cat), `van` (return). A bearer is `World.cat`, a `Prop`, a mover body or the hand of the arm. **Each machine reads the label of what lies before it and acts for itself. Nobody writes a rule for another machine.** Every machine that can carry a label itself also reads its own.

## `src/depot/pulse.gd` (D0a): the state of the hall
```
var pulse = Depot.now.pulse
pulse.speed: float                         # 0 stands, 0.8 calm, 1.2 busy, 2.4 wild, negative backwards. Changes smoothly. Belts, movers, arm and lamps multiply their pace with it
pulse.fuss: float                          # 0 to 100
pulse.add(much: float, why: StringName)    # every mischief of the hall. Ignored during the great sort
pulse.step: StringName                     # &"calm" &"busy" &"wild" &"sort" &"tidy"
signal step_changed(step, before)
pulse.stop(seconds := 4.0)                 # the red button: everything stands. Calls Depot.now.stare(World.cat, seconds)
signal stopped(on: bool)
pulse.is_stopped() -> bool   pulse.goal_speed() -> float      # where the speed is going to
pulse.hold(who: StringName, speed: float)   pulse.release(who)      # the desk or the sort holds the speed
```
At 100 `pulse` says `sort`, and the part "sort" (D7) plays it and calls `pulse.calm_down()` at its end: `tidy` for 60 s, then `calm`.

## `src/depot/light.gd` (D0b)
```
var light = Depot.now.light
light.spot(id, from: Vector3, to: Vector3, color: Color, energy: float, reach: float, angle_degrees: float, shadow := false) -> SpotLight3D
light.fill(id, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D      # never a shadow
light.kelvin(4000.0) -> Color
light.beacon(id, at: Vector3, color: Color)     # a turning lamp. light.alarm(on) turns all of them, pulse calls it when the hall is wild
light.dim(share: float, seconds: float)    # 1 as always, 0 dark. The red button and the warm plates use it
light.on()  light.off()                    # only depot.gd calls them
```
Four lamps with a shadow in the whole hall, all made by D0b. Never use `World.light.add_lamp`.

## `src/depot/carton.gd` (D0b): cardboard, the main thing of this place
```
const Carton := preload("res://src/depot/carton.gd")
Carton.SIZE = {&"small": Vector3(0.30, 0.20, 0.22), &"middle": Vector3(0.45, 0.30, 0.35), &"large": Vector3(0.60, 0.45, 0.45), &"flat": Vector3(0.50, 0.08, 0.40), &"tall": Vector3(0.40, 0.90, 0.40)}
Carton.loose(at: Transform3D, size: StringName, o := {}) -> Prop          # an ordinary loose thing of this place: 0.4 to 1.6 kg, asleep, in Props.all, can wear a label. `at` is the middle of its bottom
Carton.into(k: Kit, at: Transform3D, size: Vector3, o := {})              # scenery, merged into your own Kit
Carton.many(parent: Node3D, size: StringName, count: int) -> Node3D       # one draw for hundreds: set_one(i, at: Transform3D, o := {}), hide_one(i). No bodies
Carton.open(parent: Node3D, at: Transform3D, size: Vector3, o := {}) -> Node3D      # walls, bottom and four flaps that move: flaps(share), 0 shut, 1 open. With thin bodies, the cat fits in
o: {tint: Color, tape: bool, label: StringName, worn: 0..1, wet: 0..1, hole: bool (hand hole), words: String, seed: int}
```
`src/depot/steel.gd` (D0b) has the rest that several parts need: `Steel.paint(color, worn)`, `Steel.bare()`, `Steel.rubber()`, `Steel.concrete()`, `Steel.stripes()` (yellow and black), `Steel.acrylic(tint)`, `Steel.screen(color)` as materials, and into a `Kit`: `rail(k, from, to)`, `post(k, at, high)`, `roller(k, at, wide)`, `cable(k, points)`, `bolt(k, at, size)`. `Steel.words(text, size, color) -> Material` draws printed letters (signs, labels, screens) with the stroke letters of the game, no font.

## What each part offers to the others
| Part | Offers |
|---|---|
| `belts` D1 | `surface` = real moving ground: whatever lies on it is carried, nobody has to ask. `near(p) -> float` place on the loop, `point(s) -> Transform3D`, `speed_at(s) -> float`, `drop(size, s)` a new parcel, `button: Node3D`, signal `passed(prop, where)` |
| `labels` D2 | `printers: Array`, `hold(kind)` a label on the paw of the cat, `held() -> StringName` |
| `scanner` D2 | `guess() -> StringName`, `say_on_screen(words)`, signal `scanned(what, words)` |
| `movers` D3 | `all: Array` with `body dot mood load`, `nearest(p, free := true)`, `call_to(p, count) -> Array`, `carry(bearer, to)`, `file() -> int` how many follow the cat |
| `arm` D4 | `look_at(p)`, `give(prop)`, `hand: Node3D`, `patience love` 0 to 4, `is_busy()`, `lay_over(cat)` paper |
| `wear.gd` D4 | `Wear.put(kind, size, o)`, `Wear.now`, `Wear.off(burst)`: a box over or around the cat that walks with it. D6 uses it |
| `tube` D5 | `swallow(body)`, `is_plugged`, `fire(body)`, `mouth: Transform3D` |
| `pool` D5 | `level_at(p) -> float`, `is_in(p)`, `cling(count)`, `splash(at, power)` |
| `city` D6 | `rebuild(shape := &"wall")`, `fallen() -> int` |
| `sort` D7 | `is_on()`, signal `built()` after the first carton cat |
| `home` D8 | `label_home() -> StringName`, `parcels: Array` |

Parts of the same wave are built at the same time: ask with `has_method`, and have an answer when the other is not there yet.

## Words, tricks, sounds
- Tricks: `Bus.trick.emit(id, words, points, pos)`, ids begin with `depot_`, 10 small to 100 great. Noise: `World.noise(pos, loudness, kind, source)`.
- Sounds: `Sfx.play(&"depot_beep", pos)` with your own names that begin with `depot_`, also when they do not exist yet. Write each name with one line (what one should hear, how long, how loud) into STATE of your brief: D9 makes them all. Until then use a sound of the house beside it where silence would spoil the test of the joke.
- The voice of the hall: `Depot.now.voice(words, mood)`, moods `calm` `annoyed` `offended`. Write words that the cat understands in CAPITALS, the rest becomes blah. One line at a time (2.5 s), only an offended one waits for nobody. D9: the node `Depot/Place/Voice` sends `spoke(words, mood)`.

## Tests: `tests/depot_bench.gd` (D0a)
```
extends "res://tests/depot_bench.gd"
func go() -> void:
	await there()                          # loads and builds the whole place, brings the cat there
	await there([&"belts"])                # only these parts and what D0 made: faster
	await home()
	await put_cat(Depot.at(0, 0, 5), yaw)  # the cat stands there, everything settled
	if wants(&"ride"): ...                 # --only=ride,stop
```
Everything of the normal `Bench` works too: `look snap sheet press hold release mouse expect perf wait`.

## Costs while the cat is there, at 2560 x 1440 on this computer
| | draws | card | scripts |
|---|---|---|---|
| hall and light D0b | 260 | 4.5 ms | 0.2 ms |
| belts 90, labels and scanner 60, movers 50, arm 60 | 260 | 2 ms | 0.5 ms each |
| tube and pool 90, city and fits 110, desk, sort, den 90 | 290 | 2 ms | 0.4 ms each |
| home, sound, first | 20 | 0 | 0.2 ms each |

Loose bodies awake: belts 16, city 24, packing 8, grid 8, pool 4. Who wants one more puts the oldest to sleep.

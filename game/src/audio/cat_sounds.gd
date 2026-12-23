class_name CatSounds
extends Node
## Everything the body of the cat sounds like by itself: steps by floor and speed, claws when it runs, the bell, skidding, licking, eating, drinking, digging, scratching and the purr.
## It only reads World.cat. Other modules may set CatSounds.content (0..1, how happy the cat is). Below 0 it is worked out here: rest and warmth and petting make it purr.

static var content := -1.0
static var purring := 0.0                      ## how loud it purrs now, 0..1. The body may tremble with it

## pose: [sound, seconds between two, how uneven, strokes in a row, pause in seconds]
const ACTS := {&"groom": [&"lick", 0.46, 0.15, 7, 1.1], &"eat": [&"crunch", 0.36, 0.2, 6, 0.8], &"drink": [&"lap", 0.27, 0.06, 14, 0.7], &"dig": [&"dig", 0.52, 0.2, 5, 0.9], &"scratch": [&"claw", 0.40, 0.15, 6, 0.6]}
const HARD := ["wood", "tile", "stone", "metal", "glass", "ceramic", "plastic"]

var cat: Node3D
var _purr := 0
var _mood := 0.0
var _petted := 0.0
var _wait := 0.0
var _left := 0
var _skid := 0.0
var _bell := 0.0
var _tell := 0.0


func _init(of: Node3D) -> void:
	name = "CatSounds"
	cat = of
	if cat.has_signal(&"stepped"): cat.connect(&"stepped", _step)
	if cat.has_signal(&"landed"): cat.connect(&"landed", func(speed: float, _height: float) -> void: _ring(clampf(speed * 0.25, 0.3, 1.5)))
	Bus.cat_did.connect(func(verb: StringName, _what: Node) -> void:
		if verb == &"jump" and randf() < 0.16: Sfx.play(&"meow_trill", _head(), 0.0, randf_range(0.95, 1.1)))
	Bus.human_reacted.connect(func(kind: StringName, _about: Node) -> void:
		if kind == &"pet": _petted = 9.0)


func _head() -> Vector3:
	return cat.global_position + Vector3.UP * 0.2 - cat.global_basis.z * 0.2


func _step(beat: int, strength: float) -> void:
	var side := 0.04 if beat % 2 == 0 else -0.04
	var at := cat.global_position + cat.global_basis.x * side + cat.global_basis.z * (0.12 if beat < 2 else -0.12) + Vector3.UP * 0.01
	var on := String(cat.floor_surf)
	var db := 12.0 * log(clampf(strength, 0.01, 1.3) / 0.14) / 2.302585
	Sfx.play(StringName("step_" + on), at, db)
	var v := absf(cat.speed)
	if v > 2.0 and on in HARD: Sfx.play(StringName("tick_" + on), at, clampf((v - 3.0) * 1.8 - 5.0, -9.0, 1.0))
	if not cat.sneaking: _ring(strength * (1.4 if beat % 2 == 0 else 0.7))


## The bell on the collar. force: 0.15 a walking step .. 1.5 a hard landing. A sneaking cat holds it still.
func _ring(force: float) -> void:
	if _bell > 0.0 or force < 0.05 or randf() > 0.35 + force: return
	_bell = randf_range(0.07, 0.16)
	Sfx.play(&"bell", _head() - Vector3.UP * 0.06, 14.0 * log(clampf(force, 0.05, 1.6) / 0.3) / 2.302585)


func _process(dt: float) -> void:
	if not is_instance_valid(cat): return
	_bell -= dt
	_skid -= dt
	var pose: StringName = cat.pose
	if float(cat.skid) > 0.35 and absf(cat.speed) + absf(cat.side) > 1.2 and _skid <= 0.0 and pose in [&"skid", &"run", &"trot"]:
		_skid = randf_range(0.26, 0.4)
		var on := String(cat.floor_surf)
		Sfx.play(&"skid_wood" if on == "wood" else (&"skid_tile" if on in HARD else &"skid_soft"), cat.global_position, clampf((absf(cat.speed) - 3.0) * 2.0, -8.0, 4.0))
	_act(pose, dt)
	_feel(pose, dt)


func _act(pose: StringName, dt: float) -> void:
	if not ACTS.has(pose) or float(cat.pose_time) < 0.35:
		_left = 0
		_wait = 0.0
		return
	_wait -= dt
	if _wait > 0.0: return
	var a: Array = ACTS[pose]
	if _left <= 0: _left = maxi(int(a[3] * randf_range(0.6, 1.4)), 1)
	var n: StringName = a[0]
	if n == &"claw":
		var what: Variant = cat.get("acts").get("what") if cat.get("acts") else null
		n = StringName("claw_" + String(World.surface(what, &"fabric")))
	elif n == &"crunch" and is_instance_valid(cat.get("holding")): n = &"chew"
	Sfx.play(n, _head() - Vector3.UP * (0.12 if pose != &"groom" else 0.0))
	_left -= 1
	_wait = a[1] * randf_range(1.0 - a[2], 1.0 + a[2])
	if _left <= 0:
		_wait += a[4] * randf_range(0.6, 1.5)
		if pose == &"drink" or pose == &"eat": Sfx.play(&"gulp", _head())


## The purr swells slowly and stops when something else gets important.
func _feel(pose: StringName, dt: float) -> void:
	_petted -= dt
	var want := content
	if want < 0.0:
		want = 0.0
		if pose in [&"loaf", &"lie", &"sleep", &"sit"] and float(cat.pose_time) > 5.0:
			want = 0.0 if pose == &"sit" else 0.35
			if cat.has_method(&"is_warm") and cat.is_warm(): want += 0.3
		if pose == &"knead": want = 0.7
		if _petted > 0.0: want = 1.0
		if cat.is_busy() and not pose in [&"sleep", &"loaf", &"knead"] and _petted <= 0.0: want = 0.0
	_mood = move_toward(_mood, want, dt * (0.14 if want > _mood else 0.45))
	purring = _mood
	if _mood > 0.03 and _purr == 0: _purr = Sfx.loop(&"purr", cat)
	elif _mood <= 0.02 and _purr != 0:
		Sfx.stop(_purr, 0.6)
		_purr = 0
	if _purr == 0: return
	Sfx.tune(_purr, lerpf(-15.0, 5.0, pow(_mood, 0.7)), lerpf(0.95, 1.07, _mood))
	_tell -= dt
	if _mood > 0.3 and _tell <= 0.0:
		_tell = 4.0
		Bus.cute.emit(&"purr", cat.global_position, _mood)

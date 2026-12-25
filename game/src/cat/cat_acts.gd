class_name CatActs
extends RefCounted
## What the cat does without going anywhere: rest, groom, stalk, and the things at an Interact (eat, drink, scratch, dig ...).
##
## A verb runs like this: the cat walks to what.spot (Transform3D in the world), turns, then what.begin(cat) is called,
## then what.tick(cat, delta) in every physics tick until it returns false, then what.end(cat). All of them may be missing.
## The pose is what.pose, or it follows from the verb. A push on the stick ends the action. While it runs the cat stays on the spot, also when the spot moves (a lap).

const SLEEP_HOLD := 0.5          ## seconds of holding the rest key until the cat sleeps
const SLOW := 0.7                ## metres per second. A faster cat brakes first and comes back to the spot
const REACH := 2.3               ## longest pounce
const CYCLE: Array[StringName] = [&"sit", &"loaf", &"lie"]
const RISE := {&"sit": 0.08, &"groom": 0.1, &"loaf": 0.18, &"lie": 0.24, &"sleep": 0.42}         ## seconds to get up
const POSES := {&"eat": &"eat", &"drink": &"drink", &"scratch": &"scratch", &"dig": &"dig", &"litter": &"dig", &"groom": &"groom", &"sit": &"sit", &"loaf": &"loaf",
	&"lie": &"lie", &"sleep": &"sleep", &"nap": &"sleep", &"watch": &"sit", &"beg": &"sit", &"push": &"push", &"swat": &"swat"}

enum { NONE, WALK, SETTLE, DO }

var cat: Cat
var rest: StringName = &""
var verb: StringName = &""
var what: Node
var prey: Variant = null         ## Vector3 or null: the point that a stalking cat looks at
var _prey_body: Node
var _stage := NONE
var _time := 0.0
var _rise := 0.0
var _key := -1.0                 ## seconds that the rest key is down, -1 = up
var _slept := false
var _stalk := 0.0
var _spot0 := Transform3D.IDENTITY
var _idle := 0.0                 ## seconds without any key or view movement


func _init(of: Cat) -> void:
	cat = of


func tick(dt: float) -> void:
	_rise = maxf(_rise - dt, 0.0)
	_rest_alone(dt)
	_rest_tick(dt)
	_stalk_tick(dt)
	if verb != &"": _verb_tick(dt)


func is_busy() -> bool:
	return verb != &""


func is_still() -> bool:
	return rest != &"" or _rise > 0.0 or _stage >= SETTLE


## The cat sits exactly on the spot of a thing, so walls do not push it away.
func is_placed() -> bool:
	return _stage >= SETTLE


func is_leading() -> bool:
	return _stage == WALK


func pose() -> StringName:
	if _stage >= SETTLE:
		if is_instance_valid(what) and "pose" in what and what.get("pose") != &"": return what.get("pose")
		return POSES.get(verb, &"stand")
	if rest != &"" and absf(cat.speed) < 0.4: return rest
	return &""


## Ends everything at once, for example because the cat jumps.
func stop() -> void:                             # what.end() follows only after what.begin(). what.cancel() tells a thing that it was called off before
	rest = &""
	_rise = 0.0
	_key = -1.0
	cat.stalking = false
	cat.wiggle = 0.0
	if verb == &"": return
	var w := what
	var was_doing := _stage == DO
	verb = &""
	what = null
	_stage = NONE
	if not is_instance_valid(w): return
	var last := &"end" if was_doing else &"cancel"
	if w.has_method(last): w.call(last, cat)


## A paw is needed. Sitting it is free, from every other way to rest the cat gets up first.
func free_paw() -> void:
	if rest == &"" or rest == &"sit" and cat.roof > 0.37: return
	rest = &""


## Somebody has pressed a key or moved the view.
func stir() -> void:
	_idle = 0.0


# --- rest and groom ---

## Nobody touches the keys: after a while the cat sits down by itself, later it makes itself comfortable.
func _rest_alone(dt: float) -> void:
	_idle += dt
	if cat.mode != Cat.Mode.GROUND or verb != &"" or cat.stalking or cat.wish != Vector3.ZERO or cat.gesture != &"" or cat.at_edge or not cat.is_on_floor():
		_idle = 0.0
		return
	if rest == &"" and _idle > 11.0: rest = &"sit"
	elif rest == &"sit" and _idle > 45.0: rest = &"loaf"

func rest_key(down: bool) -> void:
	if down:
		if cat.mode != Cat.Mode.GROUND: return
		_key = 0.0
		_slept = false
	else:
		if _key >= 0.0 and not _slept: _next_rest()
		_key = -1.0


func _next_rest() -> void:
	if verb != &"": stop()
	cat.stalking = false
	var i := CYCLE.find(rest)
	rest = CYCLE[(i + 1) % CYCLE.size()]
	Bus.cat_did.emit(rest, cat.floor_body)


func groom() -> void:
	if cat.mode != Cat.Mode.GROUND or verb != &"": return
	cat.stalking = false
	if rest == &"groom":
		rest = &"sit"
		return
	rest = &"groom"
	Bus.cat_did.emit(&"groom", null)


func _rest_tick(dt: float) -> void:
	if _key >= 0.0:
		_key += dt
		if _key >= SLEEP_HOLD and not _slept and cat.mode == Cat.Mode.GROUND:
			_slept = true
			if verb != &"": stop()
			rest = &"sleep"
			Bus.cat_did.emit(&"sleep", cat.floor_body)
	if rest == &"": return
	if cat.mode != Cat.Mode.GROUND: rest = &""
	elif cat.wish.length() > 0.3:
		_rise = RISE.get(rest, 0.1)
		rest = &""


# --- stalk and pounce ---

## The key was used in the air. It has to come up before the cat stalks.
func key_is_used() -> void:
	if not cat.stalking: _stalk = maxf(_stalk, 0.001)


func _stalk_tick(dt: float) -> void:
	var held := cat.listening() and Input.is_action_pressed(&"stalk")
	if not cat.stalking:
		if held and _stalk == 0.0 and cat.mode == Cat.Mode.GROUND and verb == &"" and cat.recover < 0.3:
			if rest != &"":
				_rise = 0.1
				rest = &""
			cat.stalking = true
			_stalk = 0.001
		if not held: _stalk = 0.0
		return
	_stalk += dt
	_aim()
	cat.wiggle = smoothstep(0.15, 1.1, _stalk)
	if cat.mode != Cat.Mode.GROUND or cat.sneaking:
		cat.stalking = false                       # the sneak key calls it off
		cat.wiggle = 0.0
	elif not held or Input.is_action_just_pressed(&"paw"): _pounce()


func _aim() -> void:
	var look := cat.view_dir()
	var eye := cat.view_from()
	var flat := Vector3(look.x, 0.0, look.z).normalized()
	var start := eye + look * maxf((cat.global_position - eye).dot(flat) / maxf(look.dot(flat), 0.2) + 0.12, 0.0)
	var h := cat.ray(start, start + look * 4.0, World.SOLID | World.L_PROPS | World.L_HUMAN)
	_prey_body = null
	if h.is_empty():
		prey = start + look * 2.0
		prey.y = cat.global_position.y
		return
	prey = h.position
	if h.collider is RigidBody3D or (h.collider as CollisionObject3D).collision_layer & (World.L_PROPS | World.L_HUMAN) != 0: _prey_body = h.collider


func stalk_face() -> Vector3:
	if not prey is Vector3: return cat.ahead()
	var d: Vector3 = prey - cat.global_position
	d.y = 0.0
	return d if d.length() > 0.12 else cat.ahead()


func _pounce() -> void:
	var d := stalk_face()
	var most := lerpf(1.2, REACH, cat.wiggle)
	var far := clampf(d.length(), 0.3, most)
	var p := cat.global_position + d.normalized() * far
	if prey is Vector3 and d.length() <= most: p.y = maxf((prey as Vector3).y, p.y - 0.6)
	cat.stalking = false
	cat.wiggle = 0.0
	if cat.leap.pounce(p, _prey_body): return
	p = cat.global_position + d.normalized() * maxf(far - 0.24, 0.3)             # a wall, or something at its foot: the cat lands right before it
	if not cat.leap.pounce(p, _prey_body): cat.leap.hop()


# --- things to do ---

func begin(v: StringName, w: Node) -> bool:
	if cat.mode != Cat.Mode.GROUND: return false
	stop()
	verb = v
	what = w
	_time = 0.0
	_stage = WALK if w != null and "spot" in w else SETTLE
	_spot0 = cat.global_transform
	return true


func _spot() -> Transform3D:
	return what.get("spot") if is_instance_valid(what) and "spot" in what else _spot0


## The way to the spot, as if the player held the stick.
func led_wish() -> Vector3:
	var d := _spot().origin - cat.global_position
	d.y = 0.0
	return d.normalized() * clampf(d.length() * 3.5, 0.2, 0.8)


func _verb_tick(dt: float) -> void:
	_time += dt
	if what != null and not is_instance_valid(what) or cat.wish.length() > 0.4 and _time > 0.3:
		stop()
		return
	if cat.mode != Cat.Mode.GROUND: return                 # on its way up to the spot
	var s := _spot()
	match _stage:
		WALK:
			var d := s.origin - cat.global_position
			var flat := Vector2(d.x, d.z).length()
			if (absf(d.y) > 0.09 or is_walled(s.origin)) and flat < 1.6:
				var place := cat.finder.on_top(cat.global_position, s.origin, null, d.normalized(), true, verb == &"nap")
				if place: cat.leap.go(place)
				else: stop()
			elif flat < 0.03 and cat.ground_move.vel.length() < SLOW or (flat < 0.3 and cat.ground_move.blocked > 0.1): _settle()
			elif _time > 1.2 and flat < 0.12: _settle()            # it circles round the spot and would give up in the end
			elif _time > 3.0: stop()
		SETTLE:
			var u := clampf(_time / 0.22, 0.0, 1.0)
			_place(_spot0.interpolate_with(s.orthonormalized(), smoothstep(0.0, 1.0, u)))
			if u < 1.0: return
			_stage = DO
			_time = 0.3
			if is_instance_valid(what) and what.has_method(&"begin"): what.call(&"begin", cat)
			Bus.cat_did.emit(verb, what)
		DO:
			_place(s)
			if is_instance_valid(what) and what.has_method(&"tick"):
				if not what.call(&"tick", cat, dt): stop()
			elif _time > 3.5: stop()


## Is there a wall on the way, as around a box? Then the cat jumps, although the floor behind it is not higher.
func is_walled(p: Vector3) -> bool:
	var up := Vector3.UP * 0.10
	return not cat.ray(cat.global_position + up, p + up).is_empty()


func _settle() -> void:
	_stage = SETTLE
	_time = 0.0
	_spot0 = cat.global_transform


func _place(t: Transform3D) -> void:
	cat.yaw = t.basis.get_euler().y
	cat.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), t.origin)
	cat.ground_move.halt()

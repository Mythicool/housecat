extends Node3D
## The cat in the column: it falls up, the stick swims to where the player looks, the paw swats what flies by, the jump key is a stroke, or a seat when a great button or coin is near.
## Who holds on is left alone: claws in anything that can be climbed, teeth in something, flat on the floor with the key "sneak", or under a roof.
##   blow(now, pull, dt)      hang(dt)      fall()      after(dt)      stop()

const Way := preload("res://src/under/storm/way.gd")
const Flock := preload("res://src/under/storm/flock.gd")

const IN := 4.6                  ## metres from the axis in which it is lifted
const OUT := 6.8                 ## and from here on it falls again
const SPEED := 6.2               ## of a swimming cat
const LIFT := 2.9
const ARM := 15.0                ## metres from which the wind fetches a cat that does nothing: who only looks is never left behind
const HOLDS := 0.45              ## seconds until the paws let go
const STROKE := 4.6
const SEAT := 1.9                ## metres to a seat
const SOFT := 0.85               ## light bones while it rains: everything else is faster than the cat
const RIDES: Array[StringName] = [&"button", &"coin", &"book"]
const SWATS := ["Fly swat", "Two flies", "Three flies", "Four flies", "Lord of the flies"]

var flown := 0.0                 ## seconds in the air in this storm
var clung := 0.0                 ## seconds in the column with all claws out
var swats := 0
var rides := 0
var cost_usec := 0

var _flock: Flock
var _seat := Seat.new()
var _seat_prop: Prop
var _held := 0.0
var _lost := 0.0
var _cool := 0.0
var _row := 0
var _row_left := 0.0
var _rode := 0.0
var _bones := -1.0
var _said := {}
var _on := false
var _stick := Vector2.ZERO
var _claws := 0.0


class Seat extends Node3D:
	var of: Node
	func steer(_cat: Cat, stick: Vector2, _dt: float) -> void: of.set(&"_stick", stick)
	func get_off(cat: Cat) -> Vector3: return of.call(&"_leaves_seat", cat)
	func ride_words() -> String: return "Swim on"


func setup(flock: Flock) -> void:
	name = "CatAir"
	_flock = flock
	_seat.name = "Seat"
	_seat.of = self
	add_child(_seat)
	var paw := World.cat.get_node_or_null(^"Paw")
	if paw: Signal(paw, &"swatted").connect(_swatted)


func start() -> void:
	flown = 0.0
	clung = 0.0
	swats = 0
	rides = 0
	_said.clear()
	_held = 0.0
	_row = 0
	_on = true


func floats() -> bool:
	var cat := World.cat as Cat
	return cat.mode == Cat.Mode.FLOAT and cat.floating.how.get("who", &"") == &"storm"


func rides_now() -> bool:
	var cat := World.cat as Cat
	return cat.mode == Cat.Mode.RIDE and cat.stunt.on == _seat


# --- wind ---

func blow(now: float, pull: float, dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	_cool -= dt
	_row_left -= dt
	var at := cat.global_position
	var axis := Way.lean(now, at.y)
	var off := Vector3(at.x - axis.x, 0.0, at.z - axis.z)
	var r := off.length()
	if _seat_prop or rides_now(): _ride(cat, dt)
	elif floats(): _swim(cat, now, pull, off, r, dt)
	else:
		match cat.mode:
			Cat.Mode.GROUND: _stand(cat, r, pull, dt)
			Cat.Mode.FALL, Cat.Mode.LEAP: if r < IN + 0.6 and pull > 0.4 and _cool <= 0.0 and not cat.bite.on and _is_open(cat): _lift(cat, cat.velocity)
			Cat.Mode.FLOP:
				var l := cat.stunt.limp
				var much := smoothstep(OUT, IN, r) * pull
				if much > 0.05 and at.y < Way.top(at.x) - 0.5 and _is_open(cat):
					l.sleeping = false
					l.lies = 0.0
					l.apply_central_force((Vector3.UP * (26.0 - l.linear_velocity.y * 4.0) - off * 1.2 + Way.speed(now)) * l.mass * much)
	cost_usec = Time.get_ticks_usec() - t0


## Nothing between the cat and the sky that would keep the wind away.
static func _is_open(cat: Cat) -> bool:
	return cat.ray(cat.global_position + Vector3.UP * 0.30, cat.global_position + Vector3.UP * 3.4).is_empty()


func _stand(cat: Cat, r: float, pull: float, dt: float) -> void:
	if r > IN or pull < 0.5 or cat.bite.on or cat.acts.is_busy() and cat.locked or not _is_open(cat):
		_held = maxf(_held - dt * 2.0, 0.0)
		return
	if cat.sneaking:          # flat on the floor, all claws out
		clung += dt
		_held = 0.0
		_claws -= dt
		if _claws <= 0.0:
			_claws = randf_range(0.25, 0.5)
			Sfx.play(&"claw_fabric", cat.global_position, -4.0, randf_range(0.9, 1.2))
			if cat.camera: cat.camera.kick(0.04)
		return
	_held += dt
	if _held > HOLDS: _lift(cat, cat.ground_move.vel + Vector3.UP * 2.0)


func _lift(cat: Cat, v: Vector3) -> void:
	if not cat.float_on({"who": &"storm", "kind": &"free", "speed": SPEED, "rise": SPEED, "grip": 1.7, "on_key": _key, "on_end": _ended}): return
	cat.floating.v = v.limit_length(7.0) + Vector3.UP * 0.6
	_lost = 0.0
	_held = 0.0
	cat.set_meta(&"taste", Vector2(0.55, 0.05))
	cat.look(&"storm", {"pupil": 1.0, "puff": 0.55})
	if not _said.has("up"):
		_said["up"] = true
		Sfx.play(&"whoosh_flip", cat.global_position, 5.0, 0.7)
		Bus.trick.emit(&"under_up", "Falling up", 30, cat.global_position)


func _swim(cat: Cat, now: float, pull: float, off: Vector3, r: float, dt: float) -> void:
	var fl := cat.floating
	flown += dt
	var in_it := smoothstep(OUT, IN - 1.0, r)
	var swims := cat.stick.length() > 0.2
	_lost = _lost + dt if in_it < 0.03 and (swims or r > ARM) else 0.0
	if _lost > 0.35:
		_cool = 0.3
		cat.float_off(fl.v)
		return
	var w := Vector3.UP * LIFT * pull + Way.speed(now) + off.cross(Vector3.DOWN) / maxf(r, 0.6) * 0.8 - off / maxf(r, 0.5) * clampf(r - 2.4, 0.0, 2.4) * 0.7
	if not swims and r > IN and r < ARM: fl.v += (Way.speed(now) - off / r * 5.0 - Vector3(fl.v.x, 0.0, fl.v.z)) * 2.6 * dt
	fl.v += (w - fl.v * (0.35 if swims else 1.0)) * in_it * (0.75 if swims else 2.8) * dt
	_roof(cat, dt)
	if cat.global_position.y > 21.0 and not _said.has("sky"):
		_said["sky"] = true
		Bus.trick.emit(&"under_sky", "On the ceiling", 30, cat.global_position)


## It comes softly under the boards and dips below a beam.
func _roof(cat: Cat, _dt: float) -> void:
	var fl := cat.floating
	var y := cat.global_position.y + 0.42
	var top := minf(Way.top(cat.global_position.x), Way.top(cat.global_position.x + fl.v.x * 0.25))
	if y > top - 1.0: fl.v.y = minf(fl.v.y, (top - y) * 3.0)


# --- keys ---

func _key(key: StringName) -> bool:
	if key != &"jump": return false
	var cat := World.cat as Cat
	if _cool > 0.0: return true
	_cool = 0.55
	var p := _seat_near(cat)
	if p and _sit(cat, p): return true
	cat.floating.v += cat.view_dir() * STROKE
	Sfx.play(&"whoosh_flip", cat.global_position, 0.0, 1.2)
	return true


func _seat_near(cat: Cat) -> Prop:
	var best: Prop = null
	var least := SEAT
	for f in _flock.list:
		if not is_instance_valid(f.p) or not f.p.kind in RIDES or not f.p.has_meta(&"giant") or f.p.carried: continue
		var d := f.p.center() - cat.global_position
		var far := d.length() - f.p.look.box.get_longest_axis_size() * 0.35 - (0.5 if d.normalized().dot(cat.view_dir()) > 0.7 else 0.0)
		if far < least:
			least = far
			best = f.p
	return best


func _sit(cat: Cat, p: Prop) -> bool:
	var v := cat.floating.v
	_place_seat(p, cat.yaw)
	_seat.reset_physics_interpolation()
	if not cat.ride(_seat, Transform3D.IDENTITY, &"loaf"): return false
	_seat_prop = p
	_flock.ridden = p
	_flock.steer = v * 0.4
	_rode = 0.0
	rides += 1
	cat.add_collision_exception_with(p)
	p.add_collision_exception_with(cat)
	p.touch(&"cat")
	cat.set_meta(&"taste", Vector2(0.7, 0.10))
	Sfx.impact(&"skin", p.surf, 3.0, p.global_position, 0.6)
	return true


func _place_seat(p: Prop, yaw: float) -> void:
	var up := p.global_basis.y.normalized()
	var flat := up.y > 0.0
	if not flat: up = -up
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, yaw)
	_seat.global_transform = Transform3D(b.orthonormalized(), p.center() + up * p.look.box.size.y * 0.5)


func _ride(cat: Cat, dt: float) -> void:
	# A claim can take the button away even during the rain. The seat itself
	# survives, so the cat must leave it before we steer somebody else's prop.
	if not rides_now() or not is_instance_valid(_seat_prop) or _seat_prop.is_broken or _seat_prop.carried or not _flock.has(_seat_prop):
		if rides_now(): cat.get_off()
		_drop_seat()
		return
	_rode += dt
	flown += dt
	var to := cat.view_dir() * _stick.y + cat.view_dir().cross(Vector3.UP).normalized() * _stick.x
	_flock.steer = _flock.steer.lerp(to * 5.6, 1.0 - exp(-2.2 * dt))
	var yaw := cat.yaw
	if Vector2(_flock.steer.x, _flock.steer.z).length() > 0.5: yaw = rotate_toward(yaw, atan2(-_flock.steer.x, -_flock.steer.z), 2.4 * dt)
	_place_seat(_seat_prop, yaw)
	if _rode > 2.0 and not _said.has("ride"):
		_said["ride"] = true
		Bus.trick.emit(&"under_carpet", "Flying %s" % String(_seat_prop.kind), 50, cat.global_position)


func _leaves_seat(cat: Cat) -> Vector3:
	var v := _seat_prop.linear_velocity if is_instance_valid(_seat_prop) else Vector3.ZERO
	_cool = 0.3
	_drop_seat()
	cat.look(&"storm", {"pupil": 1.0, "puff": 0.55})
	return v


func _drop_seat() -> void:
	var p := _seat_prop
	_seat_prop = null
	_flock.ridden = null
	var cat := World.cat as Cat
	if is_instance_valid(p):
		get_tree().create_timer(0.4, false).timeout.connect(func() -> void: if is_instance_valid(p) and is_instance_valid(cat) and p != _seat_prop:
			cat.remove_collision_exception_with(p)
			p.remove_collision_exception_with(cat))
	if not floats(): cat.remove_meta(&"taste")


## Whatever has ended the flight.
func _ended() -> void:
	var cat := World.cat as Cat
	cat.remove_meta(&"taste")
	cat.look(&"storm", {})


func _swatted(what: Node, at: Vector3) -> void:
	if not _on or not _flock.has(what) or not (floats() or rides_now() or (World.cat as Cat).mode == Cat.Mode.FALL): return
	_row = _row + 1 if _row_left > 0.0 else 1
	_row_left = 5.0
	swats += 1
	var n := mini(_row, SWATS.size())
	Bus.trick.emit(&"under_swat", SWATS[n - 1], 10 * n, at)


# --- the end ---

func hang(dt: float) -> void:
	var cat := World.cat as Cat
	if floats():
		cat.floating.how.speed = 0.35
		cat.floating.v *= exp(-4.5 * dt)
	elif _seat_prop or rides_now(): _ride(cat, dt)
	elif cat.mode == Cat.Mode.FLOP and not cat.stunt.limp.on_floor and cat.global_position.y > 3.0: cat.stunt.limp.linear_velocity *= exp(-6.0 * dt)


func fall() -> void:
	var cat := World.cat as Cat
	if _bones < 0.0 and cat.global_position.y > 2.0:
		_bones = cat.light_bones
		cat.light_bones = maxf(_bones, SOFT)
	if floats():
		cat.float_off(Vector3.DOWN * 0.2)
		cat.look(&"storm", {"pupil": 1.0, "puff": 0.7})
	if clung > 1.5 and flown < 0.1: Bus.trick.emit(&"under_clung", "Not this cat", 50, cat.global_position)


## While it rains.
func after(dt: float) -> void:
	var cat := World.cat as Cat
	if _seat_prop or rides_now():
		_ride(cat, dt)
		if _seat_prop:
			var p := _seat_prop
			var up := p.global_basis.y
			if up.y < 0.0: up = -up
			p.angular_velocity = up.cross(Vector3.UP) * 5.0
			var goes := _flock.steer * Vector3(0.45, 0.0, 0.45)
			p.linear_velocity = Vector3(goes.x, maxf(p.linear_velocity.y, -5.5), goes.z)
			if p.linear_velocity.y > -0.25 and not cat.ray(p.center(), p.center() + Vector3.DOWN * 0.7).is_empty(): cat.stunt.takes_jump()
	if cat.mode == Cat.Mode.GROUND: _land(cat)


func _land(cat: Cat) -> void:
	_on = false
	if _bones >= 0.0: cat.light_bones = _bones
	_bones = -1.0
	cat.look(&"storm", {})


func stop() -> void:
	var cat := World.cat as Cat
	if rides_now(): cat.get_off()
	if _seat_prop: _drop_seat()
	if floats(): cat.float_off()
	_land(cat)

extends Node3D
## One sock too many. It flies up like everything else, but it is wider than the slot: the howl becomes a squeal, everything sinks, plop. It comes back as the last of all things, and it knows where the cat is.

const Way := preload("res://src/under/storm/way.gd")
const Giant := preload("res://src/under/giant.gd")

const TIMES := 6.5
const LIES := Vector3(41.2, 0.53, 9.3)
const FLIES := 2.3               ## seconds from the floor to the slot
const BACK := 6.2                ## seconds after the rain has begun
const HIGH := 7.0                ## metres above the cat, there it looks for it

enum { FLOOR, GOES, STUCK, INSIDE, FALLS, DOWN }

var state := FLOOR
var thing: Prop
var hits := 0

var _home := Transform3D.IDENTITY
var _from := Transform3D.IDENTITY
var _fell := 0.0


func build(under: Node3D) -> void:
	name = "Sock"
	var o := {"color": Color(0.30, 0.42, 0.52), "dust": 0.25, "kg": 0.5}
	await Giant.prepare(under, &"sock", TIMES, {"color": o.color, "dust": 0.25})
	var h := (World.cat as Cat).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(LIES + Vector3.UP * 6.0, LIES + Vector3.DOWN, World.SOLID))
	_home = Transform3D(Basis(Vector3.UP, 0.7), LIES if h.is_empty() else Vector3(h.position) + Vector3.UP * 0.02)
	thing = Giant.loose(self, &"sock", TIMES, _home, o)


func is_there() -> bool: return is_instance_valid(thing) and not thing.is_broken


## now: second of the storm.
func tick(now: float, own_sound := true) -> void:
	if not is_there(): return
	match state:
		FLOOR: if now > Way.SNAG.x - FLIES and now < Way.SNAG.y and thing.claim(&"storm"):
			state = GOES
			_from = thing.global_transform
			thing.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			thing.freeze = true
			thing.collision_layer = 0
			thing.collision_mask = 0
		GOES, STUCK, INSIDE: _up(now, own_sound)


func _up(now: float, own_sound: bool) -> void:
	var hole := Way.at(now) + Vector3.DOWN * 0.55
	var u := clampf((now - Way.SNAG.x + FLIES) / FLIES, 0.0, 1.0)
	var hangs := Basis(Vector3.UP, now * 0.6) * Basis(Vector3.RIGHT, PI * 0.5)          # by its toe
	if u < 1.0:
		var p := _from.origin.lerp(hole, u * u * (3.0 - 2.0 * u)) + Vector3(sin(now * 5.0), 0.0, cos(now * 4.0)) * 0.8 * sin(u * PI)
		thing.global_transform = Transform3D(_from.basis.orthonormalized().slerp(hangs, u) * Basis(Vector3.BACK, sin(now * 7.0) * 0.5 * (1.0 - u)), p)
	elif now < Way.SNAG.y - 0.12:
		if state == GOES:
			state = STUCK
			Sfx.play(&"cork_plop", hole, 14.0, 0.45)
		var shakes := Vector3(sin(now * 71.0), sin(now * 57.0) * 0.6, cos(now * 63.0)) * 0.05
		thing.global_transform = Transform3D(hangs * Basis(Vector3.BACK, sin(now * 47.0) * 0.12), hole + shakes)
	elif now < Way.SNAG.y + 0.15: thing.global_transform = Transform3D(hangs, hole + Vector3.UP * (now - Way.SNAG.y + 0.12) * 9.0)
	elif state != INSIDE:
		state = INSIDE
		thing.visible = false
		if own_sound: Sfx.play(&"cork_plop", hole, 24.0, 0.32)


## gone: seconds since the rain has begun.
func rain(gone: float, dt: float) -> void:
	if not is_there(): return
	var cat := World.cat as Cat
	if state in [GOES, STUCK, INSIDE] and gone > BACK:
		state = FALLS
		_fell = 0.0
		var p := cat.global_position + Vector3.UP * HIGH
		var roof := cat.ray(cat.global_position + Vector3.UP * 0.4, p)
		if not roof.is_empty(): p = Way.at(Way.LONG) + Vector3.DOWN * 1.5          # it is in a hole: then it falls where it came out
		p.y = minf(p.y, 20.0)
		thing.visible = true
		thing.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw + 0.5) * Basis(Vector3.RIGHT, 0.4), p)
		thing.reset_physics_interpolation()
		thing.unclaim(&"storm")
		thing.freeze = false
		thing.gravity_scale = 0.35
		thing.start_again()
		thing.linear_velocity = Vector3.DOWN
		Sfx.play(&"cork_plop", p, 12.0, 0.5)
	elif state == FALLS:
		_fell += dt
		var to := cat.global_position - thing.global_position
		if to.y < -0.5: thing.linear_velocity += Vector3(to.x, 0.0, to.z).limit_length(1.5) * 6.0 * dt - Vector3(thing.linear_velocity.x, 0.0, thing.linear_velocity.z) * 2.0 * dt
		if Vector2(to.x, to.z).length() < 0.75 and absf(to.y) < 0.55:
			state = DOWN
			hits += 1
			Sfx.play(&"land_fabric", cat.global_position, 8.0, 0.7)
			Bus.trick.emit(&"under_sock", "The other sock", 30, cat.global_position)
			if cat.mode == Cat.Mode.GROUND and not cat.is_busy(): cat.flop()
		elif _fell > 6.0 or thing.sleeping: state = DOWN


func again() -> void:
	if state != FLOOR: home()


func home() -> void:
	state = FLOOR
	if not is_there(): return
	if thing.claimed_by == &"storm": thing.unclaim(&"storm")
	elif thing.carried: return
	thing.visible = true
	thing.freeze = false
	thing.gravity_scale = 0.4
	thing.global_transform = _home
	thing.linear_velocity = Vector3.ZERO
	thing.angular_velocity = Vector3.ZERO
	thing.reset_physics_interpolation()
	thing.start_again()
	thing.sleeping = true

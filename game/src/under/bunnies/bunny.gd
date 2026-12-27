extends Node3D
## One dust bunny: where it is, how it is pressed and stretched, what its tufts do. It decides nothing, that is herd.gd. It is dust, no animal: nothing hurts it, it only falls apart and gathers again.
##   hop(to, high, seconds)      roll(v)      fly(v)      sit_on(seat, long)      burst()      gather(at)      hear(place, how_loud)

signal burst_at(at: Vector3, big: float)
signal came_down(b: Node3D, hard: float)

enum { SIT, HOP, ROLL, FLY, SEAT, DUST }

const Ground := preload("res://src/under/shell_floor.gd")
const CROUCH := 0.085            ## seconds before the paws it does not have leave the floor
const FALL := 6.5                ## metres per second², it is light
const GATHERS := 1.5             ## seconds until all of it is there again
const PROUD := 1.24              ## so much larger is one that was washed

var num := 0
var share := 0.0                 ## its number 0..1, the shader takes everything that makes it different from it
var brave := 0.5                 ## 1 = the first that comes
var small := 0.05                ## radius without the hairs that stand off, metres
var state := SIT
var since := 0.0                 ## seconds in this state
var wait := 0.0                  ## until it thinks again
var yaw := 0.0
var v := Vector3.ZERO
var ear_turn := 0.0
var ear_back := 0.0              ## 0 up, 1 flat on the back
var tremble := 0.0
var proud := 0.0
var shut := 0.0                  ## its two gaps are closed
var whole := 1.0
var offended := 0.0              ## seconds in which it shows its back
var home := false                ## it sits in the slipper
var goal := Vector3.ZERO         ## where it will be when this hop is over
var seat: Callable               ## () -> Transform3D: the place on the cat
var seat_no := -1
var gathers_in := 0.0
var owed := 0.0                  ## seconds that it has not lived yet, because it was calm
var is_new := true               ## something about it has changed for this picture
var snug := 1.0                  ## 1, or less for one that has made itself small to fit on a cat
var snug_goal := 1.0
var press := 0.0                 ## + = pressed flat. Sitting on somebody it makes itself wide

var _sq := 0.0
var _sq_v := 0.0
var _from := Vector3.ZERO
var _high := 0.1
var _long := 0.3
var _spin := Quaternion.IDENTITY
var _up := Vector3.UP
var _ear_goal := 0.0
var _ear_hold := 0.0
var _ear_alone := 0.0
var _nod := 0.0
var _ray := PhysicsRayQueryParameters3D.new()


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ray.collision_mask = World.SOLID
	add_to_group(&"under_blow")
	set_meta(&"sneezed_at", 1e12)          # it is no machine: nobody gets points for starting it from afar


func radius() -> float: return small * (1.0 + (PROUD - 1.0) * proud) * snug


## Its middle.
func middle() -> Vector3: return global_position + Vector3.UP * radius() * 0.8


## It only sits there. Then half of the pictures are enough, see herd.gd.
func is_calm() -> bool: return state == SIT and absf(_sq_v) < 0.4 and _nod <= 0.0 and whole >= 1.0


func is_free() -> bool: return state == SIT


func is_there() -> bool: return state != DUST


# --- what it does ---

func _begin(s: int) -> void:
	state = s
	since = 0.0


func hop(to: Vector3, high: float, long: float) -> void:
	_from = global_position
	goal = to
	_high = high
	_long = long
	_begin(HOP)
	since = -CROUCH
	var d := to - _from
	if Vector2(d.x, d.z).length() > 0.03 and offended <= 0.0: yaw_to(atan2(-d.x, -d.z))


var _yaw_goal := 0.0
func yaw_to(a: float) -> void: _yaw_goal = a


func face(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.02: _yaw_goal = atan2(-d.x, -d.z) + (PI if offended > 0.0 else 0.0)


## It wanted to hop and was too late.
func roll(with: Vector3) -> void:
	v = Vector3(with.x, 0.0, with.z)
	_begin(ROLL)


func fly(with: Vector3) -> void:
	home = false
	v = with
	seat = Callable()
	seat_no = -1
	press = 0.0
	_begin(FLY)


func sit_on(place: Callable, long := 0.42) -> void:
	seat = place
	hop(global_position, 0.20, long)


## Pff.
func burst() -> void:
	if state == DUST: return
	burst_at.emit(middle(), radius() / 0.06)
	seat = Callable()
	seat_no = -1
	home = false
	press = 0.0
	proud = 0.0
	_begin(DUST)
	gathers_in = 10.0


## The dust comes together here.
func gather(at: Vector3) -> void:
	global_position = at
	_spin = Quaternion.IDENTITY
	_up = Vector3.UP
	_yaw_goal = randf() * TAU
	yaw = _yaw_goal
	_begin(SIT)
	whole = 0.0
	wait = GATHERS + randf()


func blown(from: Vector3, way: Vector3, power: float) -> void:
	if state == DUST: return
	if power > 0.22: burst()
	else: roll((global_position - from).normalized() + way * 2.0)


func hear(at: Vector3, loud: float) -> void:
	if state == DUST: return
	var d := at - global_position
	_ear_goal = clampf(angle_difference(yaw, atan2(-d.x, -d.z)), -1.4, 1.4)
	_ear_hold = 1.2 + randf()
	if loud > 0.35: _sq_v -= 3.0 * loud


func start_up() -> void: _sq_v += 5.0


func nibble() -> void: _nod = 0.55


# --- each picture ---

func tick(dt: float) -> void:
	since += dt
	wait -= dt
	offended = maxf(offended - dt, 0.0)
	snug = lerpf(snug, snug_goal if seat.is_valid() else 1.0, 1.0 - exp(-6.0 * dt))
	whole = move_toward(whole, 0.0 if state == DUST else 1.0, dt * (5.0 if state == DUST else 1.0 / GATHERS))
	match state:
		HOP: _hop()
		ROLL: _roll(dt)
		FLY: _fly(dt)
		SEAT: _sit_there(dt)
		DUST: gathers_in -= dt
	if state != SEAT: _up = _up.lerp(Vector3.UP, minf(dt * 8.0, 1.0)).normalized()          # slerp of two that are nearly the same complains
	if state in [SIT, HOP, SEAT]:
		yaw = lerp_angle(yaw, _yaw_goal, 1.0 - exp(-11.0 * dt))
		_spin = _spin.slerp(Quaternion.IDENTITY, minf(dt * 9.0, 1.0))
	_sq_v += (-300.0 * (_sq + press * 0.24) - 17.0 * _sq_v) * dt
	_sq = clampf(_sq + _sq_v * dt, -0.48, 0.45)
	_tufts(dt)


func _hop() -> void:
	if since < 0.0:
		_sq_v -= 1.9
		if seat.is_valid(): _from = global_position
		return
	var u := since / _long
	if seat.is_valid(): goal = (seat.call() as Transform3D).origin
	if u >= 1.0:
		global_position = goal
		_sq_v = -4.6 * clampf(_high * 5.0 + 0.25, 0.4, 1.3)
		_begin(SEAT if seat.is_valid() else SIT)
		came_down.emit(self, _high)
		return
	if since < 0.05: _sq_v += 1.3
	global_position = _from.lerp(goal, u) + Vector3.UP * _high * 4.0 * u * (1.0 - u)


func _roll(dt: float) -> void:
	var fast := v.length()
	v *= exp(-1.5 * dt)
	var to := global_position + v * dt
	var f := floor_at(to)
	if fast < 0.22 or f.is_empty() or _is_wall(to):
		_begin(SIT)
		wait = 0.5
		_sq_v += 4.0
		return
	to.y = move_toward(global_position.y, f.y, 2.0 * dt)
	if global_position.y - float(f.y) > 0.10:
		fly(v)
		return
	global_position = to
	_turn_over(v, fast * dt)


func _turn_over(way: Vector3, metres: float) -> void:
	var axis := Vector3.UP.cross(way)
	if axis.length() > 0.001: _spin = (Quaternion(axis.normalized(), metres / (radius() * 0.9)) * _spin).normalized()


func _fly(dt: float) -> void:
	v.y -= FALL * dt
	v *= exp(-0.55 * dt)
	var to := global_position + v * dt
	_turn_over(Vector3(v.x, 0, v.z), v.length() * dt * 0.7)
	var up := Vector3.UP * 0.04
	_ray.from = global_position + up
	_ray.to = to + (Vector3.DOWN * 0.01 if v.y < 0.0 else up)
	var h := get_world_3d().direct_space_state.intersect_ray(_ray)
	if h.is_empty():
		global_position = to
		if to.y < -1.0 or since > 8.0: burst()
		return
	if (h.normal as Vector3).y > 0.5 and v.y <= 0.0:
		global_position = h.position
		_sq_v = -4.0
		came_down.emit(self, 0.3)
		roll(v * 0.7)
	else: v = v.bounce(h.normal) * 0.4


func _sit_there(dt: float) -> void:
	if not seat.is_valid(): return
	var t: Transform3D = seat.call()
	global_position = t.origin
	_up = _up.lerp(t.basis.y.normalized(), minf(dt * 9.0, 1.0)).normalized()


func _tufts(dt: float) -> void:
	_ear_hold -= dt
	if _ear_hold <= 0.0:
		_ear_hold = randf_range(0.7, 3.5)
		_ear_goal = randf_range(-0.7, 0.7) if randf() < 0.6 else 0.0
		_ear_alone = randf() if randf() < 0.3 else 0.0
	ear_turn = lerpf(ear_turn, _ear_goal, 1.0 - exp(-14.0 * dt))
	var back := 0.0
	if state in [ROLL, FLY] or state == HOP and since > 0.0: back = clampf(0.45 + 0.5 * since / 0.3, 0.0, 1.0)
	elif state == SEAT: back = 0.35
	elif tremble > 0.3: back = 0.8
	ear_back = lerpf(ear_back, back, 1.0 - exp(-16.0 * dt))
	_nod = maxf(_nod - dt, 0.0)


# --- the world below it ---

## {} when there is nothing to sit on. y: with the dust that lies on the floor.
func floor_at(p: Vector3, up := 0.32, down := 0.75) -> Dictionary:
	_ray.from = p + Vector3.UP * up
	_ray.to = p + Vector3.DOWN * down
	var h := get_world_3d().direct_space_state.intersect_ray(_ray)
	if h.is_empty() or (h.normal as Vector3).y < 0.6 or h.collider is AnimatableBody3D: return {}
	var y: float = h.position.y
	if absf(y - 0.5) < 0.02:
		var q := Vector2(p.x, p.z)
		y += minf(Ground.depth(q, Ground.trodden(q)), 0.06) * 0.6
	return {"y": y, "body": h.collider}


func _is_wall(p: Vector3) -> bool:
	_ray.from = global_position + Vector3.UP * 0.05
	_ray.to = p + (p - global_position).normalized() * radius() + Vector3.UP * 0.05
	return not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


## Can it hop there? Returns the place on the floor, or null.
func way_to(p: Vector3, climb := 0.26) -> Variant:
	var f := floor_at(p)
	if f.is_empty() or float(f.y) - global_position.y > climb: return null
	var out := Vector3(p.x, f.y, p.z)
	_ray.from = global_position + Vector3.UP * (0.06 + maxf(float(f.y) - global_position.y, 0.0))
	_ray.to = out + (out - global_position).normalized() * radius() * 0.8 + Vector3.UP * 0.06
	return out if get_world_3d().direct_space_state.intersect_ray(_ray).is_empty() else null


# --- for the picture ---

func place() -> Transform3D:
	var tall := 1.0 + _sq
	if state == SIT and _nod > 0.0: tall -= 0.07 * absf(sin(_nod * 22.0))
	var wide := 1.0 / sqrt(maxf(tall, 0.3)) if press <= 0.0 else minf(1.0 / sqrt(maxf(tall, 0.3)), 1.12)
	var r := radius()
	var stand := Basis(Quaternion(Vector3.UP, _up)) * Basis(Vector3.UP, yaw)
	if _nod > 0.0: stand *= Basis(Vector3.RIGHT, -0.22 * minf(_nod * 6.0, 1.0))
	var b := Basis(_spin) * stand
	var c := Vector3.UP * r * 0.8
	return Transform3D(b.scaled_local(Vector3(wide, tall, wide) * r), global_position + c - Basis(_spin) * c)


func custom() -> Color: return Color(share, ear_turn, ear_back, smoothstep(0.0, 1.0, whole))


func colour() -> Color: return Color(tremble, proud, shut, _ear_alone * (1.0 if _ear_hold > 0.5 else 0.0))

class_name CatMotionPaws
extends RefCounted
## Where the four paws are. A paw that stands is fixed to the floor, or to the moving thing below it, until it steps. That is why nothing slides.
## While the cat travels, the step cycle says when a paw lifts. When it stands or turns, a paw steps as soon as it is too far from its place.
## Paws that a pose takes off the floor (HELD) follow the pose.

enum { DOWN, STEP, HELD }

const P := preload("res://src/cat/cat_motion_poses.gd")
const UP_TO := 0.13              ## a paw finds floors from this much above the cat ..
const DOWN_TO := 0.17            ## .. to this much below

var cat: Cat
var rig: CatMotionRig
var gait: CatMotionGait
var state := PackedInt32Array([DOWN, DOWN, DOWN, DOWN])
var at := PackedVector3Array()           ## the sole, world
var up := PackedVector3Array()           ## normal of the floor below it, world
var way := PackedVector3Array()          ## where the toes point, world
var u := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])               ## how much of a step is done
var held := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])            ## 1 = carries the cat, for the trunk
var load_ := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])           ## how much weight is on it
var slides := false                      ## the paws slide on purpose now (tests do not count that)
var exact := false                       ## the pose wants its paws exactly on their places (sitting)
var hurry := 0.0                         ## the next steps by time take only so many seconds. 0 = a calm step
var calm := 0.0                          ## the next steps by time take at least so many seconds
var idle_shift := Vector3.ZERO           ## a standing cat puts one paw a little elsewhere now and then: x, z in metres, y = number of the paw

# what the legs need, in the space of the cat
var place := PackedVector3Array()        ## the joint above the toes
var foot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var toe := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var flex := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])            ## bends heel or wrist: end of the stance, and the fold in the air
var grip := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])            ## 1 = the toes hold the floor
var slant := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])           ## HELD: the sole is turned up by this angle (1.57 = flat against a wall ahead), set in every picture

var _tip := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])            ## slant, smooth
var _foot_from: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _from_air := PackedByteArray([0, 0, 0, 0])
var _from := PackedVector3Array()
var _goal := PackedVector3Array()
var _goal_up := PackedVector3Array()
var _way_from := PackedVector3Array()
var _way_to := PackedVector3Array()
var _goal_on: Array[Node3D] = [null, null, null, null]
var _on: Array[Node3D] = [null, null, null, null]
var _mark := PackedVector3Array()
var _time := PackedFloat32Array([0.15, 0.15, 0.15, 0.15])
var _high := PackedFloat32Array([0.03, 0.03, 0.03, 0.03])
var _look := PackedInt32Array([0, 0, 0, 0])
var _f := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])              ## place of each paw in its own cycle, 0 = it comes down
var _span := PackedFloat32Array([0.34, 0.34, 0.34, 0.34])       ## part of the cycle that the step takes
var _starts := true
var _fine := PackedByteArray([0, 0, 0, 0])
var _nudge := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _homes := PackedVector3Array()
var _yaws := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _x := Transform3D.IDENTITY
var _inv := Transform3D.IDENTITY
var _v := Vector3.ZERO                   ## speed of the cat in its own space
var _gain := 0.0                         ## how fast it gets faster, along the body
var _turn := 0.0
var _turn_left := 9.0


func _init(of: Cat, r: CatMotionRig, g: CatMotionGait) -> void:
	cat = of
	rig = r
	gait = g
	for l: PackedVector3Array in [at, up, way, place, _from, _goal, _goal_up, _way_from, _way_to, _mark, _homes]: l.resize(4)
	up.fill(Vector3.UP)
	_goal_up.fill(Vector3.UP)


## All paws at once on their places, after a jump of the cat through space.
func put_down(x: Transform3D, goal: PackedVector3Array) -> void:
	_x = x
	_inv = x.affine_inverse()
	for i in 4:
		_homes[i] = goal[P.PAW + i]
		_yaws[i] = goal[P.LAY + i].y
		_find_floor(i, x * Vector3(_homes[i].x, 0.0, _homes[i].z))
		_way_to[i] = x.basis * _heading(_yaws[i])
		_put(i)


## x: the cat as it is drawn. goal: the pose that is wanted. now: what is shown. free: 1 for each paw that the pose takes off the floor.
func tick(dt: float, x: Transform3D, goal: PackedVector3Array, now: PackedVector3Array, free: PackedByteArray, gain: float) -> void:
	_x = x
	_inv = x.affine_inverse()
	_v = Vector3(cat.side, 0.0, -cat.speed)
	_gain = gain
	_turn = cat.turn
	_turn_left = 1.0
	if cat.wish.length_squared() > 0.01: _turn_left = absf(wrapf(atan2(-cat.wish.x, -cat.wish.z) - cat.yaw, -PI, PI)) + 0.05
	slides = false
	for i in 4:
		_homes[i] = goal[P.PAW + i]
		_yaws[i] = goal[P.LAY + i].y
		if free[i]:
			if state[i] != HELD:
				state[i] = HELD
				u[i] = 0.0
			continue
		if state[i] == HELD: _let_go(i)
		if state[i] == DOWN: _stand(i, dt)
	if gait.moving: _travel(dt)
	else: _settle(dt)
	for i in 4: _result(i, now, dt)


## A paw that followed the pose belongs to the floor again. It stays where it is when it already touches it.
func _let_go(i: int) -> void:
	var p := _x * (rig.paw[i] - foot[i] * Vector3(0.0, CatMotionRig.SOLE, 0.0))
	_find_floor(i, p)
	if _goal[i].distance_to(p) < 0.012 and (foot[i] * Vector3.UP).y > 0.9:
		_way_to[i] = _x.basis * (foot[i] * Vector3.FORWARD)
		_put(i)
	else: _lift(i, p, true)


## The leg could not hold this paw in the last picture, even with the heel up.
func _too_far(i: int) -> bool:
	return rig.miss_by[i] > 0.012


func ups() -> int:
	return int(state[0] == STEP) + int(state[1] == STEP) + int(state[2] == STEP) + int(state[3] == STEP)


## Fixes a paw to a place in the world, for example to an edge that it has caught.
func plant(i: int, p: Vector3, normal: Vector3, toes: Vector3) -> void:
	_goal[i] = p
	_goal_up[i] = normal
	_way_to[i] = toes
	_goal_on[i] = null
	_put(i)


# --- standing ---

func _stand(i: int, dt: float) -> void:
	if _on[i] != null:
		if is_instance_valid(_on[i]) and _on[i].is_inside_tree(): at[i] = _on[i].get_global_transform_interpolated() * _mark[i]
		else: _on[i] = null
	if cat.skid > 0.02 and cat.mode == Cat.Mode.GROUND:
		at[i] += _x.basis * _v * (cat.skid * dt)
		slides = true


# --- steps by the cycle ---

## A paw lifts when its time in the cycle has come, or when it is as far behind as it gets in a full stride. It lands when its next time to stand begins.
func _travel(dt: float) -> void:
	var swing := 1.0 - gait.duty
	var part := dt / gait.cycle
	var most_behind := gait.duty * gait.stride * 0.5 * 1.08 + 0.012
	var back := -_v.normalized()
	for i in 4:
		var f := fposmod(gait.phase - gait.land[i], 1.0)
		var was := _f[i]
		_f[i] = f
		if state[i] == HELD: continue
		if state[i] == DOWN:
			var s := _inv * at[i]
			var off := Vector3(s.x - _homes[i].x, 0.0, s.z - _homes[i].z)
			var behind := off.dot(back)
			var due := f >= gait.duty and (was < gait.duty or _starts and f < 1.0 - swing * 0.4)
			if not due and behind < most_behind and (off - back * behind).length() < 0.055 and not _too_far(i): continue
			_lift(i, at[i], false)
			_span[i] = clampf(1.0 - f, swing * 0.72, swing * 1.3)
		u[i] = minf(u[i] + part / _span[i], 1.0)
		if u[i] < 0.78 or _look[i] == 0: _aim(i, (1.0 - u[i]) * _span[i] * gait.cycle, gait.duty * gait.cycle * 0.5)
		if u[i] >= 0.999: _put(i)
	_starts = false


# --- steps by time ---

func _settle(dt: float) -> void:
	_starts = true
	var quick := absf(_turn) > 2.0
	var time := clampf(0.19 - absf(_turn) * 0.011, 0.085, 0.19)
	if hurry > 0.0: time = minf(time, hurry)
	time = maxf(time, calm)
	for i in 4:
		if state[i] != STEP: continue
		u[i] += dt / minf(_time[i], maxf(time, 0.05)) if quick else dt / _time[i]
		if u[i] < 0.75 or _look[i] == 0: _aim(i, (1.0 - u[i]) * _time[i], time * 0.7 if quick else 0.0)
		if u[i] >= 1.0: _put(i)
	for i in 4:                                              # out of reach: it cannot wait for its turn
		if state[i] == DOWN and _too_far(i): _step(i, minf(time, 0.12), 0.0)
	if ups() >= (2 if quick or exact or hurry > 0.0 else 1): return
	var worst := 1.0
	var who := -1
	var room := 0.012 if exact else 0.034
	for i in 4:
		if state[i] != DOWN or state[i ^ 2] == STEP: continue
		var s := _inv * at[i]
		var d := Vector2(s.x - _homes[i].x, s.z - _homes[i].z)
		if int(idle_shift.y) == i: d -= Vector2(idle_shift.x, idle_shift.z)
		var h := _inv.basis * way[i]
		var e := d.length() / room + absf(angle_difference(atan2(-h.x, -h.z), _yaws[i])) / 0.7
		if e > worst:
			worst = e
			who = i
	if who >= 0: _step(who, time, time * 0.7 if quick else 0.0)


func _step(i: int, time: float, half: float) -> void:
	_lift(i, at[i], false)
	_time[i] = time
	_high[i] = clampf(0.012 + 0.16 * (at[i] - _x * _homes[i]).length(), 0.012, 0.035)
	_aim(i, time, half)


# --- one step ---

func _lift(i: int, from: Vector3, from_air: bool) -> void:
	state[i] = STEP
	u[i] = 0.0
	_from[i] = from
	_way_from[i] = way[i] if not from_air else _x.basis * _heading(_yaws[i])
	_from_air[i] = 1 if from_air else 0
	_foot_from[i] = foot[i]
	_on[i] = null
	_look[i] = 0
	_fine[i] = 0
	_nudge[i] = Vector3.ZERO
	_time[i] = 0.16
	_span[i] = 1.0 - gait.duty
	if from_air:
		var h := (_inv * from).y
		_time[i] = clampf(0.05 + absf(h) * 0.7, 0.05, 0.16) if cat.recover > 0.0 or hurry > 0.0 else 0.18
		_high[i] = 0.004
	else:
		var front := i & 1 == 1
		_high[i] = lerpf(lerpf(0.026 if front else 0.020, 0.040 if front else 0.034, gait.trot), 0.066 if front else 0.052, gait.gallop)
		if gait.sneak > 0.5: _high[i] = 0.034 if front else 0.024


## Where will the place of this paw be when it stands in the middle of its stance? There it has to land. t: seconds until it lands, half: half of the stance.
func _aim(i: int, t: float, half: float) -> void:
	var later := t + half
	var a := clampf(_turn * later, -_turn_left, _turn_left)
	var v := _v
	v.z -= _gain * later * 0.5
	if v.z * _v.z < 0.0: v.z = 0.0
	var go := (v * later).limit_length(0.62).rotated(Vector3.UP, a * 0.5)
	var home := Vector3(_homes[i].x, 0.0, _homes[i].z)
	if int(idle_shift.y) == i and not gait.moving: home += Vector3(idle_shift.x, 0.0, idle_shift.z)
	home = home.rotated(Vector3.UP, a) + go
	_way_to[i] = _x.basis * _heading(_yaws[i] + a)
	_look[i] += 1
	if _look[i] % 2 == 1 or u[i] > 0.6: _find_floor(i, _x * home)
	else:
		var p := _x * home
		var n := _goal_up[i]
		var deep := (_goal[i] - p).dot(_x.basis.y)
		_goal[i] = p + _x.basis.y * deep
		_goal_up[i] = n


## Looks for the floor below a place. At an edge the paw comes nearer to the body until there is something to stand on.
func _find_floor(i: int, p: Vector3) -> void:
	var n := _x.basis.y
	var mid := _x.origin + (_x.basis.z * 0.05 if i & 1 == 0 else -_x.basis.z * 0.05)
	for k in 4:
		var q := p.lerp(mid, 0.28 * k) + _nudge[i]
		var h := _feel(q + n * UP_TO, q - n * DOWN_TO)
		if h.is_empty() or (h.normal as Vector3).dot(n) < 0.4: continue
		_goal[i] = h.position
		_goal_up[i] = h.normal
		if u[i] > 0.45 and not _fine[i]:
			_fine[i] = 1
			_nudge[i] = _off_the_edge(q, h.position, n)
			if _nudge[i] != Vector3.ZERO:
				h = _feel(q + _nudge[i] + n * UP_TO, q + _nudge[i] - n * DOWN_TO)
				if not h.is_empty(): _goal[i] = h.position
		var b: Object = h.collider if not h.is_empty() else null
		_goal_on[i] = b if b is AnimatableBody3D or b is RigidBody3D else null
		return
	_goal[i] = p
	_goal_up[i] = n
	_goal_on[i] = null


## A paw does not stand half in the air. Returns how far it has to move away from an edge.
func _off_the_edge(p: Vector3, floor_at: Vector3, n: Vector3) -> Vector3:
	var d := -_x.basis.z
	for s: float in [1.0, -1.0]:
		var q := p + d * (0.026 * s)
		var h := _feel(q + n * UP_TO, q - n * DOWN_TO)
		if h.is_empty() or (floor_at - (h.position as Vector3)).dot(n) > 0.018: return d * (-0.030 * s)
	return Vector3.ZERO


func _feel(a: Vector3, b: Vector3) -> Dictionary:
	if cat.mode == Cat.Mode.CLIMB: return cat.climb.feel(a, b)
	return cat.ray(a, b, World.SOLID | World.L_PROPS)


func _put(i: int) -> void:
	state[i] = DOWN
	u[i] = 0.0
	at[i] = _goal[i]
	up[i] = _goal_up[i]
	way[i] = _way_to[i]
	load_[i] = 0.0
	_on[i] = _goal_on[i]
	if _on[i]: _mark[i] = _on[i].get_global_transform_interpolated().affine_inverse() * at[i]


static func _heading(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


# --- what the legs need ---

func _result(i: int, now: PackedVector3Array, dt: float) -> void:
	var front := i & 1 == 1
	if state[i] == HELD:
		var yaw := now[P.LAY + i].y
		_tip[i] = lerpf(_tip[i], slant[i], 1.0 - exp(-20.0 * dt))
		foot[i] = foot[i].slerp(Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, _tip[i]), 1.0 - exp(-26.0 * dt))
		place[i] = now[P.PAW + i] + foot[i] * Vector3(0.0, CatMotionRig.SOLE, 0.0)
		at[i] = _x * now[P.PAW + i]
		if cat.skid > 0.0: slides = true
		held[i] = 0.0
		grip[i] = 0.0
		load_[i] = move_toward(load_[i], 0.0, dt * 8.0)
		flex[i] = move_toward(flex[i], 0.0, dt * 9.0)
		toe[i] = move_toward(toe[i], -0.3 * now[P.BEND].z, dt * 9.0)
		return
	var s: Vector3
	var n: Vector3
	var d: Vector3
	var fold := 0.0
	var off := 0.0                                        # 1 = the toes are free of the floor
	if state[i] == DOWN:
		s = _inv * at[i]
		n = _inv.basis * up[i]
		d = _inv.basis * way[i]
		held[i] = move_toward(held[i], 1.0, dt * 16.0)
		load_[i] = move_toward(load_[i], 1.0, dt * 14.0)
	else:
		var t := u[i]
		var e := t * t * (3.0 - 2.0 * t)
		var a := _inv * _from[i]
		var b := _inv * _goal[i]
		s = a.lerp(b, e)
		var rise := b.y - a.y
		s.y = a.y + rise * (smoothstep(0.0, 0.42, t) if rise > 0.0 else smoothstep(0.45, 1.0, t))
		var arc := sin(PI * pow(t, 0.82))
		s.y += arc * (_high[i] + absf(rise) * 0.35)
		n = (_inv.basis * _goal_up[i]) if t > 0.5 else Vector3.UP
		d = _inv.basis * (_way_from[i].lerp(_way_to[i], e))
		fold = sin(PI * clampf(t * 1.22, 0.0, 1.0)) * clampf(_high[i] / 0.03, 0.4, 1.35)
		off = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.84, 1.0, t))
		held[i] = 0.0
		load_[i] = move_toward(load_[i], 0.0, dt * 14.0)
	var q := Quaternion(Vector3.UP, atan2(-d.x, -d.z))
	if n.y < 0.999: q = Quaternion(Vector3.UP, n.normalized()) * q
	# behind the body the heel comes up first while the toes stay, ahead of the body the paw reaches
	var r := rig.root[i]
	var back := atan2(s.z - r.z, maxf(r.y - s.y, 0.03))
	var roll: float
	if front: roll = -clampf((back - 0.10) * 1.75, 0.0, 1.25) + clampf((-back - 0.32) * 0.5, 0.0, 0.25)
	else: roll = -clampf((back - 0.06) * 1.05, 0.0, 0.78) + clampf((-back - 0.25) * 0.4, 0.0, 0.2)
	grip[i] = 1.0 if state[i] == DOWN else 1.0 - smoothstep(0.0, 0.35, u[i])
	flex[i] = roll - fold * (1.25 if front else 0.42)
	toe[i] = off * ((flex[i] * 0.72 if front else -0.75 * fold + roll * 0.8) + 0.30 * smoothstep(0.6, 0.9, u[i]))
	_tip[i] = 0.0
	if state[i] == STEP and _from_air[i]: q = _foot_from[i].slerp(q, smoothstep(0.0, 0.8, u[i]))
	foot[i] = q
	place[i] = s + q * Vector3(0.0, CatMotionRig.SOLE, 0.0)
	now[P.PAW + i] = s

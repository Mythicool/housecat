class_name CatMotionFlop
extends RefCounted
## How a cat without bones looks: a warm sack of flour in fur. The trunk lies where the body of CatFlop is. Paws, head and tail are points on strings:
## they have weight, stay behind, slap down on what is below them, and hang over edges. Sixty steps a second, smooth in between.

const P := preload("res://src/cat/cat_motion_poses.gd")
const HEAD := 4                  ## number of the head. 0..3 are the paws, from 5 on the tail
const TAIL := 5
const COUNT := TAIL + CatMotionTail.COUNT
const LONGEST := [0.205, 0.225, 0.205, 0.225]    ## from the hip or the shoulder blade to the joint above the toes
const SOFT := [Vector3(-0.045, -0.125, 0.085), Vector3(-0.040, -0.130, -0.095), Vector3(0.045, -0.125, 0.085), Vector3(0.040, -0.130, -0.095)]       ## where a paw floats when nothing pulls

const SPLAY := [Vector3(-0.075, -0.125, 0.105), Vector3(-0.062, -0.150, -0.070), Vector3(0.082, -0.120, 0.090), Vector3(0.056, -0.150, -0.095)]      ## the same when it lies

const HIND := Vector2(-0.115, -0.040)      ## how far a paw goes ahead (-) and back (+) from its joint. More, and the skin between leg and belly becomes a sail
const FRONT := Vector2(-0.100, 0.0)
var cat: Cat
var rig: CatMotionRig
var paws: CatMotionPaws
var sag_front := 0.0             ## 0..1: nothing is below the chest, it hangs down
var sag_back := 0.0
var _p := PackedVector3Array()   ## world
var _old := PackedVector3Array() ## one step before, for the speed
var _was := PackedVector3Array() ## what was shown one tick ago
var _tick := -1
var _stare := 0.0
var _beat := 0.0                 ## seconds until the tail beats again
var _cheek := 0.0                ## 0..1: the head lies on something
var _roll := 0.0
var _flat := 0.0                 ## 0..1: it lies on something
var _t := 0.0
var _long := 1.0 / 60.0          ## seconds of the step before. In slow motion a step is shorter
var _down := Vector3.DOWN        ## gravity in the space of the trunk, soft


func _init(of: Cat, r: CatMotionRig, p: CatMotionPaws) -> void:
	cat = of
	rig = r
	paws = p
	for l: PackedVector3Array in [_p, _old, _was]: l.resize(COUNT)


## The space of the cat when its trunk is that of the limp body.
static func space_of(body: Transform3D) -> Transform3D:
	return body.orthonormalized() * Transform3D(Basis.IDENTITY, -CatFlop.CORE)


## The bones go now. x: the body as it was drawn last, v: its speed.
func begin(x: Transform3D, tail: CatMotionTail, v: Vector3) -> void:
	for i in 4: _p[i] = x * rig.paw[i]
	_p[HEAD] = x * rig.head_at
	var at := x * rig.tail_at
	for i in CatMotionTail.COUNT:
		at += tail._dir[i] * CatMotionTail.LONG
		_p[TAIL + i] = at
	for i in COUNT:
		_was[i] = _p[i]
		_old[i] = _p[i] - v * cat.get_physics_process_delta_time()
	_long = cat.get_physics_process_delta_time()
	_tick = Engine.get_physics_frames()
	sag_front = 0.0
	sag_back = 0.0
	_cheek = 0.0
	_t = 0.0


## Gives the tail back, as it lies now.
func end(tail: CatMotionTail) -> void:
	var from := _x_tail
	for i in CatMotionTail.COUNT:
		var d := _p[TAIL + i] - from
		tail._dir[i] = d.normalized() if d.length() > 0.001 else Vector3.DOWN
		tail._speed[i] = Vector3.ZERO
		from = _p[TAIL + i]
	tail._root = Vector3.INF
var _x_tail := Vector3.ZERO


## goal: a copy of the standing pose.
func shape(goal: PackedVector3Array, free: PackedByteArray, x: Transform3D, dt: float) -> void:
	_t += dt
	var now := Engine.get_physics_frames()
	var steps := mini(now - _tick, 3)
	_tick = now
	for i in steps: _step(space_of(cat.stunt.limp.global_transform), cat.get_physics_process_delta_time())
	free.fill(1)
	_down = _down.lerp(x.basis.inverse() * Vector3.DOWN, 1.0 - exp(-12.0 * dt))
	var f := sag_front * 0.62
	var b := sag_back * 0.55
	# the end of the trunk that has nothing below it hangs down. Else the back is a little round
	goal[P.TURN] = Vector3(-_down.y * b, _down.x * b, 0.0)
	goal[P.LOW] = Vector3(-0.10 + _down.y * (f * 0.35 + b * 0.9), -_down.x * (f * 0.35 + b * 0.9), 0.0)
	goal[P.HIGH] = Vector3(-0.16 + _down.y * f, -_down.x * f, 0.0)
	goal[P.BEND] = Vector3(0.10, 0.02, 0.0)
	# as soon as it lies still it is not hurt but offended: the eyes open and look at the player, the end of the tail beats
	var sulk := smoothstep(0.25, 0.7, cat.stunt.limp.lies)
	goal[P.EARS] = Vector3(-0.35, -0.25, -0.6).lerp(Vector3(-0.15, -0.35, -0.2), sulk)
	goal[P.FACE] = Vector3(0.58, 0.10, 0.62).lerp(Vector3(0.16, 0.03, 0.40), sulk)
	_stare = sulk
	goal[P.LOOK] = Vector3(0.0, 0.0, 1.0)


func _point(i: int) -> Vector3: return _was[i].lerp(_p[i], Engine.get_physics_interpolation_fraction())


## The eyes follow whoever looks at the cat, the head does not move for that. Call it when the face is done.
func stare(body: CatBody, x: Transform3D) -> void:
	if _stare <= 0.0 or cat.camera == null: return
	var d := (rig.head.inverse() * (x.affine_inverse() * cat.get_viewport().get_camera_3d().global_position - rig.head_at)).normalized()
	var to := Vector2(clampf(atan2(d.x, -d.z), -0.40, 0.40), clampf(asin(clampf(d.y, -1.0, 1.0)), -0.28, 0.28))
	body.gaze = body.gaze.lerp(to, _stare)


## After the paws had their say: they are where the strings are.
func place_paws(inv: Transform3D) -> void:
	for i in 4:
		var at := inv * _point(i)
		var d := (at - rig.root[i]).normalized()
		var ahead := (d * 0.8 + Vector3.FORWARD * 0.55).normalized()
		var up := -d * 0.55 + Vector3.FORWARD * 0.8
		if absf(ahead.dot(up.normalized())) > 0.98: up = Vector3.UP
		paws.place[i] = at
		paws.foot[i] = paws.foot[i].slerp(Basis.looking_at(ahead, up).get_rotation_quaternion(), 0.35)
		paws.flex[i] = 0.1
		paws.toe[i] = -0.25
		paws.grip[i] = 0.0


## After the trunk has its place: the head hangs on the neck, the tail on the rump.
func hang(inv: Transform3D, tail: PackedInt32Array) -> void:
	var to := inv * _point(HEAD)
	rig.stretch_neck(to, 1.0)
	var d := (rig.head_at - rig.neck_at).normalized()
	var rest := (rig.chest * REST_NECK).normalized()
	var hangs := (Quaternion(rest, d) if rest.dot(d) > -0.95 else Quaternion.IDENTITY) * rig.chest * Quaternion(Vector3.RIGHT, -0.35)
	rig.head = hangs.slerp(_on_cheek(inv, d), smoothstep(0.0, 1.0, _cheek)) if _cheek > 0.0 else hangs
	var q := rig.hips
	var before := rig.hips * CatMotionTail.REST
	var from := rig.tail_at
	for i in CatMotionTail.COUNT:
		var p := inv * _point(TAIL + i)
		var o := (p - from).normalized() if p.distance_squared_to(from) > 0.000001 else before
		from = p
		var next := Quaternion(before, o) * q if before.dot(o) > -0.999 else q
		rig.turns[tail[i]] = (q.inverse() * next).normalized()
		q = next
		before = o
const REST_NECK := Vector3(0.0, 0.587, -0.810)


## The head of a lying cat rests on its chin, on a cheek, or on its nape, so one always sees the silly face. d: where the neck points.
func _on_cheek(inv: Transform3D, d: Vector3) -> Quaternion:
	var sky := (inv.basis * Vector3.UP).normalized()
	var ahead := d - sky * d.dot(sky)
	if ahead.length() < 0.2: ahead = rig.chest * Vector3.FORWARD
	ahead = (ahead - sky * ahead.dot(sky)).normalized()
	var back := rig.chest * Vector3.UP
	var roll := sky.signed_angle_to((back - ahead * back.dot(ahead)).normalized(), ahead)
	var far := absf(roll)
	var goal := far * 0.3 if far < 0.6 else (lerpf(0.18, 1.25, smoothstep(0.6, 1.1, far)) if far < 2.2 else lerpf(1.25, 2.75, smoothstep(2.2, 2.7, far)))
	_roll = lerp_angle(_roll, goal * signf(roll), 0.25)
	return Basis.looking_at(ahead, sky.rotated(ahead, _roll)).get_rotation_quaternion()


# --- the strings ---

func _step(x: Transform3D, dt: float) -> void:
	_was = _p.duplicate()
	var fall := Vector3.DOWN * CatArc.G * cat.stunt.limp.gravity_scale / CatFlop.PULL * dt * dt
	var core := x * CatFlop.CORE
	var carried := cat.stunt.limp.linear_velocity * dt
	_beat -= dt
	if _beat < 0.0: _beat = randf_range(1.1, 2.6)
	var tired := lerpf(1.0, 0.80, clampf(cat.stunt.limp.lies * 1.5, 0.0, 1.0))
	var part := dt * 60.0                                                                # all shares below are for a step of 1/60 s
	var longer := dt / _long
	_long = dt
	for i in COUNT:
		var v := (_p[i] - _old[i]).limit_length(0.3) * longer
		v = carried + (v - carried) * pow((0.955 if i < TAIL else 0.94) * tired, part)              # it swings, but not for long
		_old[i] = _p[i]
		_p[i] += v + fall
	var inv := x.affine_inverse()
	_flat = move_toward(_flat, 1.0 if cat.stunt.limp.on_floor else 0.0, dt * 7.0)
	for i in 4:
		var root := x * rig.root[i]
		var soft := (SOFT[i] as Vector3).lerp(SPLAY[i], _flat)
		_p[i] += x.basis * (rig.root[i] + soft - inv * _p[i]) * (lerpf(34.0, 120.0, _flat) * dt * dt)
		var loose := _p[i]
		_leash(i, root, LONGEST[i], 0.150 if i & 1 == 1 else 0.140)
		_out_of_trunk(i, x, inv, 0.052)
		_in_joint(i, x, inv)
		_old[i] += (_p[i] - loose) * 0.6                 # what a string takes away does not come back as speed
		_meet(i, root if _is_out(root, core) else core, 0.012)
	var neck := x * rig.neck_at
	_p[HEAD] += x.basis * (rig.neck_at + Vector3(0.0, 0.020, -0.085) - inv * _p[HEAD]) * (46.0 * dt * dt)
	var free := _p[HEAD]
	if cat.bite.on: _p[HEAD] = cat.bite.anchor() + (neck - cat.bite.anchor()).normalized() * 0.08          # it holds on with its teeth
	_leash(HEAD, neck, 0.094, 0.070)
	var ahead := inv * _p[HEAD]
	if ahead.z > rig.neck_at.z - 0.020: _p[HEAD] = x * Vector3(ahead.x, ahead.y, rig.neck_at.z - 0.020)
	_old[HEAD] += (_p[HEAD] - free) * 0.75
	var lies := _meet(HEAD, core, 0.044)
	_cheek = move_toward(_cheek, 1.0 if lies and _flat > 0.5 else 0.0, dt * (7.0 if lies else 3.0))
	var root := x * rig.tail_at
	_x_tail = root
	for i in CatMotionTail.COUNT:                            # it points away from the rump, and never lies inside of the belly
		_p[TAIL + i] += x.basis * (rig.tail_at + CatMotionTail.REST * CatMotionTail.LONG * (i + 1) - inv * _p[TAIL + i]) * (34.0 * dt * dt)
		_out_of_trunk(TAIL + i, x, inv, 0.060)
		if tired < 1.0:
			_p[TAIL + i] = _was[TAIL + i].lerp(_p[TAIL + i], 1.0 - pow(0.65, part))
			if _beat < 0.26 and i > 2: _p[TAIL + i] += (Vector3.UP * 0.8 + x.basis.x * 0.5) * (0.0034 * part * (i - 2) * sin(_beat / 0.26 * TAU))
	for k in 2:
		var from := root
		var before := x * (rig.tail_at + Vector3(0.0, 0.0, -CatMotionTail.LONG))
		for i in CatMotionTail.COUNT:
			_leash(TAIL + i, before, 9.0, CatMotionTail.LONG * 1.93)           # it bends, but has no kinks
			_leash(TAIL + i, from, CatMotionTail.LONG, CatMotionTail.LONG)
			before = from
			if k == 1: _meet(TAIL + i, from if i > 0 else core, 0.009)
			from = _p[TAIL + i]
	if tired < 1.0:                                          # what lies still becomes quite still, also when two strings pull against each other
		for i in TAIL: _p[i] = _was[i].lerp(_p[i], 1.0 - pow(1.0 - lerpf(0.12, 1.0, (tired - 0.8) * 5.0), part))
	_feel(x, dt)


func _leash(i: int, from: Vector3, most: float, least: float) -> void:
	var w := _p[i] - from
	var l := w.length()
	if l > most: _p[i] = from + w * (most / l)
	elif l < least: _p[i] = from + (w * (least / l) if l > 0.0001 else Vector3.DOWN * least)


## A limp leg still has joints: a paw does not come up over the back, a front leg does not lie along the belly, and none is on the wrong side. Else the skin tears.
func _in_joint(i: int, x: Transform3D, inv: Transform3D) -> void:
	var side := -1.0 if i < 2 else 1.0
	var a := inv * _p[i] - rig.root[i]
	a.x = clampf(a.x * side, -0.035, 0.085) * side
	a.y = clampf(a.y, -0.16 if _down.y > 0.3 else -0.30, -0.105)                              # on its back the paws stay up in the air, like those of a sleeping cat
	a.z = clampf(a.z, HIND.x, HIND.y) if i & 1 == 1 else clampf(a.z, FRONT.x, FRONT.y)
	_p[i] = x * (rig.root[i] + a)


## Is there nothing between the middle of the body and this joint?
func _is_out(joint: Vector3, core: Vector3) -> bool: return cat.ray(core, joint).is_empty()


## A paw does not lie inside of the belly.
func _out_of_trunk(i: int, x: Transform3D, inv: Transform3D, thick: float) -> void:
	var a := inv * _p[i] - CatFlop.CORE
	if absf(a.z) > 0.17: return
	var r := Vector2(a.x, a.y)
	if r.length() >= thick: return
	r = r.normalized() * thick if r.length() > 0.002 else Vector2(-thick if i < 2 else thick, 0.0)
	_p[i] = x * (Vector3(r.x, r.y, a.z) + CatFlop.CORE)


## It lies on whatever is between it and the body, and does not slide well there.
func _meet(i: int, from: Vector3, thick: float) -> bool:
	var w := _p[i] - from
	var l := w.length()
	if l < 0.001: return false
	var h := cat.ray(from, _p[i] + w * (thick / l), World.SOLID | World.L_PROPS)
	if h.is_empty(): return false
	var n: Vector3 = h.normal
	var deep: float = (h.position + n * thick - _p[i]).dot(n)
	if deep <= 0.0: return deep > -0.012
	_p[i] += n * deep
	var v := _p[i] - _old[i]
	var flat := v - n * v.dot(n)
	_old[i] = _p[i] - flat * 0.72
	return true


## Is there something below the chest and below the hips?
func _feel(x: Transform3D, dt: float) -> void:
	var lies := cat.stunt.limp.on_floor
	var a := x * Vector3(0.0, 0.185, -0.105)
	var b := x * Vector3(0.0, 0.185, 0.185)
	var front := lies and cat.ray(a, a + Vector3.DOWN * 0.16, World.SOLID | World.L_PROPS).is_empty()
	var back := lies and cat.ray(b, b + Vector3.DOWN * 0.16, World.SOLID | World.L_PROPS).is_empty()
	sag_front = move_toward(sag_front, 1.0 if front else 0.0, dt * 6.0)
	sag_back = move_toward(sag_back, 1.0 if back else 0.0, dt * 6.0)

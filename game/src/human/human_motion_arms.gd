class_name HumanMotionArms
extends RefCounted
## What the two arms do. Each arm has one job at a time: it hangs and swings with the pose, it reaches for a point in the world, it plays a small play, or the hand rests on the thigh.
## Every job gives the arm as one turn, the elbow and the wrist. When the job changes, what is left of the old arm fades away in the space of the chest. So nothing jumps,
## and after that time the hand is exactly where the job wants it.
## An arm that cannot get to its point asks the trunk for help: want() says how far Robin has to bend, squat, turn and lean.

const P := preload("res://src/human/human_motion_poses.gd")
enum { HANG, REACH, PLAY, LAP }

## roll, flex and dev of the wrist in degrees: where the palm looks
const PALMS := {&"side": Vector3(8.0, 0.0, 0.0), &"down": Vector3(74.0, -4.0, 0.0), &"up": Vector3(-78.0, 0.0, 0.0), &"ahead": Vector3(62.0, -44.0, 0.0)}
const REST := Vector3(-0.020, -0.075, 0.0)       ## the point of the palm that lies on a thigh
const ENOUGH := 0.565            ## from the shoulder to the point: more is a stretched arm
const D := PI / 180.0

var rig: HumanMotionRig
var plays: HumanMotionPlays
var job := PackedInt32Array([HANG, HANG])
var target: Array = [null, null]                 ## Vector3 or Node3D
var tip := PackedByteArray([0, 0])               ## 1 = the tip of the index finger goes to the point, not the closed hand
var palm := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var grip := PackedFloat32Array([-1.0, -1.0])     ## 0 flat .. 1 fist, -1 = as the pose or the play wants it
var sits := false
var thick := 0.0                 ## how much cloth lies on the thighs, metres (the skirt of a bathrobe)

var _q: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]        ## what was shown, in the space of the chest
var _n := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])                    ## elbow, roll, flex
var _dev := PackedFloat32Array([0.0, 0.0])
var _q_speed := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _n_speed := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _soft_q: Array[HumanSpring] = [HumanSpring.new(), HumanSpring.new()]
var _soft_n: Array[HumanSpring] = [HumanSpring.new(), HumanSpring.new()]
var _soft_dev: Array[HumanSpring] = [HumanSpring.new(), HumanSpring.new()]
var _clav: Array[HumanSpring] = [HumanSpring.new(), HumanSpring.new()]
var _rate := PackedFloat32Array([9.0, 9.0])
var _turned := PackedByteArray([0, 0])           ## 1 = the job has just changed, 2 = one picture later
var _goal_q: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _goal_n := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _curl: Array[PackedFloat32Array] = [PackedFloat32Array([0.3, 0.3, 0.3, 0.3, 0.3]), PackedFloat32Array([0.3, 0.3, 0.3, 0.3, 0.3])]
var _need: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO]
var _need_for := PackedVector3Array([Vector3.INF, Vector3.INF])
var _wants := Vector4.ZERO


func _init(r: HumanMotionRig, p: HumanMotionPlays) -> void:
	rig = r
	plays = p
	for i in 2: rig.fingers(i, _curl[i])


## seconds: until the old way of the arm is gone.
func give(i: int, what: int, seconds: float) -> void:
	if job[i] == what and what != REACH: return
	job[i] = what
	_turned[i] = 1
	_rate[i] = 4.74 / maxf(seconds, 0.05)


## How far a point is from the shoulder decides how long a reach takes.
func reach(i: int, to: Variant, palm_to: StringName, by_tip: bool) -> void:
	target[i] = to
	tip[i] = 1 if by_tip else 0
	palm[i] = PALMS.get(palm_to, Vector3.INF)
	_need_for[i] = Vector3.INF
	give(i, REACH, 0.62)


func point(i: int, inv: Transform3D) -> Vector3:
	var t: Variant = target[i]
	if typeof(t) == TYPE_VECTOR3: return inv * (t as Vector3)
	if not is_instance_valid(t) or not (t is Node3D): return rig.grip(i)
	return inv * (t as Node3D).get_global_transform_interpolated().origin


## bend (radians), squat (0 .. 1), turn of the chest, lean to the left: what the arms need now.
func want(inv: Transform3D) -> Vector4:
	var all := Vector4.ZERO
	var n := 0
	for i in 2:
		if job[i] != REACH: continue
		var p := point(i, inv)
		if p.distance_squared_to(_need_for[i]) > 0.0004:
			_need_for[i] = p
			_need[i] = _plan(i, p)
		all = Vector4(maxf(all.x, _need[i].x), maxf(all.y, _need[i].y), all.z + _need[i].z, all.w + _need[i].w)
		n += 1
	if n == 2:
		all.z *= 0.5
		all.w *= 0.5
	return all


## The smallest help of the trunk that brings the shoulder near enough.
func _plan(i: int, p: Vector3) -> Vector4:
	var best := Vector4.ZERO
	var side: float = HumanMotionRig.SIDE[i]
	var low := smoothstep(0.85, 0.20, p.y) if not sits else 0.0
	var to := atan2(-p.x, -p.z) if Vector2(p.x, p.z).length() > 0.12 else 0.0
	var near := ENOUGH + (0.075 if tip[i] == 1 else 0.0)
	var least := INF
	for k in 25:
		var e := k / 24.0
		var a := e * lerpf(1.30, 1.28, low)
		var squat := pow(e, 1.1) * low * 0.92
		var yaw := clampf(to + side * 0.30, -0.95, 0.95) * lerpf(0.30, 0.85, minf(e * 2.0, 1.0)) if absf(to) < 2.2 else 0.0
		var tilt := clampf(-p.x * 1.2, -0.35, 0.35) * e
		var s := HumanMotionPoses.lean_shape(a, yaw, tilt) if sits else HumanMotionPoses.low_shape(a, squat, yaw, tilt)
		var at := rig.hips_at if sits else s[0]
		var far := rig.shoulder_with(i, at, Quaternion.from_euler(s[1]), s[2], s[3]).distance_to(p)
		if far < least - 0.002:
			least = far
			best = Vector4(a, squat, yaw, tilt)
		if far <= near: break
	return best


func can(i: int, p: Vector3, by_tip := false) -> bool:
	var t := tip[i]
	tip[i] = 1 if by_tip else 0
	var w := _plan(i, p)
	tip[i] = t
	var s := HumanMotionPoses.lean_shape(w.x, w.z, w.w) if sits else HumanMotionPoses.low_shape(w.x, w.y, w.z, w.w)
	return rig.shoulder_with(i, rig.hips_at if sits else s[0], Quaternion.from_euler(s[1]), s[2], s[3]).distance_to(p) < 0.65 + (0.075 if by_tip else 0.0)            # the shoulder itself helps with a few centimetres


## Turns both arms. Trunk and legs must be placed before. p: the pose with everything on it.
func tick(dt: float, p: PackedVector3Array, inv: Transform3D) -> void:
	for i in 2:
		var side: float = HumanMotionRig.SIDE[i]
		var to := Vector3.ZERO
		var elbow_to := rig.chest * Vector3(0.45 * side, -0.85, 0.35)
		var wrist := Vector3(p[P.FORE + i].y, p[P.HAND + i].x, p[P.HAND + i].y)
		var offset := HumanMotionRig.GRIP
		var curl := p[P.HAND + i].z
		var lift := Vector3(clampf((maxf(absf(p[P.ARM + i].x), p[P.ARM + i].y) - 0.9) * 0.30, 0.0, 0.42), 0.0, 0.0)
		match job[i]:
			REACH:
				to = point(i, inv)
				if tip[i] == 1: offset = HumanMotionRig.TIP
				wrist = (palm[i] if palm[i].is_finite() else _palm_for(to)) * D
				curl = 0.12 if tip[i] == 0 else 0.75
			PLAY:
				to = plays.at[i]
				elbow_to = rig.chest * plays.elbow[i]
				wrist = plays.wrist[i] * D
				offset = plays.offset[i]
				curl = plays.curl[i]
			LAP:
				to = on_thigh(i)
				elbow_to = Vector3(0.75 * side, -0.4, 0.5)
				wrist = Vector3(64.0, -6.0, 0.0) * D
				offset = REST
				curl = 0.16
		if job[i] != HANG:
			var d := rig.chest.inverse() * (to - rig.chest_at) - Vector3(0.166 * side, 0.146, -0.002)
			var l := d.length()
			d /= maxf(l, 0.01)
			var far := smoothstep(0.42, 0.62, l)
			lift = Vector3(clampf((d.y + 0.15) * 0.42, 0.0, 0.40) * far, clampf(-d.z, 0.0, 1.0) * 0.30 * far, 0.0)
		var c := _clav[i].tick(lift, 11.0, dt)
		rig.set_shoulder(i, c.x, c.y)
		var q: Quaternion
		var bend := 0.0
		if job[i] != HANG:
			rig.reach(i, to, elbow_to, wrist, offset)
			q = rig.chest.inverse() * rig.q
			bend = rig.bend
		else:
			var e := rig.chest.get_euler()
			var plumb := Quaternion.from_euler(Vector3(e.x * 0.25, e.y, e.z * 0.25))
			var a := p[P.ARM + i]
			q = rig.chest.inverse() * rig.chest.slerp(plumb, p[P.FORE + i].z) * Quaternion(Vector3.RIGHT, a.x) * Quaternion(Vector3.BACK, a.y * side) * Quaternion(Vector3.UP, a.z * side)
			bend = p[P.FORE + i].x
		var n := Vector3(bend, wrist.x, wrist.y)
		if _turned[i] == 1:
			_turned[i] = 2
			_soft_q[i].put(HumanSpring.from_turn(_q[i] * q.inverse()), _q_speed[i].limit_length(6.0))
			_soft_n[i].put(_n[i] - n, _n_speed[i].limit_length(6.0))
			_soft_dev[i].put(Vector3(_dev[i] - wrist.z, 0.0, 0.0))
		elif _turned[i] == 2:                    # the new goal moves too, so the rest must not have that speed twice
			_turned[i] = 0
			_soft_q[i].speed -= (HumanSpring.from_turn(q * _goal_q[i].inverse()) / dt).limit_length(12.0)
			_soft_n[i].speed -= ((n - _goal_n[i]) / dt).limit_length(12.0)
		_goal_q[i] = q
		_goal_n[i] = n
		var shown := (HumanSpring.to_turn(_soft_q[i].tick(Vector3.ZERO, _rate[i], dt)) * q).normalized()
		n += _soft_n[i].tick(Vector3.ZERO, _rate[i], dt)
		if n.x < 0.13: n.x = 0.03 + 0.10 * exp((n.x - 0.13) / 0.10)               # an elbow never snaps straight
		var dev := wrist.z + _soft_dev[i].tick(Vector3.ZERO, _rate[i], dt).x
		_q_speed[i] = HumanSpring.from_turn(shown * _q[i].inverse()) / dt
		_n_speed[i] = (n - _n[i]) / dt
		_q[i] = shown
		_n[i] = n
		_dev[i] = dev
		rig.arm(i, rig.chest * shown, n.x, Vector3(n.y, n.z, dev))
		_fingers(i, curl if grip[i] < 0.0 else grip[i], dt)
	rig.bends.x = _n[0].x
	rig.bends.y = _n[1].x


## Where a hand rests on the thigh: nearer to the body when the thighs lead down from a high seat, on the knee when Robin squats.
func on_thigh(i: int) -> Vector3:
	var down := rig.hip[i].y - rig.knee[i].y
	return rig.hip[i].lerp(rig.knee[i], lerpf(0.60, 0.40, smoothstep(0.04, 0.20, down)) + 0.26 * smoothstep(0.02, 0.14, -down)) + Vector3(-0.012 * HumanMotionRig.SIDE[i], 0.078 + thick, 0.0)


## Low things are taken with the palm down, things beside with an upright hand, high ones with the palm turned ahead a little.
func _palm_for(to: Vector3) -> Vector3:
	var high := to.y - rig.shoulder[0].y
	return Vector3(lerpf(66.0, 14.0, smoothstep(-0.75, -0.30, high)) + 34.0 * smoothstep(0.05, 0.35, high), -6.0 - 14.0 * smoothstep(0.1, 0.5, high), 0.0)


func _fingers(i: int, all: float, dt: float) -> void:
	var c := _curl[i]
	var moved := false
	for f in 5:
		var goal := all
		if job[i] == REACH and tip[i] == 1 and grip[i] < 0.0: goal = 0.03 if f == 1 else 0.72
		elif job[i] == PLAY: goal = clampf(all + plays.finger[i][f], 0.0, 1.0)
		if c[f] == goal: continue
		moved = true
		c[f] = goal if absf(goal - c[f]) < 0.004 else lerpf(c[f], goal, 1.0 - exp(-13.0 * dt))
	if moved: rig.fingers(i, c)


## After a jump through space: nothing of the old arms counts.
func forget() -> void:
	for i in 2:
		_turned[i] = 0
		for x: HumanSpring in [_soft_q[i], _soft_n[i], _soft_dev[i]]: x.put(Vector3.ZERO)

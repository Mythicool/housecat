class_name CatMotionTail
extends RefCounted
## The tail: eight pieces with a weight of their own. Every piece is drawn to its place in the pose by a spring that gets softer to the tip.
## The directions live in the world, so the tail stays behind when the body turns, and a wave runs to the tip. It lies on floors and hangs over edges.

const P := preload("res://src/cat/cat_motion_poses.gd")
const COUNT := 8
const LONG := 0.0349             ## metres of one piece
const REST := Vector3(0.0, -0.2290, 0.9734)      ## where the pieces point in the rest pose

var ids := PackedInt32Array()
var tip := 0.0                   ## 0..1: the tip twitches (hunting, annoyed)
var lash := 0.0                  ## 0..1: the whole tail beats to the sides (angry)
var shiver := 0.0                ## 0..1: a raised tail trembles with joy
var _dir := PackedVector3Array()                 ## world
var _speed := PackedVector3Array()
var _parts := PackedVector3Array()               ## how much each piece takes from root, middle and tip of the pose
var _floor := PackedFloat32Array([0.0, 0.0, 0.0])        ## height of the floor below root, middle and tip, seen from the cat
var _turn := 0
var _next := 0.0                 ## seconds until the next line down
var _age := PackedFloat32Array([0.0, 0.0, 0.0])          ## seconds since each of the three places was felt
var _t := 0.0
var _root := Vector3.INF
var _root_v := Vector3.ZERO
var _beat := 0.0


func _init(skel: Skeleton3D) -> void:
	for i in COUNT:
		ids.append(skel.find_bone("tail%d" % (i + 1)))
		var s := i / 7.0
		_parts.append(Vector3(2.0 * (s - 0.5) * (s - 1.0), 4.0 * s * (1.0 - s), 2.0 * s * (s - 0.5)))
		_dir.append(Vector3.BACK)
		_speed.append(Vector3.ZERO)


func reset(x: Transform3D, p: PackedVector3Array) -> void:
	_root = Vector3.INF
	for i in COUNT:
		_dir[i] = x.basis * _wish(i, p[P.TAIL_UP], p[P.TAIL_SIDE])
		_speed[i] = Vector3.ZERO


func _wish(i: int, high: Vector3, wide: Vector3) -> Vector3:
	var a := _parts[i].dot(high)
	var b := _parts[i].dot(wide)
	return Vector3(-sin(b) * cos(a), sin(a), cos(b) * cos(a))


## p: the pose with everything on it. x, inv: the cat as it is drawn, and back.
func tick(dt: float, cat: Cat, rig: CatMotionRig, x: Transform3D, inv: Transform3D, p: PackedVector3Array) -> void:
	_t += dt
	_beat += dt * (7.5 + 5.0 * lash)
	var high := p[P.TAIL_UP]
	var wide := p[P.TAIL_SIDE]
	var free := 1.0 - clampf(absf(wide.z) - 0.9, 0.0, 1.0)          # a tail that is laid around the body stays there
	var calm := 0.10 * free
	wide += Vector3(calm * 0.6 * sin(_t * 1.35), calm * sin(_t * 1.35 - 0.9), calm * 1.9 * sin(_t * 1.35 - 2.0))
	high.z += 0.10 * free * sin(_t * 0.83)
	wide += Vector3(0.55, 0.9, 1.25) * (lash * (0.35 + 0.65 * free) * sin(_beat))
	var flick := maxf(sin(_t * 1.9) + sin(_t * 3.1 + 1.0), 0.0) * 0.6
	wide.z += tip * (0.75 * sin(_t * 15.0) * flick + 0.35 * sin(_t * 4.3))
	wide.x -= cat.turn * 0.035
	wide.z -= cat.turn * 0.05
	# the root goes with the hips
	var hips_x := rig.hips * Vector3.BACK
	var hips_up := clampf(asin(clampf(-hips_x.y, -1.0, 1.0)), -0.9, 0.9)
	var hips_yaw := atan2(hips_x.x, hips_x.z) if p[P.BEND].z < 0.5 else 0.0
	high.x -= hips_up * 0.55 if p[P.LOOK].z < 0.5 and cat.mode == Cat.Mode.GROUND and cat.pose != &"sit" and cat.pose != &"groom" else 0.0
	var root := x * rig.tail_at
	var pull := Vector3.ZERO
	if _root.is_finite() and dt > 0.0:
		var v := (root - _root) / dt
		pull = ((_root_v - v) / dt).limit_length(26.0) * 0.55         # it is thrown back when the hips speed up
		_root_v = v if v.length() < 14.0 else Vector3.ZERO
	_root = root
	_feel_floor(dt, cat, x)
	var turn_yaw := Quaternion(Vector3.UP, hips_yaw)
	var q := rig.hips
	var before := rig.hips * REST
	var at := rig.tail_at
	var steps := 1 if dt < 0.022 else 2
	var h := dt / steps
	for i in COUNT:
		var s := i / 7.0
		var want := x.basis * (turn_yaw * _wish(i, high, wide))
		if shiver > 0.0: want += x.basis.x * (shiver * 0.10 * s * sin(_t * 62.0 - i))
		var w := lerpf(25.0, 10.5, s)
		var d := _dir[i]
		var v := _speed[i]
		for k in steps:
			v += ((want - d) * (w * w) - v * (1.25 * w) + (pull - d * pull.dot(d)) * (0.5 + s)) * h
			v -= d * v.dot(d)
			d = (d + v * h).normalized()
		# on the floor
		var o := inv.basis * d
		var low := lerpf(_floor[0], _floor[1], s * 2.0) if s < 0.5 else lerpf(_floor[1], _floor[2], s * 2.0 - 1.0)
		low += lerpf(0.013, 0.006, s)
		if at.y + o.y * LONG < low:
			o.y = clampf((low - at.y) / LONG, -0.95, 0.95)
			var side := Vector2(o.x, o.z)
			side = side.normalized() * sqrt(1.0 - o.y * o.y) if side.length() > 0.01 else Vector2(0.0, 1.0)
			o = Vector3(side.x, o.y, side.y)
			d = x.basis * o
			v = (v - x.basis.y * v.dot(x.basis.y)) * exp(-9.0 * dt)
		_dir[i] = d
		_speed[i] = v.limit_length(16.0)
		# from piece to piece by the shortest way, so the fur does not twist
		var next := Quaternion(before, o) * q if before.dot(o) > -0.999 else q
		rig.turns[ids[i]] = (q.inverse() * next).normalized()
		q = next
		before = o
		at += o * LONG


## One line down thirty times a second is enough, one after the other for the three places.
func _feel_floor(dt: float, cat: Cat, x: Transform3D) -> void:
	for i in 3: _age[i] += dt
	_next -= dt
	if _next > 0.0001: return
	_next = maxf(_next + 1.0 / 30.0, 0.0)
	_turn = (_turn + 1) % 3
	var k := _turn
	var far := [0.03, 0.13, 0.25][k] as float
	var d := _dir[[0, 3, 6][k] as int]
	var p := _root + (d - x.basis.y * d.dot(x.basis.y)) * far
	var top := p + x.basis.y * 0.06
	var h := cat.ray(top, p - x.basis.y * 0.55)
	var deep := (h.position as Vector3 - x.origin).dot(x.basis.y) if not h.is_empty() else -0.6
	_floor[k] = lerpf(_floor[k], clampf(deep, -0.6, 0.12), 1.0 - exp(-7.0 * _age[k]))
	_age[k] = 0.0

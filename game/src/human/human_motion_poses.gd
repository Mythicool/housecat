class_name HumanMotionPoses
extends RefCounted
## A pose is a list of SIZE vectors and one turn ("base", the whole body: upright or lying). This file names them, holds the still poses,
## and moves from one to the next through a list of keys (sit down, get up, lie down, turn over) without a jump and without shooting over the goal.
##
## Places are metres in the space of the human, turns are radians. Trunk: x + = back, y + = to the left, z + = lean to the left.
## Arms and legs: raise (ahead and up), out (to the side), twist (inwards). They count for both sides alike, so a pose is easy to mirror.

enum {
	HIPS,            ## place of the hips
	TURN,            ## turn of the hips, on top of the base
	LOW, HIGH,       ## bend of the loins and of the ribs
	HEAD,            ## turn of the head: from a level look ahead, or from the chest, see level
	LEG,             ## two: raise, out, twist of the thigh. Only for a leg in the air
	KNEE = 7,        ## two: bend of the knee, foot (+ = toes up), and: left planted (1 = the feet stand where they are), right level (1 = the head stays level)
	ARM = 9,         ## two: raise, out, twist of the upper arm
	FORE = 11,       ## two: bend of the elbow, roll of the wrist, hang (1 = the arm hangs down, whatever the trunk does)
	HAND = 13,       ## two: flex and dev of the wrist, grip (0 flat .. 1 fist)
	FREE = 15,       ## left (x) and right (y) leg: 1 = this leg follows its angles although the feet are planted
	SIZE = 16 }

const D := PI / 180.0
const HEIGHT := 0.902            ## of the hips on straight legs
const ANKLE_BACK := 0.036        ## the ankles are this much behind the middle

var now := PackedVector3Array()
var base := Quaternion.IDENTITY
var moving := false
var t := 0.0
var haste := 1.0                 ## how fast the clock of the present move runs. move() sets it back
var _keys: Array = []            ## [time, pose, base]
var _slope: Array[PackedVector3Array] = []
var _turn_slope: Array[Vector4] = []
var _hits := {}                  ## number of a key -> the speeds with which some parts come to it


func _init() -> void: now = stand()


# --- still poses ---

static func stand() -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(SIZE)
	p[HIPS] = Vector3(0.0, HEIGHT, 0.0)
	p[TURN] = Vector3(-1.0, 0.0, 0.0) * D
	p[LOW] = Vector3(2.0, 0.0, 0.0) * D
	p[HIGH] = Vector3(-4.0, 0.0, 0.0) * D
	p[HEAD] = Vector3(-2.0, 0.0, 0.0) * D
	for i in 2:
		p[LEG + i] = Vector3(4.0, 5.0, 0.0) * D
		p[ARM + i] = Vector3(-1.0, 11.0, 14.0) * D
		p[FORE + i] = Vector3(15.0 * D, 16.0 * D, 0.9)
		p[HAND + i] = Vector3(5.0 * D, 0.0, 0.27)
	p[KNEE] = Vector3(8.0 * D, 0.0, 1.0)
	p[KNEE + 1] = Vector3(8.0 * D, 0.0, 1.0)
	return p


## back: how far the seat is behind the feet, high: height of the hips, lean: how far the trunk leans back, degrees.
static func sit(back: float, high: float, lean: float) -> PackedVector3Array:
	var p := stand()
	p[HIPS] = Vector3(0.0, high, back)
	p[TURN] = Vector3(lean * 0.9 + 4.0, 0.0, 0.0) * D
	p[LOW] = Vector3(-7.0, 0.0, 0.0) * D
	p[HIGH] = Vector3(3.0 - lean * 0.45, 0.0, 0.0) * D
	for i in 2:
		p[ARM + i] = Vector3(18.0, 13.0, 20.0) * D
		p[FORE + i] = Vector3(62.0 * D, 60.0 * D, 0.6)
	return p


## How the trunk goes when Robin bends (radians, of the whole trunk) and squats (0 .. 1) on standing feet, turns the chest (yaw) and leans to the side.
## The hips go back so far that the weight stays above the feet. Gives [hips, turn, low, high].
static func low_shape(a: float, squat: float, yaw: float, tilt: float) -> Array[Vector3]:
	var back := 0.312 * sin(a * 0.85) + 0.061 * squat - 0.09 * squat * squat
	var long := lerpf(0.8235, 0.790, clampf(a / 1.2, 0.0, 1.0))
	var high := 0.08 + sqrt(maxf(long * long - (back - ANKLE_BACK) * (back - ANKLE_BACK), 0.01))
	high = lerpf(high, 0.335, squat)
	return [Vector3(-0.10 * tilt, high, back), Vector3(-0.60 * a, 0.22 * yaw, 0.20 * tilt), Vector3(-0.27 * a, 0.40 * yaw, 0.45 * tilt), Vector3(-0.13 * a, 0.38 * yaw, 0.35 * tilt)]


## The same for a sitting trunk: the hips stay.
static func lean_shape(a: float, yaw: float, tilt: float) -> Array[Vector3]:
	return [Vector3.ZERO, Vector3(-0.50 * a, 0.10 * yaw, 0.10 * tilt), Vector3(-0.32 * a, 0.48 * yaw, 0.50 * tilt), Vector3(-0.18 * a, 0.42 * yaw, 0.40 * tilt)]


static func low(p: PackedVector3Array, a: float, squat: float, yaw: float, tilt: float) -> void:
	var s := low_shape(a, squat, yaw, tilt)
	p[HIPS] += s[0] - Vector3(0.0, low_shape(0.0, 0.0, 0.0, 0.0)[0].y, 0.0)
	for k in 3: p[TURN + k] += s[k + 1]
	for i in 2: p[ARM + i] += Vector3(0.20 * squat + 0.05 * a, 0.05 * squat, 0.0)


static func lean(p: PackedVector3Array, a: float, yaw: float, tilt: float) -> void:
	var s := lean_shape(a, yaw, tilt)
	for k in 3: p[TURN + k] += s[k + 1]


# --- lying. All legs are in the air there, their angles count ---

## bed: the place of the hips on the mattress in the space of the human, -z of it leads to the head. roll: 1 = on the left side, 0 = on the back, -1 = on the right side.
static func lying(bed: Transform3D, roll: float) -> PackedVector3Array:
	var p := stand()
	var side := absf(roll)
	p[HIPS] = bed * Vector3(0.0, lerpf(0.095, 0.145, side), 0.0)
	p[TURN] = Vector3.ZERO
	p[LOW] = Vector3(-4.0 - 10.0 * side, 0.0, -5.0 * roll) * D               # the shoulders are wider than the hips, so the back slopes up to them
	p[HIGH] = Vector3(-3.0 - 9.0 * side, 0.0, -2.0 * roll) * D
	p[HEAD] = Vector3(-14.0 - 4.0 * side, 0.0, 6.0 * roll) * D
	p[KNEE].z = 0.0
	p[KNEE + 1].z = 0.0
	for i in 2:
		var s: float = HumanMotionRig.SIDE[i]
		var top := clampf(0.5 + 0.5 * roll * s, 0.0, 1.0) * side           # 1 for the arm and the leg that lie on top
		p[LEG + i] = Vector3(lerpf(12.0, 44.0 + 14.0 * top, side), lerpf(9.0, 2.0 - 12.0 * top, side), lerpf(-14.0, 6.0 * top, side)) * D
		p[KNEE + i].x = lerpf(16.0, 62.0 + 12.0 * top, side) * D
		p[KNEE + i].y = -26.0 * D
		p[ARM + i] = Vector3(lerpf(-7.0, lerpf(63.0, 58.0, top), side), lerpf(26.0, lerpf(-9.0, -16.5, top), side), lerpf(44.0, lerpf(30.0, 40.0, top), side)) * D
		p[FORE + i] = Vector3(lerpf(66.0, lerpf(136.0, 72.0, top), side) * D, lerpf(58.0, 40.0, side) * D, 0.0)
		p[HAND + i] = Vector3(lerpf(12.0, 6.0, side) * D, 0.0, 0.3)               # on the back the hands lie on the belly, on the side one lies under the cheek and one on the mattress
	return p


## Turn of the whole body for lying(): the head at -z of the bed, the face up, then rolled around its own long axis.
static func lying_base(bed: Transform3D, roll: float) -> Quaternion:
	return (bed.basis.orthonormalized() * Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN)).get_rotation_quaternion() * Quaternion(Vector3.UP, roll * PI * 0.5)


# --- moves ---

func put(pose: PackedVector3Array, turn := Quaternion.IDENTITY) -> void:
	now = pose.duplicate()
	base = turn
	moving = false


## keys: [[seconds, pose, base], ...], it starts from what is shown now. A key may have a fourth value, a list of parts that hit something hard there: they come at full speed and stop dead.
func move(keys: Array) -> void:
	_keys = [[0.0, now.duplicate(), base]]
	_keys.append_array(keys)
	t = 0.0
	haste = 1.0
	moving = true
	_slope.clear()
	_hits.clear()
	_turn_slope.clear()
	for k in _keys.size():
		if k > 0 and (_keys[k][2] as Quaternion).dot(_keys[k - 1][2]) < 0.0: _keys[k][2] = -(_keys[k][2] as Quaternion)
	for k in _keys.size():
		var s := PackedVector3Array()
		s.resize(SIZE)
		var w := Vector4.ZERO
		if k > 0 and k < _keys.size() - 1:
			var a: float = _keys[k][0] - _keys[k - 1][0]
			var b: float = _keys[k + 1][0] - _keys[k][0]
			for i in SIZE:
				for c in 3: s[i][c] = _between((_keys[k][1][i][c] - _keys[k - 1][1][i][c]) / a, (_keys[k + 1][1][i][c] - _keys[k][1][i][c]) / b)
			for c in 4: w[c] = _between((_keys[k][2][c] - _keys[k - 1][2][c]) / a, (_keys[k + 1][2][c] - _keys[k][2][c]) / b)
		_slope.append(s)
		if k > 0 and _keys[k].size() > 3:            # as something that falls: twice the mean speed at the end, less what it had at the beginning
			var full := s.duplicate()
			for i: int in _keys[k][3]:
				full[i] = 2.0 * ((_keys[k][1] as PackedVector3Array)[i] - (_keys[k - 1][1] as PackedVector3Array)[i]) / (_keys[k][0] - _keys[k - 1][0]) - _slope[k - 1][i]
				s[i] = Vector3.ZERO
			_slope[k] = s
			_hits[k] = full
		_turn_slope.append(w)


## Speed at a key: none where the way turns back, so nothing shoots over.
static func _between(a: float, b: float) -> float: return 2.0 * a * b / (a + b) if a * b > 0.0 else 0.0


func tick(dt: float) -> void:
	if not moving: return
	t += dt * haste
	var k := _keys.size() - 1
	if t >= _keys[k][0]:
		now = (_keys[k][1] as PackedVector3Array).duplicate()
		base = _keys[k][2]
		moving = false
		return
	while _keys[k][0] > t: k -= 1
	var long: float = _keys[k + 1][0] - _keys[k][0]
	var u: float = (t - _keys[k][0]) / long
	var u2 := u * u
	var u3 := u2 * u
	var a := 2.0 * u3 - 3.0 * u2 + 1.0
	var b := (u3 - 2.0 * u2 + u) * long
	var c := 3.0 * u2 - 2.0 * u3
	var d := (u3 - u2) * long
	var p0: PackedVector3Array = _keys[k][1]
	var p1: PackedVector3Array = _keys[k + 1][1]
	var s0 := _slope[k]
	var s1: PackedVector3Array = _hits.get(k + 1, _slope[k + 1])
	for i in SIZE: now[i] = p0[i] * a + s0[i] * b + p1[i] * c + s1[i] * d
	var q0: Quaternion = _keys[k][2]
	var q1: Quaternion = _keys[k + 1][2]
	var v := Vector4(q0.x, q0.y, q0.z, q0.w) * a + _turn_slope[k] * b + Vector4(q1.x, q1.y, q1.z, q1.w) * c + _turn_slope[k + 1] * d
	base = Quaternion(v.x, v.y, v.z, v.w).normalized()

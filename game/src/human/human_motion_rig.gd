class_name HumanMotionRig
extends RefCounted
## The skeleton of Robin as numbers. It places the trunk, bends arms and legs so that hands and feet are exactly where they should be,
## and turns only those bones whose value has changed (a bone that turns makes the lamps near Robin draw their shadows again).
##
## All places and turns are in the space of the human: metres, x to the right, y up from the floor, -z ahead. Index 0 = left, 1 = right.
## Every limb has a plain frame of its own: the bone hangs along -y, x is the axis of the elbow or the knee. So the first bone of a limb is one turn ("q"),
## and elbow and knee are one angle ("bend", never below 0). That is why no joint can bend the wrong way.
## Wrist: roll (+ = the thumb goes in, palm down when the forearm points ahead), flex (+ = to the palm), dev (+ = to the thumb).

const ARM: Array[String] = ["clavicle", "shoulder", "arm1", "upperarm", "elbow", "forearm", "twist1", "twist2", "hand"]
const LEG: Array[String] = ["groin", "thigh", "knee", "shin", "foot", "toes"]
const TRUNK: Array[String] = ["hips", "spine1", "spine2", "chest", "neck", "head", "jaw"]
const SIDE: Array[float] = [-1.0, 1.0]
const GRIP := Vector3(-0.034, -0.095, -0.004)    ## from the wrist to the middle of a closed hand, in the frame of the right hand (x out of its back, -y along the fingers, -z to the thumb)
const TIP := Vector3(-0.006, -0.176, -0.020)     ## to the tip of the index finger
const NECK := 0.45                               ## share of the turn between chest and head that the neck takes
const FLEX := 0.87                               ## limits of the wrist: 50 degrees to palm or back, 25 to the sides
const DEV := 0.44

var skel: Skeleton3D
var hips_at := Vector3.ZERO
var hips := Quaternion.IDENTITY
var chest_at := Vector3.ZERO
var chest := Quaternion.IDENTITY
var neck_at := Vector3.ZERO
var head_at := Vector3.ZERO
var head := Quaternion.IDENTITY
var jaw := 0.0                                   ## radians, + = open
var shoulder := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var elbow := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var wrist := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var hand: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]         ## frame of each hand
var hip := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var knee := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var ankle := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var foot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]         ## turn of each foot from the rest pose
var bends := Vector4.ZERO                        ## elbow left, right, knee left, right, for the folds of the cloth
var turns: Array[Quaternion] = []                ## what the bones get, by the number of the bone
var writes := 0                                  ## how many bones were turned in the last picture
var arm_long: Array[Vector2] = []                ## upper arm and forearm, metres
var leg_long: Array[Vector2] = []

# results of solve()
var q := Quaternion.IDENTITY
var bend := 0.0

var _shown: Array[Quaternion] = []
var _hips_shown := Vector3.INF
var _trunk := PackedInt32Array()
var _seg := PackedVector3Array()                 ## from joint to joint: hips, spine1, spine2, chest, neck, head
var _s1 := Quaternion.IDENTITY
var _s2 := Quaternion.IDENTITY
var _neck := Quaternion.IDENTITY
var _arm: Array[PackedInt32Array] = []
var _leg: Array[PackedInt32Array] = []
var _finger: Array[PackedInt32Array] = []        ## 15 for each hand: thumb, index, middle, ring, pinky with three joints each
var _curl := [PackedFloat32Array(), PackedFloat32Array()]
var _palm := Basis.IDENTITY
var _clav: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _blade := PackedVector3Array()               ## from the chest to the clavicle
var _collar := PackedVector3Array()              ## from the clavicle to the shoulder
var _hang := PackedVector3Array()                ## from the hips to the hip joint
var _fix: Array[Array] = []                      ## turns from the rest pose to the plain frames: upper arm, forearm, hand, thigh, shin
var _axis_up := PackedVector3Array()
var _axis_fore := PackedVector3Array()


func _init(s: Skeleton3D) -> void:
	skel = s
	for i in s.get_bone_count():
		turns.append(Quaternion.IDENTITY)
		_shown.append(Quaternion.IDENTITY)
	for b in TRUNK: _trunk.append(HumanBones.id(b))
	for i in range(1, 6): _seg.append(HumanBones.joint(TRUNK[i]) - HumanBones.joint(TRUNK[i - 1]))
	_palm = HumanBones.hand_axes()
	for i in 2:
		var w := "_l" if i == 0 else "_r"
		var ids := PackedInt32Array()
		for b in ARM: ids.append(HumanBones.id(b + w))
		_arm.append(ids)
		ids = PackedInt32Array()
		for b in LEG: ids.append(HumanBones.id(b + w))
		_leg.append(ids)
		ids = PackedInt32Array()
		for f in HumanBones.FINGERS:
			for k in 3: ids.append(HumanBones.id("%s%d%s" % [f, k + 1, w]))
		_finger.append(ids)
		_blade.append(HumanBones.joint("clavicle" + w) - HumanBones.joint("chest"))
		_collar.append(HumanBones.joint("upperarm" + w) - HumanBones.joint("clavicle" + w))
		_hang.append(HumanBones.joint("thigh" + w) - HumanBones.joint("hips"))
		var up := HumanBones.joint("forearm" + w) - HumanBones.joint("upperarm" + w)
		var fore := HumanBones.joint("hand" + w) - HumanBones.joint("forearm" + w)
		var thigh := HumanBones.joint("shin" + w) - HumanBones.joint("thigh" + w)
		var shin := HumanBones.joint("foot" + w) - HumanBones.joint("shin" + w)
		arm_long.append(Vector2(up.length(), fore.length()))
		leg_long.append(Vector2(thigh.length(), shin.length()))
		_axis_up.append(up.normalized())
		_axis_fore.append(fore.normalized())
		var hinge := up.cross(fore).normalized()
		var mirror := Vector3(SIDE[i], 1.0, 1.0)
		var fingers := _palm.z * mirror
		var thumb := _palm.x * mirror
		var of_hand := Basis(fingers.cross(thumb), -fingers, -thumb).get_rotation_quaternion()
		_fix.append([_frame(up, hinge).inverse(), _frame(fore, hinge).inverse(), of_hand.inverse(), _frame(thigh, Vector3.RIGHT).inverse(), _frame(shin, Vector3.RIGHT).inverse()])


static func _frame(along: Vector3, hinge: Vector3) -> Quaternion:
	var y := -along.normalized()
	var x := (hinge - y * hinge.dot(y)).normalized()
	return Basis(x, y, x.cross(y)).get_rotation_quaternion()


static func _half(t: Quaternion) -> Quaternion:
	return Quaternion(t.x, t.y, t.z, t.w + 1.0).normalized() if t.w >= 0.0 else Quaternion(-t.x, -t.y, -t.z, 1.0 - t.w).normalized()


## The part of a turn that goes around an axis.
static func _twist(t: Quaternion, axis: Vector3) -> Quaternion:
	var d := t.x * axis.x + t.y * axis.y + t.z * axis.z
	var l := sqrt(d * d + t.w * t.w)
	return Quaternion(axis.x * d / l, axis.y * d / l, axis.z * d / l, t.w / l) if l > 0.0001 else Quaternion.IDENTITY


# --- trunk ---

## low: bend of the loins, high: bend of the ribs (radians: x + = back, y + = to the left, z + = lean to the left).
func trunk(at: Vector3, turn: Quaternion, low: Vector3, high: Vector3) -> void:
	hips_at = at
	hips = turn
	var h := Quaternion.from_euler(low * 0.5)
	_s1 = hips * h
	_s2 = _s1 * h
	chest = (_s2 * Quaternion.from_euler(high)).normalized()
	chest_at = hips_at + hips * _seg[0] + _s1 * _seg[1] + _s2 * _seg[2]
	neck_at = chest_at + chest * _seg[3]
	for i in 2: hip[i] = hips_at + hips * _hang[i]


## Where a shoulder would be with this trunk. Changes nothing, for planning.
func shoulder_with(i: int, at: Vector3, turn: Quaternion, low: Vector3, high: Vector3) -> Vector3:
	var h := Quaternion.from_euler(low * 0.5)
	var a := turn * h
	var b := a * h
	return at + turn * _seg[0] + a * _seg[1] + b * _seg[2] + b * Quaternion.from_euler(high) * (_blade[i] + _collar[i])


func set_head(turn: Quaternion) -> void:
	head = turn
	_neck = chest.slerp(head, NECK)
	head_at = neck_at + _neck * _seg[4]


# --- limbs ---

## Bends two bones of the lengths a and b so that they lead from one place to another. to_side: where the elbow or knee points. knees: they bend the other way.
## The result is in q and bend.
func solve(from: Vector3, to: Vector3, to_side: Vector3, a: float, b: float, knees: bool) -> void:
	var way := to - from
	var far := clampf(way.length(), absf(a - b) + 0.03, a + b - 0.0006)
	var d := way.normalized()
	var h := to_side - d * to_side.dot(d)
	h = h.normalized() if h.length_squared() > 0.000001 else (Vector3.FORWARD if knees else Vector3.BACK)
	var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var first := d * c + h * sqrt(1.0 - c * c)
	var hinge := (d.cross(h) if knees else h.cross(d)).normalized()
	q = Basis(hinge, -first, first.cross(hinge)).get_rotation_quaternion()
	bend = PI - acos(clampf((a * a + b * b - far * far) / (2.0 * a * b), -1.0, 1.0))


## up: the shoulder is lifted, ahead: it goes ahead, radians.
func set_shoulder(i: int, up: float, ahead: float) -> void:
	_clav[i] = Quaternion.from_euler(Vector3(0.0, ahead * SIDE[i], up * SIDE[i]))
	shoulder[i] = chest_at + chest * (_blade[i] + _clav[i] * _collar[i])


## The frame of the hand for a forearm and the three angles of the wrist.
func hand_on(i: int, fore: Quaternion, wrist_is: Vector3) -> Quaternion:
	var s := SIDE[i]
	return fore * Quaternion(Vector3.UP, wrist_is.x * s) * Quaternion(Vector3.BACK, -clampf(wrist_is.y, -FLEX, FLEX) * s) * Quaternion(Vector3.RIGHT, clampf(wrist_is.z, -DEV, DEV))


## Finds q and bend of the arm so that a point of the hand (offset, for the right hand) comes to "to". Call set_shoulder() first.
## Forearm and hand count as one stiff piece, because the angles of the wrist are given. So the answer is exact. Near the end of the arm it slows down softly.
func reach(i: int, to: Vector3, to_side: Vector3, wrist_is: Vector3, offset: Vector3) -> void:
	var a := arm_long[i].x
	var v := Vector3(0.0, -arm_long[i].y, 0.0) + hand_on(i, Quaternion.IDENTITY, wrist_is) * Vector3(offset.x * SIDE[i], offset.y, offset.z)
	var r := sqrt(v.y * v.y + v.z * v.z)
	var all := v.length_squared()
	var most := sqrt(a * a + all + 2.0 * a * r) * 0.9995
	var way := to - shoulder[i]
	var far := maxf(way.length(), 0.10)
	var soft := most * 0.965
	if far > soft: far = soft + (most - soft) * (1.0 - exp((soft - far) / (most - soft)))
	bend = maxf(wrapf(-acos(clampf((a * a + all - far * far) / (2.0 * a * r), -1.0, 1.0)) - atan2(v.z, v.y), -PI, PI), 0.0)
	var up := Vector3(0.0, -a, 0.0)
	var tip := up + Quaternion(Vector3.RIGHT, bend) * v
	q = (_two(way, to_side) * _two(tip, up).inverse()).get_rotation_quaternion()


## A frame from the way to the goal and the side on which the elbow is.
static func _two(way: Vector3, to_side: Vector3) -> Basis:
	var d := way.normalized()
	var h := to_side - d * to_side.dot(d)
	h = h.normalized() if h.length_squared() > 0.0000001 else d.cross(Vector3.RIGHT).normalized()
	return Basis(d, h, d.cross(h))


func arm(i: int, up: Quaternion, open: float, wrist_is: Vector3) -> void:
	var ids := _arm[i]
	var fix := _fix[i]
	var fore := up * Quaternion(Vector3.RIGHT, open)
	hand[i] = hand_on(i, fore, wrist_is)
	elbow[i] = shoulder[i] + up * Vector3(0.0, -arm_long[i].x, 0.0)
	wrist[i] = elbow[i] + fore * Vector3(0.0, -arm_long[i].y, 0.0)
	var up_turn: Quaternion = up * (fix[0] as Quaternion)
	var fore_turn: Quaternion = fore * (fix[1] as Quaternion)
	var u := (chest * _clav[i]).inverse() * up_turn
	turns[ids[0]] = _clav[i]
	turns[ids[1]] = _half(u)
	turns[ids[2]] = u * _half(_twist(u, _axis_up[i])).inverse()
	turns[ids[3]] = u
	var e := up_turn.inverse() * fore_turn
	turns[ids[4]] = _half(e)
	turns[ids[5]] = e
	var h := fore_turn.inverse() * hand[i] * (fix[2] as Quaternion)
	var t := _twist(h, _axis_fore[i])
	turns[ids[6]] = _half(t)
	turns[ids[7]] = t
	turns[ids[8]] = h


## Middle of the closed hand (or another point of it) in the space of the human.
func grip(i: int, offset := GRIP) -> Vector3:
	return wrist[i] + hand[i] * Vector3(offset.x * SIDE[i], offset.y, offset.z)


## foot_turn: turn of the foot from the rest pose, toe: the toes bend up.
func leg(i: int, up: Quaternion, open: float, foot_turn: Quaternion, toe: float) -> void:
	var ids := _leg[i]
	var fix := _fix[i]
	var low := up * Quaternion(Vector3.RIGHT, -open)
	knee[i] = hip[i] + up * Vector3(0.0, -leg_long[i].x, 0.0)
	ankle[i] = knee[i] + low * Vector3(0.0, -leg_long[i].y, 0.0)
	foot[i] = foot_turn
	var up_turn: Quaternion = up * (fix[3] as Quaternion)
	var low_turn: Quaternion = low * (fix[4] as Quaternion)
	var t := hips.inverse() * up_turn
	turns[ids[0]] = _half(t)
	turns[ids[1]] = t
	var k := up_turn.inverse() * low_turn
	turns[ids[2]] = _half(k)
	turns[ids[3]] = k
	turns[ids[4]] = low_turn.inverse() * foot_turn
	turns[ids[5]] = Quaternion(Vector3.RIGHT, toe)


## curl: thumb, index, middle, ring, pinky, 0 = flat .. 1 = fist.
func fingers(i: int, curl: PackedFloat32Array) -> void:
	if curl == _curl[i]: return
	_curl[i] = curl.duplicate()
	var ids := _finger[i]
	var g := curl[0]
	_bend_finger(i, ids[0], Quaternion(_palm.z, -0.75 * g) * Quaternion(_palm.y, 0.10 - 0.50 * g))
	_bend_finger(i, ids[1], Quaternion(_palm.y, -0.55 * g) * Quaternion(_palm.x, 0.10 * g))
	_bend_finger(i, ids[2], Quaternion(_palm.y, -0.75 * g))
	for f in 4:
		g = curl[f + 1]
		var late := f * 0.05
		_bend_finger(i, ids[3 + f * 3], Quaternion(_palm.x, lerpf(0.05 + late * 0.6, 1.28 + late, g)))
		_bend_finger(i, ids[4 + f * 3], Quaternion(_palm.x, lerpf(0.09 + late, 1.70 + late * 0.4, g)))
		_bend_finger(i, ids[5 + f * 3], Quaternion(_palm.x, lerpf(0.06 + late * 0.6, 1.02, g)))


func _bend_finger(i: int, b: int, t: Quaternion) -> void:
	turns[b] = t if i == 1 else Quaternion(t.x, -t.y, -t.z, t.w)


## Hands the values to the bones, but only those that have changed by more than 0.007 degrees.
func write() -> void:
	writes = 0
	turns[_trunk[0]] = hips
	turns[_trunk[1]] = hips.inverse() * _s1
	turns[_trunk[2]] = _s1.inverse() * _s2
	turns[_trunk[3]] = _s2.inverse() * chest
	turns[_trunk[4]] = chest.inverse() * _neck
	turns[_trunk[5]] = _neck.inverse() * head
	turns[_trunk[6]] = Quaternion(Vector3.RIGHT, -jaw)
	if hips_at.distance_squared_to(_hips_shown) > 0.000000003:
		_hips_shown = hips_at
		skel.set_bone_pose_position(_trunk[0], hips_at)
		writes += 1
	for b in turns.size():
		var t := turns[b]
		if (t - _shown[b]).length_squared() < 0.0000000036: continue
		_shown[b] = t
		skel.set_bone_pose_rotation(b, t.normalized())
		writes += 1


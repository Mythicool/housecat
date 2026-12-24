class_name CatMotionRig
extends RefCounted
## The skeleton as numbers. It places the trunk from angles, bends every leg so that its paw is exactly where it should be,
## and gives the bones their turns once per picture. It never asks the skeleton, because that costs more than the work itself.
##
## All places are in the space of the cat: metres, x to its right, y up from the floor, -z ahead. All turns are in the same space.
## In the rest pose no bone is turned, so a turn is also the way from the rest pose.
## The legs have the numbers of the beats of a walking cat: 0 hind left, 1 front left, 2 hind right, 3 front right. Odd = front.

const P := preload("res://src/cat/cat_motion_poses.gd")
const TRUNK := ["hips", "spine1", "spine2", "spine3", "chest", "neck1", "neck2", "head"]
const HIND := ["thigh", "shin", "hock", "foot"]
const FRONT := ["upperarm", "forearm", "hand", "toes"]
const SOLE := 0.013              ## the joint above the toes is this high when the paw stands
const SCAPULA := 0.55            ## share of the swing of a front leg that comes from the shoulder blade (measured in cats: a half and more)
const TIP := Vector3(0.0, -0.008, -0.020)         ## from the joint above the toes to the front of the pads. The last thing that leaves the floor
const STRAIGHT := [0.955, 0.965]                 ## hind, front: knee and elbow open to about 150 degrees, never more
const MOUTH := Vector3(0.0, -0.006, -0.076)
const BACK := 0.151              ## metres from the hips to the joint of the chest

var skel: Skeleton3D
var hips_at := Vector3.ZERO
var hips := Quaternion.IDENTITY
var chest_at := Vector3.ZERO
var chest := Quaternion.IDENTITY
var neck_at := Vector3.ZERO
var head_at := Vector3.ZERO
var head := Quaternion.IDENTITY
var tail_at := Vector3.ZERO
var root := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])     ## where each leg hangs: hip joint or shoulder blade
var paw := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])      ## where the joint above the toes really came to
var miss_by := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])                                      ## how much longer the leg would have to be
var tip := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])      ## the front of the pads
var reach := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])                                        ## longest way from hip or shoulder joint to the joint above the toes
var sole: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]      ## how each paw is turned
var turns: Array[Quaternion] = []                ## what the bones get, by the number of the bone

var _seg := PackedVector3Array()                 ## from joint to joint along the trunk
var _spine: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _neck1 := Quaternion.IDENTITY
var _neck2 := Quaternion.IDENTITY
var _neck2_at := Vector3.ZERO
var _ids := PackedInt32Array()                   ## numbers of the trunk bones
var _blade := PackedInt32Array([0, 0, 0, 0])     ## numbers of the shoulder blades
var _leg: Array[PackedInt32Array] = []
var _hang := PackedVector3Array()                ## from hips to hip joint, from chest to shoulder blade
var _shoulder := PackedVector3Array()            ## from shoulder blade to shoulder joint
var _blade_rest := PackedVector3Array()
var _blade_at := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _long: Array[PackedFloat32Array] = []        ## lengths of the three pieces of each leg
var _fix: Array[Array] = []                      ## turns the direction of each piece in the rest pose to -z
var _low := PackedVector3Array()                 ## direction of the third piece in the rest pose
var _open := PackedFloat32Array([0.1, 0.1, 0.1, 0.1])       ## from the first to the third joint of each leg
var _down := 0.0                                 ## how far the hips come down for a paw, and how far the chest does
var _sink := 0.0
var _bend := 0.0                                 ## angle between thigh and third piece in the rest pose
var _far0 := 0.0
var _angle0 := 0.0
var _whole := Transform3D.IDENTITY               ## the bone root, as it was written
var _shown: Array[Quaternion] = []               ## what the bones have got, by the number of the bone
var _shown_hips := Vector3.ZERO
var _kept: Array[Quaternion] = []                ## the same at the moment of keep()
var _kept_hips := Vector3.ZERO
var _kept_whole := Transform3D.IDENTITY
var _keep_time := 1.0
var _keep_left := 0.0
var _old := 0.0                                  ## 1 .. 0: how much of that is left


func _init(s: Skeleton3D) -> void:
	skel = s
	for i in skel.get_bone_count():
		turns.append(Quaternion.IDENTITY)
		_shown.append(Quaternion.IDENTITY)
	for b: String in TRUNK: _ids.append(skel.find_bone(b))
	for i in range(1, TRUNK.size()): _seg.append(CatBodyBones.joint(TRUNK[i]) - CatBodyBones.joint(TRUNK[i - 1]))
	for i in 4:
		var front := i & 1 == 1
		var side := "_l" if i < 2 else "_r"
		var names: Array = FRONT if front else HIND
		var ids := PackedInt32Array()
		var joints: Array[Vector3] = []
		for n: String in names:
			ids.append(skel.find_bone(n + side))
			joints.append(CatBodyBones.joint(n + side))
		_leg.append(ids)
		var pieces: Array[Vector3] = [joints[1] - joints[0], joints[2] - joints[1], joints[3] - joints[2]]
		_long.append(PackedFloat32Array([pieces[0].length(), pieces[1].length(), pieces[2].length()]))
		var fix := []
		for v in pieces: fix.append(Basis.looking_at(v.normalized(), Vector3.RIGHT).inverse())
		_fix.append(fix)
		_low.append(pieces[2].normalized())
		reach[i] = (_long[i][0] + _long[i][1]) * STRAIGHT[i & 1] + _long[i][2] - 0.0005
		if front:
			var blade := CatBodyBones.joint("scapula" + side)
			_blade[i] = skel.find_bone("scapula" + side)
			_hang.append(blade - CatBodyBones.joint("chest"))
			_shoulder.append(joints[0] - blade)
			_blade_rest.append(blade - CatBodyBones.joint("chest"))
			var w := joints[3] - blade
			_far0 = w.length()
			_angle0 = atan2(-w.z, -w.y)
		else:
			_hang.append(joints[0] - CatBodyBones.joint("hips"))
			_shoulder.append(Vector3.ZERO)
			_blade_rest.append(Vector3.ZERO)
			var a := pieces[0]
			var c := pieces[2]
			_bend = atan2(-c.z, -c.y) - atan2(-a.z, -a.y)


# --- the trunk ---

## Places hips, back, neck and head from a pose. paws: where the paws are, held: 1 for each paw that stands and may not be pulled off the floor.
## The trunk comes down where a standing paw would be out of reach, and rises again softly.
func trunk(p: PackedVector3Array, paws: PackedVector3Array, held: PackedFloat32Array, dt: float) -> void:
	var soft := exp(-14.0 * dt)
	var turn := p[P.TURN]
	hips_at = p[P.HIPS]
	hips = Quaternion.from_euler(turn)
	var down := 0.0
	for i in [0, 2]:
		if held[i] <= 0.0: continue
		var j := hips_at + hips * _hang[i]
		down = maxf(down, held[i] * _too_far(j, paws[i], reach[i]))
	_down = maxf(minf(down, 0.030), _down * soft)        # a paw that is still too far away has to step
	hips_at.y -= _down
	_back(turn, p[P.LOW], p[P.HIGH])
	var sink := 0.0
	for i in [1, 3]:
		if held[i] <= 0.0: continue
		sink = maxf(sink, held[i] * _too_far(_shoulder_at(i, paws[i], 0.0), paws[i], reach[i]))
	_sink = maxf(minf(sink, 0.030), _sink * soft)
	if _sink > 0.0004:
		turn.x -= _sink / (BACK + 0.06)
		hips = Quaternion.from_euler(turn)
		_back(turn, p[P.LOW], p[P.HIGH])
	var c := turn + p[P.LOW] + p[P.HIGH]
	var h := p[P.HEAD]
	var n := p[P.NECK]
	_neck1 = Quaternion.from_euler(Vector3(n.x, lerpf(c.y, h.y, 0.36) + n.z * 0.5, lerpf(c.z, h.z, 0.35)))
	_neck2 = Quaternion.from_euler(Vector3(n.y, lerpf(c.y, h.y, 0.72) + n.z, lerpf(c.z, h.z, 0.7)))
	head = Quaternion.from_euler(h)
	neck_at = chest_at + chest * _seg[4]
	_neck2_at = neck_at + _neck1 * _seg[5]
	head_at = _neck2_at + _neck2 * _seg[6]
	tail_at = hips_at + hips * TAIL_ROOT


const TAIL_ROOT := Vector3(0.0, 0.011, 0.038)


## How far a joint has to come down so that a standing paw stays in reach. The roll over the toes gives the last centimetre.
static func _too_far(j: Vector3, paw_at: Vector3, long: float) -> float:
	var w := paw_at - j
	var l := long + 0.011
	return -w.y - sqrt(maxf(l * l - w.x * w.x - w.z * w.z, 0.0016))


func _back(turn: Vector3, low: Vector3, high: Vector3) -> void:
	var a := turn + low * 0.5
	_spine[0] = Quaternion.from_euler(a)
	a = turn + low
	_spine[1] = Quaternion.from_euler(a)
	a += high * 0.5
	_spine[2] = Quaternion.from_euler(a)
	a += high * 0.5
	chest = Quaternion.from_euler(a)
	chest_at = hips_at + hips * _seg[0] + _spine[0] * _seg[1] + _spine[1] * _seg[2] + _spine[2] * _seg[3]


## Bends the neck so that the joint of the head comes to a place. amount 0..1. Call it after trunk().
func stretch_neck(to: Vector3, amount: float) -> void:
	if amount <= 0.0: return
	var goal := head_at.lerp(to, amount)
	var w := goal - neck_at
	var a := _seg[5].length()
	var b := _seg[6].length()
	var far := clampf(w.length(), 0.045, a + b - 0.0004)
	var d := w.normalized()
	var up := chest * Vector3.UP                          # the neck bends with its nape upwards
	up = (up - d * up.dot(d)).normalized()
	var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var mid := (d * c + up * sqrt(1.0 - c * c)) * a
	_neck1 = Quaternion((_neck1 * _seg[5]).normalized(), mid.normalized()) * _neck1
	_neck2 = Quaternion((_neck2 * _seg[6]).normalized(), (d * far - mid).normalized()) * _neck2
	_neck2_at = neck_at + _neck1 * _seg[5]
	head_at = _neck2_at + _neck2 * _seg[6]


# --- the legs ---

var _swung := 0.0                                ## turn and place of the shoulder blade on the ribs, from the last call of _shoulder_at
var _moved := Vector3.ZERO


## The shoulder blade swings with the paw, glides along the ribs, and is pushed up when the leg is folded or loaded. Returns the place of the shoulder joint.
func _shoulder_at(i: int, at: Vector3, lift: float) -> Vector3:
	var w := chest.inverse() * (at - chest_at) - _hang[i]
	_swung = clampf((atan2(-w.z, -w.y) - _angle0) * SCAPULA, -0.62, 0.85) if w.y < 0.05 else 0.85
	_moved = Vector3(0.0, clampf((_far0 - w.length()) * 0.30 + lift, -0.009, 0.021), clampf(-_swung * 0.030, -0.012, 0.012))
	return chest_at + chest * (_hang[i] + _moved + Quaternion(Vector3.RIGHT, _swung) * _shoulder[i])


## Where the hip joint or the shoulder joint would be if the paw stood at a place.
func joint_for(i: int, at: Vector3) -> Vector3:
	return hips_at + hips * _hang[i] if i & 1 == 0 else _shoulder_at(i, at, 0.0)


## Bends leg i so that the joint above its toes comes to "at".
## foot: turn of the paw on its floor.   toe: the toes bend up (+) or hang down (-), radians.
## lay: how far the piece above the toes is laid down from its rest direction (radians, + = wrist or heel go back and down), counted from the sole.
## flat: 1 = lay counts, 0 = a hind leg folds like a pantograph: thigh and foot stay almost parallel, as in a walking cat. flex is added to the angle between them.
## out: knee or elbow point to the side, 0..1.   lift: the shoulder blade is pushed up by the load, metres.
## grip: 1 = the toes hold the floor. When the leg gets too short, the paw rolls over them and the heel comes up.
func leg(i: int, at: Vector3, foot: Quaternion, lay: float, flat: float, flex: float, out: float, toe: float, lift: float, grip: float) -> void:
	var front := i & 1 == 1
	var side := -1.0 if i < 2 else 1.0
	var ids := _leg[i]
	var from: Vector3
	var over := hips
	if front:
		from = _shoulder_at(i, at, lift)
		over = chest * Quaternion(Vector3.RIGHT, _swung)
		turns[_blade[i]] = Quaternion(Vector3.RIGHT, _swung)
		root[i] = chest_at + chest * (_hang[i] + _moved)
		_blade_at[i] = _blade_rest[i] + _moved
	else:
		from = hips_at + hips * _hang[i]
		root[i] = from
	var l1 := _long[i][0]
	var l2 := _long[i][1]
	var l3 := _long[i][2]
	var x := over * Vector3.RIGHT
	var way := at - from
	var far := maxf(way.length(), 0.02)
	var full := reach[i]
	var stretch := far - full + 0.014
	if stretch > 0.0 and grip > 0.0:
		stretch -= 0.012 * (1.0 - exp(-stretch / 0.012))
		var roll := minf(stretch / 0.0205, 1.15) * grip
		at += foot * TIP - foot * (Quaternion(Vector3.RIGHT, -roll) * TIP)
		toe -= roll
		way = at - from
		far = way.length()
	var d := way / far
	miss_by[i] = far - full
	# what is still too far is only followed softly, so that nothing snaps
	if far > full * 0.985:
		far = full * (0.985 + 0.014 * (1.0 - exp((0.985 - far / full) / 0.014)))
		at = from + d * far
	var ahead := x.cross(d).normalized()
	var low := foot * (Quaternion(Vector3.RIGHT, lay) * _low[i])
	if not front and flat < 1.0:
		var lean := _bend + flex
		var px := l1 + l3 * cos(lean)
		var py := l3 * sin(lean)
		var both := sqrt(px * px + py * py)
		var m := acos(clampf((both * both + far * far - l2 * l2) / (2.0 * both * far), -1.0, 1.0)) - atan2(py, px) + lean
		low = (d * cos(m) + ahead * sin(m)).lerp(low, flat).normalized()
	way = at - low * l3 - from
	var top: float = (l1 + l2) * STRAIGHT[i & 1]
	if way.length_squared() > top * top:                  # knee and elbow are open: now the piece above the toes stands up
		var c3 := clampf((far * far + l3 * l3 - top * top) / (2.0 * far * l3), -1.0, 1.0)
		var across := low - d * low.dot(d)
		across = across.normalized() if across.length_squared() > 0.000001 else ahead
		low = d * c3 + across * sqrt(1.0 - c3 * c3)
		way = at - low * l3 - from
	far = clampf(way.length(), absf(l1 - l2) + 0.004, l1 + l2 - 0.0008)
	_open[i] = far
	d = way.normalized()
	var bend := x.cross(d) if not front else d.cross(x)
	bend += x * (side * out)
	bend = (bend - d * bend.dot(d)).normalized()
	var c := clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0)
	var knee := (d * c + bend * sqrt(1.0 - c * c)) * l1
	var hinge := d.cross(bend) if not front else bend.cross(d)
	var foot_x := foot * Vector3.RIGHT
	var fix: Array = _fix[i]
	var a := (Basis.looking_at(knee, hinge) * (fix[0] as Basis)).get_rotation_quaternion()
	var b := (Basis.looking_at(d * far - knee, hinge + foot_x * 0.6) * (fix[1] as Basis)).get_rotation_quaternion()
	var e := (Basis.looking_at(low, foot_x + hinge * 0.25) * (fix[2] as Basis)).get_rotation_quaternion()
	var f := foot * Quaternion(Vector3.RIGHT, toe)
	turns[ids[0]] = over.inverse() * a
	turns[ids[1]] = a.inverse() * b
	turns[ids[2]] = b.inverse() * e
	turns[ids[3]] = e.inverse() * f
	paw[i] = from + d * far + low * l3
	sole[i] = foot
	tip[i] = paw[i] + f * TIP


## What the bones show now stays for a moment and fades bone by bone. For a cat that loses or gets back its bones.
## before, after: the space of the drawn body in the world in the last picture, and the space of the cat in this one.
func keep(before: Transform3D, after: Transform3D, seconds: float) -> void:
	_kept = _shown.duplicate()
	_kept_hips = _shown_hips
	_kept_whole = after.affine_inverse() * before
	_keep_time = seconds
	_keep_left = seconds


## Hands everything to the bones. whole: the bone root, it turns the whole cat.
func write(tail: PackedInt32Array, whole := Transform3D.IDENTITY, dt := 0.0) -> void:
	_keep_left = maxf(_keep_left - dt, 0.0)
	_old = smoothstep(0.0, 1.0, _keep_left / _keep_time)
	if _old > 0.0: whole = Transform3D(Basis(whole.basis.get_rotation_quaternion().slerp(_kept_whole.basis.get_rotation_quaternion(), _old)), whole.origin.lerp(_kept_whole.origin, _old))
	if whole != _whole:
		_whole = whole
		skel.set_bone_pose_position(0, whole.origin)
		skel.set_bone_pose_rotation(0, whole.basis.get_rotation_quaternion())
	_shown_hips = hips_at.lerp(_kept_hips, _old)
	skel.set_bone_pose_position(_ids[0], _shown_hips)
	_show(_ids[0], hips)
	_show(_ids[1], hips.inverse() * _spine[0])
	_show(_ids[2], _spine[0].inverse() * _spine[1])
	_show(_ids[3], _spine[1].inverse() * _spine[2])
	_show(_ids[4], _spine[2].inverse() * chest)
	_show(_ids[5], chest.inverse() * _neck1)
	_show(_ids[6], _neck1.inverse() * _neck2)
	_show(_ids[7], _neck2.inverse() * head)
	for ids in _leg:
		for b in ids: _show(b, turns[b])
	for i in [1, 3]:
		skel.set_bone_pose_position(_blade[i], _blade_at[i])
		_show(_blade[i], turns[_blade[i]])
	for b in tail: _show(b, turns[b])


func _show(b: int, q: Quaternion) -> void:
	if _old > 0.0: q = q.normalized().slerp(_kept[b].normalized(), _old)
	_shown[b] = q
	skel.set_bone_pose_rotation(b, q)


## How far a knee or an elbow is open, in degrees. 180 = straight. For the tests.
func opening(i: int) -> float:
	var a := _long[i][0]
	var b := _long[i][1]
	return rad_to_deg(acos(clampf((a * a + b * b - _open[i] * _open[i]) / (2.0 * a * b), -1.0, 1.0)))

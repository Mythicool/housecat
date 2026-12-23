class_name HumanBones
extends RefCounted
## The skeleton of the human: names, parents and places of all joints in the rest pose. Robin stands with the arms and legs spread a little, looking along -z.
## In the rest pose no bone is turned: every bone has the axes of the body (x to its right, y up, z back). So the turn of a bone is also its way from the rest pose.
##
## Helper bones keep joints round when they bend: "groin", "knee", "shoulder", "elbow" take half of the turn of their joint. "arm1" has the swing of the upper arm but
## only half of its twist, "twist1" and "twist2" have half and all of the turn of the wrist around the forearm.

## name -> [parent, x, y, z] in millimetres. Names in PAIRED exist as _l and _r, the numbers are those of _r (x > 0).
const JOINTS := {
	"root": ["", 0, 0, 0],
	"hips": ["root", 0, 900, 0],
	"spine1": ["hips", 0, 1000, 12],
	"spine2": ["spine1", 0, 1130, 16],
	"chest": ["spine2", 0, 1260, 14],
	"neck": ["chest", 0, 1452, 24],
	"head": ["neck", 0, 1562, 0],
	"jaw": ["head", 0, 1582, -4],
	"eye": ["head", 31, 1606, -78],
	"clavicle": ["chest", 24, 1418, -12],
	"shoulder": ["clavicle", 166, 1406, 12],
	"arm1": ["clavicle", 166, 1406, 12],
	"upperarm": ["clavicle", 166, 1406, 12],
	"elbow": ["upperarm", 345, 1178, 20],
	"forearm": ["upperarm", 345, 1178, 20],
	"twist1": ["forearm", 409, 1095, -1],
	"twist2": ["forearm", 473, 1013, -23],
	"hand": ["forearm", 495, 985, -30],
	"groin": ["hips", 88, 900, 0],
	"thigh": ["hips", 88, 900, 0],
	"knee": ["thigh", 140, 478, -2],
	"shin": ["thigh", 140, 478, -2],
	"foot": ["shin", 186, 80, 36],
	"toes": ["foot", 194, 24, -84],
}
const ARM: Array[String] = ["clavicle", "shoulder", "arm1", "upperarm", "elbow", "forearm", "twist1", "twist2", "hand"]
const LEG: Array[String] = ["groin", "thigh", "knee", "shin", "foot", "toes"]
const TRUNK: Array[String] = ["root", "hips", "spine1", "spine2", "chest", "neck", "head", "jaw"]
const FINGERS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
## The fingers in the space of the hand: x to the thumb, y out of the back of the hand, z along the fingers. A turn about +x bends a finger. First joint, turn to the side in degrees, lengths of the three pieces, radius at the four joints.
const FINGER := {
	"index": [Vector3(26, 3, 88), 4.0, [43, 26, 23], [10.6, 9.2, 8.0, 6.8]],
	"middle": [Vector3(5, 4, 92), 0.0, [48, 30, 24], [10.8, 9.4, 8.2, 7.0]],
	"ring": [Vector3(-15, 3, 87), -4.0, [44, 28, 24], [10.4, 9.0, 7.8, 6.7]],
	"pinky": [Vector3(-33, 1, 77), -10.0, [35, 20, 21], [9.2, 7.8, 6.8, 5.8]],
}
const THUMB: Array[Vector3] = [Vector3(20, -6, 22), Vector3(45, -16, 60), Vector3(60, -20, 90), Vector3(70, -21, 118)]
const THUMB_THICK := [15.0, 11.5, 10.4, 8.2]

static var order: Array[String] = []             ## every bone, in the order of its number
static var _joint := {}                          ## name -> place in metres
static var _parent := {}
static var _id := {}


## Place of a joint in the rest pose, in metres.
static func joint(bone: String) -> Vector3:
	_know()
	return _joint[bone]


static func parent(bone: String) -> String:
	_know()
	return _parent[bone]


static func id(bone: String) -> int:
	_know()
	return _id[bone]


## The axes of the right hand in the rest pose: x to the thumb, y out of the back of the hand, z along the fingers.
static func hand_axes() -> Basis:
	var z := (_mm("hand") - _mm("forearm")).normalized()
	var x := Vector3.FORWARD
	x = (x - z * x.dot(z)).normalized()
	return Basis(x, z.cross(x), z)


static func _know() -> void:
	if not order.is_empty(): return
	for b in TRUNK: _add(b, JOINTS[b][0], _mm(b))
	for s: String in ["_l", "_r"]: _add("eye" + s, "head", _side(_mm("eye"), s))
	for s: String in ["_l", "_r"]:
		for b in ARM:
			var p: String = JOINTS[b][0]
			_add(b + s, p + s if ARM.has(p) else p, _side(_mm(b), s))
		var axes := hand_axes()
		for f in FINGERS:
			var at := finger(f)
			for i in 3: _add("%s%d%s" % [f, i + 1, s], ("%s%d%s" % [f, i, s]) if i > 0 else "hand" + s, _side(_mm("hand") + axes * at[i], s))
	for s: String in ["_l", "_r"]:
		for b in LEG:
			var p: String = JOINTS[b][0]
			_add(b + s, p + s if LEG.has(p) else p, _side(_mm(b), s))


## Three joints and the tip of a finger, millimetres in the space of the hand.
static func finger(f: String) -> Array[Vector3]:
	if f == "thumb": return THUMB
	var row: Array = FINGER[f]
	var way := Vector3(sin(deg_to_rad(row[1])), 0.0, cos(deg_to_rad(row[1])))
	var out: Array[Vector3] = [row[0]]
	for i in 3: out.append(out[i] + (way + Vector3(0.0, -0.05 * (i + 1), 0.0)).normalized() * row[2][i])
	return out


static func _add(b: String, p: String, mm: Vector3) -> void:
	_id[b] = order.size()
	order.append(b)
	_joint[b] = mm * 0.001
	_parent[b] = p


static func _side(v: Vector3, s: String) -> Vector3: return v * Vector3(-1, 1, 1) if s == "_l" else v


static func _mm(b: String) -> Vector3:
	var j: Array = JOINTS[b]
	return Vector3(j[1], j[2], j[3])


static func build() -> Skeleton3D:
	_know()
	var s := Skeleton3D.new()
	s.name = "Skeleton"
	for b in order: s.add_bone(b)
	for i in order.size():
		var p := parent(order[i])
		if p != "": s.set_bone_parent(i, _id[p])
		s.set_bone_rest(i, Transform3D(Basis.IDENTITY, joint(order[i]) - (joint(p) if p != "" else Vector3.ZERO)))
	s.reset_bone_poses()
	return s


static func binds() -> Skin:
	_know()
	var k := Skin.new()
	for i in order.size(): k.add_bind(i, Transform3D(Basis.IDENTITY, -joint(order[i])))
	return k


## The same joints as GLSL constants (millimetres, right side), so that shape and skeleton can never disagree.
static func glsl() -> String:
	_know()
	var t := ""
	for i in order.size(): t += "#define B_%s %d\n" % [order[i].to_upper(), i]
	for b: String in JOINTS: t += "const vec3 J_%s = %s;\n" % [b.to_upper(), _vec(_mm(b))]
	var a := hand_axes()
	t += "const mat3 HAND_AXES = mat3(%s, %s, %s);\n" % [_vec(a.x), _vec(a.y), _vec(a.z)]
	var joints := PackedStringArray()
	var thick := PackedStringArray()
	for f in FINGERS:
		for v in finger(f): joints.append(_vec(v))
		for r: float in (THUMB_THICK if f == "thumb" else FINGER[f][3]): thick.append("%.2f" % r)
	t += "const vec3 FINGER[20] = vec3[](%s);\nconst float FINGER_R[20] = float[](%s);\n" % [", ".join(joints), ", ".join(thick)]
	return t


static func _vec(v: Vector3) -> String: return "vec3(%.4f, %.4f, %.4f)" % [v.x, v.y, v.z]

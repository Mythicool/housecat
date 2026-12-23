class_name CatBodyBones
extends RefCounted
## The cat's skeleton: names, parents and places of all joints in the rest pose (standing square, looking along -z).
## In the rest pose the axes of every bone are the axes of the cat: x to its right, y up, -z ahead. So for every bone
## a turn about +x lifts the nose end up or swings a leg forward, about +y turns to the left, about +z leans to the left.

## name -> [parent, x, y, z] in millimetres. Names that end in _r stand for both sides, x is mirrored for _l.
const JOINTS := {
	"root": ["", 0, 0, 0],
	"hips": ["root", 0, 203, 128],
	"spine1": ["hips", 0, 208, 104],
	"spine2": ["spine1", 0, 211, 62],
	"spine3": ["spine2", 0, 210, 20],
	"chest": ["spine3", 0, 206, -22],
	"neck1": ["chest", 0, 214, -102],
	"neck2": ["neck1", 0, 244, -144],
	"head": ["neck2", 0, 272, -182],
	"jaw": ["head", 0, 276, -208],
	"ear": ["head", 25, 303, -215],
	"eye": ["head", 18, 288, -234],
	"scapula": ["chest", 22, 234, -84],
	"upperarm": ["scapula", 38, 186, -130],
	"forearm": ["upperarm", 37, 127, -68],
	"hand": ["forearm", 33, 39, -76],
	"toes": ["hand", 33, 13, -93],
	"thigh": ["hips", 25, 197, 133],
	"shin": ["thigh", 42, 130, 72],
	"hock": ["shin", 35, 64, 148],
	"foot": ["hock", 35, 13, 128],
	"tail1": ["hips", 0, 214, 166],
}
const PAIRED := ["ear", "eye", "scapula", "upperarm", "forearm", "hand", "toes", "thigh", "shin", "hock", "foot"]
const ORDER := ["root", "hips", "spine1", "spine2", "spine3", "chest", "neck1", "neck2", "head", "jaw",
	"ear_l", "ear_r", "eye_l", "eye_r",
	"scapula_l", "upperarm_l", "forearm_l", "hand_l", "toes_l", "scapula_r", "upperarm_r", "forearm_r", "hand_r", "toes_r",
	"thigh_l", "shin_l", "hock_l", "foot_l", "thigh_r", "shin_r", "hock_r", "foot_r",
	"tail1", "tail2", "tail3", "tail4", "tail5", "tail6", "tail7", "tail8"]
const TAIL_STEP := Vector3(0.0, -8.0, 34.0)      ## from one tail joint to the next, millimetres
const HEAD_BIG := 1.07           ## the bone "head" has this scale in its rest pose: a slightly large head makes the cat young. Keep it: turn
                                 ## the bone with set_bone_pose_rotation, which leaves the scale alone


## Place of a joint in the rest pose, in metres.
static func joint(bone: String) -> Vector3:
	if bone.begins_with("tail"): return (_at("tail1") + TAIL_STEP * (int(bone.right(1)) - 1)) * 0.001
	if bone.ends_with("_l"): return _at(bone.trim_suffix("_l")) * Vector3(-0.001, 0.001, 0.001)
	return _at(bone.trim_suffix("_r")) * 0.001


static func parent(bone: String) -> String:
	if bone.begins_with("tail") and bone != "tail1": return "tail%d" % (int(bone.right(1)) - 1)
	if bone.ends_with("_l") or bone.ends_with("_r"):
		var p: String = JOINTS[bone.left(-2)][0]
		return p + bone.right(2) if PAIRED.has(p) else p
	return JOINTS[bone][0]


static func build() -> Skeleton3D:
	var s := Skeleton3D.new()
	s.name = "Skeleton"
	for b: String in ORDER: s.add_bone(b)
	for i in ORDER.size():
		var p := parent(ORDER[i])
		if p != "": s.set_bone_parent(i, ORDER.find(p))
		var size := HEAD_BIG if ORDER[i] == "head" else 1.0
		s.set_bone_rest(i, Transform3D(Basis.from_scale(Vector3.ONE * size), joint(ORDER[i]) - (joint(p) if p != "" else Vector3.ZERO)))
	s.reset_bone_poses()
	return s


## What binds a mesh to the bones. The meshes are made for a head without its extra size.
static func binds() -> Skin:
	var k := Skin.new()
	for i in ORDER.size(): k.add_bind(i, unbind(i))
	return k


## From the space of the cat to a bone of the shape.
static func unbind(bone: int) -> Transform3D: return Transform3D(Basis.IDENTITY, -joint(ORDER[bone]))


## The same joints as GLSL constants (millimetres, right side), so that shape and skeleton can never disagree.
static func glsl() -> String:
	var t := ""
	for i in ORDER.size(): t += "#define B_%s %d\n" % [(ORDER[i] as String).to_upper(), i]
	for b: String in JOINTS:
		var v := _at(b)
		t += "const vec3 J_%s = vec3(%.2f, %.2f, %.2f);\n" % [b.to_upper(), v.x, v.y, v.z]
	return t + "const vec3 TAIL_STEP = vec3(%.2f, %.2f, %.2f);\n" % [TAIL_STEP.x, TAIL_STEP.y, TAIL_STEP.z]


static func _at(b: String) -> Vector3:
	var j: Array = JOINTS[b]
	return Vector3(j[1], j[2], j[3])

extends RefCounted
## The looks of the sleeper: a second cat (SecondCat) in the fur of a very old marmalade, and with much more of him than there should be.

const COAT := {fur_color = Color(0.810, 0.560, 0.330), fur_dark = Color(0.640, 0.375, 0.180), fur_pale = Color(0.950, 0.870, 0.740), fur_under = Color(0.900, 0.760, 0.580),
	stripes = 0.80, white = 0.35, skin = Color(0.330, 0.215, 0.195), nose = Color(0.720, 0.430, 0.380)}
const SNOOZE := &"snooze"                        ## his own pose for SecondCat.act
const BIG := 1.22
const FAT := Vector3(1.30, 1.10, 1.0)            ## of the belly alone. Much more than this, or the hips too, and the skin between belly and legs turns inside out: then one looks into him
const PLUSH := 0.30                              ## and his fur stands off a little, all the time


static func make(parent: Node) -> SecondCat:
	var c := SecondCat.new(&"marmalade", World.SEE_CAT, World.SEE_CAT)
	c.name = "Marmalade"
	c.big = BIG
	c.cat.size = BIG
	parent.add_child(c)
	c.mood(0.6, 0.0, 0.0)
	var body := c.body
	body.collar = false
	for m in body._mats: for k: String in COAT: m.set_shader_parameter(k, COAT[k])
	body._give(body.skin, {"skin_dark": COAT.skin})
	body._give(body.nose, {"color": COAT.nose, "rim": (COAT.nose as Color).darkened(0.42)})
	for m in body._eye_mats: for k: String in RivalBody.IRIS: m.set_shader_parameter(k, RivalBody.IRIS[k])
	for part: String in RivalBody.FAR:
		var i := body.skel.get_node(part) as GeometryInstance3D
		i.visibility_range_end = RivalBody.FAR[part]
		i.visibility_range_end_margin = 0.3
	fatten(body.skel)
	_curled()
	return c


## He sleeps curled up like the other cat, but not with its front legs: folded that tightly the upper one opens a gap at the belly, and the elbow of the lower one comes out below. Registered here as SecondCat does it, the pose of the other cat stays as it is.
static func _curled() -> void:
	const P := preload("res://src/cat/cat_motion_poses.gd")
	if not P.has(SNOOZE): P._pose(SNOOZE, &"curl", {"fl": [85, 60, -40], "fr": [-95, 18, -45]})


## much: 0 a slim cat .. 1 all of him.
static func fatten(sk: Skeleton3D, much := 1.0) -> void:
	var s := Vector3.ONE.lerp(FAT, much)
	sk.set_bone_pose_scale(sk.find_bone("spine1"), s)
	sk.set_bone_pose_scale(sk.find_bone("chest"), Vector3.ONE / s)

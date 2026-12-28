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


## In a curl most of his weight rests on his side. Follow the spine
## and tail as well as the paws, in one batch on the pan or record.
class Contact extends MultiMeshInstance3D:
	# Bone, radius, usual height of the joint above the surface, strength.
	const SPOTS := [
		[&"hips", 0.22, 0.123, 0.81], [&"spine2", 0.21, 0.123, 0.67],
		[&"chest", 0.21, 0.130, 0.72], [&"neck1", 0.17, 0.105, 0.68],
		[&"head", 0.16, 0.088, 0.65],
		[&"toes_l", 0.068, 0.022, 0.64], [&"toes_r", 0.068, 0.022, 0.64],
		[&"foot_l", 0.072, 0.022, 0.64], [&"foot_r", 0.072, 0.022, 0.64],
		[&"tail1", 0.087, 0.042, 0.42], [&"tail2", 0.084, 0.040, 0.46],
		[&"tail3", 0.080, 0.038, 0.48], [&"tail4", 0.078, 0.036, 0.49],
		[&"tail5", 0.075, 0.035, 0.50], [&"tail6", 0.072, 0.034, 0.50],
		[&"tail7", 0.070, 0.034, 0.50], [&"tail8", 0.069, 0.032, 0.52]]

	var bones := PackedInt32Array()

	func _init(sk: Skeleton3D) -> void:
		name = "SleepingShadow"
		visible = false
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var ink := Color(0.105, 0.063, 0.034)
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.24, 0.46, 0.72, 1.0])
		grad.colors = PackedColorArray([ink, Color(ink, 0.86), Color(ink, 0.49), Color(ink, 0.12), Color(ink, 0)])
		var soft := GradientTexture2D.new()
		soft.gradient = grad
		soft.width = 64
		soft.height = 64
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = soft
		material_override = mat
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = PlaneMesh.new()
		multimesh.instance_count = SPOTS.size()
		for mark: Array in SPOTS: bones.append(sk.find_bone(mark[0]))

	func follow(sk: Skeleton3D, surface: Transform3D, distance: float) -> void:
		visible = distance < 8.0
		if not visible: return
		global_transform = surface
		var local := surface.affine_inverse() * sk.global_transform
		var fade := 1.0 - smoothstep(5.0, 8.0, distance)
		for i in SPOTS.size():
			var p := local * sk.get_bone_global_pose(bones[i]).origin
			var lift := maxf(0.0, p.y - float(SPOTS[i][2]))
			var weight := fade * float(SPOTS[i][3]) * (1.0 - smoothstep(0, 0.12, lift))
			var r := float(SPOTS[i][1]) + lift * 0.33
			var basis_ := Basis.from_scale(Vector3(r, 1.0, r))
			multimesh.set_instance_transform(i, Transform3D(basis_, Vector3(p.x, 0, p.z)))
			multimesh.set_instance_color(i, Color(1, 1, 1, weight))

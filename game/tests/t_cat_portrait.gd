extends "res://tests/t_cat_studio.gd"
## Consistent close views for iterating on Smokey without clearing any of the mesh caches.
## TAG=portrait bash tools/gd.sh 90 --resolution 1600x900 -- --mods=core --auto=t_cat_portrait

const HEAD_ON := [Vector3(0, 0.290, -0.76), Vector3(0, 0.289, -0.225), 12.5]
const PROFILE := [Vector3(-0.58, 0.305, -0.32), Vector3(0, 0.290, -0.21), 14.0]
const DETAIL := [Vector3(-0.065, 0.296, -0.56), Vector3(-0.012, 0.283, -0.243), 8.5]
const FLANK := [Vector3(-0.52, 0.228, 0.085), Vector3(-0.050, 0.185, 0.020), 17.0]


func go() -> void:
	studio(World.stage)
	var cat := CatBody.new()
	World.stage.add_child(cat)
	var only := World.arg("only")
	await wait(15)
	if only == "reel":
		await _reel(cat)
		return
	if only in ["", "face"]:
		await sheet("portrait", [VIEWS.face, VIEWS["face from the side"], HEAD_ON, PROFILE], 2, 680, 8)
		await sheet("detail", [DETAIL], 1, 900, 8)
	if only in ["", "lids"]:
		await _expressions(cat)
		await check_blink(self, cat)
	if only in ["", "focus"]:
		await _focus(cat)
	if only in ["", "mouth"]:
		await _mouth(cat)
		await _check_mouth(cat)
	if only in ["", "body"]:
		await sheet("body", [VIEWS["three quarters"], VIEWS.side, VIEWS.back, VIEWS.paw], 2, 680, 8)
	if only in ["", "paws"]:
		await show_paws(self, cat)
		await _check_claws(cat)
	if only in ["", "ground"]:
		_ground(cat)
	if only in ["", "groom"]:
		await sheet("groom", [FLANK], 1, 1080, 8)
	if World.args.has("poses"):
		await _poses(cat)
		await _play()
	if only in ["", "coats"]:
		var coats: Array[Image] = []
		for name_: StringName in CatBody.COATS:
			cat.coat_name = name_
			look(VIEWS.face[0], VIEWS.face[1], 16.0)
			await wait(8)
			coats.append(await picture(520))
		paste("portraits", coats, 2)
		cat.coat_name = &"gray"
	if World.args.has("perf"):
		look(VIEWS["three quarters"][0], VIEWS["three quarters"][1], 19.0)
		await perf("studio")
	if only == "hero" or World.args.has("hero"):
		await _hero(cat)


## Two stills at full size, using the shadow bias of the house's sun.
## Keep these last so they never change the matching views or measurements.
func _hero(cat: CatBody) -> void:
	for lamp: String in ["Key", "Rim"]:
		var light := World.stage.get_node("Studio/" + lamp) as DirectionalLight3D
		light.shadow_bias = 0.02
		light.shadow_normal_bias = 0.6
	CatBodyPoses.apply(cat.skel, "stand")
	var head := cat.skel.find_bone("head")
	cat.skel.set_bone_pose_rotation(head, CatBodyPoses.turn(4.0, 16.0, -5.5))
	cat.ear_l = Vector2(0.18, 0.08)
	cat.ear_r = Vector2(-0.2, -0.11)
	cat.whiskers = 0.27
	cat.pupil = 0.50
	cat.gaze = Vector2(-0.11, 0.035)
	look(Vector3(-0.275, 0.33, -0.70), Vector3(-0.008, 0.287, -0.215), 15.6)
	await wait(24)
	await snap("smokey", 0)
	# The tip curls towards the head in greeting.
	var tail := [-52.0, -20.0, -11.0, -9.0, -14.0, -18.0, -24.0, -30.0]
	for i in tail.size():
		cat.skel.set_bone_pose_rotation(cat.skel.find_bone("tail%d" % (i + 1)), CatBodyPoses.turn(tail[i], 2.0, 0.0))
	cat.skel.set_bone_pose_rotation(head, CatBodyPoses.turn(-4.0, 29.0, -1.0))
	cat.whiskers = 0.42
	look(Vector3(-1.1, 0.38, -0.68), Vector3(0.0, 0.213, -0.025), 23.0)
	await wait(24)
	await snap("greeting", 0)


## A repeatable motion study. Use --fixed-fps 30 and --only=reel.
## A near target moves past the camera. The ears lead, the head catches up,
## and the eyes stay on the target even while the head tilts.
func _reel(cat: CatBody) -> void:
	var camera := Vector3(-0.275, 0.340, -0.70)
	look(camera, Vector3(-0.009, 0.289, -0.217), 18.2)
	var head := cat.skel.find_bone("head")
	var middle := CatBodyBones.joint("eye_r") * Vector3(0.0, 1.0, 1.0)
	var frames := dir.path_join("frames")
	DirAccess.make_dir_recursive_absolute(frames)
	var written := 0
	for i in range(-24, 216):
		var t := i / 30.0
		var breath := sin(TAU * t / 3.6)
		var listen := smoothstep(0.41, 0.70, t) - smoothstep(2.21, 2.56, t)
		var ears := smoothstep(2.18, 2.45, t) - smoothstep(3.80, 4.42, t)
		var watch := smoothstep(0.69, 0.88, t) - smoothstep(2.31, 2.61, t)
		var near := smoothstep(2.37, 2.75, t) - smoothstep(4.06, 4.56, t)
		var turn := smoothstep(0.78, 1.30, t) - smoothstep(2.49, 2.99, t)
		var lean := smoothstep(2.57, 3.19, t) - smoothstep(4.28, 4.89, t)
		var tilt := smoothstep(1.43, 1.91, t) - smoothstep(2.42, 2.95, t)
		var fast := smoothstep(2.31, 2.40, t) - smoothstep(2.44, 2.57, t)
		var slow := smoothstep(5.14, 5.65, t) - smoothstep(5.92, 6.67, t)
		cat.skel.set_bone_pose_rotation(head, CatBodyPoses.turn(
				4.0 + 5.1 * turn - 8.5 * lean - 3.3 * slow + 0.46 * breath,
				20.0 - 25.0 * turn + 12.0 * lean, -3.8 + 10.0 * tilt - 5.0 * lean))
		var head_pose := cat.skel.get_bone_global_pose(head) * CatBodyBones.unbind(head)
		var target := camera + Vector3(0.337, 0.092, 0.046) * watch + Vector3(-0.021, -0.070, 0.148) * near
		var ray := head_pose.affine_inverse() * target - middle
		cat.gaze = Vector2(clampf(atan2(ray.x, -ray.z), -0.34, 0.34),
				clampf(atan2(ray.y, Vector2(ray.x, ray.z).length()), -0.24, 0.24))
		cat.focus_distance = (target - head_pose * middle).length()
		cat.lids = maxf(fast, slow) - 0.09 * watch
		cat.pupil = 0.48 + 0.14 * (smoothstep(0.78, 1.58, t) - smoothstep(3.59, 4.99, t))
		cat.ear_l = Vector2(0.08 - 0.51 * listen + 0.48 * ears, 0.08 - 0.18 * listen)
		cat.ear_r = Vector2(-0.11 + 0.56 * listen - 0.35 * ears, 0.14 * listen - 0.13 * ears)
		cat.whiskers = 0.12 + 0.21 * turn + 0.54 * lean - 0.22 * slow
		cat.breath = 0.48 + 0.38 * breath
		if i < 0:
			await World.drawn()
			continue
		var frame := await picture(0)
		if frame.save_jpg(frames.path_join("%03d.jpg" % i), 0.95) == OK: written += 1
	expect(written == 216, "recorded %d frames of the eye and ear motion study" % written)


## Use the same view to compare retracted and extended claws. Lift the cat
## above the studio floor to see the pads of a forepaw and a hind paw.
static func show_paws(t: Bench, cat: CatBody, label := "paws") -> void:
	var frames: Array[Image] = []
	var origin := cat.position
	var claws := cat.claws
	t.look(Vector3(-0.12, 0.102, -0.38), Vector3(-0.033, 0.015, -0.096), 10.0)
	for amount in [0.0, 1.0]:
		cat.claws = amount
		await t.wait(8)
		frames.append(await t.picture(600))
	cat.claws = 0.0
	cat.position.y += 0.26
	for center: Vector3 in [Vector3(-0.033, 0, -0.101), Vector3(0.035, 0, 0.120)]:
		var at := cat.position + center
		t.look(at + Vector3(-0.015, -0.20, -0.034), at, 14.0)
		await t.wait(8)
		frames.append(await t.picture(600))
	t.paste(label, frames, 2)
	cat.position = origin
	cat.claws = claws


## Skin the underside of each paw in these poses. A joint at its target
## height can still leave one of the feet above or below the floor.
func _ground(cat: CatBody) -> void:
	var arrays := cat.skin.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	for label: String in ["stand", "sit", "loaf", "crouch"]:
		CatBodyPoses.apply(cat.skel, label)
		var skinning: Array[Transform3D] = []
		for b in cat.skel.get_bone_count():
			skinning.append(cat.skel.get_bone_global_pose(b) * CatBodyBones.unbind(b))
		var pads := PackedFloat32Array([INF, INF, INF, INF])
		for i in points.size():
			if points[i].y > 0.008: continue
			var p := Vector3.ZERO
			for j in range(i * 4, i * 4 + 4):
				p += (skinning[bones[j]] * points[i]) * weights[j]
			var paw := (0 if points[i].x < 0.0 else 1) + (0 if points[i].z < 0.0 else 2)
			pads[paw] = minf(pads[paw], p.y * 1000.0)
		var worst := 0.0
		for height in pads: worst = maxf(worst, absf(height))
		expect(worst < 3.0, "%s has all four paws within %.2f mm of the floor" % [label, worst])
	CatBodyPoses.apply(cat.skel, "stand")


## Compare the actual mesh to the same paw with the claws removed. No other
## parts of Extras enter these low, tight views of the toes.
func _check_claws(cat: CatBody) -> void:
	for z: float in [-0.110, 0.111]:
		var at := Vector3(-0.034, 0.010, z)
		look(at + Vector3(-0.066, 0.006, -0.154), at, 9.5)
		cat.extras.hide()
		await wait(10)
		var bare := await picture(600)
		cat.extras.show()
		cat.claws = 0.0
		await wait(10)
		var tucked := await picture(600)
		cat.claws = 1.0
		await wait(10)
		var extended := await picture(600)
		cat.claws = 0.0
		var visible := _changed(bare, extended)
		var stray := _changed(bare, tucked)
		var title := "forepaw" if z < 0.0 else "hind paw"
		var clean := visible > 25 and stray < visible * 0.02
		expect(clean, "%s shows %d changed pixels with claws out, %d with claws tucked" % [title, visible, stray])
		if not clean: paste("claws_" + title.replace(" ", "_"), [bare, tucked, extended], 3)


func _expressions(cat: CatBody) -> void:
	look(HEAD_ON[0], HEAD_ON[1], HEAD_ON[2])
	var frames: Array[Image] = []
	for v: Array in [[0.0, 0.0, Vector2.ZERO], [1.0, -0.25, Vector2.ZERO],
			[0.42, 0.0, Vector2(0.30, 0.12)], [0.48, 0.0, Vector2(-0.28, -0.18)],
			[0.6, 0.58, Vector2.ZERO], [0.45, 1.0, Vector2.ZERO]]:
		cat.pupil = v[0]
		cat.lids = v[1]
		cat.gaze = v[2]
		await wait(8)
		frames.append(await picture(520))
	paste("expressions", frames, 2)
	cat.lids = 0.0


## Check the sight lines of the actual attached eyes in the standing pose.
## The first two frames compare the same direction at two distances.
func _focus(cat: CatBody) -> void:
	look(HEAD_ON[0], HEAD_ON[1], HEAD_ON[2])
	var frames: Array[Image] = []
	var worst := 0.0
	for v: Vector3 in [Vector3(0, 0, 2.0), Vector3(0, 0, 0.23), Vector3(0.25, 0.19, 0.34), Vector3(-0.18, -0.22, 0.45)]:
		cat.focus_distance = v.z
		cat.gaze = Vector2(v.x, v.y)
		await wait(8)
		var mid := (cat._eyes[0].global_position + cat._eyes[1].global_position) * 0.5
		var target := mid + Vector3(sin(v.x) * cos(v.y), sin(v.y), -cos(v.x) * cos(v.y)) * v.z
		for eye: MeshInstance3D in cat._eyes:
			var ray := -eye.global_basis.z.normalized()
			worst = maxf(worst, (eye.global_position + ray * (target - eye.global_position).length()).distance_to(target))
		frames.append(await picture(520))
	expect(worst < 0.001, "both eyes aim within %.3f mm of near, far and moving targets" % (worst * 1000.0))
	paste("focus", frames, 2)
	cat.focus_distance = 0.642
	cat.gaze = Vector2.ZERO


## The lip seam and tongue have to work in profile as well as from the front.
func _mouth(cat: CatBody) -> void:
	var shots: Array[Image] = []
	for pose: Vector2 in [Vector2(0.26, 0.0), Vector2(0.32, 1.0), Vector2(0.94, 0.22)]:
		cat.jaw = pose.x
		cat.tongue = pose.y
		cat.lids = pose.x * 0.78
		for v: Vector3 in [Vector3(-0.10, 0.217, -0.63), Vector3(-0.48, 0.236, -0.36)]:
			look(v, Vector3(0, 0.261, -0.221), 14.0)
			await wait(8)
			shots.append(await picture(520))
	paste("mouth", shots, 2)
	cat.jaw = 0.0
	cat.tongue = 0.0
	cat.lids = 0.0


## Compare against the same view with the teeth and tongue hidden.
## The edges of the collar can also enter a head-on close-up. Use only
## the mouth parts of Extras, with the same skeleton and material.
func _check_mouth(cat: CatBody) -> void:
	var original := cat.extras.mesh
	var parts := CatBodyExtras.new()
	parts._teeth()
	parts._tongue()
	var mouth := ArrayMesh.new()
	mouth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts.arrays(), [], {}, SdfMesher.flags())
	cat.extras.mesh = mouth
	var target := Vector3(0, 0.264, -0.250)
	for from: Vector3 in [Vector3(0, 0.266, -0.47), Vector3(-0.2, 0.20, -0.37)]:
		look(from, target, 9.5)
		var counts := PackedInt32Array()
		for open: float in [0.0, 0.32]:
			cat.jaw = open
			cat.extras.hide()
			await wait(10)
			var bare := await picture(640)
			cat.extras.show()
			await wait(10)
			counts.append(_changed(bare, await picture(640)))
		expect(counts[1] > 100 and counts[0] < 0.002 * counts[1],
				"mouth from %s shows %d changed pixels open and %d closed" % [from, counts[1], counts[0]])
	cat.extras.mesh = original
	cat.jaw = 0.0


## A brightly coloured eyeball makes a thin gap in a closed eyelid measurable.
## Use the same camera for the open control and both sides of the blink.
static func check_blink(t: Bench, cat: CatBody) -> void:
	var dye := StandardMaterial3D.new()
	dye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dye.albedo_color = Color.MAGENTA
	for e in cat._eyes: e.material_override = dye
	var samples: Array[Image] = []
	for v: Array in [HEAD_ON, DETAIL, VIEWS["face from the side"]]:
		t.look(v[0], v[1], v[2])
		var counts := PackedInt32Array()
		for shut in [0.0, 1.0]:
			cat.lids = shut
			await t.wait(6)
			var pic := await t.picture(0)
			var rgb := pic.get_data()
			var n := 0
			for i in range(0, rgb.size(), 3):
				if rgb[i + 1] + 65 < mini(rgb[i], rgb[i + 2]): n += 1
			counts.append(n)
			if shut > 0.5:
				pic.resize(520, 292, Image.INTERPOLATE_LANCZOS)
				samples.append(pic)
		t.expect(counts[0] > 100 and counts[1] <= 0.001 * counts[0], "blink from %s: %d of %d eye pixels still visible" % [v[0], counts[1], counts[0]])
	if t.failed > 0: t.paste("blink", samples, 1)
	cat.lids = 0.0
	for i in 2: cat._eyes[i].material_override = cat._eye_mats[i]

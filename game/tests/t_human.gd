extends Bench
## Robin's body. In the studio: mesh, cache, outfits, every value of the face, three sheets (human_body, human_near, human_faces).
## bash: TAG=human bash tools/gd.sh 60 --audio-driver Dummy --resolution 1280x720 -- --mods=core,gen --auto=t_human
## With the house (--mods=core,gen,house,props, --resolution 2560x1440): Robin in the living room at 13 and 19 o'clock (sheet human_house) and the cost on the graphics card.
## From the live bench: load("res://tests/t_human.gd").clay(t, ["head"]) shows single pieces of HumanMake.SPECS in plain clay, faces(t, robin, "name") all faces.

var robin: HumanBody


func go() -> void:
	var there := World.house != null
	if not there: (load("res://tests/t_cat_studio.gd") as GDScript).call("studio", World.stage)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var t0 := Time.get_ticks_usec()
	robin = HumanBody.new()
	World.stage.add_child(robin)
	print("  built in %.2f s (%s)" % [(Time.get_ticks_usec() - t0) / 1e6, "from the cache" if HumanMake.log_text == "" else "made, the limit is 4 s without the compiler"])
	if there: await _house()
	else: await _studio()


func _studio() -> void:
	var t0 := Time.get_ticks_usec()
	var parts := HumanMake.parts()
	var took := (Time.get_ticks_usec() - t0) / 1e6
	expect(took < 0.6 and HumanMake.log_text == "", "everything comes from the cache in %.2f s (limit 0.6)" % took)
	expect(parts.size() == 5 + 2 * HumanMake.OUTFITS.size(), "%d surfaces" % parts.size())
	_measure(robin.skin)
	_measure(robin.hair)
	var points := {}
	for o: String in HumanMake.OUTFITS:
		robin.wear(o)
		points[robin.clothes.mesh.surface_get_array_len(0)] = true
		_measure(robin.clothes, o)
	expect(points.size() == HumanMake.OUTFITS.size(), "every outfit has clothes of its own")
	var casts := robin.skel.get_children().filter(func(m: Node) -> bool: return m is MeshInstance3D and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	expect(casts.size() == 1 and casts[0] == robin.shade, "one mesh throws the shadow, %d triangles" % (robin.shade.mesh.surface_get_array_index_len(0) / 3))
	var e := Vector3(0, 0.88, 0)
	var list: Array[Image] = []
	for o: String in HumanMake.OUTFITS:
		robin.wear(o)
		for v: Vector3 in [Vector3(-2.2, -0.45, -4.4), Vector3(0.8, 0.2, 5)]:
			look(e + v, e, 21.0)
			await wait(10)
			list.append(await square(self, 420))
	paste("human_body", list, 6)
	robin.wear("day")
	await sheet("human_near", [[Vector3(-0.30, 1.47, -1.25), Vector3(0, 1.60, -0.05), 14.0], [Vector3(-0.55, 0.30, -0.95), Vector3(-0.05, 0.30, 0.0), 50.0], [Vector3(-0.62, 1.18, -0.42), Vector3(-0.51, 0.97, -0.03), 34.0]], 3, 560, 8)
	await _values()
	await faces(self, robin, "human_faces")


## Every value of the face must change the picture of the face.
func _values() -> void:
	put(robin, FACES[0])
	look(Vector3(-0.15, 1.56, -0.75), Vector3(0, 1.585, -0.06), 14.0)
	await wait(12)
	var rest := await square(self, 160)
	var noise_ := _apart(rest, await square(self, 160))
	var weak := PackedStringArray()
	var all := {"lids": Vector2(1, 1), "brow_up": Vector2(1, 1), "brow_in": 1.0, "smile": 1.0, "pucker": 1.0, "part": 1.0, "pupil": 1.0, "gaze": Vector2(0.4, 0.0)}
	for k: String in all:
		put(robin, ["", {k: all[k]}, 0.0])
		await wait(4)
		var d := _apart(rest, await square(self, 160))
		if d < noise_ * 3.0 + 0.0004: weak.append("%s %.5f" % [k, d])
	put(robin, FACES[0])
	robin.breath = 1.0
	look(Vector3(-1.6, 1.3, 0), Vector3(0, 1.3, 0), 20.0)
	await wait(4)
	var full := await square(self, 160)
	robin.breath = 0.0
	await wait(4)
	if _apart(full, await square(self, 160)) < 0.0004: weak.append("breath")
	expect(weak.is_empty(), "%d values of the face and the breath can be seen%s" % [all.size(), "" if weak.is_empty() else ", not: " + ", ".join(weak)])


## Mean difference of two pictures, 0 .. 1.
func _apart(a: Image, b: Image) -> float:
	var x := a.get_data()
	var y := b.get_data()
	var sum := 0
	for i in x.size(): sum += absi(x[i] - y[i])
	return sum / 255.0 / x.size()


func _house() -> void:
	robin.position = Vector3(-2.2, 0, 1.6)
	robin.rotation.y = 0.35
	MoverLamps.add(robin, World.SEE_HUMAN, 0.9)
	var list: Array[Image] = []
	var views := [[Vector3(-3.0, 0.3, 0.2), Vector3(-2.25, 1.05, 1.6), 62.0], [Vector3(-3.2, 1.5, 0.0), Vector3(-2.25, 1.0, 1.6), 58.0], [Vector3(-2.6, 1.45, 0.75), Vector3(-2.22, 1.58, 1.55), 26.0]]
	World.clock.speed = 0.0
	for hour: float in [13.0, 19.0]:
		World.clock.hour = hour
		await World.light.settle()
		for v: Array in views:
			look(v[0], v[1], v[2])
			await wait(16)
			list.append(await picture(640))
		look(views[1][0], views[1][1], views[1][2])
		var cost := [0.0, 0.0]
		var draws := [0, 0]
		for turn in 6:
			robin.visible = turn % 2 == 1
			await wait(10)
			var r := await perf("%d o'clock %s Robin" % [hour, "with" if robin.visible else "without"], 0.7)
			cost[turn % 2] += r.gpu_ms / 3.0
			draws[turn % 2] = r.draws
		expect(cost[1] - cost[0] < 1.0 and draws[1] - draws[0] < 40, "%d o'clock: Robin at rest costs %.2f ms and %d draws (limit 1 ms)" % [hour, cost[1] - cost[0], draws[1] - draws[0]])
	paste("human_house", list, 3)


## The feet stand on the floor, all weights add up to 1, and left and right limbs share no points. Only the skirt of the robe belongs to both legs.
func _measure(m: MeshInstance3D, what := "") -> void:
	var a := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var low := INF
	var loose := 0
	var wrong := 0
	for i in v.size():
		low = minf(low, v[i].y)
		var sum := 0.0
		for k in 4:
			var w := weights[i * 4 + k]
			sum += w
			var b := HumanBones.order[bones[i * 4 + k]]
			if w > 0.02 and not b.begins_with("groin") and (b.ends_with("_l") and v[i].x > 0.002 or b.ends_with("_r") and v[i].x < -0.002): wrong += 1
		if absf(sum - 1.0) > 0.01: loose += 1
	expect(loose == 0 and (wrong == 0 or what == "robe"), "%s %s: %d points, weights add up (%d wrong), sides are apart (%d wrong)" % [m.name, what, v.size(), loose, wrong])
	if what != "": expect(absf(low) < 0.004, "%s: the socks stand on the floor (%.1f mm)" % [what, low * 1000.0])


## What the face can do. Every line: name, values of HumanBody, angle of the jaw in degrees.
const FACES := [["rest", {}, 0.0], ["shut", {"lids": Vector2(1, 1)}, 0.0], ["sleepy", {"lids": Vector2(0.5, 0.42), "brow_up": Vector2(-0.4, -0.4)}, 0.0], ["laugh", {"smile": 1.0, "part": 1.0, "brow_up": Vector2(0.4, 0.4), "lids": Vector2(0.2, 0.2)}, 8.0],
	["oh", {"pucker": 1.0, "lids": Vector2(-0.4, -0.4), "brow_up": Vector2(1, 1), "pupil": 0.9}, 10.0], ["angry", {"brow_in": 1.0, "brow_up": Vector2(-0.9, -0.9), "smile": -0.8, "lids": Vector2(0.18, 0.18)}, 0.0],
	["look", {"gaze": Vector2(0.45, 0.12), "smile": 0.5, "brow_up": Vector2(0.0, 0.9)}, 0.0], ["yawn", {"lids": Vector2(0.85, 0.85), "brow_up": Vector2(0.6, 0.6), "part": 0.5}, 26.0]]


static func put(robin: HumanBody, face: Array) -> void:
	for f: Array in FACES:
		for k: String in f[1]: robin.set(k, {"lids": Vector2.ZERO, "brow_up": Vector2.ZERO, "gaze": Vector2.ZERO, "smile": 0.2, "pupil": 0.35}.get(k, 0.0))
	for k: String in face[1]: robin.set(k, face[1][k])
	robin.skel.set_bone_pose_rotation(HumanBones.id("jaw"), Quaternion(Vector3.RIGHT, deg_to_rad(-face[2])))


## Sits with bent arms: a look at the joints and at the lap. It also shows how the helper bones are used: they take half of the turn of their joint.
static func sit(robin: HumanBody, on := true) -> void:
	var k := robin.skel
	k.reset_bone_poses()
	if not on: return
	for s: String in ["_l", "_r"]:
		var side := 1.0 if s == "_r" else -1.0
		for b: Array in [["thigh", Vector3(86, 0, 0)], ["groin", Vector3(43, 0, 0)], ["shin", Vector3(-84, 0, 0)], ["knee", Vector3(-42, 0, 0)]]:
			k.set_bone_pose_rotation(HumanBones.id(b[0] + s), Quaternion(Vector3.RIGHT, deg_to_rad(b[1].x)))
		var swing := Quaternion(Vector3.BACK, deg_to_rad(-31.0 * side)) * Quaternion(Vector3.RIGHT, deg_to_rad(18.0))
		k.set_bone_pose_rotation(HumanBones.id("upperarm" + s), swing)
		k.set_bone_pose_rotation(HumanBones.id("arm1" + s), swing)
		k.set_bone_pose_rotation(HumanBones.id("shoulder" + s), Quaternion.IDENTITY.slerp(swing, 0.5))
		var bend := swing.inverse() * Quaternion(Vector3.RIGHT, deg_to_rad(78.0)) * swing
		k.set_bone_pose_rotation(HumanBones.id("forearm" + s), bend)
		k.set_bone_pose_rotation(HumanBones.id("elbow" + s), Quaternion.IDENTITY.slerp(bend, 0.5))
	robin.bends = Vector4(1.36, 1.36, 1.47, 1.47)


static func faces(t: Bench, robin: HumanBody, file: String, size := 420) -> void:
	var list: Array[Image] = []
	var m := Vector3(0, 1.592, -0.05)
	for i in FACES.size():
		put(robin, FACES[i])
		t.look(m + (Vector3(-0.30, -0.12, -1.2) if i % 2 == 0 else Vector3(0.36, 0.0, -1.18)), m, 11.4)
		await t.wait(7)
		list.append(await square(t, size))
	put(robin, FACES[0])
	t.paste(file, list, 4)


## The middle of the picture as a square.
static func square(t: Bench, size: int) -> Image:
	var i: Image = await t.picture(0)
	i = i.get_region(Rect2i((i.get_width() - i.get_height()) / 2, 0, i.get_height(), i.get_height()))
	i.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return i


## Pieces of the body without colours, to judge their shape.
static func clay(_t: Bench, pieces: Array, color := Color(0.62, 0.56, 0.52)) -> MeshInstance3D:
	var old := World.stage.get_node_or_null("Clay")
	if old: old.free()
	var a := HumanMake.arrays(pieces)
	HumanMake.close()
	print("  clay ", HumanMake.log_text)
	HumanMake.log_text = ""
	if a.is_empty(): return null
	var mi := MeshInstance3D.new()
	mi.name = "Clay"
	mi.mesh = HumanMake.mesh(HumanMake.pack(a))
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	mi.material_override = m
	World.stage.add_child(mi)
	return mi

extends "res://tests/t_interiors.gd"
## TAG=lod bash tools/gd.sh 300 --resolution 1280x720 -- --auto=t_lod --mods=core,gen,house,props,human --robin=-4.60,-3.20,180
## Inspect the actual renderer buffers (including meshes read from cache), then
## compare the same view with and without index LODs. Needs a rendering device.

func go() -> void:
	World.clock.running = false
	if not Porch.now: World.stage.add_child(Porch.new())
	await wait(3)
	var tree := FirTree.now
	for i in 2: _levels(tree.find_child("Needles%d" % i, true, false), 2)
	_levels(tree.find_child("Wood", true, false))
	var living := World.house.get_node("Living")
	_levels(living.get_node("Sofa"))
	for i in 3: _levels(living.get_node("Rug/Fringe%d" % i))
	for p in ["Counters/OnTheCounter", "North/NorthRun", "West/WestRun"]:
		_levels(World.house.get_node("Kitchen/" + p))
	for p in ["SnowField", "Rail", "RailSnow", "Bars", "PotTree", "Deck"]:
		_levels(Porch.now.get_node(p))
	var body := (World.human as Human).body
	_levels(body.skin)
	for outfit: String in HumanMake.OUTFITS:
		body.wear(outfit)
		_levels(body.clothes)
		_levels(body.shade)
	body.wear("day")
	# T15: a lamp can be very close to a caster even with a distant eye.
	# Inspect the merged buffers and reuse the interior tests' shadow rays.
	var cells: Array[MeshInstance3D] = []
	cells.assign(World.house.find_children("RoomShadow*", "MeshInstance3D", true, false))
	var changed := 0
	for cell: MeshInstance3D in cells:
		for surface: Dictionary in cell.mesh.get("_surfaces"):
			if surface.has("lods"): changed += 1
	expect(cells.size() > 0 and changed == 0, "%d room cells, %d with LODs" % [cells.size(), changed])
	for id: StringName in Plan.CEILING_LAMPS:
		var lamp: Dictionary = Plan.CEILING_LAMPS[id]
		if lamp.look != "school": continue
		var bulb: Vector3 = lamp.at + Vector3.DOWN * 0.17
		var blocked := 0
		for i in 8:
			var offset := Vector3(0.042, 0.10, 0.0).rotated(Vector3.UP, i * PI / 4.0)
			if _casts(cells, bulb, bulb + offset, 1000.0): blocked += 1
		expect(blocked == 8, "%s lamp fitter blocks %d/8 rays from bulb toward ceiling" % [id, blocked])
	for room in ["Living", "Kitchen"]:
		var here: Array[MeshInstance3D] = []
		for cell: MeshInstance3D in cells:
			if cell.get_parent().name == room: here.append(cell)
		_check_shadows(room, here)
	if World.arg("only") == "geometry": return
	World.clock.set_time(19.0)
	await World.light.settle(32)
	await _pair("living", Vector3(-4.05, 0.30, -0.38), Vector3(-0.8, 0.85, 3.1))
	await _pair("kitchen", Vector3(-2.3, 0.30, -1.42), Vector3(-4.85, 1.0, -4.4))
	await _pair("ceiling", Vector3(1.40, 0.30, -0.72), Vector3(1.40, 2.45, 3.1))
	World.clock.set_time(13.0)
	await World.light.settle(32)
	await _pair("porch", Vector3(-3.05, 0.30, 13.85), Vector3(-4.2, 0.65, 6.0))
	await _pair("planter", Vector3(-5.78, 0.30, 6.08), Vector3(-6.18, 0.33, 5.62))
	await _pair("rail", Vector3(-5.45, 0.30, 7.88), Vector3(-5.10, 0.65, 8.85))
	await _pair("rug", Vector3(-2.90, 0.30, 1.10), Vector3(-2.15, 0.23, 1.98))
	await _pair("counter", Vector3(-3.36, 1.18, -4.07), Vector3(-3.26, 1.02, -4.72))
	await _pair("fir", Vector3(-1.22, 0.30, 3.65), Vector3(-0.36, 0.72, 3.9))
	await _pair("face", Vector3(-4.16, 1.57, -2.14), Vector3(-4.6, 1.56, -3.2), 26.0)


func _levels(node: GeometryInstance3D, wanted := 1) -> void:
	var mesh: ArrayMesh
	var copies := 1
	if node is MultiMeshInstance3D:
		mesh = node.multimesh.mesh
		copies = node.multimesh.instance_count
	else:
		mesh = (node as MeshInstance3D).mesh
	var near := 0
	var far := 0
	var levels := 0
	var valid := true
	var surfaces: Array = mesh.get("_surfaces")
	for s in surfaces.size():
		var count := mesh.surface_get_array_index_len(s)
		near += count
		var vertices := mesh.surface_get_array_len(s)
		var bytes := 2 if vertices < 65536 else 4
		var lods: Array = surfaces[s].get("lods", [])
		levels = maxi(levels, lods.size() / 2)
		var last := 0.0
		for i in range(0, lods.size(), 2):
			var data: PackedByteArray = lods[i + 1]
			var reduced := data.size() / bytes
			valid = valid and lods[i] > last and reduced > 0 and reduced % 3 == 0 and reduced < count
			for j in range(0, data.size(), bytes):
				var index := data.decode_u16(j) if bytes == 2 else data.decode_u32(j)
				if index >= vertices: valid = false
			count = reduced
			last = lods[i]
		far += count
	expect(valid and levels >= wanted and near > far, "%s %d -> %d tris (%d levels, %d copies)" % [node.name, near * copies / 3, far * copies / 3, levels, copies])


func _pair(label: String, from: Vector3, to: Vector3, fov := 60.0) -> void:
	var view := get_viewport()
	var normal := view.mesh_lod_threshold
	look(from, to, fov)
	await wait(14)
	get_tree().paused = true
	var images: Array[Image] = []
	var counts := []
	# In 4.7 setting zero also switches how the renderer counts MultiMeshes
	# (all copies vs one). A tiny positive pixel threshold keeps full detail
	# throughout the house on the same path. _levels counts the actual copies.
	for threshold in [0.0001, normal]:
		view.mesh_lod_threshold = threshold
		await wait(5)
		images.append(await picture(800))
		counts.append([view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
	await wait() # resume the scene and finish the test outside frame_post_draw
	get_tree().paused = false
	paste("lod_" + label, images)
	var a := images[0].get_data()
	var b := images[1].get_data()
	var change := 0
	var brighter := 0
	for i in range(0, a.size(), 3):
		var delta := b[i] + b[i + 1] + b[i + 2] - a[i] - a[i + 1] - a[i + 2]
		change += absi(delta)
		if delta > 150: brighter += 1
	var mean := change / (255.0 * a.size())
	if label in ["living", "porch"]:
		expect(counts[1][0] < counts[0][0], label + " uses fewer visible triangles at distance")
	expect(mean < 0.01, "%s reported [visible, shadow] %s -> %s, mean difference %.5f, %d pixels brighter by >50/255" % [label, counts[0], counts[1], mean, brighter])

class_name UtilityAudit
extends Node
## --headless --path game -- --mods=none --auto=utility_audit
## Add --utility_visual --rooms=utility --mods=core,gen,house for real light and cat-height photographs in TEMP.

var checks := 0
var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var visual := World.arg("utility_visual") != ""
	if not visual:
		# GPU-baked textures need a rendering device. Geometry checks use Mats' own flat materials.
		for material: StringName in Mats.LIST:
			Mats._made["%s|%s|%.3f" % [material, Color.WHITE.to_html(), 1.0]] = Mats.plain(Color.WHITE)
		World.stage = Node3D.new()
		get_tree().root.add_child(World.stage)
		World.house = Node3D.new()
		World.stage.add_child(World.house)
		var start := Time.get_ticks_msec()
		await UtilityRoom.build(World.house)
		UtilityThings.list()
		UtilityThings.stations()
		print("Utility build and registration: %d ms" % (Time.get_ticks_msec() - start))
	var room := World.house.get_node("Utility") as Node3D
	await get_tree().physics_frame
	_layout(room)
	_motion(room)
	_hollows()
	for group: StringName in [&"washer", &"litter", &"warm_basket", &"vacuum_dock"]:
		_expect(get_tree().get_nodes_in_group(group).size() == 1, "one " + str(group))
	for station: StringName in [&"washer", &"litter", &"broom"]:
		_expect(Plan.stations.has(station) and Plan.stations[station]["pose"] == &"stand", "standing station " + str(station))
	_expect(Plan.loose.size() >= 40, "at least forty loose things")
	print("Utility loose things: ", Plan.loose.size())
	if visual:
		await _views()
	for failure: String in failures:
		push_error(failure)
	print("RESULT utility: %d checks, %d failures" % [checks, failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok and not failures.has(why):
		failures.append(why)


func _layout(room: Node3D) -> void:
	var doors: Array[AABB] = [AABB(Vector3(-1.6, 0, -4.4), Vector3(0.9, 2.06, 1)), AABB(Vector3(-1.2, 0, -3.3), Vector3(1.05, 2.06, 0.9))]
	var meshes := 0
	var surfaces := 0
	for piece: Node in room.get_children():
		var count := piece.find_children("*", "MeshInstance3D", true, false).size()
		_expect(count <= 12, "mesh budget " + str(piece.name))
	for n: Node in room.find_children("*", "MeshInstance3D", true, false):
		var mesh := n as MeshInstance3D
		meshes += 1
		surfaces += mesh.mesh.get_surface_count()
		# Check actual vertices, since a hollow or diagonal object's AABB includes empty space.
		for s in mesh.mesh.get_surface_count():
			var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			_expect(vertices.size() <= 20000, "point loop budget " + str(mesh.get_path()))
			for vertex: Vector3 in vertices:
				var p := mesh.global_transform * vertex
				_expect(p.x >= -1.541 and p.x <= 0.341 and p.z >= -5.001 and p.z <= -2.46, "geometry crosses wall " + str(mesh.get_path()))
				for door: AABB in doors:
					_expect(not door.grow(-0.001).has_point(p), "geometry in door sweep " + str(mesh.get_path()))
	for n: Node in room.find_children("*", "CollisionShape3D", true, false):
		var shape := n as CollisionShape3D
		var size := (shape.shape as BoxShape3D).size
		var box := (shape.global_transform * AABB(-size * 0.5, size)).grow(-0.001)
		_expect(shape.get_parent().has_meta("surf"), "contact has surface")
		for door: AABB in doors:
			_expect(not box.intersects(door), "collision in door sweep " + str(shape.get_path()))
		for loose: Dictionary in Plan.loose:
			if loose.has("utility_box"):
				_expect(not box.intersects(loose["utility_box"]), "prop intersects collision " + str(loose["kind"]))
	print("Utility render: %d meshes, %d material surfaces" % [meshes, surfaces])


func _motion(room: Node3D) -> void:
	for n: Node in room.find_children("*", "Leaf", true, false):
		var leaf := n as Leaf
		for step in 12:
			leaf.place(step / 11.0)
			for moving: Node in leaf.find_children("*", "CollisionShape3D", true, false):
				var shape := moving as CollisionShape3D
				var size := (shape.shape as BoxShape3D).size
				var swept := (shape.global_transform * AABB(-size * 0.5, size)).grow(-0.002)
				_expect(swept.position.x > -0.7, "porthole stays east of west door sweep")
				for other: Node in room.find_children("*", "CollisionShape3D", true, false):
					if leaf.is_ancestor_of(other):
						continue
					var collider := other as CollisionShape3D
					var other_size := (collider.shape as BoxShape3D).size
					var obstacle := (collider.global_transform * AABB(-other_size * 0.5, other_size)).grow(-0.002)
					_expect(not swept.intersects(obstacle), "porthole blocked: %s / %s at %d" % [leaf.name, collider.get_path(), step])
		leaf.place(0)


func _hollows() -> void:
	# Check useful volume, not only the look of an open basket or appliance.
	var query := PhysicsShapeQueryParameters3D.new()
	var cat_space := BoxShape3D.new()
	cat_space.size = Vector3(0.19, 0.18, 0.32)
	query.shape = cat_space
	query.collision_mask = World.L_FURNITURE
	query.transform = Kit.put(-0.56, 1.05, -4.695)
	var physics := World.stage.get_world_3d().direct_space_state
	_expect(physics.intersect_shape(query, 1).is_empty(), "cat fits inside warm basket")
	cat_space.size = Vector3(0.18, 0.18, 0.20)
	for x: float in [-0.49, 0.02]:
		query.transform = Kit.put(x, 0.427, -4.69)
		_expect(physics.intersect_shape(query, 1).is_empty(), "drum has usable empty volume")


func _views() -> void:
	var camera := Camera3D.new()
	camera.near = 0.018
	camera.fov = 78
	World.stage.add_child(camera)
	camera.make_current()
	var views: Array[Array] = [
		[Vector3(-0.88, 0.30, -2.76), Vector3(-0.30, 0.65, -4.70)],
		[Vector3(-1.15, 0.30, -4.03), Vector3(0.18, 0.29, -3.35)],
		[Vector3(-0.78, 0.30, -3.88), Vector3(-0.10, 0.55, -4.68)],
		[Vector3(-0.15, 1.30, -4.20), Vector3(-0.56, 1.00, -4.695)],
		[Vector3(-0.50, 0.30, -3.65), Vector3(-0.15, 2.20, -4.12)],
		[Vector3(-0.42, 0.30, -4.02), Vector3(-1.28, 0.92, -4.82)],
	]
	if World.light:
		World.light.set("automatic", false)
		World.light.switch(&"ceiling_utility", true)
	for i in views.size():
		camera.look_at_from_position(views[i][0], views[i][1])
		for frame in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_tree().root.get_texture().get_image()
		var path := OS.get_environment("TEMP").path_join("housecat_utility_%d.png" % i)
		image.save_png(path)
		print("Utility view: ", path)

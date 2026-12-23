class_name HallAudit
extends Node
## godot --headless --path game -- --mods=none --auto=hall_audit
## Geometry uses plain Mats in this process, so the audit needs no GPU texture baking.
## Add --hall_views --rooms=hall --mods=core,gen,house without --headless for six cat-height views at four hours, saved in TEMP.

var failures: Array[String] = []
var checks := 0
var _boxes: Array[Dictionary] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if World.arg("hall_views") != "":
		await _views()
		get_tree().quit()
		return
	for mat: StringName in Mats.LIST:
		Mats._made["%s|%s|%.3f" % [mat, Color.WHITE.to_html(), 1.0]] = Mats.plain(Color.WHITE)
	World.stage = Node3D.new()
	get_tree().root.add_child(World.stage)
	World.house = Node3D.new()
	World.stage.add_child(World.house)
	var start := Time.get_ticks_msec()
	var room := await HallRoom.build(World.house)
	HallThings.stations()
	HallThings.list()
	print("Hall build: %d ms" % (Time.get_ticks_msec() - start))
	await get_tree().physics_frame
	_layout(room)
	_motion(room)
	_loose(room)
	for station: StringName in [&"front_door", &"coats", &"console"]:
		_expect(Plan.stations.has(station) and Plan.stations[station].pose == &"stand", "standing station " + station)
	var front: Transform3D = Plan.stations.front_door.at
	_expect((-front.basis.z).dot(Vector3.BACK) > 0.99, "front station faces south")
	_expect(get_tree().get_nodes_in_group("climbable").size() >= 2, "scarf and its contact body are climbable")
	for failure: String in failures:
		push_error(failure)
	print("RESULT hall: %d checks, %d failures; %d boxes; %d loose things" % [checks, failures.size(), _boxes.size(), Plan.loose.size()])
	get_tree().quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures.append(why)


func _shape_box(shape: CollisionShape3D) -> AABB:
	var size := (shape.shape as BoxShape3D).size
	return shape.global_transform * AABB(-size * 0.5, size)


func _piece(node: Node, room: Node) -> Node:
	var result := node
	while result.get_parent() != room:
		result = result.get_parent()
	return result


func _layout(room: Node3D) -> void:
	var reserved: Array[AABB] = []
	for id: StringName in [&"kitchen_hall", &"living_entry", &"utility_hall", &"hall_bath", &"hall_office", &"entry_bedroom", &"front"]:
		var opening: Dictionary = Plan.OPENINGS[id]
		var a := float(opening.from)
		var length := float(opening.to) - a
		if opening.run == "x":
			reserved.append(AABB(Vector3(a, 0.028, float(opening.at) - 0.10), Vector3(length, 2.08, 0.20)))
		else:
			reserved.append(AABB(Vector3(float(opening.at) - 0.10, 0.028, a), Vector3(0.20, 2.08, length)))
	reserved.append(AABB(Vector3(0.10, 0, -2.34), Vector3(0.92, 0.85, 0.23)))
	# This rectangle contains the entire front-door sweep, including its handle and thickness.
	reserved.append(AABB(Vector3(0.88, 0.028, 3.97), Vector3(1.06, 2.08, 1.03)))
	for n: Node in room.find_children("*", "CollisionShape3D", true, false):
		var shape := n as CollisionShape3D
		_expect(shape.shape is BoxShape3D, "measured box collider")
		var bounds := _shape_box(shape)
		_boxes.append({"shape": shape, "box": bounds, "piece": _piece(shape, room)})
		var body := shape.get_parent() as Node3D
		var has_gi := body.has_meta("gi")
		for marker: Node in body.get_children():
			has_gi = has_gi or marker.has_meta("gi")
		_expect(body.has_meta("surf") and has_gi, "contact and bounce metadata " + str(shape.get_path()))
		for space: AABB in reserved:
			_expect(not bounds.grow(-0.0005).intersects(space), "collider in opening, swing or radiator " + str(shape.get_path()))
	for i in _boxes.size():
		for j in range(i + 1, _boxes.size()):
			if _boxes[i].piece == _boxes[j].piece:
				continue
			var a: AABB = _boxes[i].box
			var b: AABB = _boxes[j].box
			_expect(not a.grow(-0.001).intersects(b.grow(-0.001)), "pieces overlap: %s / %s" % [_boxes[i].shape.get_path(), _boxes[j].shape.get_path()])
	var total := 0
	for piece: Node in room.get_children():
		var meshes := piece.find_children("*", "MeshInstance3D", true, false)
		total += meshes.size()
		_expect(meshes.size() <= 12, "mesh budget " + str(piece.name))
		for item: Node in meshes:
			var mesh := item as MeshInstance3D
			var bounds := mesh.global_transform * mesh.get_aabb()
			print("  ", mesh.name, " ", bounds)
			_expect(bounds.position.y >= -0.001, "mesh above floor " + str(mesh.name))
			for space: AABB in reserved:
				_expect(not bounds.grow(-0.0005).intersects(space), "mesh in opening, swing or radiator " + str(mesh.name))
	# The hall route bends past the radiator. Its two opposing corners must also clear 90 cm.
	var lid := room.find_child("ChestLid", true, false) as Leaf
	var lid_shape: CollisionShape3D
	for child: Node in lid.get_children():
		if child is CollisionShape3D:
			lid_shape = child as CollisionShape3D
	var chest := _shape_box(lid_shape)
	var chest_nw := Vector2(chest.position.x, chest.position.z)
	var chest_ne := Vector2(chest.end.x, chest.position.z)
	var opening: Dictionary = Plan.OPENINGS.kitchen_hall
	var arch_jamb := Vector2(float(opening.at) + Plan.INNER * 0.5, float(opening.from))
	var rad: Dictionary = Plan.RADIATORS.hall
	var rad_width := int((rad.size as Vector2).x / 0.052) * 0.052 + 0.02
	var radiator_sw := Vector2((rad.at as Vector3).x - rad_width * 0.5, (rad.at as Vector3).z + 0.11 + 0.075)
	_expect(chest_nw.distance_to(arch_jamb) >= 0.90, "90 cm between chest and kitchen jamb")
	_expect(chest_ne.distance_to(radiator_sw) >= 0.90, "90 cm between chest and radiator")
	_expect(chest.position.z - (-2.4 + Plan.INNER * 0.5) >= 0.90, "hall depth beside chest")
	var routes: Array[AABB] = [AABB(Vector3(0.93, 0.03, -1.43), Vector3(0.90, 1.90, 5.40))]
	for route: AABB in routes:
		for measured: Dictionary in _boxes:
			_expect(not (measured.box as AABB).grow(-0.001).intersects(route), "90 cm route blocked by " + str(measured.shape.get_path()))
	print("  ", total, " mesh nodes; entry strip 0.90 m; hall pinches ", chest_nw.distance_to(arch_jamb), " / ", chest_ne.distance_to(radiator_sw), " m")


func _motion(room: Node3D) -> void:
	var leaves: Array[Leaf] = []
	for n: Node in room.find_children("*", "AnimatableBody3D", true, false):
		if n is Leaf:
			leaves.append(n as Leaf)
	_expect(leaves.size() == 2, "drawer and lid use Leaf")
	for leaf: Leaf in leaves:
		for amount in 21:
			leaf.place(amount / 20.0)
			for n: Node in leaf.find_children("*", "CollisionShape3D", true, false):
				var shape := n as CollisionShape3D
				var bounds := _shape_box(shape).grow(-0.001)
				for measured: Dictionary in _boxes:
					if leaf.is_ancestor_of(measured.shape):
						continue
					_expect(not bounds.intersects((measured.box as AABB).grow(-0.001)), "Leaf sweep collision: %s at %.2f / %s" % [leaf.name, leaf.amount, measured.shape.get_path()])
				_expect(not bounds.intersects(AABB(Vector3(0.88, 0.028, 3.97), Vector3(1.06, 2.08, 1.03))), "Leaf outside front-door sweep")
		leaf.place(0)


func _loose(_room: Node3D) -> void:
	_expect(Plan.loose.size() >= 40, "forty loose things")
	var measured: Array[Dictionary] = []
	for thing: Dictionary in Plan.loose:
		var at: Transform3D = thing.at
		_expect(Plan.room_at(at.origin) in [&"entry", &"hall"], "loose thing in room")
		var dimensions: Variant = thing.options.get("size")
		if dimensions is not Vector3:
			continue
		var size: Vector3 = dimensions
		var bounds := at * AABB(Vector3(-size.x * 0.5, 0, -size.z * 0.5), size)
		var title: String = str(thing.options.get("title", thing.kind))
		measured.append({"box": bounds, "title": title})
		for body: Dictionary in _boxes:
			_expect(not bounds.grow(-0.0001).intersects((body.box as AABB).grow(-0.0001)), "loose thing inside furniture: %s / %s" % [title, body.shape.get_path()])
		var supported := absf(bounds.position.y) < 0.0001
		for body: Dictionary in _boxes:
			var box: AABB = body.box
			if absf(bounds.position.y - box.end.y) < 0.0002 and Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z)).intersects(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))):
				supported = true
		for other: Dictionary in measured:
			var box: AABB = other.box
			if absf(bounds.position.y - box.end.y) < 0.0002 and at.origin.x >= box.position.x and at.origin.x <= box.end.x and at.origin.z >= box.position.z and at.origin.z <= box.end.z:
				supported = true
		if thing.kind in [&"coin", &"keys"]:
			# The key bowl declares its inner floor 8 mm above its underside.
			supported = absf(at.origin.y - (HallParts.TOP + 0.008)) < 0.0002
		_expect(supported, "loose underside on supporting surface: " + title)
	for i in measured.size():
		for j in range(i + 1, measured.size()):
			_expect(not (measured[i].box as AABB).grow(-0.0001).intersects((measured[j].box as AABB).grow(-0.0001)), "loose overlap: %s / %s" % [measured[i].title, measured[j].title])


func _views() -> void:
	var camera := Camera3D.new()
	camera.near = 0.025
	camera.fov = 70
	World.stage.add_child(camera)
	camera.make_current()
	var views: Array[Array] = [
		[Vector3(1.43, 0.30, -0.65), Vector3(1.50, 0.65, 3.60)],
		[Vector3(1.38, 0.30, 4.65), Vector3(1.40, 0.70, 0.10)],
		[Vector3(1.90, 0.30, 4.42), Vector3(0.60, 0.80, 3.80)],
		[Vector3(0.95, 0.30, 2.63), Vector3(2.21, 0.96, 2.08)],
		[Vector3(0.95, 0.30, -1.68), Vector3(-0.73, 0.70, -1.15)],
		[Vector3(1.28, 0.30, 3.83), Vector3(1.45, 0.28, 4.95)]]
	for hour: float in [8.5, 13.0, 19.0, 3.0]:
		World.clock.set_time(hour)
		await World.light.settle()
		for i in views.size():
			camera.look_at_from_position(views[i][0], views[i][1])
			for frame in 45:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var picture := get_tree().root.get_texture().get_image()
			var path := OS.get_environment("TEMP").path_join("housecat-hall-review/hall_%s_view%d.jpg" % [str(hour).replace(".", "_"), i])
			picture.save_jpg(path, 0.9)
			print("  view ", path)
	print("RESULT hall views: 24 pictures at 0.30 m")

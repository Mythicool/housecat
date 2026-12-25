class_name OfficeAudit
extends Node
## Run with --headless --path game -- --mods=none --auto=office_audit.
## --office_visual --rooms=office --mods=core,gen,house uses the real house and saves cat-height views to TEMP.

var failures: Array[String] = []
var checks := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var visual := OS.get_cmdline_user_args().has("--office_visual")
	if visual:
		_expect(World.is_booted, "real house finished booting")
	else:
		# Geometry checks need no GPU baker: use Mats' own plain materials in this process only.
		for mat: StringName in Mats.LIST:
			Mats._made["%s|%s|%.3f" % [mat, Color.WHITE.to_html(), 1.0]] = Mats.plain(Color.WHITE)
		World.stage = Node3D.new()
		get_tree().root.add_child(World.stage)
		World.house = Node3D.new()
		World.stage.add_child(World.house)
		var start := Time.get_ticks_msec()
		await OfficeRoom.build(World.house)
		OfficeThings.stations()
		OfficeThings.list()
		print("Office build: %d ms" % (Time.get_ticks_msec() - start))
	var room := World.house.get_node("Office") as Node3D
	await get_tree().physics_frame
	_layout(room)
	_groups(room)
	_motion(room)
	_loose(room)
	if visual:
		await _views()
	for failure: String in failures:
		push_error(failure)
	print("RESULT office: %d checks, %d failures" % [checks, failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures.append(why)


func _bounds(n: Node3D, local: AABB) -> AABB:
	return n.global_transform * local


## Test both the resting solids and the moving cores. The chair has round
## castor and seat envelopes when it rolls. A box enclosing them gives a
## conservative sweep for drawers and loose items.
func _collision_bounds(c: CollisionShape3D) -> AABB:
	var size: Vector3
	if c.shape is BoxShape3D:
		size = (c.shape as BoxShape3D).size
	elif c.shape is CylinderShape3D:
		var cylinder := c.shape as CylinderShape3D
		size = Vector3(cylinder.radius * 2.0, cylinder.height, cylinder.radius * 2.0)
	else:
		_expect(false, "unmeasured office collider: " + str(c.get_path()))
		return AABB()
	return _bounds(c, AABB(-size * 0.5, size))


func _layout(room: Node3D) -> void:
	var door := AABB(Vector3(2.9, 0, -2.3), Vector3(0.95, 2.10, 1.20))
	var radiator := AABB(Vector3(6.34, 0, -3.55), Vector3(0.26, 0.74, 1.30))
	var bodies: Array[CollisionShape3D] = []
	for n: Node in room.find_children("*", "CollisionShape3D", true, false):
		var shape := n as CollisionShape3D
		var bounds := _collision_bounds(shape)
		_expect(bounds.has_volume(), "empty collision shape: " + str(shape.get_path()))
		_expect(not bounds.intersects(door), "door clearance: " + str(shape.get_path()))
		_expect(not bounds.intersects(radiator), "radiator clearance: " + str(shape.get_path()))
		var contact := shape.get_parent()
		# ToyBody stores contact metadata on its companion static body.
		if contact is ToyBody: contact = (contact as ToyBody).solids
		_expect(contact.has_meta("surf"), "missing contact material: " + str(contact.get_path()))
		bodies.append(shape)
	for piece: Node in room.get_children():
		var meshes := piece.find_children("*", "MeshInstance3D", true, false)
		_expect(meshes.size() <= 12, "mesh budget: " + str(piece.name))
		for item: Node in meshes:
			var mesh := item as MeshInstance3D
			var bounds := _bounds(mesh, mesh.get_aabb())
			_expect(not bounds.intersects(door), "visible object in doorway: " + str(mesh.name))
			_expect(not bounds.intersects(radiator), "visible object in radiator: " + str(mesh.name))
			_expect(bounds.position.y >= -0.001, "visible object below floor: " + str(mesh.name))
			print("  mesh ", mesh.name, " ", bounds)
	# Check actual boxes across independent pieces, not just guessed room footprints.
	for i in bodies.size():
		for j in range(i + 1, bodies.size()):
			if _piece(bodies[i], room) == _piece(bodies[j], room):
				continue
			var a := bodies[i]
			var b := bodies[j]
			var ba := _collision_bounds(a).grow(-0.001)
			var bb := _collision_bounds(b).grow(-0.001)
			_expect(not ba.intersects(bb), "overlapping pieces: %s / %s" % [a.get_path(), b.get_path()])
	# The cat-sized interior is tested against every collision box, including the folded flaps.
	var sleds := room.find_children("*", "Sled", true, false)
	_expect(sleds.size() == 1, "one open moving box in the office")
	for sled: Sled in sleds:
		_expect(sled.half.x > 0.20 and sled.half.y > 0.18 and sled.rim > 0.30, "cat-sized open box")
		for b: CollisionShape3D in bodies:
			# Sled.hollow lifts its moving floor above the rug on a 16 mm plate.
			var floor_y := ToyBody.LIFT + 0.017 if b.get_parent() == sled else 0.009
			var interior := _bounds(sled, AABB(Vector3(-0.20, floor_y, -0.18), Vector3(0.40, 0.30, 0.36)))
			_expect(not _collision_bounds(b).intersects(interior), "blocked cat box interior: " + str(b.get_path()))
	print("  measured ", bodies.size(), " collision shapes")


func _piece(n: Node, room: Node) -> Node:
	var p := n
	while p.get_parent() != room:
		p = p.get_parent()
	return p


func _groups(room: Node3D) -> void:
	for group: StringName in [&"desk_screen", &"laptop", &"keyboard", &"swivel"]:
		var found: Array[Node] = []
		for n: Node in get_tree().get_nodes_in_group(group):
			if room.is_ancestor_of(n):
				found.append(n)
		_expect(found.size() == 1, "one interaction node: " + group)
		if group == &"keyboard" and found.size() == 1:
			_expect(found[0].get_meta("key_count") == 80, "eighty keyboard keys")
	_expect(Plan.stations.has(&"desk") and Plan.stations.desk.pose == &"sit", "desk sit station")
	_expect(Plan.stations.has(&"printer") and Plan.stations.has(&"bookshelf"), "two standing stations")


func _motion(room: Node3D) -> void:
	var leaves := room.find_children("*", "Leaf", true, false)
	_expect(leaves.size() == 4, "three drawers and laptop lid")
	for n: Node in leaves:
		var leaf := n as Leaf
		var before := leaf.amount
		for amount: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			leaf.place(amount)
			_expect(absf(leaf.amount - amount) < 0.001, "leaf travel: " + str(leaf.name))
			for own: Node in leaf.find_children("*", "CollisionShape3D", true, false):
				var moving := own as CollisionShape3D
				var swept := _collision_bounds(moving).grow(-0.001)
				for other: Node in room.find_children("*", "CollisionShape3D", true, false):
					if leaf.is_ancestor_of(other):
						continue
					var collider := other as CollisionShape3D
					var obstacle := _collision_bounds(collider).grow(-0.001)
					_expect(not swept.intersects(obstacle), "leaf obstructed: %s at %.2f against %s" % [leaf.name, amount, collider.get_path()])
		leaf.place(before)


func _loose(room: Node3D) -> void:
	var count := 0
	var sheets := 0
	var measured: Array[Dictionary] = []
	for t: Dictionary in Plan.loose:
		var at: Transform3D = t.at
		if Plan.room_at(at.origin) != &"office":
			continue
		count += 1
		_expect(at.origin.x > 3.85 or at.origin.z < -2.3, "loose thing in doorway")
		var dimensions: Variant = t.options.get("size")
		if dimensions is Vector3:
			var size: Vector3 = dimensions
			var bounds := (at * AABB(Vector3(-size.x * 0.5, 0, -size.z * 0.5), size)).grow(-0.0001)
			measured.append({"box": bounds, "title": t.options.get("title", t.kind)})
			for n: Node in room.find_children("*", "CollisionShape3D", true, false):
				var collider := n as CollisionShape3D
				var solid_box := _collision_bounds(collider).grow(-0.0001)
				_expect(not bounds.intersects(solid_box), "loose thing intersects furniture: %s / %s" % [t.options.get("title", t.kind), collider.get_path()])
		if t.kind == &"paper" and str(t.options.get("text", "")).begins_with("office draft"):
			_expect(absf(at.origin.y - (OfficeParts.TOP + sheets * 0.0004)) < 0.00001, "sheet contact height")
			sheets += 1
	_expect(sheets == 10, "ten separate paper sheets near desk edge")
	_expect(count >= 40, "forty or more loose things")
	for i in measured.size():
		for j in range(i + 1, measured.size()):
			var a: AABB = measured[i].box
			var b: AABB = measured[j].box
			_expect(not a.intersects(b), "overlapping loose things: %s / %s" % [measured[i].title, measured[j].title])
	print("  registered ", count, " loose things")


func _views() -> void:
	var camera := Camera3D.new()
	camera.near = 0.025
	camera.fov = 70
	World.stage.add_child(camera)
	camera.make_current()
	var views: Array[Array] = [
		[Vector3(3.72, 0.30, -1.60), Vector3(4.72, 0.72, -4.50)],
		[Vector3(6.02, 0.30, -2.55), Vector3(3.24, 0.80, -4.05)],
		[Vector3(4.30, 0.30, -3.10), Vector3(5.91, 0.30, -1.57)],
		[Vector3(5.90, 0.30, -3.91), Vector3(4.78, 0.82, -4.66)],
	]
	for i in views.size():
		camera.look_at_from_position(views[i][0], views[i][1])
		for frame in 50:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := get_tree().root.get_texture().get_image()
		var path := OS.get_environment("TEMP").path_join("housecat_office_%d.png" % i)
		picture.save_png(path)
		print("  view ", path)

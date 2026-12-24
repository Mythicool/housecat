extends RefCounted
## Boot steps of the set pieces, the big things to do. src/props/boot.gd adds them to its own.
## Solid parts that stand on the floor must be there before step 600: Robin's map of the floor is made from them.
## Order: after step 400 (World.props is there), before 520 (Uses.place).

static func steps() -> Array:
	return [
		{"at": 410, "name": "Decorating the tree, against better knowledge", "run": func() -> void:
			var r := World.house.get_node_or_null("Living") as Node3D
			if r == null: return
			World.house.view.attach(&"living", FirTree.place(r, preload("res://src/house/rooms/living.gd").TREE))},
		{"at": 412, "name": "Charging the vacuum", "run": func() -> void:
			var dock := World.get_tree().get_first_node_in_group(&"vacuum_dock") as Node3D
			if dock: RobotVac.place(dock)},
		{"at": 414, "name": "Ironing the curtains, for now", "run": curtains},
		{"at": 416, "name": "Hanging the paper the right way round", "run": func() -> void:
			var holder := World.get_tree().get_first_node_in_group(&"paper_holder") as Node3D
			if holder: PaperRoll.place(holder)
			taps()},
		{"at": 418, "name": "Waking the machines", "run": machines},
		{"at": 522, "name": "Dipping paws in ink", "run": func() -> void:
			var cat := World.cat as Cat
			if cat == null: return
			cat.add_child(PawPlaces.new(cat))
			var paw := cat.get_node_or_null("Paw") as CatPaw
			if Television.now and paw: Television.now.listen(paw)},
	]


static func curtains() -> void:
	var oat := Color(0.86, 0.79, 0.68)
	var blue := Color(0.55, 0.62, 0.70)
	for r: Node in World.get_tree().get_nodes_in_group(&"curtain_rod"):
		var from: Vector3 = r.get_meta("from")
		var to: Vector3 = r.get_meta("to")
		var low := 0.012                                              # to the floor, but above the window seat and the radiator
		if r.name.contains("south"): low = 0.47
		elif r.name.contains("west"): low = 0.64
		var room := Plan.room_at((from + to) * 0.5)
		var inside := Vector3(0, 0, -signf(from.z)) if absf(from.z - to.z) < 0.01 else Vector3(-signf(from.x), 0, 0)
		_pair(room, from, to, low, inside, oat)
	if World.house.get_node_or_null("Bedroom"):
		_pair(&"bedroom", Vector3(3.72, 2.31, 4.82), Vector3(5.48, 2.31, 4.82), 0.012, Vector3(0, 0, -1), blue)
		_pair(&"bedroom", Vector3(6.42, 2.31, 1.13), Vector3(6.42, 2.31, 3.07), 0.52, Vector3(-1, 0, 0), blue)


static func _pair(room: StringName, from: Vector3, to: Vector3, low: float, inside: Vector3, tint: Color) -> void:
	var home := World.house.get_node_or_null(NodePath(VisibleRooms.NODES[room])) as Node3D
	if home == null: return
	var n := Node3D.new()
	n.name = "Curtains"
	home.add_child(n, true)
	Curtain.pair(n, from, to, low, inside, tint, room)


static func taps() -> void:
	var kitchen := World.house.get_node_or_null("Kitchen") as Node3D
	if kitchen:
		RunningTap.place(kitchen, Transform3D(Basis.IDENTITY, KitchenLife.SPOUT), KitchenLife.SINK_FLOOR, {"title": "kitchen tap", "drain": Vector2(0.0, 0.104), "half": Vector2(0.366, 0.234), "rim": 0.215,
			"spill_at": Vector3(KitchenCabinets.SINK, 0.02, -4.20)})
	var basin := World.get_tree().get_first_node_in_group(&"tap") as Node3D
	if basin:
		var at := basin.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.162, 0.16))
		RunningTap.place(basin, at, 0.694, {"title": "bathroom tap", "is_bed": true, "drain": Vector2(0.0, 0.046), "half": Vector2(0.205, 0.130), "rim": 0.130, "spill_at": at * Vector3(0, -at.origin.y + 0.02, 0.42)})


static func machines() -> void:
	var tree := World.get_tree()
	var piano := World.house.find_child("LivingPiano", true, false) as LivingPiano
	if piano: PianoCat.place(piano)
	var tv := tree.get_first_node_in_group(&"tv_screen") as MeshInstance3D
	if tv: Television.place(tv)
	var platter := World.house.find_child("Platter", true, false) as Node3D
	var arm := World.house.find_child("Tonearm", true, false) as Node3D
	if platter and arm: RecordPlayer.place(platter, arm)
	var keys := tree.get_first_node_in_group(&"keyboard") as Node3D
	var screen := tree.get_first_node_in_group(&"desk_screen") as MeshInstance3D
	if keys and screen: TypingCat.place(keys, screen)
	var lid := tree.get_first_node_in_group(&"laptop") as Leaf
	if lid: TypingCat.place_laptop(lid)
	var duvet := tree.get_first_node_in_group(&"blanket") as Node3D
	if duvet: BlanketCat.place(duvet)

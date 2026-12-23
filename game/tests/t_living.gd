extends CatBench
## The furnished living room.   --part=leaf  doors, drawers and lids (furniture/leaf.gd)   =place  loose things lie on something, room for the fir tree   =reach  everything that a cat wants to reach
## =cost  graphics card, draw calls, time to build (use --resolution 2560x1440)   =shots  six views   --hours=8.5,13,19,3
## TAG=living bash tools/gd.sh 280 --resolution 1280x720 -- --auto=t_living --mods=core,gen,house,cat --rooms=living --standin --part=reach

const VIEWS := [
	[Vector3(-0.2, 0.42, 0.9), Vector3(-6.0, 0.6, 2.2), 72.0], [Vector3(-3.5, 0.42, -0.6), Vector3(-3.3, 0.55, 5.0), 72.0],
	[Vector3(-3.6, 0.40, 3.9), Vector3(-0.2, 0.7, -0.6), 66.0], [Vector3(-5.2, 0.75, 1.2), Vector3(-6.4, 0.85, 2.1), 62.0],
	[Vector3(-1.9, 0.45, 0.9), Vector3(-1.0, 0.75, -0.6), 62.0], [Vector3(-5.3, 0.65, 0.75), Vector3(-5.9, 0.80, -0.8), 62.0],
]

## Where a cat wants to go: [name, start, target, "go" when it only has to walk]. The bot is put at the start, looks at the target and jumps.
const REACH := [
	["seat of the sofa", Vector3(-1.90, 0.016, 1.78), Vector3(-1.90, 0.469, 2.35)],
	["back of the sofa from the seat", Vector3(-1.20, 0.47, 2.35), Vector3(-1.20, 0.815, 2.83)],
	["arm of the sofa from the seat", Vector3(-1.60, 0.47, 2.25), Vector3(-2.20, 0.60, 2.25), "go"],
	["below the sofa from behind", Vector3(-1.20, 0, 3.40), Vector3(-1.20, 0, 2.50), "go"],
	["below the sofa from the rug", Vector3(-1.70, 0.016, 1.80), Vector3(-1.70, 0, 2.45), "go"],
	["coffee table", Vector3(-2.35, 0.016, 1.20), Vector3(-1.60, 0.415, 1.20)],
	["lower shelf of the coffee table", Vector3(-2.35, 0.016, 1.20), Vector3(-1.55, 0.164, 1.20)],
	["armchair", Vector3(-5.35, 0, 2.62), Vector3(-4.78, 0.46, 2.20)],
	["back of the armchair", Vector3(-4.75, 0.46, 2.18), Vector3(-4.44, 0.90, 1.96)],
	["arm of the armchair from the seat", Vector3(-4.70, 0.46, 2.22), Vector3(-4.92, 0.595, 1.90)],
	["side table", Vector3(-3.75, 0, 2.95), Vector3(-4.30, 0.519, 2.68)],
	["mantel", Vector3(-5.45, 0, 3.30), Vector3(-6.05, 1.275, 3.30)],
	["window seat", Vector3(-1.05, 0, 4.05), Vector3(-1.05, 0.421, 4.78)],
	["open drawer with the blanket", Vector3(-2.20, 0, 3.65), Vector3(-2.23, 0.195, 4.40)],
	["stool of the piano", Vector3(-5.05, 0, 0.25), Vector3(-5.80, 0.49, 0.10)],
	["keys of the piano", Vector3(-5.80, 0.49, 0.08), Vector3(-5.60, 0.717, -0.47)],
	["top of the piano", Vector3(-5.60, 0.717, -0.47), Vector3(-5.60, 1.215, -0.75)],
	["in front of the television", Vector3(-1.45, 0, 0.25), Vector3(-1.45, 0.50, -0.40)],
	["below the television", Vector3(-1.30, 0, 0.20), Vector3(-1.30, 0, -0.50), "go"],
	["behind the television", Vector3(-2.25, 0, -0.84), Vector3(-1.00, 0, -0.84), "go"],
	["record cabinet", Vector3(-0.55, 0, 0.02), Vector3(0.12, 0.70, 0.02)],
	["wall shelf", Vector3(-0.55, 0, 0.25), Vector3(0.22, 1.52, 0.25)],
	["house of the cat tree, roof", Vector3(-5.55, 0, 2.00), Vector3(-6.15, 0.38, 1.90)],
	["cat tree, middle", Vector3(-5.60, 0, 1.90), Vector3(-6.24, 0.93, 2.10)],
	["cat tree, top", Vector3(-5.60, 0, 1.90), Vector3(-6.26, 1.47, 1.94)],
	["into the house of the cat tree", Vector3(-5.60, 0, 2.00), Vector3(-6.20, 0.04, 2.00), "go"],
	["cat bed", Vector3(-5.10, 0, 0.78), Vector3(-5.84, 0.034, 0.90), "go"],
	["bookcase, lowest gap", Vector3(-5.60, 0, 4.43), Vector3(-6.38, 0.085, 4.43), "go"],
	["bookcase, third shelf", Vector3(-5.70, 0, 4.12), Vector3(-6.42, 0.809, 4.12)],
	["bookcase, fifth shelf", Vector3(-5.70, 0, 4.72), Vector3(-6.42, 1.453, 4.72)],
	["west window", Vector3(-5.30, 0, 0.60), Vector3(-6.52, 0.778, 0.60)],
]


func go() -> void:
	var part := World.arg("part", "leaf,place,reach,cost").split(",")
	if part.has("leaf"): await leaf()
	if part.has("place"): await places()
	if part.has("reach") and World.cat: await reach()
	if part.has("cost"): await cost()
	if part.has("shots"):
		load("res://tests/living_stand_ins.gd").call(&"place", World.house)
		for h in World.arg("hours", "8.5,13,19,3").split(","): await hour_sheet(self, float(h))
		expect(true, "sheets are in " + dir)


static func hour_sheet(t: Bench, hour: float, name := "living", width := 960) -> void:
	World.clock.set_time(hour)
	await World.light.settle()
	await t.sheet("%s_%s" % [name, str(hour).replace(".", "_")], VIEWS, 2, width, 40)


# =====================================================================  the room
## Every loose thing of the list lies on something, and the round place for the fir tree is free.
func places() -> void:
	await secs(0.2)
	var space := World.house.get_world_3d().direct_space_state
	var n := 0
	var bad := []
	for thing: Dictionary in Plan.loose:
		var at: Transform3D = thing.at
		if Plan.room_at(at.origin) != &"living": continue
		n += 1
		if thing.kind == &"cushion" or thing.options.get("text", "") == "music": continue      # they lean
		var below := func(o: Dictionary) -> bool:
			var d: Vector3 = at.origin - (o.at as Transform3D).origin
			return d.y > 0.005 and d.y < 0.12 and Vector2(d.x, d.z).length() < 0.12
		if Plan.loose.any(below): continue                                                      # on another loose thing
		var q := PhysicsRayQueryParameters3D.create(at.origin + Vector3(0, 0.045, 0), at.origin - Vector3(0, 0.3, 0), World.SOLID)
		var hit := space.intersect_ray(q)
		var gap: float = 9.0 if hit.is_empty() else at.origin.y - hit.position.y
		if absf(gap) > 0.02: bad.append("%s at %s: %s" % [thing.kind, at.origin.snappedf(0.01), "in the air" if gap > 1.0 else "%.3f above" % gap])
	expect(n >= 40, "%d loose things" % n)
	expect(bad.is_empty(), "%d of them do not lie on a solid box\n        %s" % [bad.size(), "\n        ".join(bad)])
	var tree: Vector3 = load("res://src/house/rooms/living.gd").TREE
	var c := CylinderShape3D.new()
	c.radius = 0.65
	c.height = 2.2
	var s := PhysicsShapeQueryParameters3D.new()
	s.shape = c
	s.transform = Transform3D(Basis.IDENTITY, tree + Vector3(0, 1.15, 0))
	s.collision_mask = World.SOLID
	expect(space.intersect_shape(s, 4).is_empty(), "a fir tree of 1.3 m has room at %s" % tree)


func reach() -> void:
	var cat: Cat = World.cat
	var bot := CatBot.new(self)
	World.set_state(&"playing")
	game_view()
	await bot.ticks(20)
	for r: Array in REACH:
		var from: Vector3 = r[1]
		var to: Vector3 = r[2]
		cat.teleport(from + Vector3(0, 0.01, 0), CatBot.yaw_to(from, to))
		await bot.ticks(12)
		await bot.look_at(to)
		await bot.ticks(20)
		var s := cat.finder.spot
		var plan := "no mark" if s == null else "mark at %s" % s.at.snappedf(0.01)
		if r.size() > 3: await bot.go(to, 0.10, false, 4.0)
		else:
			await bot.jump(3.0)
			await bot.ticks(20)
		var d := cat.global_position - to
		var ok := absf(d.y) < 0.06 and Vector2(d.x, d.z).length() < (0.20 if r.size() > 3 else 0.42)
		expect(ok, "%s%s" % [r[0], "" if ok else ": cat at %s, wanted %s, %s" % [cat.global_position.snappedf(0.01), to, plan]])
	expect(cat.rescues == 0, "the cat was never stuck (%d)" % cat.rescues)


## The room against the house without it, the smallest time of several rounds.
func cost() -> void:
	var room: Node3D = World.house.get_node("Living")
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	Engine.max_fps = 0
	for h: float in [13.0, 19.0, 3.0]:
		World.clock.set_time(h)
		await World.light.settle()
		for v: int in [0, 1]:
			look(VIEWS[v][0], VIEWS[v][1], VIEWS[v][2])
			var ms := [1e9, 1e9]
			var draws := [0.0, 0.0]
			for r in 4: for i in 2:
				room.visible = i == 0
				await wait(10)
				for f in 24:
					await wait(1)
					ms[i] = minf(ms[i], RenderingServer.viewport_get_measured_render_time_gpu(vp))
				draws[i] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			room.visible = true
			expect(ms[0] - ms[1] < 2.5 and draws[0] - draws[1] < 350, "at %s o'clock, view %d: %.2f ms and %d draws of %.2f ms and %d (window %s)" % [h, v + 1, ms[0] - ms[1], draws[0] - draws[1], ms[0], draws[0], get_viewport().get_visible_rect().size])
	var build := 0.0
	var most := ""
	for s: Dictionary in load("res://src/house/rooms/living.gd").steps():
		var one: float = World.main.timings.get(s.name, 0.0)
		build += one
		most += "%s %.2f, " % [s.name, one]
	expect(build < 2.5, "building it took %.2f s (%s)" % [build, most.trim_suffix(", ")])


# =====================================================================  leaf
func leaf() -> void:
	print("leaf")
	var root := Node3D.new()
	root.position = Vector3(3.0, 5.0, 0.0)          # away from the furniture
	World.stage.add_child(root)
	Kit.solid(root, Vector3(4, 0.1, 4), Vector3(0, -0.05, 0), &"wood")
	# a door that opens to -z
	var door := Leaf.hinge(root, "Door", Vector3(-0.3, 0.1, 0), Vector3.UP, 110.0, 3.0)
	door.solid(Vector3(0.6, 0.6, 0.02), Vector3(0.3, 0.3, 0), &"wood")
	var heard := []
	door.opened.connect(func() -> void: heard.append("opened"))
	door.shut.connect(func() -> void: heard.append("shut"))
	door.open()
	var t0 := Engine.get_physics_frames()
	await door.arrived
	expect(is_equal_approx(door.amount, 1.0), "open() goes all the way: %.3f in %.2f s" % [door.amount, (Engine.get_physics_frames() - t0) / 60.0])
	await secs(0.2)
	expect((door.global_basis.x).dot(Vector3(0, 0, -1)) > 0.9, "110 degrees around +y opens towards -z: %s" % door.global_basis.x)
	expect(not door.is_physics_processing(), "a leaf at rest costs nothing")
	door.close()
	await door.arrived
	expect(door.amount == 0.0 and heard == ["opened", "shut"], "close() shuts it: %.3f %s" % [door.amount, heard])
	# a push from behind, and a magnet
	door.shove(root.global_position + Vector3(0.25, 0.4, 0), Vector3(0, 0, -1.0))
	await secs(1.5)
	expect(door.amount > 0.05 and door.last_touch == &"cat", "a shove opens it: %.2f" % door.amount)
	door.place(0.0)
	door.latch = 9.0
	door.shove(root.global_position + Vector3(0.25, 0.4, 0), Vector3(0, 0, -0.3))
	await secs(0.3)
	expect(door.amount == 0.0, "a latch holds against a small push")
	door.latch = 0.0
	# a drawer carries a loose thing
	var drawer := Leaf.slide(root, "Drawer", Vector3(0, 0.3, 1.0), Vector3(0, 0, -1), 0.4, 2.0)
	drawer.solid(Vector3(0.5, 0.02, 0.4), Vector3.ZERO, &"wood")
	drawer.solid(Vector3(0.5, 0.12, 0.02), Vector3(0, 0.05, -0.2), &"wood")
	drawer.solid(Vector3(0.5, 0.12, 0.02), Vector3(0, 0.05, 0.2), &"wood")
	var toy := RigidBody3D.new()
	toy.collision_layer = World.L_PROPS
	toy.collision_mask = World.SOLID | World.L_PROPS
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3.ONE * 0.06
	c.shape = b
	toy.add_child(c)
	toy.position = Vector3(0, 0.36, 1.0)
	root.add_child(toy)
	await secs(0.6)
	drawer.open()
	await drawer.arrived
	await secs(0.3)
	expect(is_equal_approx(drawer.amount, 1.0) and toy.position.z < 0.75 and toy.position.y > 0.3, "a drawer takes its things along: %s" % toy.position)
	# a lid that falls
	var lid := Leaf.hinge(root, "Lid", Vector3(1.0, 0.3, 0), Vector3.RIGHT, 80.0, 0.6)
	lid.solid(Vector3(0.3, 0.02, 0.3), Vector3(0, 0, -0.15), &"plastic")
	lid.falls = 14.0
	lid.open()
	await lid.arrived
	await secs(0.5)
	expect(lid.amount > 0.99, "a held lid stays open")
	lid.let_go()
	await secs(1.0)
	expect(lid.amount == 0.0, "and falls when it is let go")
	if World.cat:
		World.set_state(&"playing")
		# a door that closes against a cat pushes it softly and does not go through it
		door.place(1.0)
		await secs(0.1)
		var cat := World.cat as Cat
		cat.teleport(root.global_position + Vector3(0.05, 0.0, -0.2), 0.0)
		await secs(0.4)
		var from := cat.global_position
		door.close()
		await door.arrived
		await secs(0.3)
		expect(cat.rescues == 0 and cat.global_position.distance_to(from) < 0.7 and cat.global_position.y > root.global_position.y - 0.02, "a closing door is gentle: the cat moved %.2f m, door at %.2f" % [cat.global_position.distance_to(from), door.amount])
	root.queue_free()

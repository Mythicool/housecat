extends Bench
## Tests of the living room.   --part=leaf  doors, drawers and lids (furniture/leaf.gd)
func go() -> void:
	var part := World.arg("part", "all")
	if part in ["all", "leaf"]: await leaf()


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

extends Bench
## Boot the shipped house, then use the normal keys for Gerald's nose and head.

func go() -> void:
	expect(PropLooks._unknown.is_empty(), "no fallback meshes at boot, unknown kinds %s" % [PropLooks._unknown.keys()])
	var missing := {}
	for p in Props.all:
		if not PropKinds.LIST.has(p.kind): missing[p.kind] = true
	expect(missing.is_empty(), "no fallback physics at boot, unknown kinds %s" % [missing.keys()])
	if not expect(Porch.now != null and Porch.now.snowman != null and World.cat != null, "the cat and Gerald are here"): return
	World.set_state(&"playing")
	if World.sim: (World.sim as Sim).begin_life()
	await secs(0.3)
	var man := Porch.now.snowman
	if not expect(man.has_nose(), "Gerald starts with his head and carrot attached"): return
	var head := man.head
	var nose := man.nose
	var ball := _collision(head)
	var carrot := _collision(nose)
	expect(head.surf == &"snow" and not head.can_carry and head.look.box.size.x > 0.25, "packed snow head %s" % head.look.box.size)
	expect(ball != null and ball.shape is SphereShape3D and absf((ball.shape as SphereShape3D).radius - 0.135) < 0.015 and ball.position.distance_to(Vector3.UP * 0.135) < 0.01, "the head rolls about the middle of the face")
	expect(nose.can_carry and nose.surf == &"plant" and nose.look.box.size.x > 0.12 and nose.look.box.size.y < 0.04, "carryable carrot %s" % nose.look.box.size)
	expect(carrot != null and carrot.shape is CylinderShape3D and (carrot.shape as CylinderShape3D).height > 0.12 and absf(carrot.basis.y.x) > 0.99, "carrot collides along its length")
	var cat := World.cat as Cat
	cat.teleport(Snowman.AT + Vector3(0, 0.1, -0.73), PI)
	World.cam.yaw = PI
	World.cam.pitch = 0.2
	await secs(0.5)
	await press("use")
	await secs(1.2)
	if not expect(cat.holding == nose and nose.claimed_by == &"mouth" and not man.has_nose(), "use steals the carrot"): return

	# Keep the drop clear of Gerald's belly so the cat can bend down again.
	cat.teleport(Vector3(-5.95, 0.0, 6.0), PI)
	await secs(0.5)
	await press("mouth")
	await secs(0.6)
	expect(cat.holding == null and not nose.carried and nose.collision_layer == World.L_PROPS and nose.get_contact_count() > 0, "the carrot lands at %s" % nose.center())
	expect((cat.get_node("Mouth") as CatMouth).near == nose, "the mouth finds the loose carrot")
	await press("mouth")
	await secs(0.7)
	expect(cat.holding == nose and nose.claimed_by == &"mouth", "a tap picks the same carrot up again")

	# Thunder shakes the roof. Watch the head after it lands, not just while it spins in the air.
	Charms.me.unpack({"bells": ["shelf"], "worn": ["thunder"]})
	await press("charm")
	var bot := CatBot.new(self)
	var landed := await bot.until(func() -> bool: return not man.has_head() and head.center().y < 0.1 and head.get_contact_count() > 0, 4.0)
	if not expect(landed and head.collision_layer == World.L_PROPS and not head.freeze, "the loose head hits the boards at %s" % head.center()): return
	var start := head.center()
	var turn := head.global_basis.get_rotation_quaternion()
	await secs(0.3)
	var travel := (head.center() - start).slide(Vector3.UP).length()
	var angle := turn.angle_to(head.global_basis.get_rotation_quaternion())
	expect(travel > 0.08 and angle > 0.4 and absf(head.center().y - start.y) < 0.05, "the head rolls %.2f m and turns %.2f radians" % [travel, angle])


func _collision(p: Prop) -> CollisionShape3D:
	for child in p.get_children():
		if child is CollisionShape3D: return child
	return null

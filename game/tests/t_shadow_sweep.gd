extends Bench
## Compare masks on every window row. Run headless with --auto=t_shadow_sweep --mods=core.

func go() -> void:
	var s := RoomShadows.new()
	add_child(s)
	s.set_process(false)
	var rows := 0
	var same := true
	for to: Vector3 in [Vector3(1, 0.3, 1).normalized(), Vector3(-1, 0.6, -1).normalized()]:
		var old := 0
		var seeded := 0
		for w in s._windows:
			if (w.frame as Transform3D).basis.z.dot(to) > -0.01: continue
			for step in RoomShadows.STEPS:
				old |= s._shine(w, step, to)
				seeded = s._shine(w, step, to, seeded)
				same = same and old == seeded
				rows += 1
	expect(rows > 0 and same, "The accumulated masks match on every one of %d rows" % rows)

	# A single window sees all rooms on its first ray. Later sweeps see none.
	var light := DirectionalLight3D.new()
	add_child(light)
	s._windows.resize(1)
	s._windows[0] = {"frame": Transform3D.IDENTITY, "wide": 1.0, "sill": 0.5, "head": 2.0}
	for bit: int in s._boxes:
		s._boxes[bit] = [AABB(Vector3.ONE * -20.0, Vector3.ONE * 40.0)]
	light.rotation.y = PI
	s._ask(0, light)
	expect(s._row[0] == -1 and s.lit[0] == RoomShadows.ROOMS, "The initial leap completes the full sweep")
	light.rotation.y += 0.03
	s._ask(0, light)
	s._boxes.clear()
	expect(s._row[0] == 1 and s._found[0] == RoomShadows.ROOMS, "An ordinary sweep advances one row even when saturated")
	for step in RoomShadows.STEPS - 1:
		s._ask(0, light)
	expect(s._row[0] == -1 and s._before[0] == RoomShadows.ROOMS, "Saturated rows retain the current sweep's hits")
	for i in 2:
		light.rotation.y += 0.03
		for step in RoomShadows.STEPS:
			s._ask(0, light)
		expect(s.lit[0] == (RoomShadows.ROOMS if i == 0 else 0), "A missed room goes dark after two sweeps, round %d" % (i + 1))
	s._before[1] = RoomShadows.ROOMS
	s._found[1] = RoomShadows.ROOMS
	s._ask(1, light)
	expect(s._row[1] == -1 and s.lit[1] == 0, "A moon leap forgets stale hits immediately")

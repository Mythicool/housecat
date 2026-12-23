extends Bench
## The empty house by numbers, without pictures (use --rooms=none, or rugs and tubs stand on the measured floors): the light grids fit the plan, the cat can stand and walk everywhere, doors open when pushed, lamps switch.   tools/gd.sh 60 -- --auto=t_house --mods=core,gen,house
func go() -> void:
	_grids()
	await wait(3)
	_floors()
	_passages()
	await _doors()
	_lamps()


## bounce.gd and gi_core.gdshaderinc repeat the free space of every room. A changed plan must be changed there too.
func _grids() -> void:
	var core: String = (load("res://shaders/house/gi_core.gdshaderinc") as ShaderInclude).code
	var numbers := RegEx.create_from_string("vec4\\(([-0-9., ]+)\\)").search_all(core.substr(core.find("GI_RECT[8]"), 700))
	var cells := RegEx.create_from_string("vec3\\(([-0-9., ]+)\\)").search_all(core.substr(core.find("GI_GRID[8]"), 500))
	var rooms: Array[StringName] = [&"kitchen", &"utility", &"bath", &"office", &"hall", &"entry", &"living", &"bedroom"]
	for i in rooms.size():
		var want := Shell.inner_rect(rooms[i])
		if rooms[i] == &"entry": want = Rect2(want.position.x, -1.06, want.size.x, want.end.y + 1.06)      # reaches into the hall, there is no wall between them
		var a := Bounce.RECT[i]
		var n := numbers[i].get_string(1).split_floats(",")
		var b := Rect2(n[0], n[1], n[2] - n[0], n[3] - n[1])
		var g := cells[i].get_string(1).split_floats(",")
		expect(a.is_equal_approx(want) and absf(b.position.x - want.position.x) + absf(b.position.y - want.position.y) + absf(b.end.x - want.end.x) + absf(b.end.y - want.end.y) < 0.02
			and Bounce.GRID[i] == Vector3i(int(g[0]), int(g[1]), int(g[2])), "light grid of the %s" % rooms[i])


func _floors() -> void:
	for r: StringName in Plan.ROOMS:
		var c := Plan.center(r)
		var want := Mats.surf(Plan.FLOORS.get(r, &"oak_floor"))
		var hit := {}
		var size: Vector2 = (Plan.ROOMS[r] as Rect2).size
		for i in 49:                                  # somewhere between the mats and the furniture the floor is bare
			var q := c + Vector3((i % 7 - 3) * size.x * 0.13, 0, (i / 7 - 3) * size.y * 0.13)
			hit = World.ray(q + Vector3(0, 0.5, 0), q + Vector3(0, -0.5, 0))
			if not hit.is_empty() and (hit.collider as Node).name == "Floor_" + r: break
		expect(not hit.is_empty() and absf(hit.position.y) < 0.002 and World.surface(hit.collider, &"none") == want, "floor of the %s is %s" % [r, want])
		expect(not World.ray(c + Vector3(0, 1.0, 0), c + Vector3(0, 3.5, 0)).is_empty(), "ceiling of the %s" % r)


## A box of the size of a cat fits through every passage, and through no wall.
func _passages() -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.2, 0.3, 0.2)
	q.shape = s
	q.collision_mask = World.L_WORLD
	var space := World.stage.get_world_3d().direct_space_state
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		q.transform = Shell.frame(o) * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -0.16 if Shell.is_outer(o) else 0.0))      # the glass stands 16 cm deep in an outer wall
		if o.kind == "arch": expect(space.intersect_shape(q).is_empty(), "%s is open" % n)
		elif o.kind in ["window", "slider"]: expect(not space.intersect_shape(q).is_empty(), "%s is closed" % n)


func _doors() -> void:
	for n: StringName in World.house.doors:
		var d: Door = World.house.doors[n]
		d.close()
		await secs(1.2)
		var closed := d.openness()
		var o: Dictionary = Plan.OPENINGS[n]
		var f := Shell.frame(o)
		var way := f.basis.z * (1.0 if Plan.room_at(f * Vector3(0, 0, 0.3)) == o.into else -1.0)          # towards the room into which the door swings
		for i in 14:
			d.shove(f * Vector3(0, 0.15, 0), way * 2.0)
			await get_tree().physics_frame
		await secs(0.5)
		if d.locked: expect(d.openness() < 0.02, "%s stays locked" % n)
		else: expect(closed < 0.03 and d.openness() > 0.10, "%s: closed %.2f, after a push %.2f" % [n, closed, d.openness()])


func _lamps() -> void:
	var l: HouseLight = World.light
	World.clock.set_time(12.0)
	l._follow_clock(true)
	expect(not l.is_on(&"ceiling_living"), "the lamp of the living room is off at noon")
	World.clock.set_time(17.0)
	l._follow_clock(true)
	expect(l.is_on(&"ceiling_living") and l.is_on(&"street"), "the lamps are on at 17:00")
	l.automatic = false
	l.switch(&"ceiling_living", false)
	l._follow_clock(true)
	expect(not l.is_on(&"ceiling_living"), "a switched lamp stays off when the human has taken over")
	l.automatic = true

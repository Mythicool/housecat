extends "res://tests/under_bench.gd"
## The quiet end of the Under.
## --only=dunes (one can walk everywhere, through the sleeve, into the mitten), bounce, organ, rise, sun, keys (the same with the keys of a player), glide (how far the air carries), home, look (pictures, needs a window), cost (QUIET=1, on the good card)

var d: Node
var cat: Cat
var tricks: Array = []


func go() -> void:
	await there([&"dunes"])
	d = under.part(&"dunes")
	cat = World.cat
	if not expect(d != null, "the dunes are there"): return
	print("  built in %.0f ms, longest bite %.0f ms" % [under.build_ms.get(&"dunes", 0.0), under.bites.get(&"dunes", 0.0)])
	Bus.trick.connect(func(id: StringName, words: String, points: int, _at: Vector3) -> void: tricks.append([id, words, points]))
	for id: StringName in [&"dunes", &"bounce", &"organ", &"rise", &"sun", &"keys", &"glide", &"home"]: if wants(id): await call("_" + id)
	if World.arg("only").contains("look"): await _look()
	if World.arg("only").contains("cost"): await _cost()
	expect(cat.rescues == 0, "the cat was never lost (%d)" % cat.rescues)


# --- helpers ---

func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


func on_wool(x: float, z: float) -> Vector3: return Vector3(x, d.land.at(x, z) + 0.05, z)


## Walks along a line of places. Returns how many of them it reached.
func walk(line: Array, seconds := 6.0) -> int:
	var got := 0
	for q: Vector2 in line:
		var left := int(seconds * 60.0)
		cat.driver = func(c: Cat) -> void:
			var to := Vector3(q.x - c.global_position.x, 0, q.y - c.global_position.z)
			c.wish = to.limit_length(1.0)
		while left > 0 and Vector2(cat.global_position.x, cat.global_position.z).distance_to(q) > 0.25:
			await get_tree().physics_frame
			left -= 1
		if left <= 0:
			print("  stuck at %s on the way to %s" % [cat.global_position, q])
			break
		got += 1
	cat.driver = Callable()
	await ticks(5)
	return got


# --- parts ---

func _dunes() -> void:
	cat.teleport(on_wool(29.3, -6.6))
	await ticks(20)
	var up := [Vector2(29.3, -8.6), Vector2(29.2, -12.0), Vector2(29.9, -13.6), Vector2(29.4, -15.4), Vector2(26.6, -15.9), Vector2(25.3, -15.5), Vector2(28.4, -16.2), Vector2(29.9, -16.4)]
	expect(await walk(up) == up.size(), "over the edge of the blanket, up the western hill and down again")
	var way: Array = d.Land.SLEEVE.duplicate()
	way.reverse()
	way.pop_back()
	expect(await walk(way) == way.size(), "through the sleeve of the jumper")
	var roof := cat.ray(cat.global_position + Vector3.UP * 0.1, cat.global_position + Vector3.UP * 2.0)
	expect(not roof.is_empty(), "with a roof above it (%.2f m)" % (roof.position.y - cat.global_position.y if not roof.is_empty() else 0.0))
	cat.teleport(on_wool(34.9, -12.5))
	await ticks(20)
	expect(await walk([Vector2(36.6, -12.0), Vector2(37.7, -11.55)]) == 2, "into the mitten")
	roof = cat.ray(cat.global_position + Vector3.UP * 0.1, cat.global_position + Vector3.UP * 2.0)
	expect(not roof.is_empty(), "it is a cave")
	cat.teleport(on_wool(30.5, -6.9))
	await ticks(20)
	expect(await walk([Vector2(30.5, -9.0), Vector2(30.5, -11.0)]) == 2, "up to the cushion in the sun")
	expect(cat.floor_surf == &"fabric", "all of it is wool")


func _bounce() -> void:
	for row: Array in [["pompon", d.wear.top + Vector3(0, 3.0, 0), 5.0], ["hill", on_wool(24.9, -14.9) + Vector3(0, 3.0, 0), 2.5]]:
		d.wool._hit = 0.0
		cat.teleport(row[1])
		cat.leap.fall(Vector3.ZERO, 0.0)
		await ticks(3)
		cat.flop()
		var most := 0.0
		var sinks := 0.0          # it lands more than once, the first time is the hardest
		for i in 150:
			await get_tree().physics_frame
			most = maxf(most, cat.velocity.y)
			sinks = maxf(sinks, d.wool._hit)
		print("  %s: thrown up with %.1f m/s, swing of the wool %.3f" % [row[0], most, sinks])
		expect(sinks > 0.08, "the wool sinks in and swings")
		expect(most > row[2], "%s throws the cat up again" % row[0])


func _organ() -> void:
	var o: Node = d.organ
	cat.teleport(Vector3(33.2, o.work.base + 0.05, -23.36 + 0.33), 0.0)
	await ticks(30)
	expect(cat.is_on_floor() and cat.global_position.distance_to(o.work.taps[1]) < 0.6, "the cat stands before a tap (%s, tap %s)" % [cat.global_position, o.work.taps[1]])
	for want in [1, 2, 3, 4, 0]:
		(cat.get_node(^"Paw") as CatPaw).swat()
		await ticks(45)
		expect(o.open[1] == want, "a swat turns it to %d (%d)" % [want, o.open[1]])
	expect(o.warm_near > 0.8 and cat.wanted_look("puff") > 0.1 and CatSounds.content > 0.5, "it is warm: %.2f, fur %.2f, purr %.2f" % [o.warm_near, cat.wanted_look("puff"), CatSounds.content])
	for i in 4: while o.open[i] != [2, 1, 3, 1][i]: o.turn(i)
	await ticks(5)
	print("  tones %s" % [o.open])
	expect(tricks.any(func(t: Array) -> bool: return t[0] == &"pipe_chord"), "four open taps with different tones are a chord")
	cat.teleport(o.work.horn + Vector3(0, -0.5, 0.75), 0.0)
	await ticks(20)
	cat.meow()
	await ticks(30)
	expect(tricks.any(func(t: Array) -> bool: return t[0] == &"lint_geyser") and cat.wanted_look("puff") == 1.0, "a meow into the horn: %s, fur %.1f" % [tricks, cat.wanted_look("puff")])
	expect(cat.global_position.distance_to(o.work.horn) > 1.0, "and the cat is blown away (%.1f m)" % cat.global_position.distance_to(o.work.horn))
	await ticks(200)
	expect(o.is_in_group(&"under_blow") and not o._puff.visible, "the cloud is gone, and the sneeze knows the pipes")
	o.blown(o.work.horn + Vector3(0, 0, 1.5), Vector3(0, 0, -1), 1.0)
	await ticks(20)
	expect(o._puff.visible and o.voice._bend > 0.5 and o.voice._pitch[3] < 1.05, "a sneeze: a ring of steam and the deepest tone (%.2f)" % o.voice._pitch[3])
	await ticks(420)
	expect(cat.wanted_look("puff") < 0.5, "after ten seconds it is a cat again (%.2f)" % cat.wanted_look("puff"))


func _rise() -> void:
	var o: Node = d.organ
	for i in 4:
		o.open.fill(0)
		o.open[i] = 4
		await ticks(230)
		cat.teleport(o.plume.spots[i] + Vector3(0.3, 0.12, 0.2))
		await ticks(20)
		expect(cat.mode == Cat.Mode.GROUND, "who only walks through stays on the floor")
		cat.leap.fall(Vector3.ZERO, 2.6)
		var t := 0
		while cat.global_position.y < 14.6 and t < 900:
			await get_tree().physics_frame
			t += 1
		print("  column %d: %.1f m high after %.1f s, %.2f m from its middle" % [i + 1, cat.global_position.y, t / 60.0, Vector2(cat.global_position.x - o.plume.spots[i].x, cat.global_position.z - o.plume.spots[i].z).length()])
		expect(cat.global_position.y > 14.5 and t < 600, "it carries the cat up")
		cat.floating.hop_off()
		var low := 99.0
		for k in 200:
			await get_tree().physics_frame
			low = minf(low, cat.global_position.y)
		print("  let go: down to %.1f m, then mode %d" % [low, cat.mode])
		expect(o.plume.carries >= 0, "and the air takes it again")


func _sun() -> void:
	var p: Vector3 = d.sun_place()
	var nest := d.rest.get_node(^"Cushion") as MeshInstance3D
	var hills := under.zone(&"dunes").get_node(^"Hills") as MeshInstance3D
	var rounds: PackedVector2Array = nest.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var bindings: PackedVector2Array = hills.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	expect(rounds.count(Vector2.ZERO) == rounds.size() and bindings.has(Vector2(6, 0)),
		"the crochet is whole and the jumper still has its dropped stitch")
	var body := d.rest.get_node(^"CushionBody").get_child(0) as CollisionShape3D
	var shape := body.shape as ConcavePolygonShape3D
	expect(shape.get_faces().size() == nest.mesh.get_faces().size(), "only the cushion rounds carry the cat")
	# is it really in the sun? The way back to the crack
	var sky := p - Vector3(-0.35, -1.0, 0.55) * (24.0 - p.y)
	expect(absf(sky.z + 22.4) < 0.2 and sky.x > 27.6 and sky.x < 44.4, "the light of the crack falls on it (%s)" % sky)
	cat.teleport(p + Vector3(0.0, 0.1, 0.35))
	await ticks(30)
	if AudioServer.get_bus_index(&"Effects") < 0:          # in a test without sound nobody has made the bus
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Effects")
	var before := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Effects"))
	expect(cat.do_verb(d.rest._nest.verb, d.rest._nest), "it lies down")
	await ticks(420)
	print("  %.1f s, pose %s, calm %.2f, the hall %.1f dB softer" % [d.rest.since, cat.pose, d.rest.calm, before - AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Effects"))])
	expect(d.is_loafing(), "it loafs")
	expect(before - AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Effects")) > 6.0, "and the hall gets quiet")
	if World.arg("views").contains("sun"):
		await sheet("sun_nest", [[p + Vector3(1.23, 0.49, 0.48), p + Vector3.UP * 0.08, 54.0],
			[p + Vector3(0.41, 1.69, 0.74), p, 55.0],
			[p + Vector3(0.62, -0.22, 1.36), p + Vector3(0.25, -0.095, 0.64), 45.0],
			[p + Vector3(-1.32, 0.10, 0.98), p + Vector3(-0.47, 0.04, 0.42), 50.0]], 2, 740)
		game_view()
	cat.acts.stop()
	cat.teleport(on_wool(27.0, -9.0))
	await ticks(180)
	expect(not d.is_loafing() and is_equal_approx(before, AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Effects"))), "and everything is as loud as before")


## What a player does: paw at a tap, jump into the air, use at the cushion.
func _keys() -> void:
	var o: Node = d.organ
	cat.teleport(Vector3(33.2, o.work.base + 0.05, -23.03), 0.0)
	await ticks(30)
	for i in 2:
		await press("paw")
		await ticks(50)
	expect(o.open[1] == 2, "two taps of the paw key: %d quarters" % o.open[1])
	await ticks(60)
	cat.teleport(o.plume.spots[1] + Vector3(0.2, 0.12, 0.2), PI)
	await ticks(30)
	await press("jump")
	await ticks(200)
	expect(cat.mode == Cat.Mode.FLOAT and cat.global_position.y > 4.0, "the jump key and the air has it (mode %d, %.1f m)" % [cat.mode, cat.global_position.y])
	await press("jump")
	await ticks(20)
	expect(cat.mode != Cat.Mode.FLOAT, "the jump key lets go (mode %d)" % cat.mode)
	cat.teleport(d.sun_place() + Vector3(0.1, 0.15, 0.55), 0.0)
	await ticks(30)
	await press("use")
	await ticks(400)
	expect(d.is_loafing(), "the use key and it sleeps in the sun (%s)" % cat.pose)


## From the top of each column with full stick towards the thing it is meant for.
func _glide() -> void:
	var o: Node = d.organ
	for row: Array in [[0, Vector2(23.0, 0.0), "overlook"], [2, Vector2(36.0, 0.0), "spire"], [3, Vector2(45.0, -5.0), "cliffs"]]:
		o.open.fill(0)
		o.open[row[0]] = 4
		await ticks(230)
		var at: Vector3 = o.plume.spots[row[0]]
		cat.teleport(at + Vector3(0, 13.8, 0))
		cat.leap.fall(Vector3.ZERO, 0.0)
		await ticks(90)
		var to: Vector2 = (row[1] - Vector2(at.x, at.z)).normalized()
		cat.camera.yaw = atan2(-to.x, -to.y)
		hold("forward")
		var high := cat.global_position.y
		var t := 0
		while not cat.is_on_floor() and t < 500:
			await get_tree().physics_frame
			t += 1
		release("forward")
		var p := cat.global_position
		print("  %s: from %.1f m, down at %s after %.1f s, %.1f m on the way" % [row[2], high, p, t / 60.0, Vector2(p.x - at.x, p.z - at.z).dot(to)])
		expect(Vector2(p.x - at.x, p.z - at.z).dot(to) > 4.0, "the air gives it a push")
		await ticks(30)


func _home() -> void:
	var o: Node = d.organ
	o.open.fill(4)
	await ticks(200)
	cat.teleport(o.plume.spots[1] + Vector3.UP * 3.0)
	cat.leap.fall(Vector3.ZERO, 0.0)
	await ticks(20)
	expect(cat.mode == Cat.Mode.FLOAT, "the cat floats")
	await home()
	expect(cat.mode != Cat.Mode.FLOAT and cat.wanted_look("puff") <= 0.0 and CatSounds.content < 0.0, "at home nothing of it is left: mode %d, %.1f, %.1f" % [cat.mode, cat.wanted_look("puff"), CatSounds.content])
	await under.enter(&"test")
	expect(o.open == PackedInt32Array([0, 0, 0, 0]), "and the taps are shut at the next visit")


func _fringe() -> void:
	var strip := under.zone(&"dunes").get_node(^"TasselShade") as MeshInstance3D
	expect(strip.mesh.get_surface_count() == 1 and strip.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"one shadow strip shared by all the tassels")
	var faces: PackedVector3Array = strip.mesh.get_faces()
	var down := 0
	for i in range(0, faces.size(), 3):
		var normal := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i])
		if normal.y <= 0.0: down += 1
	expect(not faces.is_empty() and down == 0, "all %d contact triangles face up" % (faces.size() / 3))
	var clothes := under.zone(&"dunes").get_node(^"Clothes") as MeshInstance3D
	var data := clothes.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var lowest := PackedFloat32Array()
	lowest.resize(46)
	lowest.fill(INF)
	var heights := {}
	for j in points.size():
		var p := points[j]
		if p.z < -8.65 or p.y > 0.68 or marks[j].x != 7.0: continue
		var i := roundi((p.x - 23.4) / 0.42)
		if i < 0 or i >= lowest.size(): continue
		var floor_y: float = d.Wear.boards(Vector2(p.x, p.z), heights)
		lowest[i] = minf(lowest[i], p.y - floor_y)
	var missing := 0
	var worst := 0.0
	for gap in lowest:
		if absf(gap) > 0.006: missing += 1
		if is_finite(gap): worst = maxf(worst, absf(gap))
	expect(missing == 0, "%d of 46 tassels reach the dusty floor, largest difference %.1f mm" % [46 - missing, worst * 1000])


func _tails() -> void:
	var views := []
	var seats: PackedVector3Array = d.wool.mat.get_shader_parameter("yarn_seats")
	var shade := d.wool.mat.get_shader_parameter("yarn_shade") as Texture2D
	if not expect(shade != null and seats.size() == d.BALLS.size(), "one loose yarn shadow for both scales"): return
	var ink := shade.get_image()
	for row: Array in d.BALLS:
		var here: Vector2 = row[0]
		var times: float = row[1]
		var ball: StaticBody3D
		for child in under.zone(&"dunes").get_children():
			if child is StaticBody3D and here.distance_to(Vector2(child.position.x, child.position.z)) < 0.001:
				ball = child
				break
		if not expect(ball != null, "a ball stands at %s" % here): continue
		var mesh := (ball.get_node(^"Looks") as MeshInstance3D).mesh as ArrayMesh
		var source: ArrayMesh = d.Giant.look(&"yarn_ball", times, {"color": row[2], "dust": 0.4}).mesh
		var error := 0.0
		var low := INF
		var high := -INF
		var moved := 0
		var contacts := 0
		var shaded := 0
		var seat := seats[views.size() / 2]
		for s in mesh.get_surface_count():
			var v: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var old: PackedVector3Array = source.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for i in old.size():
				if old[i].distance_to(Vector3.UP * times * 0.038) <= times * 0.040:
					error = maxf(error, old[i].distance_to(v[i]))
				if old[i].x <= times * 0.057: continue
				var p := ball.transform * v[i]
				var grid: Vector2 = (Vector2(p.x, p.z) - d.Land.FROM) / d.Land.CELL
				var tile := Vector2i(grid.floor())
				var a: Vector3 = d.land._point(tile.x + 1, tile.y)
				var b: Vector3 = d.land._point(tile.x, tile.y + 1)
				if grid.x - tile.x + grid.y - tile.y > 1.0: tile += Vector2i.ONE
				var plane := Plane(a, b, d.land._point(tile.x, tile.y))
				var height := plane.distance_to(p) / plane.normal.y
				low = minf(low, height)
				high = maxf(high, height)
				if absf(old[i].y - v[i].y) > 0.001: moved += 1
				if height < 0.00043 * times:
					contacts += 1
					var uv := Vector2(p.x - seat.x, p.z - seat.y) * seat.z
					if Rect2(Vector2.ZERO, Vector2.ONE).has_point(uv) and ink.get_pixelv(Vector2i(uv * Vector2(ink.get_size()))).a > 0.12:
						shaded += 1
		expect(mesh != source and error < 0.0001, "the winding keeps its shape and the prop is still shared elsewhere")
		expect(moved > 100 and absf(low) < 0.001 and high < 0.0033 * times,
			"%d trail vertices follow the wool, %.1f to %.1f mm above it" % [moved, low * 1000, high * 1000])
		expect(contacts > 20 and shaded >= contacts * 0.85, "%d of %d low points shade the actual blanket" % [shaded, contacts])
		var at := ball.transform * (Vector3(0.078, 0, 0.022) * times)
		at.y = d.land.at(at.x, at.z)
		views.append([at + Vector3(0.12, 1.02, 0.48), at, 49.0])
		views.append([at + Vector3(-0.24, 0.23, 0.48), at, 45.0])
	if views.size() == 4: await sheet("loose_ends", views, 2, 740)


func _ladder() -> void:
	var clothes := under.zone(&"dunes").get_node(^"Clothes") as MeshInstance3D
	var data := clothes.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var rows := {}
	var neck: Vector2 = d.Land.NECK.normalized()
	var across := Vector2(-neck.y, neck.x)
	var damage := 0
	for i in points.size():
		if marks[i].x == 6.0: damage += 1
		if marks[i].x != 7.0: continue
		var v := points[i]
		var q: Vector2 = Vector2(v.x, v.z) - d.Land.JUMPER
		var col := q.dot(across) / 0.08
		var row := floori(-q.dot(neck) / 0.064)
		if col < 5.4 or col > 7.6 or row < 4 or row >= 29: continue
		var mask: int = rows.get(row, 0)
		if v.y < d.land.at(v.x, v.z) - 0.01:
			if col < 6.0: mask |= 1
			if col > 7.0: mask |= 2
		if absf(col - 6.5) < 0.16: mask |= 4
		rows[row] = mask
	expect(damage == 0 and rows.values().count(7) == 25, "one ladder, %d threads anchored on both sides" % rows.values().count(7))


func _edges() -> void:
	var at: Transform3D = d._pillow()
	var tag: Vector3 = at * d._label(0.5, 0.22)
	var clearance := INF
	for i in 13:
		for j in 33:
			var p: Vector3 = at * d._label(i / 12.0, j / 32.0)
			clearance = minf(clearance, p.y - float(d.land.at(p.x, p.z)))
	expect(clearance > 0.01, "linen tag %.1f mm above the blanket" % (clearance * 1000.0))
	await sheet("tab", [[tag + at.basis * Vector3(0.06, 0.38, 0.32), tag, 44.0],
		[tag + at.basis * Vector3(0.26, 0.04, 0.54), tag, 46.0],
		[tag + at.basis * Vector3(-0.62, 0.23, 0.36), tag, 50.0],
		[at * Vector3(1.42, 0.68, 2.13), at * Vector3(0.0, 0.06, 0.33), 54.0]], 2, 690)
	var bed: Vector3 = d.sun_place()
	var clothes := under.zone(&"dunes").get_node(^"Clothes") as MeshInstance3D
	var data := clothes.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var count := 0
	var high := -INF
	for i in points.size():
		var point := points[i]
		var q := point - bed
		if marks[i].x != 0.0 or absf(Vector2(q.x, q.z).length() - 0.26) > 0.01: continue
		count += 1
		high = maxf(high, point.y - float(d.land.at(point.x, point.z)))
	expect(count == d.Rest.LOOPS + 1 and high < -0.01, "bed lining reaches %.1f mm inside the hill at its shallowest" % (-high * 1000.0))
	var views := []
	for a: float in [0.75, 1.26, 1.70, 2.25]:
		var towards := Vector3(cos(a), 0.0, sin(a))
		var eye := bed + towards * 1.44
		eye.y = d.land.at(eye.x, eye.z) + 0.24
		views.append([eye, bed + towards * 0.54 - Vector3.UP * 0.24, 57.0])
	await sheet("below", views, 2, 650)


func _look() -> void:
	await wait(60)
	var l := func(x: float, z: float, y: float) -> Vector3: return Vector3(x, d.land.at(x, z) + y, z)
	if World.arg("views") == "knitting":
		await _edges()
		_fringe()
		await _tails()
		var stops := []
		var sticks := []
		for n: Array in d.Wear.NEEDLES:
			var ends: Array = d._needle(n)
			var stop: Vector3 = ends[0]
			var point: Vector3 = ends[1]
			var out := (stop - point).normalized()
			var right := out.cross(Vector3.UP).normalized()
			var index := stops.size() / 2
			var centre: Vector3 = d._ball(index)
			var radius := 0.038 * float(d.BALLS[index][1])
			var inset := radius - centre.distance_to(Geometry3D.get_closest_point_to_segment(centre, stop, point))
			expect(inset > 0.055, "needle %d sits %.1f mm inside the winding" % [index + 1, inset * 1000.0])
			stops.append([stop + out * 0.49 + right * 0.25, stop, 40.0])
			stops.append([stop + right * 0.59 + Vector3.UP * 0.17, stop - out * 0.24, 52.0])
			sticks.append([stop + right * 1.35 - out * 0.71, stop.lerp(point, 0.40), 62.0])
			sticks.append([point + right * 1.06 + Vector3.UP * 0.71, point + out * 0.31, 53.0])
		await sheet("needle_ends", stops, 2, 740)
		await sheet("needle_wool", sticks, 2, 740)
		var red: Vector3 = l.call(27.6, -9.6, 0.45)
		var gold: Vector3 = l.call(31.6, -8.3, 0.36)
		var pillow: Vector3 = l.call(32.9, -9.8, 0.36)
		await sheet("knitting", [[red + Vector3(1.15, 0.08, 0.79), red, 60.0],
			[gold + Vector3(-0.93, 0.12, 0.66), gold, 58.0],
			[pillow + Vector3(-0.98, 0.45, 1.66), pillow, 57.0],
			[l.call(30.2, -6.72, 0.28), l.call(30.3, -8.2, 0.17), 57.0]], 2, 740)
		await sheet("sewing", [[pillow + Vector3(1.48, 0.09, 0.86), pillow + Vector3(0.81, 0, 0.21), 49.0],
			[pillow + Vector3(0.24, 0.83, 1.46), pillow + Vector3(0.12, 0.18, 0.71), 51.0],
			[Vector3(30.2, 0.75, -6.24), l.call(30.27, -7.15, 0.03), 50.0],
			[Vector3(31.56, 0.76, -6.42), l.call(31.86, -7.15, 0.02), 50.0]], 2, 740)
		return
	if World.arg("views") == "" or World.arg("views").contains("a"):
		await sheet("dunes_a", [[Vector3(27.0, 5.5, -1.5), Vector3(32.5, 1.5, -15.0), 62.0], [Vector3(35.0, 14.0, -5.0), Vector3(33.0, 1.0, -17.0), 70.0],
			[l.call(28.4, -6.9, 0.32), l.call(31.0, -13.0, 0.5), 60.0], [l.call(29.4, -16.6, 0.32), l.call(32.0, -14.9, 0.5), 60.0]])
	if World.arg("views") == "" or World.arg("views").contains("b"):
		await sheet("dunes_b", [[l.call(34.8, -12.7, 0.35), l.call(37.6, -11.6, 0.5), 60.0], [l.call(28.6, -16.4, 0.5), Vector3(26.2, 3.0, -18.7), 65.0],
			[l.call(24.4, -11.6, 0.5), l.call(24.6, -14.6, 0.4), 60.0], [l.call(26.2, -6.7, 0.25), l.call(26.8, -8.2, 0.1), 50.0]])
	if World.arg("views") == "" or World.arg("views").contains("e"):
		_ladder()
		var j := func(col: float, row: float, y: float) -> Vector3:
			var q: Vector2 = d.Land.JUMPER + Vector2(-d.Land.NECK.y, d.Land.NECK.x) * col * 0.08 - d.Land.NECK * row * 0.064
			return l.call(q.x, q.y, y)
		await sheet("unravel", [[j.call(9.4, 20.0, 0.39), j.call(6.5, 17.0, 0.0), 53.0],
			[j.call(5.2, 9.0, 0.24), j.call(6.5, 12.5, 0.0), 51.0],
			[j.call(-11.0, 19.9, 0.62), j.call(-8.5, 17.0, 0.0), 59.0],
			[j.call(-8.0, 37.0, 0.75), j.call(-11.25, 31.5, 0.0), 53.0]], 2, 700)
		await sheet("dunes_e", [[j.call(-5.0, 46.0, 0.9), j.call(-5.0, 18.0, 0.0), 60.0], [j.call(-8.0, 30.0, 0.32), j.call(-8.5, 17.0, 0.0), 55.0], [j.call(6.5, 38.0, 0.40), j.call(6.5, 18.0, 0.0), 55.0], [l.call(29.0, -15.6, 0.3), l.call(32.0, -14.9, 0.5), 60.0]])
	if World.arg("views") == "" or World.arg("views").contains("f"):
		cat.teleport(on_wool(30.6, -16.9))
		await ticks(20)
		await walk([Vector2(28.4, -16.2), Vector2(26.9, -15.9)])
		look(l.call(28.6, -15.3, 0.55), l.call(27.7, -16.1, 0.0), 50.0)
		await wait(10)
		var list: Array[Image] = [await picture(800)]
		look(l.call(40.2, -20.6, 0.5), d.organ.work.horn + Vector3(0, 0.2, 0.4), 60.0)
		await wait(20)
		for cloud: float in [0.0, 1.0]:
			d.organ._blow(d.organ.work.horn, Vector3(0, 0, 1), cloud)
			await ticks(38)
			list.append(await picture(800))
		d.wool.fell(l.call(28.4, -16.2, 0.0), 7.0)
		look(l.call(29.6, -15.6, 0.4), l.call(28.4, -16.2, 0.0), 55.0)
		await ticks(3)
		list.append(await picture(800))
		paste("dunes_f", list)
	if World.arg("views") == "" or World.arg("views").contains("c"):
		d.organ.open = PackedInt32Array([2, 3, 4, 1])
		await secs(4.0)
		var tap: Vector3 = d.organ.work.taps[2]
		var bell: Vector3 = d.organ.work.horn
		var vent: Vector3 = d.organ.work.nozzles[1]
		await sheet("organ_detail", [[tap + Vector3(-0.16, 0.33, 1.03), tap + Vector3(0, 0.19, 0), 46.0],
			[bell + Vector3(0.15, 0.33, 1.67), bell, 49.0],
			[vent + Vector3(-0.61, 1.07, 0.82), vent, 55.0],
			[Vector3(29.92, tap.y + 1.2, -22.81), Vector3(29.2, tap.y + 1.35, -24.1), 50.0]], 2, 800)
		var vents := []
		for at: Vector3 in d.organ.work.nozzles:
			vents.append([at + Vector3(0.63, 1.29, -0.36), at, 57.0])
		await sheet("organ_vents", vents, 2, 640)
		var rims := []
		var sockets := []
		for at: Vector3 in d.organ.work.nozzles:
			rims.append([at + Vector3(-0.83, 0.35, 0.84), at, 60.0])
			sockets.append([l.call(at.x - 0.58, at.z + 1.09, 0.26), at - Vector3.UP * 0.08, 51.0])
			var gap := INF
			var bite := INF
			var clear := INF
			for j in 48:
				var dir := Vector2.from_angle(j * TAU / 48.0)
				var offset := dir * 0.61
				gap = minf(gap, at.y + 0.08 - float(d.land.at(at.x + offset.x, at.z + offset.y)))
				var foot: Vector2 = dir * d.organ.work.SOCKET_RADIUS
				bite = minf(bite, d.land.at(at.x + foot.x, at.z + foot.y) - at.y - d.organ.work.SOCKET_BOTTOM)
				for radius: float in [0.0, 0.075, 0.15, 0.225, 0.30]:
					var wool: float = d.land.at(at.x + dir.x * radius, at.z + dir.y * radius)
					clear = minf(clear, at.y + d.organ.work.LAMP_Y - wool)
			expect(gap > 0.02, "wool below the vent rim by at least %.0f mm" % (gap * 1000))
			expect(bite > 0.02 and clear > 0.005, "socket buried %.0f mm, lamp clear of wool by %.0f mm" % [bite * 1000, clear * 1000])
		await sheet("organ_rims", rims, 2, 640)
		await sheet("organ_sockets", sockets, 2, 720)
		await sheet("dunes_c", [[Vector3(33.5, 4.0, -17.6), Vector3(35.0, 4.5, -24.0), 70.0], [l.call(32.2, -22.3, 0.30), l.call(33.6, -23.5, 0.35), 60.0], [l.call(40.6, -21.6, 0.35), Vector3(41.3, 2.3, -23.0), 60.0], [Vector3(28.0, 3.0, -4.5), Vector3(33.5, 5.5, -18.0), 75.0]])
	if World.arg("views") == "" or World.arg("views").contains("d"):
		var p: Vector3 = d.sun_place()
		cat.teleport(p + Vector3(0.0, 0.1, 0.35))
		await ticks(20)
		cat.do_verb(d.rest._nest.verb, d.rest._nest)
		await secs(5.0)
		await sheet("dunes_d", [[p + Vector3(0.9, 0.55, 1.1), p + Vector3(0, 0.1, 0), 45.0], [p + Vector3(-2.2, 0.9, 2.2), p + Vector3(0.2, 0.2, 0), 60.0], [Vector3(36.0, 14.0, -5.5), Vector3(33.0, 1.0, -16.5), 72.0], [Vector3(27.0, 5.5, -1.5), Vector3(32.5, 1.5, -15.0), 62.0]])


func _cost() -> void:
	d.organ.open.fill(4)          # with all the steam there is
	await secs(4.0)
	for v: Array in [["over the dunes", Vector3(27.0, 5.5, -1.5), Vector3(32.5, 1.5, -15.0)], ["in the wool", on_wool(28.6, -8.0) + Vector3(0, 0.3, 0), on_wool(31.0, -13.0)], ["in a column", Vector3(24.4, 4.0, -11.9), Vector3(42.0, 5.0, -10.4)], ["along the organ", Vector3(29.0, 2.2, -21.0), Vector3(40.0, 2.4, -24.0)]]:
		look(v[1], v[2])
		await wait(40)
		await perf(v[0], 4.0)
	print("  scripts of the dunes: %.3f ms" % (d.cost_usec / 1000.0))

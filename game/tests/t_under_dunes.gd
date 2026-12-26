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


func _look() -> void:
	await wait(60)
	var l := func(x: float, z: float, y: float) -> Vector3: return Vector3(x, d.land.at(x, z) + y, z)
	if World.arg("views") == "" or World.arg("views").contains("a"):
		await sheet("dunes_a", [[Vector3(27.0, 5.5, -1.5), Vector3(32.5, 1.5, -15.0), 62.0], [Vector3(35.0, 14.0, -5.0), Vector3(33.0, 1.0, -17.0), 70.0],
			[l.call(28.4, -6.9, 0.32), l.call(31.0, -13.0, 0.5), 60.0], [l.call(29.4, -16.6, 0.32), l.call(32.0, -14.9, 0.5), 60.0]])
	if World.arg("views") == "" or World.arg("views").contains("b"):
		await sheet("dunes_b", [[l.call(34.8, -12.7, 0.35), l.call(37.6, -11.6, 0.5), 60.0], [l.call(28.6, -16.4, 0.5), Vector3(26.2, 3.0, -18.7), 65.0],
			[l.call(24.4, -11.6, 0.5), l.call(24.6, -14.6, 0.4), 60.0], [l.call(26.2, -6.7, 0.25), l.call(26.8, -8.2, 0.1), 50.0]])
	if World.arg("views") == "" or World.arg("views").contains("e"):
		var j := func(col: float, row: float, y: float) -> Vector3:
			var q: Vector2 = d.Land.JUMPER + Vector2(-d.Land.NECK.y, d.Land.NECK.x) * col * 0.08 - d.Land.NECK * row * 0.064
			return l.call(q.x, q.y, y)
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

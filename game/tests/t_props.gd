extends CatBench
## Loose things: calm at the start, falling, breaking, paw and mouth.   TAG=props bash tools/gd.sh 100 --audio-driver Dummy --resolution 640x360 -- --auto=t_props --mods=core,gen,house,props,cat   --only=calm,fall,push,play,land,looks   The parts do not need each other: run them side by side.   --only=cost alone, nothing else may run.

var _table_edge := Vector3.INF


func go() -> void:
	var only := World.arg("only", "calm,fall").split(",")
	if only.has("calm"): await _calm()
	if only.has("fall"): await _fall()
	if only.has("looks"): await _looks()
	if only.has("push"): await _push()
	if only.has("play"): await _play()
	if only.has("land"): await _land()
	if only.has("cost"): await _cost()


func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


## Everything in the rooms stands still, also after it was woken up. Whatever moves hangs in the air, or stands inside of something.
func _calm() -> void:
	await ticks(30)
	var awake := Props.all.filter(func(p: Prop) -> bool: return not p.sleeping and not p.freeze).size()
	expect(awake <= 3, "%d of %d things are awake at the start" % [awake, Props.all.size()])
	var from := {}
	for p in Props.all:
		from[p] = p.global_transform
		if not p.freeze: p.sleeping = false
	await ticks(150)
	var bad := {}
	var worst := 0.0
	for p: Prop in from:
		if not is_instance_valid(p):
			bad["broken"] = bad.get("broken", 0) + 1
			continue
		var way := p.global_position.distance_to((from[p] as Transform3D).origin)
		worst = maxf(worst, way)
		if way > 0.012 or p.global_basis.y.dot((from[p] as Transform3D).basis.y) < 0.985:
			var key := "%s in %s" % [p.kind, p.room]
			if not bad.has(key): bad[key] = "%.3f m, from %.2f %.2f %.2f to %.2f %.2f %.2f" % [way, from[p].origin.x, from[p].origin.y, from[p].origin.z, p.global_position.x, p.global_position.y, p.global_position.z]
	expect(bad.is_empty(), "woken up, everything stays where it is, %d kinds do not (farthest %.2f m)" % [bad.size(), worst])
	for k: String in bad: print("        ", k, ": ", bad[k])
	awake = Props.all.filter(func(p: Prop) -> bool: return not p.sleeping and not p.freeze).size()
	expect(awake < 12, "%d things are still awake after 2.5 s" % awake)
	for p in Props.all:
		if not p.sleeping and not p.freeze and World.args.has("long"): print("        awake: ", p.kind, " ", p.room, " ", p.linear_velocity.length(), " ", p.angular_velocity.length())


## Every kind falls from 90 cm onto wood.
func _fall() -> void:
	var list := []
	var i := 0
	for kind: StringName in PropKinds.LIST:
		var p := Props.make(kind, Kit.put(-1.0 + (i % 5) * 0.4, 0.95, -0.4 + (i / 5 % 4) * 0.4), {}, false)
		list.append(p)
		i += 1
		if i % 20 == 0:
			await ticks(100)
			_look_at_fallen(list)
			for q: Variant in list:
				if is_instance_valid(q): (q as Prop).queue_free()
			list.clear()
	await ticks(100)
	_look_at_fallen(list)


func _look_at_fallen(list: Array) -> void:
	var lost := []
	var broke := []
	for q: Variant in list:
		if not is_instance_valid(q): continue
		var p := q as Prop
		if p.is_broken: broke.append(p.kind)
		elif p.global_position.y < -0.03 or p.global_position.length() > 9.0 or p.linear_velocity.length() > 1.5: lost.append("%s at %s, %.1f m/s" % [p.kind, p.global_position, p.linear_velocity.length()])
	expect(lost.is_empty(), "%d kinds fell, nothing is lost %s. Broken: %s" % [list.size(), lost, broke])


## All kinds on a table, 15 in one picture, as the rooms ask for them.
func _looks() -> void:
	World.clock.set_time(13.0)
	var k := Kit.new()
	k.box(Vector3(1.9, 0.03, 1.0), Vector3(-3.0, 1.485, 1.6), "oak")
	k.build(World.stage, "Table")
	Kit.solid(World.stage, Vector3(1.9, 0.03, 1.0), Vector3(-3.0, 1.485, 1.6), &"wood")
	var options := {}
	for l: Dictionary in Plan.loose:
		if not options.has(l.kind) or l.options.size() > options[l.kind].size(): options[l.kind] = l.options
	var kinds := options.keys()
	kinds.sort()
	if World.arg("kinds") != "": kinds = World.arg("kinds").split(",")
	var pictures: Array[Image] = []
	for page in ceili(kinds.size() / 15.0):
		var list: Array[Prop] = []
		for i in mini(15, kinds.size() - page * 15):
			var kind := StringName(kinds[page * 15 + i])
			var o: Dictionary = options.get(kind, {}).duplicate()
			o.erase("hanging")
			list.append(Props.make(kind, Kit.put(-3.0 + (i % 5 - 2) * 0.36, 1.503, 1.6 + (i / 5 - 1) * 0.30, 25), o, false))
		look(Vector3(-3.0, 2.28, 2.75), Vector3(-3.0, 1.52, 1.62), 46.0)
		await wait(50)
		pictures.append(await picture(960))
		for p in list:
			Props.all.erase(p)
			p.queue_free()
	for i in ceili(pictures.size() / 2.0): paste("looks_%d" % i, pictures.slice(i * 2, i * 2 + 2), 1)
	expect(true, "%d kinds in %d pictures: %s" % [kinds.size(), pictures.size(), ", ".join(kinds)])


## The edge of the coffee table, cleared.
func _edge() -> Vector3:
	World.set_state(&"playing")
	if _table_edge == Vector3.INF: _table_edge = load("res://tests/prop_film.gd")._table()          # it is found by a mug that is gone afterwards
	var edge := _table_edge
	for q in Props.near(edge, 0.6): q.queue_free()
	await ticks(3)
	Props.all = Props.all.filter(func(q: Variant) -> bool: return is_instance_valid(q))
	return edge


## The real key: twenty things are pushed over the edge of the coffee table.
func _push() -> void:
	var cat: Cat = World.cat
	var paw: CatPaw = cat.get_node("Paw")
	var edge := await _edge()
	fast(true)
	var fell := 0
	var failed := []
	var list := ["glass", "mug", "remote", "book", "phone", "vase", "candle", "alarm_clock", "bowl", "glasses", "jar", "keys", "snow_globe", "figure", "apple", "tape", "camera", "paper_roll", "plant_pot", "dice"]
	if World.arg("kinds") != "": list = Array(World.arg("kinds").split(","))
	for kind: String in list:
		var p := Props.make(StringName(kind), Kit.put(edge.x + 0.05, edge.y + 0.001, edge.z), {}, false)
		cat.teleport(Vector3(edge.x + 0.05 + 0.27, edge.y + 0.002, edge.z), PI * 0.5)
		World.cam.yaw = PI * 0.5
		World.cam.pitch = -0.1
		await ticks(20)
		hold("paw")
		var down := false
		for i in 420:
			await ticks(1)
			if not is_instance_valid(p) or p.is_broken or p.global_position.y < edge.y - 0.05:
				down = true
				break
		release("paw")
		if down and (not is_instance_valid(p) or p.by_cat()): fell += 1
		else: failed.append("%s %s" % [kind, ("nobody, who %s %.1f s ago, broken %s, worst hit %.1f at %s" % [p.who, Props.now() - p.who_time, p.is_broken, p.worst_hit, p.global_position - edge]) if down else str(p.global_position - edge) + " tilt %.2f mode %d" % [p.global_basis.y.y, paw.mode]])
		if is_instance_valid(p) and not down: p.queue_free()          # or it stands in the way of the next one
		await ticks(25)
	fast(false)
	expect(fell >= list.size() - 1, "%d of %d things pushed over the edge with the real key %s" % [fell, list.size(), failed])


## A ball is swatted, a toy is carried, wet paws leave prints.
func _play() -> void:
	var cat: Cat = World.cat
	var edge := await _edge()
	fast(true)
	var ball := Props.make(&"ball", Kit.put(edge.x + 0.10, edge.y + 0.001, edge.z), {}, false)
	cat.teleport(Vector3(edge.x + 0.36, edge.y + 0.002, edge.z), PI * 0.5)
	World.cam.yaw = PI * 0.5                    # the paw takes what the player looks at
	World.cam.pitch = -0.1
	await ticks(20)
	var from := ball.global_position
	press("paw", 0.05)
	await ticks(50)
	expect(ball.global_position.distance_to(from) > 0.25, "a swatted ball flies %.2f m" % ball.global_position.distance_to(from))
	cat.teleport(Vector3(-3.3, 0.03, 0.2), 0.0)
	await ticks(10)
	var toy := Props.make(&"toy_mouse", Kit.put(-3.3, 0.001, -0.08), {}, false)
	await ticks(20)
	press("mouth", 0.05)
	await ticks(60)
	expect(cat.holding == toy, "the cat carries the toy mouse")
	hold("forward", 0.5)
	await ticks(40)
	release("forward")
	await ticks(15)
	press("mouth", 0.05)
	await ticks(50)
	expect(cat.holding == null and is_instance_valid(toy) and toy.global_position.y < 0.08 and toy.global_position.distance_to(cat.global_position) < 0.6, "and puts it down again at %s" % toy.global_position)
	cat.teleport(Vector3(-3.3, 0.03, 1.6), 0.0)
	Spills.pour(&"milk", Vector3(-3.3, 0.3, 1.1), 0.3, Vector3.ZERO, false)
	await ticks(110)
	var prints: Prints = World.props.get_node("Prints")
	hold("forward", 0.4)
	await ticks(150)
	var early := prints.count
	await ticks(110)
	release("forward")
	await ticks(20)
	expect(prints.count > 9, "%d prints of milk paws, %d after 2.5 s, the cat walked to %s" % [prints.count, early, cat.global_position])
	look(Vector3(-3.0, 0.42, 0.95), Vector3(-3.3, 0.0, 0.45), 48.0)
	await wait(12)
	await snap("prints", 960)
	fast(false)


## What a tick costs: at rest, and with sixty things that hop all the time. And what it costs at the moment when something breaks.
func _cost() -> void:
	World.set_state(&"playing")
	var t := Time.get_ticks_msec()
	while not PropShards.is_ready and Time.get_ticks_msec() - t < 30000: await ticks(5)
	print("        all shards are cut %.1f s after the start" % ((Time.get_ticks_msec() - t) / 1000.0))
	var rest := await _tick_ms(200, func() -> void: pass)
	var list: Array[Prop] = []
	for p in Props.all:
		if list.size() < 60 and not p.freeze and p.mass < 1.0 and p.breaks_at == 0.0 and p.room in [&"living", &"kitchen", &"bedroom"]: list.append(p)
	var hop := func() -> void:
		for p in list:
			if is_instance_valid(p): p.apply_central_impulse(Vector3(randf_range(-0.1, 0.1), 0.35, randf_range(-0.1, 0.1)) * p.mass)
	var busy := await _tick_ms(200, hop)
	expect(busy - rest < 3.0, "one tick costs %.2f ms at rest and %.2f ms with %d hopping things (less than 3 more)" % [rest, busy, list.size()])
	await ticks(60)
	var worst := 0.0
	var words := []
	for kind: StringName in [&"glass", &"vase", &"plant_pot", &"plate", &"wine_glass", &"snow_globe", &"mug"]:
		var p := Props.make(kind, Kit.put(-3.3, 0.02, -0.3), {"holds": "water"} if kind in [&"glass", &"vase"] else {}, false)
		await ticks(20)
		while not PropShards.is_ready: await ticks(1)
		var t0 := Time.get_ticks_usec()
		(World.props as Props).smash(p, p.global_position)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		words.append("%s %.1f" % [kind, ms])
		worst = maxf(worst, ms)
		await ticks(40)
	expect(worst < 6.0, "one break costs at most %.1f ms (less than 6): %s" % [worst, ", ".join(words)])


## The mean time of one tick, scripts and physics together. Ten ticks run inside of one picture, so the time from one to the next is nothing but the tick.
func _tick_ms(n: int, every_20: Callable) -> float:
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 20
	var sum := 0.0
	var count := 0
	var last := 0
	var frame := -1
	for i in n * 2:
		await ticks(1)
		var now := Time.get_ticks_usec()
		if frame == Engine.get_process_frames():
			sum += (now - last) / 1000.0
			count += 1
		if i % 20 == 0: every_20.call()
		frame = Engine.get_process_frames()
		last = Time.get_ticks_usec()
		if count >= n: break
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8
	return sum / maxf(count, 1)


## The cat falls onto one of every bigger kind, where it stands in the rooms, and must have its paws on the ground a second later.
func _land() -> void:
	World.set_state(&"playing")
	var cat: Cat = World.cat
	var seen := {}
	var bad := []
	fast(true)
	for p: Variant in Props.all.duplicate():
		if not is_instance_valid(p): continue
		var b := (p as Prop).look.box
		var name_ := "%s %s" % [p.kind, "leaning" if (p as Prop).freeze else ""]
		if seen.has(name_) or b.size.x < 0.09 or b.size.z < 0.07: continue
		var top := (p as Prop).global_transform * Vector3(b.get_center().x, b.end.y, b.get_center().z)
		if not cat.finder._room_at(top + Vector3.UP * 0.12): continue
		seen[name_] = true
		cat.teleport(top + Vector3.UP * 0.12, 0.5)
		cat.leap.fall(Vector3.ZERO, 0.0)
		await ticks(70)
		if cat.mode != Cat.Mode.GROUND: bad.append("%s in %s at %s" % [name_, p.room, cat.global_position])
	fast(false)
	expect(bad.is_empty() and seen.size() > 20, "the cat lands on %d kinds of things %s" % [seen.size(), bad])

extends CatBench
## Loose things: calm at the start, falling, breaking, paw and mouth.   TAG=props bash tools/gd.sh 100 --audio-driver Dummy --resolution 640x360 -- --auto=t_props --mods=core,gen,house,props,cat   --only=calm,fall,push,play,land,looks,hands,breaks,wet   The parts do not need each other: run them side by side.   --only=cost alone, nothing else may run.

var _table_edge := Vector3.INF


func go() -> void:
	var only := World.arg("only", "calm,fall").split(",")
	if only.has("calm"): await _calm()
	if only.has("fall"): await _fall()
	if only.has("looks"): await _looks()
	if only.has("figures"): await _figures()
	if only.has("push"): await _push()
	if only.has("play"): await _play()
	if only.has("land"): await _land()
	if only.has("hands"): await _hands()
	if only.has("breaks"): await _breaks()
	if only.has("wet"): await _wet()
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
		var axis := p.look.box.size.max_axis_index() if p.kind == &"pen" else 1          # a round pen may roll by the width of its clip, that is no hovering and no wedge
		if way > 0.012 or p.global_basis[axis].dot((from[p] as Transform3D).basis[axis]) < 0.985:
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


## Every small figure of the house beside the others, from the front and from both sides. No two may look the same.
func _figures() -> void:
	World.clock.set_time(float(World.arg("hour", "12")))
	var k := Kit.new()
	k.box(Vector3(1.3, 0.03, 0.5), Vector3(-3.0, 1.485, 1.6), "oak")
	k.build(World.stage, "Table")
	Kit.solid(World.stage, Vector3(1.3, 0.03, 0.5), Vector3(-3.0, 1.485, 1.6), &"wood")
	var rows: Array = Plan.loose.filter(func(l: Dictionary) -> bool: return l.kind in [&"figure", &"carving"])
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.options.get("title", "")) < str(b.options.get("title", "")))
	var seen := {}
	var most := 0
	var list: Array[Prop] = []
	for i in rows.size():
		var p := Props.make(rows[i].kind, Kit.put(-3.0 + (i - (rows.size() - 1) * 0.5) * 0.092, 1.501, 1.6, 180), rows[i].options, false)
		list.append(p)
		seen[p.look] = str(rows[i].options.get("title", ""))
		var tris := 0
		for q in p.look.mesh.get_surface_count(): tris += p.look.mesh.surface_get_array_index_len(q) / 3
		most = maxi(most, tris)
		print("  %-22s %s  %5d triangles, %d materials, drawn at %s of its own size" % [p.title, p.look.box.size.snappedf(0.001), tris, p.look.mesh.get_surface_count(), p.look.fit.snappedf(0.01)])
	expect(seen.size() == rows.size() and rows.size() >= 13, "%d figures, %d different ones" % [rows.size(), seen.size()])
	expect(most < 10000, "the finest one has %d triangles" % most)
	await wait(90)
	var tilted := list.filter(func(p: Prop) -> bool: return p.global_basis.y.y < 0.995)
	expect(tilted.is_empty(), "all of them stand: %s" % [tilted.map(func(p: Prop) -> String: return p.title)])
	var half := (rows.size() - 1) * 0.046
	var views := []
	for part in 4:
		var x := -3.0 + lerpf(-half, half, (part + 0.5) / 4.0)
		views.append([Vector3(x - 0.04, 1.585, 2.06), Vector3(x, 1.540, 1.6), 40.0])
	for part in 4:
		var x := -3.0 + lerpf(-half, half, (part + 0.5) / 4.0)
		views.append([Vector3(x + 0.30, 1.63, 1.95), Vector3(x, 1.535, 1.6), 40.0])
	await sheet("figures", views, 2, 800, 45)
	for p in list:
		Props.all.erase(p)
		p.queue_free()
	var lying := Props.make(&"headphones", Kit.put(-3.25, 1.501, 1.62, 205), {}, false)
	var folders: Array[Prop] = []
	for i in 3: folders.append(Props.make(&"binder", Kit.put(-2.92 + i * 0.078, 1.501, 1.60, 180), {"size": Vector3(0.065, 0.29, 0.245), "color": [Color("4a6660"), Color("975f52"), Color("b8954a")][i]}, false))
	await wait(60)
	await sheet("head_and_folders", [[Vector3(-3.42, 1.72, 1.98), Vector3(-3.25, 1.53, 1.66), 40.0], [Vector3(-3.02, 1.72, 1.90), Vector3(-3.25, 1.53, 1.64), 40.0], [Vector3(-2.90, 1.68, 2.25), Vector3(-2.84, 1.63, 1.7), 40.0]], 2, 800, 45)
	for p: Prop in [lying] + folders:
		Props.all.erase(p)
		p.queue_free()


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
	game_view()                                # or the next part looks from here, and other rooms are not drawn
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


# --- what goes wrong when somebody plays wildly (T17) ---

func _bites() -> int:
	return World.stage.get_children().filter(func(n: Node) -> bool: return n is CatMouth.Bite and not n.is_queued_for_deletion()).size()


func _place_cat(at: Vector3) -> void:
	(World.cat as Cat).teleport(at, 0.0)
	World.cam.yaw = 0.0
	World.cam.pitch = -0.3
	await ticks(12)


## Paw and mouth at the wrong moment, through a board, and in another room.
func _hands() -> void:
	World.set_state(&"playing")
	var cat: Cat = World.cat
	var paw: CatPaw = cat.get_node("Paw")
	var mouth: CatMouth = cat.get_node("Mouth")
	var stand := Vector3(-3.3, 0.005, 0.2)
	for q in Props.near(stand, 0.9): q.queue_free()
	await ticks(3)
	fast(true)
	# the paw stops when the cat begins something else
	var mug := Props.make(&"mug", Kit.put(-3.3, 0.001, -0.10), {}, false)
	await _place_cat(stand)
	hold("paw")
	await ticks(30)
	var pushed := paw.mode
	cat.do_verb(&"eat", null)
	await ticks(3)
	var idle := paw.mode == CatPaw.NONE and paw._ball.collision_layer == 0
	var back := false
	for i in 60:
		await ticks(1)
		back = back or paw.mode != CatPaw.NONE
	release("paw")
	expect(pushed == CatPaw.PUSH and idle and not back, "a push ends when the cat begins to eat (pushed %s, ended %s, came back %s)" % [pushed == CatPaw.PUSH, idle, back])
	cat.acts.stop()
	mug.queue_free()
	await ticks(20)
	# a tap works from every way to rest
	var hits := [0]
	paw.swatted.connect(func(_w: Node, _at: Vector3) -> void: hits[0] += 1)
	var dead := []
	for rest: StringName in [&"sit", &"loaf", &"lie", &"sleep", &"groom"]:
		var ball := Props.make(&"ball", Kit.put(-3.3, 0.001, -0.08), {}, false)
		await _place_cat(stand)
		cat.acts.rest = rest
		await ticks(40)
		hits[0] = 0
		var from := ball.global_position
		press("paw", 0.05)
		await ticks(45)
		if hits[0] == 0 or ball.global_position.distance_to(from) < 0.05: dead.append(rest)
		ball.queue_free()
		await ticks(3)
	expect(dead.is_empty(), "a tap of the paw strikes from every way to rest, not from %s" % [dead])
	# a bite that is called off leaves nothing behind
	var toy := Props.make(&"toy_mouse", Kit.put(-3.3, 0.001, -0.08), {}, false)
	await _place_cat(stand)
	var before := _bites()
	for i in 6:
		mouth.take(toy)
		await ticks(1 + i * 2)
		cat.acts.stop()
	cat.mode = Cat.Mode.FALL
	mouth.take(toy)
	cat.mode = Cat.Mode.GROUND
	await ticks(3)
	expect(_bites() == before, "%d called off bites are left over" % (_bites() - before))
	# not through a board
	var board := Kit.solid(World.stage, Vector3(0.7, 0.5, 0.016), Kit.put(-3.3, 0.25, -0.065), &"wood")
	toy.global_transform = Kit.put(-3.3, 0.004, -0.13)
	toy.reset_physics_interpolation()
	await _place_cat(stand)
	press("mouth", 0.05)
	await ticks(50)
	var by_key := cat.holding
	cat.holding = null if by_key else cat.holding
	mouth.take(toy)                                   # it was free when the cat chose it, then a door came between
	await ticks(50)
	expect(by_key == null and cat.holding == null, "the mouth takes nothing through a closed board (key %s, later %s)" % [by_key != null, cat.holding != null])
	if cat.holding: mouth.drop()
	board.queue_free()
	toy.queue_free()
	toy = Props.make(&"toy_mouse", Kit.put(-3.3, 0.001, -0.10), {}, false)
	await _place_cat(stand)
	press("mouth", 0.05)
	await ticks(50)
	expect(cat.holding == toy, "without the board it takes the toy")
	mouth.drop()
	toy.queue_free()
	# a running cat brakes before it bends down
	toy = Props.make(&"toy_mouse", Kit.put(-3.3, 0.001, -0.10), {}, false)
	await _place_cat(Vector3(-3.3, 0.005, 1.7))
	hold("run")
	hold("forward")
	await ticks(16)
	var fastest := 0.0
	var worst := 0.0
	var pressed := false
	var before_v := 0.0
	for i in 260:
		await ticks(1)
		var v := Vector2(cat.speed, cat.side).length()
		fastest = maxf(fastest, v)
		if cat.ground_move.touch_age > 0.1: worst = maxf(worst, before_v - v)
		before_v = v
		if not pressed and cat.global_position.z < 0.9:
			pressed = true
			release("run")
			release("forward")
			await ticks(2)
			before_v = Vector2(cat.speed, cat.side).length()
			mouth.take(toy)                       # as if the nose was near it
			(cat.acts.what as CatMouth.Bite).spot = Transform3D(Basis.IDENTITY, Vector3(-3.3, cat.global_position.y, 0.16))
	expect(pressed and fastest > 1.5 and worst < 0.9 and cat.holding == toy, "a cat at %.1f m/s brakes (at most %.1f m/s in one tick) and then takes the toy: %s" % [fastest, worst, cat.holding == toy])
	mouth.drop()
	await _place_cat(stand)
	toy.global_transform = Kit.put(-3.3, 0.003, -0.10)
	await ticks(10)
	mouth.take(toy)
	await ticks(50)
	# carried into a room far away
	await _place_cat(Vector3(3.9, 0.01, -1.9))
	await ticks(150)
	expect(toy.room == &"office" and toy.is_visible_in_tree(), "carried from the living room into the office the toy is seen: %s, room %s" % [toy.is_visible_in_tree(), toy.room])
	mouth.drop()
	await ticks(20)
	fast(false)
	var t0 := Time.get_ticks_usec()
	for i in 240: mouth._physics_process(1.0 / 60.0)
	var cost := (Time.get_ticks_usec() - t0) / 240.0
	expect(cost < 60.0, "the mouth costs %.0f microseconds in a tick" % cost)


## Falls along a wall, breaks before the pieces are cut, and a broken thing in a room that is hidden and shown again.
func _breaks() -> void:
	World.set_state(&"playing")
	var fell := []
	Bus.prop_fell.connect(func(p: Node, _s: float, by: bool) -> void: fell.append([p, by]))
	var x := -3.3
	var wall := Kit.solid(World.stage, Vector3(0.1, 1.6, 0.6), Kit.put(x - 0.05, 0.8, 0.2), &"wood")
	var glass := Props.make(&"glass", Kit.put(x + 0.0385, 1.1, 0.2), {}, false)
	glass.touch(&"cat")
	glass.constant_force = Vector3(-0.6, 0, 0)
	for i in 150:
		await ticks(1)
		if not is_instance_valid(glass) or glass.is_broken: break
	await ticks(3)
	expect(fell.any(func(f: Array) -> bool: return is_same(f[0], glass) and f[1]), "a glass that scrapes down a wall counts as fallen (broken %s)" % glass.is_broken)
	wall.queue_free()
	var key := "plaster|ffffffff|1.000"
	Mats._made.erase(key)
	PropShards._cut(PropWalls.of(&"mug", {}), Vector3.ONE, &"mug")
	expect(not Mats._made.has(key), "cutting asks for no material, it may run in a worker")
	while PropShards._running: await wait(1)
	# a break before the pieces are ready
	var mug := Props.make(&"mug", Kit.put(x, 0.5, 0.2), {}, false)
	await ticks(2)
	while PropShards._running: await wait(1)
	PropShards._made.clear()
	var had := get_tree().get_nodes_in_group(&"shard").size()
	var t0 := Time.get_ticks_usec()
	World.props.smash(mug, mug.global_position)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_msec()
	while get_tree().get_nodes_in_group(&"shard").size() == had and Time.get_ticks_msec() - t0 < 2000: await wait(1)
	var pieces := get_tree().get_nodes_in_group(&"shard").size() - had
	expect((ms < 6.0 or World.args.has("side")) and pieces > 4 and not mug.visible, "a break before the pieces are cut costs %.1f ms (counts only without --side, else others work at the same time), %d pieces come after %d ms" % [ms, pieces, Time.get_ticks_msec() - t0])
	# the room goes and comes back
	var view: VisibleRooms = World.house.view
	var vase := Props.make(&"vase", Kit.put(x, 0.001, 0.6), {}, false)
	await ticks(3)
	while PropShards._running: await wait(1)
	World.props.smash(vase, vase.global_position)
	view._show(vase.room, false)
	view._show(vase.room, true)
	expect(vase.get_children().all(func(c: Node) -> bool: return not c is MeshInstance3D or not (c as MeshInstance3D).is_visible_in_tree()), "a broken vase stays gone when its room is shown again")
	await secs(6.6)
	if not view.has_method(&"detach"):
		print("  VisibleRooms has no detach() yet (T15), so things that are gone stay on its lists")
		return
	var left := 0
	for r: StringName in view._extra:
		for n: Variant in view._extra[r]:
			if not is_instance_valid(n): left += 1
	expect(left == 0, "%d things that are gone are still on the lists of the rooms" % left)


## Fresh water on an old puddle, and litter that is dug out again and again.
func _wet() -> void:
	var at := Vector3(-3.3, 0.3, 0.2)
	Spills.pour(&"water", at, 0.2, Vector3.ZERO, false)
	await wait(4)
	var list := get_tree().get_nodes_in_group(&"mess").filter(func(n: Node) -> bool: return n is Puddle and (n as Puddle).kind == &"water")
	list.sort_custom(func(a: Puddle, b: Puddle) -> bool: return a.global_position.distance_to(at) < b.global_position.distance_to(at))      # the vase of the part before has left one, too
	var p: Puddle = list[0]
	p._dry = 0.98
	Spills.pour(&"water", at, 0.2, Vector3.ZERO, false)
	await wait(2)
	expect(is_instance_valid(p) and p._dry < 0.6, "fresh water on an old puddle: %.2f dry" % (p._dry if is_instance_valid(p) else 1.0))
	var box := Uses.Litter.new()
	for visit in 5:
		box.time = 0.0
		while box.tick(World.cat, 0.05): pass
	await wait(3)
	var grains := World.props.get_children().filter(func(n: Node) -> bool: return n is Grains and (n as Grains).kind == &"litter")
	expect(grains.size() > 3 and grains.size() <= 14 and grains.all(func(g: Node) -> bool: return g.is_in_group(&"mess")), "%d little heaps of litter after five visits, and they can be swept" % grains.size())
	box.free()
	# outside of the wall and below the floor
	for q in Props.near(Vector3(-3.3, 0.05, 0.9), 0.7): q.global_position = Vector3(-1.9 - randf() * 0.4, 0.1, 3.9)          # what the parts before have left would push the ball away again
	var ball := Props.make(&"yarn_ball", Kit.put(-3.3, 0.001, 0.9), {}, false)
	ball.touch(&"cat")
	ball.global_position = Vector3(-7.6, 0.5, 0.9)
	var fell := [0]
	Bus.prop_fell.connect(func(p: Node, _s: float, _b: bool) -> void: if p == ball: fell[0] += 1)
	await secs(9.0)
	expect(ball.global_position.distance_to(Vector3(-3.3, 0.05, 0.9)) < 0.6 and fell[0] == 0, "a ball that got through the wall comes back: %s" % ball.global_position)

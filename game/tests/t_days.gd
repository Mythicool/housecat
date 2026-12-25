extends "res://tests/t_chaos.gd"
## Whole days and the save. Everything with --ui --mind and all modules, and a life of its own (--life=name), or nothing is written.
##   mid    every state (list PAIRS of t_chaos) in the middle: leave the game, open the life again. --first=limp,chair takes only these
##   old    a life from before the nonsense, one with holes, one with rubbish in it
##   days   FPS=60 bash tools/side.sh <<< "dy 900 --auto=t_days --ui --mind --life=dy --only=days --days=3 --fps=0"       three days with nonsense every hour: what grows, what lies wrong

const NOT_SAVED := ["seconds", "hour", "version"]          ## go on by themselves, or are only in the file


func go() -> void:
	await super()


# =====================================================================  the save

## The file as it is, opened like after a new start of the program. Returns what the life looks like then.
func _open() -> Dictionary:
	World.set_state(&"title")
	await bot.ticks(3)
	sim.alive = false
	World.set_state(&"playing")
	sim.wake_up()
	await bot.ticks(4)
	return JSON.parse_string(JSON.stringify(sim._pack()))


## What is not the same in two lives, by its path.
static func other(a: Variant, b: Variant, path := "") -> Array:
	var l := []
	if a is Dictionary and b is Dictionary:
		for k: Variant in a: if not k in NOT_SAVED: l.append_array(other(a[k], b.get(k), "%s/%s" % [path, k]))
		for k: Variant in b: if not a.has(k): l.append("%s/%s is new: %s" % [path, k, str(b[k]).left(60)])
	elif a is Array and b is Array and a.size() == b.size(): for i in a.size(): l.append_array(other(a[i], b[i], "%s/%d" % [path, i]))
	elif (a is float or a is int) and (b is float or b is int):
		if absf(float(a) - float(b)) > 0.06: l.append("%s: %s, now %s" % [path, a, b])
	elif str(a) != str(b): l.append("%s: %s, now %s" % [path, str(a).left(80), str(b).left(80)])
	return l


func _part_mid() -> void:
	if not expect(World.args.has("life"), "a life of its own (--life=name)"): return
	robin.mind.has_day = false
	World.clock.running = false
	var rug: Vector3 = Council.now._rug.global_position
	for id: String in World.arg("first", ",".join(PAIRS)).split(","):
		await _fresh(rug)
		var loops := _loops()
		if not await _begin(id):
			print("    %s does not begin" % id)
			continue
		await bot.ticks(24)
		sim.leave()
		var saved := Save.read()
		var wrong := [] if not saved.is_empty() else ["nothing was written"]
		if World.state != &"playing": (World.ui as Ui).go_on() if World.state != &"title" else World.set_state(&"playing")
		var now_ := await _open()
		var skip: Array[String] = []
		for i in range(3, 7): skip.append("/more/gadgets/bag/at/%d" % i)          # the paper bag lies where it lay, but an empty bag still rolls on a little
		if DisplayServer.get_name() == "headless": skip.append("/more/replay/films")          # without a window no film has a picture, and an empty film is not kept
		for w: String in other(saved, now_):
			if skip.any(func(k: String) -> bool: return w.begins_with(k)): continue
			if not (w.begins_with("/ever") or w.begins_with("/wishes") or w.begins_with("/feelings")): wrong.append(w)          # what fell down while the title came up has happened, too
		await bot.ticks(20)
		_undo(id)
		await _calm()
		await bot.ticks(20)
		for w: String in _left(): wrong.append("left: " + w)
		if _loops() > loops: wrong.append("hums on")
		expect(wrong.is_empty(), "left in the middle of %s and opened again %s" % [id, wrong])


func _part_old() -> void:
	if not expect(World.args.has("life"), "a life of its own (--life=name)"): return
	robin.mind.has_day = false
	World.clock.running = false
	await _fresh(Council.now._rug.global_position)
	await _begin("chicken")
	Secrets.find("order", cat.global_position)
	OrderShop.now.order(&"ducks", cat.global_position, false)
	sim.mischief.today = 120
	var life: Dictionary = JSON.parse_string(JSON.stringify(sim._pack()))
	var before := life.duplicate(true)                       # what a life had on the day before the nonsense
	before.erase("more")
	before.hints = {"walk": 1, "jump": 1}
	before.day = 6
	before.hour = 15.2
	expect(Save.write(before), "written")
	var n := await _open()
	expect(n.day == 6 and absf(n.hour - 15.2) < 0.2 and n.today == 120, "a life from before the nonsense: day %s, %s o'clock, %s points" % [n.day, n.hour, n.today])
	expect(Secrets.me.found.is_empty() and OrderShop.now.coming.is_empty() and charms.found.is_empty(), "and it has no secrets, no parcels, no charms: %s %s %s" % [Secrets.me.found, OrderShop.now.coming, charms.found])
	expect(_left().is_empty(), "everything is as it should be %s" % [_left()])
	# holes: a part that is there but empty, a part that nobody knows any more
	var holes := life.duplicate(true)
	for k: String in holes.more: holes.more[k] = {}
	holes.more["of_the_future"] = {"x": 1}
	for k: String in ["feelings", "words", "wear", "best", "special", "told_day", "wishes"]: holes.erase(k)
	expect(Save.write(holes), "written")
	n = await _open()
	expect(int(n.today) == 120 and _left().is_empty(), "a life with holes opens too %s" % [_left()])
	# rubbish: what a computer that was switched off leaves behind
	var f := FileAccess.open(Save.file, FileAccess.WRITE)
	f.store_string("{\"day\": 3, \"na")
	f.close()
	expect(int(Save.read().get("today", -1)) == 120, "half a file: the one before it counts")
	Save.erase()


# =====================================================================  three days

## What lies where nothing can lie.
func _wrong() -> Array:
	var l := []
	for p in Props.all:
		if not is_instance_valid(p) or p.is_queued_for_deletion() or p.carried or p.claimed_by != &"" or p.is_broken: continue
		var c := p.center()
		if c.y < -0.03: l.append("%s under the floor at %s" % [p.kind, c.snappedf(0.01)])
		elif p.who != &"" and Plan.room_at(c) == &"outside" and c.y < 3.0: l.append("%s outside at %s" % [p.kind, c.snappedf(0.01)])
		elif p.who != &"" and (p.sleeping or p.freeze) and p.get_parent() == World.props:
			var far := p.look.box.size.length() * 0.5 + 0.04
			var h := World.stage.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + Vector3.DOWN * far, World.SOLID | World.L_PROPS, [p.get_rid()]))
			if h.is_empty() and World.stage.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + Vector3.DOWN * 4.0, World.SOLID | World.L_PROPS, [p.get_rid()])).get("position", Vector3.ZERO).y < c.y - far - 0.05: l.append("%s hangs in the air at %s" % [p.kind, c.snappedf(0.01)])
	return l


func _state_of_house() -> Dictionary:
	return {"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"things": Props.all.filter(func(p: Variant) -> bool: return is_instance_valid(p)).size(), "mess": get_tree().get_nodes_in_group(&"mess").size(), "loops": Sfx._loops.size(), "wants": robin.mind._wants.size(), "findings": robin.mind.senses.findings.size()}


## Every hour some nonsense, for as many days as wanted. Robin lives beside it.
const NONSENSE := {
	7.6: "limp", 8.3: "chair", 9.2: "ducks", 10.1: "sled", 11.0: "toast", 11.8: "mess", 12.6: "bowl", 13.4: "foam", 14.6: "lamp", 15.4: "thunder", 16.2: "rage", 17.2: "chicken", 18.4: "heavy", 19.4: "can", 20.2: "catnip", 21.0: "balls", 23.4: "council"}

func _part_days() -> void:
	get_viewport().disable_3d = true
	Engine.physics_ticks_per_second = 180
	Engine.time_scale = 3.0
	_watching = false
	var days := int(World.arg("days", "3"))
	var speed := float(World.arg("speed", "10"))
	var rug: Vector3 = Council.now._rug.global_position
	World.clock.set_time(float(World.arg("from", "6.7")), 1)
	World.clock.running = true
	sim.needs.frozen = true
	var first := {}
	var kinds := {}
	for day in range(1, days + 1):
		var nr := -1
		for h: float in NONSENSE:
			nr += 1
			if day == 1 and h < float(World.arg("from", "0")): continue
			if nr % 2 != day % 2 and not World.args.has("all"): continue          # one half today, the other half tomorrow
			await _wait_for(day, h, speed)
			if World.args.has("trace"): print("    day %d, %s: %s, %d nodes" % [day, World.clock.text(), NONSENSE[h], int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
			await _nonsense(NONSENSE[h], rug)
		await _wait_for(day + 1, 7.3, speed)
		# a cat that sleeps in the bedroom: whoever tidies up has the house for himself
		cat.teleport(Vector3(4.6, 0, 4.4), 0.0)
		await bot.ticks(240)
		var s := _state_of_house()
		var left := _left().filter(func(w: String) -> bool: return not w.begins_with("time ") and w != "light [&\"hours\"]")          # the test itself makes time fly, and three o'clock was seconds ago
		var wrong := _wrong()
		print("  morning %d: %s, Robin %s at %s" % [day + 1, s, robin.mind.scene.id if robin.mind.scene else &"-", robin.global_position.snappedf(0.1)])
		expect(left.is_empty(), "morning %d: nothing goes on %s" % [day + 1, left])
		expect(wrong.size() <= 1, "morning %d: nothing lies wrong %s" % [day + 1, wrong])
		expect(World.light.automatic and Secrets.me._dark.is_empty(), "the lamps follow the clock")
		if first.is_empty():
			first = s
			kinds = _nodes()
		else: print("    grown since the first morning: %s" % [_grown(kinds)])
	var last_ := _state_of_house()
	expect(last_.nodes < first.nodes + 350 and last_.things < first.things + 45, "from the 1st to the last morning: %d nodes, %d things more" % [last_.nodes - first.nodes, last_.things - first.things])
	expect(last_.loops <= first.loops + 2 and last_.orphans <= first.orphans + 5, "no sound and no node is forgotten: %d loops, %d orphans, before %d, %d" % [last_.loops, last_.orphans, first.loops, first.orphans])
	Engine.time_scale = 1.0


var _told := 0

## At night the clock runs, like under a cat that sleeps.
func _wait_for(day: int, h: float, speed: float) -> void:
	while World.clock.day * 24.0 + World.clock.hour < day * 24.0 + h:
		World.clock.speed = 20.0 if World.clock.hour > 23.5 or World.clock.hour < 6.2 else speed
		if World.state != &"playing": (World.ui as Ui).go_on()          # the page of the diary in the evening
		if World.args.has("trace") and Time.get_ticks_msec() - _told > 8000:
			_told = Time.get_ticks_msec()
			print("      %s, speed %.0f, running %s, %s, %.0f pictures a second, script %.0f ms, physics %.0f ms, awake %d" % [World.clock.text(), World.clock.speed, World.clock.running, World.state, Performance.get_monitor(Performance.TIME_FPS), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
		await get_tree().physics_frame
	World.clock.speed = 1.0


func _nonsense(id: String, rug: Vector3) -> void:
	var at := Vector3(-3.0, 0.02, 0.6)
	match id:
		"ducks", "foam", "balls":
			var what: StringName = {"ducks": &"ducks", "foam": &"chips", "balls": &"balls"}[id]
			cat.teleport(at + Vector3(0.9, 0, 0), 0.0)
			(OrderShop.now.parcel(what, Transform3D(Basis.IDENTITY, at)).get_node(^"Wrap") as OrderGoods.Wrap).open()
			await bot.ticks(260)
		"mess":
			cat.teleport(Vector3(-4.0, 0, -2.0), 0.0)
			for k: StringName in [&"plate", &"glass", &"mug", &"plant_pot"]:
				var p := Props.make(k, Transform3D(Basis.IDENTITY, Vector3(-3.6 + randf() * 0.5, 1.2, -2.2 + randf() * 0.4)), {}, false)
				p.touch(&"cat")
			await bot.ticks(120)
		_:
			for p in _made: if is_instance_valid(p): p.queue_free()
			_made.clear()
			if not id in ["council", "lamp", "chair", "sled", "bowl"]: cat.teleport(at, 0.0)
			own(9)
			var ok := await _begin(id)
			await bot.ticks(240)
			_undo(id)
			await _calm_pair()
			if not ok: print("    %s did not begin at %s" % [id, World.clock.text()])

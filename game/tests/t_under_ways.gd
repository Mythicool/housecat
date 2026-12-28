extends "res://tests/under_bench.gd"
## The two ways of the Under, and a house that notices nothing. The parts do not need each other:
##   --only=frame,in,out,carry,house,quit,sleep,many
##   --only=crack,film,home with a window (WIN=1, --rate=60) for the pictures. smooth: how long the place is built while somebody plays, on the computer of the user (tools/gd.sh, QUIET=1). quit needs --life=<name>, or a test saves nothing


const LIP_X := -0.83


func go() -> void:
	for part: StringName in [&"frame", &"in", &"out", &"carry", &"house", &"quit", &"sleep", &"many", &"crack", &"film", &"home", &"smooth"]:
		if part in [&"crack", &"film", &"home", &"smooth"] and World.arg("only") == "": continue
		if wants(part) and has_method("_" + part): await call("_" + part)


func _frame() -> void:
	if World.main.scene_file_path == "res://under.tscn": expect(Under.now != null, "the start scene has loaded the place")
	await there()
	var cat := World.cat as Cat
	expect(under.inside and Under.is_in(cat.global_position), "the cat is there: %s" % cat.global_position)
	await secs(1.5)
	expect(cat.is_on_floor() and cat.global_position.distance_to(Under.HERE) < 0.4, "it stands where it arrives: %s" % cat.global_position)
	hold("forward")
	await secs(1.0)
	release("forward")
	expect(cat.global_position.x > Under.HERE.x + 0.5, "it walks to the east: %s" % cat.global_position)
	expect(cat.rescues == 0, "nobody had to rescue it")
	await home()
	expect(not under.inside and cat.global_position.distance_to(Vector3(-1.2, 0.0, 1.88)) < 0.4, "it is home again: %s" % cat.global_position)
	expect(World.house.visible, "the house is there")


# --- helpers ---

func _cat() -> Cat: return World.cat as Cat


## Waits until the test is true, at most so many seconds. Returns the seconds, or -1.
func _until(what: Callable, most := 8.0) -> float:
	var t0 := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t0 > most * 1000.0: return -1.0
		await get_tree().physics_frame
	return (Time.get_ticks_msec() - t0) / 1000.0


## Through the crack with the keys, as a person does it. Returns the ticks from the first tick of the way to the free keys.
func _crawl_in() -> int:
	var cat := _cat()
	cat.teleport(Vector3(LIP_X, 0.02, 1.85), PI)
	await secs(0.3)
	hold("sneak")
	hold("forward")
	var found := await _until(func() -> bool: return under.is_travelling, 12.0)
	expect(found >= 0.0, "walking on below the sofa begins the way, after %.1f s, at %s" % [found, cat.global_position])
	var from := Engine.get_physics_frames()
	release("forward")
	release("sneak")
	await _until(func() -> bool: return not under.is_travelling, 20.0)
	return Engine.get_physics_frames() - from


func _jump_on_bellows() -> void:
	var cat := _cat()
	cat.teleport((under.way_out.AT as Vector3) + Vector3(-0.85, 0.05, 0.0), -PI * 0.5)
	await secs(0.5)
	await press("jump", 0.12)


# --- the parts ---

func _in() -> void:
	await load_place([&"none"])
	await under.build(true)
	var ticks := await _crawl_in()
	var cat := _cat()
	expect(under.inside and not cat.locked and cat.is_physics_processing(), "the cat is below and has its keys")
	expect(ticks <= 105, "the whole way takes %.2f s" % (ticks / 60.0))
	expect(cat.global_position.distance_to(Under.HERE) < 0.7, "it slides to the place of arrival: %s" % cat.global_position)
	await secs(1.2)
	expect(cat.is_on_floor() and absf(cat.global_basis.y.y - 1.0) < 0.01, "and stands there upright: %s" % cat.global_position)
	expect(cat.squeeze.press == 0.0 and cat.squeeze.behind == 0.0 and not cat.squeeze.reacher.is_valid(), "round again")
	expect(under.way_in.travel.eyes.amount < 0.01, "the eyes are open")
	expect(cat.rescues == 0, "nobody had to rescue it")


func _out() -> void:
	var words := []
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: words.append(id))
	await there([&"none"])
	await _jump_on_bellows()
	var cat := _cat()
	expect(await _until(func() -> bool: return under.is_travelling, 3.0) >= 0.0, "a jump on the bellows begins the way: %s" % cat.global_position)
	var took := await _until(func() -> bool: return not under.is_travelling and not under.inside, 5.0)
	expect(took >= 0.0 and World.house.visible, "and home it is, after %.2f s" % took)
	var fast := cat.velocity.length()
	expect(absf(cat.global_position.x + 1.2) < 0.2 and cat.global_position.z < 2.0 and cat.global_position.z > 1.2, "out from under the sofa: %s" % cat.global_position)
	expect(fast > 1.5, "with %.1f m/s" % fast)
	expect(words.count(&"under_home") == 1, "one trick: %s" % [words])
	await secs(1.0)
	expect(cat.is_on_floor() and cat.rescues == 0 and not cat.locked, "it stands in the living room: %s" % cat.global_position)


func _hand(kind: StringName) -> Prop:
	var cat := _cat()
	var p := Props.make(kind, Transform3D(Basis.IDENTITY, cat.global_transform * Vector3(0.0, 0.02, -0.22)), {}, false)
	await wait(4)
	var mouth := cat.get_node(^"Mouth") as CatMouth
	mouth._grab(p)
	return p


func _carry() -> void:
	await load_place([&"none"])
	await under.build(true)
	var cat := _cat()
	cat.teleport(Vector3(-1.2, 0.02, 1.4), PI)
	await secs(0.2)
	var coin := await _hand(&"coin")
	expect(cat.holding == coin, "a coin in the mouth")
	await under.enter(&"sofa")
	expect(cat.holding == coin and coin.visible and Under.is_in(coin.global_position), "it comes along: %s" % coin.global_position)
	await secs(0.5)
	await under.leave(&"bellows")
	await secs(0.3)
	expect(cat.holding == coin and coin.visible and Props.INSIDE.has_point(coin.global_position) and Props.INSIDE.has_point(coin.home.origin), "and home again: %s" % coin.global_position)
	(cat.get_node(^"Mouth") as CatMouth).drop()
	await secs(0.5)
	cat.teleport(Vector3(-1.2, 0.02, 1.2), PI)
	await secs(0.2)
	var cushion := await _hand(&"sock")
	expect(cat.holding == cushion, "a sock in the mouth, %.2f m long" % cushion.look.box.get_longest_axis_size())
	await under.enter(&"sofa")
	expect(cat.holding == null and not Under.is_in(cushion.global_position), "it is too fat for the crack: %s" % cushion.global_position)
	# a thing of the house that is left down here goes home by itself
	var lost := await _hand(&"button")
	lost.home = Transform3D(Basis.IDENTITY, Vector3(2.0, 0.02, 2.0))
	(cat.get_node(^"Mouth") as CatMouth).drop()
	await secs(0.6)
	expect(Under.is_in(lost.global_position), "a button lies in the Under: %s" % lost.global_position)
	await under.leave(&"test")
	expect(lost.global_position.distance_to(Vector3(2.0, 0.02, 2.0)) < 0.05 and lost.visible, "and is in its place again after the visit")


## Everything that the house could notice, by name.
func _state() -> Dictionary:
	var d := {}
	var l := World.light as HouseLight
	var e := l.env
	for p: StringName in [&"background_mode", &"ambient_light_source", &"ambient_light_color", &"ambient_light_energy", &"reflected_light_source", &"tonemap_mode", &"tonemap_exposure", &"tonemap_white", &"ssao_enabled", &"ssao_radius", &"ssao_intensity", &"glow_enabled", &"glow_intensity", &"volumetric_fog_enabled", &"volumetric_fog_density", &"volumetric_fog_length", &"volumetric_fog_albedo", &"adjustment_enabled", &"adjustment_saturation", &"sky"]: d["env." + p] = e.get(p)
	for lamp: DirectionalLight3D in [l.sun, l.moon]: for p: StringName in [&"visible", &"light_energy", &"light_color", &"shadow_enabled", &"shadow_caster_mask", &"light_cull_mask", &"directional_shadow_max_distance", &"global_transform"]: d["%s.%s" % [lamp.name, p]] = lamp.get(p)
	d["light"] = [l.exposure, l.automatic, l.is_processing(), l.bounce.get("paused"), l.get_node(^"Dust").visible, l.get_node(^"MoverLamps").is_processing()]
	d["camera"] = [World.cam.environment, World.cam.attributes, World.cam.far, World.cam.cull_mask]
	d["lamps on"] = l.lamps.values().map(func(x: Dictionary) -> Array: return [x.on, x.light.visible, x.light.light_energy, x.light.shadow_caster_mask])
	d["house"] = [World.house.visible, World.house.process_mode, World.house.view.is_processing(), World.house.shadows.is_processing()]
	d["rooms"] = World.house.view._left.duplicate()
	d["cat"] = [_cat().weight, _cat().light_bones, _cat().slick, _cat().rubber, _cat().driver, _cat().attention, _cat().locked]
	d["Props.also"] = Props.also
	d["Props.all"] = Props.all.duplicate()
	d["places of all things"] = Props.all.map(func(p: Prop) -> Vector3: return p.global_position.snapped(Vector3.ONE * 0.001))
	d["seen things"] = Props.all.map(func(p: Prop) -> bool: return p.visible)
	d["things that sleep"] = Props.all.map(func(p: Prop) -> bool: return p.sleeping)
	d["Ambience, Music"] = [Ambience.on, Music.on]
	for b: StringName in [&"Effects_far", &"Voice_far", &"Ambience_far"]:
		var i := AudioServer.get_bus_index(b)
		if i < 0: continue
		for k in AudioServer.get_bus_effect_count(i):
			var r := AudioServer.get_bus_effect(i, k) as AudioEffectReverb
			if r: d["echo %s" % b] = [r.room_size, r.damping, r.wet, r.predelay_msec]
	var c := World.clock
	d["clock"] = [c.hour, c.day, c.running, c.speed, c.is_processing()]
	var s := World.sim as Sim
	if s:
		d["needs"] = s.needs.value.duplicate()
		d["rules"] = [s.needs.frozen, s.needs.is_physics_processing(), s.wishes.is_processing(), s.director.is_processing(), s.mischief.today]
	var h := World.human
	if h:
		d["Robin"] = [h.visible, h.process_mode, h.is_processing(), h.is_physics_processing(), h.has_meta(&"covered"), h.global_position]
		var mind: Object = h.get("mind")
		if mind: d["mind"] = [mind.patience, mind.love, mind.senses.findings.size(), mind.senses._best.size(), mind.senses.unseen_for, mind.time]
	if Tricks.me: d["records"] = [Tricks.me.records.rooms.duplicate(true), Tricks.me.run.is_on()]
	var prints := World.props.get_node_or_null(^"Prints") as MultiMeshInstance3D
	if prints: d["prints"] = prints.multimesh.custom_aabb
	for n in World.stage.get_children(): if n != under and n != World.cat and n != World.cam and n.name != &"PawMark": d["%s %d" % [n.name, n.get_index()]] = [n.get("visible"), n.process_mode, n.is_processing(), n.is_physics_processing(), n.is_processing_input()]
	var busy := 0
	var todo: Array[Node] = [World.house]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		busy += int(n.is_processing()) + int(n.is_physics_processing())
		todo.append_array(n.get_children())
	d["busy nodes of the house"] = busy
	d["nodes of the house"] = _names().size()
	return d


## The nodes of the house by name. Not of the place, and not what it keeps for the next visit: its own things that sleep below Props, the fluff in the coat of the cat. That these do not grow is asked in _many().
## Nor the flakes that lie about for a while, and the spare lamps of MoverLamps.
func _names() -> Dictionary:
	var d := {}
	var todo := World.stage.get_children().filter(func(n: Node) -> bool: return n != under and n != World.cat)
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n is Grains or n is OmniLight3D or n is Prop and not n in Props.all: continue
		d[n.get_instance_id()] = "%s (%s)" % [World.stage.get_path_to(n), n.get_class()]
		todo.append_array(n.get_children())
	return d


func _tell_new(before: Dictionary) -> void:
	var now := _names()
	for id: int in now: if not before.has(id): print("        new: ", now[id])
	for id: int in before: if not now.has(id): print("        gone: ", before[id])


func _compare(before: Dictionary, after: Dictionary) -> void:
	var other := []
	for k: String in before:
		if str(before[k]) != str(after.get(k)): other.append("%s: %s" % [k, _what(before[k], after.get(k))])
	for k: String in after: if not before.has(k): other.append("new: " + k)
	expect(other.is_empty(), "%d values are the same, %d are not" % [before.size() - other.size(), other.size()])
	for o: String in other.slice(0, 12): print("        ", o)


## Of a long list only what is not the same in it, and the name of the thing when it is a list of all things.
func _what(a: Variant, b: Variant) -> String:
	if not a is Array or not b is Array or a.size() != b.size() or a.size() < 20: return "%s -> %s" % [str(a).left(150), str(b).left(150)]
	var list := []
	for i in a.size():
		if str(a[i]) == str(b[i]): continue
		var p: Prop = Props.all[i] if a.size() == Props.all.size() and is_instance_valid(Props.all[i]) else null
		list.append("%s %s -> %s" % ["%s '%s' at %s%s" % [p.kind, p.title, p.global_position, ", by " + p.who if p.who else ""] if p else str(i), a[i], b[i]])
	return "%d of %d: %s" % [list.size(), a.size(), "; ".join(list.slice(0, 6))]


func _house() -> void:
	await load_place()
	await under.build(true)
	await secs(2.0)
	_cat().teleport(Vector3(-1.2, 0.02, 1.88), 0.0)
	await secs(2.5)
	# Something falls just as the cat goes down. That was the one value that differed now and then, when Robin had let go of a bag: it lay on the floor afterwards.
	var book := Props.make(&"book", Transform3D(Basis(), Vector3(-2.2, 2.2, 0.6)), {}, false)
	await wait(14)
	var before := _state()
	var high := book.global_position.y
	var names := _names()
	under.enter(&"test")
	expect(under.inside, "a built place is there within the same call")
	hold("forward")
	await secs(2.0)
	release("forward")
	_cat().weight = 9.0
	_cat().light_bones = 0.5
	World.noise(Vector3(19.0, 1.0, 0.0), 1.0, &"break", null)
	Bus.mischief.emit(&"broke", null, 5, Vector3(24.0, 2.4, 0.0))
	await secs(18.0)
	under.leave(&"test")
	expect(not under.inside, "and gone within the same call")
	var after := _state()
	if World.sim: after["rules"][4] = before["rules"][4]          # what was broken down there counts, that is wanted
	_compare(before, after)
	_tell_new(names)
	expect(high > 1.6 and absf(book.global_position.y - high) < 0.001, "a book that fell when the cat went down still hangs in the air, at %.2f m" % high)
	await secs(3.0)
	expect(book.global_position.y < high - 0.8, "and lands when the cat is back, at %.2f m" % book.global_position.y)
	book.queue_free()
	expect(World.house.visible and _cat().rescues == 0, "the house goes on")
	if World.human: expect(World.human.is_physics_processing() or World.human.is_processing(), "Robin goes on")


func _saved() -> Dictionary:
	(World.sim as Sim).leave()
	return Save.read()


func _is_home(why: String) -> void:
	var cat := _cat()
	expect(not under.inside and not under.is_travelling and Props.INSIDE.has_point(cat.global_position + Vector3.UP * 0.1), "%s: the cat is in the house at once: %s" % [why, cat.global_position])
	expect(World.house.visible and not under.place.visible and not cat.locked and cat.is_physics_processing() and under.way_in.travel.eyes.amount < 0.01, "%s: the house is awake, the cat has its keys and its eyes" % why)


## Needs --life=<name>, or nothing is saved in a test.
func _quit() -> void:
	await load_place([&"none"])
	await under.build(true)
	var sim := World.sim as Sim
	sim.begin_life()
	expect(under.kept(&"vinyl").is_empty(), "a new life knows nothing of the Under")
	await under.enter(&"test")
	under.kept(&"vinyl")["best"] = 3
	Bus.trick.emit(&"t", "Test", 90, Under.HERE)
	await secs(0.5)
	var hour: float = World.clock.hour
	World.set_state(&"title")
	_is_home("title")
	var d := _saved()
	expect(not d.is_empty() and Save.valid(d), "the saved life is a good one")
	expect(int(d.get("more", {}).get("under", {}).get("vinyl", {}).get("best", 0)) == 3, "it knows the best of the Under")
	expect(absf(float(d.get("hour", 0.0)) - hour) < 0.01, "and the hour of the house: %.2f" % float(d.get("hour", 0.0)))
	var rooms: Dictionary = d.get("more", {}).get("tricks", {}).get("records", {}).get("rooms", {})
	expect(not rooms.has("outside"), "the garden has no record of it: %s" % [rooms])
	World.set_state(&"playing")
	await under.enter(&"test")
	World.main.get_node(^"Spells").notification(NOTIFICATION_WM_CLOSE_REQUEST)
	_is_home("quit")
	expect(Save.valid(_saved()), "the saved life is a good one again")
	for wait_for: float in [0.15, 0.36, 0.9, 1.3]:          # in the middle of the way down
		under.enter(&"sofa")
		await secs(wait_for)
		World.set_state(&"title")
		_is_home("title after %.2f s" % wait_for)
		World.set_state(&"playing")
		await secs(0.7)
	await under.enter(&"test")
	under.leave(&"bellows")
	await secs(0.35)
	World.set_state(&"title")
	_is_home("title on the way up")
	World.set_state(&"playing")
	await secs(1.0)
	expect(not under.is_travelling and not under.inside and _cat().rescues == 0, "and nothing comes later")
	expect(sim._unpack(d), "the life opens again")
	expect(int(under.kept(&"vinyl").get("best", 0)) == 3, "with the best of the Under")
	(d.more as Dictionary).erase("under")
	expect(sim._unpack(d) and under.kept(&"vinyl").is_empty(), "a life without the key opens too")


func _sleep() -> void:
	await there([&"none"])
	var cat := _cat()
	await secs(0.5)
	var hour: float = World.clock.hour
	var needs: Dictionary = (World.sim as Sim).needs.value.duplicate() if World.sim else {}
	await press("rest", 1.0)
	expect(await _until(func() -> bool: return cat.pose == &"sleep", 5.0) >= 0.0, "it sleeps: %s" % cat.pose)
	await secs(6.0)
	expect(cat.pose == &"sleep" and under.inside, "still, and it is still here")
	expect(World.clock.hour == hour and World.clock.speed <= 1.0, "the clock of the house stands: %.3f" % World.clock.hour)
	if World.sim: expect(str(needs) == str((World.sim as Sim).needs.value), "the needs rest")
	World.set_state(&"paused")
	await secs(0.3)
	World.set_state(&"playing")
	expect(under.inside, "a pause changes nothing")
	await press("forward", 0.8)
	expect(cat.pose != &"sleep", "a key wakes it: %s" % cat.pose)


func _many() -> void:
	await there()
	await home()
	await secs(1.5)
	var count := func() -> int: return World.stage.find_children("*", "", true, false).filter(func(n: Node) -> bool: return not n is Grains and not n is OmniLight3D).size()          # flakes that lie about, and the spare lamps of MoverLamps
	var nodes: int = count.call()
	var known := {}
	for n in World.stage.find_children("*", "", true, false): known[n.get_instance_id()] = true
	var visits: int = under.visits
	var things := Props.all.size()
	for i in 10:
		await under.enter(&"sofa")
		await secs(0.2)
		if i == 4: under.leave(&"test")
		else: await under.leave(&"bellows")
		under.leave(&"title")          # twice is not once too often
		await secs(0.1)
	await secs(8.0)
	if not expect(count.call() <= nodes, "no nodes are left over: %d -> %d" % [nodes, count.call()]):
		for n in World.stage.find_children("*", "", true, false): if not known.has(n.get_instance_id()) and not n is Grains and not n is OmniLight3D: print("        new: %s (%s)" % [World.stage.get_path_to(n), n.get_class()])
	print("  heaps of flakes on the floor: ", World.stage.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Grains).size())
	expect(Props.all.size() == things, "no thing is lost: %d" % things)
	expect(under.visits == visits + 10 and _cat().rescues == 0 and Props.found == 0, "ten more visits, no rescue")


# --- pictures ---

func _crack() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await load_place([&"none"])
	_cat().teleport(Vector3(0.9, 0.02, 1.2), 0.6)
	await secs(1.5)
	await sheet("under/crack", [[Vector3(-0.5, 0.12, 1.1), Vector3(-0.83, 0.05, 2.84), 45.0], [Vector3(-0.95, 0.11, 2.25), Vector3(-0.83, 0.02, 2.86), 50.0],
		[Vector3(-0.62, 0.07, 2.62), Vector3(-0.80, 0.02, 2.85), 55.0], [Vector3(-0.83, 0.035, 2.45), Vector3(-0.83, 0.022, 2.85), 60.0]], 2, 640)
	game_view()
	await there()
	_cat().teleport(Under.HERE + Vector3.UP * 0.05, Under.EAST)
	await secs(1.0)
	if World.args.has("near"): return
	await sheet("under/bellows", [[Vector3(22.9, 2.75, -1.6), Vector3(24.2, 2.62, -2.35), 45.0], [Vector3(23.6, 2.95, -1.8), Vector3(24.2, 2.65, -2.35), 50.0],
		[Vector3(21.9, 3.0, 0.3), Vector3(24.2, 2.7, -1.4), 60.0], [Vector3(23.9, 2.6, -1.8), Vector3(24.2, 2.55, -2.15), 50.0]], 2, 640)


## Every few ticks one picture with the camera of the game, all in one file.
func _strip(file: String, begin: Callable, at: Array) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	var list: Array[Image] = []
	begin.call()
	var from := Engine.get_physics_frames()
	for n: int in at:
		while Engine.get_physics_frames() - from < n: await get_tree().process_frame
		list.append(await picture(480))
	paste(file, list, 4)


func _film() -> void:
	await load_place()
	await under.build(true)
	var cat := _cat()
	cat.teleport(Vector3(LIP_X, 0.02, 1.95), PI)
	await secs(0.5)
	hold("sneak")
	hold("forward")
	await _until(func() -> bool: return cat.global_position.z > 2.42)
	await _strip("under/film_in", func() -> void: pass, [14, 19, 23, 26, 29, 32, 34, 36, 38, 40, 43, 58, 70, 82, 96, 130])
	release("forward")
	release("sneak")


func _home() -> void:
	await there()
	await _jump_on_bellows()
	await _until(func() -> bool: return under.is_travelling)
	await _strip("under/film_out", func() -> void: pass, [2, 7, 10, 13, 17, 22, 28, 34, 41, 45, 48, 52, 57, 64, 80, 105])


func _smooth() -> void:
	await load_place()
	_cat().teleport(Vector3(-1.2, 0.02, 1.4), PI)
	var long := []          # every picture above 40 ms: how long, how many graphics programs and which textures were made in it, which part was being built, and what worked for it on another core
	var programs := 0
	var wet := [[]]          # the textures that still wait
	var frames := func(seconds: float, until: Callable) -> Array:
		var list := []
		var last := Time.get_ticks_usec()
		var from := last
		while (last - from) / 1e6 < seconds and not until.call():
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			list.append((now - last) / 1000.0)
			var n := 0
			for m: int in [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW]: n += int(Performance.get_monitor(m))
			if list.back() > 40.0: long.append("%d ms, %d programs, textures %s, %s %s" % [list.back(), n - programs, wet[0].filter(func(t: StringName) -> bool: return not t in TexBaker._queue), under._now_builds, under.doing])
			programs = n
			wet[0] = TexBaker._queue.duplicate()
			last = now
		if list.is_empty(): return [0, 0.0, 0.0, 0.0, 0.0]
		list.sort()
		return [list.size(), list[list.size() / 2], list[int(list.size() * 0.99)], list.back(), (last - from) / 1e6]
	Engine.max_fps = 0
	print("  pictures, middle, 99 of 100, longest (ms), seconds")
	print("  startup   ", await frames.call(5.0, func() -> bool: return under._building or under.is_built))
	var sample: Array = await frames.call(120.0, func() -> bool: return under.is_built)
	print("  in the living room, the place is being built   ", sample)
	print("  pictures above 40 ms, and what was being built:\n      ", "\n      ".join(long))
	if not expect(under.is_built and sample[0] > 0, "captured the background build"): return
	print("  worker waits (ms): ", under.waits_ms)
	long.clear()
	print("  after, for comparison   ", await frames.call(12.0, func() -> bool: return false), "  above 40 ms: ", long)
	under.way_in._look.visible = false
	print("  without the crack   ", await frames.call(3.0, func() -> bool: return false))
	under.way_in._look.visible = true
	print("  the crack asks %d microseconds in a tick" % under.way_in.cost_usec)
	print("  the longest bites (ms): ", under.bites)
	print("  and where: ", under.bitten)
	var late := []
	for s: Shader in Under.Reader.Close._shaders: if not s.resource_path in Under.Reader.AGED: late.append(s.resource_path)
	print("  aged shaders that are not in Reader.AGED: ", late)
	print("  milliseconds of work: ", under.build_ms)
	var t0 := Time.get_ticks_usec()
	under._wake_up()
	print("  the switch to the Under takes %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	print("  the first pictures there   ", await frames.call(2.0, func() -> bool: return false))
	t0 = Time.get_ticks_usec()
	under.leave(&"test")
	print("  and back %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	print("  the first pictures at home   ", await frames.call(2.0, func() -> bool: return false))
	expect(under.is_built, "it is built")

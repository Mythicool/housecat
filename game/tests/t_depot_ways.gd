extends "res://tests/depot_bench.gd"
## The two ways of the Depot, and a house that notices nothing. The parts do not need each other:
##   --only=frame,in,out,carry,house,quit,cancel,many
##   --only=film,film_out,film_home with a window. quit needs --life=<name>, or a test saves nothing


func go() -> void:
	for part: StringName in [&"frame", &"in", &"out", &"carry", &"house", &"quit", &"cancel", &"many", &"film", &"film_out", &"film_home"]:
		if String(part).begins_with("film") and World.arg("only") == "": continue
		if wants(part): await call("_" + part)


func _frame() -> void:
	if World.main.scene_file_path == "res://depot.tscn": expect(Depot.now != null, "the start scene has loaded the place")
	await there()
	var cat := World.cat as Cat
	expect(depot.inside and Depot.is_in(cat.global_position), "the cat is there: %s" % cat.global_position)
	await secs(1.5)
	expect(cat.is_on_floor() and cat.global_position.distance_to(Depot.HERE) < 0.4, "it stands where it arrives: %s" % cat.global_position)
	hold("forward")
	await secs(1.0)
	release("forward")
	expect(cat.global_position.z < Depot.HERE.z - 0.5, "it walks to the north: %s" % cat.global_position)
	expect(cat.rescues == 0, "nobody had to rescue it")
	await home()
	expect(not depot.inside and Props.INSIDE.has_point(cat.global_position + Vector3.UP * 0.1), "it is home again: %s" % cat.global_position)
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


func _home_box() -> Node3D: return depot.way_in.home_box


## The cat stands in the box and does nothing, that is all.
func _sit_in(box: Node3D) -> void:
	_cat().teleport(box.global_transform * Vector3(0.0, 0.03, 0.05), box.global_rotation.y)
	await wait(2)


func _hand(kind: StringName) -> Prop:
	var cat := _cat()
	var p := Props.make(kind, Transform3D(Basis.IDENTITY, cat.global_transform * Vector3(0.0, 0.02, -0.22)), {}, false)
	await wait(4)
	(cat.get_node(^"Mouth") as CatMouth)._grab(p)
	return p


func _is_home(why: String) -> void:
	var cat := _cat()
	expect(not depot.inside and not depot.is_travelling and Props.INSIDE.has_point(cat.global_position + Vector3.UP * 0.1), "%s: the cat is in the house at once: %s" % [why, cat.global_position])
	expect(World.house.visible and not depot.place.visible and not cat.locked and cat.mode == Cat.Mode.GROUND and depot.way_in.travel.eyes.amount < 0.01 and not World.cam.guide.is_valid(), "%s: the house is awake, the cat has its keys and its eyes" % why)


# --- the parts ---

## As a person does it: walk there, jump in, sit still.
func _in() -> void:
	await load_place([&"none"])
	await secs(1.0)
	var cat := _cat()
	cat.teleport(Vector3(1.35, 0.02, 4.10), -PI * 0.5)
	await secs(0.4)
	await press("use", 0.1)
	expect(await _until(func() -> bool: return depot.is_travelling, 10.0) >= 0.0, "the key takes it into the box, and the box begins: %s" % cat.global_position)
	expect(await _until(func() -> bool: return depot.way_in._drives, 5.0) >= 0.0, "it is dark, and somebody drives")
	hold("right")
	await secs(0.8)
	var at: Vector3 = cat.stunt.at.origin
	release("right")
	expect(at.x > 0.02, "it slides to the side: %.3f" % at.x)
	await press("paw", 0.1)
	expect(await _until(func() -> bool: return cat.stunt.how == &"push", 0.5) >= 0.0, "a paw goes out of the hole")
	await press("jump", 0.1)
	await secs(0.3)
	expect(cat.mode == Cat.Mode.RIDE, "the lid is shut")
	expect(await _until(func() -> bool: return depot.inside, 30.0) >= 0.0, "the hall is awake")
	await secs(0.6)
	await press("jump", 0.1)
	expect(await _until(func() -> bool: return not depot.is_travelling, 1.0) >= 0.0, "the jump key bursts the lid")
	expect(cat.mode == Cat.Mode.RIDE and cat.global_position.y > 1.9 and not cat.locked, "it sits in the open box on the belt: %s" % cat.global_position)
	await secs(1.3)
	expect(not World.cam.guide.is_valid() and depot.way_in._filters.is_empty(), "the eye and the ears of the game are back")
	var z := cat.global_position.z
	await secs(1.0)
	expect(z - cat.global_position.z > 0.5, "the belt carries it: %.2f m in a second" % (z - cat.global_position.z))
	await press("jump", 0.1)
	await secs(0.2)
	expect(cat.mode != Cat.Mode.RIDE, "and it jumps out")
	await secs(2.0)
	expect(cat.rescues == 0 and depot.inside, "nobody had to rescue it: %s" % cat.global_position)
	cat.teleport(Depot.HERE, 0.0)
	await secs(0.5)
	expect(depot.way_out.box != null and depot.way_out.box.global_position.distance_to(Depot.at(-14.0, 0.5, 21.0)) < 3.0, "the box waits at the van")


func _out() -> void:
	var words := []
	var news := []
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: words.append(id))
	await there([&"none"])
	depot.arrived.connect(func(label: StringName, thing: Prop) -> void: news.append([label, thing]))
	await _sit_in(depot.way_out.box)
	expect(await _until(func() -> bool: return depot.is_travelling, 3.0) >= 0.0, "it sits in the box in the van")
	expect(await _until(func() -> bool: return not depot.is_travelling, 9.0) >= 0.0 and not depot.inside and World.house.visible, "and is driven home")
	await secs(0.4)
	expect(_home_box().holds(_cat()) and _cat().mode == Cat.Mode.GROUND, "it stands in the box beside the front door: %s" % _cat().global_position)
	expect(words.count(&"depot_home") == 1 and news == [[&"", null]], "one trick, no label: %s %s" % [words, news])
	await secs(3.0)
	expect(not depot.is_travelling, "and is not posted again by itself")
	await depot.enter(&"test")
	depot.tags.put(_cat(), &"heavy")
	depot.tags.put(_cat(), &"return")
	put_cat(depot.way_out.box.global_position + Vector3(0.0, 0.0, -0.9), PI)
	expect(await _until(func() -> bool: return depot.is_travelling, 3.0) >= 0.0, "a cat with RETURN is taken in")
	expect(await _until(func() -> bool: return news.size() == 2, 9.0) >= 0.0 and news[1][0] == &"heavy", "and the box carries the label that it wore before: %s" % [news])


func _carry() -> void:
	await load_place([&"none"])
	await depot.build(true)
	var cat := _cat()
	cat.teleport(Vector3(1.4, 0.02, 3.4), 0.0)
	await secs(0.2)
	var coin := await _hand(&"coin")
	expect(cat.holding == coin, "a coin in the mouth")
	await _sit_in(_home_box())
	await _until(func() -> bool: return depot.is_travelling, 3.0)
	await _until(func() -> bool: return not depot.is_travelling, 20.0)
	expect(depot.inside and cat.holding == coin and coin.visible and Depot.is_in(coin.global_position), "it comes along: %s" % coin.global_position)
	await _sit_in(depot.way_in.hall_box)
	var got := []
	depot.arrived.connect(func(_l: StringName, thing: Prop) -> void: got.append(thing))
	await depot.leave(&"van")
	await secs(0.3)
	expect(cat.holding == coin and coin.visible and got == [coin] and Props.INSIDE.has_point(coin.global_position) and Props.INSIDE.has_point(coin.home.origin), "and home again: %s" % coin.global_position)
	(cat.get_node(^"Mouth") as CatMouth).drop()
	await depot.enter(&"test")
	var lost := await _hand(&"button")
	lost.home = Transform3D(Basis.IDENTITY, Vector3(2.0, 0.02, 2.0))
	(cat.get_node(^"Mouth") as CatMouth).drop()
	await secs(0.6)
	expect(Depot.is_in(lost.global_position), "a button lies in the Depot: %s" % lost.global_position)
	await depot.leave(&"test")
	expect(lost.global_position.distance_to(Vector3(2.0, 0.02, 2.0)) < 0.05 and lost.visible, "and is in its place again after the visit")


## During the two seconds of the flaps.
func _cancel() -> void:
	await load_place([&"none"])
	await secs(0.5)
	var cat := _cat()
	cat.teleport(Vector3(1.0, 0.02, 2.6), 0.0)          # who has just come home in the box is not posted again before it has left it
	await secs(0.2)
	for key: String in ["jump", "back"]:
		await _sit_in(_home_box())
		expect(await _until(func() -> bool: return depot.is_travelling, 3.0) >= 0.0, "it begins")
		await secs(1.0)
		await press(key, 0.4)
		await secs(0.2)
		expect(not depot.is_travelling and not depot.inside and cat.mode != Cat.Mode.RIDE, "%s: it is out again" % key)
		await secs(1.5)
		expect(World.house.visible and _home_box().open_share > 0.45, "the box is open again, the cat at %s" % cat.global_position)
		cat.teleport(Vector3(1.0, 0.02, 2.6), 0.0)
		await secs(0.4)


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
	for n in World.stage.get_children(): if n != depot and n != World.cat and n != World.cam and n.name != &"PawMark": d["%s %d" % [n.name, n.get_index()]] = [n.get("visible"), n.process_mode, n.is_processing(), n.is_physics_processing(), n.is_processing_input()]
	var busy := 0
	var todo: Array[Node] = [World.house]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		busy += int(n.is_processing()) + int(n.is_physics_processing())
		todo.append_array(n.get_children())
	d["busy nodes of the house"] = busy
	d["nodes"] = World.stage.find_children("*", "", true, false).filter(func(n: Node) -> bool: return not n is Grains and not n is OmniLight3D).size()          # flakes that lie about, and the spare lamps of MoverLamps
	return d


func _compare(before: Dictionary, after: Dictionary) -> void:
	var other := []
	for k: String in before:
		if str(before[k]) != str(after.get(k)): other.append("%s: %s -> %s" % [k, str(before[k]).left(150), str(after.get(k)).left(150)])
	for k: String in after: if not before.has(k): other.append("new: " + k)
	expect(other.is_empty(), "%d values are the same, %d are not" % [before.size() - other.size(), other.size()])
	for o: String in other.slice(0, 12): print("        ", o)


func _house() -> void:
	await load_place()
	await depot.build(true)
	await secs(2.0)
	_cat().teleport(depot.Things.BESIDE, 0.0)
	await secs(2.5)
	var before := _state()
	depot.enter(&"test")
	expect(depot.inside, "a built place is there within the same call")
	hold("forward")
	await secs(1.5)
	release("forward")
	_cat().weight = 9.0
	_cat().light_bones = 0.5
	World.noise(Depot.at(4.0, 1.0, 0.0), 1.0, &"break", null)
	Bus.mischief.emit(&"broke", null, 5, Depot.at(3.0, 0.4, 0.0))
	await secs(12.0)
	depot.leave(&"test")
	expect(not depot.inside, "and gone within the same call")
	var after := _state()
	if World.sim: after["rules"][4] = before["rules"][4]          # what was broken there counts, that is wanted
	_compare(before, after)
	await secs(3.0)
	expect(World.house.visible and _cat().rescues == 0, "the house goes on")
	if World.human: expect(World.human.is_physics_processing() or World.human.is_processing(), "Robin goes on")


func _saved() -> Dictionary:
	(World.sim as Sim).leave()
	return Save.read()


## Needs --life=<name>, or nothing is saved in a test.
func _quit() -> void:
	await load_place([&"none"])
	await depot.build(true)
	var sim := World.sim as Sim
	sim.begin_life()
	expect(depot.kept(&"movers").is_empty(), "a new life knows nothing of the Depot")
	await depot.enter(&"test")
	depot.kept(&"movers")["best"] = 3
	await secs(0.5)
	var hour: float = World.clock.hour
	World.set_state(&"title")
	_is_home("title")
	var d := _saved()
	expect(not d.is_empty() and Save.valid(d), "the saved life is a good one")
	expect(int(d.get("more", {}).get("depot", {}).get("movers", {}).get("best", 0)) == 3, "it knows the best of the Depot")
	expect(absf(float(d.get("hour", 0.0)) - hour) < 0.01, "and the hour of the house: %.2f" % float(d.get("hour", 0.0)))
	World.set_state(&"playing")
	await depot.enter(&"test")
	World.main.get_node(^"Spells").notification(NOTIFICATION_WM_CLOSE_REQUEST)
	_is_home("quit")
	expect(Save.valid(_saved()), "the saved life is a good one again")
	for wait_for: float in [0.9, 2.2, 4.0, 6.4]:          # flaps, dark, dark, on the belt
		_cat().teleport(_home_box().global_transform * Vector3(0.0, 0.03, 0.05), 0.0)
		depot.enter(&"box")
		await secs(wait_for)
		World.set_state(&"title")
		_is_home("title after %.1f s" % wait_for)
		World.set_state(&"playing")
		await secs(0.4)
	for wait_for: float in [0.5, 2.0]:
		await depot.enter(&"test")
		depot.leave(&"van")
		await secs(wait_for)
		World.set_state(&"title")
		_is_home("title on the way home after %.1f s" % wait_for)
		World.set_state(&"playing")
		await secs(0.4)
	expect(not depot.is_travelling and not depot.inside and _cat().rescues == 0, "and nothing comes later")
	expect(sim._unpack(d), "the life opens again")
	expect(int(depot.kept(&"movers").get("best", 0)) == 3, "with the best of the Depot")
	(d.more as Dictionary).erase("depot")
	expect(sim._unpack(d) and depot.kept(&"movers").is_empty(), "a life without the key opens too")


func _many() -> void:
	await load_place()
	var visits: int = depot.visits
	await there()
	await home()
	await secs(1.5)
	var count := func() -> int: return World.stage.find_children("*", "", true, false).filter(func(n: Node) -> bool: return not n is Grains and not n is OmniLight3D).size()          # flakes that lie about, and the spare lamps of MoverLamps
	await depot.enter(&"box")
	await depot.leave(&"van")
	var nodes: int = count.call()
	var things := Props.all.size()
	for i in 5:
		await depot.enter(&"box")
		await secs(0.2)
		if i == 2: depot.leave(&"test")
		else: await depot.leave(&"van")
		depot.leave(&"title")          # twice is not once too often
		await secs(0.1)
	await secs(3.0)
	expect(count.call() <= nodes, "no nodes are left over: %d -> %d" % [nodes, count.call()])
	expect(Props.all.size() == things, "no thing is lost: %d" % things)
	expect(depot.visits - visits == 7 and _cat().rescues == 0 and Props.found == 0, "seven visits, no rescue: %d, %d, %d" % [depot.visits - visits, _cat().rescues, Props.found])


# --- pictures ---

## At these moments (ticks after the start) one picture with the camera of the game, all in one file.
func _strip(file: String, at: Array, act := Callable()) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("depot"))
	var list: Array[Image] = []
	var from := Engine.get_physics_frames()
	for n: int in at:
		while Engine.get_physics_frames() - from < n: await get_tree().process_frame
		if act.is_valid(): act.call(n)
		list.append(await picture(480))
	paste(file, list, 4)


func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("depot"))
	await load_place()
	await depot.build(true)
	_cat().teleport(Vector3(1.35, 0.02, 4.10), -PI * 0.5)
	await secs(0.5)
	await sheet("depot/box", [[Vector3(1.1, 0.35, 3.3), Vector3(2.05, 0.15, 4.10), 45.0], [Vector3(1.45, 0.55, 3.9), Vector3(2.10, 0.12, 4.12), 60.0]], 2, 640)
	game_view()
	await press("use", 0.1)
	await _until(func() -> bool: return depot.is_travelling, 10.0)
	await _strip("depot/film_in", [30, 70, 100, 125, 150, 190, 215, 240, 270, 300, 330, 360, 400, 430, 460, 490], func(n: int) -> void:
		if n == 240: hold("right")
		if n == 300: release("right")
		if n == 330: press("paw", 0.1))


func _film_out() -> void:
	await load_place()
	await depot.build(true)
	depot.enter(&"box")
	await _until(func() -> bool: return depot.inside, 20.0)
	await _strip("depot/film_out", [6, 60, 120, 170, 186, 192, 200, 210, 222, 234, 248, 262, 290, 330, 380, 440])


func _film_home() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("depot"))
	await there()
	await sheet("depot/van", [[depot.way_out.box.global_position + Vector3(-1.2, 0.8, -2.2), depot.way_out.box.global_position, 55.0]], 1, 640)
	game_view()
	await _sit_in(depot.way_out.box)
	await _until(func() -> bool: return depot.is_travelling, 5.0)
	await _strip("depot/film_home", [10, 40, 80, 120, 170, 215, 240, 262, 270, 278, 290, 320])

extends "res://tests/t_under_ways.gd"
## --auto=t_under_tour --ui --mind with the standalone scene. Add --only=cost for timed views.
const Start := preload("res://src/under/start.gd")
const Storm := preload("res://src/under/parts/storm.gd")
const Album := preload("res://tests/t_under_all.gd")
const KEYS := ["forward", "back", "left", "right", "jump", "paw", "meow", "sneak", "sense", "flop"]


func go() -> void:
	if World.sim:
		World.sim.begin_life()
		World.sim.wake_up()
	if wants(&"boot"):
		if World.main.scene_file_path == "res://under.tscn":
			expect(Under.now != null, "the standalone scene installed The Under before play")
		_migration()
	await load_place()
	await under.build(true)
	check_parts()
	if failed: return
	if wants(&"walk"):
		await _crawl_in()
		if not expect(under.inside and not _cat().locked, "crawled through the sofa with the movement keys"): return
		await snap("arrival")
		hold("forward")
		await wait(50)
		release("forward")
		expect(_cat().global_position.x > Under.HERE.x + 0.4, "can walk off the cushion")
	else: await there()
	if wants(&"machines"): await _machines()
	if wants(&"storm"): await _storm()
	if wants(&"chaos"): await _chaos()
	if World.arg("only") != "" and wants(&"cost"): await _cost_views()
	if wants(&"leave"):
		game_view()
		await _jump_on_bellows()
		expect(await _until(func() -> bool: return under.is_travelling, 3.0) >= 0.0, "the bellows launch began")
		await _until(func() -> bool: return not under.inside and not under.is_travelling, 8.0)
		expect(not under.inside and World.house.visible and _cat().is_physics_processing(), "jumped on the bellows and landed at home")
	if under.inside: await home()
	if wants(&"twice"):
		var before := Props.all.size()
		for i in 2:
			await there()
			expect(under.part(&"storm").phase == Storm.REST, "storm at rest on visit %d" % (i + 2))
			await home()
		expect(Props.all.size() == before, "no duplicate props after two more visits")
	expect(_cat().rescues == 0 and not under.is_travelling, "no rescues or stuck transitions")


func _migration() -> void:
	var folder := OS.get_user_data_dir().path_join("test_move_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	var old := folder.path_join("Housecat")
	var new_folder := folder.path_join("Housecat The Under")
	for path in [old, new_folder]: DirAccess.make_dir_recursive_absolute(path)
	var original := old.path_join("life.json")
	var copy := new_folder.path_join("life.json")
	_write_fixture(original, "{}")
	expect(not Start.inherit_life(old, new_folder) and not FileAccess.file_exists(copy), "an invalid life is ignored")
	var contents := JSON.stringify({"version": Save.VERSION, "day": 3, "hour": 11.0})
	_write_fixture(original, contents)
	_write_fixture(old.path_join("settings.cfg"), "[game]\ncat_name=\"Test Cat\"\n")
	expect(Start.inherit_life(old, new_folder) and FileAccess.get_file_as_string(copy) == contents, "a valid old life is copied intact")
	expect(FileAccess.file_exists(new_folder.path_join("settings.cfg")), "settings follow the cat")
	_write_fixture(copy, "newer")
	expect(not Start.inherit_life(old, new_folder) and FileAccess.get_file_as_string(copy) == "newer", "the newer life wins")
	expect(FileAccess.get_file_as_string(original) == contents, "the old life is unchanged")
	for path: String in [old, new_folder]:
		for file in ["life.json", "settings.cfg"]: DirAccess.remove_absolute(path.path_join(file))
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(folder)


func _write_fixture(path: String, data: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(data)
	f.close()


func _machines() -> void:
	var marble: Node3D = under.part(&"cliffs").marble
	marble.shove(marble.ball.global_position, (marble.TO - marble.FROM).normalized() * 1.2)
	look(Vector3(43.0, 5.3, 2.65), marble.ball.global_position)
	await wait(14)
	await snap("marble")
	expect(marble.runs or marble.free != null, "the marble rolls downhill")
	await _until(func() -> bool: return marble.free != null, 35.0)
	expect(marble.free != null, "the marble drops off the ruler above the scale")
	game_view()
	var m: Node = under.part(&"metronome")
	m.rock(1.0)
	expect(m.beat() > 0.0, "metronome ticks")
	var vinyl: Node = under.part(&"vinyl")
	var rpm: float = vinyl.turns(0)
	vinyl.spin(2.0)
	await wait(8)
	expect(vinyl.turns(0) > rpm, "records spin up")
	expect(under.part(&"lost").count()[1] == 5, "five things to bring home")


func _storm() -> void:
	var event := under.part(&"storm") as Storm
	var dust: Node = under.part(&"sneeze")
	var signals := []
	under.storm.connect(func(on: bool, _nozzle: Node3D) -> void: signals.append(on))
	_cat().teleport(Vector3(29.6, 1.16, 14.5), 0.0)
	await wait(18)
	expect(under.part(&"sleeper").is_asleep(), "the sleeper is here")
	event.begin()
	await _until(func() -> bool: return event.phase == Storm.STORM, 60.0)
	if not expect(event.phase == Storm.STORM, "the answer leads into the vacuum"): return
	dust.dust_on(0.95)
	expect(dust.sneeze(), "a sneeze on a moving record during the storm")
	look(Vector3(39.0, 9.0, 7.5), Vector3(39.0, 11.0, -3.0), 78.0)
	await wait(110)
	await snap("up")
	await _until(func() -> bool: return event.phase == Storm.RAIN, 110.0)
	expect(event.phase == Storm.RAIN and signals == [true, false], "the vacuum stops and it rains coins")
	await wait(65)
	await snap("rain")
	game_view()
	expect(Under.is_in(_cat().global_position), "the cat stayed in the hall")
	event.over()


func _chaos() -> void:
	var rng := RandomNumberGenerator.new()
	var exits := []
	under.left.connect(func(how: StringName) -> void: exits.append(how))
	for number in 5:
		rng.seed = 12260 + number
		_cat().teleport(Under.HERE, Under.EAST)
		var safe := true
		var crossings := 0
		for block in 30:
			var key: String = KEYS[rng.randi_range(0, KEYS.size() - 1)]
			hold(key)
			mouse(Vector2(rng.randf_range(-80, 80), rng.randf_range(-15, 15)))
			await wait(20)
			release(key)
			# Jump can land on the bellows among the random controls. Only a
			# completed bellows trip is a legitimate crossing. Continue the run below.
			if under.is_travelling or not under.inside:
				var trip := await _until(func() -> bool: return not under.is_travelling, 10.0)
				var genuine: bool = trip >= 0.0 and exits == [&"bellows"] and not under.inside and Props.INSIDE.has_point(_cat().global_position)
				print("control seed %d at block %d, crossing %s at %s" % [rng.seed, block, exits, _cat().global_position])
				exits.clear()
				if not expect(genuine, "only the bellows can take the player home"): return
				crossings += 1
				await there()
			if not Under.is_in(_cat().global_position):
				if safe: print("outside hall at block %d, %s, mode %s, key %s" % [block, _cat().global_position, _cat().mode, key])
				safe = false
		expect(safe and _cat().rescues == 0, "600 frames of controls, seed %d, %d bellows trips" % [12260 + number, crossings])


func _cost_views() -> void:
	game_view()
	await perf("overlook")
	for id: StringName in [&"crown", &"vinyl", &"dunes", &"east"]:
		var v: Array = Album.VIEWS[id]
		look(v[0], v[1], v[2])
		await wait(20)
		await snap(String(id))
		await perf(String(id))
	var event := under.part(&"storm") as Storm
	event.begin(&"up")
	await wait(70)
	await snap("wind")
	await perf("storm")
	event.over()
	game_view()

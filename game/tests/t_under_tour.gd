extends "res://tests/t_under_ways.gd"
## --auto=t_under_tour --ui --mind with the standalone scene. Add --only=cost for all six
## timed views or --only=pace for the east camera before and during the storm.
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
	if World.arg("only") != "" and (wants(&"cost") or wants(&"pace")):
		await _cost_views()
		if wants(&"pace") and not failed:
			# Measure a second visit without another cold process startup.
			await home()
			await there()
			var first_dir := dir
			dir = dir.path_join("repeat")
			DirAccess.make_dir_recursive_absolute(dir)
			print("  repeat after returning to the hall")
			await _cost_views()
			dir = first_dir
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
	var temp := DirAccess.create_temp("housecat_migration")
	if not expect(temp != null and temp.make_dir("Housecat") == OK and temp.make_dir("Housecat The Under") == OK, "disposable migration folders"): return
	var old := temp.get_current_dir().path_join("Housecat")
	var new_folder := temp.get_current_dir().path_join("Housecat The Under")
	var original := old.path_join("life.json")
	var fresh := old.path_join("life_new.json")
	var before := old.path_join("life_before.json")
	var copy := new_folder.path_join("life.json")
	var local := new_folder.path_join("settings.cfg")
	var settings := "[game]\ncat_name=\"Test Cat\"\n"
	_write_fixture(old.path_join("settings.cfg"), settings)
	var contents := JSON.stringify({"version": Save.VERSION, "day": 3, "hour": 11.0})
	var recovered := JSON.stringify({"version": Save.VERSION, "day": 4, "hour": 7.0})
	var previous := JSON.stringify({"version": Save.VERSION, "day": 2, "hour": 20.0})
	_write_fixture(original, "{}")
	_write_fixture(old.path_join("life_writing.json"), contents)
	expect(not Start.inherit_life(old, new_folder) and DirAccess.get_files_at(new_folder).is_empty(), "invalid life and in-progress write import nothing")
	_write_fixture(original, contents)
	_write_fixture(fresh, recovered)
	_write_fixture(before, previous)
	for name_: String in ["life.json", "life_new.json", "life_before.json", "life_writing.json"]:
		var existing := new_folder.path_join(name_)
		_write_fixture(existing, "local")
		expect(not Start.inherit_life(old, new_folder) and FileAccess.get_file_as_string(existing) == "local" and DirAccess.get_files_at(new_folder).size() == 1, "local %s prevents import" % name_)
		DirAccess.remove_absolute(existing)

	var blocked := new_folder.path_join(Start._import_temp("life.json"))
	if not expect(DirAccess.make_dir_absolute(blocked) == OK, "obstruct life staging"): return
	expect(not Start.inherit_life(old, new_folder) and DirAccess.get_files_at(new_folder).is_empty(), "failed import leaves all save and settings paths free")
	DirAccess.remove_absolute(blocked)
	_write_fixture(blocked, "{\"version\":")
	expect(Start.inherit_life(old, new_folder) and FileAccess.get_file_as_string(copy) == contents, "retry skips an interrupted copy and prefers the primary life")
	expect(FileAccess.get_file_as_string(local) == settings, "settings follow the cat intact")
	expect(FileAccess.get_file_as_string(original) == contents, "the old life is unchanged")
	DirAccess.remove_absolute(copy)
	DirAccess.remove_absolute(blocked)

	var chosen := "[game]\ncat_name=\"Local Cat\"\n"
	_write_fixture(local, chosen)
	_write_fixture(original, "{\"version\":")
	expect(Start.inherit_life(old, new_folder) and FileAccess.get_file_as_string(copy) == recovered, "a whole new life wins over the backup after a partial write")
	expect(FileAccess.get_file_as_string(local) == chosen and FileAccess.get_file_as_string(fresh) == recovered, "local settings and source recovery data survive")
	DirAccess.remove_absolute(copy)
	DirAccess.remove_absolute(local)
	_write_fixture(fresh, "{}")
	blocked = new_folder.path_join(Start._import_temp("settings.cfg"))
	if not expect(DirAccess.make_dir_absolute(blocked) == OK, "obstruct settings staging"): return
	expect(Start.inherit_life(old, new_folder) and FileAccess.get_file_as_string(copy) == previous, "settings failure still reports a successful backup import")
	expect(not FileAccess.file_exists(local) and FileAccess.get_file_as_string(before) == previous, "no partial settings and the backup stays in place")
	expect(not Start.inherit_life(old, new_folder) and FileAccess.get_file_as_string(copy) == previous, "the imported life is never replaced")


func _write_fixture(path: String, data: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not expect(f != null and f.store_string(data), "write fixture %s" % path.get_file()): return
	f.close()


func _machines() -> void:
	var marble: Node3D = under.part(&"cliffs").marble
	marble.shove(marble.ball.global_position, (marble.TO - marble.FROM).normalized() * 1.2)
	look(Vector3(43.0, 5.3, 2.65), marble.ball.global_position)
	await wait(14)
	await snap("marble")
	expect(marble.runs or marble.loose != null, "the marble rolls downhill")
	await _until(func() -> bool: return marble.loose != null, 35.0)
	expect(marble.loose != null, "the marble drops off the ruler above the scale")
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
	var vp := get_viewport()
	if not expect(DisplayServer.get_name() != "headless" and not OS.get_cmdline_args().has("--fixed-fps")
			and vp.get_visible_rect().size == Vector2(1920, 1080) and is_equal_approx(vp.scaling_3d_scale, 1.0),
			"real-time native 1920 x 1080"): return
	var cap := Engine.max_fps
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var env: Environment = under.air.env
	print("  quality %s, scale %.2f, MSAA %dx, SSAO %s, SSR %s, fog %s, vsync %s" % [
		Cfg.v("video/quality"), vp.scaling_3d_scale, 1 << vp.msaa_3d, env.ssao_enabled, env.ssr_enabled,
		env.volumetric_fog_enabled, DisplayServer.window_get_vsync_mode()])
	game_view()
	if wants(&"cost"):
		await perf("overlook")
		for id: StringName in [&"crown", &"vinyl", &"dunes"]:
			var v: Array = Album.VIEWS[id]
			look(v[0], v[1], v[2])
			await wait(20)
			await snap(String(id))
			await perf(String(id))
	var east: Array = Album.VIEWS[&"east"]
	look(east[0], east[1], east[2])
	await secs(2.0) # Allow the arrival exposure to settle even in the two-view run.
	await snap("east", 0)
	await wait(20)
	await _pace("east")
	var event := under.part(&"storm") as Storm
	var glass: Node3D = under.part(&"cliffs").marble.ball
	print("  marble in east view: %.2f m, in frustum %s, pixel %s" % [
		eye.global_position.distance_to(glass.global_position), eye.is_position_in_frustum(glass.global_position),
		eye.unproject_position(glass.global_position)])
	event.begin(&"up")
	# Snapshot and flush the readback ahead of the timed interval, at the
	# same point in the nozzle's path regardless of how fast we render.
	if expect(await _until(func() -> bool: return event.now >= 1.5) >= 0.0, "storm in motion"):
		await snap("wind", 0)
		if expect(await _until(func() -> bool: return event.now >= 2.0) >= 0.0, "storm reached two seconds"):
			await get_tree().process_frame
			await _pace("storm", event)
			if wants(&"pace") and expect(await _until(func() -> bool: return event.now >= 19.0, 40.0) >= 0.0, "reached late storm"):
				await get_tree().process_frame
				await _pace("storm_peak", event)
				await snap("aloft", 0)
			_heavy_meshes()
	event.over()
	game_view()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), false)
	Engine.max_fps = cap


## Capture wall time between consecutive process frames. TIME_PROCESS is
## the cached engine monitor printed by Bench.perf, not per-frame script time.
## Keep formatting and file IO out of both the measured interval and its warmup.
func _pace(label: String, event: Storm = null) -> void:
	const SECONDS := 4
	const BUDGET := 1000.0 / 60.0
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	var tree := get_tree()
	var elapsed: Array[int] = []
	var frame: Array[float] = []
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	var draws: Array[int] = []
	var shadow_draws: Array[int] = []
	var tris: Array[int] = []
	var shadow_tris: Array[int] = []
	var logic := 0.0
	var first := event.now if event else 0.0
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < SECONDS * 1000000:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		elapsed.append(now - start)
		frame.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
		draws.append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		shadow_draws.append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		tris.append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		shadow_tris.append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		logic += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var n := frame.size()
	var bins: Array[int] = []
	bins.resize(SECONDS)
	bins.fill(0)
	var missed := 0
	var gpu_total := 0.0
	var cpu_total := 0.0
	var visible_calls := 0
	var shadow_calls := 0
	var visible_faces := 0
	var shadow_faces := 0
	var rows := PackedStringArray(["elapsed_us,frame_ms,gpu_ms,render_cpu_ms,visible_draws,shadow_draws,visible_primitives,shadow_primitives"])
	for i in n:
		var second := (elapsed[i] - 1) / 1000000
		if second < SECONDS: bins[second] += 1
		if frame[i] > BUDGET: missed += 1
		gpu_total += gpu[i]
		cpu_total += cpu[i]
		visible_calls += draws[i]
		shadow_calls += shadow_draws[i]
		visible_faces += tris[i]
		shadow_faces += shadow_tris[i]
		rows.append("%d,%.3f,%.3f,%.3f,%d,%d,%d,%d" % [elapsed[i], frame[i], gpu[i], cpu[i], draws[i], shadow_draws[i], tris[i], shadow_tris[i]])
	frame.sort()
	var fps := n * 1e6 / (last - start)
	var p95 := frame[ceili(n * 0.95) - 1]
	var steady := fps >= 60.0 and int(bins.min()) >= 60 and p95 <= BUDGET
	print("  speed %s: %.0f fps, longest %.1f ms, gpu %.1f ms, render cpu %.1f ms, logic %.1f ms, %d draws, %.2f M triangles, window %s" % [
		label, fps, frame[-1], gpu_total / n, cpu_total / n, logic / n, (visible_calls + shadow_calls) / n,
		(visible_faces + shadow_faces) / (n * 1e6), vp.get_visible_rect().size])
	print("  pace %s: %.2f fps, p50 %.2f p95 %.2f ms, seconds %s, %d/%d over budget, sustained 60 %s" % [
		label, fps, frame[ceili(n * 0.5) - 1], p95, bins, missed, n, steady])
	print("  passes %s: visible %.1f draws %.3f M triangles, shadow %.1f draws %.3f M triangles" % [
		label, float(visible_calls) / n, visible_faces / (n * 1e6), float(shadow_calls) / n, shadow_faces / (n * 1e6)])
	if event: print("  %s sample from %.2f to %.2f s" % [label, first, event.now])
	var file := FileAccess.open(dir.path_join(label + ".csv"), FileAccess.WRITE)
	if file:
		file.store_string("\n".join(rows) + "\n")
		file.close()
	expect(file != null and gpu.max() > 0.0, "%s recorded rendered frames" % label)


## After timing, find the largest batches in the hall without downloading
## vertex buffers. These are source triangles, before culling and shadows.
func _heavy_meshes() -> void:
	var sizes := {}
	var counts := {}
	for node: GeometryInstance3D in under.place.find_children("*", "GeometryInstance3D", true, false):
		var mesh: ArrayMesh
		var copies := 1
		if node is MeshInstance3D:
			mesh = node.mesh as ArrayMesh
		elif node is MultiMeshInstance3D and node.multimesh != null:
			mesh = node.multimesh.mesh as ArrayMesh
			copies = node.multimesh.visible_instance_count
			if copies < 0: copies = node.multimesh.instance_count
		if not mesh or copies == 0 or not node.is_visible_in_tree(): continue
		if not sizes.has(mesh):
			var triangles := 0
			for i in mesh.get_surface_count():
				if mesh.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES: continue
				var n := mesh.surface_get_array_index_len(i)
				triangles += (n if n > 0 else mesh.surface_get_array_len(i)) / 3
			sizes[mesh] = triangles
		counts[under.place.get_path_to(node)] = sizes[mesh] * copies
	var paths := counts.keys()
	paths.sort_custom(func(a: NodePath, b: NodePath) -> bool: return counts[a] > counts[b])
	for i in mini(12, paths.size()):
		print("  source %d triangles  %s" % [counts[paths[i]], paths[i]])

extends CatBench
## The browser version, in the page (tools/export_web.sh starts it there: ?args=--auto=t_browser) or on a PC with --rendering-method gl_compatibility: sounds without a sound thread, lines, music, the saved life, keys that a browser leaves alone.
## --only=sound,life,play,speed


func go() -> void:
	var only := World.arg("only")
	for part: String in ["sound", "life", "play", "speed", "scripts"]:
		if only != "" and not only.split(",").has(part): continue
		await call(part)


func sound() -> void:
	expect(World.web, "there are no compute shaders here")
	if not expect(Sfx.ready_ and Sfx.bank != null, "the sounds came out of the pack"): return
	expect(Sfx.bank.takes.size() > 380, "%d names, %.1f MB" % [Sfx.bank.takes.size(), Sfx.bank.bytes / 1048576.0])
	var from := Sfx.played
	Sfx.play(&"glass_break", World.cat.global_position)
	expect(Sfx.played == from + 1, "a glass is heard")
	Voice.say("Smokey, off!", &"scold")
	await secs(0.3)
	expect(Voice.speaks(), "Robin speaks")
	var open := 0.0
	for i in 30:
		open = maxf(open, Voice.mouth())
		await wait(2)
	expect(open > 0.2, "the lips move (%.2f)" % open)
	var other := WebSounds.line("The purple submarine is under the SOFA again.", &"sigh")
	expect(not other.is_empty() and other.stream.get_length() > 0.5, "a line that nobody has written gets a similar one")
	Music.tension = 0.9
	await secs(1.5)
	expect(Music.playing == Band.SWING, "the trio swings (%d)" % Music.playing)
	Music.tension = -1.0


func life() -> void:
	Save.file = "user://life_test_page.json"
	var number := randi() % 100000
	expect(Save.write({"name": "Page", "day": number}), "a life can be written")
	expect(int(Save.read().get("day", 0)) == number, "and read again")
	Save.erase()
	expect(Controls.label("sneak") == ("C" if WebPage.here else "Ctrl"), "sneaking lies on %s" % Controls.label("sneak"))
	expect(OS.is_userfs_persistent(), "the folder user:// stays")


func play() -> void:
	game_view()
	var from: Vector3 = World.cat.global_position
	hold("forward")
	await secs(1.5)
	release("forward")
	expect(from.distance_to(World.cat.global_position) > 0.4, "the cat walks (%.1f m)" % from.distance_to(World.cat.global_position))
	press("jump")
	await secs(0.8)
	press("flop")
	await secs(1.0)
	expect(World.cat.mode == Cat.Mode.FLOP, "and lets go of its bones")
	press("flop")
	await secs(0.5)


func speed() -> void:
	game_view()
	await secs(1.0)
	await _speed("the game's own view")
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _speed("the same, everything rests")
	get_viewport().disable_3d = true
	await _speed("the same, nothing is drawn")
	get_viewport().disable_3d = false
	get_tree().paused = false


func _speed(what: String) -> void:
	await perf(what, 5.0)
	print("    physics %.1f ms for each step, %d nodes, %d objects drawn, %d MB of pictures and points" % [Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


## Which scripts cost how much: all of them stop working by themselves, and this calls them with a stopwatch. --secs=8, --walk: while the cat walks.
func scripts() -> void:
	game_view()
	await secs(1.0)
	if World.args.has("walk"): hold("forward")
	var each: Array[Node] = []
	var step: Array[Node] = []
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if n == self or n.get_script() == null: continue
		if n.is_processing() and n.has_method(&"_process"):
			each.append(n)
			n.set_process(false)
		if n.is_physics_processing() and n.has_method(&"_physics_process"):
			step.append(n)
			n.set_physics_process(false)
	each.sort_custom(func(a: Node, b: Node) -> bool: return a.process_priority < b.process_priority)
	step.sort_custom(func(a: Node, b: Node) -> bool: return a.process_physics_priority < b.process_physics_priority)
	var cost := {}          # name -> [microseconds, calls, worst, nodes]
	var all := [0, 0, 0, 0]          # pictures, steps, microseconds in pictures, in steps
	var run := func(list: Array[Node], what: StringName, mark: String, k: int) -> void:
		var dt := get_process_delta_time() if k == 0 else get_physics_process_delta_time()
		var t00 := Time.get_ticks_usec()
		for n in list:
			if not is_instance_valid(n) or not n.is_inside_tree() or not n.can_process(): continue
			var t0 := Time.get_ticks_usec()
			n.call(what, dt)
			var t := Time.get_ticks_usec() - t0
			if not is_instance_valid(n): continue
			var g: Script = n.get_script()
			var name_ := mark + (g.resource_path.get_file() if g.resource_path != "" else "%s (%s)" % [n.name.rstrip("0123456789"), n.get_class()])
			var c: Array = cost.get_or_add(name_, [0, 0, 0, {}])
			c[0] += t
			c[1] += 1
			c[2] = maxi(c[2], t)
			c[3][n.get_instance_id()] = true
		all[k] += 1
		all[2 + k] += Time.get_ticks_usec() - t00
	var a := run.bind(each, &"_process", "", 0)
	var b := run.bind(step, &"_physics_process", "step ", 1)
	get_tree().process_frame.connect(a)
	get_tree().physics_frame.connect(b)
	var t1 := Time.get_ticks_usec()
	await secs(float(World.arg("secs")) if World.arg("secs") != "" else 8.0)
	var took := (Time.get_ticks_usec() - t1) / 1000.0
	get_tree().process_frame.disconnect(a)
	get_tree().physics_frame.disconnect(b)
	print("  scripts: %d pictures of %.1f ms, %.1f ms of it in _process (%d nodes), %.1f ms in %.1f steps (%d nodes)" % [all[0], took / all[0], all[2] / 1000.0 / all[0], each.size(), all[3] / 1000.0 / all[0], float(all[1]) / all[0], step.size()])
	var names := cost.keys()
	names.sort_custom(func(x: String, y: String) -> bool: return cost[x][0] > cost[y][0])
	for i in mini(34, names.size()):
		var c: Array = cost[names[i]]
		print("  COST %5.2f ms a picture, worst %5.1f, %4d nodes  %s" % [c[0] / 1000.0 / all[0], c[2] / 1000.0, c[3].size(), names[i]])
	for n in each: if is_instance_valid(n): n.set_process(true)
	for n in step: if is_instance_valid(n): n.set_physics_process(true)

extends CatBench
## The browser version, in the page (tools/export_web.sh starts it there: ?args=--auto=t_browser) or on a PC with --rendering-method gl_compatibility: sounds without a sound thread, lines, music, the saved life, keys that a browser leaves alone.
## --only=sound,life,play,speed


func go() -> void:
	var only := World.arg("only")
	for part: String in ["sound", "life", "play", "speed"]:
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

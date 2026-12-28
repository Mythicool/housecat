extends "res://tests/under_bench.gd"
## What must never cost the player a life or a page of it (docs/under/REVIEW.md: life1 to life5, home1).
## --auto=t_under_safe --mods=core,gen,house,props,cat,human,sim,ui,goat --ui --mind --only=door,pictures,mouth,diary
## Four parts stand alone, because they close the game, and the run has to end by itself with exit 0 (tools/under/ends.sh runs all of them):
## --only=reading while the shaders are read (exit2), --only=translating while the job prepares them, --only=closing while the hall is being built, --only=leaving right after a visit, while a job on another core still goes on (exit1)

const Start := preload("res://src/under/start.gd")
const OneCopy := preload("res://src/under/one_copy.gd")


func go() -> void:
	if World.arg("only") in ["reading", "translating", "closing", "leaving"]:
		await call("_" + World.arg("only"))
		return
	if wants(&"door"): _door()
	if wants(&"pictures"): _pictures()
	if wants(&"mouth"): await _mouth()
	if wants(&"diary"): await _diary()


## Two copies: the second one must notice the first, and a stranger on the port must keep nobody from playing.
func _door() -> void:
	var port := 47300 + randi() % 400
	expect(not OneCopy.is_second(port), "the first copy plays")
	var first: TCPServer = OneCopy._door
	var host := Thread.new()
	host.start(func() -> void:
		var guests: Array[StreamPeerTCP] = []
		for i in 150:
			if first.is_connection_available():
				guests.append(first.take_connection())
				guests[-1].put_data(OneCopy.OWN.to_utf8_buffer())
			OS.delay_msec(10))
	expect(OneCopy.is_second(port), "a second copy is noticed")
	host.wait_to_finish()
	first.stop()
	var stranger := TCPServer.new()
	stranger.listen(port + 1, "127.0.0.1")
	expect(not OneCopy.is_second(port + 1), "a stranger on this port keeps nobody from playing")
	stranger.stop()
	expect(not OneCopy.is_second(port + 2), "and a third port is free")
	OneCopy.keep_the_door(self)          # stays open until the program ends: it has to end without a crash


func _pictures() -> void:
	var temp := DirAccess.create_temp("housecat_pictures")
	for d in ["old/album", "old/replay", "new", "poor", "new2"]: temp.make_dir_recursive(d)
	var at := temp.get_current_dir()
	var life := JSON.stringify({"version": Save.VERSION, "day": 3, "hour": 11.0})
	for f: Array in [["old/album/a.webp", "a picture"], ["old/replay/b.film", "a film"], ["old/life.json", life], ["poor/life.json", life]]:
		var w := FileAccess.open(at.path_join(f[0]), FileAccess.WRITE)
		w.store_string(f[1])
		w.close()
	expect(Start.inherit_life(at.path_join("old"), at.path_join("new")), "the old life is taken over")
	expect(FileAccess.get_file_as_string(at.path_join("new/album/a.webp")) == "a picture" and FileAccess.get_file_as_string(at.path_join("new/replay/b.film")) == "a film", "its pictures and films come along")
	expect(FileAccess.get_file_as_string(at.path_join("old/album/a.webp")) == "a picture" and FileAccess.get_file_as_string(at.path_join("old/life.json")) == life, "the old folder is as before")
	expect(Start.inherit_life(at.path_join("poor"), at.path_join("new2")), "a life without pictures comes along too")


func _mouth() -> void:
	await there()
	var ring := (under.part(&"lost").get("relics") as Dictionary).get("ring") as Prop
	if not expect(is_instance_valid(ring) and ring.has_meta(&"lost"), "the ring lies in the hall"): return
	var before: Dictionary = under.kept(&"lost").duplicate(true)
	var cat := World.cat as Cat
	if World.arg("plain") != "":          # for comparison: the same visit without anything in the mouth
		await home()
		return
	cat.holding = ring
	expect((under.pack().get("lost", {}) as Dictionary).get("ring", "") in ["home", "found"], "a ring in the mouth is saved as brought home")
	expect(under.kept(&"lost") == before, "and nothing changes for the game that goes on")
	cat.holding = null
	expect(not (under.pack().get("lost", {}) as Dictionary).has("ring") or before.has("ring"), "a ring that lies in the hall is not")
	await home()


func _diary() -> void:
	var sim := World.sim as Sim
	sim.begin_life()
	sim.wake_up()
	await load_place()
	await under.build(true)
	var visitor := VisitorNight.now
	World.clock.set_time(22.42, 3)
	World.clock.speed = 1.0
	World.clock.running = true
	sim.mischief.today = 503
	visitor.begin(&"work")
	await wait(420)
	if not expect(visitor.is_on(), "the visitor works at night"): return
	await under.enter(&"sofa")
	await wait(60)
	expect(sim._told_day != 3, "no page while the cat is below")
	await under.leave(&"bellows")
	await wait(120)
	expect(sim._told_day == 3, "the page of this day is written after the return")
	expect(not under.way_in.travel.on, "and the way home is over")
	if World.state == &"paused": World.ui.go_on()


func _closing() -> void:
	await load_place()
	under.build()
	var same := []
	var n := 0
	for i in 6000:
		await get_tree().process_frame
		var due: bool = under.shell != null and under.shell.get_node_or_null(^"Ground") != null and under.shell.get_node_or_null(^"LostInTheDust") == null
		n = n + 1 if due and not under._jobs.is_empty() and under._jobs == same else 0
		same = under._jobs.duplicate()
		if n >= 14 or under.is_built: break
	expect(n >= 14, "the builder on the other core is in the middle of its work")
	_close()


## The window is closed while the shaders of the place are read. A job of ours called load() once. That waits for the main core, which waited for the job, and the program stayed for ever.
func _reading() -> void:
	await load_place()
	under.build()
	var n := 0
	for i in 6000:
		await get_tree().process_frame
		if under._now_builds == &"shaders": n += 1
		if n >= 2: break
	expect(n >= 2 and not under.Reader._is_done, "the shaders are being read")
	_close()


## The same a moment later: everything is read, and the job prepares it for the card.
func _translating() -> void:
	await load_place()
	under.build()
	for i in 6000:
		if under.Reader._job >= 0: break
		await get_tree().process_frame
	expect(under.Reader._job >= 0 and not under.Reader._is_done, "the job works on the shaders")
	_close()


func _close() -> void:
	print("RESULT ok, the game closes now. A run that does not end by itself with exit 0 has failed.")
	get_tree().quit()
	await wait(3)


## The first visit of a game that is over before the map of the floor is drawn. The job for it was left behind once, and the program crashed at its very end.
func _leaving() -> void:
	await load_place()
	under.build(true)
	var floor_: ShaderMaterial
	for i in 6000:
		await get_tree().process_frame
		if under.is_built and not under._jobs.is_empty(): break
	floor_ = (under.shell.find_child("Ground", true, false) as MeshInstance3D).mesh.surface_get_material(0)
	expect(under.is_built and not under._jobs.is_empty() and floor_.get_shader_parameter("feet") == null, "the hall is built, and the map of the floor is being drawn")
	await under.enter(&"test")
	await under.leave(&"test")
	print("  jobs that still go on: ", under._jobs.size())
	_close()

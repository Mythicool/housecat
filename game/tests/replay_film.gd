extends CatBench
## Films of the pet cameras, no test (that is t_replay). --only=day,evening,own,diary,album,again. Sheets replay_*.jpg
##   TAG=h7 bash tools/gd.sh 170 --resolution 960x540 -- --auto=replay_film --ui --mind --only=day,evening

const F := preload("res://tests/toy_film.gd")
var cat: Cat
var pc: PetCams


func go() -> void:
	cat = World.cat as Cat
	pc = PetCams.me
	World.set_state(&"playing")
	(World.sim as Sim).begin_life()
	(World.sim as Sim).hints.merge({"walk": 1, "jump": 1, "sense": 1, "paw": 1, "notes": 1, "flop": 1, "flip": 1}, true)
	pc.kept.connect(func(f: Film) -> void: print("    kept: ", [f.id, f.kind, snappedf(f.weight, 0.01), f.nr, f.words, f.crimes]))
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void: print("    says: ", w))
	Bus.trick.connect(func(id: StringName, w: String, p: int, _at: Vector3) -> void: print("    trick: ", [id, w, p]))
	if FilmNight.me: FilmNight.me.over.connect(func(h: StringName) -> void: print("    over: ", h, " ", FilmNight.me.seen_tonight))
	World.clock.set_time(16.6)
	World.clock.speed = 1.0
	World.clock.running = true
	await secs(0.5)
	for part in World.arg("only", "day,evening").split(","):
		print("--- ", part)
		await call("_" + part)


func until(test: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if test.call(): return true
		await get_tree().physics_frame
	return false


## Things happen before the cameras.
func _day() -> void:
	game_view()
	cat.teleport(Vector3(-1.4, 0.03, 0.9), 1.6)
	await secs(0.4)
	cat.launch(Vector3(-2.4, 4.6, 0.8), &"sofa")
	await secs(0.35)
	Bus.moment.emit(0.8, cat.global_position)
	await secs(3.5)
	var r := World.human as Human
	r.mind.has_day = false
	r.stop()
	r.teleport(Vector3(-2.6, 0.0, 1.3), 0.4) if r.has_method(&"teleport") else r.set_global_position(Vector3(-2.6, 0.0, 1.3))
	await secs(0.4)
	print("    slip: ", r.fall.slip(&"toy", Vector3(-1.0, 0, 0)) if "fall" in r else "no fall")
	await secs(4.5)
	cat.teleport(Vector3(-4.2, 0.03, -2.6), 0.0)
	await secs(0.5)
	var m := Props.make(&"mug", Transform3D(Basis.IDENTITY, cat.global_position + Vector3(-0.3, 1.0, -0.3)))
	m.who = &"cat"
	m.who_time = Props.now()
	m.linear_velocity = Vector3(0.6, -3.0, 0)
	await secs(4.0)
	r.mind.has_day = true
	print("    films: ", pc.films.map(func(f: Film) -> Array: return [f.kind, f.nr, f.crimes]))
	var list: Array[Image] = []
	for f in pc.films:
		var i := f.tex.get_image()
		i.resize(1200, 270)
		list.append(i)
	paste("replay_films", list, 1)


## Robin on the sofa, seen from the television, and the picture beside it.
func _evening() -> void:
	World.clock.set_time(19.7)
	cat.teleport(Vector3(-0.9, 0.03, 1.1), 2.4)
	var r := World.human as Human
	r.mind._cancel()
	r.mind.row = -1
	r.stop()
	r.teleport(Vector3(r.stand_place(&"sofa")[0].x, 0.0, r.stand_place(&"sofa")[0].z), r.yaw)
	print("    begins: ", await until(func() -> bool: return Television.now.film != null, 50.0), " at ", snappedf(World.clock.hour, 0.01))
	var tv := Television.now._screen.global_transform
	var list: Array[Image] = []
	var both := func() -> void:
		var h := r.motion.head_at()
		look(h + (tv.origin - h).normalized() * 1.25 + Vector3(0, 0.02, 0), h - Vector3(0, 0.12, 0), 46.0)
		await wait(2)
		list.append(await picture(320))
		look(tv.origin + tv.basis.z * 1.15, tv.origin, 46.0)
		await wait(2)
		list.append(await picture(320))
	for i in 10:
		await both.call()
		if World.human.mind.scene == null or World.human.mind.scene.id != &"film_night": break
		await secs(2.6)
	paste("replay_evening", list, 4)
	game_view()
	print("    ends: ", await until(func() -> bool: return pc.shown_day == World.clock.day, 60.0))


## What the player sees: the cat goes to the television and presses use.
func _own() -> void:
	Television.now.switch(false, &"human")
	var tv := Television.now._screen.global_transform
	cat.teleport(tv * Vector3(0.1, -tv.origin.y + 0.03, 1.35), Television.now.global_rotation.y)
	game_view()
	await secs(1.0)
	await press("use")
	await F.film(self, "replay_own", 7.0, 12, 4, 320)


func _diary() -> void:
	(World.ui as Ui).show_diary(Diary.write(World.sim as Sim))
	await secs(11.0)
	await snap("replay_diary", 960)
	(World.ui as Ui).go_on()
	await secs(0.3)


func _album() -> void:
	for i in 27:
		var im := Image.create_empty(384, 216, false, Image.FORMAT_RGB8)
		im.fill(Color.from_hsv(i / 27.0, 0.3, 0.6))
		Album.me.add(im, Album.LINES.run[i % 4], i + 1)
	(World.ui as Ui).show_notes()
	await secs(0.8)
	var a := await picture(640)
	Album.me.leaf((World.ui as Ui).pages, 0)
	await secs(0.8)
	var b := await picture(640)
	paste("replay_album", [a, b] as Array[Image], 2)
	(World.ui as Ui).go_on()


## A run of 300, then the key of the notes. Prints how far everything is from where it was.
func _again() -> void:
	game_view()
	World.human.mind.has_day = false
	cat.teleport(Vector3(-3.6, 0.03, 0.3), -1.2)
	await secs(0.6)
	var list: Array[Prop] = []
	for i in 3: list.append(Props.make(&"mug", Transform3D(Basis.IDENTITY, Vector3(-2.7 + i * 0.12, 1.0 + i * 0.25, 0.25))))
	Bus.trick.emit(&"flip", "Flip", 60, cat.global_position)
	await secs(0.5)
	cat.launch(Vector3(1.6, 5.6, 0.2), &"sofa", Vector2(9.0, 0.0))
	await secs(0.55)
	Bus.trick.emit(&"corkscrew", "Corkscrew", 180, cat.global_position)
	list[0].shove(list[0].global_position, Vector3(0.6, 0.5, 0.0))
	await secs(0.6)
	Bus.trick.emit(&"splat", "Splat", 110, cat.global_position)
	var ok := await until(func() -> bool: return OnceMore.me.offered, 12.0)
	print("    offered: ", ok, "  pictures: ", OnceMore.me.clip.size(), "  things: ", OnceMore.me._things.size(), "  usec: ", OnceMore.me.cost_usec)
	if not ok: return
	await secs(0.5)
	var tab := await picture(640)
	var kept := {}
	OnceMore.me.closed.connect(func() -> void: kept.merge(_state()), CONNECT_ONE_SHOT)
	var before := {}
	Bus.state_changed.connect(func(_s: StringName) -> void: before.merge(_state()), CONNECT_ONE_SHOT)
	await press("notes")
	print("    asked for in the same tick: ", OnceMore.me.on)
	await secs(0.3)
	print("    on: ", OnceMore.me.on, "  eye at ", OnceMore.me._eye.global_position.snappedf(0.01) if OnceMore.me._eye else null)
	var shots: Array[Image] = [tab]
	while OnceMore.me.on and shots.size() < 16:
		shots.append(await picture(320))
		await secs(0.5)
	shots[0].resize(320, 180)
	paste("replay_again", shots, 4)
	await until(func() -> bool: return not OnceMore.me.on, 20.0)
	var after := kept
	var worst := 0.0
	for k: String in before:
		if not after.has(k): continue
		var d := _far(before[k], after[k])
		if d > 0.0005: print("    ", k, " is off by ", d)
		worst = maxf(worst, d)
	print("    worst: %.6f  state %s  paused %s" % [worst, World.state, get_tree().paused])


func _far(a: Variant, b: Variant) -> float:
	if a is Transform3D: return maxf(a.origin.distance_to(b.origin), maxf(a.basis.x.distance_to(b.basis.x), a.basis.y.distance_to(b.basis.y)))
	if a is Vector3: return a.distance_to(b)
	return absf(float(a) - float(b))


func _state() -> Dictionary:
	var d := {"cat": cat.global_transform, "cat_v": cat.velocity, "robin": World.human.global_transform, "points": (World.sim as Sim).mischief.today}
	var b: Node3D = cat.get_meta("body")
	d["body"] = b.transform
	for p in Props.all: d["p%d" % p.get_instance_id()] = p.global_transform
	for p in Props.all: d["v%d" % p.get_instance_id()] = p.linear_velocity
	return d


## What one small picture costs: the graphics card for the small view, and the main thread for asking for it.
func _cost() -> void:
	game_view()
	cat.teleport(Vector3(-3.6, 0.03, 0.3), -1.2)
	var views := [pc.eye._view.get_viewport_rid(), pc.eye._strip.get_viewport_rid(), get_viewport().get_viewport_rid()]
	for v: RID in views: RenderingServer.viewport_set_measure_render_time(v, true)
	await wait(30)
	var alone := []
	for i in 60:
		await get_tree().process_frame
		alone.append(RenderingServer.viewport_get_measured_render_time_gpu(views[2]))
	pc.eye.take(pc.cams[0].lens(), "CAM 1 0:00")
	pc.eye._view.render_target_update_mode = SubViewport.UPDATE_ALWAYS          # for the clock only: a view that is drawn once tells no time
	var card := []
	var proc := []
	for i in 60:
		await get_tree().process_frame
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(views[0]))
		proc.append(RenderingServer.viewport_get_measured_render_time_cpu(views[0]))
	pc.eye._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for r: Array in [alone, card, proc]: r.sort()
	print("    one small picture: card %.2f ms (worst %.2f), processor %.2f ms (worst %.2f), asking for it %.2f ms. The game itself: card %.2f ms" % [card[30], card.back(), proc[30], proc.back(), pc.eye.last_usec / 1000.0, alone[30]])

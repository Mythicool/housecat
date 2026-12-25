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
	await secs(4.0)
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

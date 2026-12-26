extends "res://tests/under_bench.gd"
## The house above. The parts do not need each other:
##   --only=ladder,steps,stop,cushion,hide,love,dust,fingers,give,bat,stroke,home
##   with a window (WIN=1): film_steps film_eye film_fingers. cost: with QUIET=1 on the computer of the user

const OPEN := Vector3(30.0, 0.52, -8.6)          ## a free piece of floor

var part: Node3D
var words := []
var heard := []
var said := []


func go() -> void:
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: words.append(id))
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void: said.append(w))
	for n: StringName in [&"ladder", &"steps", &"stop", &"cushion", &"hide", &"love", &"dust", &"home", &"film_steps", &"film_eye", &"cost"]:
		if (String(n).begins_with("film") or n == &"cost") and World.arg("only") == "": continue
		if wants(n): await call("_" + n)


func _start() -> void:
	await there([&"above", &"sneeze"])
	part = under.part(&"above")
	part.came.connect(func(w: StringName) -> void: heard.append(w))
	part._wait = 1e9


func _cat() -> Cat: return World.cat as Cat


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


func _put(p: Vector3, yaw := 0.0, pitch := CatCamera.RESTING) -> void:
	_cat().teleport(p, yaw)
	await ticks(3)
	_cat().camera.yaw = yaw
	_cat().camera.pitch = pitch
	await ticks(8)


func _until(ok: Callable, most := 40.0) -> bool:
	for i in int(most * 60.0):
		if ok.call(): return true
		await get_tree().physics_frame
	return false


# --- the parts ---

func _ladder() -> void:
	await _start()
	var p := _cat().global_position
	World.noise(p, 0.05, &"step", _cat())
	expect(part.level() == 0.0, "paws are not heard")
	World.noise(p, 0.7, &"bell")
	var bell: float = part.level()
	part.raise(-1.0)
	World.noise(p, 0.7, &"break")
	expect(part.level() > bell * 1.5, "a jar (%.3f) more than a bell (%.3f)" % [part.level(), bell])
	World.noise(Vector3(0, 0, 2), 1.0, &"break")
	var before: float = part.level()
	expect(before < 0.3, "what falls in the house does not count")
	part.raise(-1.0)
	part.raise(0.12)
	await secs(2.0)
	expect(absf(part.level() - 0.08) < 0.012, "it sinks by 0.02 a second: %.3f" % part.level())
	part.raise(0.12)
	var top: float = part.level()
	_cat().acts.rest = &"sit"
	await secs(1.0)
	expect(top - part.level() > 0.035, "faster when the cat sits: %.3f" % (top - part.level()))
	for i in 9: World.noise(p, 0.9, &"break")
	expect(part.level() == 1.0, "never above one")
	await home()


func _steps() -> void:
	await _start()
	await _put(OPEN)
	part.raise(0.25)
	part._wait = 0.0
	var dark := [0.0, 0.0, 0.0, 0.0]
	var bent := 0.0
	expect(await _until(func() -> bool: return part.now == &"steps", 2.0), "somebody comes")
	while part.now == &"steps":
		for i in 4: dark[i] = maxf(dark[i], under.air._dark[i])
		bent = maxf(bent, maxf(part.boards.bend(0), part.boards.bend(1)))
		await get_tree().physics_frame
	expect(part.walk.steps >= 7 and part.walk.steps <= 10, "%d steps" % part.walk.steps)
	expect(part.boards.moves() and bent > 0.10 and bent < 0.4, "boards bend by %.2f m" % bent)
	expect(dark[1] > 0.8 and dark[0] > 0.8, "cracks go dark: %s" % [dark])
	await secs(1.5)
	expect(under.air._dark[0] < 0.05 and under.air._dark[1] < 0.05, "and bright again")
	# right below a joint
	await _put(Vector3(30.0, 0.52, -9.6))
	part.walk.stop()
	part.walk._let_fall(Vector3(30.2, 23.9, -9.6), 1.0)
	var s: Node = under.part(&"sneeze")
	s.filler.full = 0.0
	await secs(7.0)
	expect(part.walk.dusted == 1 and s.nose > 0.2, "dust falls on the cat: nose %.2f" % s.nose)
	expect(heard.has(&"steps") and heard.has(&"gone"), "it is told: %s" % [heard])
	expect(_cat().rescues == 0, "no rescue")
	await home()


func _stop() -> void:
	await _start()
	await _put(OPEN)
	part.raise(0.5)
	part._wait = 0.0
	expect(await _until(func() -> bool: return part.now == &"stop", 16.0), "the steps stop")
	var over: Vector3 = part.walk.place()
	expect(Vector2(over.x - OPEN.x, over.z - OPEN.z).length() < 2.0, "right overhead: %s" % over)
	await secs(3.0)
	World.noise(OPEN, 0.3, &"toy")
	var t := part.hush.time as float
	expect(await _until(func() -> bool: return part.now == &"leaves", 12.0), "quiet for six seconds: they go")
	expect(part.hush.time - t > 5.5 and words.has(&"under_quiet"), "%.1f s after the last noise, %s" % [part.hush.time - t, words])
	await _until(func() -> bool: return part.now == &"", 15.0)
	expect(part.level() < 0.15, "the ladder is low: %.2f" % part.level())
	part.raise(0.5)
	part._wait = 0.0
	await _until(func() -> bool: return part.now == &"stop", 16.0)
	for i in 4:
		World.noise(OPEN, 0.8, &"break")
		await secs(0.4)
	expect(await _until(func() -> bool: return part.now == &"eye", 5.0), "and noise brings the eye")
	await home()
	expect(part.now == &"" and not part.eye.visible, "gone when the cat leaves")


func _to_eye(at: Vector3, yaw := 0.0) -> void:
	await _start()
	await _put(at, yaw)
	part.raise(0.7)
	part._go(&"eye")
	part.look.start()


func _cushion() -> void:
	await _to_eye(OPEN)
	expect(await _until(func() -> bool: return part.eye.is_lit, 6.0), "a torch goes on")
	expect(await _until(func() -> bool: return part.look.phase == part.look.STARE, 40.0), "it finds the cat after %.1f s" % part.look._all)
	expect(await _until(func() -> bool: return part.look.result != &"", 9.0) and part.look.result == &"cushion", "a cushion: %s" % part.look.result)
	expect(words.has(&"under_cushion"), "%s, %s" % [words, said])
	expect(await _until(func() -> bool: return not part.eye.visible, 8.0), "it goes")
	expect(await _until(func() -> bool: return part.now == &"", 15.0), "and so do the steps")
	expect(under.air._shade[part.eye.crack] == 0.0, "the crack is bright again")
	await home()


func _hide() -> void:
	var roof := preload("res://src/under/giant.gd")
	await _start()
	var lid: StaticBody3D = roof.block(under.place, Vector3(3.0, 0.2, 3.0), OPEN + Vector3.UP * 1.0, &"wood")
	await _put(OPEN)
	part._go(&"eye")
	part.look.start()
	expect(await _until(func() -> bool: return part.look.result != &"", 60.0) and part.look.result == &"hidden", "below a roof: %s after %.0f s" % [part.look.result, part.look._all])
	expect(words.has(&"under_hide"), "%s, %s" % [words, said])
	lid.queue_free()
	await home()


func _love() -> void:
	await _to_eye(OPEN)
	await _until(func() -> bool: return part.look.phase == part.look.STARE, 40.0)
	_cat().camera.pitch = -0.75
	var to: Vector3 = part.eye.place() - _cat().global_position
	_cat().camera.yaw = atan2(-to.x, -to.z)
	expect(await _until(func() -> bool: return part.look.result != &"", 12.0) and part.look.result == &"love", "the cat looks up: %s" % part.look.result)
	expect(words.has(&"under_love"), "%s, %s" % [words, said])
	await home()


func _dust() -> void:
	await _to_eye(OPEN)
	await _until(func() -> bool: return part.eye.is_lit, 8.0)
	await secs(0.5)
	var to: Vector3 = part.eye.place() - _cat().global_position
	_cat().yaw = atan2(-to.x, -to.z)
	_cat().camera.yaw = _cat().yaw
	_cat().camera.pitch = -0.8
	await ticks(4)
	var s: Node = under.part(&"sneeze")
	s.filler.full = 0.9
	press("meow", 0.05)
	expect(await _until(func() -> bool: return part.look.result == &"dust", 4.0), "OW, dust: %s" % part.look.result)
	expect(words.has(&"under_dust_eye"), "%s, %s" % [words, said])
	expect(await _until(func() -> bool: return part.tear.landed == 1, 8.0), "one tear comes down")
	expect(_cat().rescues == 0, "no rescue")
	await home()


func _home() -> void:
	await _start()
	for what: StringName in [&"arrives", &"stop", &"eye"]:
		await _put(OPEN)
		part._level = 0.7
		part.come()
		if what != &"arrives": await _until(func() -> bool: return part.now == what, 25.0)
		if what == &"eye": await _until(func() -> bool: return part.eye.is_lit, 8.0)
		await home()
		expect(not part.eye.visible and part.now == &"" and _cat().attention == null and not (_cat().camera.guide.is_valid() and part.look.lean.much > 0.0), "nothing is left after leaving in the middle of %s" % what)
		await under.enter(&"test")
		part._wait = 1e9
	await home()


# --- pictures ---

func _film_steps() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _start()
	await TexBaker.finish()
	await _put(OPEN)
	part.raise(0.3)
	part.come()
	look(OPEN + Vector3(5.5, 0.6, 7.0), Vector3(30.0, 15.0, -10.0), 72.0)
	var list: Array[Image] = []
	for i in 9:
		await secs(1.1)
		list.append(await picture(480))
	paste("under/above_steps", list, 3)
	await home()


func _film_eye() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _to_eye(OPEN)
	await TexBaker.finish()
	part.look.start()
	var list: Array[Image] = []
	game_view()
	for i in 12:
		await secs(0.75)
		list.append(await picture(480))
	paste("under/above_eye_game", list, 3)
	list.clear()
	await _until(func() -> bool: return part.look.phase == part.look.STARE, 30.0)
	var at: Vector3 = part.eye.place()
	for v: Array in [[Vector3(0.6, -5.5, 2.4), 48.0], [Vector3(-1.0, -2.6, 1.0), 62.0], [Vector3(2.0, -12.0, 9.0), 26.0]]:
		look(at + v[0], at + Vector3(0.2, 0.2, 0), v[1])
		await wait(6)
		list.append(await picture(720))
	look(OPEN + Vector3(3.2, 0.5, 3.5), OPEN + Vector3(0.0, 2.2, 0.0), 60.0)
	await wait(6)
	list.append(await picture(720))
	paste("under/above_eye", list, 2)
	await home()

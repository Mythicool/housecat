extends "res://tests/under_bench.gd"
## The house above. The parts do not need each other:
##   --only=ladder,steps,stop,cushion,hide,love,dust,fingers,give,eek,bat,stroke,rub,catching,home
##   with a window (WIN=1): film_steps film_eye film_game film_fingers. cost: with QUIET=1 on the computer of the user

const OPEN := Vector3(30.0, 0.52, -8.6)          ## a free piece of floor

var part: Node3D
var words := []
var heard := []
var said := []


func go() -> void:
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: words.append(id))
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void: said.append(w))
	for n: StringName in [&"ladder", &"steps", &"stop", &"cushion", &"hide", &"love", &"dust", &"fingers", &"give", &"eek", &"bat", &"stroke", &"rub", &"catching", &"home", &"film_steps", &"film_eye", &"film_game", &"film_fingers", &"cost"]:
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
	_cat().acts.rest = &""          # after 11 seconds without a key it sits down by itself, and then the noise sinks faster
	_cat().acts._idle = 0.0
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


# --- the fingers ---

const BESIDE := Vector3(23.0, 2.42, 1.45)

func _to_fingers(at: Vector3) -> void:
	await _start()
	await _put(at, PI * 0.5)
	part._go(&"fingers")
	part.feel.start()
	await _until(func() -> bool: return part.fingers.out >= 1.0, 5.0)


## Without a cat: the whole way from the eye on.
func _fingers() -> void:
	await _start()
	await _put(OPEN)
	part._level = 0.95
	part._go(&"eye")
	part.look.start()
	await _until(func() -> bool: return part.look.result != &"", 50.0)
	expect(await _until(func() -> bool: return part.now == &"fingers", 20.0), "after the eye (%s) a hand comes" % part.look.result)
	expect(await _until(func() -> bool: return part.fingers.out >= 1.0, 5.0), "two fingers are out")
	var low := INF
	var low_in := ""
	var far := 0.0
	var held := false
	while part.now == &"fingers":
		for i in 2:
			if part.fingers.tip(i).y < low:
				low = part.fingers.tip(i).y
				low_in = "phase %d, out %.2f, %s" % [part.feel.phase, part.fingers.out, part.fingers.tip(i)]
			far = maxf(far, part.fingers.tip(i).distance_to(part.fingers._at[i]) if part.fingers.out >= 1.0 and part.feel.time > 0.4 else 0.0)
		held = held or part.feel.thing != null
		await get_tree().physics_frame
	expect(low > 2.4 + 0.12, "no tip goes into the cushion: %.2f, %s" % [low, low_in])
	expect(far < 0.35, "the tips get to where they shall: %.2f m off at most" % far)
	expect(held, "they have found something by themselves: %s" % [said])
	expect(not part.fingers.visible and part.feel.result != &"", "and are gone: %s" % part.feel.result)
	expect(Props.all.all(func(p: Prop) -> bool: return p.claimed_by != &"above"), "nothing stays in the hand")
	await home()


## Something that the cat puts before them. kind, what they do
func _bring(kind: StringName, how: StringName, word: StringName) -> void:
	await _to_fingers(Vector3(24.0, 2.42, 1.0))
	var p := Props.make(kind, Transform3D(Basis.IDENTITY, Vector3(23.1, 2.45, 0.7)), {})
	p.touch(&"cat")
	var lost := [null]
	part.took.connect(func(t: Prop) -> void: lost[0] = t)
	expect(await _until(func() -> bool: return part.feel.thing == p, 12.0), "they take the %s" % kind)
	var top := [0.0]
	await _until(func() -> bool:
		top[0] = maxf(top[0], p.center().y)
		return part.feel.result != &"", 8.0)
	expect(top[0] > 3.1, "up to %.2f m" % top[0])
	expect(part.feel.result == how and words.has(word), "%s, %s" % [part.feel.result, said])
	await _until(func() -> bool: return part.now != &"fingers", 8.0)
	await secs(1.5)
	expect(p.claimed_by == &"" and p.visible and Under.is_in(p.global_position) and p.global_position.y > 0.4, "it lies in the hall: %s" % p.global_position)
	if how == &"glad": expect(lost[0] == p, "others hear that it was found")
	expect(_cat().rescues == 0, "no rescue")
	await home()


func _give() -> void: await _bring(&"dice", &"glad", &"under_found")


func _eek() -> void: await _bring(&"toy_mouse", &"scream", &"under_scream")


func _bat() -> void:
	await _to_fingers(Vector3(24.0, 2.42, 0.6))
	var things := Props.near(Vector3(22.8, 2.4, 0), 4.0)          # they tap at the nearest one, and there the paw takes that and not the finger
	for i in things.size(): things[i].global_position = Vector3(27.5, 0.6, -0.4 * i)
	part.feel._choose()
	await _until(func() -> bool: return part.feel.phase == part.feel.TAPS, 8.0)
	var tip: Vector3 = part.fingers.tip(1)
	var at := tip + Vector3(0.62, 0, 0)
	_cat().teleport(Vector3(at.x, 2.42, at.z), PI * 0.5)
	await ticks(3)
	for i in 6:
		if part.feel.result != &"": break
		tip = part.fingers.tip(1) if part.fingers.tip(1).distance_to(_cat().global_position) < part.fingers.tip(0).distance_to(_cat().global_position) else part.fingers.tip(0)
		var off := _cat().global_position - tip
		off.y = 0.0
		_cat().teleport(Vector3(tip.x, 2.42, tip.z) + off.normalized() * 0.50, atan2(off.x, off.z))
		await ticks(2)
		press("paw", 0.05)
		await secs(0.3)
	expect(part.feel.result == &"bat" and words.has(&"under_bat"), "OW: %s, %s" % [part.feel.result, said])
	var t := 0.0
	while part.fingers.visible and t < 5.0:
		t += 1.0 / 60.0
		await get_tree().physics_frame
	expect(t < 1.0, "gone after %.2f s" % t)
	expect(_cat().rescues == 0, "no rescue")
	await home()


func _stroke() -> void:
	await _to_fingers(Vector3(23.4, 2.42, 0.2))
	part.feel._had.assign(Props.near(Vector3(22.8, 2.4, 0), 4.0))          # nothing else is interesting
	part.feel._seek = null
	part.feel._goal = Vector3(22.9, 2.4, 0.2)
	_cat().acts.rest = &"sit"
	for i in 900:
		if part.feel.phase == part.feel.STROKES: break
		if i % 60 == 0 and part.fingers.middle().distance_to(_cat().global_position) > 0.9 and part.feel.phase == part.feel.TAPS:
			_cat().teleport(Vector3(part.fingers.middle().x + 0.72, 2.42, part.fingers.middle().z), PI * 0.5)
		await get_tree().physics_frame
	expect(part.feel.phase == part.feel.STROKES, "who waits calmly is found")
	var near := INF
	var deep := INF
	while part.feel.phase == part.feel.STROKES:
		if part.feel.time > 1.2:
			near = minf(near, part.fingers.tip(0).distance_to(_cat().global_position))
			deep = minf(deep, part.fingers.tip(0).y - _cat().global_position.y)
		await get_tree().physics_frame
	expect(near < 0.62 and deep > 0.30, "the tip lies on the back (%.2f m), not in it (%.2f m high)" % [near, deep])
	expect(part.feel.result == &"stroke" and words.has(&"under_stroke"), "%s, %s, %s" % [part.feel.result, words, said])
	expect(_cat().rescues == 0, "no rescue")
	await home()


func _rub() -> void:
	await _to_fingers(Vector3(24.0, 2.42, 0.6))
	await _until(func() -> bool: return part.feel.phase == part.feel.TAPS, 8.0)
	var tip: Vector3 = part.fingers.tip(1)
	_cat().teleport(Vector3(tip.x + 0.42, 2.42, tip.z), 0.0)
	await ticks(3)
	press("groom", 0.05)
	expect(await _until(func() -> bool: return part.feel.phase == part.feel.RUBS, 1.0), "a cheek at the fingertip")
	expect(await _until(func() -> bool: return part.feel.phase == part.feel.STROKES, 4.0), "and they answer")
	expect(await _until(func() -> bool: return part.feel.result == &"stroke", 8.0) and words.has(&"under_stroke"), "%s" % [said])
	await home()


func _catching() -> void:
	await _to_fingers(Vector3(24.6, 2.42, 0.3))
	var s: Node = under.part(&"sneeze")
	s.filler.full = 0.8
	_cat().yaw = PI * 0.5
	press("meow", 0.05)
	expect(await _until(func() -> bool: return part.feel.result == &"sneeze", 3.0), "it is catching: %s, %s" % [part.feel.result, said])
	await home()


func _home() -> void:
	await _start()
	await _put(BESIDE)
	part._go(&"fingers")
	part.feel.start()
	await _until(func() -> bool: return part.feel.thing != null, 20.0)
	await home()
	expect(not part.fingers.visible and part.feel.thing == null and part.fingers.fingers[0].collision_layer == 0, "no finger is left when the cat goes")
	await under.enter(&"test")
	part._wait = 1e9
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


func _film_game() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _to_eye(OPEN)
	var list: Array[Image] = []
	game_view()
	for i in 9:
		await secs(0.95)
		list.append(await picture(560))
	paste("under/above_eye_game", list, 3)
	await home()


## Close up, and nobody searches: the light lies on the cat at once.
func _film_eye() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _to_eye(OPEN)
	await _until(func() -> bool: return part.eye.is_lit, 9.0)
	part.eye.aim = OPEN
	part.look._begin_stare(_cat())
	await secs(0.5)
	var list: Array[Image] = []
	var at: Vector3 = part.eye.place()
	for v: Array in [[Vector3(0.6, -5.5, 2.4), 48.0], [Vector3(-1.0, -2.6, 1.0), 62.0]]:
		look(at + v[0], at + Vector3(0.2, 0.2, 0), v[1])
		await wait(5)
		list.append(await picture(720))
	part.eye.squeeze_shut(9.0)
	await secs(0.5)
	list.append(await picture(720))
	look(OPEN + Vector3(3.2, 0.5, 3.5), OPEN + Vector3(0.0, 2.2, 0.0), 60.0)
	await wait(5)
	list.append(await picture(720))
	paste("under/above_eye", list, 2)
	await home()


func _film_fingers() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _to_fingers(Vector3(23.5, 2.42, 0.9))
	await TexBaker.finish()
	var list: Array[Image] = []
	look(Vector3(24.9, 3.0, -1.1), Vector3(22.2, 3.05, 0.3), 62.0)
	for i in 6:
		await secs(0.55)
		list.append(await picture(560))
	var t: Vector3 = part.fingers.tip(0)
	look(t + Vector3(1.0, 0.62, -0.7), t + Vector3(-0.1, 0.05, 0), 40.0)
	await wait(4)
	list.append(await picture(560))
	look(t + Vector3(-0.5, 0.0, -0.95), t, 44.0)
	await wait(4)
	list.append(await picture(560))
	part.feel._begin(part.feel.WALKS)
	_cat().teleport(Vector3(part.fingers.middle().x + 0.7, 2.42, part.fingers.middle().z), PI * 0.5)
	part.feel._begin_stroke()
	await secs(1.6)
	look(_cat().global_position + Vector3(1.3, 0.5, -1.5), _cat().global_position + Vector3(-0.2, 0.35, 0), 52.0)
	await wait(5)
	list.append(await picture(560))
	game_view()
	await wait(5)
	list.append(await picture(560))
	paste("under/above_fingers", list, 3)
	await home()


## What it costs, in the picture that costs the most: the eye in the game's own view, then the fingers.
func _cost() -> void:
	await _start()
	await TexBaker.finish()
	await _put(OPEN)
	game_view()
	await secs(1.0)
	await perf("nobody there", 3.0)
	part._go(&"arrives")
	part.walk.go_past(OPEN)
	await secs(4.0)
	await _worst("steps", 3.0)
	part.stop()
	part._go(&"eye")
	part.look.start()
	await _until(func() -> bool: return part.eye.is_lit, 8.0)
	await _worst("the eye", 3.0)
	part.stop()
	await _put(Vector3(23.9, 2.42, 0.4), PI * 0.5)
	part._go(&"fingers")
	part.feel.start()
	await secs(2.5)
	await _worst("the fingers", 3.0)
	await home()


func _worst(what: String, seconds: float) -> void:
	var all := [0, 0, 0]
	var count := func() -> void:
		all[0] = maxi(all[0], part.cost_usec)
		all[1] += part.cost_usec
		all[2] += 1
	get_tree().physics_frame.connect(count)
	await perf(what, seconds)
	get_tree().physics_frame.disconnect(count)
	expect(all[1] / maxf(all[2], 1.0) < 500.0, "%s: scripts %.2f ms in the middle, %.2f ms at most" % [what, all[1] / maxf(all[2], 1.0) / 1000.0, all[0] / 1000.0])

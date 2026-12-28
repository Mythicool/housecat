extends "res://tests/under_bench.gd"
## The first ten seconds down there, and the joints between the parts.
##   lens   what the player sees from the sleeve to the camera of the game, a picture every 0.2 s on one sheet (WIN=1). --lens=aside,straight tries others than the one in way_in.gd
##   keys   the keys work from the landing on, and whoever moves has the usual camera at once
##   early  the place begins to be built in any room, and whoever is at the crack before it is ready sees no black picture. With WIN=1 a sheet of the wait
##   smooth does the house lose pictures while the place is built? On the computer of the user, QUIET=1
##   air    the soft air belongs to the place: a throw from the record carries the cat about 8 m, and the stick still steers it
##   ledge  the cat beside the step between two atlases, from close up (WIN=1)
##   shine  coins in the strip of sun, and the colours in the grooves (WIN=1)
##   jar    what one sees from behind the jars over the pans, and the marble on its ruler (WIN=1)
##   tick   what one tick of the records asks, part by part, and its longest
## The way from the sofa to the records, and what the marble is good for, stand in t_under_way.gd

const TRIES := {
	"straight": {"behind": 1.08, "above": 0.32, "side": 0.0, "up": 0.23, "turn": 0.0, "wide": 74.0},
	"aside": {"behind": 1.15, "above": 0.30, "side": 0.42, "up": 0.24, "turn": 0.0, "wide": 72.0},
	"deep": {"behind": 0.80, "above": 0.20, "side": 0.30, "up": 0.33, "turn": 0.0, "wide": 82.0},
}


func go() -> void:
	for part: StringName in [&"early", &"lens", &"keys", &"air", &"tick", &"smooth", &"ledge", &"shine", &"jar"]:          # early first: it wants to see how the place is built
		if part in [&"lens", &"smooth", &"ledge", &"shine", &"jar"] and World.arg("only") == "": continue          # they need a window
		if wants(part): await call("_" + part)


func _cat() -> Cat: return World.cat as Cat


func _eye() -> CatCamera: return World.cam as CatCamera


## Waits until the test is true, at most so many seconds of the game. Returns the seconds, or -1.
func _until(what: Callable, most := 8.0) -> float:
	var ticks := 0
	while not what.call():
		if ticks > most * 60.0: return -1.0
		ticks += 1
		await get_tree().physics_frame
	return ticks / 60.0


# --- the lens ---

func _lens() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await load_place()
	await under.build(true)
	await TexBaker.finish()
	game_view()
	var names: PackedStringArray = World.arg("lens").split(",", false)
	if names.is_empty(): names = ["now"]
	for n in names:
		if TRIES.has(n): under.way_in.lens = TRIES[n]
		under.visits = 0
		await _strip("under/arrive_" + n)
		await home()


## From the moment when the eyes open: a picture every 12 frames, with 60 frames a second.
func _strip(file: String, every := 12, many := 20) -> void:
	var cat := _cat()
	under.enter(&"sofa")
	await _until(func() -> bool: return under.inside and under.way_in.travel.eyes.amount < 0.999, 30.0)
	var list: Array[Image] = []
	var from := Engine.get_process_frames()
	for i in many:
		while Engine.get_process_frames() - from < i * every: await get_tree().process_frame
		list.append(await picture(480))
		if i in [2, 9]: await snap("%s_%s" % [file, "slide" if i == 2 else "hold"])
		print("  %.2f s  cat %s  lens %s  %s" % [(Engine.get_process_frames() - from) / 60.0, cat.global_position.snapped(Vector3.ONE * 0.01), World.cam.global_position.snapped(Vector3.ONE * 0.01), "led %.2f" % under.way_in.travel._led])
	paste(file, list, 5)
	expect(cat.is_on_floor() and cat.global_position.x > 23.4 and cat.global_position.x < 25.2 and cat.rescues == 0, "it lands on the cushion: %s" % cat.global_position)
	expect(not under.way_in.travel.is_leading() and World.cam.global_position.distance_to(cat.global_position) < 1.6, "and the camera of the game has it")


# --- the keys ---

func _keys() -> void:
	await load_place([&"none"])
	await under.build(true)
	var cat := _cat()
	var eye := _eye()
	var travel: RefCounted = under.way_in.travel
	# nobody touches anything: the hall stays, then the lens glides back. Only the first visit takes so long
	under.visits = 0
	under.enter(&"sofa")
	expect(await _until(func() -> bool: return not under.is_travelling, 20.0) >= 0.0, "it lands")
	expect(cat.listening() and cat.is_physics_processing(), "the keys are free when it lands, at %s" % cat.global_position)
	expect(cat.global_position.distance_to(Under.HERE) < 0.7 and absf(cat.global_position.y - Under.HERE.y) < 0.03, "near the place of arrival, on the velvet: %s" % cat.global_position)
	var stops := await _until(func() -> bool: return cat.velocity.length() < 0.1, 3.0)
	expect(stops > 0.1 and stops < 0.8, "it rolls on for %.2f s, to %s" % [stops, cat.global_position])
	expect(travel.is_leading() and travel._led == 1.0, "the lens holds the hall then")
	var free := await _until(func() -> bool: return not travel.is_leading(), 6.0)
	expect(free > 1.6 and free < 2.8, "and has given itself back %.2f s later" % free)
	expect(absf(eye.pitch - travel.FLAT_EYE) < 0.02 and absf(angle_difference(eye.yaw, Under.EAST)) < 0.05, "the camera of the game looks along the floor: %.2f" % eye.pitch)
	await secs(0.5)
	expect(eye._boom > 0.95 and eye.global_position.y < cat.global_position.y + 0.45, "from low behind the cat: %s, %.2f m away" % [eye.global_position, eye._boom])
	expect(cat.attention == null, "the cat looks where it wants again")
	await home()
	# whoever runs has it at once, and the cat runs into the picture
	for how: String in ["forward", "right", "mouse", "jump"]:
		under.visits = 0
		under.enter(&"sofa")
		await _until(func() -> bool: return not under.is_travelling, 20.0)
		var at := cat.global_position
		if how == "mouse": mouse(Vector2(60, 0))
		else: hold(how)
		await wait(2)
		if how == "mouse": mouse(Vector2(60, 0))
		var gone := await _until(func() -> bool: return not travel.is_leading(), 6.0)
		expect(gone >= 0.0 and gone < 0.45, "%s: the usual camera after %.2f s" % [how, gone])
		if how != "mouse": release(how)
		if how == "forward": expect(cat.global_position.x > at.x + 0.3 and absf(cat.global_position.z) < 0.2, "forward is where the lens has looked: %s" % cat.global_position)
		await home()
	# a key that has been held since the crack is no wish to run
	under.visits = 0
	hold("forward")
	under.enter(&"sofa")
	await _until(func() -> bool: return not under.is_travelling, 20.0)
	await secs(0.35)
	expect(travel.is_leading() and travel._led == 1.0 and cat.velocity.x > 0.5, "an old key moves the cat, and the hall stays for a moment: %s" % cat.global_position)
	release("forward")
	await home()
	expect(not travel.is_leading() and (not eye.guide.is_valid() or eye.guide != travel._guide), "in the house nobody leads the camera")
	# with the camera shake switched off there is no film at all
	var shake: Variant = Cfg.v("video/shake")
	Cfg.put("video/shake", 0.0)
	under.visits = 0
	await under.enter(&"sofa")
	expect(not travel.is_leading() and absf(eye.pitch - travel.FLAT_EYE) < 0.02, "without camera shake the usual camera is there from the start")
	Cfg.put("video/shake", shake)
	expect(cat.rescues == 0, "nobody had to rescue the cat")


# --- building ---

func _early() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	var cat := _cat()
	cat.teleport(Vector3(2.0, 0.02, -2.5), 0.0)
	World.set_state(&"playing")
	Boot.install()          # not awaited, as in the game
	under = Under.now
	var began := await _until(func() -> bool: return under._building, 20.0)
	expect(began > 1.5 and Plan.room_at(cat.global_position) != &"living", "the building begins %.1f s after the start, the cat is in the %s" % [began, Plan.room_at(cat.global_position)])
	await secs(1.0)
	expect(not under.is_built, "it is not ready yet")
	cat.teleport(Vector3(-0.83, 0.02, 2.62), PI)
	await wait(5)
	var eyes: Control = under.way_in.travel.eyes
	var with_window := DisplayServer.get_name() != "headless"
	var list: Array[Image] = []
	var black := 0
	var waited := 0
	var lit := [9.0, 0.0]
	under.enter(&"sofa")
	while not under.is_built:
		await get_tree().process_frame
		waited += 1
		black += int(eyes.amount > 0.5)
		if waited > 40:
			lit[0] = minf(lit[0], under.way_in._lamp.light_energy)
			lit[1] = maxf(lit[1], under.way_in._lamp.light_energy)
		if with_window and waited % 24 == 0 and list.size() < 12: list.append(await picture(480))
	expect(black == 0 and waited > 30, "%d pictures until the place is there, %d of them black" % [waited, black])
	expect(lit[1] > lit[0] * 1.5, "the light in the crack breathes: %.2f to %.2f" % lit)
	var dark := 0
	while not under.inside or eyes.amount > 0.5:
		await get_tree().process_frame
		dark += 1
	expect(dark < 40, "then it is dark for %d pictures" % dark)
	if with_window: paste("under/arrive_wait", list, 4)
	await _until(func() -> bool: return not under.is_travelling, 20.0)
	expect(under.inside and cat.is_on_floor() and cat.rescues == 0 and under.way_in._purr == 0, "and the cat lands: %s" % cat.global_position)
	await home()
	expect(cat.is_visible_in_tree() and (cat.get_meta(&"body") as Node3D).visible, "the cat is seen again")


const SLOW := 45.0              ## milliseconds: a picture that takes so long is seen as a stop


## Pictures without a limit while the player does nothing, before the building, during it and after it. Every stop is listed with what was going on.
func _smooth() -> void:
	var cat := _cat()
	cat.teleport(Vector3(2.0, 0.02, -2.5), 0.0)
	await secs(3.0)
	Engine.max_fps = 0
	await _pictures("before", 3.0, func() -> bool: return false)
	if World.state != &"playing": World.set_state(&"playing")
	Boot.install()          # not awaited: the reading of the parts is measured too
	under = Under.now
	await _pictures("reading", 20.0, func() -> bool: return under._listed)
	var t0 := Time.get_ticks_msec()
	await _pictures("building", 60.0, func() -> bool: return under.is_built)
	expect(under.is_built, "built beside the game in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _pictures("after", 3.0, func() -> bool: return false)
	print("  longest bites (ms): ", under.bites)
	print("  work (ms): ", under.build_ms)


func _pictures(what: String, seconds: float, until: Callable) -> void:
	var list := []
	var stops := []
	var last := Time.get_ticks_usec()
	var from := last
	var made := _pipelines()
	while (last - from) / 1e6 < seconds and not until.call():
		var part := String(Under.now._now_builds) if Under.now and Under.now._building else ""
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		var m := _pipelines()
		if ms > SLOW: stops.append("%.2f s %s %.0f ms%s" % [(last - from) / 1e6, part, ms, ", %d pipelines" % (m - made) if m > made else ""])
		made = m
		list.append(ms)
		last = now
	if list.is_empty(): return
	list.sort()
	print("  %-9s %d pictures in %.1f s: middle %.1f ms, 99 of 100 below %.1f, longest %.0f, %d stops" % [what, list.size(), (last - from) / 1e6, list[list.size() / 2], list[int(list.size() * 0.99)], list.back(), stops.size()])
	for x: String in stops: print("            ", x)


func _pipelines() -> int:
	var n := 0
	for m: int in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]: n += int(Performance.get_monitor(m))
	return n


# --- the soft air ---

## The first record turns at once with 64 turns a minute, and the cat at its rim is thrown. stick: where the player steers in the flight, seen from the way of the flight: 0 not at all, 1 to the right, -1 to the left.
func _throw_off(v: Node, angle: float, stick: float) -> Dictionary:
	var cat := _cat()
	v.speed = v.IDLE
	cat.driver = Callable()
	cat.teleport(v.records[0].global_position + Vector3(cos(angle) * 3.9, 0.03, -sin(angle) * 3.9))
	for i in 12: await get_tree().physics_frame
	v.dancer.flown = 0.0
	v.speed = 64.0 * TAU / 60.0
	await _until(func() -> bool: return cat.mode == Cat.Mode.FALL and cat.velocity.length() > 2.0, 2.0)
	v.speed = v.IDLE
	var from := cat.global_position
	var way := Vector3(cat.velocity.x, 0.0, cat.velocity.z)
	var fast := way.length()
	way = way.normalized()
	if stick != 0.0: cat.driver = func(c: Cat) -> void: c.wish = way.cross(Vector3.UP) * stick
	var top := 0.0
	var t := 0
	while cat.mode == Cat.Mode.FALL and t < 300:
		top = maxf(top, cat.global_position.y - from.y)
		t += 1
		await get_tree().physics_frame
	cat.driver = Callable()
	var to := cat.global_position - from
	return {"far": Vector2(to.x, to.z).length(), "side": Vector3(to.x, 0.0, to.z).dot(way.cross(Vector3.UP)), "top": top, "fast": fast, "time": t / 60.0, "at": cat.global_position}


func _air() -> void:
	await there([&"vinyl"])
	var cat := _cat()
	expect(is_equal_approx(cat.light_bones, Under.SOFT_AIR), "the air is soft without a part that asks for it: %.2f" % cat.light_bones)
	var v: Node = under.part(&"vinyl")
	var far: Array[float] = []
	for angle: float in [0.4, 2.4, 4.4]:
		var r := {}
		for stick: float in [0.0, 1.0, -1.0]:
			r[stick] = await _throw_off(v, angle, stick)
			print("  thrown at %.1f, stick %+.0f: %.1f m far, %.1f m/s, %.1f m up, %.2f s, %.1f m to the right, lands at %s" % [angle, stick, r[stick].far, r[stick].fast, r[stick].top, r[stick].time, r[stick].side, (r[stick].at as Vector3).snapped(Vector3.ONE * 0.1)])
		far.append(r[0.0].far)
		expect(r[1.0].side - r[-1.0].side > 2.5, "the stick decides over %.1f m from left to right" % (r[1.0].side - r[-1.0].side))
	far.sort()
	expect(far[1] > 7.0 and far[1] < 9.5, "a throw carries it about 8 m: %s" % [far.map(func(x: float) -> float: return snappedf(x, 0.1))])
	expect(cat.rescues == 0, "nobody had to rescue the cat")
	await home()
	expect(cat.light_bones == 0.0, "in the house it falls like a cat again")


# --- what was weak ---

func _ledge() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"spire"])
	await TexBaker.finish()
	var cat := _cat()
	var list: Array[Image] = []
	for row: Array in [[2.20, -PI * 0.5], [2.30, -PI * 0.5], [2.60, -PI * 0.5], [2.20, 0.0], [2.20, PI], [2.05, -PI * 0.5]]:
		cat.teleport(Vector3(33.0, 3.06 if row[0] > 2.1 else 3.22, row[0]), row[1])
		await secs(1.2)
		look(cat.global_position + Vector3(0.25, 0.16, 0.75), cat.global_position + Vector3.UP * 0.12, 40.0)
		await wait(10)
		list.append(await picture(426))
		print("  put at z %.2f, it stands at %s" % [row[0], cat.global_position])
	# and as a player comes there: down the step, and a stop right below it
	for stop: float in [2.16, 2.24, 2.32]:
		cat.teleport(Vector3(33.0, 3.22, 1.5), PI)
		await secs(0.3)
		cat.camera.yaw = PI
		hold("forward")
		while cat.global_position.z < stop: await get_tree().physics_frame
		release("forward")
		await secs(0.7)
		look(cat.global_position + Vector3(0.55, 0.16, 0.55), cat.global_position + Vector3.UP * 0.12, 40.0)
		await wait(10)
		list.append(await picture(426))
		print("  walked down and stopped at %s" % cat.global_position)
	paste("under/joint_ledge", list, 3)


func _shine() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"vinyl"])
	await TexBaker.finish()
	_cat().teleport(Vector3(30.0, 1.1, 21.6), PI)
	await sheet("under/joint_shine", [[Vector3(30.4, 1.25, 20.6), Vector3(30.1, 0.6, 18.4), 55.0], [Vector3(27.5, 1.6, 22.0), Vector3(33.0, 0.7, 18.6), 55.0], [Vector3(25.2, 1.5, 11.0), Vector3(29.0, 1.1, 15.0), 55.0], [Vector3(25.4, 1.75, 12.6), Vector3(28.6, 1.1, 14.6), 50.0]], 2, 640, 20)


# --- over the pans ---

func _jar() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"cliffs"])
	await TexBaker.finish()
	var cat := _cat()
	var part: Node = under.part(&"cliffs")
	var list: Array[Image] = []
	game_view()
	for i: int in [0, 1, 3]:
		var home_: Vector3 = part.pieces.all[i].home.origin
		cat.teleport(home_ + Vector3(0.55, 0.02, 0.0), PI * 0.5)
		_eye().snap()
		await secs(2.6)
		list.append(await picture(480))
		expect(cat.has_meta(&"taste") and _eye()._climb > 0.7, "behind the %s the lens looks down: %.2f" % [part.pieces.all[i].kind, _eye()._climb])
	cat.teleport(Vector3(45.6, 4.62, -1.0), 0.0)
	await secs(0.3)
	expect(not cat.has_meta(&"taste"), "and nowhere else")
	look(Vector3(45.2, 5.15, 2.35), Vector3(43.9, 4.5, 0.2), 50.0)
	await wait(20)
	list.append(await picture(480))
	paste("under/joint_jar", list, 3)


## Each piece of a tick of the records by itself, on their usual paths.
func _tick() -> void:
	await there()
	var v: Node = under.part(&"vinyl")
	var cat := _cat()
	cat.teleport(v.records[0].global_position + Vector3(3.0, 0.03, 0.0))
	await secs(1.0)
	var most := {}
	var sum := {}
	var measure := func(what: String, work: Callable) -> void:
		var t0 := Time.get_ticks_usec()
		work.call()
		var us := Time.get_ticks_usec() - t0
		most[what] = maxi(most.get(what, 0), us)
		sum[what] = int(sum.get(what, 0)) + us
	var whole := []
	const N := 240
	for i in N:
		await get_tree().physics_frame
		whole.append(v.cost_usec)
		for p: Node3D in v.records:
			measure.call("find", p._find)
			measure.call("carry", p.carry.bind(0.0001))
		measure.call("dancer", v.dancer._physics_process.bind(0.0001))
		measure.call("coins", v.coins._physics_process.bind(0.0001))
		for a: Node3D in v.arms: measure.call("arm", a.tick.bind(0.0001))
	whole.sort()
	print("  the whole tick of the part: middle %d, longest %s microseconds, %d loose things" % [whole[N / 2], whole.slice(-6), Props.all.size()])
	for k: String in most: print("  %-8s %5d in the middle, longest %d" % [k, sum[k] / N, most[k]])
	expect(whole[N - 3] < 900, "no tick of the records is long: %d microseconds" % whole[N - 3])

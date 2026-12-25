extends CatBench
## Films of the office for the eye, no judgement. TAG=h8f bash tools/gd.sh 150 --resolution 960x540 -- --auto=office_film --mind --hour=11 --only=call,buttons
## parts: copy (three presses), call (cat alone), buttons, meeting (Robin at ten), rescue, boss, page (only the screen, from near)

const F := preload("res://tests/toy_film.gd")
const KEYS := Vector3(5.01, 0.79, -4.33)

var cat: Cat
var c: VideoCall


func go() -> void:
	cat = World.cat as Cat
	c = VideoCall.now
	World.set_state(&"playing")
	if World.sim: (World.sim as Sim).begin_life()
	World.clock.hour = float(World.arg("hour", "11"))
	Bus.trick.connect(func(id: StringName, _w: String, p: int, _at: Vector3) -> void: print("    trick ", id, " ", p))
	Bus.human_said.connect(func(w: String, m: StringName, _at: Vector3) -> void: print("    %.1f  %s: %s" % [c.age if c else 0.0, m, w]))
	if c: c.noticed.connect(func(w: StringName) -> void: print("    %.1f  noticed %s, near %.2f" % [c.age, w, c.view.near]))
	await World.light.settle(60)
	for part: String in World.arg("only", "call").split(","):
		print(" ", part)
		await call(StringName("_" + part))


func put(at: Vector3, yaw: float, cam: Variant = null) -> void:
	cat.teleport(at, yaw)
	World.cam.yaw = yaw if cam == null else float(cam)
	await secs(0.5)


## The cat turns, the eye stays.
func turn(at: Vector3, yaw: float) -> void:
	cat.teleport(at, yaw)
	World.cam.yaw = 0.0


func _copy() -> void:
	await put(Copier.now.to_global(Vector3(0, 0.24, 0)), 0.0, 0.6)
	await F.film(self, "copy", 10.0, 16, 4, 400, {0.2: func() -> void: press("use"), 2.6: func() -> void: press("use"), 4.0: func() -> void: press("use"), 5.2: func() -> void: press("use")})
	print("    made %d, poses %s" % [Copier.now.made, Copier.now.poses])
	look(Vector3(4.7, 0.5, -2.6), Vector3(3.9, 0.0, -3.1), 60.0)
	await secs(0.6)
	await snap("copy_floor", 700)
	eye.queue_free()
	eye = null
	game_view()


func _call() -> void:
	await put(KEYS, 0.0)
	c.join(true)
	await F.film(self, "call", 20.0, 16, 4, 480, {6.0: func() -> void: turn(Vector3(5.04, 0.79, -4.50), PI * 0.5), 10.0: func() -> void: turn(Vector3(5.04, 0.79, -4.42), PI), 15.0: func() -> void: cat.meow()})
	print("    seen %.1f present %d pictures %d, %d us" % [c.seen_for, c.present, c.view.pictures, c.view.usec])


func _page() -> void:
	if not c.on: c.join(true)
	await put(KEYS + Vector3(0, 0, 0.0), 0.0)
	look(Vector3(5.04, 1.20, -4.22), Vector3(5.04, 1.175, -4.73), 42.0)
	var list: Array[Image] = []
	for k in 8:
		match k:
			1: turn(Vector3(5.04, 0.79, -4.45), PI)
			2: c.press(0)
			3: c.press(1)
			4:
				c.press(0)
				c.press(1)
			5: c.press(2)
			6:
				c.press(2)
				c.press(1)
				c.press(3)
			7: cat.meow()
		await secs(1.5)
		list.append(await picture(640))
	paste("page", list, 2)
	eye.queue_free()
	eye = null
	game_view()


func _meeting() -> void:
	(World.human as Human).mind.set_process(true)
	World.clock.hour = 10.02
	await put(KEYS + Vector3(-0.3, 0, 0.0), 0.0)
	for i in 600:
		if c.on: break
		await secs(0.1)
	await F.film(self, "meeting", 30.0, 16, 4, 480, {4.0: func() -> void: turn(Vector3(5.04, 0.79, -4.45), PI), 9.0: func() -> void: c.press(0), 24.0: func() -> void: c.press(2)})


func _rescue() -> void:
	if c.on: c.leave()
	await put(KEYS, 0.0)
	c.join(true)
	c.age = 20.0
	await F.film(self, "rescue", 30.0, 16, 4, 480)


func _boss() -> void:
	if c.on: c.leave()
	c.present = 2
	await put(Vector3(5.04, 0.79, -4.42), PI, 0.0)
	c.join(true)
	c.age = 12.0
	c.seen_for = 6.0
	await F.film(self, "boss", 14.0, 16, 4, 480)
	c.leave()
	var list: Array[Image] = []
	var t: Node3D = CatBoss.me.tie.get_child(0)
	for v: Vector2 in [Vector2(-0.030, -0.066), Vector2(-0.030, -0.080), Vector2(-0.045, -0.072), Vector2(-0.020, -0.090)]:
		for pose in 2:
			cat.acts.rest = &"" if pose == 0 else &"sit"
			t.position = Vector3(0, v.x, v.y)
			await secs(1.2)
			look(cat.global_position - cat.global_basis.z * 0.55 + Vector3(0.12, 0.24, 0), cat.global_position + Vector3.UP * 0.17, 40.0)
			await secs(0.2)
			list.append(await picture(400))
	paste("tie", list, 4)
	look(Vector3(5.4, 1.1, -3.9), CatBoss.PLACE, 30.0)
	CatBoss.me._put_mug()
	await secs(1.0)
	await snap("mug", 700)
	eye.queue_free()
	eye = null
	game_view()


## QUIET=1: what the call costs. The same view without and with it.
func _perf() -> void:
	(World.human as Human).mind.has_day = false
	await put(KEYS, 0.0)
	c.leave()
	await secs(4.0)
	await perf("letter", 6.0)
	c.join(true)
	await secs(5.0)
	await perf("call", 6.0)
	c.leave()

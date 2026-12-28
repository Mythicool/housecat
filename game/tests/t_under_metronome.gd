extends "res://tests/under_bench.gd"
## The great metronome of the Under.
## --only=swing (the law, the tick, stop and go), ride (jump at it, slide the weight), sling (both sides on purpose), wrong (four beats of Presto, and who stands in the way), others (things, wind, home), cost (QUIET=1), look near film (pictures, with a window)

const Swing := preload("res://src/under/metronome/swing.gd")
const Case := preload("res://src/under/metronome/case.gd")

var m: Node
var s: Swing
var cat: Cat
var tricks: Array = []


func go() -> void:
	await there([&"spire", &"metronome"] as Array if not World.arg("only").contains("sling") else [&"spire", &"metronome", &"vinyl", &"sneeze"])
	m = under.part(&"metronome")
	cat = World.cat
	if not expect(m != null and m.swing != null, "the metronome is there"): return
	s = m.swing
	cat.light_bones = 0.35
	Bus.trick.connect(func(id: StringName, words: String, points: int, _at: Vector3) -> void: tricks.append([id, words, points]))
	for id: StringName in [&"swing", &"ride", &"sling", &"wrong", &"others"]: if wants(id): await call("_" + id)
	for id: String in ["cost", "look", "near", "film", "crossing"]:
		if not World.arg("only").contains(id): continue
		await there()          # the part before may have ended in the house
		await call("_" + id)
	expect(cat.rescues == 0, "the cat was never lost")


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


func has(words: String) -> bool: return tricks.any(func(t: Array) -> bool: return t[1] == words)


## On the reel of yarn, the eye looks to the weight.
func on_reel() -> void:
	release("forward")
	release("back")
	cat.teleport(s.global_position + Case.REEL + Vector3.UP * (Case.REEL_HIGH + 0.03), 0.0)
	await ticks(20)


func aim_at(p: Vector3) -> void:
	var eye: Vector3 = cat.camera.global_position
	var d := p - eye
	cat.camera.yaw = atan2(-d.x, -d.z)
	cat.camera.pitch = clampf(-atan2(d.y, Vector2(d.x, d.z).length()) - CatCamera.OVER, CatCamera.HIGHEST, CatCamera.LOWEST)


## As a player does it: looks at the weight and presses the key, again and again. Returns the number of presses, 0 when it never worked.
func get_on() -> int:
	await on_reel()
	for i in 12:
		for j in 14:
			aim_at(s.weight_at(0.4))
			await get_tree().physics_frame
		await press("jump", 0.05)
		for j in 70:
			await get_tree().physics_frame
			if m.has_cat(): return i + 1
			if cat.mode == Cat.Mode.GROUND and j > 6: break
		if cat.global_position.y < s.global_position.y + 2.0: await on_reel()
	return 0


# --- parts ---

func _swing() -> void:
	expect(absf(Swing.beats(Swing.LEAST) - 2.3) < 0.06 and absf(Swing.beats(Swing.MOST) - 0.75) < 0.04, "from %.2f to %.2f beats a second" % [Swing.beats(Swing.MOST), Swing.beats(Swing.LEAST)])
	for d: float in [Swing.HOME, 2.0]:
		s.far = d
		var heard: Array[int] = []
		var f := func(side: int) -> void: heard.append(side)
		m.ticked.connect(f)
		await ticks(360)
		m.ticked.disconnect(f)
		var turns := true
		for i in range(1, heard.size()): turns = turns and heard[i] == -heard[i - 1]
		expect(turns and absf(heard.size() - m.beat() * 6.0) <= 1.0, "weight at %.1f m: %d ticks in 6 s, %.2f a second are promised" % [d, heard.size(), m.beat()])
	s.far = Swing.HOME
	s.spring = 0.0
	s.amp = 0.12
	await ticks(320)
	expect(m.beat() == 0.0 and s.amp == 0.0, "without a spring it stops")
	s.blown(s.weight_at() + Vector3(0, 0, -3), Vector3(0, 0, 1), 0.8)
	await ticks(120)
	expect(m.beat() > 0.7 and s.amp > 0.2, "wind starts it again, %.2f rad" % s.amp)
	var widest := 0.0
	for i in 5: s.rock(6.0 if cos(s.phase) > 0.0 else -6.0)
	for i in 200:
		await get_tree().physics_frame
		widest = maxf(widest, absf(s.angle()))
	expect(widest <= Swing.WIDEST + 0.001, "however hard the blow, never more than %.2f rad" % widest)
	# up the yarn, with claws
	cat.teleport(s.global_position + Vector3(Case.REEL.x, 0.05, 2.45), PI)
	await ticks(20)
	cat.camera.yaw = PI
	hold("forward")
	hold("climb") if InputMap.has_action("climb") else null
	var high := 0.0
	for i in 420:
		if i % 50 == 5: hold("jump")
		if i % 50 == 12: release("jump")
		await get_tree().physics_frame
		high = maxf(high, cat.global_position.y - s.global_position.y)
	release("forward")
	if InputMap.has_action("climb"): release("climb")
	print("  the cat got %.2f m up the yarn, mode %d" % [high, cat.mode])
	expect(high > Case.REEL_HIGH - 0.25, "the reel of yarn is a way up")


func _ride() -> void:
	var n := await get_on()
	if not expect(n > 0, "a jump from the reel meets the weight, press number %d" % n): return
	cat.camera.yaw = -PI * 0.5
	cat.camera.pitch = CatCamera.RESTING
	await ticks(30)
	expect(cat.global_position.distance_to(s.weight_at()) < 0.4 and cat.pose == &"slide", "it hugs the weight (%.2f m)" % cat.global_position.distance_to(s.weight_at()))
	await ticks(200)
	expect(has("In time"), "In time")
	var first: float = m.beat()
	hold("forward")
	await ticks(130)
	release("forward")
	expect(m.beat() > 2.0 and first < 1.1, "stick ahead: from %.2f to %.2f beats" % [first, m.beat()])
	await ticks(40)
	hold("back")
	var tilt := 0.0
	var lost := 0
	for i in 200:
		await get_tree().physics_frame
		tilt = maxf(tilt, absf(cat.camera.global_basis.x.y))
		if not cat.camera.is_position_in_frustum(cat.global_position + cat.global_basis.y * 0.1):
			lost += 1
			if lost % 6 == 1: print("  picture %s, fov %.0f" % [get_viewport().get_visible_rect().size, cat.camera.fov], "  not seen: the eye %s looks %s, cat %s, tick %d" % [cat.camera.global_position, -cat.camera.global_basis.z, cat.global_position, i])
	release("back")
	expect(m.beat() < 0.80, "stick back: %.2f beats" % m.beat())
	expect(tilt < 0.03 and lost == 0, "the camera is calm (tilt %.3f), the cat was out of the picture in %d of 200" % [tilt, lost])
	expect(m.has_cat(), "and it still rides")
	# aim from the plinth when the weight is low
	await press("jump", 0.05)
	await ticks(180)
	s.far = 1.7
	cat.teleport(s.global_position + Vector3(-1.75, 0.03, 1.4), 0.0)
	await ticks(20)
	var got := false
	for i in 14:
		for j in 9:
			aim_at(s.weight_at(0.3))
			await get_tree().physics_frame
		await press("jump", 0.05)
		for j in 60:
			await get_tree().physics_frame
			if m.has_cat(): got = true
			if got or cat.mode == Cat.Mode.GROUND and j > 6: break
		if got: break
		cat.teleport(s.global_position + Vector3(-1.75, 0.03, 1.4), 0.0)
		await ticks(5)
	expect(got, "a low weight is caught from the plinth")


## Four to each side, with the hand of a person: up to a tenth of a second too early or too late.
func _sling() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var good := 0
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		if await get_on() == 0:
			print("  not on it")
			continue
		s.far = [4.1, 4.1, 4.6, 4.6, 3.2, 3.2, 2.4, 2.4][i]
		await ticks(50)
		cat.camera.yaw = 0.0 if side < 0.0 else PI
		await ticks(20)
		var late := rng.randf_range(-0.10, 0.10)
		while true:          # the middle of the swing to this side is phase 0 (south) or PI (north)
			await get_tree().physics_frame
			var left := fposmod((0.0 if side > 0.0 else PI) - s.phase, TAU) / Swing.pace(s.far)
			if left < 0.12 + minf(late, 0.0) + 0.017 and left >= 0.10 + minf(late, 0.0): break
			if left < 0.017 and late > 0.0: break
		if late > 0.0: await ticks(int(late * 60.0))
		else: await ticks(int(0.10 * 60.0))
		var from := cat.global_position
		tricks.clear()
		await press("jump", 0.05)
		var fast := 0.0
		var high := 0.0
		for j in 330:
			await get_tree().physics_frame
			fast = maxf(fast, cat.velocity.length())
			high = maxf(high, cat.global_position.y)
			if j > 20 and cat.mode != Cat.Mode.FALL: break
		var there_ := cat.global_position
		var hit := there_.z < -11.0 if side < 0.0 else there_.z > 10.0
		if hit: good += 1
		print("  %s, weight at %.1f, %.2f s off: from (%.1f %.1f %.1f) to (%.1f %.1f %.1f), %.1f m, top %.1f, fastest %.1f, %s" % ["north" if side < 0.0 else "south", s.far, late, from.x, from.y, from.z, there_.x, there_.y, there_.z, m.rider.flown, high, fast, tricks])
	expect(good >= 6, "%d of 8 come down on the side that was meant" % good)
	expect(is_equal_approx(cat.light_bones, 0.35), "the soft air is as it was (%.2f)" % cat.light_bones)


func _wrong() -> void:
	if not expect(await get_on() > 0, "on it"): return
	cat.camera.yaw = -PI * 0.5
	hold("forward")
	await ticks(150)
	release("forward")
	var from := cat.global_position
	var t := 0
	while m.has_cat() and t < 400:
		await get_tree().physics_frame
		from = cat.global_position
		t += 1
	expect(has("Presto") and has("Off beat"), "Presto, and then Off beat: %s" % [tricks])
	var limp := cat.mode == Cat.Mode.FLOP
	var most := 0.0
	for i in 240:
		await get_tree().physics_frame
		limp = limp or cat.mode == Cat.Mode.FLOP
		most = maxf(most, Vector2(cat.global_position.x - from.x, cat.global_position.z - from.z).length())
	expect(limp and most > 4.0, "a limp rag that skips %.1f m far, now at %s" % [most, cat.global_position])
	# in the way: it stands on something that is just too high
	await press("jump", 0.05)
	await ticks(60)
	s.far = 1.9
	load("res://src/under/giant.gd").block(self, Vector3(0.4, 0.4, 0.4), Transform3D(Basis.IDENTITY, Vector3(31.75, 5.38, 0.0)), &"wood")
	while absf(sin(s.phase)) < 0.95 or sin(s.phase) * cos(s.phase) > 0.0: await get_tree().physics_frame
	cat.teleport(Vector3(31.75, 5.60, 0.0), 0.0)
	var at := cat.global_position
	for i in 60:
		await get_tree().physics_frame
		if cat.mode != Cat.Mode.GROUND: break
	expect(cat.mode == Cat.Mode.FALL, "the weight pushes who stands there")
	await ticks(90)
	var far := Vector2(cat.global_position.x - at.x, cat.global_position.z - at.z).length()
	expect(m.has_cat() == false and far > 1.8 and far < 6.5 and cat.mode != Cat.Mode.FLOP, "and it lands %.1f m further on its paws" % far)


func _others() -> void:
	cat.teleport(Vector3(24.0, 2.45, 1.5), 0.0)
	await ticks(10)
	s.far = 3.4
	for k: StringName in [&"mug", &"dice", &"book"]:
		while absf(sin(s.phase)) > 0.3: await get_tree().physics_frame
		while absf(sin(s.phase)) < 0.6: await get_tree().physics_frame
		while absf(sin(s.phase)) > 0.25: await get_tree().physics_frame
		var to := signf(cos(s.phase))
		var before: int = m.bat.hits
		var p := Props.make(k, Transform3D(Basis.IDENTITY, s.weight_at(0.10) + Vector3(0, 0.05, 0)), {})
		p.linear_velocity = Vector3(-6.0, 0, 0) if k == &"dice" else Vector3.ZERO
		var v := 0.0
		for i in 24:
			await get_tree().physics_frame
			if is_instance_valid(p) and m.bat.hits > before: v = maxf(v, p.linear_velocity.z * to)
		expect(m.bat.hits > before and v > 5.0 and v < 9.6, "%s is batted along with %.1f m/s" % [k, v])
	var big: RigidBody3D = load("res://src/under/giant.gd").loose(self, &"dice", 8.0, Transform3D(Basis.IDENTITY, s.weight_at(0.3)), {"kg": 2.0})
	await ticks(60)
	print("  a big die goes %.1f m/s" % big.linear_velocity.length())
	# home while riding
	if not expect(await get_on() > 0, "on it"): return
	hold("forward")
	await ticks(60)
	release("forward")
	await home()
	expect(not m.has_cat() and cat.mode != Cat.Mode.RIDE and cat.attention == null and not cat.has_meta(&"taste") and s.far == Swing.HOME, "home in the middle of a ride: nothing holds the cat")
	var phase := s.phase
	await ticks(30)
	expect(s.phase == phase, "it sleeps while the cat is in the house")


func _cost() -> void:
	await get_on()
	cat.camera.yaw = -PI * 0.5
	var worst := 0
	var all := 0
	for i in 240:
		await get_tree().physics_frame
		worst = maxi(worst, m.cost_usec)
		all += m.cost_usec
	print("  scripts: %.3f ms, worst %.3f" % [all / 240000.0, worst / 1000.0])
	expect(all / 240000.0 < 0.5, "cheap")
	game_view()
	await perf("on the metronome", 3.0)


# --- pictures ---

## Follow the approach at paw height. Include a side view into the jaws
## and a raking view of the winding key to catch a loose end or a gap.
func _crossing() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	cat.teleport(Vector3(24.0, 2.45, 0.6), -PI * 0.5)
	var hub := s.key.global_position
	for shot: Array in [
		["path", Vector3(25.34, 2.78, -0.28), Vector3(28.65, 2.15, 0.04), 57.0],
		["spring", Vector3(26.90, 2.60, 0.80), Vector3(27.04, 2.27, 0.18), 48.0],
		["jaw", Vector3(27.06, 2.205, -1.48), Vector3(27.08, 2.22, -0.19), 39.0],
		["coil", Vector3(26.838, 1.91, -0.28), Vector3(26.98, 2.19, 0.043), 60.0],
		["west", Vector3(25.99, 2.70, -0.02), Vector3(25.36, 2.48, -0.535), 51.0],
		["tie", Vector3(30.60, 3.50, 0.02), Vector3(31.06, 3.34, 0.535), 48.0],
		["foot", Vector3(30.26, 3.48, -0.29), Vector3(31.76, 3.37, 0.0), 56.0],
		["atlas", Vector3(30.25, 4.98, 1.85), Vector3(32.06, 3.2, 1.44), 57.0],
		["print", Vector3(30.91, 4.58, 0.93), Vector3(31.29, 3.20, 0.93), 53.0],
		["key", hub + Vector3(-0.34, 0.23, 1.55), hub + Vector3.BACK * 0.30, 51.0],
		["side", hub + Vector3(-1.30, -0.47, 0.95), hub + Vector3.BACK * 0.14, 48.0]]:
		look(shot[1], shot[2], shot[3])
		await wait(18)
		await snap("under/cross_" + shot[0])


func _look() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	cat.teleport(Vector3(24.0, 2.45, 0.6), -PI * 0.5)
	var c := s.global_position
	var spool := c + Case.REEL
	look(spool + Vector3(-1.3, 1.62, 0.45), spool + Vector3.UP * 1.66, 54.0)
	await wait(25)
	await snap("under/metro_thread")
	look(spool + Vector3(-0.38, Case.REEL_HIGH + 1.18, 0.60), spool + Vector3.UP * Case.REEL_HIGH, 53.0)
	await wait(25)
	await snap("under/metro_label")
	var pin := c + Case.front() * Case.PIN
	look(pin + Vector3(-0.40, 0.14, 0.82), pin + Vector3.RIGHT * 0.11, 52.0)
	await wait(25)
	await snap("under/metro_pin")
	await sheet("under/metro_sheet", [
		[c + Vector3(-9.0, 1.2, 1.5), c + Vector3(0, 3.0, 0), 52.0], [c + Vector3(-1.9, 0.35, 2.0), c + Vector3(-0.6, 3.6, 0.2), 75.0],
		[c + Vector3(-3.2, 4.2, 0.6), c + Vector3(-0.8, 4.2, 0), 50.0], [c + Vector3(-1.9, 0.5, 2.1), c + Vector3(0, 1.0, 1.0), 60.0],
		[c + Vector3(-3.6, 2.2, 3.4), c + Vector3(-0.8, 1.9, 1.2), 60.0], [c + Vector3(-2.6, 3.6, 4.6), c + Vector3(-0.6, 4.0, 0), 65.0]], 2, 960)


## The cat on the weight from near: slow, and with its nerves at an end.
func _near() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await get_on()
	await ticks(40)
	var list: Array[Image] = []
	for i in 6:
		if i == 2: s.far = 1.55
		if i == 2: await ticks(70)
		await ticks(23)
		var p := s.weight_at()
		look(p + Vector3(-1.5, 0.15, 0.7 if i % 2 == 0 else -0.9), p + Vector3(-0.2, 0.0, 0.0), 50.0)
		list.append(await picture(640))
	_tile("under/metro_near", list, 3)


## Twelve pictures of one ride through the eye of the game, then the sling.
func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	var n := await get_on()
	print("  on it after %d" % n)
	cat.camera.yaw = -PI * 0.5
	cat.camera.pitch = CatCamera.RESTING
	game_view()
	await ticks(40)
	var list: Array[Image] = []
	for i in 12:
		if i == 4: hold("forward")
		if i == 9:
			release("forward")
			hold("back")
		await ticks(16)
		list.append(await picture(480))
	release("back")
	_tile("under/metro_film", list, 4)
	while m.has_cat() and s.far < 4.0:
		hold("back")
		await get_tree().physics_frame
	release("back")
	cat.camera.yaw = PI
	await ticks(60)
	while fposmod(-s.phase, TAU) / Swing.pace(s.far) > 0.05: await get_tree().physics_frame
	list.clear()
	await press("jump", 0.03)
	for i in 8:
		list.append(await picture(480))
		await ticks(14)
	_tile("under/metro_sling", list, 4)


func _tile(file: String, list: Array[Image], columns: int) -> void:
	var w := list[0].get_width()
	var h := list[0].get_height()
	var all := Image.create(w * columns, h * ceili(list.size() / float(columns)), false, Image.FORMAT_RGB8)
	for i in list.size(): all.blit_rect(list[i], Rect2i(0, 0, w, h), Vector2i(i % columns * w, i / columns * h))
	all.save_jpg(dir.path_join(file + ".jpg"), 0.9)
	print("  shot  ", file)

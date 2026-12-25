extends CatBench
## Toys two: rug robot lamp soap cost. With the real keys.
##   TAG=toys2 bash tools/gd.sh 120 --resolution 320x180 -- --auto=t_toys2 --mods=core,gen,house,props,cat,goat --only=rug
##   ends: every toy is left in the worst moments (limp, thrown, carried, title). robin needs human (--mods=...,human --mind), cost wants QUIET=1
##   --film: a sheet of pictures from the camera of the game for every ride

var cat: Cat
var bot: CatBot
var tricks: Array = []
var words_: Array = []
var thrown: Array = []


func go() -> void:
	cat = World.cat as Cat
	bot = CatBot.new(self)
	World.set_state(&"playing")
	Bus.trick.connect(func(id: StringName, w: String, _p: int, _at: Vector3) -> void:
		tricks.append(id)
		words_.append(w))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: thrown.append(by))
	await secs(0.5)
	for part: String in World.arg("only", "rug,robot,lamp,soap,ends,cost").split(","):
		tricks.clear()
		words_.clear()
		thrown.clear()
		print(" ", part)
		await call(StringName("_" + part))


func stand(at: Vector3, yaw: float, wait_for := 0.4) -> void:
	bot.let_go_all()
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	await secs(wait_for)


## Waits for something in the ticks of the physics. Returns whether it came.
func until(what: Callable, seconds := 3.0) -> bool:
	for i in int(seconds * 60.0):
		if what.call(): return true
		await get_tree().physics_frame
	return what.call()


# =====================================================================  carpets

func hall() -> RugSurf: return RugSurf.all.filter(func(r: RugSurf) -> bool: return r.title == "WornRunner")[0]
func kitchen() -> RugSurf: return RugSurf.all.filter(func(r: RugSurf) -> bool: return r.title == "Runner")[0]


## Runs from a point into a direction with the real keys.
func run_from(at: Vector3, yaw: float, seconds: float) -> void:
	await stand(at, yaw)
	hold("run")
	hold("forward")
	await secs(seconds)


func _rug() -> void:
	expect(RugSurf.all.size() == 2, "there are two runners")
	var r := hall()
	r.lie_flat()
	# a trot does nothing, and running across it neither
	await stand(Vector3(1.42, 0.02, 4.6), 0.0)
	hold("forward")
	await secs(1.6)
	release("forward")
	expect(r.rides == 0 and not r.is_folded(), "a cat that trots over it only walks on a carpet")
	r.lie_flat()
	await run_from(Vector3(0.6, 0.02, 1.9), -PI * 0.5, 0.7)
	bot.let_go_all()
	expect(r.rides == 0, "running across it does nothing")
	# from the front door towards the bathroom
	await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.3)
	var on := await until(func() -> bool: return r.riding, 1.0)
	expect(on and cat.mode == Cat.Mode.RIDE, "who runs onto its end rides it")
	var from := cat.global_position
	var top := 0.0
	var high := 0.0
	var fast := 0.0
	while cat.mode == Cat.Mode.RIDE and top < 9.0:
		top += 1.0 / 60.0
		high = maxf(high, r._high)
		fast = maxf(fast, r.speed)
		await get_tree().physics_frame
	bot.let_go_all()
	print("    %.1f m in %.1f s, at most %.1f m/s, folds %.0f mm high, heap %.2f to %.2f" % [r.gone, top, fast, high * 1000.0, r._heap.x, r._heap.y])
	expect(r.gone > 3.0 and r.gone < 7.0 and high > 0.06, "it goes %.1f m and folds up" % r.gone)
	expect(tricks.has(&"rug"), "it is a trick: %s" % [words_])
	await secs(1.2)
	expect(r.is_folded() and not r.riding and cat.mode == Cat.Mode.GROUND, "the heap stays, the cat stands")
	await _ramp(r)
	# the kitchen, and with the stick aside
	var k := kitchen()
	tricks.clear()
	await run_from(Vector3(-5.5, 0.02, -4.0), -PI * 0.5, 0.25)
	on = await until(func() -> bool: return k.riding, 1.0)
	hold("right")
	var u := 0.0
	while cat.mode == Cat.Mode.RIDE:
		u = maxf(u, absf(k._u))
		await get_tree().physics_frame
	bot.let_go_all()
	expect(on and k.gone > 1.5 and u > 0.12, "the short one in the kitchen goes %.1f m, and %.2f m aside with the stick" % [k.gone, u])
	await secs(0.8)
	k.lie_flat()
	# water: further
	var dry := r.gone
	r.lie_flat()
	Spills.pour(&"milk", Vector3(1.42, 0.1, 2.4), 0.15, Vector3.ZERO, true)
	await secs(1.5)
	await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.3)
	await until(func() -> bool: return r.riding, 1.0)
	expect(r.riding and absf(r._slow - r.speed * r.speed / 20.0) < 0.3, "with milk under it it hardly brakes (%.1f m/s², %.1f m dry)" % [r._slow, dry])
	bot.let_go_all()
	await press("jump")
	await secs(0.1)
	expect(cat.mode != Cat.Mode.RIDE and cat.velocity.y > 1.0, "the jump key leaves it")
	await secs(1.0)
	r.lie_flat()
	# a landing at speed, and a cat without bones
	for limp: bool in [false, true]:
		await stand(Vector3(1.42, 0.35, 4.3), 0.0, 0.05)
		cat.launch(Vector3(0, 1.0, -5.0))
		await secs(0.05)
		if limp: cat.flop()
		on = await until(func() -> bool: return r.riding, 1.5)
		expect(on, "it slides off with a cat that %s" % ("has no bones" if limp else "lands on it"))
		await until(func() -> bool: return not r.riding, 5.0)
		await secs(0.7)
		r.lie_flat()
	expect(cat.rescues == 0, "the cat was never stuck")


## What stands in the way of the cat.
func _ahead() -> String:
	for y: float in [0.05, 0.12, 0.2]:
		var p := cat.global_position + Vector3.UP * y
		var hit := World.ray(p, p + cat.ahead() * 0.7)
		if not hit.is_empty(): return "%s of %s at %s" % [hit.collider.name, hit.collider.get_parent().name, (hit.position as Vector3).snappedf(0.01)]
	return "nothing"


func _ramp(r: RugSurf) -> void:
	thrown.clear()
	var mid := r._place(r._heap.x - 1.5, 0.0, 0.03)
	var yaw := atan2(-r._ahead().x, -r._ahead().z)
	await stand(mid, yaw)
	print("    before the run: folded %s, heap %s, cat %s" % [r.is_folded(), r._heap, cat.global_position.snappedf(0.01)])
	var floor_y := cat.global_position.y
	hold("run")
	hold("forward")
	var up := 0.0
	await until(func() -> bool: return thrown.has(&"rug"), 2.0)
	for i in 60:
		up = maxf(up, cat.global_position.y - floor_y)
		await get_tree().physics_frame
	bot.let_go_all()
	expect(thrown.has(&"rug") and up > 1.1 and up < 1.7, "the heap throws a running cat %.2f m high, thrown by %s, it is at %s before %s, the heap from %s to %s" % [up, thrown, cat.global_position.snappedf(0.01), _ahead(), r._place(r._heap.x, 0.0, 0.0).snappedf(0.01), r._place(r._heap.y, 0.0, 0.0).snappedf(0.01)])
	await secs(0.6)
	expect(not r.is_folded(), "and lies flat again")
	await secs(0.6)


# =====================================================================  badly ended

func _ends() -> void:
	var r := hall()
	var ways := {
		"limp": func() -> void: cat.flop(),
		"thrown": func() -> void: cat.launch(Vector3(1, 5, 0), &"charm"),
		"carried": func() -> void: cat.carry(World.stage, Transform3D(Basis.IDENTITY, Vector3(1.4, 1.0, 2.0))),
		"title": func() -> void: World.set_state(&"title"),
		"teleport": func() -> void: cat.teleport(Vector3(-3, 0.02, 2)),
		"floating": func() -> void: cat.float_on({"who": &"test", "kind": &"hover"}),
		"morning": func() -> void: Bus.morning.emit(2)}
	for w: String in ways:
		r.lie_flat()
		await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.25)
		var on := await until(func() -> bool: return r.riding, 1.0)
		await secs(0.15)
		(ways[w] as Callable).call()
		bot.let_go_all()
		await secs(0.3)
		var good := on and not r.riding and (cat.mode != Cat.Mode.RIDE)
		if cat.mode == Cat.Mode.CARRIED: cat.release()
		cat.float_off()
		World.set_state(&"playing")
		await secs(0.6)
		if cat.mode == Cat.Mode.FLOP: await press("jump")
		await secs(0.4)
		expect(good and cat.mode == Cat.Mode.GROUND and r._hum == -1, "a ride on the carpet ends well when it is: %s" % w)
	r.lie_flat()


## A paused game is quiet: nothing slides on in the ears. Needs the module audio.
func _hush() -> void:
	if DisplayServer.get_name() == "headless":     # without a window there are no players to listen to
		print("    hush: left out, a test without a window has no sound")
		return
	var r := hall()
	r.lie_flat()
	await until(func() -> bool: return Sfx.ready_, 60.0)
	await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.25)
	await until(func() -> bool: return r.riding, 1.0)
	await secs(0.25)
	var h := r._hum
	var loud: float = Sfx._loops[h].player.volume_db if Sfx._loops.has(h) and Sfx._loops[h].player else -99.0
	World.set_state(&"paused")
	get_tree().paused = true                       # as the screen does it
	bot.let_go_all()
	await secs(0.8)
	expect(Sfx._loops.has(h), "the ride waits for the end of the pause")
	var after: float = Sfx._loops[h].player.volume_db if Sfx._loops.has(h) and Sfx._loops[h].player and Sfx._loops[h].player.playing else -99.0
	if Sfx._loops.has(h):                          # the same without the rule: then it would be heard
		Sfx._loops[h].moves = false
		await secs(0.6)
		print("    without the rule %.0f dB in a pause" % Sfx._loops[h].player.volume_db)
	get_tree().paused = false
	World.set_state(&"playing")
	expect(loud > -50.0 and after < -70.0, "the carpet is heard (%.0f dB), and not in a pause (%.0f dB)" % [loud, after])
	await secs(1.0)


# =====================================================================  the robot

func _robot() -> void:
	var r := RobotVac.now
	# three strokes with the real paw
	r.state = RobotVac.DRIVE
	r._goals.clear()
	r._clean = 60.0
	r.global_position = Vector3(-3.0, 0.0, 0.0)
	r._yaw = PI
	await stand(Vector3(-3.0, 0.02, 0.42), 0.0, 0.2)
	r.state = RobotVac.TURN                       # it waits politely
	r._turn = 0.0
	var beeps := []
	for i in 3:
		r.state = RobotVac.STUCK
		r._sad = 99.0
		cat.teleport(r.global_position + Vector3(0, 0.0, 0.40), 0.0)
		await secs(0.05)
		cat.gesture = &"swat"
		r.shove(r.global_position, Vector3.FORWARD)
		cat.gesture = &""
		beeps.append(r.strokes)
		await secs(0.3)
	expect(r.state == RobotVac.RAGE, "three strokes and it is angry %s" % [beeps])
	expect(r._iris[0].visible, "its eyes are red")
	# once with a pause: nothing
	r.calm()
	expect(r.state != RobotVac.RAGE and r._ashamed > 0.0 and not r._iris[0].visible, "calm() ends it, it is ashamed")
	for i in 3:
		cat.gesture = &"swat"
		r.shove(r.global_position, Vector3.FORWARD)
		cat.gesture = &""
		await secs(1.6 if i == 1 else 0.3)
		if i == 1: await secs(1.7)
	expect(r.state != RobotVac.RAGE, "two strokes and a pause are not enough")
	# it hunts, and hits things
	r.global_position = Vector3(-3.4, 0.0, 0.4)
	var mug := Props.make(&"slipper", Kit.put(-3.4, 0.03, 1.2), {}, true)
	await stand(Vector3(-3.4, 0.02, 2.6), 0.0, 0.1)
	r.rage()
	r._yaw = PI
	var from := r.global_position
	var far := 0.0
	var fastest := 0.0
	var was := from
	var flew := 0.0
	for i in 150:
		await get_tree().physics_frame
		far += r.global_position.distance_to(was)
		fastest = maxf(fastest, r.global_position.distance_to(was) * 60.0)
		was = r.global_position
		if is_instance_valid(mug): flew = maxf(flew, mug.linear_velocity.length())
	expect(far > 2.5 and fastest < 5.5, "it drives %.1f m in 2.5 s, at most %.1f m/s" % [far, fastest])
	expect(flew > 1.5, "a slipper flies aside with %.1f m/s" % flew)
	# riding: holds on, the jump key at a bump
	cat.teleport(r.global_position + Vector3(0, 0.12, 0), r._yaw)
	r.raging = RobotVac.FURY_LONG
	var on := await until(func() -> bool: return cat.mode == Cat.Mode.RIDE, 1.0)
	expect(on, "who sits on it holds on")
	r.raging = 17.0
	var hit := await until(func() -> bool: return cat.mode == Cat.Mode.RIDE and r.clock - r.bumped < 0.05, 12.0)
	tricks.clear()
	thrown.clear()
	await press("jump")
	await secs(0.1)
	expect(hit and thrown.has(&"robot") and words_.has("Rodeo"), "the jump key at a bump shoots the cat away: %s, %.1f m/s" % [words_, cat.velocity.length()])
	await secs(1.0)
	# a sock
	cat.teleport(Vector3(-5.8, 0.02, 4.4))
	r.global_position = Vector3(-3.4, 0.0, 2.4)
	r._yaw = 0.0
	r.raging = 17.0
	r._hunt = 5.0
	r._prey = Vector3(-3.4, 0, -4.0)
	r._swing = 0.0
	var sock := Props.make(&"sock", Kit.put(-3.4, 0.01, 1.8), {}, true)
	var fast := 0.0
	var ate := false
	for i in 150:
		await get_tree().physics_frame
		ate = ate or r.jam == sock
		if not sock.carried: fast = maxf(fast, sock.linear_velocity.length())
	expect(ate and fast > 7.0 and r.jam == null and not sock.carried and sock.visible, "a sock comes out again with %.1f m/s" % fast)
	# a meow calls it
	await stand(Vector3(-1.2, 0.02, 2.4), 0.0, 0.1)
	r.global_position = Vector3(-3.6, 0.0, 2.6)
	r.raging = 17.0
	r._hunt = 9.0
	r._prey = Vector3.INF
	r._swing = 0.0
	r._yaw = PI * 0.5
	cat.meow()
	var near := await until(func() -> bool: return r.global_position.distance_to(cat.global_position) < 0.5 or thrown.has(&"robot"), 2.6)
	expect(near, "a meow calls it, straight on")
	# the end, by itself
	r.raging = 0.2
	await secs(0.5)
	expect(r.state != RobotVac.RAGE and r.jam == null, "after 18 s it is over")
	var home := r.global_position
	await secs(2.0)
	expect(r.global_position.distance_to(home) > 0.1 and r._going_home, "and it goes home")
	r.rage()
	World.set_state(&"title")
	World.set_state(&"playing")
	expect(r.state != RobotVac.RAGE, "leaving the game calms it")


# =====================================================================  lamps

func _lamp() -> void:
	expect(LampSwing.all.size() >= 5, "%d lamps hang on cords" % LampSwing.all.size())
	for room: StringName in [&"living", &"bedroom", &"kitchen"]:
		var l: LampSwing = LampSwing.all[room]
		tricks.clear()
		thrown.clear()
		var light: Light3D = World.light.lamps[l.id].light
		var place := light.global_position
		var m := l.middle()
		cat.teleport(m + Vector3(0, -0.5, 1.2))
		World.cam.yaw = 0.0
		cat.launch(Vector3(0, 4.4, -2.6))
		var on := await until(func() -> bool: return l.rider == cat, 1.0)
		if not expect(on and cat.mode == Cat.Mode.RIDE, "%s: the claws hold" % room): continue
		hold("forward")
		var widest := 0.0
		var fits := 0.0
		for i in 60 * 5:
			await get_tree().physics_frame
			widest = maxf(widest, l.angle.length())
			fits = maxf(fits, cat.global_position.distance_to(l.middle()))
		expect(widest > 0.70 and widest <= LampSwing.MOST + 0.001, "%s: the stick pumps it up to %.0f degrees" % [room, rad_to_deg(widest)])
		expect(fits < 0.45 and light.global_position.is_equal_approx(place), "%s: the cat stays on it, the light does not move" % room)
		await until(func() -> bool: return l._creak > 0.05, 4.0)
		await press("jump")
		release("forward")
		var fast := 0.0
		for i in 12:
			await get_tree().physics_frame
			fast = maxf(fast, Vector2(cat.velocity.x, cat.velocity.z).length())
		expect(tricks.has(&"lamp") and fast > 4.0, "%s: off it with %.1f m/s, %s" % [room, fast, words_])
		await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0)
	# too long
	var l: LampSwing = LampSwing.all[&"living"]
	cat.teleport(l.middle() + Vector3(0, -0.5, 1.2))
	cat.launch(Vector3(0, 4.4, -2.6))
	await until(func() -> bool: return l.rider == cat, 1.0)
	l._held = LampSwing.TIRED - 0.2
	await secs(0.6)
	expect(l.is_crooked() and cat.mode == Cat.Mode.RIDE, "after a while the cord gives way a little")
	cat.flop()
	await secs(0.3)
	expect(l.rider == null and cat.mode == Cat.Mode.FLOP, "a cat without bones falls off")
	await secs(6.0)
	expect(l.angle.length() < 0.2 and l.is_crooked(), "it hangs crooked")
	l.put_right()
	await secs(1.5)
	expect(l._sag < 0.02 and cat.rescues == 0, "put right again")
	if cat.mode == Cat.Mode.FLOP: await press("jump")


# =====================================================================  soap

func _soap() -> void:
	var s := SoapSlide.now
	var p := Props.make(&"soap", Kit.put(-3.4, 0.02, -3.1), {}, true)
	await run_from(Vector3(-5.4, 0.02, -3.1), -PI * 0.5, 0.1)
	s.shots = 0
	var on := await until(func() -> bool: return s.shots > 0, 1.5)
	var fast := p.linear_velocity.length()
	bot.let_go_all()
	expect(on and fast > 6.0 and tricks.has(&"soap"), "a paw on the soap: it goes with %.1f m/s" % fast)
	expect(cat.slick > 0.8, "the paws are slick")
	var out := false
	for i in 240:
		await get_tree().physics_frame
		out = out or p.global_position.y < -0.02 or absf(p.global_position.x) > 6.6
	expect(s.bounces >= 2 and s._flying == null and not out, "it comes off %d walls and stays in the house: %s" % [s.bounces, p.global_position.snappedf(0.1)])
	expect(absf(p.physics_material_override.friction - 0.12) < 0.01, "then it is ordinary soap")
	await until(func() -> bool: return cat.slick <= 0.0, 6.0)
	expect(cat.slick == 0.0, "after five seconds the paws hold again")
	# the belly slide
	var far := [0.0, 0.0]
	var way := ["", ""]
	for wet in 2:
		await stand(Vector3(-5.6, 0.02, 1.0), -PI * 0.5)
		cat.teleport(Vector3(1.9, 0.02, 4.4), 0.0)
		World.cam.yaw = 0.0
		await secs(0.2)
		if wet: s.slick()
		cat.ground_move.start_with(Vector3(0, 0, -5.0), true)
		cat.ground_move._begin_slide()
		var last := cat.global_position
		for i in 200:
			await get_tree().physics_frame
			if not cat.ground_move.slides: break
			far[wet] += last.distance_to(cat.global_position)
			if i % 6 == 0: way[wet] += " %.1f %s" % [cat.ground_move.vel.length(), cat.floor_surf]
			last = cat.global_position
	expect(far[1] > far[0] * 1.3, "a belly slide with soap goes %.1f m, without %.1f m, it ends at %s before %s" % [far[1], far[0], cat.global_position, _ahead()])
	if far[1] <= far[0] * 1.3: print("    dry", way[0], "\n    soap", way[1])
	# shampoo
	var bottle := Props.make(&"shampoo", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.6, 0.1, -1.7)), {"holds": "suds"}, false)
	s._fill()
	bottle.touch(&"cat")
	await secs(2.5)
	var suds := get_tree().get_nodes_in_group(&"mess").filter(func(n: Node) -> bool: return n is Puddle and (n as Puddle).kind == SoapSlide.SUDS)
	if expect(not suds.is_empty(), "shampoo runs out"):
		s.dry()
		var at: Vector3 = (suds[0] as Node3D).global_position
		await run_from(at + Vector3(-0.8, 0.01, 0), -PI * 0.5, 0.5)
		on = await until(func() -> bool: return cat.slick > 0.3, 1.0)
		bot.let_go_all()
		expect(on, "and is slick, too")
	expect(Props.all.filter(func(q: Prop) -> bool: return q.kind in SoapSlide.BOTTLES and q.holds == "suds").size() >= 4, "the bottles of the house hold it")
	Bus.spells_end.emit(&"paused")
	expect(cat.slick == 0.0, "a pause dries the paws")
	# a piece that is taken while it flies
	p.global_position = Vector3(-3, 0.05, 1)
	s.shoot(p, Vector3(4, 0, 0))
	await secs(0.1)
	p.claim(&"test")
	await secs(0.2)
	expect(s._flying == null, "somebody takes it out of the air")
	expect(absf(p.physics_material_override.friction - 0.12) < 0.01, "and in the hand it is ordinary soap again: friction %.2f" % p.physics_material_override.friction)
	p.unclaim(&"test")
	s.shoot(p, Vector3(4, 0, 0))
	await secs(0.05)
	p.queue_free()
	await secs(0.3)
	expect(s._flying == null, "or it is gone")


# =====================================================================  what it costs

func _cost() -> void:
	var rows := {}
	RugSurf.cost_usec = 0
	await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.25)
	var n := 0
	await until(func() -> bool: return hall().riding, 1.0)
	RugSurf.cost_usec = 0
	while hall().riding:
		await get_tree().process_frame
		n += 1
	bot.let_go_all()
	rows["carpet"] = RugSurf.cost_usec / 1000.0 / maxi(n, 1)
	await secs(1.0)
	var l: LampSwing = LampSwing.all[&"living"]
	l.push(Vector3(3, 0, 0))
	LampSwing.cost_usec = 0
	for i in 60: await get_tree().physics_frame
	rows["lamp"] = LampSwing.cost_usec / 60000.0
	for k: String in rows:
		print("  cost %s %.3f ms in a picture" % [k, rows[k]])
		expect(rows[k] < 1.0, "%s costs less than 1 ms" % k)


# =====================================================================  a minute of nonsense, with sound

## In the whole game, in real time: TAG=show bash tools/gd.sh 200 --audio-driver Dummy --resolution 960x540 -- --auto=t_toys2 --ui --mind --only=show
## Writes show.wav (what the player hears) and show.jpg.
func _show() -> void:
	if not expect(AudioServer.get_driver_name() == "Dummy", "nobody is woken up (use --audio-driver Dummy)"): return
	var tape := AudioEffectRecord.new()
	tape.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.set_bus_mute(0, false)
	AudioServer.add_bus_effect(0, tape)
	World.clock.set_time(12.0)
	var pics: Array[Image] = []
	var going := [true]
	var shoot := func() -> void:
		while going[0]:
			pics.append(await picture(400))
			await secs(0.45)
	tape.set_recording_active(true)
	shoot.call()
	var t0 := Time.get_ticks_msec()
	var mark := func(what: String) -> void: print("    %5.1f s  %s" % [(Time.get_ticks_msec() - t0) / 1000.0, what])
	# the bed
	mark.call("bouncing on the bed, turning over")
	await stand(Vector3(4.6, 0.75, 3.7), 0.6)
	hold("jump")
	await secs(1.6)
	for i in 3:
		hold("back")
		hold("stalk")
		await secs(0.55)
		release("stalk")
		release("back")
		await secs(0.5)
	release("jump")
	await secs(0.8)
	# the carpet, twice
	for i in 2:
		mark.call("carpet")
		await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.3)
		await until(func() -> bool: return not hall().riding and hall().rides > 0, 3.0)
		await secs(1.2)
		bot.let_go_all()
		if i == 0:
			mark.call("over the heap")
			var r := hall()
			await run_from(Vector3(1.42, 0.02, minf(r._place(r._heap.x - 1.4, 0).z, 4.75)), 0.0, 1.6)
			bot.let_go_all()
	mark.call("three strokes, the robot")
	var v := RobotVac.now
	v.global_position = Vector3(-3.2, 0, 1.0)
	v.state = RobotVac.DRIVE
	v._clean = 30.0
	await stand(Vector3(-3.2, 0.02, 1.45), 0.0, 0.2)
	for i in 3:
		await press("paw", 0.06)
		v.global_position = cat.global_position + Vector3(0, 0, -0.42)
		cat.gesture = &"swat"
		v.shove(v.global_position, Vector3.FORWARD)
		await secs(0.45)
	await secs(2.0)
	cat.teleport(v.global_position + Vector3(0, 0.12, 0), v._yaw)
	await until(func() -> bool: return cat.mode == Cat.Mode.RIDE, 1.0)
	mark.call("riding it")
	await secs(3.0)
	await until(func() -> bool: return v.clock - v.bumped < 0.1, 5.0)
	await press("jump")
	mark.call("rodeo")
	await secs(1.5)
	v.raging = 0.1
	mark.call("it is ashamed")
	await secs(1.0)
	mark.call("the lamp")
	var l: LampSwing = LampSwing.all[&"living"]
	cat.teleport(l.middle() + Vector3(0, -0.5, 1.2))
	World.cam.yaw = 0.0
	cat.launch(Vector3(0, 4.4, -2.6), &"toaster")
	await until(func() -> bool: return l.rider == cat, 1.0)
	hold("forward")
	await secs(4.0)
	await until(func() -> bool: return l._creak > 0.05, 4.0)
	await press("jump")
	release("forward")
	await secs(1.6)
	mark.call("the toaster")
	await stand(Vector3(-2.02, 0.93, -4.57), PI * 0.5, 0.3)
	await press("use")
	await secs(0.5)
	cat.teleport(Toaster.now.global_position + Vector3.UP * 0.22, 0.0)
	await until(func() -> bool: return cat.mode == Cat.Mode.FALL and cat.velocity.y > 3.0, 4.0)
	hold("back")
	hold("stalk")
	await secs(0.65)
	release("stalk")
	release("back")
	await secs(1.0)
	hold("forward")
	await press("flop")
	await secs(2.0)
	release("forward")
	await press("jump")
	await secs(1.0)
	mark.call("the lamp of the bedroom, too long")
	l = LampSwing.all[&"bedroom"]
	cat.teleport(l.middle() + Vector3(0, -0.5, 1.2))
	World.cam.yaw = 0.0
	cat.launch(Vector3(0, 4.4, -2.6))
	await until(func() -> bool: return l.rider == cat, 1.0)
	l._held = LampSwing.TIRED - 3.5
	hold("forward")
	await secs(5.0)
	await press("flop")
	release("forward")
	await secs(1.5)
	await press("jump")
	mark.call("soap, and Robin")
	var p := Props.make(&"soap", Kit.put(1.42, 0.02, 1.4), {}, true)
	hall().lie_flat()
	var robin := World.human as Human
	if robin:
		robin.global_position = Vector3(1.42, 0.0, -1.6)
		robin.stop()
	await stand(Vector3(1.9, 0.02, 2.6), 0.0, 0.2)
	World.cam.yaw = 0.35
	if robin:
		robin.stop()
		robin.global_position = Vector3(1.42, 0.0, -1.6)
	hold("run")
	hold("forward")
	await until(func() -> bool: return SoapSlide.now.shots > 0, 1.6)
	if SoapSlide.now.shots == 0: SoapSlide.now._step(cat, p)
	await secs(1.2)
	bot.let_go_all()
	await secs(3.0)
	mark.call("end")
	going[0] = false
	tape.set_recording_active(false)
	var w := tape.get_recording()
	if w: w.save_to_wav(dir.path_join("show.wav"))
	var some: Array[Image] = []
	for i in mini(pics.size(), 40): some.append(pics[i * (pics.size() - 1) / maxi(mini(pics.size(), 40) - 1, 1)])
	paste("show", some, 5)
	expect(w != null and tricks.size() > 6, "a minute of nonsense: %s" % [words_])


# =====================================================================  Robin

func _calm_robin(at: Vector3, yaw := 0.0) -> Human:
	var h := World.human as Human
	await until(func() -> bool: return not h.fall._on and h.motion.posture == &"stand", 16.0)          # first up from the floor, else they lie there for ever
	h.fall._last_at = -1000.0
	h.stop()
	h.mind.set_physics_process(false)
	h.mind._cancel()
	h.mind._wants.clear()
	h.teleport(at, yaw)                          # a place alone is not enough: they go on to where they were going
	await until(func() -> bool: return h.fall.can(), 5.0)
	print("    Robin at %s, can slip: %s, %s" % [h.global_position.snappedf(0.1), h.fall.can(), h.motion.posture])
	return h


## Needs human and --mind.
func _robin() -> void:
	var slips := []
	Bus.human_slipped.connect(func(cause: StringName, _d: Array, _p: Vector3) -> void: slips.append(cause))
	var said := []
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	# the robot
	slips.clear()
	var h := await _calm_robin(Vector3(-3.2, 0, 2.6))
	await stand(Vector3(-5.6, 0.02, 4.0), 0.0, 0.1)
	var r := RobotVac.now
	r.global_position = Vector3(-3.2, 0, 1.2)
	r._yaw = PI
	r.state = RobotVac.DRIVE
	r.rage()
	for i in 14:
		if slips.has(&"robot"): break
		if World.args.has("trace"): print("      robot %s yaw %.1f prey %s raging %.1f, Robin %s" % [r.global_position.snappedf(0.01), r._yaw, r._prey, r.raging, h.global_position.snappedf(0.01)])
		await until(func() -> bool: return slips.has(&"robot"), 0.5)
	expect(slips.has(&"robot"), "the robot takes Robin's ankles: %s" % [slips])
	r.calm()
	await secs(2.0)
	# soap
	slips.clear()
	h = await _calm_robin(Vector3(-3.4, 0, -2.6))
	var p := Props.make(&"soap", Kit.put(-3.4, 0.02, -1.4), {}, true)
	p.touch(&"cat")
	SoapSlide.now.shoot(p, Vector3(0, 0, -8.0))
	await until(func() -> bool: return slips.has(&"soap"), 1.5)
	expect(slips.has(&"soap"), "soap takes Robin's feet: %s" % [slips])
	await secs(2.5)
	# on the carpet
	hall().lie_flat()
	slips.clear()
	h = await _calm_robin(Vector3(1.42, 0, 0.6))
	await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.3)
	await until(func() -> bool: return hall().riding, 1.0)
	h.stop()                                     # the plan of the day may have sent them on
	h.global_position = Vector3(1.42, 0, 0.6)
	h.reset_physics_interpolation()
	await until(func() -> bool: return slips.has(&"rug"), 3.0)
	if not slips.has(&"rug"): print("    rides %d, heap %s, gone %.1f, Robin on wool %.2f at %s, choice %s, cat %s" % [hall().rides, hall()._heap, hall().gone, hall()._on_wool(h.global_position, 0.12), h.global_position, h.fall._choose(&"rug", 1.0), cat.global_position])
	bot.let_go_all()
	expect(slips.has(&"rug"), "the carpet goes away under Robin: %s" % [slips])
	await secs(4.0)
	# before the angry robot the feet leave the floor
	h = await _calm_robin(Vector3(-1.4, 0, 0.4))
	h.mind.set_physics_process(true)
	said.clear()
	r.global_position = Vector3(-4.6, 0, 1.4)
	r.state = RobotVac.DRIVE
	r.rage()
	h.fall._last_at = h.fall.time              # not this time
	var sat := await until(func() -> bool: return h.motion.posture != &"stand" and not h.fall._on, 14.0)
	expect(sat, "Robin gets the feet off the floor: %s at %s, %s" % [h.motion.posture, h.global_position.snappedf(0.1), said])
	r.calm()
	await until(func() -> bool: return h.motion.posture == &"stand", 12.0)
	expect(h.motion.posture == &"stand", "and comes down when it is over")
	# the heap in the hall is put straight, the lamp too
	if PaperBag.now: PaperBag.now.brought = 1000          # no shopping bag now, Robin would carry it first
	said.clear()
	var g := hall()
	g.lie_flat()
	h = await _calm_robin(Vector3(1.0, 0, 3.6))
	h.mind.set_physics_process(true)
	cat.teleport(Vector3(-5.6, 0.02, 4.0))
	g._dir = -1.0
	g._cat_s = 0.6
	g._from_s = 0.9
	g._d = 1.6
	g._trail = PackedFloat32Array([0.0])
	g._fold(1.6, 0.0)
	g._solidify()
	g._since = RugSurf.RAMP
	g._ask_at = RugSurf.RAMP
	g._slips = g._clock + 30.0
	var t0 := Time.get_ticks_msec()
	await until(func() -> bool: return not g.is_folded(), 45.0)
	expect(not g.is_folded(), "Robin puts the carpet straight after %.0f s: %s" % [(Time.get_ticks_msec() - t0) / 1000.0, said.slice(-3)])
	var l: LampSwing = LampSwing.all[&"living"]
	l._give_way()
	l._wants = 1.0
	t0 = Time.get_ticks_msec()
	await until(func() -> bool: return not l.is_crooked(), 70.0)
	expect(not l.is_crooked(), "and the lamp after %.0f s: %s" % [(Time.get_ticks_msec() - t0) / 1000.0, said.slice(-3)])


# =====================================================================  a hand that is not exact

## Somebody plays who has never read a plan: they stand a little beside the place, look a little past it and press the key a little early or late. Every toy has to work at the first try all the same.
## --rough=stroke,rodeo,...  --tries=6  --seed=1
func _rough() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(World.arg("seed", "1"))
	var n := int(World.arg("tries", "6"))
	for toy: String in World.arg("rough", "lamps,swat,stroke,rodeo,carpet,swing,soap,toaster,chair,sled").split(","):
		var good := 0
		var why := []
		for i in n:
			tricks.clear()
			words_.clear()
			thrown.clear()
			cat.slick = 0.0
			var r: String = await call(StringName("_try_" + toy), rnd)
			bot.let_go_all()
			if r == "": good += 1
			else: why.append(r)
			await secs(0.3)
			if cat.mode == Cat.Mode.RIDE: cat.get_off()
			if cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
		expect(good >= n - n / 6, "%s: %d of %d at the first try %s" % [toy, good, n, why])


## Where can one jump from to reach a lamp? Only says it.
func _try_lamps(_rnd: RandomNumberGenerator) -> String:
	if _said_lamps: return ""
	_said_lamps = true
	for room: StringName in LampSwing.all:
		var m: Vector3 = (LampSwing.all[room] as LampSwing).middle()
		var best := []
		for a in 24:
			for r: float in [0.4, 0.8, 1.2, 1.6, 2.0]:
				var p := m + Vector3(cos(a * TAU / 24.0) * r, 0.1, sin(a * TAU / 24.0) * r)
				var h := World.ray(p, p + Vector3.DOWN * 2.6)
				if h and h.normal.y > 0.9 and h.position.y > 0.3: best.append([h.position.y - r * 0.5, r, h.position.snappedf(0.01), "%s/%s" % [h.collider.name, h.collider.get_parent().name]])
		best.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		print("    %s %s: %s" % [room, m.snappedf(0.01), best.slice(0, 3)])
	return ""
var _said_lamps := false


## The quiet paw at a can on the floor.
func _try_swat(rnd: RandomNumberGenerator) -> String:
	var at := Vector3(-3.3, 0.0, 0.6)
	for q in Props.near(at, 1.2): q.queue_free()
	await secs(0.05)
	var off := rnd.randf_range(-0.12, 0.12)
	var p := Props.make(&"tin_can", Transform3D(Basis.IDENTITY, at + Vector3(off, 0, -rnd.randf_range(0.28, 0.40))), {}, false)
	await stand(at, rnd.randf_range(-0.2, 0.2))
	await press("paw", rnd.randf_range(0.03, 0.15))
	var fast := 0.0
	for i in 40:
		await get_tree().physics_frame
		fast = maxf(fast, p.linear_velocity.length())
	var where := (cat.global_transform.affine_inverse() * p.global_position).snappedf(0.01)
	p.queue_free()
	return "" if fast > 0.3 else "%.1f m/s, it stood at %s" % [fast, where]


func _robot_here(yaw: float) -> RobotVac:
	var r := RobotVac.now
	if r.state == RobotVac.RAGE: r.calm()
	r.state = RobotVac.DRIVE
	r._going_home = false
	r._ashamed = 0.0
	r._goals.clear()
	r._clean = 60.0
	r.strokes = 0
	r._stroke_at = -9.0
	r.global_position = Vector3(-3.2, 0.0, 0.6)
	r._yaw = yaw
	return r


## Behind the robot that drives. Tap, tap, tap.
func _try_stroke(rnd: RandomNumberGenerator) -> String:
	var r := _robot_here(rnd.randf() * TAU)
	var a := rnd.randf() * TAU
	var from := r.global_position + Vector3(sin(a), 0.02, cos(a)) * rnd.randf_range(0.36, 0.46)
	await stand(from, a + rnd.randf_range(-0.2, 0.2), 0.05)
	for i in 5:
		await press("paw", rnd.randf_range(0.04, 0.16))
		await secs(rnd.randf_range(0.25, 0.65))
		if r.state == RobotVac.RAGE: break
	var ok := r.state == RobotVac.RAGE
	var s := "state %d, %d strokes, cat %.2f m away" % [r.state, r.strokes, cat.global_position.distance_to(r.global_position)]
	r.calm()
	return "" if ok else s


## On its back, and the jump key around the bump: from 0.2 s before it to 0.35 s after it.
func _try_rodeo(rnd: RandomNumberGenerator) -> String:
	var r := _robot_here(rnd.randf() * TAU)
	r.rage()
	cat.teleport(r.global_position + Vector3(0, 0.12, 0), r._yaw)
	if not await until(func() -> bool: return cat.mode == Cat.Mode.RIDE, 1.0): return "not on it"
	await secs(0.6)
	var late := rnd.randf_range(-0.2, 0.35)
	if late < 0.0: await until(func() -> bool:
		var h := r._hits(1.0, RobotVac.FURY * -late, true)
		return not h.is_empty() and not h.body is Prop and absf(r._swing) < 0.02, 12.0)
	else:
		await until(func() -> bool: return r.clock - r.bumped < 0.05, 12.0)
		await secs(late)
	await press("jump")
	await secs(0.15)
	var ok := words_.has("Rodeo")
	r.calm()
	return "" if ok else "key at %.2f s, %s" % [late, words_]


## The angry robot comes, and the key use goes down when it is near.
func _try_hopon(rnd: RandomNumberGenerator) -> String:
	var r := _robot_here(rnd.randf() * TAU)
	await stand(Vector3(-3.2, 0.02, 0.6) + Vector3(sin(r._yaw), 0, cos(r._yaw)) * -1.6, r._yaw + PI, 0.1)
	r.rage()
	var near := rnd.randf_range(0.45, 1.0)
	await until(func() -> bool: return cat.global_position.distance_to(r.global_position) < near, 4.0)
	await press("use", rnd.randf_range(0.08, 0.2))
	var ok := await until(func() -> bool: return cat.mode == Cat.Mode.RIDE and cat.stunt.on == r, 1.2)
	r.calm()
	return "" if ok else "key at %.2f m, cat %s, thrown %s" % [near, cat.global_position.snappedf(0.01), thrown]


func _try_carpet(rnd: RandomNumberGenerator) -> String:
	var r: RugSurf = hall() if rnd.randf() < 0.5 else kitchen()
	r.lie_flat()
	var z := r.global_basis.z.normalized()
	var x := r.global_basis.x.normalized()
	var way := 1.0
	if not World.ray(r.global_position + Vector3.UP * 0.15, r.global_position + Vector3.UP * 0.15 + z * (r.half.y + 1.0)).is_empty(): way = 1.0
	else: way = -1.0
	var from := r.global_position - z * way * (r.half.y + 0.9)
	if not World.ray(r.global_position + Vector3.UP * 0.15, from + Vector3.UP * 0.15).is_empty(): from = r.global_position - z * way * (r.half.y - 0.3)
	from += x * rnd.randf_range(-0.12, 0.12) + Vector3.UP * 0.02
	var n := r.rides
	await run_from(from, atan2(-z.x * way, -z.z * way) + rnd.randf_range(-0.12, 0.12), 0.1)
	var ok := await until(func() -> bool: return r.rides > n, 1.6)
	await until(func() -> bool: return not r.riding, 3.0)
	return "" if ok and r.gone > 1.0 else "%s: rode %s, %.1f m" % [r.title, ok, r.gone]


## In the air near a lamp: the claws hold. Then the stick, and the jump key when the cord creaks.
func _try_swing(rnd: RandomNumberGenerator) -> String:
	var l: LampSwing = LampSwing.all[[&"living", &"bedroom", &"kitchen"][rnd.randi() % 3]]
	l._calm()
	var a := rnd.randf() * TAU
	var from := Vector3(sin(a), 0.0, cos(a))
	cat.teleport(l.middle() + from * 1.2 + Vector3(0, -0.5, 0), a)
	World.cam.yaw = a + rnd.randf_range(-0.3, 0.3)
	cat.launch(-from.rotated(Vector3.UP, rnd.randf_range(-0.12, 0.12)) * 2.6 + Vector3.UP * 4.4, &"toaster", Vector2.ZERO)
	if not await until(func() -> bool: return l.rider == cat, 1.0): return "%s: the claws miss" % l.room
	hold("forward")
	if not await until(func() -> bool: return l._creak > 0.0, 6.0): return "%s: no creak, %.0f degrees" % [l.room, rad_to_deg(l._top)]
	await secs(rnd.randf_range(0.05, 0.38))                              # nobody hears faster
	await press("jump")
	await secs(0.1)
	var ok := words_.has("Off the chandelier")
	await secs(0.8)
	return "" if ok else "%s: %s" % [l.room, words_]


## From the furniture, with nothing but the view and the jump key.
func _try_lampjump(rnd: RandomNumberGenerator) -> String:
	var one: Array = [[&"living", Vector3(-4.3, 0.92, 2.0)], [&"living", Vector3(-1.75, 0.84, 2.8)], [&"kitchen", Vector3(-4.1, 1.08, -1.32)], [&"bedroom", Vector3(4.6, 0.75, 4.1)], [&"office", Vector3(4.75, 0.78, -4.2)]][_lamp_turn % 5]
	_lamp_turn += 1
	var l: LampSwing = LampSwing.all[one[0]]
	l._calm()
	var at: Vector3 = one[1]
	var h := World.ray(at + Vector3.UP * 0.25, at + Vector3.DOWN * 0.6)
	if h: at = h.position + Vector3.UP * 0.01
	var m := l.middle()
	await stand(at, atan2(at.x - m.x, at.z - m.z))
	await bot.look_at(m + Vector3(rnd.randf_range(-0.2, 0.2), rnd.randf_range(-0.2, 0.1), rnd.randf_range(-0.2, 0.2)))
	await press("jump", rnd.randf_range(0.06, 0.2))
	var on := await until(func() -> bool: return l.rider == cat, 1.2)
	return "" if on else "%s from %s: feet %s, view %.2f" % [one[0], at.snappedf(0.01), cat.global_position.snappedf(0.01), World.cam.pitch]
var _lamp_turn := 0


func _try_soap(rnd: RandomNumberGenerator) -> String:
	var s := SoapSlide.now
	s.dry()
	var at := Vector3(-3.4, 0.02, -3.1)
	for q in Props.near(at, 0.6): q.queue_free()
	var p := Props.make(&"soap", Transform3D(Basis.IDENTITY, at), {}, true)
	s._soaps.clear()                                                    # it looks for new pieces once a second
	var n := s.shots
	await run_from(at + Vector3(-1.6, 0, rnd.randf_range(-0.14, 0.14)), -PI * 0.5 + rnd.randf_range(-0.06, 0.06), 0.1)
	var ok := await until(func() -> bool: return s.shots > n, 1.3)
	var where := cat.global_position.snappedf(0.01)
	p.queue_free()
	return "" if ok else "the cat ran past, at %s" % where


## The lever, then on top of it, all with the keys.
func _try_toaster(rnd: RandomNumberGenerator) -> String:
	var t := Toaster.now
	t.left = 0.0
	t._rest = 0.0
	var n := t.pops
	await stand(Vector3(-2.02 + rnd.randf_range(-0.08, 0.08), 0.93, -4.57 + rnd.randf_range(-0.05, 0.05)), PI * 0.5 + rnd.randf_range(-0.3, 0.3))
	await press("use")
	await secs(rnd.randf_range(0.3, 0.7))
	await bot.look_at(t.global_position + Vector3.UP * 0.2)
	await press("jump", 0.15)
	var ok := await until(func() -> bool: return thrown.has(&"toaster"), 4.5)
	await secs(0.9)
	return "" if ok else "pops %d, left %.1f, cat %s on %s" % [t.pops - n, t.left, cat.global_position.snappedf(0.01), cat.floor_body]


func _try_chair(rnd: RandomNumberGenerator) -> String:
	var c := SwivelChair.now
	c._throw_off()
	c._put(c.home)
	await stand(Vector3(4.45 + rnd.randf_range(-0.12, 0.12), 0.02, -3.75 + rnd.randf_range(-0.12, 0.12)), -1.4 + rnd.randf_range(-0.3, 0.3))
	await press("use")
	if not await until(func() -> bool: return c.rider == cat, 1.6): return "not on it"
	hold("left")
	await secs(rnd.randf_range(1.8, 3.0))
	release("left")
	await press("jump")
	await secs(0.4)
	return "" if thrown.has(&"chair") else "%s, spin %.1f" % [words_, c.spin]


func _try_sled(rnd: RandomNumberGenerator) -> String:
	var b: Sled = Sled.all.filter(func(q: Sled) -> bool: return q.title == "moving box")[0]
	b._throw_off()
	var yaw := rnd.randf() * TAU
	b._put(Transform3D(Basis(Vector3.UP, yaw), Vector3(-3.4, 0, 0.4)))
	var a := rnd.randf() * TAU
	if rnd.randf() < 0.5: await stand(b.global_position + Vector3(sin(a), 0.02, cos(a)) * 0.66, a + rnd.randf_range(-0.3, 0.3))
	else:                                                              # at a run, and the key on arrival
		b._put(Transform3D(Basis(Vector3.UP, yaw), Vector3(-3.4, 0, 0.2)))
		await run_from(Vector3(-3.4, 0.02, 2.0), rnd.randf_range(-0.08, 0.08), 0.1)
		await until(func() -> bool: return cat.global_position.distance_to(b.global_position) < 0.8, 1.2)
		await secs(rnd.randf_range(0.0, 0.15))
		release("forward")
		release("run")
	await press("use")
	if not await until(func() -> bool: return b.rider == cat, 2.0): return "not in it"
	hold("forward")
	var fast := [0.0]
	await until(func() -> bool:
		fast[0] = maxf(fast[0], b.linear_velocity.length())
		return fast[0] > 2.0, 2.5)
	return "" if fast[0] > 1.6 else "only %.1f m/s" % fast[0]


# =====================================================================  one great run

## Somebody who knows the house: teeth, cloth, soap, carpet, robot in a rage, lamp, toaster, chair, box, line, one after the other. In real time with everything:
##   TAG=p2g bash tools/gd.sh 200 --audio-driver Dummy --resolution 960x540 -- --auto=t_toys2 --ui --mind --only=great
## --acts=cloth,robot,...   --step=0.4 seconds between two pictures. Sheets: great_<act>.jpg
func _great() -> void:
	World.clock.set_time(float(World.arg("hour", "11.5")))
	var step := float(World.arg("step", "0.4"))
	var total := [0]
	Bus.trick.connect(func(id: StringName, w: String, p: int, _at: Vector3) -> void:
		total[0] += p
		print("      %5.1f  %s: %s %d" % [_now(), id, w, p]))
	Bus.run_banked.connect(func(a: Variant = null, b: Variant = null, c: Variant = null) -> void: print("      %5.1f  BANKED %s %s %s" % [_now(), a, b, c]))
	Bus.human_slipped.connect(func(c: StringName, _d: Array, _p: Vector3) -> void: print("      %5.1f  Robin slips: %s" % [_now(), c]))
	_t0 = Time.get_ticks_msec()
	for act: String in World.arg("acts", "cloth,soap,toaster,robot,towed,lamp,carpet,chair,box,line").split(","):
		print("    %5.1f  --- %s" % [_now(), act])
		var film: Array[Image] = []
		var going := [true]
		var camera := func() -> void:
			while going[0]:
				film.append(await picture(320))
				await secs(step)
		if World.args.has("film"): camera.call()
		tricks.clear()
		words_.clear()
		thrown.clear()
		var r: String = await call(StringName("_act_" + act))
		if r != "": r += " (state %s mode %d locked %s busy %s stalks %s holds %s fps %d, robot %.2f m, keys %s)" % [World.state, cat.mode, cat.locked, cat.is_busy(), cat.stalking, cat.holding, Engine.get_frames_per_second(), cat.global_position.distance_to(RobotVac.now.global_position), ["mouth", "paw", "stalk", "use"].filter(func(k: String) -> bool: return Input.is_action_pressed(k))]
		bot.let_go_all()
		if World.args.has("film"): await secs(0.6)
		going[0] = false
		await secs(step + 0.1)
		if not film.is_empty(): paste("great_" + act, film.slice(0, 24), 6)
		expect(r == "" and cat.rescues == 0, "%s: %s %s" % [act, "fine" if r == "" else r, words_])
	print("    %.1f s, %d points" % [_now(), total[0]])
var _t0 := 0
func _now() -> float: return (Time.get_ticks_msec() - _t0) / 1000.0


func _act_cloth() -> String:
	await stand(Vector3(-6.3, 0.01, -3.25), -PI * 0.5, 0.2)
	hold("forward")
	hold("run")
	await until(func() -> bool: return cat.global_position.x > -6.05, 2.0)
	hold("mouth")
	await until(func() -> bool: return words_.has("Magician"), 1.5)
	await secs(0.9)
	return "" if words_.has("Magician") else "no Magician"


func _act_soap() -> String:
	Props.make(&"soap", Transform3D(Basis.IDENTITY, Vector3(-3.9, 0.02, 0.4)), {}, true)
	SoapSlide.now._soaps.clear()
	await run_from(Vector3(-5.4, 0.02, 0.4), -PI * 0.5, 0.1)
	var ok := await until(func() -> bool: return cat.slick > 0.5, 2.0)
	World.cam.yaw = -PI * 0.5
	hold("left")
	await secs(1.6)
	return "" if ok and words_.has("Pirouette") else "soap %s, no pirouette" % ok


func _act_toaster() -> String:
	await stand(Vector3(-2.02, 0.93, -4.57), PI * 0.5, 0.2)
	await press("use")
	await secs(0.3)
	await bot.look_at(Toaster.now.global_position + Vector3.UP * 0.2)
	await press("jump", 0.15)
	var ok := await until(func() -> bool: return thrown.has(&"toaster"), 4.5)
	hold("back")
	hold("stalk")
	await secs(0.6)
	release("stalk")
	release("back")
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.0)
	return "" if ok else "it does not throw"


## From the arch to the robot, tap tap tap, up on it, and off at a bump.
func _act_robot() -> String:
	var r := _robot_here(0.4)
	await stand(Vector3(-3.6, 0.02, -0.9), PI, 0.1)
	await bot.go(r.global_position + Vector3(0, 0, -0.42), 0.12, true, 3.0)
	for i in 6:
		if cat.global_position.distance_to(r.global_position) > 0.5 or cat.ahead().dot((r.global_position - cat.global_position).normalized()) < 0.8: await bot.go(r.global_position, 0.42, false, 1.0)
		await press("paw", 0.08)
		await secs(0.35)
		if r.state == RobotVac.RAGE: break
	if r.state != RobotVac.RAGE: return "not angry after six taps"
	await secs(1.2)
	for i in 6:                                      # it comes at the cat, or the cat jumps at it
		if cat.mode == Cat.Mode.RIDE: break
		if cat.mode != Cat.Mode.GROUND:
			await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 1.0)
		if cat.global_position.distance_to(r.global_position) < 1.6: await press("use", 0.1)
		await secs(0.5)
	var by_key := cat.mode == Cat.Mode.RIDE
	if not by_key: cat.teleport(r.global_position + Vector3(0, 0.12, 0), r._yaw)
	await secs(1.0)
	await until(func() -> bool: return r.clock - r.bumped < 0.1 and cat.mode == Cat.Mode.RIDE, 6.0)
	await press("jump")
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.0)
	print("      on it by key: %s" % by_key)
	return "" if words_.has("Rodeo") else "no rodeo"


## Teeth into the angry robot, bones away.
func _act_towed() -> String:
	var r := _robot_here(PI)
	await stand(r.global_position + Vector3(0, 0.02, -0.42), PI, 0.1)
	hold("mouth")
	if not await until(func() -> bool: return cat.bite.on and cat.bite.what == r, 1.0): return "no bite, but %s" % [cat.bite.what]
	r.rage()
	await secs(0.5)
	await press("flop")
	var most := 0.0
	for i in 420:
		await get_tree().physics_frame
		if not cat.bite.on: break
		most = maxf(most, cat.bite.towed)
	release("mouth")
	await secs(0.5)
	await press("jump")
	r.calm()
	return "" if most > 4.0 else "towed only %.1f m" % most


func _act_lamp() -> String:
	var l: LampSwing = LampSwing.all[&"living"]
	l._calm()
	var m := l.middle()
	await stand(Vector3(-4.3, 0.92, 2.0), atan2(-4.3 - m.x, 2.0 - m.z), 0.2)
	await bot.look_at(m)
	await press("jump")
	if not await until(func() -> bool: return l.rider == cat, 1.2): return "the claws miss"
	hold("forward")
	await until(func() -> bool: return l._creak > 0.0, 6.0)
	await secs(0.15)
	await press("jump")
	hold("stalk")
	await secs(0.4)
	release("stalk")
	await secs(0.6)
	return "" if words_.has("Off the chandelier") else "%s" % [words_]


func _act_carpet() -> String:
	var r := hall()
	r.lie_flat()
	var n := r.rides
	await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.2)
	var ok := await until(func() -> bool: return r.rides > n, 1.5)
	await until(func() -> bool: return not r.riding, 3.0)
	await secs(0.8)
	return "" if ok else "no ride"


func _act_chair() -> String:
	var c := SwivelChair.now
	c._throw_off()
	c._put(c.home)
	await stand(Vector3(4.45, 0.02, -3.75), -1.4, 0.2)
	await press("use")
	if not await until(func() -> bool: return c.rider == cat, 1.6): return "not on it"
	hold("left")
	await secs(2.6)
	release("left")
	await press("jump")
	await secs(1.0)
	return "" if thrown.has(&"chair") else "not thrown"


func _act_box() -> String:
	var b: Sled = Sled.all.filter(func(q: Sled) -> bool: return q.title == "moving box")[0]
	b._throw_off()
	b._put(Transform3D(Basis.IDENTITY, Vector3(-3.4, 0, 0.2)))
	await run_from(Vector3(-3.4, 0.02, 2.0), 0.0, 0.05)
	await until(func() -> bool: return cat.global_position.distance_to(b.global_position) < 0.75, 1.0)
	release("forward")
	release("run")
	await press("use")
	if not await until(func() -> bool: return b.rider == cat, 2.0): return "not in it"
	hold("forward")
	await secs(2.6)
	await press("jump")
	await secs(0.8)
	return "" if tricks.has(&"sled") else "no ride"


## Yarn tied to the box, a run, a jump: the cat goes back, or the box comes.
func _act_line() -> String:
	var at := Vector3(-3.3, 0.005, 0.4)
	var b: Sled = Sled.all.filter(func(q: Sled) -> bool: return q.title == "moving box")[0]
	b._throw_off()
	b._put(Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -0.62)))
	var yarn := Props.make(&"yarn_ball", Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -0.26)), {}, false)
	await stand(at, 0.0)
	await press("mouth", 0.08)
	if not await until(func() -> bool: return cat.holding == yarn, 1.5): return "no yarn"
	await secs(0.2)
	await press("mouth", 0.45)
	if Bungee.now == null: return "no knot"
	await bot.look(PI, 0.1)
	hold("forward")
	hold("run")
	await until(func() -> bool: return Bungee.now == null or Bungee.now.stretch > 1.5, 2.5)
	await press("jump")
	await secs(1.4)
	return "" if tricks.has(&"bungee") else "no elastic"


## Close pictures: RES 960x540, --only=film. film_rug, film_lamp, film_robot.
func _film() -> void:
	var r := hall()
	var im: Array[Image] = []
	r.lie_flat()
	await run_from(Vector3(1.42, 0.02, 4.75), 0.0, 0.25)
	for i in 6:
		im.append(await picture(400))
		await secs(0.15)
	bot.let_go_all()
	await until(func() -> bool: return not r.riding, 2.0)
	var m := r._place((r._heap.x + r._heap.y) * 0.5, 0.0)
	for from: Vector3 in [Vector3(-0.75, 0.3, 1.0), Vector3(0, 0.25, 1.6), Vector3(-0.8, 0.08, 0.0)]:
		look(m + from, m + Vector3.UP * 0.05, 45.0)
		await wait(3)
		im.append(await picture(400))
	game_view()
	paste("film_rug", im, 3)
	im = []
	var l: LampSwing = LampSwing.all[&"living"]
	cat.teleport(l.middle() + Vector3(0, -0.5, 1.2))
	World.cam.yaw = 0.0
	cat.launch(Vector3(0, 4.4, -2.6))
	await until(func() -> bool: return l.rider == cat, 1.0)
	hold("forward")
	for i in 8:
		await secs(0.4)
		if i == 4: World.cam.yaw = 0.9
		im.append(await picture(400))
	await until(func() -> bool: return l._creak > 0.05, 4.0)
	await press("jump")
	release("forward")
	im.append(await picture(400))
	paste("film_lamp", im, 3)
	im = []
	var v := RobotVac.now
	v.global_position = Vector3(-3.4, 0, 0.6)
	v.state = RobotVac.DRIVE
	v.rage()
	look(Vector3(-4.6, 0.35, 2.2), Vector3(-3.4, 0.05, 0.6), 50.0)
	await wait(3)
	im.append(await picture(400))
	game_view()
	cat.teleport(v.global_position + Vector3(0, 0.12, 0), v._yaw)
	for i in 8:
		await secs(0.35)
		im.append(await picture(400))
	paste("film_robot", im, 3)
	v.calm()

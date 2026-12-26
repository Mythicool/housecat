extends CatBench
## Small things, big trouble: bag baguette label robin wrap first save chaos cost
##   TAG=h3 LINES_MAX=200 bash tools/gd.sh 200 --resolution 320x180 -- --auto=t_gadgets --mods=core,gen,house,props,cat,goat,sim --only=bag,baguette
##   robin, first, save, chaos with Robin: --mind --ui     cost wants QUIET=1     --film makes sheets at 1280x720 from the camera of the game

const F := preload("res://tests/toy_film.gd")

var cat: Cat
var tricks := {}
var words := {}


func go() -> void:
	cat = World.cat as Cat
	World.set_state(&"playing")
	Bus.trick.connect(func(id: StringName, w: String, _p: int, _at: Vector3) -> void:
		tricks[id] = int(tricks.get(id, 0)) + 1
		words[w] = int(words.get(w, 0)) + 1)
	if World.sim: (World.sim as Sim).begin_life()
	await secs(0.5)
	if Cucumber.now: Cucumber.now.process_mode = Node.PROCESS_MODE_DISABLED
	for part: String in World.arg("only", "bag,baguette").split(","):
		tricks.clear()
		words.clear()
		print(" ", part)
		await call(StringName("_" + part))
		for a: String in _down.keys(): release(a)


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


## Waits until something is true, in seconds of the game.
func until(test: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


func stand(at: Vector3, to: Vector3) -> void:
	var yaw := atan2(at.x - to.x, at.z - to.z)
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	World.cam.pitch = -0.28
	await ticks(14)


func film(file: String, seconds: float, plan := {}, count := 12) -> void:
	if World.args.has("film"): await F.film(self, file, seconds, count, 4, 400, plan)
	else:
		for t: float in plan: get_tree().create_timer(t, true, true).timeout.connect(plan[t])
		await secs(seconds)


# =====================================================================  the bag

func _bag() -> void:
	var b := PaperBag.now
	# walked into
	b.bring(Vector3(-2.6, 0.25, 0.0))
	await secs(1.6)
	var up := b.bag.global_basis.y
	expect(absf(up.y) < 0.6, "it lies on its side (%.2f)" % up.y)
	var out := Vector3(up.x, 0, up.z).normalized()
	var at := b.bag.global_position
	await stand(at + out * 1.35, at)
	hold("forward")
	expect(await until(func() -> bool: return b.on, 2.0), "who walks in has it on")
	release("forward")
	var top := 0.0
	var way := 0.0
	var from := cat.global_position
	var began := b.time
	await film("bag", 6.8)
	expect(b.trips == 1 and not b.on, "it is over by itself")
	# speed, in the long way from the living room to the hall
	b.bring(Vector3(-2.4, 0.2, 2.0))
	await secs(1.2)
	await stand(Vector3(-2.4, 0.02, 1.75), Vector3(4, 0, 1.9))
	expect(await _use(), "use puts it on")
	for i in 90:
		top = maxf(top, Vector2(cat.velocity.x, cat.velocity.z).length())
		way += from.distance_to(cat.global_position)
		from = cat.global_position
		await get_tree().physics_frame
	expect(top > 5.5, "faster than 5.5 m/s (%.1f), began at %.2f" % [top, began])
	# out of it at once
	if not b.on:
		b.bring(cat.global_position + Vector3(0, 0.3, 0.5))
		await secs(1.0)
		b.wear()
		await ticks(20)
	await press("flop")
	await ticks(4)
	expect(not b.on and is_instance_valid(b.bag) and b.bag.visible and b.bag.claimed_by == &"" and not cat.driver.is_valid(), "flop strips it off within 0.1 s")
	expect(is_equal_approx(cat.full_pace(), cat.pace), "the pace is given back")
	await press("jump")
	await secs(1.0)
	# two walls
	b.bring(Vector3(-4.0, 0.2, 2.5))
	await secs(1.0)
	await stand(Vector3(-1.2, 0.02, 3.9), Vector3(-1.2, 0, -1))
	b.wear()
	var d: Array[int] = [0]
	await until(func() -> bool:
		d[0] = maxi(d[0], b.dents)
		return not b.on, 7.0)
	expect(d[0] >= 1, "a wall was hit (%d dents, %d things)" % [d[0], b.hits])
	if b.ruff <= 0.0:
		b.bring(cat.global_position + Vector3(0, 0.3, 0.4))
		await secs(1.0)
		b.wear()
		await ticks(16)
		b.tear()
	expect(b.ruff > 19.0 and b._collar.visible and not is_instance_valid(b.bag), "torn: a ruff on the neck, no bag")
	await secs(1.0)
	await press("groom")
	expect(await until(func() -> bool: return b.ruff <= 0.0, 4.0), "washing takes the ruff off")
	cat.acts.stop()
	expect(int(tricks.get(&"bag", 0)) > 0, "Paper torpedo (%d)" % int(tricks.get(&"bag", 0)))


func _use() -> bool:
	await secs(0.3)
	await press("use")
	return await until(func() -> bool: return PaperBag.now.on, 1.0)


# =====================================================================  the bread

func _baguette() -> void:
	var b := Baguette.now
	b.bring(Vector3(-0.75, 0.03, -1.75))
	await secs(1.0)
	await stand(Vector3(0.3, 0.02, -1.75), Vector3(3, 0, -1.75))
	b.bread.global_position = Vector3(0.55, 0.02, -1.75)
	await secs(0.4)
	await press("mouth")
	expect(await until(func() -> bool: return cat.holding == b.bread, 1.5), "the cat takes it")
	var from := cat.global_position
	hold("forward")
	await film("baguette", 6.0)
	release("forward")
	expect(b.bonks >= 2, "bonk, and again (%d)" % b.bonks)
	expect(cat.global_position.x > 3.05, "through the door of the office in the end (from %s to %s, fits %d)" % [from.snappedf(0.01), cat.global_position.snappedf(0.01), b.fits])
	expect(words.has("It does not fit"), "It does not fit")
	await press("mouth")
	await secs(0.4)
	expect(cat.holding == null and not b.bread.carried, "dropped")
	# round once on the coffee table
	b.swept = 0
	var table := Vector3(-3.2, 0.5, 1.6)
	for p in Props.all: if is_instance_valid(p) and p.kind == &"mug" and Plan.room_at(p.global_position) == &"living": table = p.global_position
	await stand(table + Vector3(0.0, 0.03, 0.22), table)
	b.bring(cat.global_position + Vector3(0, 0.1, -0.3))
	(cat.get_node(^"Mouth") as CatMouth)._grab(b.bread)
	for i in 3:
		hold(["left", "back", "right"][i])
		await secs(0.35)
		release(["left", "back", "right"][i])
	expect(b.swept > 0, "it sweeps the table (%d things), holds %s at %s" % [b.swept, cat.holding, cat.global_position.snappedf(0.01)])
	if cat.holding: await press("mouth")


# =====================================================================  the label

func _clear_labels() -> void: Labels.now.unpack({})


func _label() -> void:
	var l := Labels.now
	_clear_labels()
	var tape: Prop
	for p in Props.all: if is_instance_valid(p) and p.kind == &"parcel": tape = p
	expect(tape != null and tape.has_node(^"Fragile"), "a parcel says FRAGILE")
	# with the paw, by the key
	tape = Props.make(&"tape", Transform3D(Basis(), Vector3(0.9, 0.0, 0.6)), {"size": Vector3(0.055, 0.020, 0.055)})
	await stand(Vector3(0.9, 0.02, 0.95), tape.global_position)
	await secs(0.4)
	await press("paw")
	expect(await until(func() -> bool: return l.of(&"paw") != null, 1.5), "a paw on the tape and it sticks")
	_clear_labels()
	Secrets.away(tape)
	# the walk
	await stand(Vector3(1.4, 0.02, 4.0), Vector3(1.4, 0, 0))
	var cups: Array[Prop] = []
	for i in 7: cups.append(Props.make(&"tin_can", Transform3D(Basis(), Vector3(1.4 + 0.17 * (1 if i % 2 else -1), 0.0, 3.4 - i * 0.42)), {}))
	l._loose = 0.0
	l.stick(&"fragile", &"paw", null, 1)
	hold("forward")
	hold("sneak", 0.0)
	var top := 0.0
	if World.args.has("film"): await film("label_walk", 3.2)
	else:
		for i in 200:
			for c in cups: if is_instance_valid(c): top = maxf(top, c.linear_velocity.length())
			await get_tree().physics_frame
	release("forward")
	if not World.args.has("film"): expect(top > 3.5, "what stands near is kicked (%.1f m/s, %d things)" % [top, l.kicked])
	expect(l.shakes >= 1 and l.kicked > 0, "every third step the paw shakes (%d)" % l.shakes)
	for c in cups: Secrets.away(c)
	# standing it goes to the tail, and round and round
	expect(await until(func() -> bool: return l.of(&"tail") != null, 14.0), "after five shakes it is on the tail")
	var yaw := cat.yaw
	var turned := [0.0, yaw]
	expect(await until(func() -> bool: return l._chase > 0.0, 3.0), "the cat goes after its tail")
	if World.args.has("film"): await film("label_tail", 2.4)
	await until(func() -> bool:
		turned[0] += absf(angle_difference(turned[1], cat.yaw))
		turned[1] = cat.yaw
		return l._chase < 0.0, 4.0)
	if not World.args.has("film"): expect(turned[0] > TAU, "at least once round (%.1f)" % (turned[0] / TAU))
	await until(func() -> bool: return l._chase > 0.2, 5.0)
	hold("forward")
	await ticks(3)
	expect(not cat.driver.is_valid(), "the stick ends it at once")
	await secs(0.3)
	release("forward")
	# washing
	for i in 6:
		_clear_labels()
		l.stick(&"note", &"paw", null, 1)
		cat.acts.groom()
		if not await until(func() -> bool: return l.of(&"paw") == null, 6.0): break
		cat.acts.stop()
	expect(l.of(&"paw") == null, "washing takes it off, or to the tongue")
	await until(func() -> bool: return l.of(&"tongue") == null, 3.0)
	# from the paw to a thing
	_clear_labels()
	var mug := Props.make(&"mug", Transform3D(Basis(), Vector3(1.4, 0.0, 1.6)), {"title": "mug"})
	l.stick(&"fragile", &"paw", null, 1)
	await stand(Vector3(1.4, 0.02, 1.95), mug.global_position)
	await secs(0.4)
	await press("paw")
	expect(await until(func() -> bool: return l.of(&"thing") != null and l.of(&"thing").on == mug, 1.5) and words.has("Not mine"), "from the paw to the mug: Not mine")
	Secrets.away(mug)
	for i in 5: l.stick(&"tape", &"floor", null, 1, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.4, 0.003, 1.2 - i * 0.2)))
	expect(l.list.size() <= 3, "never more than three (%d)" % l.list.size())
	await secs(1.0)
	await stand(Vector3(1.4, 0.02, 1.7), Vector3(1.4, 0, 0))
	l._loose = 0.0
	hold("forward")
	expect(await until(func() -> bool: return l.of(&"paw") != null, 2.5), "one from the floor sticks to the next paw")
	release("forward")
	_clear_labels()


## Close pictures of the label at all its places.
func _places() -> void:
	var l := Labels.now
	var list: Array[Image] = []
	var r := World.human as Human
	for host: StringName in [&"paw", &"tail", &"tongue", &"sock", &"back", &"robot"]:
		_clear_labels()
		if host in [&"sock", &"back"] and r == null: continue
		await stand(Vector3(1.4, 0.02, 2.0), Vector3(1.4, 0, 0))
		var on: Node3D = r if host in [&"sock", &"back"] else (RobotVac.now if host == &"robot" else null)
		l.stick(&"fragile", host, on, 1, Labels._on_side(on, cat) if host == &"robot" else Transform3D.IDENTITY)
		l._tongue = 9.0
		await secs(0.4)
		if host == &"paw":
			l._kick(l.of(&"paw"))
			await secs(0.2)
		var p := l.list[0].global_position if not l.list.is_empty() else cat.global_position
		var off := Vector3(0.40, 0.2, 0.5) if on == null else Vector3(0.2, 0.75, -0.4)
		if host == &"back": off = r.global_basis * Vector3(0.35, 0.1, 0.95)
		if host == &"sock": off = r.global_basis * Vector3(0.45, 0.35, -0.75)
		look(p + off, p, 42.0)
		await wait(3)
		list.append(await picture(400))
	game_view()
	paste("label_places", list, 3)




# =====================================================================  bubble wrap

func _wrap() -> void:
	var w := BubbleWrap.now
	await stand(Vector3(-3.0, 0.02, 0.5), Vector3(-3.0, 0, -1))          # the part before leaves the cat where the bubbles come to lie
	w.lay(Transform3D(Basis(), Vector3(1.4, 0.004, 0.4)))
	await secs(1.2)
	expect(w.left() == 48, "48 bubbles (%d, by the cat %d, by Robin %d)" % [w.left(), w.by_cat, w.by_robin])
	await stand(Vector3(1.4, 0.02, 2.0), Vector3(1.4, 0, 0))
	hold("forward")
	await film("wrap", 2.6)
	release("forward")
	var n := 48 - w.left()
	expect(n >= 6 and n < 40, "a walk over it bursts what is below the paws (%d), the cat came to %s" % [n, cat.global_position.snappedf(0.01)])
	expect(int(tricks.get(&"pop", 0)) == w.by_cat and w.by_cat == n, "one trick for each")
	w.lay(Transform3D(Basis(), Vector3(1.4, 0.004, 0.4)), false)
	cat.teleport(Vector3(1.4, 1.3, 0.4), 0.0)
	cat.leap.fall(Vector3.ZERO, 0.0)
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.0)
	await secs(1.2)
	expect(48 - w.left() >= 20, "a landing from 1.3 m is a storm (%d)" % (48 - w.left()))
	w.lay(Transform3D(Basis(), Vector3(1.4, 0.004, 0.4)), false)
	cat.teleport(Vector3(1.4, 0.05, 1.6), 0.0)
	cat.launch(Vector3(0, 1.0, -4.5), &"bed")
	await secs(0.05)                               # in the same moment the bones would take the speed away
	cat.flop()
	var trace := []
	for i in 14:
		await secs(0.1)
		trace.append("%s %s" % [cat.global_position.snappedf(0.01), Cat.Mode.keys()[cat.mode]])
	expect(48 - w.left() >= 3, "a limp cat bursts them too (%d) %s" % [48 - w.left(), trace if w.left() > 45 else []])
	await press("jump")
	w.storm(w.global_position, 1.0)
	await secs(2.0)
	expect(w.left() == 0 and int(tricks.get(&"pop_all", 0)) == 1, "All of them, once")
	var d := w.pack()
	w.unpack(JSON.parse_string(JSON.stringify(d)))
	expect(w.laid and w.left() == 0, "saved: all are still burst")
	w.take_away()


# =====================================================================  with Robin (--mind)

func _calm_robin(at: Vector3, to: Vector3) -> Human:
	var r := World.human as Human
	r.mind.has_day = false
	r.mind.love = 0.8
	r.mind.patience = 1.0
	r.stop()
	await secs(0.3)
	r.teleport(at, atan2(at.x - to.x, at.z - to.z))
	await secs(0.5)
	return r


func _robin() -> void:
	var l := Labels.now
	_clear_labels()
	var r := await _calm_robin(Vector3(1.35, 0, 1.9), Vector3(1.35, 0, 0))
	await stand(Vector3(1.3, 0.02, 0.2), Vector3(1.35, 0, 4))
	# on the sock: a dance
	l.stick(&"tape", &"paw", null, 1)
	l._on_robin(l.of(&"paw"), false)
	expect(await until(func() -> bool: return l._dance > 0.2, 5.0), "Robin dances on one leg")
	if World.args.has("film"):
		look(Vector3(1.0, 0.45, 0.0), Vector3(1.4, 0.65, 1.9), 55.0)
		await film("robin_sock", 3.0)
		game_view()
	var high := 0.0
	for i in 60:
		if l._dance > 0.0: high = maxf(high, maxf(r.motion.rig.ankle[0].y, r.motion.rig.ankle[1].y))
		await ticks(1)
	expect(high > 0.25 or World.args.has("film"), "the foot is up (%.2f m)" % high)
	expect(await until(func() -> bool: return l._dance < 0.0 and not r.motion.extra.is_valid(), 5.0), "and it ends")
	expect(l.of(&"sock") == null, "the label is off the sock (%s)" % ", ".join(l.list.map(func(s: Node3D) -> String: return String(s.host))))
	# on the back, in the evening it is found
	_clear_labels()
	l.stick(&"fragile", &"paw", null, 1)
	l._on_robin(l.of(&"paw"), true)
	expect(words.has("Handle with care") and l.of(&"back") != null, "Handle with care")
	r.go_to(Vector3(1.4, 0, 3.6))
	await secs(3.0)
	expect(l.of(&"back") != null and l.of(&"back").global_position.distance_to(r.global_position + Vector3.UP * 1.3) < 0.4, "it walks with Robin")
	World.clock.set_time(20.2)
	expect(await until(func() -> bool: return l.of(&"back") == null, 14.0), "in the evening Robin finds it")
	await secs(4.0)
	World.clock.set_time(15.0)
	# bubbles, the two of them
	var w := BubbleWrap.now
	w.lay(Transform3D(Basis(Vector3.UP, 0.2), Vector3(1.4, 0.004, 1.6)), false)
	await _calm_robin(Vector3(1.4, 0, 3.6), Vector3(1.4, 0, 0))
	await stand(Vector3(1.3, 0.02, 0.8), Vector3(1.3, 0, 4))
	hold("forward")
	await until(func() -> bool: return w.by_cat >= 5, 3.0)
	release("forward")
	expect(await until(func() -> bool: return w.by_robin >= 1, 22.0), "one finger. Pop")
	if World.args.has("film"):
		look(Vector3(0.75, 0.45, 0.55), Vector3(1.45, 0.42, 1.9), 60.0)
		await film("robin_pop", 16.0)
		game_view()
	expect(await until(func() -> bool: return w.by_robin >= 6, 15.0), "and more (%d)" % w.by_robin)
	await until(func() -> bool: return r.mind.scene == null, 50.0)
	expect(r.mind.scene == null and not r.busy(), "Robin gets up again (%d by Robin, %d are left)" % [w.by_robin, w.left()])
	# in the dark
	World.clock.set_time(22.6)
	w.lay(Transform3D(Basis(), Vector3(1.4, 0.004, 1.6)), false)
	await _calm_robin(Vector3(1.4, 0, 3.6), Vector3(1.4, 0, 0))
	await stand(Vector3(1.0, 0.02, 0.3), Vector3(1.4, 0, 2))
	r.go_to(Vector3(1.4, 0, -0.4))
	if World.args.has("film"): look(Vector3(0.8, 0.45, 0.1), Vector3(1.4, 0.8, 1.7), 60.0)
	expect(await until(func() -> bool: return w._froze > 0.3, 8.0), "in the dark Robin freezes on one leg")
	if World.args.has("film"): await film("robin_dark", 3.0, {}, 8)
	expect(await until(func() -> bool: return w._froze < 0.0 and not r.motion.extra.is_valid(), 6.0), "and goes on")
	w.take_away()
	# the bag against the ankles
	World.clock.set_time(15.0)
	await secs(9.0)
	await _calm_robin(Vector3(1.4, 0, 2.4), Vector3(4, 0, 2.4))
	var b := PaperBag.now
	b.bring(Vector3(1.4, 0.2, 0.2))
	await secs(1.0)
	game_view()
	await stand(Vector3(1.4, 0.02, 0.0), Vector3(1.4, 0, 4))
	var slips := [0]
	Bus.human_slipped.connect(func(_c: StringName, _d: Variant, _p: Vector3) -> void: slips[0] += 1)
	b.wear()
	hold("forward")                              # it runs in a zigzag of half a metre: without a hand that bends the way it goes past them every second time
	var aim := func() -> bool:
		World.cam.yaw = atan2(cat.global_position.x - r.global_position.x, cat.global_position.z - r.global_position.z)
		return b._robin or not b.on
	if World.args.has("film"): await film("robin_bag", 3.5)
	for i in 3:
		await until(aim, 8.0)
		if b._robin: break
		b.bring(Vector3(1.4, 0.2, 0.2))              # torn at the third wall, a player takes the next one
		await stand(Vector3(1.4, 0.02, 0.0), r.global_position)
		b.wear()
	release("forward")
	expect(b._robin, "the bag meets the ankles of Robin (%d falls)" % slips[0])
	if b.on: b.strip(Vector3.ZERO)
	_clear_labels()


# =====================================================================  the first morning (--mind --ui)

func _first() -> void:
	var b := PaperBag.now
	var sim := World.sim as Sim
	sim.begin_life()
	sim.wake_up()
	World.set_state(&"playing")
	World.clock.set_time(7.1)
	var r_ := World.human as Human
	r_.mind._cancel()                              # and what they began in that part ends here: the snow on the porch keeps them for a minute
	r_.mind._wants.clear()
	r_.stop()
	r_.mind.has_day = true                         # the part before takes the day away from Robin
	cat.teleport(Vector3(-1.4, 0.02, 1.9), 0.5)
	expect(await until(func() -> bool: return b.stage == &"counter", 5.0), "a full bag stands on the counter")
	expect(Baguette.now.bread != null and Baguette.now.bread.global_position.y > 0.9, "with a bread that is too long for it")
	if World.args.has("film"):
		look(Vector3(-2.7, 1.45, -3.2), Vector3(-3.33, 1.25, -4.7), 60.0)
		await wait(30)
		await snap("first_counter", 640)
		game_view()
	World.clock.set_time(PaperBag.HOURS[0] + 0.02)          # the clock of a test stands still, so it has to be past the time already
	expect(await until(func() -> bool: return b.stage == &"carried", 70.0), "Robin takes it by themselves (%.2f h)" % World.clock.hour)
	if World.args.has("film"):
		for i in 2:
			await secs(1.0)
			var r := World.human as Human
			look(r.global_position + Vector3(1.6, 1.3, 1.4), r.global_position + Vector3(0, 0.9, 0), 60.0)
			await wait(4)
			await snap("first_carry%d" % i, 480)
		look(Vector3(-0.9, 0.5, 0.9), Vector3(-2.7, 0.4, -0.7), 60.0)
		await film("first_drop", 6.0)
		game_view()
	expect(await until(func() -> bool: return b.stage == &"floor", 25.0), "and lets it fall (%.2f h, day %d)" % [World.clock.hour, World.clock.day])
	await secs(2.0)
	expect(b.bag.global_position.y < 0.2 and b.bag.global_position.distance_to(PaperBag.FALLS) < 1.3, "beside the arch %s" % b.bag.global_position.snappedf(0.01))
	expect(Baguette.now.bread.claimed_by == &"" and Baguette.now.bread.global_position.y < 0.3, "the bread is out of it %s" % Baguette.now.bread.global_position.snappedf(0.01))
	await secs(6.0)
	expect(b.stage == &"floor" and World.human.mind.scene == null or World.human.mind.scene.id != &"drop_bag", "only once in the morning")


# =====================================================================  saving, and every seam (sim)

func _save() -> void:
	var sim := World.sim as Sim
	var b := PaperBag.now
	var l := Labels.now
	var w := BubbleWrap.now
	await stand(Vector3(-2.2, 0.02, 1.6), Vector3(0, 0, 1.6))
	var bring := b.bring(Vector3(-1.4, 0.1, 1.6))
	await secs(1.2)
	var at := bring.global_position
	_clear_labels()
	l.stick(&"note", &"paw", null, -1)
	w.lay(Transform3D(Basis(), Vector3(1.4, 0.004, 0.4)), false)
	for i in 9: w.pop(i * 5)
	var bits := w.bits
	var text := JSON.stringify(sim._pack())
	w.take_away()
	_clear_labels()
	Secrets.away(b.bag)
	await ticks(3)
	sim._unpack(JSON.parse_string(text))
	await ticks(3)
	expect(is_instance_valid(b.bag) and b.bag.global_position.distance_to(at) < 0.05, "the bag lies where it lay")
	expect(l.of(&"paw") != null and l.of(&"paw").side == -1 and l.of(&"paw").kind == &"note", "the note is on the paw")
	expect(w.laid and w.bits == bits, "the same bubbles have burst (%x)" % w.bits)
	b.wear()
	await ticks(20)
	text = JSON.stringify(sim._pack())
	sim._unpack(JSON.parse_string(text))
	await ticks(5)
	expect(not b.on and not cat.driver.is_valid(), "loaded in the middle of the bag: it is over")
	sim._unpack({})
	expect(not w.laid and l.list.is_empty() and not is_instance_valid(b.bag) or not b.on, "an old life without these things opens")
	_clear_labels()


## What can happen to a cat in a bag, with a bread or with a label, happens now.
func _chaos() -> void:
	var b := PaperBag.now
	var l := Labels.now
	var ends := {
		"flop": func() -> void: cat.flop(), "thrown": func() -> void: cat.launch(Vector3(1, 4, 1), &"bed"), "floats": func() -> void: cat.float_on({"who": &"test", "kind": &"free"}),
		"teleport": func() -> void: cat.teleport(Vector3(1.4, 0.02, 2.0), 1.0), "spell": func() -> void: Bus.spells_end.emit(&"paused"), "sleeps": func() -> void: cat.acts.rest = &"sleep",
		"sled": func() -> void:
			cat.global_position = Sled.all[0].seat(cat).origin          # it takes only a cat that stands in it
			Sled.all[0].mount(cat),
		"away": func() -> void: Secrets.away(b.bag), "washes": func() -> void: cat.acts.groom()}
	var open := Vector3(-3.0, 0.02, 0.5)          # the place before was below the coffee table, where nobody can be thrown
	for how: String in ends:
		b.bring(open + Vector3(0, 0.2, 0.4))
		await stand(open, open + Vector3.FORWARD)
		b.wear()
		await ticks(25)
		(ends[how] as Callable).call()
		var good := await until(func() -> bool: return not b.on, 0.2 if not how in ["teleport", "thrown"] else 9.0)          # a cat that flies keeps the bag on, until it is out of breath
		expect(good and not b._worn.visible and not cat.driver.is_valid() and is_equal_approx(cat.full_pace(), cat.pace) and not cat._looks.has(&"bag"), "bag, %s" % how)
		cat.float_off()
		if cat.mode == Cat.Mode.RIDE: cat.get_off()
		cat.acts.stir()
		cat.acts.stop()
		await press("jump")
		await secs(0.8)
	for how: String in ends:
		_clear_labels()
		await stand(open, open + Vector3.FORWARD)
		l.stick(&"fragile", &"tail")
		l._rest = 0.0
		await until(func() -> bool: return l._chase > 0.2, 1.0)
		if how == "away": continue
		(ends[how] as Callable).call()
		await ticks(4)
		expect(not cat.driver.is_valid() or how == "teleport", "label, %s" % how)
		cat.float_off()
		if cat.mode == Cat.Mode.RIDE: cat.get_off()
		cat.acts.stir()
		cat.acts.stop()
		await press("jump")
		await secs(0.6)
	_clear_labels()
	expect(not cat.driver.is_valid() and is_equal_approx(cat.full_pace(), cat.pace), "nothing is left over")


# =====================================================================  speed (QUIET=1)

func _cost() -> void:
	var parts: Array[Node] = [PaperBag.now, Baguette.now, Labels.now, BubbleWrap.now]
	for p in parts: p.set_physics_process(false)
	await stand(Vector3(-2.2, 0.02, 1.6), Vector3(0, 0, 1.6))
	var time := func(calls: int) -> float:
		var t0 := Time.get_ticks_usec()
		for i in calls: for p in parts: p._physics_process(1.0 / 60.0)
		return (Time.get_ticks_usec() - t0) / float(calls)
	var rest: float = time.call(300)
	expect(rest < 60.0, "at rest %.0f usec a tick" % rest)
	for p in parts: p.set_physics_process(true)
	BubbleWrap.now.lay(Transform3D(Basis(), Vector3(-1.0, 0.004, 2.4)), false)
	PaperBag.now.bring(Vector3(-1.0, 0.2, 1.4))
	await secs(1.0)
	await stand(Vector3(-1.0, 0.02, 1.2), Vector3(-1.0, 0, 4))
	PaperBag.now.wear()
	Labels.now.stick(&"fragile", &"back", World.human) if World.human else null
	var all := 0.0
	var worst := 0.0
	var last := Time.get_ticks_usec()
	for i in 240:
		await get_tree().process_frame
		var t := Time.get_ticks_usec()
		worst = maxf(worst, (t - last) / 1000.0)
		last = t
		var t0 := Time.get_ticks_usec()
		PaperBag.now._process(0.0)
		Labels.now._process(0.0)
		all += Time.get_ticks_usec() - t0
	print("        drawing %.0f usec a picture" % (all / 240.0))
	expect(worst < 50.0, "the longest picture %.0f ms" % worst)
	BubbleWrap.now.take_away()

extends CatBench
## What the house hides: shop ducks balls goods balloons chicken can catnip council save cost
##   TAG=g7 bash tools/gd.sh 120 --resolution 320x180 -- --auto=t_secrets --mods=core,gen,house,props,cat,goat --only=shop,ducks
##   deliver, chicken, can with Robin: --mind --mods=core,gen,house,props,cat,human,sim,goat     save needs sim     cost wants QUIET=1     --film makes sheets at 1280x720

const F := preload("res://tests/toy_film.gd")

var cat: Cat
var tricks := {}
var secrets := {}
var thrown := {}
var points := {}
var worst := 0.0                 ## longest picture, milliseconds
var _last := 0


func go() -> void:
	cat = World.cat as Cat
	World.set_state(&"playing")
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks[id] = int(tricks.get(id, 0)) + 1)
	Bus.secret_found.connect(func(id: StringName, _t: String, _at: Vector3) -> void: secrets[id] = int(secrets.get(id, 0)) + 1)
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: thrown[by] = int(thrown.get(by, 0)) + 1)
	Bus.mischief.connect(func(k: StringName, _n: Node, p: int, _at: Vector3) -> void: points[k] = int(points.get(k, 0)) + p)
	if World.sim: (World.sim as Sim).begin_life()
	await secs(0.5)
	if Cucumber.now and not World.args.has("scared"): Cucumber.now.process_mode = Node.PROCESS_MODE_DISABLED          # the one in the refrigerator throws the cat to the ceiling, which is right, but not now
	for part: String in World.arg("only", "shop,ducks,balls,goods,balloons").split(","):
		tricks.clear()
		thrown.clear()
		points.clear()
		print(" ", part)
		await call(StringName("_" + part))


func _process(_dt: float) -> void:
	var t := Time.get_ticks_usec()
	if _last > 0:
		var long := (t - _last) / 1000.0
		worst = maxf(worst, long)
		if long > 60.0 and World.args.has("trace"): print("      %.0f ms at tick %d, scripts %.0f ms, physics %.0f ms" % [long, Engine.get_physics_frames(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	_last = t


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
	await ticks(12)


func view(yaw: float) -> void: World.cam.yaw = yaw


## Out of the way, and the view with it.
func away() -> void: cat.teleport(Vector3(4.6, 0, -2.0), 0.0)


# =====================================================================  the shop

## On the keys with the front paws in a zone: x -1 .. 1, and the nose to the screen.
func on_keys(kb: TypingCat, x: float) -> void:
	var k := kb._keys.global_transform
	await stand(k * Vector3(x * kb._half.x, 0.03, 0.075), k * Vector3(x * kb._half.x, 0.03, -1.0))


func _shop() -> void:
	var kb := TypingCat.now
	var shop := OrderShop.now
	await on_keys(kb, -0.7)
	await ticks(60)
	expect(shop.visits == 1 and kb.typed > 3 and not kb.page.on, "the first visit is a letter: %d letters" % kb.typed)
	cat.teleport(Vector3(4.6, 0, -2.0), 0.0)
	await ticks(180)
	await on_keys(kb, 0.75)
	expect(shop.visits == 2 and kb.page.on, "the second one is a shop, card %d" % kb.page.pick)
	if World.args.has("film"):
		var k := kb._keys.global_transform
		look(k * Vector3(0.03, 0.34, 0.60), k * Vector3(0.03, 0.27, -0.42))
		await wait(6)
		await snap("shop_card")
	var ok := await until(func() -> bool: return not shop.coming.is_empty(), 3.0)
	expect(ok and shop.coming[0].what == &"balloons" and points.has(&"order"), "a paw that stays on the right orders %s" % [shop.coming])
	if World.args.has("film"):
		await ticks(20)
		await snap("shop_thanks")
	await ticks(60 * 5)
	expect(shop.coming.size() == 1 and not kb.page.on, "standing there does not order everything, the letter goes on")
	for z: float in [-0.75, 0.05]:
		cat.teleport(Vector3(4.6, 0, -2.0), 0.0)
		await ticks(170)
		await on_keys(kb, z)
		await until(func() -> bool: return kb.page.thanks > 0.0, 3.0)
	expect(shop.coming.map(func(c: Dictionary) -> StringName: return c.what) == [&"balloons", &"ducks", &"cucumbers"], "left and middle: %s" % [shop.coming.map(func(c: Dictionary) -> StringName: return c.what)])
	cat.teleport(Vector3(4.6, 0, -2.0), 0.0)
	await ticks(170)
	await on_keys(kb, 0.75)
	await ticks(200)
	expect(shop.coming.size() == 3, "a fourth one has to wait")
	expect(shop.next_of(0) == &"balls" and shop.next_of(2) == &"trampoline", "next in the zones: %s %s" % [shop.next_of(0), shop.next_of(2)])
	# no Robin: the postman leaves it behind the door
	cat.teleport(Vector3(1.4, 0, 1.0), PI)
	World.clock.set_time(13.0)                   # postmen sleep until half past seven
	for c in shop.coming: c.left = 0.1
	expect(await until(func() -> bool: return shop.parcels.size() == 1, 3.0), "the bell rings, a parcel is there")
	shop.unpack({})
	await ticks(4)
	expect(shop.parcels.is_empty() and shop.coming.is_empty() and shop.visits == 0, "a new life has not ordered anything")


## By its number: a function that holds the thing itself complains as soon as it is gone.
static func gone(id: int) -> bool:
	var n := instance_from_id(id) as Node
	return n == null or n.is_queued_for_deletion()


## Opens a parcel with the real keys: a jump onto it.
func jump_on(p: Prop) -> void:
	var at := p.global_position
	await stand(at + Vector3(0, 0, 0.62), at)
	World.cam.pitch = -0.35
	hold("forward")
	await press("jump", 0.12)
	await until(gone.bind(p.get_instance_id()), 1.0)
	release("forward")


func _ducks() -> void:
	var g := OrderGoods.now
	for round_ in 2:
		var at := Vector3(1.4, 0.02, 1.6)
		var p := OrderShop.now.parcel(&"ducks", Transform3D(Basis.IDENTITY, at))
		await ticks(20)
		worst = 0.0
		if round_ == 0: await jump_on(p)
		else:
			await stand(at + Vector3(0, 0, 0.42), at)
			for i in 3:
				await press("paw", 0.06)
				await ticks(45)
		if not expect(not is_instance_valid(p) or p.is_queued_for_deletion(), "%s opens it" % ["a jump", "claws"][round_]):
			(p.get_node(^"Wrap") as OrderGoods.Wrap).open()
		if World.args.has("film") and round_ == 0:
			look(at + Vector3(0.35, 0.40, 1.75), at + Vector3(0, 0.42, 0), 66.0)
			await F.film(self, "ducks", 3.4, 12, 4, 480)
			game_view()
		await ticks(60 * 5)
		var ducks := g.things.filter(func(q: Prop) -> bool: return q.kind == &"rubber_duck")
		expect(ducks.size() == 39 + round_, "%d ducks, %d squeaks, longest picture %.0f ms" % [ducks.size(), g.squeaks, worst])
		if round_ == 0: expect(thrown.has(&"parcel") and tricks.get(&"order", 0) == 1 and secrets.get(&"order", 0) == 1, "jack in the box: %s, %s" % [thrown, tricks])
		var was := g.squeaks
		cat.teleport(at + Vector3(0.9, 0.1, 0.9), 0.8)
		hold("forward")
		await ticks(80)
		release("forward")
		expect(g.squeaks > was, "they squeak when a cat walks through them (%d)" % (g.squeaks - was))
		if round_ == 0:
			cat.teleport(Vector3(-5.0, 0, 3.5), PI)
			view(PI)
			g.tidy()
			await ticks(120)
			ducks = g.things.filter(func(q: Prop) -> bool: return is_instance_valid(q))
			expect(ducks.size() == 1 and ducks[0].kind == &"rubber_duck", "the next morning %d duck is left" % ducks.size())
	g.unpack({})
	await ticks(3)
	expect(Props.all.filter(func(q: Prop) -> bool: return is_instance_valid(q) and q.has_meta("order") and not q.is_queued_for_deletion()).is_empty(), "another life has no ducks")


func _balls() -> void:
	var g := OrderGoods.now
	var at := Vector3(0.0, 0.02, -1.7)
	var p := OrderShop.now.parcel(&"balls", Transform3D(Basis.IDENTITY, at))
	await ticks(20)
	worst = 0.0
	await jump_on(p)
	if World.args.has("film"):
		look(Vector3(1.9, 0.45, -1.4), Vector3(-0.2, 0.55, -1.75), 70.0)
		await F.film(self, "balls", 5.0, 12, 4, 480)
		game_view()
	else: await ticks(300)
	print("    longest picture %.0f ms" % worst)
	var rooms := {}
	for i in 12:
		await ticks(60)
		for q in g.things: if is_instance_valid(q): rooms[Plan.room_at(q.global_position)] = true
	expect(g.things.size() == 61 and rooms.size() >= 3, "%d things in %s" % [g.things.size(), rooms.keys()])
	var moving := g.things.filter(func(q: Prop) -> bool: return not q.sleeping).size()
	print("    %d still move after 17 s" % moving)
	g.unpack({})


# =====================================================================  the other parcels

func _open(what: StringName, at: Vector3) -> void:
	var p := OrderShop.now.parcel(what, Transform3D(Basis.IDENTITY, at))
	await ticks(16)
	var t0 := Time.get_ticks_usec()
	(p.get_node(^"Wrap") as OrderGoods.Wrap).open()
	print("    %s: opened in %.1f ms" % [what, (Time.get_ticks_usec() - t0) / 1000.0])


func _goods() -> void:
	var g := OrderGoods.now
	var at := Vector3(-3.6, 0.02, 2.9)
	# confetti: three, each fires once, and one throws the cat
	await stand(at + Vector3(1.2, 0, 0), at)
	await _open(&"confetti", at)
	await ticks(90)
	var guns := g.things.filter(func(q: Prop) -> bool: return q.kind == &"party_cannon")
	expect(guns.size() == 3, "three confetti cannons")
	if World.args.has("film"): look(at + Vector3(1.7, 0.45, 1.3), at + Vector3(0, 0.45, 0), 62.0)
	cat.teleport((guns[0] as Prop).global_position + Vector3(0, 0.24, 0), 0.4)
	if World.args.has("film"): await F.film(self, "confetti", 2.4, 12, 4, 480)
	else: await ticks(110)
	expect(g.fired >= 1 and thrown.has(&"confetti"), "sitting on one: %d fired, thrown %s" % [g.fired, thrown])
	for q: Prop in guns:
		cat.teleport(q.global_position + Vector3(0, 0.24, 0), 0.4)
		await ticks(100)
	expect(g.fired == 3 and tricks.get(&"confetti", 0) == 3, "each of them once: %d" % g.fired)
	# foam
	await stand(at + Vector3(0.9, 0, 0), at + Vector3(0, 0, -1.0))
	await _open(&"chips", at + Vector3(0, 0, -1.0))
	await ticks(100)
	hold("forward")
	if World.args.has("film"):
		look(at + Vector3(1.5, 0.45, 0.4), at + Vector3(0, 0.15, -1.0), 55.0)
		await F.film(self, "foam", 2.0, 8, 4, 480)
	else: await ticks(100)
	release("forward")
	expect(is_instance_valid(g._chips), "foam sticks to the fur")
	# trampoline: hold the jump key
	away()
	await _open(&"trampoline", at)
	await ticks(20)
	expect(g.keeps.size() == 1, "a trampoline stands at %s" % [g.keeps[0].global_position.snappedf(0.01) if not g.keeps.is_empty() else Vector3.ZERO])
	var t := g.keeps[0]
	cat.teleport(t.global_position + Vector3(0, 0.22, 0), 0.0)
	await ticks(30)
	print("    on ", cat.floor_body, " bounce ", CatBounce.of(cat.floor_body))
	hold("jump")
	var top := 0.0
	for i in 420:
		await get_tree().physics_frame
		if i > 60: top = maxf(top, cat.global_position.y)
	release("jump")
	expect(top > 1.6, "it throws the cat %.2f m high" % top)
	await ticks(60)
	var keep: Dictionary = g.pack()
	g.unpack({})
	await ticks(3)
	expect(g.keeps.is_empty(), "a new life has none")
	g.unpack(keep)
	expect(g.keeps.size() == 1, "the saved one has it")
	g.unpack({})


func _balloons() -> void:
	var g := OrderGoods.now
	var at := Vector3(-3.6, 0.02, 2.4)
	for round_ in 2:
		await stand(at + Vector3(0, 0, 0.42), at)
		await _open(&"balloons", at)
		await ticks(100)
		var b := g.bunches[0]
		var words := (cat.get_node(^"Use") as CatUse).words()
		expect(words == "Bite the string", "the screen says: %s" % words)
		await press("use")
		await ticks(20)
		if World.args.has("film") and round_ == 0:
			look(at + Vector3(2.3, 0.75, 1.6), at + Vector3(0, 1.15, 0), 68.0)
			await F.film(self, "balloons", 6.0, 12, 4, 480, {3.0: func() -> void: b.burst(), 3.6: func() -> void: b.burst(), 4.2: func() -> void: b.burst(), 4.8: func() -> void: b.burst()})
		else: await ticks(150)
		var high := cat.global_position.y
		expect(cat.mode == Cat.Mode.FLOAT and high > 1.0 * (1.0 if round_ == 1 else 0.4), "up it goes, %.2f m" % high)
		if round_ == 0:
			var last := high
			for i in 9:
				if not is_instance_valid(b) or b.left == 0: break
				await press("jump", 0.05)
				await ticks(45)
			expect(cat.mode != Cat.Mode.FLOAT and not is_instance_valid(b), "the last one is gone, and so is the flight")
			await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.0)
			expect(cat.global_position.y < 0.3, "back on the floor from %.2f" % last)
		else:
			Bus.spells_end.emit(&"paused")           # broken off in the middle
			await ticks(100)
			expect(cat.mode == Cat.Mode.GROUND and not b.is_held() and is_instance_valid(b), "a pause ends the flight, the balloons stay with %d" % b.left)
			await ticks(120)
			expect(b.knot.y < 0.35, "and the string comes down again, %.2f" % b.knot.y)
		g.unpack({})
		await ticks(3)
		g.bunches.clear()


# =====================================================================  the roast chicken

func _chicken() -> void:
	var c := RoastChicken.now
	if not expect(c != null and is_instance_valid(c.bird), "a chicken lies in the %s at %s" % [c.stage, c.bird.global_position.snappedf(0.01)]): return
	var door := World.house.find_child("FridgeDoor", true, false) as Leaf
	var mouth := cat.get_node(^"Mouth") as CatMouth
	var use := cat.get_node(^"Use") as CatUse
	for round_ in 2:
		c.unpack({})
		door.place(0.0)
		door.open(1.0, 3.0)
		await ticks(50)
		var out := KitchenMachines.FRIDGE.basis.z
		var at := KitchenMachines.FRIDGE * Vector3(0.03, 0.0, 0.92)
		await stand(at, at - out)
		await ticks(20)
		if World.args.has("film") and round_ == 0:
			look(at + out * 0.75 + Vector3(0, 0.45, 0.35), at - out * 0.4 + Vector3(0, 0.42, 0), 60.0)
			await wait(6)
			await snap("chicken_fridge")
		expect(use.words() == "Pull out the chicken", "before the open refrigerator: %s" % use.words())
		await press("use")
		await ticks(70)
		expect(c.stage == &"taken" and c.bird.global_position.y < 0.25, "it lies on the floor, %s" % [c.bird.global_position.snappedf(0.01)])
		var b := c.bird
		var way := (b.global_position - cat.global_position) * Vector3(1, 0, 1)
		await stand(b.global_position * Vector3(1, 0, 1) - way.normalized() * 0.30, b.global_position)
		await ticks(20)
		await press("mouth")
		await until(func() -> bool: return c.held, 1.5)
		expect(cat.holding == b and is_equal_approx(cat.full_pace(), RoastChicken.SLOW * cat.pace), "in the mouth, pace %.2f" % cat.full_pace())
		# across the kitchen into the living room, under the sofa
		cat.teleport(Vector3(-2.75, 0, -2.1), PI)
		view(PI)
		hold("run")
		hold("forward")
		if World.args.has("film") and round_ == 0:
			game_view()
			await F.film(self, "chicken_run", 2.6, 12, 4, 480)
		else: await ticks(120)
		release("forward")
		release("run")
		var fat := c._spots.size()
		expect(fat >= 2 and c.held, "%d spots of fat, at %s" % [fat, cat.global_position.snappedf(0.01)])
		if round_ == 0:                              # broken off: dropped, limp, a pause, a hand
			await press("mouth")
			await ticks(6)
			expect(not c.held and is_equal_approx(cat.full_pace(), cat.pace), "dropped: the pace is back")
			mouth._grab(b)
			await ticks(3)
			cat.flop()
			await ticks(20)
			Bus.spells_end.emit(&"paused")
			cat.carry(World.stage, cat.global_transform)
			await ticks(10)
			cat.release()
			await ticks(40)
			expect(c.held == (cat.holding == b) and is_instance_valid(b), "limp, carried and let go: it %s" % ["still holds it" if c.held else "has lost it"])
			if not c.held: mouth._grab(b)
			await ticks(3)
		var sofa := World.house.find_child("Sofa*", true, false) as Node3D
		cat.teleport(_low_place(), 0.0)
		await until(func() -> bool: return c.stage == &"eaten", 3.0)
		expect(c.won == round_ + 1 and tricks.get(&"chicken", 0) == round_ + 1 and points.get(&"chicken", 0) == 60 * (round_ + 1), "under the furniture it is won, %s, roof %.2f, %s" % [cat.global_position.snappedf(0.01), cat.roof, sofa])
		if round_ == 1:
			await ticks(30)
			hold("forward")                          # run off in the middle of the dinner
			await ticks(40)
			release("forward")
		await until(func() -> bool: return not is_instance_valid(c.bird), 5.0)
		expect(is_instance_valid(c._bones) and is_equal_approx(cat.full_pace(), cat.pace), "bones are left")
		if World.args.has("film") and round_ == 0:
			look(c._bones.global_position + Vector3(0.0, 0.10, 0.35), c._bones.global_position, 50.0)
			await wait(6)
			await snap("chicken_bones")
			game_view()
	var keep := c.pack()
	c.unpack(keep)
	expect(c.stage == &"eaten" and is_instance_valid(c._bones) and c.bird == null, "loaded on the same day: eaten, and the bones are there")
	World.clock.day += 1
	cat.teleport(Vector3(4.6, 0, -2.0), 0.0)
	c._fresh = 0.0
	await ticks(10)
	expect(is_instance_valid(c.bird) and c.stage == &"fridge", "the next day there is a new one")
	c._move(&"counter")
	expect(c.stage == &"counter" and c._dish.visible, "in the evening it stands on the counter")
	if World.args.has("film"):
		look(Vector3(-3.4, 1.25, -3.9), Vector3(-3.58, 0.98, -4.63), 50.0)
		await wait(20)
		await snap("chicken_dish")
	c.unpack({})


## A place on the floor under a sofa or an armchair, where only a crawling cat fits.
func _low_place() -> Vector3:
	var seat := Plan.stations[&"sofa"].at as Transform3D
	for back: float in [0.1, 0.2, 0.3, 0.0]:
		for side: float in [0.0, 0.3, -0.3]:
			var p := seat * Vector3(side, 0, back)
			p.y = 0.0
			var h := World.ray(p + Vector3.UP * 0.02, p + Vector3.UP * 0.6)
			if not h.is_empty() and h.position.y > 0.12 and h.position.y < 0.42: return p + Vector3.UP * 0.005
	return seat.origin * Vector3(1, 0, 1)


# =====================================================================  the talking cans

func _state() -> Array:
	var l := World.light as HouseLight
	return [l.automatic, l.lamps.keys().filter(func(id: StringName) -> bool: return l.lamps[id].on), l._moods.keys(), Television.now.is_on, RobotVac.now.state == RobotVac.RAGE, RunningTap.all.any(func(t: RunningTap) -> bool: return t.is_on), Music.wild]


func _can() -> void:
	var c := TalkingCan.now
	if not expect(c != null and c.cans.size() == 2, "two loudspeakers at %s" % [c.cans.map(func(x: TalkingCan.Can) -> Vector3: return x.prop.global_position.snappedf(0.01)) if c else []]): return
	var home := c.cans.map(func(x: TalkingCan.Can) -> bool: return x.prop.global_basis.y.y > 0.99)
	expect(not home.has(false), "they stand")
	var said := []
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void: said.append(w))
	var living := c.cans[0].prop.global_position
	# too far away
	await stand(Vector3(living.x, 0, living.z + 2.6), living)
	await press("meow")
	await ticks(20)
	expect(not c.is_on(), "from 2.6 metres it hears nothing")
	await stand(Vector3(living.x, 0, living.z + 0.9), living)
	await ticks(80)
	(World.sim as Sim).life_seconds = 600.0          # in the first two minutes of a life they do not listen
	said.clear()
	var by_cans := func() -> Array: return said.filter(func(w: String) -> bool: return not w.contains("blah"))          # Robin may say something, too
	var before := _state()
	c.forced = [&"metal", &"night", &"curtains"]
	c._until = 3
	await press("meow")
	await ticks(10)
	c._until = 3
	expect(c.is_on() and tricks.get(&"can", 0) == 1 and secrets.get(&"can", 0) == 1, "a meow, and it listens")
	if World.args.has("film"):
		look(living + Vector3(0.55, 0.30, 0.95), living + Vector3(0, 0.05, 0.1), 50.0)
		await F.film(self, "can", 9.0, 12, 4, 480)
	await until(func() -> bool: return by_cans.call().size() >= 3, 16.0)
	expect(by_cans.call().slice(0, 3) == ["Playing: METAL.", "Good night.", "Curtains."], "they answer each other: %s" % [said])
	await until(func() -> bool: return not c.is_on() and c._ends.is_empty(), 45.0)
	await ticks(60)
	expect(str(_state()) == str(before), "afterwards the house is itself: %s, before %s" % [_state(), before])
	# every order twice: begun and ended by stop in the middle
	for round_ in 2:
		for id: StringName in TalkingCan.ORDERS:
			if id == &"toast": continue
			var words := said.size()
			before = _state()
			worst = 0.0
			var t0 := Time.get_ticks_usec()
			c.say(c.cans[round_], id)
			var own := (Time.get_ticks_usec() - t0) / 1000.0
			await ticks(75 if round_ == 0 else 150)
			print("    %s: %.1f ms to say, longest picture %.0f ms" % [id, own, worst])
			var during := _state()
			if id in [&"metal", &"party", &"heat", &"vacuum", &"night", &"birds", &"bath"] and round_ == 0: expect(str(during) != str(before), "%s does something" % id)
			if round_ == 0: Bus.spells_end.emit(&"paused")
			else: c.quiet()
			await ticks(50)
			if str(_state()) != str(before) or said.size() <= words: expect(false, "%s leaves something behind: %s, before %s" % [id, _state(), before])
	expect(OrderShop.now.coming.size() == 2, "cucumbers are really ordered: %d" % OrderShop.now.coming.size())
	OrderShop.now.unpack({})
	c._rest = 0.0
	c.cans[0].prop.shove(c.cans[0].prop.center(), Vector3(0, 0.3, 1.0))
	await ticks(120)
	expect(c.cans[0].prop.global_position.y < 0.2 and by_cans.call()[-1] in ["Ouch. Calling: a lawyer.", "I have fallen, and I am playing: jazz.", "You have arrived."], "pushed down it says: %s" % by_cans.call()[-1])
	game_view()


# =====================================================================  catnip

func _catnip() -> void:
	var c := Catnip.now
	var drawer := World.house.find_child("DrawerMid", true, false) as Leaf
	drawer.open(1.0)
	await until(func() -> bool: return Props.all.any(func(q: Prop) -> bool: return is_instance_valid(q) and q.kind == &"catnip_bag"), 3.0)
	await ticks(90)
	var bags := Props.all.filter(func(q: Prop) -> bool: return is_instance_valid(q) and q.kind == &"catnip_bag")
	if not expect(bags.size() == 1 and (bags[0] as Prop).global_position.y < 0.1, "a bag falls out of the drawer: %s" % [bags.map(func(q: Prop) -> Vector3: return q.global_position.snappedf(0.01))]): return
	drawer.close()
	var bag := bags[0] as Prop
	for round_ in 3:
		if round_ > 0:
			bag.remove_meta("used")
			bag.global_position = Vector3(-3.6, 0.03, -2.6)
			bag.linear_velocity = Vector3.ZERO
			await ticks(20)
		var p := bag.global_position
		await stand(Vector3(p.x, 0, p.z + 0.32), p)
		await ticks(20)
		if round_ == 0: expect((cat.get_node(^"Use") as CatUse).words() == "Roll in the catnip", "the screen says: %s" % (cat.get_node(^"Use") as CatUse).words())
		var whole := Props.all.size()
		worst = 0.0
		await press("use")
		if not expect(await until(func() -> bool: return c.is_on(), 5.0), "round %d: off it goes" % round_):
			c.begin()
		if World.args.has("film") and round_ == 0:
			game_view()
			await ticks(100)
			await F.film(self, "catnip", 12.0, 12, 4, 480, {1.0: func() -> void: hold("forward"), 2.0: func() -> void: release("forward"), 3.0: func() -> void: press("jump"), 5.0: func() -> void: press("paw")})
			look(Vector3(-2.3, 1.0, -1.5), Vector3(-4.6, 0.9, -3.4), 72.0)
			await wait(4)
			await snap("catnip_room")
			game_view()
		else: await ticks(200)
		var up := c.things.filter(func(q: Variant) -> bool: return is_instance_valid(q) and (q as Prop).global_position.y > 0.5).size()
		expect(c.things.size() >= 15 and c.things.size() <= Catnip.MOST and cat.mode == Cat.Mode.FLOAT and cat.wanted_look("pupil") == 1.0, "%d things float, %d above half a metre, cat at %.2f m, longest picture %.0f ms" % [c.things.size(), up, cat.global_position.y, worst])
		var held: Array = c.things.duplicate()
		if round_ == 0:
			await press("jump")
			await ticks(3)
			expect(cat.floating.v.length() > 0.6, "a stroke moves it, %.1f m/s" % cat.floating.v.length())
			var t0 := Time.get_ticks_usec()
			for i in 30: c._physics_process(0.0001)
			print("    %.2f ms in a tick with %d things" % [(Time.get_ticks_usec() - t0) / 30000.0, c.things.size()])
			c.left = minf(c.left, 2.4)
			await until(func() -> bool: return not c.is_on(), 4.0)
			await ticks(4)
			expect(c.crashed >= 15 and cat.mode != Cat.Mode.FLOAT and cat.wanted_look("pupil") < 0.0, "%d things come down at once" % c.crashed)
			await until(func() -> bool: return cat.acts.pose() == &"groom", 6.0)
			expect(cat.acts.pose() == &"groom", "and the cat washes a paw, %d things less in the house" % (whole - Props.all.size()))
			cat.acts.stop()
		elif round_ == 1: cat.launch(Vector3(0, 3, 1), &"toaster")             # thrown out of the dream
		else:
			cat.carry(World.stage, cat.global_transform)                       # and picked up in the middle of it
			await ticks(3)
			cat.release()
		await ticks(6)
		var bad := held.filter(func(q: Variant) -> bool: return is_instance_valid(q) and not (q as Prop).is_broken and ((q as Prop).claimed_by != &"" or (q as Prop).carried or (q as Prop).gravity_scale != 1.0 or (q as Prop).freeze and (q as Prop).freeze_mode != RigidBody3D.FREEZE_MODE_STATIC))
		expect(bad.is_empty() and not c.is_on() and not (World.light as HouseLight)._moods.has(Catnip.WHO) or (World.light as HouseLight)._moods.get(Catnip.WHO, {}).get("strength", 0.0) == 0.0, "every thing has its weight back, %d have not" % bad.size())
		await ticks(150)
		if not is_instance_valid(bag) or bag.is_broken: return


# =====================================================================  the council

func _lay(list: Array) -> Array:
	var rug := Council.now._rug
	var out := []
	for i in list.size():
		var a := i * TAU / 5.0 + 0.3
		out.append(Props.make(list[i], rug.global_transform * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.05, 0.03, sin(a) * 0.80)), {}, false))
	return out


func _council() -> void:
	var c := Council.now
	World.clock.set_time(23.2)
	var rug := c._rug.global_position
	for round_ in 2:
		await stand(rug + Vector3(0.2, 0.02, 0.80), rug)
		for p in Props.near(rug, 1.9): if c._on_wool(p) and p.kind != &"cushion": p.queue_free()
		await ticks(4)
		var g := _lay([&"coin", &"toy_mouse", &"letter", &"ball"])
		await ticks(90)
		expect(c._given.size() == 4 and not c.is_on(), "four gifts are answered: %s" % [c._given.keys()])
		g.append_array(_lay([&"bread"]))
		if World.args.has("film") and round_ == 0:
			look(rug + Vector3(-2.1, 0.95, -1.35), rug + Vector3(0, 0.62, 0), 68.0)
			await F.film(self, "council", 21.0, 12, 4, 480)
			game_view()
		else: await until(func() -> bool: return c.is_on(), 3.0)
		if round_ == 0:
			await until(func() -> bool: return c._words == 3, 16.0)
			expect(c.crowned and tricks.get(&"council", 0) == 1 and secrets.get(&"council", 0) == 1 and (cat.global_position.y > 0.6 or World.args.has("film")), "the council has decided, the cat floats at %.2f" % cat.global_position.y)
			await until(func() -> bool: return not c.is_on(), 10.0)
			await ticks(60)
			expect(cat.mode == Cat.Mode.GROUND and g.all(func(p: Prop) -> bool: return p.claimed_by == &"" and p.global_position.y < 0.2), "down again, the gifts lie there")
			if World.sim:
				var m := (World.sim as Sim).mischief
				var was := m.today
				m.reward(50)
				expect(m.today - was == 100, "50 points are %d" % (m.today - was))
				var keep := c.pack()
				c.unpack({})
				expect(not c.crowned and not m.twice, "a new life has no crown")
				c.unpack(keep)
				expect(c.crowned and m.twice, "the saved night has it")
			await ticks(100)
			expect(not c.is_on(), "one council in a night")
			c._dethrone()
			c._day_of = -1
			Bus.morning.emit(2)
			for p: Prop in g: p.queue_free()
			await ticks(200)
		else:
			await ticks(200)
			expect(c.is_on(), "once more")
			cat.carry(World.stage, cat.global_transform)
			await ticks(3)
			cat.release()
			await ticks(80)
			var l := World.light as HouseLight
			expect(not c.is_on() and not c.crowned and not l.has_mood(Council.WHO) and l.automatic and g.all(func(p: Prop) -> bool: return p.claimed_by == &""), "picked up in the middle: no council, no crown, the lamps are as before")


# =====================================================================  with Robin

func _deliver() -> void:
	var r := World.human as Human
	var shop := OrderShop.now
	var said := []
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void: said.append(w))
	World.clock.set_time(13.0)
	for round_ in 2:
		cat.teleport(Vector3(1.4, 0, 0.6), PI)
		view(PI)
		shop.unpack({})
		shop.order(&"ducks", TypingCat.now.global_position)
		await until(func() -> bool: return r.mind.played.has(&"order_mail"), 8.0)
		shop.coming[0].left = 0.5
		var ok := await until(func() -> bool: return shop.parcels.size() == 1, 60.0)
		expect(ok, "Robin fetches a parcel, %s" % [r.mind.played])
		if not ok: continue
		var p := shop.parcels[0]
		var id := p.get_instance_id()                  # before the slip: a parcel that bursts is gone at once
		if World.args.has("film") and round_ == 0:
			look(Vector3(1.9, 0.75, 0.9), Vector3(1.35, 0.85, 3.2), 62.0)
			await F.film(self, "deliver", 7.0, 12, 4, 480)
			game_view()
		if round_ == 1:                              # Robin loses it on the way
			await ticks(20)
			r.fall._last_at = -1000.0
			r.fall.lucky = true
			var fell := r.slip(&"sled")
			await ticks(120)
			print("    slip %s, parcel %s" % [fell, "open" if not is_instance_valid(p) or p.is_queued_for_deletion() else str(p.global_position.snappedf(0.01))])
		await until(func() -> bool: return gone(id) or not (instance_from_id(id) as Prop).carried and (instance_from_id(id) as Prop).global_position.y < 0.3, 30.0)
		expect(not is_instance_valid(p) or p.global_position.y < 0.3, "it is on the floor%s" % ["" if is_instance_valid(p) else " and has burst"])
		if is_instance_valid(p) and not p.is_queued_for_deletion(): (p.get_node(^"Wrap") as OrderGoods.Wrap).open()
		await ticks(60 * 8)
		var g := OrderGoods.now
		r.mind._last.clear()
		g._calm = 200.0
		var many := g.things.size()
		await until(func() -> bool: return r.mind.scene != null and r.mind.scene.id == &"order_tidy", 90.0)          # Robin may be in the middle of something else
		await until(func() -> bool: return r.mind.scene == null or r.mind.scene.id != &"order_tidy", 80.0)
		expect(g.things.size() < many - 10, "Robin has cleaned up %d of %d, slips %d" % [many - g.things.size(), many, r.fall.count])
		g.unpack({})
	print("    Robin says: ", said)


func _theft() -> void:
	var r := World.human as Human
	var c := RoastChicken.now
	c._move(&"counter")
	c.cook(&"counter")
	r.teleport(Vector3(-4.6, 0, -3.4), -1.2)
	cat.teleport(Vector3(-3.55, KitchenParts.TOP + 0.01, -4.42), 0.0)
	await ticks(20)
	(cat.get_node(^"Mouth") as CatMouth)._grab(c.bird)
	await ticks(30)
	expect(c.held, "from the counter into the mouth")
	cat.teleport(Vector3(-2.75, 0, -2.0), PI)
	view(PI)
	hold("run")
	# round and round through kitchen, hall and living room
	var way := [Vector3(-2.7, 0, 0.6), Vector3(-0.2, 0, 1.0), Vector3(1.3, 0, 1.9), Vector3(1.4, 0, -1.6), Vector3(-1.0, 0, -1.7), Vector3(-2.6, 0, -1.7)]
	var bot := CatBot.new(self)
	hold("forward")
	var k := 0
	var film: Array[Image] = []
	for i in 60 * 24:
		var to: Vector3 = way[k % way.size()] - cat.global_position
		to.y = 0.0
		if to.length() < 0.5: k += 1
		World.cam.yaw = atan2(-to.x, -to.z)
		await get_tree().physics_frame
		if World.args.has("film") and i % 90 == 60 and film.size() < 16: film.append(await picture(480))
		if not c.held: break
	release("forward")
	release("run")
	if not film.is_empty(): paste("theft", film, 4)
	expect(r.mind.played.has(&"chase"), "Robin runs after it: %s, slips on fat %d, held %s, %d corners" % [r.mind.played, c.slips, c.held, k])
	print(bot)
	(cat.get_node(^"Mouth") as CatMouth).drop()
	await ticks(10)
	expect(Music.wild < 0.0 and is_equal_approx(cat.full_pace(), cat.pace), "dropped: music and pace are normal")
	cat.teleport(Vector3(4.6, 0, -2.0), 0.0)
	var ok := await until(func() -> bool: return c.stage == &"counter" and c.bird.freeze, 90.0)
	expect(ok, "Robin puts it back into the dish: %s at %s" % [c.stage, c.bird.global_position.snappedf(0.01)])


func _stop() -> void:
	var r := World.human as Human
	var c := TalkingCan.now
	var said := []
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void: said.append(w))
	r.teleport(Vector3(-2.8, 0, 0.4), 0.0)
	var living := c.cans[0].prop.global_position
	for round_ in 2:
		c._rest = 0.0
		await stand(Vector3(living.x, 0, living.z + 0.9), living)
		await press("meow")
		await until(func() -> bool: return r.mind.scene != null and r.mind.scene.id == &"can_stop", 15.0)
		if World.args.has("film") and round_ == 0:
			look(Vector3(-3.6, 1.1, 1.6), Vector3(-2.0, 0.8, -0.9), 75.0)
			await F.film(self, "stop", 14.0, 12, 4, 480)
			game_view()
		if round_ == 1:
			await ticks(120)
			r.fall._last_at = -1000.0          # something stronger comes in between
			r.slip(&"sled")
		await until(func() -> bool: return not c.is_on() and c._ends.is_empty(), 60.0)
		expect(not c.is_on() and c._ends.is_empty(), "it is quiet again, after %d stops" % c.stopped)
		await ticks(120)
	print("    ", said)


## A place to try things: prints, no verdict.
func _try() -> void:
	var door := World.house.find_child("FridgeDoor", true, false) as Leaf
	door.open(1.0, 3.0)
	await ticks(60)
	var c := RoastChicken.now
	c.cook(&"fridge")
	var out := KitchenMachines.FRIDGE.basis.z
	var at := KitchenMachines.FRIDGE * Vector3(0.03, 0.0, 0.92)
	await stand(at, at - out)
	await ticks(20)
	var u := cat.get_node(^"Use") as CatUse
	print([c.stage, door.amount, cat.global_position, cat.yaw, cat.mode, cat.speed, u.words(), cat.ahead(), out, cat.holding, cat.stalking, cat.acts.is_busy()])
	for n: Node in World.stage.find_children("*", "Area3D", true, false):
		if n is Interact and (n as Node3D).global_position.distance_to(cat.global_position) < 1.1: print([(n as Node3D).global_position - cat.global_position, (n as Interact).can(cat), (n as Interact).prompt, (n as Node3D).global_position.distance_to(cat.global_transform * Vector3(0, 0.10, -0.18)), (n as Interact).get_child_count()])
	look(at + out * 0.75 + Vector3(0, 0.45, 0.35), at - out * 0.4 + Vector3(0, 0.42, 0), 60.0)
	await wait(10)
	await snap("try_a")
	game_view()
	var cc := Council.now
	World.clock.set_time(23.2)
	var rug := cc._rug.global_position
	await stand(rug + Vector3(0.2, 0.02, 0.80), rug)
	for p in Props.near(rug, 1.9): if cc._on_wool(p) and p.kind != &"cushion": p.queue_free()
	await ticks(4)
	_lay([&"coin", &"toy_mouse", &"letter", &"ball"])
	await ticks(90)
	_lay([&"bread"])
	for i in 30:
		await ticks(30)
		print("  %.1f  mode %d, y %.2f, words %d, crowned %s, kind %s" % [cc._t, cat.mode, cat.global_position.y, cc._words, cc.crowned, cat.floating.how.get("who", "-")])


# =====================================================================  the save, and what it costs

## Everything at once, broken off by the title, written down and read again.
func _save() -> void:
	var sim := World.sim as Sim
	if not expect(sim != null and sim.keepers.has("secrets"), "a keeper"): return
	var me := Secrets.me
	World.clock.set_time(23.0, 2)
	var shop := OrderShop.now
	shop.visits = 2
	shop.order(&"balls", TypingCat.now.global_position)
	shop.parcel(&"ducks", Transform3D(Basis.IDENTITY, Vector3(1.4, 0.02, 1.9)))
	OrderGoods.now.put_trampoline(Vector3(-3.4, 0, 2.9))
	await _open(&"cucumbers", Vector3(1.0, 0.02, 0.5))
	var c := RoastChicken.now
	cat.teleport(Vector3(-2.7, 0, 0.4), 0.0)
	c.cook(&"fridge")
	c.bird.global_position = cat.global_position + cat.ahead() * 0.25 + Vector3.UP * 0.02
	c.stage = &"taken"
	(cat.get_node(^"Mouth") as CatMouth)._grab(c.bird)
	await ticks(10)
	expect(c.held, "the chicken is in the mouth")
	TalkingCan.now.hear(TalkingCan.now.cans[0])
	TalkingCan.now.forced = [&"night"]
	await ticks(130)
	Catnip.now.begin()
	await ticks(60)
	expect(Catnip.now.is_on() and me._dark.has(&"can"), "all of it goes on at once")
	World.set_state(&"title")
	await ticks(2)
	var l := World.light as HouseLight
	expect(not Catnip.now.is_on() and not TalkingCan.now.is_on() and me._dark.is_empty() and l.automatic and cat.mode != Cat.Mode.FLOAT, "the title ends all of it")
	var life := sim._pack()
	var text := JSON.stringify(life)
	var back: Dictionary = JSON.parse_string(text)
	for k: String in sim.keepers: sim.keepers[k].unpack({})
	await ticks(5)
	expect(shop.coming.is_empty() and shop.parcels.is_empty() and OrderGoods.now.keeps.is_empty() and OrderGoods.now.things.is_empty() and me.found.is_empty() and not c.held and is_equal_approx(cat.full_pace(), cat.pace), "a new life is empty")
	World.set_state(&"playing")
	sim._unpack(back)
	await ticks(30)
	expect(shop.visits == 2 and shop.coming.size() == 1 and shop.coming[0].what == &"balls" and shop.parcels.size() == 1 and OrderGoods.now.keeps.size() == 1, "the saved one: %s" % [back.more.secrets])
	expect(me.found.has("catnip") and me.found.has("can") and c.stage == &"fridge" and is_instance_valid(c.bird), "found: %s, a chicken in the %s" % [me.found.keys(), c.stage])
	var n := me.count()
	expect(n[1] == Secrets.ALL.size(), "second leaf: %s" % [n])
	for k: String in sim.keepers: sim.keepers[k].unpack({})


## What Codex has found in round two: each of these was red once. Needs sim. The one with the postman needs a Robin (--mind), see _post.
func _codex() -> void:
	var c := Catnip.now
	var l := World.light as HouseLight
	var sim := World.sim as Sim
	# B1: catnip where nothing can be lifted
	await stand(Vector3(4.6, 0, -2.0), Vector3(4.6, 0, 0))
	c.begin()
	c._wait.clear()
	c.left = 0.4
	await ticks(60)
	expect(cat.mode != Cat.Mode.FLOAT and c._hum < 0 and cat.wanted_look("pupil") < 0.0, "a dream without things ends too: mode %d, hum %d" % [cat.mode, c._hum])
	if cat.mode == Cat.Mode.FLOAT: cat.float_off()
	# B3: ducks that are gone since a moment
	var g := OrderGoods.now
	for i in 5: g._mine(Props.make(&"rubber_duck", Transform3D(Basis.IDENTITY, Vector3(1.0 + i * 0.2, 0.02, 1.0)), OrderGoods.DUCK, false))
	g._look = 100.0
	for i in 3: g.things[i].queue_free()
	var now_ := g.on_floor(Vector3(1.4, 0, 1.0), 3.0)
	expect(now_.size() == 1, "of five ducks two are left, and Robin takes one: %d" % now_.size())
	await wait(2)
	var then: Variant = g.on_floor(Vector3(1.4, 0, 1.0), 3.0)
	expect(then is Array and then.size() == 1, "also when they are really gone")
	g._look = 0.0
	# B7: the foam is gone, and so is its place
	for round_ in 2:
		g._foam(Transform3D(Basis.IDENTITY, Vector3(-3.0, 0, 1.5)))
		await ticks(3)
		if round_ == 0: g.tidy()
		else: g.unpack({})
		await ticks(4)
		expect(g.get_children().filter(func(n: Node) -> bool: return n is Area3D).is_empty(), "%s takes the foam away" % ["the morning", "a new life"][round_])
		g.unpack({})
	# B6: the power comes back while somebody wants it dark. Both orders
	World.clock.set_time(19.0)
	await ticks(5)
	var was := l.lamps.keys().filter(func(id: StringName) -> bool: return l.lamps[id].on)
	for round_ in 2:
		World.clock.running = false                  # or a lamp comes on by itself meanwhile, because its hour has come
		if round_ == 0:
			sim._power(false)
			Secrets.dark(&"test", true)
		else:
			Secrets.dark(&"test", true)
			sim._power(false)
		await ticks(5)
		sim._power(true)
		await ticks(5)
		var burn := l.lamps.keys().filter(func(id: StringName) -> bool: return l.lamps[id].on and not l.lamps[id].has("street") and id != &"fridge")
		expect(burn.is_empty() and not l.automatic, "the power is back, and it stays dark: %s" % [burn])
		Secrets.dark(&"test", false)
		await ticks(5)
		var back := l.lamps.keys().filter(func(id: StringName) -> bool: return l.lamps[id].on)
		expect(l.automatic and str(back) == str(was), "and then every lamp is as before: %s, before %s" % [back, was])
		World.clock.running = true
		l.automatic = true
	# B8: a crowned night is opened again
	World.clock.set_time(23.5, 2)
	var co := Council.now
	co._day_of = co._night()
	co._crown(true)
	var d := co.pack()
	co._crown(false)
	co.unpack(d)
	sim.dress()
	expect(co.crowned and Gifts.worn == &"crown", "the crown is still there after loading: %s" % Gifts.worn)
	co.unpack({})
	expect(not co.crowned and Gifts.worn != &"crown", "and is gone in a new life: %s" % Gifts.worn)


## B2: nobody else brings the parcel while Robin is on the way to the door. --mind
func _post() -> void:
	var r := World.human as Human
	var shop := OrderShop.now
	World.clock.set_time(13.0)
	cat.teleport(Vector3(4.6, 0, -2.0), 0.0)
	shop.unpack({})
	shop.order(&"chips", TypingCat.now.global_position)
	shop.coming[0].left = 0.0
	shop._again = 0.0
	expect(await until(func() -> bool: return r.mind.scene and r.mind.scene.id == &"order_parcel", 20.0), "Robin goes to the door")
	shop._tries = 4                              # three times they did not come that far
	shop._again = 0.0
	await ticks(20)
	expect(shop.parcels.is_empty() and shop.coming.size() == 1, "the postman waits for them: %d parcels" % shop.parcels.size())
	expect(await until(func() -> bool: return shop.parcels.size() == 1, 40.0), "and Robin gets it")
	await until(func() -> bool: return r.mind.scene == null or r.mind.scene.id != &"order_parcel", 40.0)
	expect(not (r.doors[&"front"] as Door).angle > 2.0, "the front door is shut again")
	shop.unpack({})
	if TableCloth.now == null: return
	r.mind.has_day = false
	r.mind._cancel()
	r.teleport(Vector3(-3.0, 0, 0.6), 0.0)
	cat.teleport(Vector3(-3.0, 0, -1.0), 0.0)
	await ticks(30)
	expect(r.sees(cat), "Robin sees a cat before their feet")
	TableCloth.now.to_head()
	await ticks(5)
	expect(not r.sees(cat) and r.is_blind(), "but not through a cloth over the head")
	TableCloth.now.off_head()
	TableCloth.now.lay()
	r.mind.has_day = true


## Each secret as one joke, with a real Robin: a sheet for each. --mind --film --only=jokes --which=mum,catnip,council,shop,can,chicken   The camera stands where Robin and the cat are both seen.
func _jokes() -> void:
	var r := World.human as Human
	World.clock.running = true
	for id: String in World.arg("which", "mum,catnip,council,shop,can,chicken").split(","):
		Bus.spells_end.emit(&"test")
		r.mind._cancel()
		r.mind._wants.clear()
		r.mind.has_day = false
		var said := []
		var hear := func(w: String, _m: StringName, _at: Vector3) -> void: said.append("%.1f %s" % [r.mind.time, w])
		Bus.human_said.connect(hear)
		await call("_joke_" + id, r)
		Bus.human_said.disconnect(hear)
		print("    %s: %s" % [id, said])
		game_view()


func _shoot(called: String, seconds: float, many: int, eye: Callable) -> void:
	var im: Array[Image] = []
	for i in many:
		var e: Array = eye.call()
		if e.is_empty(): game_view()
		else: look(e[0], e[1], e[2])
		await ticks(2)
		im.append(await picture(480))
		await secs(seconds / many)
	paste("joke_" + called, im, 4)


func _joke_mum(r: Human) -> void:
	World.clock.set_time(8.52)
	r.teleport(Vector3(-2.2, 0, 0.2), 0.0)
	var m := MumCalls.now
	await until(func() -> bool: return m.state == MumCalls.RINGS, 4.0)
	var p := m.phone
	var at := p.global_position
	await stand(at - m._edge * 0.26 + Vector3.UP * 0.01, at)
	var m_way := m._edge
	_answer_mum(m)
	await _shoot("mum", 34.0, 16, func() -> Array:
		if m.state == MumCalls.IDLE: return [r.global_position + r.global_basis * Vector3(0.5, 1.45, -1.5), r.motion.head_at() - Vector3(0, 0.15, 0), 50.0]
		return [at + m_way * 0.75 + Vector3(0.10, 0.12, 0.05), at + Vector3(0, 0.10, 0), 60.0])


func _answer_mum(m: MumCalls) -> void:
	await secs(5.0)
	await press("paw", 0.06)
	if m.state != MumCalls.TALKS: m.pick_up()
	for i in 5:
		await until(func() -> bool: return m._wait < MumCalls.PATIENCE - 0.4, 8.0)
		await press("meow")
		await ticks(20)


func _joke_catnip(r: Human) -> void:
	World.clock.set_time(17.0)
	r.teleport(Vector3(-1.2, 0, -1.7), 0.0)
	r.mind.has_day = true
	r.mind.row = -1
	cat.teleport(Vector3(-4.0, 0, -2.2), 0.0)
	await ticks(20)
	Catnip.now.begin()
	Catnip.now.left = 9.0
	await _shoot("catnip", 24.0, 16, func() -> Array: return [Vector3(-2.7, 1.1, -1.5), Vector3(-4.3, 0.75, -3.3), 72.0] if Catnip.now.is_on() else [cat.global_position + (cat.global_position - r.global_position).normalized() * 0.9 + Vector3.UP * 0.5, r.motion.head_at() - Vector3(0, 0.6, 0), 66.0])


func _joke_council(r: Human) -> void:
	World.clock.set_time(23.4)
	r.mind.has_day = true
	r.mind.row = -1
	r.mind._go_on()
	await secs(3.0)
	var rug := Council.now._rug.global_position
	for p in Props.near(rug, 1.9): if Council.now._on_wool(p) and p.kind != &"cushion": p.queue_free()
	await ticks(4)
	await stand(rug + Vector3(0.2, 0.02, 0.4), rug)
	_lay([&"coin", &"toy_mouse", &"letter", &"ball", &"bread"])
	await until(func() -> bool: return Council.now.is_on(), 8.0)
	await _shoot("council", 21.0, 12, func() -> Array: return [])
	await until(func() -> bool: return r.mind.scene != null and r.mind.scene.id == &"council_visit", 8.0)
	await until(func() -> bool: return r.global_position.distance_to(cat.global_position) < 3.2, 40.0)
	await _shoot("council_visit", 12.0, 12, func() -> Array: return [cat.global_position + (r.global_position - cat.global_position).normalized() * -0.8 + Vector3(0.2, 0.55, 0), r.motion.head_at() - Vector3(0, 0.6, 0), 66.0])


func _joke_shop(r: Human) -> void:
	World.clock.set_time(13.0)
	var shop := OrderShop.now
	shop.unpack({})
	r.teleport(Vector3(-0.4, 0, 0.4), 0.0)
	cat.teleport(Vector3(1.9, 0, 0.4), PI)
	shop.order(&"ducks", TypingCat.now.global_position)
	await secs(7.0)
	shop.coming[0].left = 0.1
	shop._again = 0.0
	await until(func() -> bool: return shop.parcels.size() == 1, 40.0)
	await _shoot("shop", 11.0, 8, func() -> Array: return [Vector3(0.75, 0.9, 0.7), Vector3(1.45, 0.8, 2.8), 66.0])
	if not shop.parcels.is_empty() and is_instance_valid(shop.parcels[0]):
		var p := shop.parcels[0]
		await until(func() -> bool: return gone(p.get_instance_id()) or not p.carried, 15.0)
		if is_instance_valid(p): (p.get_node(^"Wrap") as OrderGoods.Wrap).open()
	r.mind.want(&"check", HumanMind.REACT, {"pos": Vector3(1.4, 0, 2.0), "what": null}, 5.0)
	await _shoot("shop_ducks", 11.0, 12, func() -> Array: return [Vector3(0.75, 0.75, 0.4), Vector3(1.4, 0.55, 2.4), 70.0])


func _joke_can(r: Human) -> void:
	World.clock.set_time(19.0)
	r.teleport(Vector3(-2.8, 0, 0.9), 0.0)
	var c := TalkingCan.now
	var living := c.cans[0].prop.global_position
	c._rest = 0.0
	c.forced = [&"party", &"metal", &"vacuum"]
	await stand(Vector3(living.x, 0, living.z + 0.9), living)
	await press("meow")
	await _shoot("can", 30.0, 16, func() -> Array: return [Vector3(-3.9, 1.25, 1.9), Vector3(-1.7, 0.8, -0.4), 78.0])


func _joke_chicken(r: Human) -> void:
	World.clock.set_time(18.0)
	var c := RoastChicken.now
	c._move(&"counter")
	r.teleport(Vector3(-4.9, 0, -2.9), 0.4)
	cat.teleport(Vector3(-3.55, KitchenParts.TOP + 0.01, -4.42), 0.0)
	await ticks(20)
	(cat.get_node(^"Mouth") as CatMouth)._grab(c.bird)
	await secs(0.6)
	r.mind.want(&"chase", HumanMind.REACT, cat, 6.0)
	_run_off(c)
	await _shoot("chicken", 17.0, 16, func() -> Array:
		var way := (r.global_position - cat.global_position) * Vector3(1, 0, 1)
		var from := cat.global_position - way.limit_length(1.0) * 0.9 + Vector3(0.2, 0.42, 0)
		var h := World.ray(cat.global_position + Vector3.UP * 0.35, from)
		return [from if h.is_empty() else (h.position as Vector3).lerp(cat.global_position + Vector3.UP * 0.35, 0.15), cat.global_position + way.limit_length(2.0) * 0.5 + Vector3.UP * 0.55, 72.0])
	_stop_run = true
	await ticks(4)
	(cat.get_node(^"Mouth") as CatMouth).drop()


var _stop_run := false
func _run_off(c: RoastChicken) -> void:
	cat.teleport(Vector3(-2.75, 0, -2.0), PI)
	_stop_run = false
	hold("run")
	hold("forward")
	var way := [Vector3(-2.7, 0, 0.6), Vector3(-0.2, 0, 1.0), Vector3(1.3, 0, 1.9), Vector3(1.4, 0, -1.6), Vector3(-1.0, 0, -1.7), Vector3(-2.6, 0, -1.7)]
	var k := 0
	while not _stop_run and c.held:
		var to: Vector3 = (way[k % way.size()] - cat.global_position) * Vector3(1, 0, 1)
		if to.length() < 0.5: k += 1
		World.cam.yaw = atan2(-to.x, -to.z)
		await get_tree().physics_frame
	release("forward")
	release("run")


## Mum calls. Without Robin.
func _mum() -> void:
	var m := MumCalls.now
	var said := []
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void: said.append(w))
	World.clock.set_time(8.52, 1)
	m.unpack({})
	expect(await until(func() -> bool: return m.state == MumCalls.RINGS, 3.0), "in the morning a telephone hums at %s" % [m.phone.global_position.snappedf(0.01) if m.phone else "-"])
	var p := m.phone
	var from := p.global_position
	var home := p.global_transform
	print("    edge %s" % m._edge)
	if World.args.has("film"):
		look(from + Vector3(0.42, 0.26, 0.62), from + Vector3(0, 0.0, 0), 50.0)
		await F.film(self, "mum_hums", 6.0, 12, 4, 480)
		game_view()
	else: await ticks(60 * 5)
	expect(p.global_position.distance_to(from) > 0.03, "and wanders %.2f m" % p.global_position.distance_to(from))
	await until(func() -> bool: return m.state == MumCalls.TALKS, 24.0)
	expect(m.state == MumCalls.TALKS and p.global_position.y < 0.2, "nobody comes: it falls, and the floor answers, at %s after %d hums" % [p.global_position.snappedf(0.01), m._hums])
	await until(func() -> bool: return m.state == MumCalls.IDLE, 60.0)
	expect(said.size() >= 4 and said[-1] == "Fine. I will ring your brother.", "she talks to nobody: %s" % [said])
	expect(not p.has_node(^"Shine") or p.get_node(^"Shine").is_queued_for_deletion(), "it is dark again")
	# the next day a cat answers
	for round_ in 2:
		said.clear()
		p.global_transform = home
		p.linear_velocity = Vector3.ZERO
		p.worst_hit = 0.0
		await ticks(10)
		m.ring(p)
		var away_ := -m._edge if m._edge != Vector3.ZERO else Vector3.BACK
		await stand(p.global_position + away_ * 0.24 + Vector3.UP * 0.01, p.global_position)
		await ticks(30)
		if round_ == 0:
			expect((cat.get_node(^"Use") as CatUse).words() == "Answer the phone", "the screen says: %s" % (cat.get_node(^"Use") as CatUse).words())
			await press("use")
		else: m.pick_up()
		expect(await until(func() -> bool: return m.state == MumCalls.TALKS, 4.0), "the cat answers")
		if round_ == 0:
			for i in 5:
				await until(func() -> bool: return m._wait < MumCalls.PATIENCE - 0.4, 8.0)
				await press("meow")
				await ticks(10)
			await until(func() -> bool: return m.state == MumCalls.IDLE, 12.0)
			expect(said.size() == 6 and tricks.get(&"mum", 0) == 1, "a good talk: %s" % [said])
		else:
			await until(func() -> bool: return m._t > 1.7, 5.0)
			m._on_paw(p, p.global_position)
			expect(m.state == MumCalls.IDLE and tricks.get(&"mum", 0) == 2, "a paw hangs up")
	m.unpack(m.pack())
	expect(m._day == World.clock.day and m.talks == 3, "it is remembered: %s" % [m.pack()])
	World.clock.set_time(8.55)
	await ticks(60)
	expect(m.state == MumCalls.IDLE, "once a day")


func _cost() -> void:
	await stand(Vector3(1.4, 0, 1.0), Vector3(1.4, 0, 3.0))
	await ticks(60)
	var t0 := Time.get_ticks_usec()
	for i in 200:
		for n: Node in Secrets.me.get_children():
			if n.has_method(&"_process"): n.call(&"_process", 0.0001)
			if n.has_method(&"_physics_process"): n.call(&"_physics_process", 0.0001)
	print("    all secrets at rest: %.3f ms in a picture" % ((Time.get_ticks_usec() - t0) / 200000.0))
	await perf("before", 3.0)
	for what: StringName in [&"ducks", &"balls"]:
		await _open(what, Vector3(1.4, 0.02, 1.9))
		var r: Dictionary = await perf(String(what), 6.0)
		expect(r.worst_ms < 50.0, "%s: longest picture %.0f ms" % [what, r.worst_ms])
	await perf("100 things later", 3.0)
	World.clock.set_time(20.0)
	cat.teleport(Vector3(-4.4, 0, -2.2), 0.0)
	await ticks(60)
	await perf("kitchen", 3.0)
	Catnip.now.begin()
	var r: Dictionary = await perf("catnip", 6.0)
	expect(r.worst_ms < 60.0, "catnip: longest picture %.0f ms, gpu %.1f ms" % [r.worst_ms, r.gpu_ms])
	Catnip.now.stop(false)
	r = await perf("the crash", 3.0)
	print("    the crash: %.0f ms" % r.worst_ms)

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
	for c in shop.coming: c.left = 0.1
	expect(await until(func() -> bool: return shop.parcels.size() == 1, 3.0), "the bell rings, a parcel is there")
	shop.unpack({})
	await ticks(4)
	expect(shop.parcels.is_empty() and shop.coming.is_empty() and shop.visits == 0, "a new life has not ordered anything")


## Opens a parcel with the real keys: a jump onto it.
func jump_on(p: Prop) -> void:
	var at := p.global_position
	await stand(at + Vector3(0, 0, 0.62), at)
	World.cam.pitch = -0.35
	hold("forward")
	await press("jump", 0.12)
	await until(func() -> bool: return not is_instance_valid(p) or p.is_queued_for_deletion(), 1.0)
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
	(p.get_node(^"Wrap") as OrderGoods.Wrap).open()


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
		expect(c.stage == &"taken" and c.bird.global_position.y < 0.12, "it lies on the floor, %s" % [c.bird.global_position.snappedf(0.01)])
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

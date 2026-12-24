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
	if _last > 0: worst = maxf(worst, (t - _last) / 1000.0)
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
			look(at + Vector3(-1.3, 0.55, 1.5), at + Vector3(0, 0.45, 0), 62.0)
			await F.film(self, "ducks", 3.4, 12, 4, 480)
			game_view()
		await ticks(60 * 5)
		var ducks := g.things.filter(func(q: Prop) -> bool: return q.kind == &"rubber_duck")
		expect(ducks.size() == 39, "%d ducks, %d squeaks, longest picture %.0f ms" % [ducks.size(), g.squeaks, worst])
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

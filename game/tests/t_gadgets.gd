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
	expect(b.swept > 0, "it sweeps the table (%d things)" % b.swept)
	if cat.holding: await press("mouth")

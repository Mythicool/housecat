extends CatBench
## Its own time and space: can rooms carry camera gallop shelf light robin save cost
##   TAG=g11 bash tools/gd.sh 150 --resolution 320x180 -- --auto=t_hours --mods=core,gen,house,props,cat,human,sim,goat --mind --only=can,rooms

var cat: Cat
var can: OpenCan
var three: ThreeOClock
var tricks := {}
var said: Array[String] = []
var heard := {}
var hoofs := 0


func go() -> void:
	cat = World.cat as Cat
	can = Hours.me.can
	three = Hours.me.three
	World.set_state(&"playing")
	(World.sim as Sim).begin_life()
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks[id] = int(tricks.get(id, 0)) + 1)
	Bus.human_said.connect(func(words: String, _m: StringName, _p: Vector3) -> void: said.append(words))
	Bus.noise.connect(func(_p: Vector3, _l: float, k: StringName, _s: Node) -> void: heard[k] = int(heard.get(k, 0)) + 1)
	if robin(): robin().mind.has_day = false
	if Cucumber.now: Cucumber.now.process_mode = Node.PROCESS_MODE_DISABLED
	World.clock.set_time(14.2)
	World.clock.running = true
	await secs(0.5)
	for part: String in World.arg("only", "can,rooms,carry,camera,gallop,shelf,light,robin,save").split(","):
		tricks.clear()
		heard.clear()
		said.clear()
		three.stop()
		can.stop()
		can.rest = 0.0
		print(" ", part)
		await call(StringName("_" + part))


func robin() -> Human: return World.human as Human


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


func until(test: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


func stand(at: Vector3, yaw := 0.0) -> void:
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	await ticks(15)


## The can in the kitchen, or one that is put somewhere.
func tuna() -> Prop: return FoodCan.all[0].prop


func hit(p: Prop) -> void:
	p.touch(&"cat")
	Bus.noise.emit(p.global_position, 0.3, &"fall", p)
	await ticks(3)


func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()


const BED := Vector3(3.6, 0.0, 2.2)


# =====================================================================  the can

func _can() -> void:
	await stand(BED)
	press("meow")
	await ticks(40)
	expect(cat.global_position.distance_to(BED) < 0.4 and can.warps == 0, "without a can a meow is a meow")
	await hit(tuna())
	expect(can.left > 3.5, "a can that was hit is an offer, %.1f s" % can.left)
	press("meow")
	await ticks(6)
	expect(can.going >= 0.0 and can.ghost.visible, "the cat is gone at once and its fur hangs in the air")
	await ticks(20)
	var far := cat.global_position.distance_to(tuna().global_position)
	expect(can.warps == 1 and far < 1.0, "it is beside the can, %.2f m" % far)
	expect(cat.global_position.y > 0.7, "on the counter, %.2f m high" % cat.global_position.y)
	var to := tuna().global_position - cat.global_position
	expect(cat.ahead().dot(Vector3(to.x, 0, to.z).normalized()) > 0.8, "and stares at it")
	expect(tricks.get(&"quantum", 0) == 1, "a trick")
	await stand(BED)
	await hit(tuna())
	press("jump")
	await ticks(40)
	expect(can.warps == 1, "not again within 15 s")
	can.rest = 0.0
	await stand(BED)
	await hit(tuna())
	press("jump")
	await ticks(40)
	expect(can.warps == 2, "jump does it too")
	can.rest = 0.0
	await stand(BED)
	await hit(tuna())
	await secs(4.3)
	press("meow")
	await ticks(40)
	expect(can.warps == 2, "after four seconds the chance is over")
	await stand(tuna().global_position + Vector3(0.9, -0.85, 0.75))
	await hit(tuna())
	await stand(BED)
	press("jump")
	await ticks(40)
	expect(can.warps == 2, "who has hit it with his own paw and runs away may jump")
	press("meow")
	await ticks(40)
	expect(can.warps == 3, "and is brought back by a meow")
	can.rest = 0.0
	tuna().touch(&"human")
	Bus.noise.emit(tuna().global_position, 0.3, &"fall", tuna())
	await ticks(3)
	expect(can.left <= 0.0, "a can that Robin has moved is no offer")


func _rooms() -> void:
	var p := tuna()
	var home := p.global_transform
	p.freeze = true
	for to: Array in [["counter", home.origin], ["living floor", Vector3(-2.2, 0.0, 1.6)], ["bedroom", Vector3(3.4, 0.0, 2.6)], ["utility", Vector3(-0.6, 0.0, -3.6)]]:
		p.global_position = to[1]
		var n := 0
		var bad := []
		for r: StringName in Plan.ROOMS:
			var c := Plan.center(r)
			var h := cat.ray(Vector3(c.x, 1.2, c.z), Vector3(c.x, -0.1, c.z))
			if h.is_empty(): continue
			await stand(h.position + Vector3.UP * 0.01)
			if cat.global_position.distance_to(p.global_position) < OpenCan.NEAR: continue
			can.rest = 0.0
			await hit(p)
			press("meow")
			await ticks(24)
			n += 1
			var core := PhysicsShapeQueryParameters3D.new()
			var s := SphereShape3D.new()
			s.radius = 0.04
			core.shape = s
			core.collision_mask = World.SOLID
			core.transform.origin = cat.global_position + Vector3.UP * 0.12
			if cat.global_position.distance_to(p.global_position) > 1.45 or not cat.space.intersect_shape(core, 1).is_empty() or cat.mode != Cat.Mode.GROUND: bad.append([r, cat.global_position.snappedf(0.01), cat.mode])
		expect(n >= 5 and bad.is_empty(), "to the can on the %s from %d rooms %s" % [to[0], n, bad])
	p.global_position = Vector3(0, 30, 0)
	await stand(BED)
	can.rest = 0.0
	await hit(p)
	press("meow")
	await ticks(30)
	expect(cat.global_position.distance_to(BED) < 0.5 and cat.visible, "no room beside the can: nothing happens")
	p.global_transform = home


func _carry() -> void:
	var run: TrickRun = Tricks.me.run if Tricks.me else null
	await stand(BED)
	var toy: Prop = null
	for q in Props.all: if q.can_carry and q.kind == &"toy_mouse": toy = q
	if toy == null: for q in Props.all: if q.can_carry and not q.carried: toy = q
	toy.global_position = cat.global_position + cat.ahead() * 0.26 + Vector3.UP * 0.02
	(cat.get_node(^"Mouth") as CatMouth).take(toy)
	await until(func() -> bool: return cat.holding == toy, 2.0)
	expect(cat.holding == toy, "something is in the mouth: %s" % toy.kind)
	var fur: Variant = Charms.me.all[&"static"]
	fur.use({"reach": 3.0, "most": 5})
	var stuck: Array = fur.stuck.map(func(s: Variant) -> Prop: return s.p)
	await ticks(50)
	Bus.trick.emit(&"flip", "Backflip", 40, cat.global_position)
	can.rest = 0.0
	await hit(tuna())
	press("meow")
	var good := await until(func() -> bool: return can.warps > 0 and can.going < 0.0 and flat(cat.global_position, tuna().global_position) < 1.0, 1.0)
	expect(good and cat.holding == toy and toy.global_position.distance_to(cat.global_position) < 0.6, "it comes along in the mouth")
	expect(toy.room == Props.room_of(toy.global_position), "and is in its new room: %s" % toy.room)
	var here := stuck.filter(func(p: Prop) -> bool: return is_instance_valid(p) and p.global_position.distance_to(cat.global_position) < 0.9 and p.room == Props.room_of(p.global_position))
	for p: Prop in stuck: if not p in here: print("    ", p.kind, " ", p.global_position.snappedf(0.01), " ", p.room, " ", Props.room_of(p.global_position), " ", p.claimed_by)
	expect(not stuck.is_empty() and here.size() == stuck.size(), "so does the fur: %d of %d" % [here.size(), stuck.size()])
	if run: expect(run.has(&"flip") and run.has(&"quantum"), "one run in two rooms")
	expect(fur.on, "and it does not go off at once")
	fur.zap(&"key")
	(cat.get_node(^"Mouth") as CatMouth).drop()
	Bus.spells_end.emit(&"paused")
	for how: String in ["chair", "limp", "float", "flight"]:
		await stand(BED)
		match how:
			"chair":
				cat.teleport(SwivelChair.now.global_position + Vector3.UP * 0.8)
				cat.ride(SwivelChair.now, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
			"limp": cat.flop()
			"float": cat.float_on({"who": &"test", "kind": &"free"})
			"flight": cat.launch(Vector3(0, 6, 0), &"sofa")
		await ticks(10)
		var was := cat.mode
		can.rest = 0.0
		await hit(tuna())
		press("meow")
		await ticks(22)
		var near := cat.global_position.distance_to(tuna().global_position)
		await ticks(30)
		expect(was != Cat.Mode.GROUND and near < 1.0 and cat.mode == Cat.Mode.GROUND, "out of %s, %.2f m, mode %d" % [how, near, cat.mode])
	await stand(BED)
	can.rest = 0.0
	await hit(tuna())
	press("meow")
	await ticks(5)
	Bus.spells_end.emit(&"paused")
	await ticks(20)
	var body: Node3D = cat.get_meta("body")
	expect(cat.global_position.distance_to(BED) < 0.5 and body.visible and cat.is_physics_processing(), "broken off while it was nowhere: it stands where it was")


func _camera() -> void:
	for to: Vector3 in [tuna().global_position]:
		await stand(BED)
		can.rest = 0.0
		await hit(tuna())
		var old := World.cam.global_position
		press("meow")
		var through := 0
		for i in 60:
			await get_tree().process_frame
			var q := World.cam.global_position
			if q.distance_to(old) > 0.6 and q.distance_to(cat.global_position) > 2.0: through += 1
		expect(through == 0, "the picture cuts, it does not fly (%d pictures between)" % through)
		var e := World.cam.global_position
		expect(World.ray(e, cat.global_position + Vector3.UP * 0.15).is_empty(), "the cat is in the picture, the eye is %.2f m away" % e.distance_to(cat.global_position))
		expect(World.cam.is_position_in_frustum(tuna().global_position), "and so is the can")


# =====================================================================  three in the morning

func clock_prop() -> Prop:
	for p in Props.all: if p.kind == &"alarm_clock": return p
	return null


func paw_hits(p: Prop, n: int) -> void:
	for i in n:
		(cat.get_node(^"Paw") as CatPaw).swatted.emit(p, p.global_position)
		await ticks(20)


## Up and down in the living room, as fast as it can.
func gallop(seconds: float, from := Vector3(-5.6, 0, 1.2), yaw := -PI * 0.5) -> void:
	await stand(from, yaw)
	hold("run")
	var t := 0.0
	while t < seconds:
		var way := 1.0 if int(t / 1.1) % 2 == 0 else -1.0
		World.cam.yaw = yaw if way > 0.0 else yaw + PI
		hold("forward")
		await get_tree().physics_frame
		t += 1.0 / 60.0
	release("forward")
	release("run")


func _gallop() -> void:
	var steps := func(_b: int, _s: float) -> void: if absf(cat.speed) > 2.7: hoofs += 1
	cat.stepped.connect(steps)
	await gallop(2.0)
	expect(not heard.has(&"hoof"), "by day a cat runs without a sound")
	await paw_hits(clock_prop(), 2)
	expect(not three.on, "two hits are not enough")
	await secs(10.2)
	await paw_hits(clock_prop(), 2)
	expect(not three.on, "nor two and two with ten seconds between")
	await paw_hits(clock_prop(), 1)
	expect(three.on, "three hits: it is three in the morning")
	await secs(1.0)
	expect(cat.energy_burst >= 1.0, "the zoomies are ready")
	hoofs = 0
	await gallop(2.5)
	expect(hoofs > 8 and int(heard.get(&"hoof", 0)) >= 2, "every step is a hoof: %d steps, %d noises" % [hoofs, heard.get(&"hoof", 0)])
	cat.energy_burst = 0.0
	cat.zooming = false
	await secs(12.4)
	expect(cat.energy_burst >= 1.0, "and they are back after 12 s: %.2f" % cat.energy_burst)
	three.stop()
	cat.stepped.disconnect(steps)
	var clocks := Props.all.filter(func(p: Prop) -> bool: return p.kind == &"alarm_clock")
	for p: Prop in clocks:
		p.touch(&"cat")
		Bus.prop_fell.emit(p, 3.0, true)
	expect(clocks.size() == 2 and three.on, "two clocks on the floor do it too")
	three.stop()
	World.clock.set_time(2.98, 2)
	expect(await until(func() -> bool: return three.on, 20.0), "and the real hour")
	robin().sleep(true)
	await secs(2.5)
	expect(robin().mind.scene == null or robin().mind.scene.id != &"hours_three", "a cat that sits still wakes nobody")
	robin().sleep(false)
	three.stop()
	World.clock.set_time(14.2, 2)


## Things on the living room shelves that are not where they belong any more.
func _shelf() -> void:
	for night: bool in [false, true]:
		tricks.clear()
		three.walk.hops = 0
		if night:
			three.start(&"test")
			await secs(1.0)
		var fell := [0]
		var count := func(_p: Node, _s: float, _c: bool) -> void: fell[0] += 1
		Bus.prop_fell.connect(count)
		await gallop(9.0, Vector3(-5.2, 0, 3.4) if not World.args.has("from") else BED, -PI * 0.5)
		await secs(1.5)
		Bus.prop_fell.disconnect(count)
		print("    %s: %d hops, %d things fell, %d tricks" % ["night" if night else "day", three.walk.hops, fell[0], tricks.get(&"gallop", 0)])
		if night: expect(fell[0] >= 3 and tricks.get(&"gallop", 0) >= 3 and int(tricks.get(&"gallop", 0)) <= three.walk.fallen, "at three things walk over the edge, each one counts once")
		else: expect(three.walk.hops == 0, "by day nothing walks")
	three.stop()


func _light() -> void:
	var before: float = World.clock.hour
	three.start(&"test")
	await secs(1.8)
	expect(World.light.has_mood(&"hours"), "the light is blue")
	expect(absf(fmod(LivingClock.shown(), 12.0) - 3.0) < 0.01, "the clocks show three: %.2f" % fmod(LivingClock.shown(), 12.0))
	expect(World.clock.hour > before and World.clock.hour < before + 0.2, "the real clock goes on: %.3f, %.3f" % [before, World.clock.hour])
	if World.args.has("film"): await snap("three")
	three.left = 0.05
	await secs(1.6)
	expect(not three.on and not World.light.has_mood(&"hours") and not World.light.has_mood(&"hours_dark"), "after three minutes the light is as before")
	expect(absf(LivingClock.shown() - World.clock.hour) < 0.001, "and the clocks are right")


func _robin() -> void:
	var h := robin()
	h.teleport(Vector3(-3.0, 0, -2.6), 0.0)
	h.body.wear("day")
	h.mind._wear = "day"
	await stand(Vector3(-2.2, 0, 1.6))
	three.start(&"test")
	await secs(1.0)
	expect(h.body.outfit == "pyjama" and h.fall.lucky, "Robin wears pyjamas and slips on everything")
	expect(await until(func() -> bool: return said.any(func(w: String) -> bool: return w.contains("THR")), 25.0), "and comes to say what time it is: %s" % [said])
	expect(three._pillow.visible, "with a pillow")
	three.stop()
	expect(h.body.outfit == "day" and not h.fall.lucky and not three._pillow.visible, "afterwards everything is as before")
	await secs(3.0)
	said.clear()
	h.mind._cancel()
	h.stop()
	h.teleport(Vector3(-3.32, 0, -3.6), 0.0)
	await stand(BED)
	can.rest = 0.0
	h.mind.want(&"hours_can", HumanMind.SMALL, null, 5.0)
	expect(await until(func() -> bool: return can.left > 0.0 and can.by == &"human", 25.0), "Robin opens a can")
	press("meow")
	expect(await until(func() -> bool: return h.mind.scene != null and h.mind.scene.id == &"hours_there", 6.0), "finds a cat beside it")
	expect(await until(func() -> bool: return FoodCan.all.all(func(f: FoodCan) -> bool: return f.how_open < 0.02), 16.0), "and closes it again")
	print("    ", said)
	expect(said.any(func(w: String) -> bool: return w.contains("BEDROOM")), "knows where it was")


func _save() -> void:
	var sim := World.sim as Sim
	for why: String in ["save", "pause", "sleep", "carried", "bath_day"]:
		await stand(Vector3(-2.2, 0, 1.6))
		three.start(&"test")
		await hit(tuna())
		await secs(1.0)
		expect(three.on and LivingClock.pretend >= 0.0, "on, then %s" % why)
		match why:
			"save": sim._unpack(JSON.parse_string(JSON.stringify(sim._pack())))
			"pause":
				World.set_state(&"paused")
				await wait(3)
				World.set_state(&"playing")
			"sleep": Bus.spells_end.emit(&"sleep")
			"carried": robin().hands.lift_cat()
			"bath_day": sim.director.start(&"bath_day", 0.1)
		await secs(1.6)
		if why == "carried": robin().hands.free_cat()
		if why == "bath_day": sim.director.running.clear()
		expect(not three.on and can.left <= 0.0 and not World.light.has_mood(&"hours") and LivingClock.pretend < 0.0 and not robin().fall.lucky, "nothing is left of it")
	expect(not JSON.stringify(sim._pack()).contains("\"on\":true"), "and nothing is in the file")


## The script of one tick at its worst, and on average while the cat gallops.
func _cost() -> void:
	three.start(&"test")
	await secs(1.2)
	var worst := 0
	var sum := 0
	var n := 0
	await stand(Vector3(-5.2, 0, 3.4))
	for i in 240:
		cat.global_position.x = -5.2 + 3.0 * absf(sin(i * 0.02))
		var t0 := Time.get_ticks_usec()
		three.walk.look(cat)
		if i % 6 == 0: three.walk.beat(cat, three._time)
		var t := Time.get_ticks_usec() - t0
		worst = maxi(worst, t)
		sum += t
		n += 1
		await get_tree().physics_frame
	print("    shelves: %.3f ms on average, %.3f at most" % [sum / 1000.0 / n, worst / 1000.0])
	expect(sum / 1000.0 / n < 0.5, "the shelves cost less than half a millisecond")
	three.stop()
	var t1 := Time.get_ticks_usec()
	for i in 20: can.place_by(tuna())
	print("    a place beside the can: %.2f ms" % ((Time.get_ticks_usec() - t1) / 20000.0))

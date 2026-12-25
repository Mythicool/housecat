extends Bench
## H6: the porch behind the glass door. Every part stands on its own and takes less than a minute of the game, so they run side by side:
##   bash tools/side.sh <<< "x1 150 --auto=t_porch --mods=core,gen,house,props,cat,human,sim,goat --mind --only=door"
## --only=door,glass,latch,bite,snow,hop,dive,mole,ball,burst,wall,robin,coat,shovel,roof,lost,night,reset,cost

const ALL := "door,glass,latch,bite,snow,hop,dive,mole,ball,burst,wall,robin,coat,shovel,roof,lost,night,reset,cost"
const HEAP := Vector3(-3.72, 0.86, 8.25)

var cat: Cat
var bot: CatBot
var porch: Porch
var human: Human
var clock := 0.0
var tricks: Array[StringName] = []
var did: Array[StringName] = []
var said: Array[String] = []


func _physics_process(delta: float) -> void: clock += delta


func go() -> void:
	cat = World.cat as Cat
	porch = Porch.now
	human = World.human as Human
	if not expect(cat != null and porch != null and porch.door != null and porch.ball != null and porch.mole != null and porch.cat_in != null, "the porch is there, with a door, a cat in the snow, a mole and a ball"): return
	bot = CatBot.new(self)
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks.append(id))
	Bus.cat_did.connect(func(what: StringName, _on: Node) -> void: did.append(what))
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	World.set_state(&"playing")
	if World.sim: (World.sim as Sim).begin_life()
	await secs(0.3)
	for part: String in World.arg("only", ALL).split(","):
		await clean()
		tricks.clear()
		did.clear()
		said.clear()
		var t := clock
		print(" ", part)
		await call(StringName("_" + part))
		print("     %s took %.1f s of the game, tick %d usec" % [part, clock - t, porch.cost_usec])
	await clean()


func until(test: Callable, seconds := 3.0) -> bool:
	var end := clock + seconds
	while clock < end:
		if test.call(): return true
		await get_tree().physics_frame
	return bool(test.call())


func duration(seconds: float) -> void:
	var end := clock + seconds
	while clock < end: await get_tree().physics_frame


func tap(action: String) -> void:
	hold(action)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	release(action)
	await get_tree().process_frame


## Robin stands in the office and thinks of nothing.
func calm(at := Vector3(4.0, 0.0, -3.2)) -> void:
	if human == null: return
	if human.mind:
		human.mind.set_physics_process(false)
		human.mind._cancel()
		human.mind._wants.clear()
	human.sleep(false)
	human.stop()
	human.stop_play()
	human.teleport(at, 0.0)


func clean() -> void:
	bot.let_go_all()
	Engine.time_scale = 1.0
	calm()
	porch.reset()
	World.clock.hour = 11.0
	stand(Vector3(-3.6, 0.02, 3.4), PI)
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 1.0)
	await duration(0.3)


func stand(at: Vector3, yaw := 0.0) -> void:
	bot.let_go_all()
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	World.cam.pitch = 0.2


func has_said(list: Array) -> bool:
	for l: Array in list: if said.has(MindWords.heard(l[0])): return true
	return false


# =====================================================================  the door

func _door() -> void:
	var d := porch.door
	calm(Vector3(-4.6, 0.0, 1.6))
	human.mind.set_physics_process(true)
	stand(Vector3(-3.42, 0.02, 4.50), PI)
	await duration(0.4)
	cat.meow(&"demand")
	await duration(0.9)
	expect(d.is_shut() and d.asks == 0, "one meow is only a meow")
	cat.meow(&"demand")
	expect(await until(func() -> bool: return d.asks == 1, 1.0), "two meows before the glass are a question")
	var t := clock
	expect(await until(func() -> bool: return d.leaf.value > PorchDoor.HAND - 0.03, 45.0) and d.opened_by == &"human", "Robin opens it a hand wide (%.2f m, %.1f s, by %s)" % [d.leaf.value, clock - t, d.opened_by])
	expect(await until(func() -> bool: return has_said(PorchDoor.IN_OR_OUT), 4.0), "IN or OUT? %s" % [said])
	expect(d._drift.emitting, "snow blows in")
	# the cat does not know
	expect(await until(func() -> bool: return has_said(PorchDoor.DECIDE), 14.0), "it takes too long %s" % [said])
	expect(await bot.go(Vector3(-3.42, 0.0, 5.75), 0.12), "a cat fits through a hand wide gap, it stands at %s" % cat.global_position.snappedf(0.01))
	expect(d.passes == 1 and did.has(&"porch_out"), "it is out")
	expect(await until(func() -> bool: return d.is_shut(), 25.0), "behind the cat it is shut (%.2f)" % d.leaf.value)
	expect(has_said(PorchDoor.STREET), "and everybody knows why %s" % [said])


func _glass() -> void:
	var d := porch.door
	calm(Vector3(-4.6, 0.0, 1.6))
	human.mind.set_physics_process(true)
	stand(Vector3(-3.45, -0.05, 5.62), 0.0)
	await duration(0.6)
	var use := cat.get_node("Use") as CatUse
	expect(use.words() == "In, please", "the key says: %s" % use.words())
	var before := d.asks
	await tap("use")
	expect(await until(func() -> bool: return d.asks == before + 1, 3.0), "a paw at the glass asks")
	expect(await until(func() -> bool: return d.leaf.value > PorchDoor.HAND - 0.03, 45.0) and d.opened_by == &"human", "Robin opens (%s)" % d.opened_by)
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND and not cat.is_busy(), 3.0)
	expect(await bot.go(Vector3(-3.42, 0.0, 4.40), 0.15), "the cat comes in, it stands at %s" % cat.global_position.snappedf(0.01))
	expect(await until(func() -> bool: return d.is_shut(), 25.0), "and it is shut again")
	expect(has_said(PorchDoor.BACK), "words for a cat that was out: %s" % [said])


## Nobody comes: nobody is ever locked out.
func _latch() -> void:
	var d := porch.door
	human.sleep(true)
	stand(Vector3(-3.45, -0.05, 5.62), 0.0)
	await duration(0.4)
	d.ask(cat)
	var t := clock
	expect(await until(func() -> bool: return d.leaf.value > 0.2, 12.0) and d.opened_by == &"latch", "the latch gives way after %.1f s" % (clock - t))
	expect(await bot.go(Vector3(-3.42, 0.0, 4.40), 0.15), "the cat is in")
	expect(await until(func() -> bool: return cat.global_position.z < 4.6, 2.0) and d.passes >= 1, "and nobody was needed")


## Teeth in the edge of the door, and backwards.
func _bite() -> void:
	var d := porch.door
	d.leaf.place(0.14)
	stand(Vector3(-3.55, 0.02, 4.90), PI)
	await duration(0.3)
	var from := d.leaf.value
	hold("mouth")
	var bites := await until(func() -> bool: return cat.bite != null and cat.bite.what == d.leaf, 1.2)
	expect(bites, "the teeth hold %s" % (cat.bite.what if cat.bite else "nothing"))
	hold("right")                                         # the view looks out, so right is towards the fixed half
	await duration(2.4)
	release("right")
	release("mouth")
	expect(d.leaf.value > from + 0.25, "it pulls the door from %.2f to %.2f m" % [from, d.leaf.value])


# =====================================================================  snow

func _snow() -> void:
	var f := porch.field
	stand(Vector3(-5.6, 0.0, 5.9), PI)
	await duration(0.5)
	var p := cat.global_position
	var before := f.deep_at(Vector3(-5.6, 0.0, 7.0))
	expect(p.y < f.top_at(p + Vector3(0, 0, 0.35)) - 0.08, "the paws are %.2f m below the snow before the cat" % (f.top_at(p + Vector3(0, 0, 0.35)) - p.y))
	hold("forward")
	await duration(1.2)
	var speed := cat.velocity.length()
	expect(await until(func() -> bool: return cat.global_position.z > 7.6, 6.0), "it wades on, %s" % cat.global_position.snappedf(0.01))
	release("forward")
	var after := f.deep_at(Vector3(-5.6, 0.0, 7.0))
	expect(before > 0.12 and after < before * 0.35, "a trench: %.3f m of snow before, %.3f after" % [before, after])
	expect(speed < 0.9 and speed > 0.15, "deep snow is slow: %.2f m/s" % speed)
	expect(f.deep_at(Vector3(-5.25, 0.0, 7.0)) > before * 0.85, "beside the trench nothing is pressed (%.3f)" % f.deep_at(Vector3(-5.25, 0.0, 7.0)))
	await duration(2.0)
	expect(absf(f.deep_at(Vector3(-5.6, 0.0, 7.0)) - after) < 0.002, "the trench stays")
	expect(porch.cat_in.coat > 0.03, "snow on the fur %.2f" % porch.cat_in.coat)
	# back through the trench it is faster
	stand(Vector3(-5.6, 0.0, 7.5), 0.0)
	hold("forward")
	await duration(0.9)
	expect(cat.velocity.length() > speed * 1.25, "in the trench it goes faster: %.2f m/s" % cat.velocity.length())
	release("forward")
	for i in 5:
		if porch.cat_in.paws_shaken > 0: break
		stand(Vector3(-6.0 + i * 0.35, 0.0, 6.2), PI)
		await bot.go(Vector3(-6.0 + i * 0.35, 0.0, 7.7), 0.15)
	expect(porch.cat_in.paws_shaken > 0 and did.has(&"shake_paw"), "a paw is shaken now and then (%d)" % porch.cat_in.paws_shaken)
	# new snow
	f.fill(0.5)
	await duration(1.5)
	expect(f.deep_at(Vector3(-5.6, 0.0, 7.0)) > after + 0.04, "new snow fills the trench: %.3f" % f.deep_at(Vector3(-5.6, 0.0, 7.0)))


func _hop() -> void:
	stand(Vector3(-5.4, 0.0, 5.8), PI)
	var before := porch.cat_in.hops
	hold("run")
	hold("forward")
	var high := -1.0
	var t := clock
	while clock < t + 1.6:
		high = maxf(high, cat.global_position.y)
		await get_tree().physics_frame
	bot.let_go_all()
	expect(porch.cat_in.hops - before >= 2, "in bows: %d" % (porch.cat_in.hops - before))
	expect(high > 0.03 and high < 0.8, "the paws come out of the snow (%.2f)" % high)
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 1.0)
	expect(absf(cat.global_position.y - Porch.floor_at(cat.global_position.x, cat.global_position.z)) < 0.05, "and it stands on the ground again")


func _dive() -> void:
	stand(Vector3(-5.5, 0.0, 6.0), PI)
	await duration(0.3)
	cat.leap.pounce(Vector3(-5.35, 0.05, 7.1), null)
	expect(await until(func() -> bool: return porch.cat_in.dive > 0.0, 1.5), "head first into the snow")
	expect(tricks.has(&"snow_dive"), "that is worth something %s" % [tricks])
	var m := Toys.motion()
	var s := m.rig.skel
	await duration(0.4)
	var head := s.global_transform * s.get_bone_global_pose(s.find_bone("head")).origin
	var tail := s.global_transform * s.get_bone_global_pose(s.find_bone("tail7")).origin
	expect(head.y < porch.field.top_at(head + cat.ahead() * 0.22) and tail.y > porch.field.top_at(tail - cat.ahead() * 0.2), "the head is under (%.2f), the tail is not (%.2f)" % [head.y, tail.y])
	expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0), "it comes out by itself, mode %d" % cat.mode)
	expect(porch.cat_in.coat > 0.25, "with snow on the face (%.2f)" % porch.cat_in.coat)


func _mole() -> void:
	var m := porch.mole
	stand(Vector3(-5.35, 0.9, 8.86), PI)
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 1.0)
	expect(cat.global_position.y > 0.7, "a cat stands on the rail (%.2f)" % cat.global_position.y)
	hold("forward")
	expect(await until(func() -> bool: return m.on, 3.0), "over the rail it is gone")
	await duration(1.2)
	var s := Toys.motion().rig.skel
	var tail := s.global_transform * s.get_bone_global_pose(s.find_bone("tail7")).origin
	var back := s.global_transform * s.get_bone_global_pose(s.find_bone("spine2")).origin
	expect(tail.y > SnowMole.top(tail) and back.y < SnowMole.top(back), "only the tail looks out (%.2f m, the back is %.2f m below)" % [tail.y - SnowMole.top(tail), SnowMole.top(back) - back.y])
	release("forward")
	await tap("jump")
	expect(await until(func() -> bool: return m.leaps == 1 and not m.on, 1.0), "like a dolphin")
	expect(await until(func() -> bool: return m.on, 2.0), "and in again")
	# it comes home by itself
	expect(await until(func() -> bool: return m.breaches > 0, 25.0), "it swims home")
	expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 5.0) and Porch.beyond(cat.global_position.x, cat.global_position.z) < 0.0, "and lands on the porch: %s" % cat.global_position.snappedf(0.01))
	await duration(0.3)
	expect(tricks.has(&"snow_shark"), "points for the fin %s" % [tricks])
	# from every side
	var bad := []
	for q: Vector3 in [Vector3(-7.2, 0, 6.2), Vector3(-7.6, 0, 8.6), Vector3(-6.4, 0, 9.8), Vector3(-3.8, 0, 9.3), Vector3(-1.8, 0, 7.0), Vector3(-1.4, 0, 9.4)]:
		stand(Vector3(q.x, Garden.height(q.x, q.z) + 0.1, q.z), 0.0)
		if not await until(func() -> bool: return m.on, 1.5):
			bad.append("%s does not begin" % q)
			continue
		await duration(0.6)
		var n := m.breaches
		for i in 3:
			await tap("jump")
			if await until(func() -> bool: return m.breaches > n, 0.6): break
			await until(func() -> bool: return m.on, 2.0)
		if m.breaches == n: await until(func() -> bool: return m.breaches > n, 22.0)
		if not await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 5.0) or Porch.beyond(cat.global_position.x, cat.global_position.z) > 0.0: bad.append("%s ends at %s, mode %d" % [q, cat.global_position.snappedf(0.01), cat.mode])
	expect(bad.is_empty(), "back on the porch from six places %s" % [bad])


# =====================================================================  the ball

func roll(open := PorchDoor.HAND, side := 0.0) -> bool:
	porch.door.leaf.place(open)
	stand(HEAP + Vector3(side, 0.0, 0.0), 0.0)
	await duration(0.35)
	hold("run")
	hold("forward")
	await duration(0.13)
	await tap("flop")
	return await until(func() -> bool: return porch.ball.on, 3.0)


func _ball() -> void:
	var b := porch.ball
	for side: float in [0.0, -0.28, 0.24]:
		tricks.clear()
		await clean()
		expect(await roll(PorchDoor.HAND, side), "a limp cat on the heap becomes a ball (%.2f m beside the middle)" % side)
		var big := 0.0
		var t := clock
		var trace := []
		while b.on and clock < t + 24.0:
			big = maxf(big, b.r)
			if int((clock - t) * 5.0) > trace.size() - 1: trace.append("%.1f %.1f %.2f" % [b.global_position.x, b.global_position.z, b.linear_velocity.length()])
			await get_tree().physics_frame
		expect(big > 0.24, "it grows to %.2f m" % (big * 2.0))
		expect(b.rooms.has(&"living") and b.rooms.has(&"kitchen") and b.gone > 7.0, "%.1f m, through %s, it ends with: %s" % [b.gone, b.rooms.keys(), b.why])
		if not b.rooms.has(&"kitchen"): print("    ", trace)
		expect(tricks.has(&"snowball"), "points %s" % [tricks])
		expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0), "and a cat stands there, mode %d" % cat.mode)
		expect(porch.cat_in.coat > 0.5 and not b.freeze == false, "white (%.2f)" % porch.cat_in.coat)


func _burst() -> void:
	var b := porch.ball
	expect(await roll(0.9), "a ball")
	expect(await until(func() -> bool: return Plan.room_at(b.global_position) == &"living" and b.global_position.z < 4.2, 5.0), "in the living room")
	await tap("jump")
	expect(await until(func() -> bool: return not b.on, 0.5) and b.why == &"jump", "the jump key bursts it (%s)" % b.why)
	expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.0), "the cat stands")
	expect(cat.collision_layer == World.L_CAT and cat.scale.is_equal_approx(Vector3.ONE), "and is a whole cat again")
	var s := Toys.motion().rig.skel
	await duration(0.3)
	var off := 0.0
	for l: Array in SnowBall.LIMBS: off = maxf(off, s.get_bone_pose_position(s.find_bone(l[0])).distance_to(s.get_bone_rest(s.find_bone(l[0])).origin))
	expect(off < 0.06, "no limb stays long (%.3f)" % off)
	expect(get_tree().get_nodes_in_group("mess").size() > 0, "there is a wet way, and a heap")
	expect(await until(func() -> bool: return cat.acts.pose() == &"groom", 3.0), "as if nothing had happened (%s)" % cat.acts.pose())


## The door is shut: it bursts at the glass. And a hand takes the cat away in the middle of it.
func _wall() -> void:
	var b := porch.ball
	expect(await roll(0.0), "a ball before a shut door")
	expect(await until(func() -> bool: return not b.on, 6.0) and b.global_position.z > 5.1, "it does not get in (%s)" % b.why)
	expect(porch.door.is_shut(), "the door is still shut")
	expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0), "the cat stands")
	for how: String in ["teleport", "carry", "state", "flop"]:
		await clean()
		if not expect(await roll(0.9), "a ball, then: %s" % how): continue
		await until(func() -> bool: return b.global_position.z < 5.6, 3.0)
		match how:
			"teleport": cat.teleport(Vector3(0.0, 0.02, 2.0))
			"carry": cat.carry(human)
			"state":
				World.set_state(&"title")
				await get_tree().physics_frame
				World.set_state(&"playing")
			"flop": await tap("flop")
		await duration(0.3)
		expect(how == "flop" or not b.on, "%s: it is over (%s), mode %d" % [how, b.why, cat.mode])
		if how == "carry": cat.release()
		b.end(&"test")
		expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0), "%s: the cat stands" % how)
		expect(cat.collision_layer == World.L_CAT, "%s: and can be touched" % how)


func _robin() -> void:
	var b := porch.ball
	calm(Vector3(-3.77, 0.0, 1.9))
	human.teleport(Vector3(-3.77, 0.0, 1.9), PI * 0.5)
	expect(await roll(0.9), "a ball")
	expect(await until(func() -> bool: return b.strikes > 0, 6.0), "Robin is in the way, and then not any more (ball at %s, %s)" % [b.global_position.snappedf(0.1), b.why])
	expect(tricks.has(&"snow_strike") and human.fall.count > 0, "Strike %s" % [tricks])
	expect(await until(func() -> bool: return not human.fall.holds() and human.motion.posture == &"stand", 20.0), "Robin gets up again (%s)" % human.motion.posture)


# =====================================================================  the rest

## Snow melts indoors: a shake, wet paws, water on the floor.
func _coat() -> void:
	var c := porch.cat_in
	calm(Vector3(-3.0, 0.0, 2.2))
	stand(Vector3(-3.5, 0.02, 3.0), 0.0)
	c.coat = 0.9
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 1.0)
	expect(c._body() != null, "there is a body")
	await duration(0.3)
	expect(c._body().powder > 0.8, "it is white (%.2f)" % c._body().powder)
	expect(await until(func() -> bool: return c.shaken > 0, 5.0), "one good shake")
	expect(await until(func() -> bool: return tricks.has(&"wet_shake"), 2.0), "Robin gets something of it %s" % [said])
	await duration(1.0)
	expect(c.coat < 0.3 and get_tree().get_nodes_in_group("mess").size() > 0, "and the floor (coat %.2f)" % c.coat)
	expect(await until(func() -> bool: return c.coat < 0.02, 14.0), "then it is only wet (%.2f)" % c.wet)
	expect(await until(func() -> bool: return c.wet < 0.05, 45.0), "and dries")
	expect(not c.busy() and c._body().wet < 0.05, "nothing is left")


func _shovel() -> void:
	var s := porch.shovel
	expect(not s.awake and s.is_home(), "it leans at the wall")
	stand(Vector3(-2.80, 0.0, 6.4), 0.0)
	hold("run")
	hold("forward")
	var fell := await until(func() -> bool: return s.falls > 0, 3.0)
	bot.let_go_all()
	if not fell: s.shove(s.global_position + Vector3.UP * 0.5, Vector3(0.0, 0.0, 1.0))
	expect(fell, "a cat runs into it and it falls")
	expect(await until(func() -> bool: return s.global_basis.y.y < 0.35, 3.0), "it lies (%.2f)" % s.global_basis.y.y)
	expect(await until(func() -> bool: return not s.awake, 8.0), "and rests at %s" % s.global_position.snappedf(0.01))
	expect(s.global_position.y > -0.25 and Porch.beyond(s.global_position.x, s.global_position.z) < 0.1, "on the porch")
	expect(porch.field.top_at(s.global_transform * Vector3(0, 0.17, 0)) < s.global_transform.origin.y + 0.16, "nobody has to look for it")


## A loud noise below the roof, and the winter comes down.
func _roof() -> void:
	var r := porch.roof
	expect(r.hangs and r._slab != null and r._mat != null, "snow hangs above the porch")
	stand(Vector3(-4.6, 0.0, 6.2), 0.0)
	await duration(0.4)
	World.noise(cat.global_position, 0.4, &"meow", cat)
	await duration(0.3)
	expect(r.hangs, "a small noise does nothing")
	var before := porch.field.top_at(Vector3(-4.6, 0.0, 6.2))
	World.noise(cat.global_position, 0.95, &"meow", cat)
	expect(await until(func() -> bool: return r.falls == 1 and r._t < 0.0, 5.0), "thunder brings it down")
	expect(r.buried == 1 and tricks.has(&"avalanche"), "on the cat %s" % [tricks])
	expect(not r._slab.visible and porch.field.top_at(Vector3(-5.4, 0.0, 6.2)) > before + 0.15, "it lies there now (%.2f, before %.2f)" % [porch.field.top_at(Vector3(-5.4, 0.0, 6.2)), before])
	expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 6.0), "the cat gets up (mode %d)" % cat.mode)
	porch.reset()
	expect(r.hangs and r._slab.visible and r._ice.is_empty(), "the next day it hangs there again")


## Things may lie out there. What goes over the rail comes back.
func _lost() -> void:
	var a := Props.make(&"ball", Transform3D(Basis.IDENTITY, Vector3(-4.6, 0.6, 6.6)))
	var b := Props.make(&"mug", Transform3D(Basis.IDENTITY, Vector3(-3.4, 0.05, 2.6)))
	await duration(0.5)
	b.global_position = Vector3(-4.6, 0.4, 10.6)
	b.linear_velocity = Vector3.DOWN
	b.sleeping = false
	await duration(3.0)
	expect(is_instance_valid(a) and Porch.beyond(a.global_position.x, a.global_position.z) < 0.0 and a.global_position.y > -0.2, "a ball lies in the snow (%s)" % a.global_position.snappedf(0.01))
	expect(await until(func() -> bool: return not is_instance_valid(b) or Props.INSIDE.has_point(b.global_position), 40.0), "a cup from the garden is back (%s)" % (b.global_position.snappedf(0.01) if is_instance_valid(b) else "gone"))
	for p: Variant in [a, b]: if is_instance_valid(p): (p as Node).queue_free()


func _night() -> void:
	var l: Dictionary = World.light.lamps[&"porch"]
	stand(Vector3(-3.6, 0.02, 3.4), PI)
	await duration(0.5)
	expect(not l.on, "no lamp at noon")
	World.clock.hour = 19.0
	porch._evening()
	await duration(0.6)
	expect(l.on, "a lamp in the evening")
	World.clock.hour = 2.0
	porch._evening()
	await duration(0.4)
	expect(l.on == porch._awake, "at night only when somebody is there (%s, %s)" % [l.on, porch._awake])
	World.clock.hour = 11.0
	porch._evening()


## A new day: snow as if nobody had been there.
func _reset() -> void:
	porch.field.press(Vector3(-5.0, 0.0, 6.5), 0.2, -0.05)
	await duration(0.2)
	var low := porch.field.deep_at(Vector3(-5.0, 0.0, 6.5))
	stand(Vector3(5.0, 0.02, 2.4), 0.0)
	await duration(0.6)
	Bus.day_started.emit(2)
	await duration(0.4)
	expect(low < 0.06 and porch.field.deep_at(Vector3(-5.0, 0.0, 6.5)) > 0.12, "from %.3f to %.3f m over night" % [low, porch.field.deep_at(Vector3(-5.0, 0.0, 6.5))])


## Nobody is there and the door is shut: nothing runs.
func _cost() -> void:
	stand(Vector3(5.0, 0.02, 2.4), 0.0)
	await duration(1.0)
	expect(not porch.is_physics_processing() and not porch._awake, "the porch sleeps")
	expect(not porch.field.is_processing() and not porch.door._drift.emitting and not porch.shovel.is_physics_processing() and porch.ball.freeze, "and everything on it")
	stand(Vector3(-5.6, 0.0, 6.0), PI)
	await duration(0.5)
	expect(porch.is_physics_processing(), "a cat wakes it")
	hold("forward")
	var sum := 0
	var worst := 0
	porch.field.cost_usec = 0
	for i in 90:
		await get_tree().physics_frame
		sum += porch.cost_usec
		worst = maxi(worst, porch.cost_usec)
	release("forward")
	expect(sum / 90 < 900, "in the snow a tick costs %d usec, the worst %d" % [sum / 90, worst])

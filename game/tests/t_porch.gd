extends Bench
## H6: the porch behind the glass door. Every part stands on its own and takes less than a minute of the game, so they run side by side:
##   bash tools/side.sh <<< "x1 150 --auto=t_porch --mods=core,gen,house,props,cat,human,sim,goat --mind --only=door"
## In an open bench (tools/live.sh), without a new start:   t.say(await load("res://tests/t_porch.gd").inside(t, "ball,burst"))
## --only=perf measures the speed (QUIET=1, a window of 1920x1080)
## --only=door,glass,latch,bite,snow,hop,dive,mole,ball,burst,wall,robin,coat,shovel,roof,gerald,grief,ice,clear,sled,lost,night,reset,cost

const ALL := "door,glass,latch,bite,snow,hop,dive,mole,ball,burst,wall,robin,coat,shovel,roof,gerald,grief,ice,clear,sled,lost,night,reset,cost"
const HEAP := Vector3(-3.72, 0.86, 8.25)
const KITCHEN := Vector3(-3.35, 0.0, -1.6)       ## behind the arch between living room and kitchen

var cat: Cat
var bot: CatBot
var porch: Porch
var human: Human
var clock := 0.0
var tricks: Array[StringName] = []
var did: Array[StringName] = []
var said: Array[String] = []
var guest := false               ## it plays inside of a bench that stays open
var lines := PackedStringArray()


func _ready() -> void: if not guest: super()
func _physics_process(delta: float) -> void: clock += delta


static func inside(t: Bench, parts: String) -> String:
	var p: Variant = new()
	p.guest = true
	p.dir = t.dir
	t.add_child(p)
	await p.play(parts)
	var text := "\n".join(p.lines)
	p.queue_free()
	return text


func expect(ok: bool, what: String) -> bool:
	if guest and not ok: lines.append("FAIL  " + what)
	return super(ok, what)


func go() -> void: await play(World.arg("only", ALL))


func play(parts: String) -> void:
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
	for part: String in parts.split(","):
		await clean()
		tricks.clear()
		did.clear()
		said.clear()
		porch.door.asks = 0                              # a bench that stays open has played before
		porch.door.passes = 0
		porch.roof.falls = 0
		porch.roof.buried = 0
		porch.mole.breaches = 0
		porch.shovel.falls = 0
		porch.cat_in.shaken = 0
		var t := clock
		print(" ", part)
		await call(StringName("_" + part))
		print("     %s took %.1f s of the game, tick %d usec" % [part, clock - t, porch.cost_usec])
		lines.append("%s: %.1f s of the game, %d ok, %d red" % [part, clock - t, passed, failed])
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
	expect(not await until(func() -> bool: return not d.is_shut(), PorchDoor.LATCH + 1.5), "and it stays shut, the question is answered (%.2f, by %s)" % [d.leaf.value, d.opened_by])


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
	await until(func() -> bool: return f._more <= 0.0, 12.0)          # some rows in every picture, and a test without a window has few pictures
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
	for side: float in [0.0, -0.28, 0.24, -0.42, 0.40]:
		tricks.clear()
		await clean()
		expect(await roll(PorchDoor.HAND, side), "a limp cat on the heap becomes a ball (%.2f m beside the middle)" % side)
		var big := 0.0
		var t := clock
		var trace := []
		while b.on and clock < t + 24.0:
			big = maxf(big, b.r)
			if b.global_position.z < 4.6: bot.nudge_view(CatBot.yaw_to(b.global_position, KITCHEN), CatCamera.RESTING, 0.2)          # a player looks where it should go
			if int((clock - t) * 5.0) > trace.size() - 1: trace.append("%.1f %.1f %.2f" % [b.global_position.x, b.global_position.z, b.linear_velocity.length()])
			await get_tree().physics_frame
		expect(big > 0.22, "it grows to %.2f m" % (big * 2.0))
		expect(b.rooms.has(&"living") and b.rooms.has(&"kitchen") and b.gone > 7.0, "%.1f m, through %s, it ends with: %s" % [b.gone, b.rooms.keys(), b.why])
		if b.why == &"wall": print("     met ", b.met)
		if not b.rooms.has(&"kitchen"): print("    ", trace)
		expect(tricks.has(&"snowball"), "points %s" % [tricks])
		expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0), "and a cat stands there, mode %d" % cat.mode)
		expect(porch.cat_in.coat > 0.5 and not b.freeze == false, "white (%.2f)" % porch.cat_in.coat)


func _burst() -> void:
	var b := porch.ball
	expect(await roll(0.9), "a ball")
	expect(await until(func() -> bool: return Plan.room_at(b.global_position) == &"living" and b.global_position.z < 4.2, 5.0), "in the living room")
	await tap("jump")
	bot.let_go_all()                                      # whoever holds the stick runs on, and does not wash
	expect(await until(func() -> bool: return not b.on, 0.5) and b.why == &"jump", "the jump key bursts it (%s)" % b.why)
	expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.0), "the cat stands")
	expect(cat.collision_layer == World.L_CAT and cat.scale.is_equal_approx(Vector3.ONE), "and is a whole cat again")
	var s := Toys.motion().rig.skel
	await duration(0.3)
	var off := 0.0
	for l: Array in SnowBall.LIMBS: off = maxf(off, s.get_bone_pose_position(s.find_bone(l[0])).distance_to(s.get_bone_rest(s.find_bone(l[0])).origin))
	expect(off < 0.06, "no limb stays long (%.3f)" % off)
	expect(get_tree().get_nodes_in_group("mess").size() > 0, "there is a wet way, and a heap")
	expect(await until(func() -> bool: return cat.acts.pose() == &"groom", 3.0), "as if nothing had happened (%s, mode %d)" % [cat.acts.pose(), cat.mode])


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
		expect(not b.on, "%s: it is over (%s), mode %d" % [how, b.why, cat.mode])
		if how == "carry": cat.release()
		if how == "flop":
			expect(cat.mode == Cat.Mode.FLOP and cat.collision_layer == 0, "flop: the snow is off, the cat is still limp (%s)" % b.why)
			bot.let_go_all()
			await until(func() -> bool: return cat.stunt.limp.linear_velocity.length() < 0.4 or b.on, 3.0)
			await tap("flop")
		expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0), "%s: the cat stands" % how)
		expect(cat.collision_layer == World.L_CAT, "%s: and can be touched" % how)


func _robin() -> void:
	var b := porch.ball
	calm(Vector3(-3.77, 0.0, 1.9))
	human.teleport(Vector3(-3.77, 0.0, 1.9), PI * 0.5)
	expect(await roll(0.9), "a ball")
	var before := b.strikes
	expect(await until(func() -> bool: return b.strikes > before, 6.0), "Robin is in the way, and then not any more (ball at %s, %s)" % [b.global_position.snappedf(0.1), b.why])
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
	expect(r.hangs and r._slab.visible and porch.ice._hung.is_empty(), "the next day it hangs there again")


# =====================================================================  Gerald, the ice, and somebody with a shovel

## The nose, a hole in the shape of a cat, the head, and the end of him.
func _gerald() -> void:
	var g := porch.snowman
	expect(g.has_head() and g.has_nose() and is_instance_valid(g.hat), "he stands there, with a nose and a hat")
	# by the key
	stand(Snowman.AT + Vector3(0.0, 0.06, -0.62), PI)
	await duration(0.5)
	var use := cat.get_node("Use") as CatUse
	expect(use.words() == "Got his nose", "the key says: %s" % use.words())
	await tap("use")
	expect(await until(func() -> bool: return cat.holding != null, 2.5) and cat.holding == g.nose, "the nose is in the mouth (%s)" % [cat.holding])
	expect(tricks.has(&"got_nose") and g.has_head() and not g.has_nose(), "and not in his face %s" % [tricks])
	# a present for Robin
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.0)
	human.teleport(Vector3(-2.6, 0.0, 2.6), PI * 0.5)
	stand(Vector3(-3.3, 0.02, 2.6), -PI * 0.5)
	await duration(0.4)
	(cat.get_node("Mouth") as Node).call(&"drop")
	expect(await until(func() -> bool: return tricks.has(&"nose_gift"), 2.0) and has_said(Snowman.NOSE_BACK), "Robin gets it: %s" % [said])
	# through the middle of him, with the keys
	porch.reset()
	calm()
	stand(Snowman.AT + Vector3(0.0, 0.14, 1.75), 0.0)
	await duration(0.4)
	hold("run")
	hold("forward")
	var through := false
	var t := clock
	while clock < t + 6.0 and not through:
		if cat.global_position.z - g.global_position.z < 0.95 and cat.mode == Cat.Mode.GROUND and not Input.is_action_pressed(&"jump"): hold("jump")
		elif cat.mode != Cat.Mode.GROUND: release("jump")
		through = g.holes.size() > 0
		await get_tree().physics_frame
	bot.let_go_all()
	expect(through and tricks.has(&"cat_hole"), "a hole in the shape of a cat after %.1f s, the cat stands at %s" % [clock - t, cat.global_position.snappedf(0.01)])
	var lost := g.losses
	expect(await until(func() -> bool: return g.losses > lost, 3.0) and tricks.has(&"gerald_head"), "a moment later his head falls off")
	await duration(1.2)
	expect(is_instance_valid(g.head) and g.head.claimed_by != &"snowman" and g.head.global_position.distance_to(Snowman.AT) > 0.25 and Porch.beyond(g.head.global_position.x, g.head.global_position.z) < 0.2, "it rolls, now it is at %s" % g.head.global_position.snappedf(0.01))
	# it melts in the house
	g.head.global_position = Vector3(-3.4, 0.2, 2.4)
	g.head.linear_velocity = Vector3.ZERO
	# The head can disappear between two polls. Only capture the weak reference.
	var melting: WeakRef = weakref(g.head)
	expect(await until(func() -> bool:
		var head := melting.get_ref() as Node
		return head == null or head.is_queued_for_deletion(), Snowman.MELTS + 6.0), "in the warm room it melts")
	# the paw
	porch.reset()
	for i in 6: g.poke(g.global_position + Vector3(0.0, Snowman.NECK + 0.1, 0.0), Vector3(0.0, 0.0, 0.5))
	expect(await until(func() -> bool: return not g.has_head(), 2.0), "some strokes of the paw take the head off as well")
	# the end of him
	porch.reset()
	expect(g.has_head() and g.has_nose() and g.holes.is_empty(), "a new morning: he is whole")
	porch.ball.global_position = Snowman.AT + Vector3(0.0, 0.2, 0.40)
	expect(g.meets(porch.ball, Vector3(0.0, 0.0, -2.5)) and not g.stands and not g.visible and tricks.has(&"gerald_gone"), "a snowball is the end of him %s" % [tricks])
	expect(porch.field.top_at(Snowman.AT) > Porch.TREAD + 0.25, "a heap is left (%.2f)" % porch.field.top_at(Snowman.AT))
	porch.reset()
	expect(g.stands and g.visible and g.has_nose(), "and on the next day somebody has made him again")


## Robin looks through the glass.
func _grief() -> void:
	var g := porch.snowman
	calm(Vector3(-4.0, 0.0, 2.9))
	human.mind.set_physics_process(true)
	human.teleport(Vector3(-4.0, 0.0, 2.9), PI)
	g.lose_head(Vector3(0.4, 0.0, 1.0))
	expect(await until(func() -> bool: return has_said(Snowman.GRIEF[&"head"]), 14.0), "Robin misses the head: %s" % [said])
	expect(tricks.has(&"gerald") and g._hurt.is_empty(), "once")


## The row under the bench is an instrument. The big ones never hit a cat.
func _ice() -> void:
	var ice := porch.ice
	var row := ice.row
	stand(Vector3(row[0].position.x + 0.15, 0.0, row[0].position.z - 0.32), PI)
	await duration(0.4)
	ice.played = 0
	expect(await bot.go(Vector3(row[0].position.x + 0.15, 0.0, row[8].position.z + 0.25), 0.12), "a cat walks along the front edge of the bench, now at %s" % cat.global_position.snappedf(0.01))
	expect(ice.played >= 8 and tricks.has(&"ice_play"), "and plays %d of 9 notes" % ice.played)
	var one := row[3]
	one.hits = 0
	for i in Icicles.BREAKS:
		expect(one.grown > 0.9, "stroke %d" % (i + 1)) if i == Icicles.BREAKS - 1 else null
		one.shove(one.global_position + Vector3(0.1, -0.1, 0.0), Vector3(-0.35, 0.0, 0.0))
		await duration(0.15)
	expect(one.grown < 0.01 and ice.broken > 0 and not one.looks.visible, "the fifth stroke breaks it")
	one._wait = 0.1
	await duration(6.0)
	expect(one.grown > 0.03 and one.grown < 0.12, "it grows again (%.3f)" % one.grown)
	porch.reset()
	for nr: int in Icicles.JINGLE:
		ice.strike(row[nr], 0.5)
		row[nr].hits = 0
		await duration(0.25)
	expect(tricks.has(&"jingle"), "everybody knows this one %s" % [tricks])
	if DisplayServer.get_name() == "headless":            # there nobody remembers where the big ones hang
		porch.reset()
		return
	# thunder
	stand(Vector3(-4.4, 0.0, RoofFall.EDGE), 0.0)
	await duration(0.4)
	World.noise(cat.global_position, 0.95, &"meow", cat)
	await duration(0.1)
	var falling := ice._down.size()
	expect(falling > 8, "%d big ones let go" % falling)
	expect(await until(func() -> bool: return ice._down.is_empty(), 4.0), "all are down")
	expect(ice.stuck >= 4, "%d stand round the cat" % ice.stuck)
	await snap("porch_ice", 800)
	porch.reset()
	expect(ice._hung.is_empty() and one.grown == 1.0, "after a frosty night all hang there again")


## Robin clears the porch, and the roof has an opinion.
func _clear() -> void:
	var r := porch.robin
	var s := porch.shovel
	stand(Vector3(-5.4, 0.02, 3.6), PI)
	calm(Vector3(-3.4, 0.0, 2.6))
	human.mind.set_physics_process(true)
	var t := clock
	var was := r.buried
	r.strokes = 0
	r.plops = 0
	r.clear()
	expect(await until(func() -> bool: return r.on and human.global_position.z > 5.5, 45.0), "Robin goes out after %.1f s, %s" % [clock - t, said])
	expect(await until(func() -> bool: return human.hands.broom != null and human.hands.broom.has_meta(&"shovel"), 8.0) and not s.visible, "with the shovel in both hands")
	expect(await until(func() -> bool: return r.strokes >= 3, 14.0) and porch.field.deep_at(PorchRobin.AT + Vector3(0.0, 0.0, 0.57)) < 0.06, "three strokes and a clean path (%.3f)" % porch.field.deep_at(PorchRobin.AT + Vector3(0.0, 0.0, 0.57)))
	expect(await until(func() -> bool: return r.buried > was, 12.0) and has_said(PorchRobin.PROUD), "a proud look, then the snow of the roof (%s)" % [said])
	expect(await until(func() -> bool: return r.strokes >= 5, 20.0) and has_said(PorchRobin.UNDER), "Robin begins again")
	expect(await until(func() -> bool: return r.plops > 0, 6.0), "one lump was still up there")
	expect(await until(func() -> bool: return not r.on and human.global_position.z < 4.9, 30.0), "in again after %.1f s, at %s" % [clock - t, human.global_position.snappedf(0.1)])
	expect(human.hands.broom == null and s.visible and s.is_home() and s.solids.collision_layer != 0, "the shovel leans at the wall")
	expect(await until(func() -> bool: return porch.door.is_shut(), 25.0), "and the door is shut (%.2f)" % porch.door.leaf.value)
	# something else happens in the middle of it
	await clean()
	calm(Vector3(-3.4, 0.0, 2.6))
	human.mind.set_physics_process(true)
	r.clear()
	if expect(await until(func() -> bool: return r.on and human.hands.broom != null, 50.0), "once more"):
		tricks.clear()
		was = r.buried
		World.noise(cat.global_position + Vector3(0.0, 0.0, 1.5), 0.95, &"meow", cat)
		expect(await until(func() -> bool: return r.buried > was, 5.0) and tricks.has(&"porch_roof"), "a meow buries Robin %s" % [tricks])
		await duration(1.0)
		human.mind._cancel()
		expect(await until(func() -> bool: return not r.on and human.global_position.z < 4.9 and human.global_position.y > -0.01, 12.0), "another thought: Robin comes in, at %s" % human.global_position.snappedf(0.01))
		expect(human.hands.broom == null and s.visible and s.is_home(), "without the shovel")


## A box with a cat in it: out through the door, over the snow, and the heap is a hill.
func _sled() -> void:
	var list := Sled.all.filter(func(s: Sled) -> bool: return is_instance_valid(s) and s.title == "moving box")
	if not expect(list.size() == 1, "there is a box"): return
	var b := list[0] as Sled
	porch.sleds.runs = 0
	porch.sleds.jumps = 0
	porch.door.leaf.place(PorchDoor.HAND)
	b._put(Transform3D(Basis(Vector3.UP, PI), Vector3(-3.78, 0.0, 2.9)))
	stand(b.global_position + Vector3.UP * 0.02, PI)
	await duration(0.3)
	b.mount(cat)
	expect(b.rider == cat, "a cat sits in it")
	hold("forward")
	var t := clock
	expect(await until(func() -> bool: return porch.door.leaf.amount > 0.9, 6.0), "the bow pushes the door open (%.2f m) after %.1f s" % [porch.door.leaf.value, clock - t])
	expect(await until(func() -> bool: return b.global_position.z > 6.1, 5.0), "it is out, at %s with %.1f m/s, %s" % [b.global_position.snappedf(0.01), b.linear_velocity.length(), b.floor_surf])
	var high := -9.0
	var far := 0.0
	t = clock
	while clock < t + 2.5:
		high = maxf(high, b.global_position.y)
		far = maxf(far, b.global_position.z)
		await get_tree().physics_frame
	release("forward")
	expect(tricks.has(&"snow_sled") and porch.sleds.runs == 1, "a ride on snow %s" % [tricks])
	expect(porch.field.deep_at(Vector3(-3.78, 0.0, 6.2)) < 0.07, "a track in the snow (%.3f)" % porch.field.deep_at(Vector3(-3.78, 0.0, 6.2)))
	expect(high > 0.75 and far > Porch.Z1 + 1.0 and porch.sleds.jumps == 1 and tricks.has(&"ski_jump"), "up the heap and over the rail: %.2f m high, as far as z %.1f" % [high, far])
	expect(await until(func() -> bool: return b.rider == null and porch.mole.on, 3.0), "the cat goes on alone and is a mole")
	expect(await until(func() -> bool: return b.global_position.z < Porch.Z1 and b.linear_velocity.length() < 0.5, 9.0), "the box is back, at %s" % b.global_position.snappedf(0.1))
	porch.mole.stop()
	# from the top of the heap
	porch.door.leaf.place(PorchDoor.HAND)
	b._put(Transform3D(Basis.IDENTITY, Vector3(-3.72, Porch.floor_at(-3.72, 8.05) + 0.01, 8.05)))
	stand(b.global_position + Vector3.UP * 0.02, 0.0)
	await duration(0.2)
	b.mount(cat)
	await tap("forward")
	hold("forward")
	await duration(0.5)
	release("forward")
	var fast := 0.0
	t = clock
	var north := 9.0
	var trace := []
	while clock < t + 5.0 and b.rider:
		fast = maxf(fast, b.linear_velocity.length())
		north = minf(north, b.global_position.z)
		await get_tree().physics_frame
		var state := PhysicsServer3D.body_get_direct_state(b.get_rid())
		var with := ""
		for k in state.get_contact_count(): with = "%s %s" % [(state.get_contact_collider_object(k) as Node).name, state.get_contact_local_normal(k).snappedf(0.1)]
		trace.append("z %.2f x %.2f y %.2f v %.1f door %.2f %s" % [b.global_position.z, b.global_position.x, b.global_position.y, b.linear_velocity.length(), porch.door.leaf.value, with])
	expect(fast > 2.4 and north < 4.0, "down the heap with %.1f m/s, back into the house as far as z %.1f, the door is open %.2f m" % [fast, north, porch.door.leaf.value])
	if north >= 4.0: print("    ", "\n     ".join(PackedStringArray(trace.slice(-14))))
	if b.rider: await tap("jump")
	await duration(0.5)
	b._put(b.home)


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


## Only when it is asked for, with QUIET=1 and a window.
func _perf() -> void:
	calm(Vector3(-2.6, 0.0, 2.2))
	for hour: float in [11.0, 19.0]:
		World.clock.hour = hour
		porch._evening()
		await secs(1.5)
		for v: Array in [["from the porch into the garden", Vector3(-4.6, 0.35, 5.7), Vector3(-4.4, 0.3, 9.0)], ["from the garden rail into the house", Vector3(-4.2, 0.45, 8.0), Vector3(-3.8, 0.4, 4.0)], ["in the living room, the door open", Vector3(-3.6, 0.35, 1.6), Vector3(-3.9, 0.4, 6.0)]]:
			porch.door.leaf.place(1.0)
			stand(Vector3(-4.3, 0.0, 6.6), PI)
			look(v[1], v[2], 62.0)
			await secs(0.8)
			await perf("%s, %02d:00" % [v[0], int(hour)], 3.0)
	game_view()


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

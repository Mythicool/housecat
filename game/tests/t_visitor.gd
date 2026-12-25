extends CatBench
## The man in the chimney (src/goat/visitor). Parts, --only=chimney,shh,...:
##   body     his looks in the studio (sheets visitor_body, visitor_near): --mods=core,gen --only=body
##   chimney  bells, hooves, soot, two boots, he hangs there      pull    three pulls, or one with a run, and he shoots out       alone    nobody pulls: he falls out by himself
##   shh      bangs count, the finger on the lips, treats, he catches what falls      hide   too loud: a light, he hides, Robin comes and goes (--mind)
##   work     three presents below the tree      away   into the chimney, stuck, one push, plop, a boot falls
##   night    from the title to the next morning with keys only, as a person does it (all modules, --ui --mind --title --evening, no --mods). --thief: also steals the cap
##   cap sack list present snack    what the cat can do with him while he works, and what he leaves      charms   every bell once beside him
##   seams    limp, carried, a bang in the middle of the chase, power cut
##   kept     left, saved, robbed or slept in the wrong moment: nothing is lost
##   morning  Robin before the presents (--mind)      broken   ended in every stage by everything      save   a life remembers      cost   nothing while he is not there
## TAG=h1 bash tools/gd.sh 200 --resolution 320x180 -- --auto=t_visitor --only=chimney,pull --mods=core,gen,house,props,cat,human,sim,goat       --film makes sheets at 1280x720

const F := preload("res://tests/toy_film.gd")

var cat: Cat
var n: VisitorNight
var tricks := {}
var secrets := {}
var said := PackedStringArray()


func go() -> void:
	var only := World.arg("only", "chimney,pull").split(",", false)
	if "body" in only:
		await _body()
		return
	cat = World.cat as Cat
	n = VisitorNight.now
	if "night" in only:
		_listen()
		await _night()
		return
	World.set_state(&"playing")
	_listen()
	if World.sim: (World.sim as Sim).begin_life()
	World.clock.set_time(23.0)
	await secs(0.5)
	for part in only:
		tricks.clear()
		secrets.clear()
		said.clear()
		print(" ", part)
		await call(StringName("_" + part))
		n.go_away(&"test")
		await ticks(3)


func _listen() -> void:
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks[id] = int(tricks.get(id, 0)) + 1)
	Bus.secret_found.connect(func(id: StringName, _t: String, _at: Vector3) -> void: secrets[id] = int(secrets.get(id, 0)) + 1)
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void:
		said.append(w)
		if World.args.has("trace"): print("      says: ", w))


func ticks(count: int) -> void: for i in count: await get_tree().physics_frame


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


## Before the fireplace, the nose to the boots.
func at_fire(far := 0.62, side := -0.05) -> void: await stand(n._hearth(side, far, LivingFire.HEARTH + 0.01), n._flue(0.0))


func to_stage(s: StringName, seconds := 30.0) -> bool:
	if not n.is_on(): n.begin()
	return await until(func() -> bool: return n.stage == s, seconds)


# =====================================================================  parts

func _chimney() -> void:
	await stand(n._hearth(0.5, 2.4), n._flue(0.4))
	if World.args.has("film"):
		n.begin()
		await F.film(self, "visitor_sky", 16.0, 12, 4, 480)
	expect(await to_stage(&"stuck", 20.0), "bells and hooves, then he comes down")
	expect(n.fire.strength < 0.15 and not n.fire.automatic, "the fire is out")
	await ticks(200)
	var toes := n._boots[0].global_position
	expect(toes.y > 0.08 and toes.y < 0.62, "his boots hang in the opening, %.2f m high" % toes.y)
	expect(not n.he.look_of().skin.visible, "of the rest nothing is seen")
	if World.args.has("film"):
		await at_fire(1.3, 0.25)
		await F.film(self, "visitor_kick", 7.0, 12, 4, 480)


func _pull() -> void:
	for round_ in 2:
		await to_stage(&"stuck")
		await ticks(120)
		if round_ == 0:
			await at_fire()
			hold("mouth")
			await ticks(30)
			expect(cat.bite.on and cat.bite.grip is VisitorNight.BootGrip, "the teeth hold a boot")
			World.cam.yaw = cat.yaw
			hold("back")
			if World.args.has("film"): await F.film(self, "visitor_pull", 4.0, 16, 4, 480)
			expect(await until(func() -> bool: return n.stage != &"stuck", 6.0), "with teeth and paws he comes out after %d pulls" % n.pulls)
			release("back")
			release("mouth")
			expect(tricks.get(&"boots", 0) == 1, "Chimney service")
			expect(n.soot.cat > 0.9, "the cat is black")
			await ticks(20)
			expect(not cat.bite.on, "nothing is in the teeth any more")
			if World.args.has("film"): await F.film(self, "visitor_out", 6.0, 16, 4, 480)
			await until(func() -> bool: return n.stage == &"shh", 6.0)
			expect(secrets.get(&"visitor", 0) == 1 or Secrets.me.found.has("visitor"), "a secret is found")
			expect(cat.mode == Cat.Mode.GROUND, "the cat stands on its paws")
		else:
			await at_fire(1.5)
			World.cam.yaw = cat.yaw
			hold("run")
			hold("forward")
			await ticks(14)
			hold("mouth")
			expect(await until(func() -> bool: return n.stage != &"stuck", 3.0), "one pull with a run is enough")
			for a: String in ["run", "forward", "mouth"]: release(a)
			n.go_away(&"test")
			await ticks(5)


func _alone() -> void:
	await to_stage(&"stuck")
	n.t = VisitorNight.PATIENCE - 2.0
	expect(await until(func() -> bool: return n.stage == &"out", 9.0), "nobody pulls: he falls out by himself")


func _shh() -> void:
	await stand(n._hearth(0.3, 2.2), n._flue(0.4))
	await to_stage(&"stuck")
	n.pulls = 3
	expect(await until(func() -> bool: return n.stage == &"work", 25.0), "he gets up and begins to work")
	expect(n.he.motion.posture == &"stand" and absf(n.he.global_position.y) < 0.02, "he stands on the floor")
	n.bang(0.3, cat.global_position)
	await ticks(10)
	expect(n.he.my().fear > 0.5, "he pulls his head in")
	await ticks(90)
	expect(tricks.get(&"shh", 0) >= 1 and "|".join(said).to_lower().contains("sh"), "Shh!")
	cat.teleport(n.he.global_position + n.he.global_basis * Vector3(0.3, 0.02, -1.0), n.he.yaw + PI)
	await ticks(20)
	var before := Props.all.size()
	cat.meow(&"ask")
	await ticks(80)
	expect(n.treats == 1 and Props.all.size() > before, "a treat for a quiet cat")
	await ticks(150)
	n._bangs.clear()
	var p := Props.make(&"mug", Transform3D(Basis(), n.he.global_position + n.he.global_basis * Vector3(0.3, 1.1, -0.45)), {}, false)
	p.home = Transform3D(Basis(), Vector3(50, 0, 0))
	p.touch(&"cat")
	expect(await until(func() -> bool: return p.claimed_by == VisitorNight.WHO, 1.0), "he catches a mug in the air")
	await until(func() -> bool: return p.claimed_by == &"", 5.0)
	await ticks(60)
	expect(not p.is_broken and p.claimed_by == &"" and p.global_position.y < 0.2, "and puts it down gently (%s, broken %s, claimed %s)" % [p.global_position.snappedf(0.01), p.is_broken, p.claimed_by])
	p.queue_free()


func _hide() -> void:
	await stand(n._hearth(0.3, 2.2), n._flue(0.4))
	n.unpack({})
	n.begin(&"work")
	await ticks(30)
	if World.args.has("mind"): await until(func() -> bool: return World.human.motion.face.asleep and n._robin_plays(), 40.0)
	n.bang(0.9, cat.global_position)
	expect(await until(func() -> bool: return n.hidden != &"", 5.0), "too loud: he hides (%s)" % n.hidden)
	if World.args.has("film"): await F.film(self, "visitor_hide", 24.0, 20, 5, 384)
	var r := World.human as Human
	if r and r.mind:
		expect(await until(func() -> bool: return n.searching, 40.0), "Robin comes to look")
		await ticks(200)
		var was := n.hidden
		cat.meow(&"ask")
		expect(await until(func() -> bool: return n.hidden != was and n.hidden != &"", 6.0), "a meow: Robin turns round, he is somewhere else")
		expect(await until(func() -> bool: return not n.searching, 40.0), "Robin goes back to bed")
	expect(await until(func() -> bool: return n.stage == &"work", 60.0), "he goes on with his work")
	expect(n.he.my().stunt != &"rack" and n._dress == null, "without a lampshade")


func _work() -> void:
	n.unpack({})
	await stand(Vector3(-2.2, 0.02, 3.4), VisitorNight.TREE)
	n.begin(&"work")
	if World.args.has("film"): await F.film(self, "visitor_work", 55.0, 20, 5, 384)
	expect(await until(func() -> bool: return n.gave.size() == 3 and n.todo.size() < 3, 100.0), "three presents")
	for p in n.gave: expect(is_instance_valid(p) and p.global_position.distance_to(VisitorNight.TREE) < 1.5 and p.global_position.y < 0.1 and not p.carried, "a present at %s" % p.global_position.snappedf(0.01))


func _away() -> void:
	await stand(n._hearth(0.5, 2.2), n._flue(0.4))
	n.unpack({})
	n.begin(&"work")
	await ticks(30)
	n.todo.clear()
	n.age = VisitorNight.MOST
	if World.args.has("film"): await F.film(self, "visitor_away", 16.0, 16, 4, 480)
	expect(await until(func() -> bool: return n.stage == &"cork", 40.0), "he crawls into the chimney")
	await ticks(150)
	await at_fire(0.55, 0.0)
	World.cam.yaw = cat.yaw
	hold("jump")
	await ticks(4)
	release("jump")
	if World.args.has("film"): await F.film(self, "visitor_plop", 6.0, 16, 4, 480)
	else: await ticks(90)
	expect(n._pushed, "one jump from below helps")
	expect(await until(func() -> bool: return not n.is_on(), 12.0), "he is gone")
	expect(n.boot_at is Transform3D and get_tree().get_nodes_in_group(&"one_boot").size() == 1, "one boot stays")
	expect(n.fire.automatic and n.he == null and n._boots.is_empty(), "the fireplace belongs to the house again")


func _morning() -> void:
	for nr in 3: n.gave.append(VisitorThings.present(Transform3D(Basis(), VisitorNight.SPOTS[nr]), nr))
	n.lay_boot(Transform3D(Basis(Vector3.UP, n.fire.global_rotation.y + 0.5), n._hearth(-0.30, 1.16)))
	await stand(Vector3(-2.4, 0.02, 2.9), VisitorNight.TREE)
	World.clock.set_time(6.6, 2)
	n.morning_due = true
	Bus.morning.emit(2)
	if World.args.has("film"): await F.film(self, "visitor_morning", 40.0, 20, 5, 384)
	var r := World.human as Human
	expect(await until(func() -> bool: return r.mind.scene != null and r.mind.scene.id == &"visitor_morning", 20.0), "Robin gets up")
	expect(await until(func() -> bool: return r.global_position.distance_to(VisitorNight.TREE) < 1.9, 60.0), "Robin stands before the presents")
	expect(await until(func() -> bool: return r.motion.crouch.x > 0.3 and r.global_position.distance_to(n.boot_at.origin) < 1.6, 40.0), "and bends down to the boot")
	expect(await until(func() -> bool: return r.mind.scene == null or r.mind.scene.id != &"visitor_morning", 40.0), "...Smokey?")


## To the middle of his work: only these jobs are left. The first one is the one that he does now.
func to_work(jobs: Array[StringName]) -> void:
	n.unpack({})
	await stand(n._hearth(0.5, 2.4), n._flue(0.4))
	n.begin(&"work")
	n.todo.assign(jobs)
	await ticks(20)


func film(file: String, seconds: float, count := 16) -> void: if World.args.has("film"): await F.film(self, file, seconds, count, 4, 480)


## From the back of the sofa, in the air, with the teeth.
func _cap() -> void:
	await to_work([&"sack", &"present_0", &"present_1", &"list", &"gift"])
	await stand(Vector3(-1.3, 1.05, 2.95), Vector3(-1.45, 0, 3.9))
	await ticks(30)
	var perch := cat.global_position.y
	expect(perch > 0.6, "the cat sits on the back of the sofa, %.2f m high" % perch)
	await until(func() -> bool: return n.todo[0] == &"present_0" and n.he.motion.crouch.x > 0.25, 60.0)
	await ticks(45)
	var to := n.jokes.cap_at()
	World.cam.yaw = atan2(cat.global_position.x - to.x, cat.global_position.z - to.z)
	print("      cap %s, cat %s" % [to.snappedf(0.01), cat.global_position.snappedf(0.01)])
	hold("forward")
	hold("jump")
	await ticks(9)
	release("jump")
	hold("mouth")
	var got := await until(func() -> bool: return n.jokes.thief, 1.2)
	release("mouth")
	release("forward")
	if not got: print("      missed: cap %s, cat %s" % [n.jokes.cap_at().snappedf(0.01), cat.global_position.snappedf(0.01)])
	expect(got, "a jump and a bite: the cap is gone")
	if not got: n.jokes.steal()
	expect(cat.holding == n.jokes.cap and tricks.get(&"cap", 0) == 1, "it hangs in the mouth, Cap thief")
	expect(not n.he.look_of().capped, "he is bald")
	expect(await until(func() -> bool: return n.stage == &"chase", 3.0), "he comes after it")
	film("visitor_chase", 9.0)
	var far := [0.0]
	for k in 6:                                  # round the sofa, and once more
		var c: Vector3 = [Vector3(-3.1, 0, 3.5), Vector3(-3.0, 0, 1.6), Vector3(-1.2, 0, 1.75), Vector3(-3.0, 0, 1.6), Vector3(-3.4, 0, 3.4), Vector3(-5.0, 0, 3.4)][k]
		hold("forward")
		hold("run")
		await until(func() -> bool:
			far[0] = maxf(far[0], n.he.speed)
			World.cam.yaw = atan2(cat.global_position.x - c.x, cat.global_position.z - c.z)
			return Vector2(cat.global_position.x - c.x, cat.global_position.z - c.z).length() < 0.4, 3.0)
		release("run")
		release("forward")
		await until(func() -> bool:
			far[0] = maxf(far[0], n.he.speed)
			return n.he.global_position.distance_to(cat.global_position) < 1.9, 4.0)
	expect(far[0] > 0.7, "on tiptoe with big steps, %.1f m/s" % far[0])
	expect(not n.alarm and n.noise < 0.7, "without a sound (%.2f)" % n.noise)
	expect(cat.holding == n.jokes.cap and n.jokes.thief, "a cat that runs keeps it")
	await stand(Vector3(-4.6, 0.02, 3.5), n.he.global_position)
	await until(func() -> bool: return n.he.global_position.distance_to(cat.global_position) < 1.3, 12.0)
	press("mouth")
	await ticks(30)
	print("      holding %s" % cat.holding)
	expect(await until(func() -> bool: return n.he.look_of().capped and n.stage == &"work", 26.0), "given back: he puts it on again (given %s)" % n.jokes.cap_back)
	expect(n.jokes.cap_back and n.jokes.was_good(), "and that counts")
	expect(await until(func() -> bool: return n.gave.size() >= 1 and n.todo.size() < 5, 60.0), "he goes on with his work")


## In the sack, on his back, and out of it instead of a present.
func _sack() -> void:
	await to_work([&"list", &"sack", &"present_0", &"list"])
	var s := n.sack.global_position
	var side := (n._hearth(0.3, 2.2) - s) * Vector3(1, 0, 1)
	await stand(s + side.normalized() * 0.95 + Vector3.UP * 0.02, s)
	hold("forward")
	await ticks(4)
	hold("jump")
	await ticks(12)
	release("jump")
	var inside := await until(func() -> bool: return n.jokes.in_sack(), 1.5)
	release("forward")
	expect(inside, "one jump and the cat sits in the sack (%s, %s)" % [Cat.Mode.keys()[cat.mode], cat.global_position.snappedf(0.01)])
	if not inside: return
	await film("visitor_sack_in", 4.0, 8)
	expect(await until(func() -> bool: return n._on_back, 40.0), "he lifts it")
	await until(func() -> bool: return tricks.get(&"sack", 0) >= 1, 5.0)
	expect("|".join(said).contains("Heavy") and tricks.get(&"sack", 0) == 1, "Heavy this year, Passenger")
	await ticks(50)
	expect(cat.global_position.y > 0.8, "the cat rides %.2f m above the floor" % cat.global_position.y)
	await film("visitor_sack", 9.0, 12)
	expect(await until(func() -> bool: return not n._on_back, 30.0), "he puts it down at the tree, the cat is still in it: %s" % n.jokes.in_sack())
	expect(await until(func() -> bool: return "|".join(said).contains("no train"), 60.0), "That is no train")
	await film("visitor_train", 4.0, 8)
	expect(await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 6.0), "the cat stands on its paws")
	expect(await until(func() -> bool: return n.gave.size() == 1, 30.0), "and then he finds a real present")


## The long list. Its end lies on the floor, and paper is there to be pulled.
func _list() -> void:
	await to_work([&"sack", &"list", &"gift"])
	expect(await until(func() -> bool: return is_instance_valid(n.jokes.list) and n.jokes.list._mi.mesh != null, 60.0), "he takes out the list")
	await ticks(75)
	var foot := n.jokes.list.foot
	await stand(foot + n.he.global_basis * Vector3(0.25, 0.02, -0.35), foot)
	await film("visitor_list", 1.5, 4)
	hold("mouth")
	await ticks(25)
	expect(cat.bite.on and n.jokes.torn and tricks.get(&"list", 0) == 1, "the teeth have the end of the list")
	World.cam.yaw = atan2(cat.global_position.x + 0.4, cat.global_position.z - 3.3)
	hold("forward")
	hold("run")
	await film("visitor_tear", 3.0, 8)
	var trail := cat.bite.grip.get(&"trail") as PaperTrail if cat.bite.on else null
	await until(func() -> bool: return trail == null or trail.long > 1.2, 3.0)
	expect(trail != null and trail.long > 1.2, "it runs behind the cat, %.1f m" % (trail.long if trail else 0.0))
	for a: String in ["mouth", "forward", "run"]: release(a)
	expect(not n.jokes.was_good(), "that is not good")
	expect(await until(func() -> bool: return n.jokes.gift_kind == "coal", 30.0), "a lump of coal")


## A parcel for a good cat: paper flies, and it has a cap of its own. And coal for the other one: a ball that writes.
func _present() -> void:
	await to_work([&"sack", &"list", &"gift"])
	expect(await until(func() -> bool: return n.jokes.gift_kind == "hat", 60.0), "a quiet cat gets a small parcel")
	await film("visitor_give", 5.0, 8)
	await ticks(60)
	var p := n.jokes.gift
	await stand(p.global_position + n._out_way() * 0.36, p.global_position)
	await film("visitor_parcel", 0.1, 2)
	for i in 4:
		if n.jokes.gift_kind == "hat": await press("paw")
		await ticks(40)
	expect(n.jokes.gift_kind == "" and n.jokes.gift == null, "a paw opens it")
	var sim := World.sim as Sim
	expect(sim == null or sim.wear.head == "hat" and sim.unlocked.has("hat"), "the cat wears a red cap, and may choose it from now on")
	expect(Gifts._worn != null and is_instance_valid(Gifts._worn), "it sits on its head")
	await film("visitor_hat", 4.0, 8)
	n.go_away(&"test")
	n.unpack({})
	n.jokes.lay_gift("coal", Vector3(-2.6, 0.0, 3.4))
	await stand(Vector3(-2.25, 0.02, 3.4), n.jokes.gift.global_position)
	await ticks(20)
	var marks := n.soot.laid.size()
	await film("visitor_coal", 0.2, 2)
	press("paw")
	await film("visitor_coal", 2.5, 8)
	await ticks(90)
	expect(n.soot.laid.size() > marks + 3, "coal writes on the floor: %d marks" % (n.soot.laid.size() - marks))
	var d: Dictionary = JSON.parse_string(JSON.stringify(n.pack()))
	n.unpack({})
	n.unpack(d)
	expect(n.jokes.gift_kind == "coal" and is_instance_valid(n.jokes.gift), "saved: the coal is still there")


## Biscuit and milk. When a cat was faster he looks at the plate for two seconds.
func _snack() -> void:
	await to_work([&"list", &"snack", &"present_0"])
	expect(VisitorSnack.biscuit(), "a biscuit on the plate")
	await stand(Vector3(-2.3, 0.02, 0.5), VisitorSnack.TABLE)
	expect(await until(func() -> bool: return not VisitorSnack.biscuit() and "|".join(said).contains("Mmmm"), 60.0), "he eats it")
	await film("visitor_milk", 6.0, 8)
	expect(await until(func() -> bool: return not n.todo.has(&"snack") or n.stage != &"work", 20.0) and not VisitorSnack.glass.is_broken, "he drinks the milk")
	n.go_away(&"test")
	await to_work([&"list", &"snack", &"present_0"])
	for c in VisitorSnack.cookies: Secrets.away(c)
	VisitorSnack.cookies.clear()
	await stand(Vector3(-2.3, 0.02, 0.5), VisitorSnack.TABLE)
	expect(await until(func() -> bool: return n.jokes.ate == 1, 60.0), "crumbs")
	await film("visitor_crumbs", 6.0, 8)
	expect(not n.jokes.was_good(), "that hurts more than any scolding")


## Each charm once beside him: nothing breaks, he works on, and the funny ones have an answer.
func _charms() -> void:
	expect(Charms.me != null, "bells there are")
	if Charms.me == null: return
	Charms.me.unpack({"bells": LostBells.LIST.map(func(l: Array) -> String: return l[0]), "worn": []})
	for id: StringName in Charms.me.all:
		await to_work([&"list", &"present_0", &"snack", &"list", &"gift"])
		await stand(n.he.global_position + n.he.global_basis * Vector3(0.4, 0.02, -1.1), n.he.global_position)
		said.clear()
		var charm: Charm = Charms.me.all[id]
		Charms.me.wear([id])
		charm.rest = 0.0
		var on := charm.use()
		await ticks(240)
		charm.end(&"test")
		var alive := n.is_on() and is_instance_valid(n.he) and n.he.global_position.is_finite() and absf(n.he.global_position.y) < 0.3
		expect(alive, "%s (on %s): %s, %s, he says %s" % [id, on, n.stage, n.he.global_position.snappedf(0.1) if is_instance_valid(n.he) else null, "|".join(said)])
		n.go_away(&"test")
		await ticks(20)


## Everything that can end the night, in every stage.
func _broken() -> void:
	for s: StringName in World.arg("stages", "sky,stuck,out,shh,work,hide,away,cork").split(","):
		for how: StringName in [&"title", &"sleep", &"unpack", &"pause"]:
			await stand(n._hearth(0.5, 1.9), n._flue(0.4))
			n.begin()
			if s != &"sky":
				await until(func() -> bool: return n.stage == &"stuck", 20.0)
				await ticks(20)
				if s != &"stuck":
					n.pulls = 3
					await until(func() -> bool: return n.stage == (&"out" if s == &"out" else &"shh"), 9.0)
					if s in [&"work", &"hide", &"away", &"cork"]:
						await until(func() -> bool: return n.stage == &"work", 20.0)
						if s == &"hide": n.bang(0.9, cat.global_position)
						elif s != &"work":
							n.todo.clear()
							n.age = VisitorNight.MOST
						await until(func() -> bool: return n.stage == s, 50.0)
			await ticks(25)
			var stage := n.stage
			match how:
				&"pause":
					Bus.spells_end.emit(&"paused")
					await ticks(5)
					expect(n.is_on() == (stage != &"") and stage == s, "%s: a pause is only a pause" % s)
					continue
				&"unpack": n.unpack(n.pack())
				&"sleep":
					Bus.spells_end.emit(&"sleep")
					if s in [&"sky", &"stuck"]:
						expect(n.is_on(), "%s: the bells wake the cat" % s)
						n.go_away(&"title")
				_: Bus.spells_end.emit(how)
			await ticks(4)
			var ok := not n.is_on() and n.he == null and n.sack == null and n._dress == null and n._curtain == null and n.fire.automatic and World.stage.get_node_or_null(^"Visitor") == null
			var there := n.gave.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Prop).carried).size()
			expect(ok and stage == s and (there == 3 or s in [&"sky", &"stuck", &"out"]), "%s ended by %s: he is gone, %d presents" % [stage, how, there])
			n.unpack({})
			await ticks(2)
		n.go_away(&"test")
		n.unpack({})


## The cat goes limp, Robin takes it on the arm, the light goes out: he works on or is gone, and nothing hangs in the air.
func _seams() -> void:
	await to_work([&"list", &"present_0", &"list"])
	await stand(n.he.global_position + n.he.global_basis * Vector3(0.5, 0.02, -1.0), n.he.global_position)
	press("flop")
	await ticks(90)
	expect(n.stage in [&"work", &"hide"] and is_instance_valid(n.he), "a limp cat: he works on")
	press("jump")
	await ticks(60)
	Bus.spells_end.emit(&"carried")
	await ticks(10)
	expect(n.is_on(), "a cat on the arm: he works on")
	n.jokes.steal()
	await ticks(100)
	expect(n.stage == &"chase", "the chase is on")
	n.bang(0.9, cat.global_position)
	expect(await until(func() -> bool: return n.stage == &"hide" and n.hidden != &"", 6.0), "too loud in the middle of the chase: he hides without a cap (%s)" % n.hidden)
	expect(await until(func() -> bool: return n.stage in [&"work", &"chase"], 40.0), "and comes out again")
	World.clock.running = true
	(World.sim as Sim).director.start(&"power_cut", 0.4)
	expect(await until(func() -> bool: return not n.is_on(), 3.0), "the power is cut: he is gone within a second")
	expect(n.gave.size() == 3 and get_tree().get_nodes_in_group(&"one_boot").size() == 1, "the presents lie there, one boot too")
	var d: Dictionary = JSON.parse_string(JSON.stringify(n.pack()))
	n.unpack({})
	n.unpack(d)
	expect(is_instance_valid(n.jokes.cap), "he went home without his cap, and a saved life knows it")
	expect(await until(func() -> bool: return not (World.sim as Sim).director.is_on(&"power_cut"), 90.0), "the light comes back")
	World.clock.running = false


## The nine findings of Codex (docs/reviews/round_four_codex_H1.md): nobody loses anything, whatever comes between.
func _kept() -> void:
	await stand(n._hearth(0.5, 2.4), n._flue(0.4))
	await to_stage(&"stuck")
	Bus.spells_end.emit(&"title")
	expect(not n.is_on() and n.night == -1 and not n.morning_due, "the game is left while he hangs there: he comes again (night %d)" % n.night)
	await to_stage(&"stuck")
	await ticks(30)
	cat.acts.rest = &"sleep"
	Bus.spells_end.emit(&"sleep")
	await ticks(60)
	expect(n.is_on() and cat.acts.rest != &"sleep" and cat.pose != &"sleep", "nobody sleeps beside two boots that kick (%s)" % cat.pose)
	await to_work([&"list", &"gift"])
	await ticks(30)
	var d: Dictionary = JSON.parse_string(JSON.stringify(n.pack()))
	n.unpack({})
	n.unpack(d)
	expect(n.gave.size() == 3 and n.jokes.gift_kind == "hat" and n.boot_at is Transform3D, "saved at work: %d presents, a parcel for the cat ('%s'), a boot (%s)" % [n.gave.size(), n.jokes.gift_kind, n.boot_at is Transform3D])
	await to_work([&"list", &"gift"])
	n.jokes.steal()
	await until(func() -> bool: return n.stage == &"chase", 3.0)
	d = JSON.parse_string(JSON.stringify(n.pack()))
	n.unpack({})
	n.unpack(d)
	expect(is_instance_valid(n.jokes.cap), "saved in the chase: the cap is still there")
	await to_work([&"sack", &"snack", &"list"])
	expect(await until(func() -> bool: return is_instance_valid(n.he.held("l")), 40.0), "he holds something to eat")
	var bite := n.he.held("l") as Prop
	n.jokes.steal()
	await until(func() -> bool: return n.stage == &"chase", 3.0)
	await ticks(30)
	expect(not is_instance_valid(bite) or not bite.carried and not bite.freeze, "the cap is stolen in the middle of a bite: the biscuit falls")
	await to_work([&"sack"])
	expect(await until(func() -> bool: return n.stage == &"away" and n._on_back, 60.0), "he takes the sack on his back")
	cat.teleport(n.sack.global_position, 0.0)
	cat.ride(n.jokes._seat, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), &"sit")
	var saved := cat.rescues
	expect(await until(func() -> bool: return n.stage == &"cork", 60.0), "he goes with a cat in the sack")
	await ticks(60)
	expect(cat.rescues == saved and cat.mode != Cat.Mode.RIDE and cat.global_position.x > n._hearth(0, 0.3).x, "the cat stays in the room (%s, %s)" % [Cat.Mode.keys()[cat.mode], cat.global_position.snappedf(0.1)])
	expect(n.gave.size() == 3, "he had no time for them, and three presents lie there: %d" % n.gave.size())


func _save() -> void:
	await to_stage(&"stuck")
	var early := n.pack()
	expect(int(early.night) == -1, "saved while he hangs there: he comes again")
	n.pulls = 3
	await until(func() -> bool: return n.stage == &"work", 25.0)
	var d: Dictionary = JSON.parse_string(JSON.stringify(n.pack()))
	n.unpack({})
	expect(n.night == -1 and n.gave.is_empty() and n.soot.laid.is_empty(), "a new life knows nothing")
	n.unpack(d)
	expect(n.night >= 0 and n.gave.size() == 3 and not n.is_on() and n.morning_due, "the saved one knows that he was here, with %d presents and %d prints" % [n.gave.size(), n.soot.laid.size()])
	var real := VisitorNight._today()
	var was := World.clock.day
	n.date = real
	n.night = -1
	World.clock.set_time(22.0, 3)
	expect(n.due() == (real == ""), "in the third night on any other day (today: %s)" % real)
	n.date = "old"
	expect(n.due() == true, "on this evening or in the third night: due")
	World.clock.set_time(23.0, was)


func _cost() -> void:
	var t0 := 0
	var all := 0
	for i in 200:
		t0 = Time.get_ticks_usec()
		n._physics_process(1.0 / 60.0)
		all += Time.get_ticks_usec() - t0
	expect(all / 200.0 < 20.0, "%.1f us in a tick while nobody is there" % (all / 200.0))


func _body() -> void:
	(load("res://tests/t_cat_studio.gd") as GDScript).call("studio", World.stage)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var t0 := Time.get_ticks_usec()
	var he := VisitorBody.new()
	World.stage.add_child(he)
	print("  built in %.2f s %s" % [(Time.get_ticks_usec() - t0) / 1e6, VisitorMake.log_text])
	for m: MeshInstance3D in he.skel.get_children(): print("  %s %d triangles" % [m.name, m.mesh.surface_get_array_index_len(0) / 3])
	expect(VisitorBody.meshes().size() == 11, "%d meshes" % VisitorBody.meshes().size())
	await sheet("visitor_body", [[Vector3(-2.2, 1.2, -4.4), Vector3(0, 0.95, 0), 24.0], [Vector3(4.6, 0.9, -1.2), Vector3(0, 0.95, 0), 24.0], [Vector3(1.0, 1.4, 5), Vector3(0, 0.95, 0), 24.0]], 3, 480)
	await sheet("visitor_near", [[Vector3(-0.35, 1.52, -1.35), Vector3(0, 1.56, -0.05), 18.0], [Vector3(1.0, 1.7, -0.8), Vector3(0, 1.56, 0.0), 22.0],
		[Vector3(-0.5, 0.3, -1.6), Vector3(0, 0.75, 0.0), 40.0], [Vector3(-0.9, 1.1, -0.9), Vector3(-0.35, 1.05, 0.0), 40.0]], 2, 480)


# =====================================================================  the whole evening, as a person has it

var _strip: Array[Image] = []
var _strip_on := false


## One picture every few seconds, from the camera of the game.
func _roll(every: float) -> void:
	_strip_on = true
	while _strip_on:
		_strip.append(await picture(320))
		if _strip.size() >= 30: _cut()
		await secs(every)


func _cut() -> void:
	var nr := 1
	while FileAccess.file_exists(dir.path_join("visitor_night%d.jpg" % nr)): nr += 1
	paste("visitor_night%d" % nr, _strip, 6)
	_strip.clear()


func _physics_process(dt: float) -> void:
	super(dt)
	if bot: bot.now += dt


var bot: WholeBot
var _pages := 0


## The diary opens in the middle of everything. Somebody reads it and goes on.
func _reads() -> void:
	Bus.state_changed.connect(func(s: StringName) -> void:
		if s != &"paused": return
		_pages += 1
		print("      a page opens, %s, %s" % [World.clock.text(), n.stage])
		await secs(2.0)
		_cut()
		await picture(960)
		await snap("visitor_page%d" % _pages, 960)
		if World.state == &"paused": await press("pause"))


func _night() -> void:
	for f in DirAccess.get_files_at(dir): if f.begins_with("visitor_night"): DirAccess.remove_absolute(dir.path_join(f))
	game_view()
	expect(World.state == &"title", "the title")
	await secs(3.0)
	(World.ui as Ui).menu.page.press()
	await secs(1.0)
	(World.ui as Ui).menu.page.press()
	expect(await until(func() -> bool: return World.state == &"playing", 30.0), "a new life")
	bot = WholeBot.new(self, 4)
	bot.ends = 1e9
	_reads()
	await secs(4.0)
	print("      it is %s of day %d, due %s" % [World.clock.text(), World.clock.day, n.due()])
	if not World.args.has("whole"): World.clock.set_time(20.93)
	expect(n.due(), "tonight he comes")
	if World.args.has("film"): _roll(4.0)
	await bot.walk_to(Vector3(-3.0, 0, 1.6))
	var robin := World.human as Human
	expect(await until(func() -> bool: return robin.mind.scene != null and robin.mind.scene.id == &"visitor_night", 45.0), "Robin goes to bed early")
	expect(await until(func() -> bool: return n.is_on(), 100.0), "bells, %s, Robin sleeps: %s" % [World.clock.text(), robin.motion.face.asleep])
	expect(await until(func() -> bool: return n.stage == &"stuck", 25.0), "two boots")
	await secs(3.0)
	print("      way: ", await bot.walk_to(n._hearth(0.0, 1.0), 0.2))
	await _to_boots()
	hold("mouth")
	await until(func() -> bool: return cat.bite.on, 1.5)
	expect(cat.bite.on and cat.bite.grip is VisitorNight.BootGrip, "teeth in a boot (cat %s)" % cat.global_position.snappedf(0.01))
	hold("back")
	expect(await until(func() -> bool: return n.stage != &"stuck", 8.0), "he is out after %d pulls, %.1f s" % [n.pulls, n.t])
	release("back")
	release("mouth")
	expect(await until(func() -> bool: return n.stage == &"work", 30.0), "he works")
	await secs(3.0)
	cat.meow(&"ask")
	if World.args.has("thief"):
		await until(func() -> bool: return n.gave.size() >= 1, 90.0)
		n.jokes.steal()
		await bot.walk_to(Vector3(-3.0, 0, 1.6), 0.3, true)
	if World.args.has("loud"):
		await secs(6.0)
		n.bang(0.9, cat.global_position)
		expect(await until(func() -> bool: return n.searching, 60.0), "Robin comes to look")
		expect(await until(func() -> bool: return n.stage == &"work", 120.0), "and goes back to bed")
	await bot.walk_to(Vector3(-2.6, 0, 3.0))
	expect(await until(func() -> bool: return n.stage == &"away", 330.0), "his work is done, %s, %.0f s: %d presents, %s" % [World.clock.text(), n.age, n.gave.size(), n.jokes.gift_kind])
	await bot.walk_to(n._hearth(1.0, 2.0))
	expect(await until(func() -> bool: return n.stage == &"cork", 60.0), "stuck again")
	await secs(3.0)
	await bot.walk_to(n._hearth(0.0, 0.9), 0.2)
	for i in 4:
		if n._pushed: break
		await _to_boots()
		await press("jump")
		await secs(1.2)
	expect(n._pushed, "a push from below")
	expect(await until(func() -> bool: return not n.is_on(), 15.0), "gone, %s" % World.clock.text())
	expect(n.boot_at is Transform3D and n.gave.size() == 3, "one boot, three presents")
	await secs(6.0)
	expect(_pages == 1, "one page in the diary (%d)" % _pages)
	if is_instance_valid(n.jokes.gift):
		await bot.walk_to(n.jokes.gift.global_position, 0.3)
		for i in 5:
			if not is_instance_valid(n.jokes.gift) or n.jokes.gift_kind == "coal": break
			var g := n.jokes.gift.global_position
			World.cam.yaw = atan2(cat.global_position.x - g.x, cat.global_position.z - g.z)
			await press("forward", 0.25)
			await press("paw")
			await secs(0.6)
		print("      parcel: '%s', wears %s" % [n.jokes.gift_kind, (World.sim as Sim).wear.head])
	if World.clock.hour < 6.3: World.clock.set_time(6.42)
	await bot.walk_to(Vector3(-2.4, 0, 2.9))
	expect(await until(func() -> bool: return robin.mind.scene != null and robin.mind.scene.id == &"visitor_morning", 60.0), "Robin finds it, %s" % World.clock.text())
	expect(await until(func() -> bool: return robin.global_position.distance_to(VisitorNight.TREE) < 1.9 and robin.motion.face.asleep == false, 60.0), "and stands before the presents")
	await secs(25.0)
	_strip_on = false
	_cut()


## The nose before the boots, with the stick.
func _to_boots() -> void:
	var to := (n._boots[0].global_position + n._boots[1].global_position) * 0.5
	hold("forward")
	await until(func() -> bool:
		World.cam.yaw = atan2(cat.global_position.x - to.x, cat.global_position.z - to.z)
		return Vector2(cat.global_position.x - to.x, cat.global_position.z - to.z).length() < 0.42, 2.0)
	release("forward")
	await secs(0.2)

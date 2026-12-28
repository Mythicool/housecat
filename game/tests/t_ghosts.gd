extends CatBench
## What nobody will believe. Parts: walls pounce robin (things in the walls), lives two eyes (nine lives), mirror once (the mirror), save cost review, and film filmrobin filmlives filmmirror with a window, speed on a computer that nobody else uses
##   WITH="src/goat/ghosts src/goat/boot.gd src/house/light.gd src/sim/save.gd src/audio tests/t_ghosts.gd" bash tools/hp.sh <<< "g 200 --auto=t_ghosts --mods=core,gen,house,props,cat,human,sim,goat --mind --only=walls,pounce"

var cat: Cat
var hunt: WallHunt
var lives: NineLives
var mirror: MirrorCat
var tricks := {}                 ## id -> how often
var words: Array[String] = []    ## of the tricks
var said: Array[String] = []
var thoughts: Array[String] = []


func go() -> void:
	cat = World.cat as Cat
	hunt = Ghosts.me.walls
	lives = Ghosts.me.lives
	mirror = Ghosts.me.mirror
	World.set_state(&"playing")
	(World.sim as Sim).begin_life()
	Bus.trick.connect(func(id: StringName, w: String, _p: int, _at: Vector3) -> void:
		tricks[id] = int(tricks.get(id, 0)) + 1
		words.append(w))
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	Bus.thought.connect(func(w: String, _s: float) -> void: thoughts.append(w))
	if robin():
		robin().mind.has_day = false
		robin().teleport(Vector3(4.2, 0.0, -3.4), 0.0)
	if Cucumber.now: Cucumber.now.process_mode = Node.PROCESS_MODE_DISABLED
	World.clock.set_time(14.2)
	World.clock.running = true
	await secs(0.5)
	for part: String in World.arg("only", "walls,pounce,robin,lives,two,eyes,mirror,once,save,cost,review").split(","):
		Ghosts.me.stop()
		hunt.rest = 0.0
		lives.rest = 0.0
		lives.on = part in ["lives", "two", "eyes", "save", "cost", "filmlives", "speed"]
		mirror.on = part in ["mirror", "once", "save", "cost", "filmmirror", "speed"]
		mirror.over = false
		tricks.clear()
		words.clear()
		said.clear()
		thoughts.clear()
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


## A bare piece of wall in this room, with so much free floor before it: [WallRing, x].
func bare(room: StringName, far := 1.8) -> Array:
	var ring := WallRing.of(room)
	for i in int(ring.long / 0.2):
		var x := i * 0.2
		var free := true
		for off: float in [-0.4, -0.2, 0.0, 0.2, 0.4]:
			var p := Vector2(x + off, 0.25)
			var at := ring.place(p)
			free = free and ring.hole(p).is_empty() and World.ray(at + ring.out(p.x) * far, at, World.SOLID | World.L_PROPS).is_empty()
			for k in int(far / 0.2): free = free and not cat.finder.is_blocked(ring.place(Vector2(x + off, 0.0)) + ring.out(x) * (0.2 + 0.2 * k))
		if free: return [ring, x]
	return []


## The cat stands this far before a wall and looks at it.
func before(ring: WallRing, x: float, far := 0.9) -> void:
	var out := ring.out(x)
	var at := ring.place(Vector2(x, 0.0)) + out * far
	await stand(Vector3(at.x, 0.0, at.z), atan2(out.x, out.z))


func listen_and_meow() -> void:
	hold("sense")
	await ticks(20)
	press("meow")
	await ticks(20)
	release("sense")


# =====================================================================  the walls

func _walls() -> void:
	for room: StringName in [&"living", &"kitchen", &"hall", &"bedroom", &"office", &"bath", &"utility"]:
		var r := WallRing.of(room)
		var worst := 0.0
		for i in 60:
			var x := r.long * i / 60.0
			worst = maxf(worst, absf(r.way(x, r.nearest(r.place(Vector2(x, 1.0))))))
		expect(worst < 0.06, "%s: %.1f m of wall, %d openings, a place finds its wall again (%.3f)" % [room, r.long, r.holes.size(), worst])
	var w := bare(&"hall", 1.4)
	expect(not w.is_empty(), "there is a bare wall in the hall")
	if w.is_empty(): return
	await before(w[0], w[1])
	press("meow")
	await ticks(30)
	expect(not hunt.on, "a meow alone does nothing")
	await stand(Vector3(-3.0, 0.0, 0.6), PI * 0.5)
	await listen_and_meow()
	expect(not hunt.on, "in the middle of the room nothing answers")
	await before(w[0], w[1])
	await listen_and_meow()
	expect(hunt.on and hunt.things.size() == WallHunt.MANY, "to listen and to meow at a bare wall: %d of them" % hunt.things.size())
	expect(hunt._start > 0.0 and cat.attention == hunt._eye, "first it knocks, and the cat looks there")
	expect(await until(func() -> bool: return hunt._start <= 0.0, 3.0), "then they come out")
	expect(thoughts.any(func(t: String) -> bool: return t.contains("FIFTEEN")), "%s" % [thoughts])
	var far := 0.0
	var high := 0
	var hidden := 0
	var outside := 0
	var stuck := {}
	var was := {}
	for i in 60 * 30:
		await get_tree().physics_frame
		for t in hunt.things:
			if t.is_high(): high += 1
			if t.behind: hidden += 1
			if t.at.y < -0.05 or t.at.y > Plan.CEIL or Plan.room_at(t.at) == &"outside": outside += 1
			if i % 60 == 0:
				far += t.at.distance_to(was.get(t.nr, t.at))
				if t.at.distance_to(was.get(t.nr, Vector3.INF)) < 0.02 and t.behind == null: stuck[t.nr] = int(stuck.get(t.nr, 0)) + 1
				else: stuck[t.nr] = 0
				was[t.nr] = t.at
				if int(stuck[t.nr]) == 9: expect(false, "number %d does not move: at %s, state %d" % [t.nr, t.at, t.state])
	expect(outside == 0, "all of them stay in the house (%d)" % outside)
	expect(far > 200.0, "they have run %.0f m in half a minute" % far)
	expect(high > 1500 and hidden > 300, "some are high up (%d), some sit behind things (%d)" % [high, hidden])
	expect(hunt.things.filter(func(t: WallThing) -> bool: return t.ring == w[0]).size() >= 4, "and some are always in the room of the cat")
	await stand(Vector3(3.4, 0.0, 1.2))
	await secs(1.2)
	expect(hunt.things.filter(func(t: WallThing) -> bool: return t.ring == WallRing.of(&"bedroom")).size() >= WallHunt.HERE, "they come along into the bedroom")
	hunt.left = 0.05
	expect(await until(func() -> bool: return not hunt.on, 1.0), "after three minutes it is over")
	expect(cat.attention == null and not cat._paces.has(WallHunt.WHO), "the cat looks where it wants again")
	await before(w[0], w[1])
	await listen_and_meow()
	expect(not hunt.on, "the wall is tired and does not answer at once")


# =====================================================================  the pounce

## Puts one of them there, and nothing may take it away.
func one_at(ring: WallRing, p: Vector2) -> WallThing:
	hunt._think = 99.0
	for t in hunt.things: t.put(WallRing.of(&"utility" if ring.space != &"utility" else &"bath"), Vector2(1.0, 2.5))
	var t: WallThing = hunt.things[0]
	t.put(ring, p)
	t._wait = 99.0
	return t


func _pounce() -> void:
	var w := bare(&"hall")
	var ring: WallRing = w[0]
	var x: float = w[1]
	await before(ring, x, 1.5)
	hunt.begin(ring, Vector2(x, 0.3))
	await until(func() -> bool: return hunt._start <= 0.0, 3.0)
	one_at(ring, Vector2(x, WallThing.LOW))
	World.cam.pitch = -0.25
	hold("stalk")
	await secs(1.2)
	expect(cat.stalking and hunt.things[0].fear < 0.1, "a cat that creeps frightens nobody (%.2f)" % hunt.things[0].fear)
	release("stalk")
	expect(await until(func() -> bool: return hunt.count == 1, 1.5), "the pounce has caught it: %s" % [words])
	expect(tricks.get(&"greeble", 0) == 1 and words.has("Caught nothing"), "and it was nothing")
	await ticks(5)
	expect(cat._paces.get(WallHunt.WHO, 1.0) > 1.3, "one and a half seconds of speed")
	await secs(0.5)
	expect(hunt.things.any(func(t: WallThing) -> bool: return t.at.distance_to(cat.global_position) < 2.0), "and the next one comes along at once")
	await before(ring, x, 1.5)
	one_at(ring, Vector2(x, WallThing.LOW))
	hold("stalk")
	await secs(1.2)
	release("stalk")
	expect(await until(func() -> bool: return hunt.count == 2, 1.5) and words.has("Nothing, twice"), "twice: %s" % [words])
	# through a wall nothing is caught
	var before_ := hunt.count
	var at := ring.place(Vector2(x, 0.1)) - ring.out(x) * 0.22
	var other := WallRing.of(Plan.room_at(at))
	await before(ring, x, 0.4)
	var behind := one_at(other, Vector2(other.nearest(at), 0.05))
	behind.at = at
	behind.state = WallThing.SIT
	cat.leap.hop()
	await secs(0.6)
	expect(hunt.count == before_, "but not through a wall")
	# a cat that runs frightens them
	await before(ring, x, 1.6)
	hunt._hurry = 0.0                            # after a catch they are too surprised to run
	var t := one_at(ring, Vector2(x, WallThing.LOW))
	var start := t.at
	hold("run")
	hold("forward")
	expect(await until(func() -> bool: return t.at.distance_to(start) > 0.5, 1.5), "one that is run at runs away")
	release("forward")
	release("run")
	# one crosses the floor before the cat and stops there
	await before(ring, x, 1.7)
	one_at(ring, Vector2(x, 2.4))
	hunt.lure(cat)
	expect(await until(func() -> bool: return t.is_quiet(), 2.0) and t.at.y < 0.05 and t.at.distance_to(cat.global_position) < 1.7, "one runs over the floor and stops in the open, %.2f m away" % t.at.distance_to(cat.global_position))
	await _vase(ring)
	await _ceiling(ring, x)
	await _last_one(ring, x)


## It sits behind a vase on the floor.
func _vase(ring: WallRing) -> void:
	await stand(Vector3(-3.2, 0.0, 0.4), PI * 0.5)
	hunt._hurry = 0.0
	var vase := Props.make(&"vase", Kit.put(-4.6, 0.002, 0.4), {}, false)
	await secs(0.6)
	var t := one_at(ring, Vector2(1.0, 0.5))
	t.at = vase.center() + Vector3(-0.3, 0.2, 0.0)
	t.hop_behind(vase, cat.global_position)
	await secs(0.8)
	t._wait = 99.0
	expect(t.behind == vase and t.at.distance_to(cat.global_position) > vase.center().distance_to(cat.global_position), "it sits behind the vase")
	await secs(3.0)
	expect(vase.global_basis.y.y > 0.98, "which rattles and does not fall (%.3f)" % vase.global_basis.y.y)
	var had := hunt.count
	var from := vase.global_position
	await stand(Vector3(-3.3, 0.0, 0.4), PI * 0.5)
	World.cam.pitch = -0.25
	hold("stalk")
	await secs(1.2)
	release("stalk")
	expect(await until(func() -> bool: return hunt.count > had, 1.5), "a pounce at the vase catches it")
	await secs(0.6)
	expect(not is_instance_valid(vase) or vase.is_broken or vase.global_position.distance_to(from) > 0.15 or vase.global_basis.y.y < 0.7, "and the vase has a bad day")


func _ceiling(ring: WallRing, x: float) -> void:
	await before(ring, x, 1.0)
	var t := one_at(ring, Vector2(x, Plan.CEIL + 0.9))
	expect(t.at.y > 2.5, "one sits on the ceiling above the cat")
	hunt._ear = 0.0
	press("meow")
	expect(await until(func() -> bool: return t.dazed > 1.0, 2.0) and t.at.y < 0.1, "a meow, and it falls down and is dizzy: %.2f m" % t.at.y)
	var quiet_one := one_at(ring, Vector2(x + 1.0, 0.4))
	quiet_one._wait = 99.0
	hunt._ear = 0.0
	press("meow")
	await secs(0.3)
	expect(await until(func() -> bool: return hunt.signs._rings.size() > 0, 1.5), "one that sits on the wall answers with a knock")


func _last_one(ring: WallRing, x: float) -> void:
	while hunt.things.size() > 1: hunt.things.pop_back()
	hunt.count = WallHunt.MANY - 1
	await before(ring, x, 1.4)
	var t := one_at(ring, Vector2(x, WallThing.LOW))
	hunt._catch(t, cat)
	expect(tricks.has(&"greeble_all") and not hunt.on, "the fifteenth ends it: %s" % [words.slice(-2)])
	expect(Ghosts.me.best == WallHunt.MANY, "and it is the best hunt of this life")
	await secs(0.2)
	expect(hunt.things.is_empty(), "nothing is left")


# =====================================================================  Robin

func _robin() -> void:
	var h := robin()
	h.stop()
	h.teleport(Vector3(-2.6, 0.0, -0.4), 0.0)
	World.clock.set_time(20.0)
	await secs(0.5)
	var light := World.light as HouseLight
	var before_ := light.lamps.keys().filter(func(id: StringName) -> bool: return light.is_on(id))
	var w := bare(&"hall", 1.4)
	await before(w[0], w[1], 1.0)
	hunt.begin(w[0], Vector2(w[1], 0.3))
	await until(func() -> bool: return hunt._start <= 0.0, 3.0)
	hunt.left = 500.0
	hunt._asked = 0.1
	expect(await until(func() -> bool: return h.mind.scene != null and h.mind.scene.id == WallRobin.ID, 25.0), "Robin comes to see what the cat sees")
	expect(await until(func() -> bool: return tricks.has(&"believe"), 45.0), "and knocks. The wall ends the song: %s" % [said])
	expect(await until(func() -> bool: return said.any(func(s: String) -> bool: return s.contains("NOTHING")), 10.0), "%s" % [said])
	expect(await until(func() -> bool: return WallRobin.lamps_in(&"").all(func(id: StringName) -> bool: return light.is_on(id)), 60.0), "every lamp of the house burns: %s" % [light.lamps.keys().filter(func(id: StringName) -> bool: return not light.is_on(id))])
	var sim := World.sim as Sim
	sim._power(false)
	expect(not light.is_on(&"floor_lamp") and not light.is_on(&"ceiling_office"), "a power cut is stronger")
	hunt.finish()
	sim._power(true)
	World.clock.set_time(20.1)
	await secs(1.5)
	var after := light.lamps.keys().filter(func(id: StringName) -> bool: return light.is_on(id))
	expect(light._kept.is_empty() and light._asked.is_empty(), "nobody asks for light any more")
	before_.sort()
	after.sort()
	expect(after == before_, "and the lamps are as they were: %s, %s" % [before_, after])
	World.clock.set_time(14.2)
	await secs(0.5)


# =====================================================================  nine lives

const HIGH := Vector3(-3.0, 2.05, 0.7)          ## the living room, above bare floor
## So many lamps light the picture layer of the other cats.
func lamps_that_light() -> int:
	return World.light.lamps.values().reduce(func(n: int, l: Dictionary) -> int: return n + int((l.light as Light3D).light_cull_mask & NineLives.LAYER != 0), 0)


const PLACES := [HIGH, Vector3(-4.3, 2.05, 1.1), Vector3(-5.0, 2.05, 2.4)]

## Falls from there without bones, and does not survive it.
func fall(from := HIGH) -> void:
	cat.teleport(from, 0.6)
	World.cam.yaw = 0.6
	cat.flop()


func until_changed() -> bool: return await until(func() -> bool: return lives.stage == NineLives.FLIES, 4.0)


func _lives() -> void:
	await stand(Vector3(HIGH.x, 0.0, HIGH.z), 0.6)
	var spoon := Props.make(&"hair_tie", Kit.put(HIGH.x, 0.02, HIGH.z - 0.2), {}, false)
	await ticks(20)
	(cat.get_node(^"Mouth") as CatMouth)._grab(spoon)
	var guide := (World.cam as CatCamera).guide
	Bus.trick.emit(&"test", "Something great", 50, cat.global_position)
	var eye := World.cam.global_position
	fall()
	expect(await until(func() -> bool: return lives.stage == NineLives.LIES, 1.5) and cat.locked, "two metres down without bones: %.1f m/s, that was one life" % cat.stunt.limp.fell_at)
	expect(await until_changed(), "somebody else comes, after %d tries" % lives._tries)
	eye = lives._old_view.origin
	var from := cat.global_position
	expect(lives.spares.size() == 1 and lives.used == 1 and tricks.get(&"life", 0) == 1, "one lies there, one is here, eight are left")
	if lives.spares.is_empty(): return
	var spare := lives.spares[0]
	expect(spare.body.at.distance_to(lives._body) < 0.35 and spare.body.at.y < 0.1 and from.distance_to(lives._body) > 1.0, "the new one starts %.2f m away from it" % from.distance_to(lives._body))
	var covered := [0.06, 0.30].all(func(y: float) -> bool: return not World.ray(eye, from + Vector3.UP * y, World.SOLID).is_empty() or absf((-lives._old_view.basis.z).angle_to(from - eye)) > 0.6)
	expect(covered, "where nobody has seen it: %s" % [lives._best])
	await wait(2)
	var bones := (cat.get_meta("body") as CatBody).skel
	var hips := (bones.global_transform * bones.get_bone_global_pose(0)).origin
	expect(hips.distance_to(cat.global_position) < 0.4, "and it does not fly there through the room: drawn %.2f m from its paws" % hips.distance_to(cat.global_position))
	expect(Tricks.me.run.has(&"test") and Tricks.me.run.has(&"life"), "the run goes on: %s" % [words])
	expect(cat.holding == null or cat.holding == spoon and spoon.global_position.distance_to(cat.global_position) < 0.5, "what is in the mouth is there too (%s)" % cat.holding)
	await secs(1.6)
	expect(lives.stage == NineLives.NONE and not cat.locked and not cat.driver.is_valid() and (World.cam as CatCamera).guide == guide, "the player has it in the hand, and the eye is where it was")
	expect(cat.global_position.distance_to(from) > 0.45 and cat.mode == Cat.Mode.GROUND and cat.global_position.distance_to(lives._to) < 0.3, "it has walked out by itself, %.2f m" % cat.global_position.distance_to(from))
	expect(Tricks.me.run.is_on(), "and there is still time for the next trick: %.1f s" % Tricks.me.run.left)
	fall(PLACES[1])                              # not onto the other one: who touches it has met themselves
	await secs(1.0)
	expect(lives.stage == NineLives.NONE and lives.used == 1, "the next life not before %d s" % NineLives.REST)
	cat.stunt.rise()
	await stand(lives._to, 0.0)
	expect(await until(func() -> bool: return spare.stage != SpareCat.LIES, 7.0), "the first one gets up")
	expect(await until(func() -> bool: return spare.stage == SpareCat.WASHES, 3.0), "sits, and washes a paw")
	await stand(Vector3(-5.6, 0.0, 4.2), 2.4)
	expect(await until(func() -> bool: return spare.is_gone, 40.0), "goes round a corner and is gone (%.1f m from there)" % spare.body.at.distance_to(lives._body))
	expect(not spare.body.visible and SecondCat._pool.has(spare.body), "and waits for the next time")
	expect(lamps_that_light() == World.light.lamps.size(), "all %d lamps would light the next one" % World.light.lamps.size())
	# a bed is soft
	lives.rest = 0.0
	var bed := World.ray(Vector3(4.6, 2.0, 2.8), Vector3(4.6, 0.1, 2.8), World.SOLID)
	if not bed.is_empty() and CatBounce.of(bed.collider) > 0.0:
		fall((bed.position as Vector3) + Vector3.UP * 1.95)
		await secs(1.4)
		expect(lives.stage == NineLives.NONE and lives.used == 1, "on a bed nobody dies")
		cat.stunt.rise()
	# from the top of a cupboard onto the head
	await stand(Vector3(HIGH.x, 0.0, HIGH.z))
	var floor_ := World.ray(HIGH, HIGH + Vector3.DOWN * 3.0, World.SOLID).collider as Object
	cat.stunt.spin.q = Quaternion(Vector3.RIGHT, 2.4)
	cat.stunt.lands(7.4, 1.8, floor_)
	expect(await until_changed() and lives.used == 2, "from a cupboard onto the head: the second one")
	await secs(1.5)
	lives.stop()
	lives.rest = 0.0
	lives.used = 8
	fall()
	await until_changed()
	await secs(0.4)
	expect(lives.used == 9 and thoughts.any(func(t: String) -> bool: return t.contains("COUNTING")), "after nine nobody is counting: %s" % [thoughts.slice(-2)])
	await secs(1.4)


func _two() -> void:
	for i in 3:
		lives.rest = 0.0
		if lives.stage == NineLives.NONE and cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
		await stand(PLACES[i] * Vector3(1, 0, 1))
		fall(PLACES[i])
		var came := await until_changed()
		for s in lives.spares: s._lies = 60.0
		expect(came == (i < 2) and lives.spares.size() == mini(i + 1, 2), "fall number %d: %d others" % [i + 1, lives.spares.size()])
		await secs(1.4)
	cat.stunt.rise()
	expect(SecondCat._pool.size() + 2 <= 3, "no more bodies than that were made (%d wait)" % SecondCat._pool.size())
	var movers: Array[Dictionary] = (World.light.get_node(^"MoverLamps") as MoverLamps).movers
	expect(movers.filter(func(m: Dictionary) -> bool: return m.bit == NineLives.LAYER).size() == 1, "both share the lamps of the first one")
	var one := lives.spares[0]
	await stand(one.body.at + Vector3(0.45, 0.0, 0.0), PI * 0.5)
	expect(await until(func() -> bool: return one.stage != SpareCat.LIES, 4.0), "who sniffs at it wakes it")
	await secs(0.6)
	cat.teleport(one.body.at + Vector3(0.1, 0.0, 0.0), PI * 0.5)
	expect(await until(func() -> bool: return one.is_gone, 1.0) and tricks.has(&"met"), "who touches it has met themselves: %s" % [words.slice(-1)])
	await ticks(3)
	expect(lives.spares.size() == 1 and movers.any(func(m: Dictionary) -> bool: return is_same(m.root, lives.spares[0].body.body)), "then the other one has them")


func _eyes() -> void:
	var h := robin()
	h.stop()
	h.body.wear("day")
	h.mind._wear = "day"
	LifeRobin._rest = 0.0
	await stand(Vector3(HIGH.x, 0.0, HIGH.z))
	h.teleport(Vector3(-3.0, 0.0, -1.6), PI)
	fall()
	expect(await until_changed(), "there are two")
	lives.spares[0]._lies = 60.0
	var seen := await until(func() -> bool:
		if h.mind.scene == null:
			var to: Vector3 = lives.spares[0].body.at.lerp(cat.global_position, 0.5) - h.global_position
			h.yaw = atan2(-to.x, -to.z)
			h.yaw_goal = h.yaw
			h.look(lives.spares[0].body.at)
		return h.mind.scene != null and h.mind.scene.id == LifeRobin.ID, 12.0)
	expect(seen, "Robin sees both")
	expect(await until(func() -> bool: return h.sees_nothing, 14.0) and not h.body.glasses, "and takes off the glasses: %s" % [said])
	await secs(1.2)
	var loose := LifeRobin._loose
	expect(loose != null and loose.global_position.distance_to(h.motion.hand_at(1)) < 0.08 and h.motion.hand_at(0).distance_to(loose.global_position) < 0.12 and loose._cloth.global_position.distance_to(h.motion.hand_at(0)) < 0.05, "they are in one hand, a cloth in the other (%.2f, %.2f m)" % [loose.global_position.distance_to(h.motion.hand_at(1)), h.motion.hand_at(0).distance_to(loose.global_position)])
	expect(not h.sees(cat, 9.0) and not h.sees_point(h.global_position + h.global_basis * Vector3(0, 1.4, -1.0)) and h.is_blind(), "without them Robin sees nothing")
	expect(await until(func() -> bool: return said.any(func(s: String) -> bool: return s.contains("SLEEP")), 10.0), "%s" % [said])
	expect(await until(func() -> bool: return not h.sees_nothing, 16.0) and h.body.glasses, "after %d s the glasses are back on" % LifeRobin.LONG)
	await ticks(4)
	expect(LifeRobin._loose == null and not is_instance_valid(loose), "and both hands are empty")
	# somebody calls in the middle of it
	h.mind._cancel()
	h.stop()
	LifeRobin._rest = 0.0
	h.mind.want(LifeRobin.ID, HumanMind.REACT, lives.spares[0].body if not lives.spares.is_empty() else null, 5.0)
	await until(func() -> bool: return LifeRobin._loose != null, 14.0)
	await secs(1.0)
	h.mind._cancel()
	await ticks(6)
	expect(h.sees_nothing and LifeRobin._loose == null and h.motion.arms.job[1] != HumanMotionArms.REACH, "who is called away puts them in the pocket and still sees nothing")
	expect(await until(func() -> bool: return not h.sees_nothing, 16.0) and h.body.glasses, "until the time is over")
	lives.stop()


# =====================================================================  the mirror

## On the counter of the bathroom, in the evening light. x: metres along the wall from the middle of the basin.
func at_the_mirror(x := -0.12) -> void:
	World.clock.set_time(18.5)
	await stand(BathParts.BASIN * Vector3(x, 0.86, 0.43), -PI * 0.5)
	World.cam.pitch = 0.05


func until_mirror(stage: int, seconds := 7.0) -> bool: return await until(func() -> bool: return mirror.stage == stage, seconds)


func jump_down() -> void: await stand(Vector3(1.55, 0.0, -3.2), 0.0)


static func hips(of: CatBody) -> Vector3: return (of.skel.global_transform * of.skel.get_bone_global_pose(0)).origin


func is_as_before(guide: Callable) -> bool:
	await wait(2)
	var views := mirror.get_children().filter(func(n: Node) -> bool: return n is MirrorView and not n.is_queued_for_deletion())
	return mirror.stage == MirrorCat.OFF and mirror.view == null and mirror.other == null and views.is_empty() and World.cam.cull_mask & MirrorCat.LAYER != 0 and lamps_that_light() == World.light.lamps.size() and (World.cam as CatCamera).guide == guide and cat.attention == null and cat.wanted_look("puff") < 0.0


func _mirror() -> void:
	var guide := (World.cam as CatCamera).guide
	await at_the_mirror()
	expect(await until_mirror(MirrorCat.SAME, 12.0), "a cat that is still before the mirror sees one")
	if mirror.view == null: return
	await secs(1.3)
	var me := cat.get_meta("body") as CatBody
	var other := mirror.other
	expect(other.at.distance_to(cat.global_position) < 0.03 and hips(other.body).distance_to(hips(me)) < 0.02, "it does what Smokey does, at the place of Smokey")
	expect(World.cam.cull_mask & MirrorCat.LAYER == 0 and mirror.view._cam.cull_mask & World.SEE_CAT == 0, "only the mirror shows it, and nobody else")
	await wait(2)
	var worst := 0.0
	var glass := MirrorView.GLASS
	for p: Vector3 in [cat.global_position, me.skel.global_transform * me.skel.get_bone_global_pose(me.skel.find_bone("head")).origin, BathParts.TUB + Vector3(0, 0.6, 0.0), Vector3(0.4, 1.4, -4.2)]:
		var dot := mirror.view._cam.unproject_position(p) / Vector2(mirror.view._view.size)
		var shown := Vector2(glass.position.x + (1.0 - dot.x) * glass.size.x, glass.end.y - dot.y * glass.size.y)
		worst = maxf(worst, shown.distance_to(MirrorView.on_glass(MirrorView.inside(World.cam.global_position), MirrorView.inside(p) + Vector3.UP * mirror.view.low)))
	expect(worst < 0.01, "everything is where a mirror shows it, %.1f mm off" % (worst * 1000.0))
	expect(await until_mirror(MirrorCat.LATE) and mirror.over, "then something is wrong")
	await secs(1.2)
	expect(absf(mirror._now - float(mirror._film[0][0]) - MirrorCat.LAG) < 0.06, "it is %.2f s late" % (mirror._now - float(mirror._film[0][0])))
	expect(await until_mirror(MirrorCat.PUFF), "and then too early:")
	await secs(0.4)
	expect(other.body.puff > 0.4 and me.puff < 0.25, "it puffs up first, %.2f, Smokey %.2f" % [other.body.puff, me.puff])
	await secs(0.55)
	expect(me.puff > 0.3, "then Smokey does, %.2f" % me.puff)
	await until_mirror(MirrorCat.WASHES)
	await secs(1.3)
	expect(other.cat.pose == &"groom", "it washes a paw")
	expect(await until_mirror(MirrorCat.LEAVES) and tricks.get(&"mirror", 0) == 1, "and has seen enough: %s" % [words])
	expect(await until_mirror(MirrorCat.EMPTY) and not other.body.visible and other.at.distance_to(cat.global_position) > 0.3, "it is out of the picture, %.2f m from Smokey" % other.at.distance_to(cat.global_position))
	expect(await until_mirror(MirrorCat.AGAIN) and other.body.visible, "a second later it is back")
	await secs(0.3)
	expect(hips(other.body).distance_to(hips(me)) < 0.02 and thoughts.any(func(t: String) -> bool: return t.contains("NOTHING")), "as if nothing had happened: %s" % [thoughts.slice(-1)])
	await until_mirror(MirrorCat.OFF, 9.0)
	expect(await is_as_before(guide) and SecondCat._pool.has(other) and tricks.mirror == 1, "nothing is left of it")


func _once() -> void:
	var guide := (World.cam as CatCamera).guide
	mirror.over = true
	await at_the_mirror()
	await secs(12.0)
	expect(mirror.stage == MirrorCat.OFF, "never again")
	mirror.over = false
	await jump_down()
	await at_the_mirror(0.2)
	expect(await until_mirror(MirrorCat.SAME, 12.0), "in another life once more")
	await secs(0.5)
	await jump_down()
	expect(await until_mirror(MirrorCat.OFF, 3.0) and await is_as_before(guide) and not mirror.over, "who jumps down before anything is wrong may come back")
	await at_the_mirror()
	expect(await until_mirror(MirrorCat.LATE, 14.0), "then it begins again")
	await secs(0.5)
	await jump_down()
	expect(await until_mirror(MirrorCat.OFF, 3.0) and await is_as_before(guide) and mirror.over, "who leaves later has had it")
	mirror.over = false
	await stand(BathParts.BASIN * Vector3(-0.12, 0.86, 0.43), PI * 0.5)
	await secs(5.0)
	expect(mirror.stage == MirrorCat.OFF, "whoever turns the back on it sees nothing")


# =====================================================================  the saved life
## Ends everything the way the game does.
func end_by(why: String) -> void:
	var sim := World.sim as Sim
	match why:
		"paused", "title":
			World.set_state(StringName(why))
			await wait(5)
			World.set_state(&"playing")
		"save": sim._unpack(JSON.parse_string(JSON.stringify(sim._pack())))
		"carried":
			robin().hands.lift_cat()
			await ticks(4)
			robin().hands.free_cat()
		_: Bus.spells_end.emit(StringName(why))
	await ticks(6)


func _save() -> void:
	var w := bare(&"hall", 1.4)
	for why: String in ["paused", "save", "sleep", "carried", "bath_day", "title"]:
		await before(w[0], w[1], 1.0)
		hunt.rest = 0.0
		hunt.begin(w[0], Vector2(w[1], 0.3))
		await until(func() -> bool: return hunt._start <= 0.0, 3.0)
		WallRobin.light([&"ceiling_office", &"floor_lamp"], cat.global_position)
		hunt._catch(hunt.things[0], cat)
		await ticks(3)
		await end_by(why)
		if why == "paused":
			expect(hunt.on and hunt.count == 1, "a pause only stops the clock")
			hunt.stop()
			await ticks(4)
		expect(not hunt.on and hunt.things.is_empty() and cat.attention == null and World.light._kept.is_empty() and not World.light.is_on(&"ceiling_office"), "%s: nothing is left of it" % why)
	for why: String in ["paused", "save", "sleep", "carried", "title"]:
		cat.stunt.rise()
		lives.rest = 0.0
		await stand(Vector3(HIGH.x, 0.0, HIGH.z))
		fall()
		if why in ["sleep", "title"]: await until(func() -> bool: return lives.stage == NineLives.LIES, 2.0)          # in the middle of it
		else: expect(await until_changed(), "a spare cat, then %s" % why)
		LifeRobin.take_glasses()
		await ticks(6)
		await end_by(why)
		if why == "paused":
			expect(lives.spares.size() == 1, "a pause takes nobody away")
			await secs(1.5)
			lives.stop()
		await wait(3)
		expect(lives.stage == NineLives.NONE and lives.spares.is_empty() and not cat.locked and not cat.driver.is_valid() and not robin().sees_nothing and robin().body.glasses, "%s: nobody else is there" % why)
	cat.stunt.rise()
	var guide := (World.cam as CatCamera).guide
	for p: Array in [["save", MirrorCat.SAME], ["sleep", MirrorCat.LATE], ["save", MirrorCat.PUFF], ["carried", MirrorCat.WASHES], ["title", MirrorCat.LEAVES], ["save", MirrorCat.EMPTY], ["sleep", MirrorCat.AGAIN]]:
		mirror.over = false
		await jump_down()
		await at_the_mirror()
		var there := await until_mirror(p[1], 26.0)
		await ticks(5)
		await end_by(p[0])
		var before_it: bool = p[1] == MirrorCat.SAME
		mirror.on = false                        # it would begin again at once
		expect(there and mirror.over != before_it and await is_as_before(guide), "%s in part %d of the mirror: an ordinary mirror" % p)
		mirror.stop()
		mirror.on = true
	World.clock.set_time(14.2)
	mirror.over = true
	lives.used = 4
	Ghosts.me.best = 7
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Ghosts.me.pack()))
	Ghosts.me.unpack({})
	expect(Ghosts.me.best == 0 and lives.used == 0 and not mirror.over, "a new life knows nothing")
	Ghosts.me.unpack(kept)
	expect(Ghosts.me.best == 7 and lives.used == 4 and mirror.over, "the best hunt is kept, the lives that are used, and that the mirror has had its turn")
	expect(Save.fault(JSON.parse_string(JSON.stringify(Ghosts.me.pack())), Save.MORE.ghosts) == "", "and fits the form of the saved life")


# =====================================================================  review

func _review() -> void:
	var h := robin()
	h.mind._cancel()
	h.mind._wants.clear()
	h.stop()
	h.sleep(false)
	h.dress(14.2)
	h.mind._wear = "day"
	h.teleport(Vector3(-3.0, 0.0, -1.6), PI)
	await stand(Vector3(HIGH.x, 0.0, HIGH.z))
	var spare := SpareCat.new()
	spare.lie(SecondCat.snapshot(cat.get_meta("body")))
	spare._lies = 120.0
	lives.spares.append(spare)
	await stand(Vector3(HIGH.x + 0.9, 0.0, HIGH.z))
	await _review_requests(spare)
	_review_grips()
	_review_pyjamas(spare)
	await _review_cleanup(spare)
	_review_replay(spare)
	lives.stop()
	await _review_knock()
	_review_papers()
	_review_rubber()
	await _review_flight()
	await _review_basin()


## 12: an expired request must not spend the rest before the glasses come off.
func _review_requests(spare: SpareCat) -> void:
	var h := robin()
	var block := MindScene.new(h.mind, &"review_busy", HumanMind.STERN, null)
	h.mind.scene = block
	LifeRobin._rest = 0.0
	LifeRobin._wait = 0.0
	LifeRobin._saw = [0.0, 0.0]
	LifeRobin.tick(0.21, lives.spares)
	var asked := h.mind._wants.any(func(w: Dictionary) -> bool: return w.id == LifeRobin.ID)
	await secs(6.0)
	var waiting := LifeRobin._rest == 0.0 and LifeRobin._loose == null
	h.mind._cancel()
	var took := await until(func() -> bool: return is_instance_valid(LifeRobin._loose), 14.0)
	expect(asked and waiting and took and LifeRobin._rest > 70.0 and not spare.is_gone, "12: after a long scolding Robin still takes the glasses off")
	h.mind._cancel()
	LifeRobin.give_eyes_back()


## 13: another scene has already given both arms a new job.
func _review_grips() -> void:
	var h := robin()
	var loose := LooseGlasses.new(h)
	loose.hold()
	h.let_go("l")
	h.let_go("r")
	h.motion.play(&"flinch", null)
	loose.put_away()
	expect(h.motion.arms.grip[0] < 0.0 and h.motion.arms.grip[1] < 0.0 and h.motion.arms.job[0] == HumanMotionArms.PLAY and h.motion.arms.job[1] == HumanMotionArms.PLAY, "13: pocketing the glasses releases empty grips and keeps the new arm jobs")
	h.stop_play()


## 16 and 38: neither a fresh request nor one queued before changing clothes may invent glasses.
func _review_pyjamas(spare: SpareCat) -> void:
	var h := robin()
	h.mind._wants.clear()
	h.dress(0.0)
	h.mind._wear = "pyjama"
	LifeRobin._rest = 0.0
	LifeRobin._wait = 0.0
	LifeRobin._saw = [0.0, 0.0]
	LifeRobin.tick(0.21, lives.spares)
	var asked := h.mind._wants.any(func(w: Dictionary) -> bool: return w.id == LifeRobin.ID)
	h.mind._start(LifeRobin.ID, HumanMind.REACT, spare.body)
	expect(not asked and h.mind.scene == null and LifeRobin._loose == null and not h.sees_nothing, "16/38: pyjamas never produce a pair of glasses")
	h.mind._cancel()
	h.dress(14.2)
	h.mind._wear = "day"


## 18: spell cleanup can remove the glasses while their scene is still waiting.
func _review_cleanup(spare: SpareCat) -> void:
	var h := robin()
	h.mind._start(LifeRobin.ID, HumanMind.REACT, spare.body)
	var took := await until(func() -> bool: return is_instance_valid(LifeRobin._loose), 14.0)
	LifeRobin.give_eyes_back()
	var ended := await until(func() -> bool: return h.mind.scene == null, 12.0)
	expect(took and ended and LifeRobin._loose == null and not h.sees_nothing and h.body.glasses, "18: a scene whose glasses were removed ends without writing to them")
	h.mind._cancel()


## 30: a teleport is a cut, including the bones and face on either side.
func _review_replay(spare: SpareCat) -> void:
	var actor := OnceMore.Actor.new(cat.get_meta("body"), OnceMore.CAT)
	var a := actor.now()
	var b: Array = a.duplicate(true)
	b[0] = Transform3D((a[0] as Transform3D).basis, (a[0] as Transform3D).origin + Vector3.RIGHT * 3.0)
	actor.keep()
	actor.show(a, b, 0.25, 0.0)
	var cut := actor.body.global_position.is_equal_approx((a[0] as Transform3D).origin)
	actor.show(a, b, 0.75, 0.0)
	cut = cut and actor.body.global_position.is_equal_approx((b[0] as Transform3D).origin)
	actor.give_back()
	var made := OnceMore.me == null
	if made: World.stage.add_child(OnceMore.new())
	var o := OnceMore.me
	o._forget()
	var t := o._now
	Bus.trick.emit(&"life", "Spare cat", 60, spare.body.at)
	o.clip.assign([{"t": t - 1.0, "cat": actor.now(), "man": [], "things": {}}, {"t": t + 1.0, "cat": actor.now(), "man": [], "things": {}}])
	o.marks = [[t, "Spare cat", 60]]
	o.play()
	var hidden := not spare.body.is_on
	o._u = 1.2
	o._run(0.0)
	var shown := spare.body.is_on
	o.stop()
	expect(cut and hidden and shown and spare.body.is_on, "30: a replay cuts teleports, reveals the spare at its mark and gives its visibility back")
	if made: o.queue_free()


## 14: cancelling the knock wakes its wait before the next scene starts.
func _review_knock() -> void:
	var h := robin()
	var w := bare(&"hall", 1.4)
	var ring: WallRing = w[0]
	var x: float = w[1]
	var out := ring.out(x)
	h.teleport(ring.place(Vector2(x, 0.0)) + out * 0.42, atan2(out.x, out.z))
	hunt.begin(ring, Vector2(x, 0.3))
	hunt._asked = INF
	var s := MindScene.new(h.mind, &"review_knock", HumanMind.REACT, null)
	h.mind.scene = s
	WallRobin._knock(s)
	var knocked := await until(func() -> bool: return h.motion.arms.grip[1] > 0.99, 16.0)
	h.mind._cancel()
	expect(knocked and h.motion.arms.grip[1] < 0.0, "14: an interrupted knock gives back the right grip")
	h.stop()
	hunt.stop()


## 15: the same paper parents work with or without the optional UI module.
func _review_papers() -> void:
	var before_ui := World.ui
	var ui := Ui.new()
	ui.hud = Control.new()
	add_child(ui.root)
	ui.root.add_child(ui.hud)
	World.ui = ui
	var w := bare(&"hall", 1.4)
	hunt.begin(w[0], Vector2(w[1], 0.3))
	hunt._come_out()
	var used := lives.used
	lives.used = 1
	lives._count()
	expect(hunt._tally.get_parent() == ui.hud and ui.hud.get_children().any(func(n: Node) -> bool: return n is LifeSlip), "15: both ghost papers belong to the HUD that hides outside play")
	lives.used = used
	hunt._tally = null
	World.ui = before_ui
	ui.root.free()
	ui.free()
	hunt.stop()


## 28: rubber wall hits cost no life.
func _review_rubber() -> void:
	lives.on = true
	lives.rest = 0.0
	var eligible := lives.can()
	cat.rubber = 1.0
	var safe := not lives.can()
	cat.rubber = 0.0
	expect(eligible and safe, "28: rubber bones excludes an otherwise eligible hit")
	lives.on = false


## 17: the flight eye advances between physics ticks even in slow motion.
func _review_flight() -> void:
	lives.set_physics_process(false)
	var cam := cat.camera
	var own := cam.global_transform
	var old_scale := Engine.time_scale
	Engine.time_scale = 0.25
	for i in 60:
		await wait(1)
		if Engine.get_physics_interpolation_fraction() > 0.05: break
	lives._t = NineLives.FLIGHT * 0.5
	lives._old_view = Transform3D(own.basis, own.origin - Vector3.RIGHT * 3.0)
	lives._old_fov = cam.fov
	lives._arch = 0.0
	cam.global_transform = own
	lives._fly(0.0)
	var fraction := Engine.get_physics_interpolation_fraction()
	expect(fraction > 0.05 and cam.global_position.x > own.origin.x - 1.5, "17: the eye advances beyond the last physics tick in slow motion")
	Engine.time_scale = old_scale
	cam.global_transform = own
	lives.set_physics_process(true)


## 33: the view remains available until Robin has left the basin.
func _review_basin() -> void:
	var h := robin()
	h.teleport(Vector3(-3.0, 0.0, -1.6), PI)
	await at_the_mirror()
	var clear := mirror._is_due(cat)
	h.teleport(BathParts.BASIN * Vector3(0.0, 0.0, 0.86))
	expect(clear and not mirror._is_due(cat) and not mirror.over, "33: Robin at the basin postpones the only mirror scene")
	h.teleport(Vector3(-3.0, 0.0, -1.6), PI)
	await jump_down()


# =====================================================================  what it costs

func _cost() -> void:
	expect(not hunt.is_physics_processing(), "without a hunt nothing runs")
	var w := bare(&"hall", 1.4)
	await before(w[0], w[1], 1.0)
	hunt.begin(w[0], Vector2(w[1], 0.3))
	await until(func() -> bool: return hunt._start <= 0.0, 3.0)
	var sum := 0
	var worst := 0
	var draw := 0
	var n := 0
	for i in 600:
		await get_tree().physics_frame
		sum += hunt.cost_usec
		worst = maxi(worst, hunt.cost_usec)
		draw += hunt.signs.cost_usec
		n += 1
	print("    fifteen of them: %.3f ms in a tick, %.3f at most, to draw %.3f" % [sum / 1000.0 / n, worst / 1000.0, draw / 1000.0 / n])
	expect(sum / 1000.0 / n + draw / 1000.0 / n < 1.0, "less than one millisecond")
	hunt.stop()
	await stand(Vector3(HIGH.x, 0.0, HIGH.z))
	await secs(0.5)
	expect(lives.cost_usec < 60, "without another cat next to nothing: %.3f ms" % (lives.cost_usec / 1000.0))
	fall()
	var looks := 0
	var change := 0
	for i in 200:
		await get_tree().physics_frame
		if lives.stage == NineLives.LIES: looks = maxi(looks, lives.cost_usec)
		elif lives.stage == NineLives.FLIES and lives._t < 0.05: change = maxi(change, lives.cost_usec)
	expect(looks < 4000 and change < 14000 and not lives.spares.is_empty(), "to look for a place %.2f ms at most, the change itself %.2f ms" % [looks / 1000.0, change / 1000.0])
	if lives.spares.is_empty(): return
	var c := lives.spares[0].body
	lives.spares[0]._get_up()
	sum = 0
	n = 0
	for i in 200:
		await get_tree().process_frame
		sum += c.cost_usec + c.motion.cost_usec + lives.cost_usec
		n += 1
	expect(sum / 1000.0 / n < 1.5, "the other cat %.3f ms in a picture" % (sum / 1000.0 / n))
	lives.stop()
	cat.stunt.rise()
	await stand(Vector3(HIGH.x, 0.0, HIGH.z))
	await wait(3)
	var idle := mirror.cost_usec
	await at_the_mirror()
	await until_mirror(MirrorCat.SAME, 12.0)
	var begins := mirror.cost_usec
	sum = 0
	n = 0
	while mirror.stage in [MirrorCat.SAME, MirrorCat.LATE, MirrorCat.PUFF, MirrorCat.WASHES]:
		await get_tree().process_frame
		sum += mirror.cost_usec + mirror.other.cost_usec if mirror.other else 0
		n += 1
	expect(n > 100 and idle < 30 and begins < 14000 and sum / 1000.0 / maxi(n, 1) < 1.0, "the mirror: %.3f ms when nobody is there, %.2f ms to begin, then %.3f ms in a picture" % [idle / 1000.0, begins / 1000.0, sum / 1000.0 / maxi(n, 1)])
	mirror.stop()


## The longest picture for so many seconds, milliseconds.
func longest(seconds: float) -> float:
	var worst := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < seconds * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	return worst


## QUIET=1 TAG=x bash tools/gd.sh 240 --resolution 2560x1440 -- --auto=t_ghosts --mods=core,gen,house,props,cat,human,sim,goat --mind --only=speed
func _speed() -> void:
	await stand(Vector3(HIGH.x, 0.0, HIGH.z), 0.6)
	await secs(3.0)
	await perf("one cat", 3.0)
	print("    longest picture without a fall %.1f ms" % await longest(2.0))
	fall()
	print("    longest picture while a life is lost %.1f ms" % await longest(2.6))
	if not lives.spares.is_empty():
		lives.spares[0]._lies = 60.0
		await perf("a spare cat before the eye", 3.0)
	lives.stop()
	cat.stunt.rise()
	mirror.on = false
	await at_the_mirror()
	await secs(3.0)
	await perf("the bathroom", 3.0)
	print("    longest picture there %.1f ms" % await longest(2.0))
	mirror.on = true
	await until_mirror(MirrorCat.SAME, 12.0)
	print("    longest picture while the mirror begins %.1f ms" % await longest(1.4))
	await perf("the mirror shows a cat", 3.0)
	print("    longest picture until it is over %.1f ms" % await longest(9.0))
	expect(mirror.stage in [MirrorCat.AGAIN, MirrorCat.FADES, MirrorCat.OFF] and mirror.over, "it was all there")


# =====================================================================  to look at (needs a window)

## Sheets for the eye: the knock, one that crosses the floor, the catch, Robin at the wall. The paper on the screen needs "ui" in --mods and --ui.
func _film() -> void:
	var film := CatFilm.new(self)
	var w := bare(&"hall")
	var ring: WallRing = w[0]
	var x: float = w[1]
	var out := ring.out(x)
	await before(ring, x, 1.0)
	hunt.begin(ring, Vector2(x, 0.3))
	await secs(0.5)
	var wall := ring.place(Vector2(x, 0.25))
	await film.series("g13_knock", 8, 9, [wall + out * 1.7 + ring.along(x) * 0.9 + Vector3.UP * 0.35, wall + out * 0.3, 42.0])
	await until(func() -> bool: return hunt._start <= 0.0, 3.0)
	await before(ring, x, 1.7)
	one_at(ring, Vector2(x, 2.4))
	hunt.lure(cat)
	await film.series("g13_floor", 8, 6)
	hunt._look_at(hunt.things[0].at)
	await film.series("g13_catch_before", 4, 8)
	hunt._catch(hunt.things[0], cat)
	await film.series("g13_catch", 8, 3)
	for i in 7:
		hunt._catch(hunt.things[0], cat)
		await secs(0.2)
	await snap("g13_paper", 1280)
	hunt.stop()


## Robin at the wall, from the side that has room for an eye.
func _filmrobin() -> void:
	var film := CatFilm.new(self)
	var w := bare(&"hall")
	var ring: WallRing = w[0]
	var x: float = w[1]
	robin().stop()
	robin().teleport(Vector3(1.4, 0.0, 1.6), 0.0)
	hunt.rest = 0.0
	await before(ring, x, 1.0)
	hunt.begin(ring, Vector2(x, 0.3))
	await until(func() -> bool: return hunt._start <= 0.0, 3.0)
	hunt._asked = 0.0
	await until(func() -> bool: return said.any(func(s: String) -> bool: return s.contains("WALL")), 40.0)
	await secs(1.0)
	var chest := robin().global_position + Vector3.UP * 1.15
	var eye := chest + Vector3.BACK
	var most := 0.0
	for i in 16:
		var way := Vector3(1.9, -0.35, 0.0).rotated(Vector3.UP, TAU * i / 16.0)
		var h := World.ray(chest, chest + way, World.SOLID)
		var free := way.length() if h.is_empty() else chest.distance_to(h.position)
		if free <= most + 0.05: continue
		most = free
		eye = chest + way.normalized() * (free - 0.12)
	await film.series("g13_robin", 12, 20, [eye, chest, 66.0])
	hunt.stop()


## A life is lost: the fall, the eye that moves on, the one who comes, the one who washes, and Robin.
func _filmlives() -> void:
	var film := CatFilm.new(self)
	robin().stop()
	robin().teleport(Vector3(-3.6, 0.0, -1.5), PI)
	await stand(Vector3(HIGH.x, 0.0, HIGH.z), 0.6)
	fall()
	await film.series("g13_change", 16, 8)
	await secs(0.5)
	await film.series("g13_after", 4, 14)
	if lives.spares.is_empty(): return
	var spare := lives.spares[0]
	var there := spare.body.at
	await until(func() -> bool: return spare.stage != SpareCat.LIES, 6.0)
	await film.series("g13_washes", 16, 14, [cat.global_position + Vector3.UP * 0.45, there + Vector3.UP * 0.12, 34.0])
	# and Robin, who sees them both
	robin().mind._cancel()
	robin().stop()
	await stand(Vector3(-2.2, 0.0, -0.1), 2.0)
	LifeRobin._rest = 0.0
	robin().mind.want(LifeRobin.ID, HumanMind.REACT, spare.body if not spare.is_gone else null, 5.0)
	await until(func() -> bool: return said.any(func(w: String) -> bool: return w.contains("SMOKEY?") or w.contains("TWO")), 10.0)
	await secs(1.2)
	var head := robin().motion.head_at()
	await film.series("g13_glasses", 16, 46, [head - robin().global_basis.z * 1.5 + robin().global_basis.x * 0.5 + Vector3.DOWN * 0.2, head + Vector3.DOWN * 0.2, 46.0])


func _filmmirror() -> void:
	await at_the_mirror()
	if await until_mirror(MirrorCat.SAME, 12.0): await CatFilm.new(self).series("g13_mirror", 20, 34)

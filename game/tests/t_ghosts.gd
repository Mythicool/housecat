extends CatBench
## What nobody will believe. Parts: walls pounce robin save cost, and film with a window
##   WITH="src/goat/ghosts src/goat/boot.gd src/house/light.gd src/sim/save.gd src/audio tests/t_ghosts.gd" bash tools/hp.sh <<< "g 200 --auto=t_ghosts --mods=core,gen,house,props,cat,human,sim,goat --mind --only=walls,pounce"

var cat: Cat
var hunt: WallHunt
var tricks := {}                 ## id -> how often
var words: Array[String] = []    ## of the tricks
var said: Array[String] = []
var thoughts: Array[String] = []


func go() -> void:
	cat = World.cat as Cat
	hunt = Ghosts.me.walls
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
	for part: String in World.arg("only", "walls,pounce,robin,save,cost").split(","):
		Ghosts.me.stop()
		hunt.rest = 0.0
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


# =====================================================================  the saved life

func _save() -> void:
	var sim := World.sim as Sim
	var w := bare(&"hall", 1.4)
	for why: String in ["paused", "save", "sleep", "carried", "bath_day", "title"]:
		await before(w[0], w[1], 1.0)
		hunt.rest = 0.0
		hunt.begin(w[0], Vector2(w[1], 0.3))
		await until(func() -> bool: return hunt._start <= 0.0, 3.0)
		WallRobin.light([&"ceiling_office", &"floor_lamp"], cat.global_position)
		hunt._catch(hunt.things[0], cat)
		await ticks(3)
		match why:
			"paused":
				World.set_state(&"paused")
				await wait(5)
				World.set_state(&"playing")
				await ticks(3)
				expect(hunt.on and hunt.count == 1, "a pause only stops the clock")
				hunt.stop()
			"save": sim._unpack(JSON.parse_string(JSON.stringify(sim._pack())))
			"title":
				World.set_state(&"title")
				await wait(3)
				World.set_state(&"playing")
			"carried": robin().hands.lift_cat()
			_: Bus.spells_end.emit(StringName(why))
		await ticks(4)
		if why == "carried": robin().hands.free_cat()
		expect(not hunt.on and hunt.things.is_empty() and cat.attention == null and World.light._kept.is_empty() and not World.light.is_on(&"ceiling_office"), "%s: nothing is left of it" % why)
	Ghosts.me.best = 7
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Ghosts.me.pack()))
	Ghosts.me.unpack({})
	expect(Ghosts.me.best == 0, "a new life knows nothing")
	Ghosts.me.unpack(kept)
	expect(Ghosts.me.best == 7, "the best hunt is kept")
	expect(Save.fault(JSON.parse_string(JSON.stringify(Ghosts.me.pack())), Save.MORE.ghosts) == "", "and fits the form of the saved life")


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

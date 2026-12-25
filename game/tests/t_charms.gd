extends CatBench
## The lost bells and the charms (src/goat/charms). Speed parts need QUIET=1.
##   TAG=g6 bash tools/gd.sh 200 --resolution 320x180 -- --auto=t_charms --mods=core,gen,house,props,cat,goat --only=bells,reach
## Parts: see PARTS. dot, robin and save need human and sim (leave out --mods, give --mind).

const PARTS := ["bells", "reach", "wear", "meow", "static", "toast", "dot", "heavy", "rubber", "pairs", "seams", "save", "cost", "film"]
const HOME := Vector3(-2.2, 0.02, 1.6)

var cat: Cat
var bot: CatBot
var charms: Charms
var tricks: Array = []
var secrets: Array = []
var ends: Array = []


## In the live bench: var c = load("res://tests/t_charms.gd").new(); t.add_child(c); await c.parts("dot,pairs")
func _run() -> void: if World.arg("auto") != "t_live": await super()


func parts(list: String) -> void:
	World.args["only"] = list
	passed = 0
	failed = 0
	await go()
	print("RESULT %d passed, %d failed" % [passed, failed])


func go() -> void:
	cat = World.cat as Cat
	bot = CatBot.new(self)
	charms = Charms.me
	World.set_state(&"playing")
	seed(int(World.arg("seed", "5")))
	Bus.trick.connect(func(id: StringName, words: String, points: int, _p: Vector3) -> void: tricks.append([id, words, points]))
	Bus.secret_found.connect(func(id: StringName, title: String, _p: Vector3) -> void: secrets.append([id, title]))
	Bus.spells_end.connect(func(why: StringName) -> void: ends.append(why))
	if not expect(charms != null and charms.bells != null, "bells and charms are there"): return
	await secs(0.5)
	var only := World.arg("only").split(",", false)
	for p: String in PARTS:
		if not only.is_empty() and not only.has(p) or p == "film" and only.is_empty(): continue
		print(" ", p)
		charms.unpack({})
		tricks.clear()
		secrets.clear()
		await stand(HOME)
		await call("_part_" + p)
		charms.end_all(&"test")
		for t in _things: if is_instance_valid(t): t.queue_free()
		_things.clear()
	charms.unpack({})
	expect(is_equal_approx(Engine.time_scale, 1.0) or Engine.time_scale == 2.0, "time runs as always")


var _things: Array[Prop] = []


func stand(at: Vector3, yaw := 0.0) -> void:
	for a: String in _down.keys(): release(a)
	cat.teleport(at, yaw)
	World.cam.snap()
	await bot.ticks(20)


## So many bells, as if they had been found.
func own(n: int, wear: Array = []) -> void:
	charms.unpack({"bells": LostBells.LIST.slice(0, n).map(func(l: Array) -> String: return l[0]), "worn": wear})


# =====================================================================  bells

func _part_bells() -> void:
	var b := charms.bells
	expect(b.bells.size() == 9, "nine bells lie in the house: %s" % [b.bells.map(func(l: LostBells.Bell) -> String: return l.id)])
	var inside := []
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = World.SOLID
	for l in b.bells:
		q.position = l.place()
		for h: Dictionary in cat.space.intersect_point(q, 2): inside.append([l.id, (h.collider as Node).name])
	expect(inside.is_empty(), "none is inside of something: %s" % [inside])
	var shelf := b.by_id("shelf")
	await stand(Vector3(-6.0, 0.02, -2.6))
	shelf.ring = 0.0
	press("meow")
	var t0 := Engine.get_physics_frames()
	var rang := await bot.until(func() -> bool: return shelf.ring > 0.0, 2.0)
	var after := (Engine.get_physics_frames() - t0) / 60.0
	expect(rang and after > 0.3 and after < 0.8, "it answers a meow after %.2f s" % after)
	expect(b.by_id("wardrobe").ring == 0.0, "one far away does not")
	await bot.ticks(150)
	shelf.ring = 0.0
	(cat.get_meta("body") as CatBody).jingled.emit(0.6)
	expect(await bot.until(func() -> bool: return shelf.ring > 0.0, 1.0), "it answers the bell of the cat")
	expect(b.nearest().id == "shelf", "the nearest one is on the shelf")
	charms.take_bell("shelf")
	expect(secrets == [[&"bell_shelf", "the bell of Minka"]] and charms.count() == [1, 9] and not shelf.looks.visible, "found: %s" % [secrets])
	charms.take_bell("shelf")
	expect(secrets.size() == 1, "only once")
	expect(charms.worn == [&"thunder"], "the first charm hangs on the collar at once: %s" % [charms.worn])
	expect(b.nearest().id != "shelf", "the next one is %s" % b.nearest().id)


## Looks at a place, waits for the mark there, and jumps. Again, when it did not work.
func up_to(p: Vector3, near := 0.45, tries := 3) -> bool:
	for i in tries:
		await bot.look_at(p)
		await bot.until(func() -> bool: return cat.finder.spot != null and cat.finder.spot.at.distance_to(p) < near, 0.8)
		var s := await bot.jump()
		if cat.global_position.distance_to(p) < near + 0.1: return true
		print("        jump %d to %s: may %s, pose %s, blocked, view %s, mark %s, now at %s" % [i, p.snappedf(0.01), cat.may_jump(), cat.pose, cat.view_dir().snappedf(0.01), s.at.snappedf(0.01) if s else "none", cat.global_position.snappedf(0.01)])
	return false


func has(id: String) -> bool: return charms.found.has(id)


## Every bell with the keys, from the floor of its room.
func _part_reach() -> void:
	var only := World.arg("bell").split(",", false)
	for l: Array in LostBells.LIST:
		var id: String = l[0]
		if not only.is_empty() and not only.has(id): continue
		var rescues := cat.rescues
		charms.unpack({})
		await call("_way_" + id)
		await bot.until(has.bind(id), 0.6)
		bot.let_go_all()
		expect(has(id) and cat.rescues == rescues, "%s: found with the keys, cat at %s, bell at %s" % [id, cat.global_position.snappedf(0.01), charms.bells.by_id(id).global_position.snappedf(0.01)])
		await bot.ticks(30)


func _way_shelf() -> void:
	await stand(Vector3(-6.05, 0.02, -2.1), PI)
	await up_to(Vector3(-6.13, 1.22, -1.24))


func _way_fridge() -> void:
	await stand(Vector3(-2.95, 0.02, -3.1), -PI * 0.5)
	await up_to(Vector3(-2.10, 1.80, -3.1))
	await bot.go(Vector3(-1.78, 0, -3.02), 0.05, false, 2.0)
	await bot.go(Vector3(-1.78, 0, -3.15), 0.05, false, 1.0)


func _way_wardrobe() -> void:
	await stand(Vector3(3.35, 0.02, 3.6), PI)
	await up_to(Vector3(3.3, 0.94, 4.6), 0.6)
	await bot.go(Vector3(2.95, 0, 4.55), 0.08, false, 2.0)
	await up_to(Vector3(2.9, 2.19, 3.2), 0.6)
	await bot.go(Vector3(2.98, 0, 2.66), 0.08, false, 3.0)
	await bot.go(Vector3(2.75, 0, 2.66), 0.05, false, 2.0)


## From the armchair: bounce, and in the air to the lamp. It hangs over the middle of the room, and who holds on to it has the bell.
func _way_lamp() -> void:
	var l: LampSwing = LampSwing.all[&"living"]
	for i in 4:
		await stand(Vector3(-3.55, 0.02, 2.2), PI * 0.5)
		await up_to(Vector3(-4.60, 0.46, 2.2), 0.5)
		await bot.look_at(l.middle())                 # up to the lamp, there is no floor to jump at: then the key bounces
		hold("jump")
		await bot.until(func() -> bool: return cat.stunt.row >= 2 and cat.velocity.y > 2.0, 6.0)
		await bot.until(func() -> bool: return cat.stunt.row >= 3 and cat.velocity.y > 2.0, 3.0)
		hold("forward")
		await bot.until(func() -> bool: return has("lamp") or cat.mode == Cat.Mode.GROUND, 2.5)
		print("        %d bounces, at %s, %s on the lamp" % [cat.stunt.row, cat.global_position.snappedf(0.01), "is" if l.rider else "is not"])
		bot.let_go_all()
		if has("lamp"):
			await bot.ticks(20)
			await tap("jump")
			return


func _way_television() -> void:
	await stand(Vector3(-1.7, 0.02, 0.3))            # between the television and the piece on the end of the board
	await up_to(Vector3(-1.70, 0.50, -0.40), 0.12)
	await bot.go(Vector3(-1.68, 0, -0.63), 0.04, false, 2.0)
	await bot.go(Vector3(-1.45, 0, -0.64), 0.05, false, 3.0)


func _way_curtain() -> void:
	await stand(Vector3(-2.45, 0.02, 4.0), PI)
	await bot.look_at(Vector3(-2.5, 1.5, 4.9))
	await bot.jump(1.0)
	if cat.mode != Cat.Mode.CLIMB:
		await bot.look_at(Vector3(-2.5, 1.7, 4.9))
		await bot.jump(1.0)
	hold("forward")
	await bot.until(func() -> bool: return has("curtain"), 5.0)


func _way_tree() -> void:
	await stand(Vector3(-0.8, 0.02, 3.1), PI)
	await up_to(Vector3(-0.5, 0.9, 3.6), 0.9, 1)
	hold("forward")
	await bot.until(func() -> bool: return has("tree"), 5.0)


func _way_tub() -> void:
	await stand(Vector3(1.3, 0.02, -3.0))
	await bot.go(Vector3(0.70, 0, -3.12), 0.05, false, 3.0)
	await bot.go(Vector3(0.70, 0, -3.32), 0.05, false, 1.5)


## Over the coats is a shelf for hats, and from there it is one hop to the door.
func _way_door() -> void:
	for again in 3:                                  # who falls off, climbs up again
		await stand(Vector3(1.35, 0.02, 1.9), -PI * 0.5)
		for i in 4:
			await up_to(Vector3(2.17, 1.94, 1.95), 0.5, 1)
			if cat.global_position.y > 1.9: break
			await stand(Vector3(1.35, 0.02, 1.9), -PI * 0.5)
		await bot.go(Vector3(2.22, 0, 1.70), 0.05, false, 2.0)
		print("        on the shelf: %s" % cat.global_position.snappedf(0.01))
		if cat.global_position.y < 1.9: continue
		await bot.look_at(Vector3(2.25, 2.2, -0.5))          # over the edge into nothing: a free hop
		hold("forward")
		hold("jump")
		var near := 9.0
		for i in 80:
			near = minf(near, (cat.global_position + Vector3.UP * 0.16).distance_to(charms.bells.by_id("door").place()))
			if has("door") or cat.global_position.y < 0.3: break
			await bot.ticks()
		print("        came as near as %.2f m, %s" % [near, cat.leap.kind])
		bot.let_go_all()
		if has("door"): return
		await bot.ticks(40)


# =====================================================================  helpers

func tap(action := "charm") -> void:
	hold(action)
	await bot.ticks(4)
	release(action)
	await bot.ticks(3)


## A loose thing of the test on the floor.
func thing(kind: StringName, at: Vector3, o := {}) -> Prop:
	var p := Props.make(kind, Transform3D(Basis.IDENTITY, at), o, false)
	_things.append(p)
	return p


func words() -> Array: return tricks.map(func(t: Array) -> String: return t[1])


func said(part: String) -> bool: return words().any(func(w: String) -> bool: return w.begins_with(part))


## Everything is as it was before the charms.
func clean() -> Array:
	var l := []
	if charms.is_on(): l.append("a charm works")
	if charms.pairs.on != "": l.append("pair " + charms.pairs.on)
	if not is_equal_approx(cat.weight, Cat.MASS): l.append("weight %s" % cat.weight)
	if cat.rubber != 0.0: l.append("rubber")
	var faces := cat._looks.duplicate()
	if Hours.me and Hours.me.can and Hours.me.can.left > 0.0: faces.erase(&"can")          # a can that a fall has opened: the cat smells it for some seconds, that is nothing left over
	if not faces.is_empty(): l.append("face %s" % [faces])
	if cat._paces.has(&"heavy"): l.append("pace")
	if cat.mode == Cat.Mode.FLOAT: l.append("floats")
	for p in Props.all: if is_instance_valid(p) and p.claimed_by == &"static": l.append("holds %s" % p.kind)
	if charms.all[&"dot"]._dot.visible: l.append("dot")
	if charms.all[&"toast"]._slice and charms.all[&"toast"]._slice.visible: l.append("toast on the back")
	return l


# =====================================================================  the collar

func _part_wear() -> void:
	expect(charms.worn.is_empty() and charms.unlocked().is_empty(), "a new life wears nothing")
	await tap()
	expect(not charms.is_on(), "the key does nothing then")
	var free := []
	for n in range(1, 10):
		own(n)
		free.append(charms.unlocked().size())
	expect(free == [1, 2, 3, 3, 4, 4, 5, 5, 6], "bells and charms: %s" % [free])
	own(5, ["thunder"])
	expect(charms.worn == [&"thunder"] and charms.hangs._hung.size() == 1, "one hangs on the collar")
	charms.wear(["static", "toast"])
	expect(charms.worn == [&"static"], "only one has room")
	var seen := []
	for i in 4:
		hold("charm")
		await bot.ticks(32)
		release("charm")
		await bot.ticks(4)
		seen.append(String(charms.worn[0]))
	expect(seen == ["toast", "dot", "thunder", "static"] and not charms.is_on(), "held, the key changes: %s" % [seen])
	own(9, ["dot", "heavy"])
	expect(charms.worn.size() == 2 and charms.title() == "The heavy dot", "two with nine bells: %s" % charms.title())
	hold("charm")
	await bot.ticks(32)
	release("charm")
	expect(charms.worn.size() == 2 and charms.title() != "The heavy dot", "and the next pair is %s" % charms.title())
	await bot.ticks(20)
	var m := charms.hangs._hung[0]
	expect(m.global_position.distance_to((cat.get_meta("body") as CatBody).bell.global_position) < 0.04, "they hang beside the bell, %.3f m" % m.global_position.distance_to((cat.get_meta("body") as CatBody).bell.global_position))
	expect(charms.pairs.LIST.size() == 15, "fifteen pairs")
	if World.ui: expect(charms.paper.get_parent() == World.ui.root, "the slip of paper counts like the rest of the screen")


# =====================================================================  thunder

func _part_meow() -> void:
	own(1, ["thunder"])
	await stand(Vector3(-3.3, 0.02, 1.2))
	var l: Array[Prop] = []
	for i in 6: l.append(thing([&"sock", &"ball", &"paper", &"mug", &"toy_mouse", &"book"][i], Vector3(-3.8 + i * 0.2, 0.03, 0.2 - 0.12 * (i % 2))))
	var behind := thing(&"ball", Vector3(-3.3, 0.03, 2.6))
	await bot.ticks(40)
	var were := l.map(func(p: Prop) -> Vector3: return p.global_position)
	var there := behind.global_position
	var z := cat.global_position.z
	await tap()
	expect(charms.is_on() and absf(cat.global_position.z - z) < 0.05, "first it breathes in")
	await bot.ticks(75)
	var far := []
	for i in 6: far.append(snappedf(l[i].global_position.distance_to(were[i]), 0.1) if is_instance_valid(l[i]) and not l[i].is_broken else 9.9)
	expect(far.all(func(f: float) -> bool: return f > 0.35), "everything before it flies: %s m" % [far])
	expect(behind.global_position.distance_to(there) < 0.1, "what is behind stays")
	expect(cat.global_position.z - z > 0.25 and cat.global_position.z - z < 0.9, "the cat slides back %.2f m" % (cat.global_position.z - z))
	expect(said("THUNDER"), "%s" % [words()])
	await tap()
	expect(cat._looks.has(&"hoarse"), "too early: only a squeak comes out")
	await bot.ticks(40)
	expect(words().count("THUNDER MEOW") == 1 and not cat._looks.has(&"hoarse"), "it needs a rest")
	# in the air
	charms.all[&"thunder"].rest = 0.0
	await stand(HOME)
	await tap("jump")
	charms._used = false
	await tap()
	await bot.ticks(4)
	var top := 0.0
	for i in 60:
		top = maxf(top, cat.global_position.y)
		await bot.ticks()
	expect(top > 0.55, "in the air it is a kick upwards: %.2f m" % top)
	# not through a wall
	charms.all[&"thunder"].rest = 0.0
	await stand(Vector3(-0.4, 0.02, 3.6), -PI * 0.5)
	var other := thing(&"ball", Vector3(0.9, 0.03, 3.6))
	await bot.ticks(40)
	there = other.global_position
	await tap()
	await bot.ticks(60)
	expect(other.global_position.distance_to(there) < 0.05, "not through a wall")
	# limp, backwards, through a door
	charms.all[&"thunder"].rest = 0.0
	var door: Door = World.house.find_child("Door_entry_bedroom", true, false)
	await stand(Vector3(1.0, 0.02, 0.62), PI * 0.5)
	await tap("flop")
	await bot.ticks(10)
	await tap()
	var best := cat.global_position.x
	for i in 120:
		best = maxf(best, cat.global_position.x)
		await bot.ticks()
	print("        mode %d %s, Robin at %s" % [cat.mode, cat.global_position.snappedf(0.01), World.human.global_position.snappedf(0.1) if World.human else Vector3.ZERO])
	expect(best > 2.6, "limp it flies backwards through a door, to x = %.2f, door at %.0f degrees" % [best, rad_to_deg(door.angle)])
	await tap("jump")


# =====================================================================  static

func _part_static() -> void:
	own(2, ["static"])
	await stand(HOME)
	var l: Array[Prop] = []
	for i in 7: l.append(thing([&"sock", &"paper", &"feather", &"button", &"hair_tie", &"sponge", &"letter"][i], HOME + Vector3(cos(i * 0.9), 0.02, sin(i * 0.9)) * (0.6 + 0.08 * i)))
	var mug := thing(&"mug", HOME + Vector3(0.5, 0.02, -0.5))
	var layers := l.map(func(p: Prop) -> int: return p.collision_layer)
	await bot.ticks(30)
	await tap()
	await bot.ticks(75)
	var s: Charm = charms.all[&"static"]
	expect(l.all(func(p: Prop) -> bool: return p.claimed_by == &"static") and mug.claimed_by == &"", "seven light things stick, the mug does not (%d on the fur)" % s.stuck.size())
	expect((cat.get_meta("body") as CatBody).puff > 0.9, "every hair stands: %.2f" % (cat.get_meta("body") as CatBody).puff)
	hold("forward")
	hold("run")
	await bot.ticks(40)
	await tap("jump")
	hold("stalk")
	await bot.ticks(20)
	release("stalk")
	release("forward")
	release("run")
	await get_tree().process_frame
	var far := 0.0
	for p in l: far = maxf(far, p.center().distance_to(charms.all[&"static"].middle()))
	expect(far < 0.56, "they stay through a run, a jump and a flip: at most %.2f m from the middle" % far)
	await bot.until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.0)
	await bot.ticks(20)
	await tap()
	await bot.ticks(3)
	var fast := l.map(func(p: Prop) -> float: return p.linear_velocity.length())
	expect(l.all(func(p: Prop) -> bool: return p.claimed_by == &"" and not p.freeze) and fast.max() > 4.0, "ZAP: %s" % [fast.map(func(f: float) -> float: return snappedf(f, 0.1))])
	await bot.ticks(40)
	var ok := true
	for i in l.size(): ok = ok and l[i].collision_layer == layers[i] and not l[i].carried and l[i].get_collision_exceptions().is_empty()
	expect(ok, "all are things of the house again")
	expect(said("Static ×") and said("ZAP"), "%s" % [words()])
	# the radiator
	await stand(Vector3(-5.6, 0.02, 0.85), PI * 0.5)
	thing(&"sock", Vector3(-5.5, 0.02, 1.4))
	await bot.ticks(20)
	await tap()
	await bot.ticks(40)
	expect(s.on, "it works beside the radiator")
	hold("forward")
	var hit := await bot.until(func() -> bool: return not s.on, 3.0)
	release("forward")
	expect(hit, "touching the radiator is a ZAP, at %s" % cat.global_position.snappedf(0.01))
	# charging
	charms.end_all(&"test")
	await stand(Vector3(-2.2, 0.03, 1.4), 0.0)
	hold("forward")
	hold("run")
	await bot.ticks(12)
	await tap("flop")
	await bot.ticks(40)
	bot.let_go_all()
	expect(s.charge > 0.1, "rolling over the carpet charges the fur: %.2f" % s.charge)
	await tap("jump")


# =====================================================================  toast

func _part_toast() -> void:
	own(3, ["toast"])
	await stand(HOME)
	await tap()
	await bot.ticks(60)
	var low := 9.0
	var high := 0.0
	for i in 60:
		low = minf(low, cat.global_position.y)
		high = maxf(high, cat.global_position.y)
		await bot.ticks()
	expect(cat.mode == Cat.Mode.FLOAT and low > 0.15 and high < 0.42, "it hovers between %.2f and %.2f m" % [low, high])
	var a := absf(cat.stunt.spin.off())
	expect(charms.all[&"toast"]._roll() > 5.0, "and turns faster: %.1f radians per second (%.1f off)" % [charms.all[&"toast"]._roll(), a])
	World.cam.yaw = PI * 0.5
	var x := cat.global_position.x
	hold("forward")
	await bot.ticks(45)
	release("forward")
	expect(x - cat.global_position.x > 0.8, "the stick steers: %.2f m" % (x - cat.global_position.x))
	await tap()
	expect(await bot.until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 1.0), "the key lets it sink")
	await bot.ticks(15)
	await tap()
	await bot.ticks(30)
	expect(cat.mode == Cat.Mode.FLOAT, "and lifts it again")
	charms.all[&"toast"].butter = 0.1
	await bot.ticks(20)
	expect(not charms.is_on() and charms.all[&"toast"].rest > 8.0, "the butter melts")
	await tap()
	expect(not charms.is_on(), "and is not there for %.0f s" % charms.all[&"toast"].rest)
	expect(said("Perpetual") and tricks.all(func(t: Array) -> bool: return t[1] != "Perpetual motion" or t[2] == 12), "%s, 12 points a second" % [words()])
	own(5, ["toast"])                             # new butter comes while another charm hangs there, and also while none does
	charms.all[&"toast"].butter = 2.0
	charms.wear(["thunder"])
	await bot.ticks(200)
	charms.wear([])
	await bot.ticks(270)
	expect(charms.all[&"toast"].butter > 7.9, "off the collar the butter comes back: %.1f s" % charms.all[&"toast"].butter)
	await bot.ticks(5)
	expect(charms.cost_usec == 0, "then nothing works any more")
	charms.wear(["toast"])
	# from high up
	charms.unpack(charms.pack())
	charms.all[&"toast"].rest = 0.0
	charms.all[&"toast"].butter = 8.0
	await stand(Vector3(-4.0, 1.24, -1.2))
	await tap()
	await bot.ticks(20)
	hold("forward")
	World.cam.yaw = PI
	var touched := [false]
	var on_land := func(_f: float, _h: float) -> void: touched[0] = true
	cat.landed.connect(on_land)
	await bot.ticks(70)
	release("forward")
	expect(not touched[0] and cat.global_position.y < 0.6 and cat.mode == Cat.Mode.FLOAT, "from the bar down it does not touch the floor: y %.2f" % cat.global_position.y)
	cat.landed.disconnect(on_land)
	# the drill
	charms.end_all(&"test")
	await stand(Vector3(-3.3, 0.02, 2.8))
	charms.all[&"toast"].butter = 8.0
	World.cam.yaw = 0.0
	await tap()
	await bot.ticks(20)
	var z := cat.global_position.z
	await tap("flop")
	await bot.ticks(28)
	expect(z - cat.global_position.z > 2.0, "flop: a furry drill, %.1f m" % (z - cat.global_position.z))
	await bot.until(func() -> bool: return cat.mode in [Cat.Mode.GROUND, Cat.Mode.FLOP], 3.0)
	expect(not charms.is_on(), "then the toast is gone: %s" % [words()])


# =====================================================================  the red dot

func _part_dot() -> void:
	own(5, ["dot"])
	await stand(HOME)
	var d: Charm = charms.all[&"dot"]
	await tap()
	await bot.ticks(20)
	var a: Vector3 = d.spot
	expect(d.on and d._dot.visible and a.distance_to(cat.global_position) > 0.3, "a dot lies where the cat looks: %s" % a.snappedf(0.01))
	World.cam.yaw += 0.8
	await bot.ticks(20)
	expect(a.distance_to(d.spot) > 0.3, "it follows the eye: %s" % (d.spot as Vector3).snappedf(0.01))
	await tap()
	expect(not d.on and not d._dot.visible, "the key puts it out")
	var h := World.human as Human
	if h == null or h.mind == null:
		print("  no Robin here")
		return
	await bot.ticks(20)
	d.rest = 0.0
	h.teleport(Vector3(-4.0, 0.0, -0.4), -PI * 0.5)
	h.mind.love = 0.6
	await stand(Vector3(-1.9, 0.02, 0.55), PI * 0.5)          # the end of the sofa is not before the eye
	var place := Vector3(-3.75, 0.03, 0.75)
	var vase := thing(&"mug", place)
	await bot.ticks(20)
	await tap()
	var hand := place
	for i in 14:                                  # it lies on the mug until both hands have been there
		if d.caught > 0 and (vase.is_broken or vase.global_position.distance_to(place) > 0.05): break          # a hand that comes down beside the mug is not enough
		var off: Vector3 = d.spot - place                  # the player sees where the dot lies, and brings it to the mug from there
		if i > 0 and off.length() > 0.2: hand -= (off * 0.5).limit_length(0.5)
		await bot.look_at(hand)
		await bot.ticks(40)
		print("        dot %s on %s, Robin %s in %s, caught %d, mug %s, cat %s" % [(d.spot as Vector3).snappedf(0.01), (d.body_there as Node).get_path() if is_instance_valid(d.body_there) else NodePath(), h.global_position.snappedf(0.01), h.mind.activity, d.caught, vase.global_position.snappedf(0.01), cat.global_position.snappedf(0.01)])
	var gone := vase.is_broken or vase.global_position.distance_to(place) > 0.05 or vase.who == &"cat"
	expect(gone and d.caught > 0, "what stands there goes, and it was the cat: caught %d, mug %s" % [d.caught, vase.global_position.snappedf(0.01)])
	d.left = maxf(d.left, 8.0)
	for i in 14:                                  # then the hand of the player plays with it
		if not d.on: break
		var to: Vector3 = [Vector3(-3.4, 0.03, 1.2), Vector3(-2.6, 0.0, 0.7), Vector3(-3.6, 0.0, 1.0), Vector3(-2.7, 0.0, 1.3)][(i / 3) % 4]
		await bot.look_at(to)
		await bot.ticks(40)
	expect(d.caught > 0 or said("Robin fetches"), "Robin has both hands on it: %s" % [words()])
	await bot.until(func() -> bool: return not d.on, 16.0)
	await bot.until(func() -> bool: return h.mind.played.has(&"dot_over"), 5.0)
	expect(h.mind.played.has(&"red_dot") and h.mind.played.has(&"dot_over"), "and does not want to talk about it")
	await bot.ticks(240)
	expect(h.motion.posture in [&"stand", &"sit", &"lie"], "Robin goes on: %s" % h.mind.activity)


# =====================================================================  forty kilograms

## Robin catches the mug and walks through the row of balls.
func _robin_away() -> void:
	var h := World.human as Human
	if h == null: return
	if h.mind:
		h.mind._cancel()
		h.mind.set_physics_process(false)
	h.stop()
	h.teleport(Vector3(4.6, 0, -2.2))


func _part_heavy() -> void:
	_robin_away()
	own(7, ["heavy"])
	await stand(HOME)
	var l: Array[Prop] = []
	for i in 5: l.append(thing([&"mug", &"ball", &"apple", &"candle", &"pen"][i], HOME + Vector3(cos(i * 1.2), 0.02, sin(i * 1.2)) * 0.8))
	await bot.ticks(40)
	await tap()
	expect(is_equal_approx(cat.weight, 40.0), "forty kilograms")
	charms.all[&"heavy"]._stamp = 0.0
	await tap("jump")
	var top := 0.0
	for i in 70:
		for p in l: if is_instance_valid(p): top = maxf(top, p.global_position.y)
		await bot.ticks()
	expect(top > 0.08, "things hop when it lands: %.2f m" % top)
	await stand(Vector3(-3.3, 0.02, 2.6))
	var bin := thing(&"ball", Vector3(-3.3, 0.03, 1.1))
	var row: Array[Prop] = [bin]
	for i in 7: row.append(thing(&"ball", Vector3(-3.42 + 0.12 * (i % 3), 0.03, 0.95 - 0.16 * i)))
	await bot.ticks(20)
	var there := bin.global_position
	var places := row.map(func(p: Prop) -> Vector3: return p.global_position)
	World.cam.yaw = 0.0
	hold("forward")
	hold("run")
	await bot.until(func() -> bool: return cat.global_position.z < 1.75, 1.0)          # half a metre before the first one: a limp cat does not slide far on the thick new rug
	await tap("flop")
	bot.let_go_all()
	await bot.ticks(60)
	var gone := 0
	for i in row.size(): gone += int(not is_instance_valid(row[i]) or row[i].global_position.distance_to(places[i]) > 0.25)
	expect(gone >= 2, "limp it bowls balls away: %d of %d" % [gone, row.size()])
	await tap("jump")
	charms.all[&"heavy"].left = 0.05
	await bot.ticks(10)
	expect(is_equal_approx(cat.weight, Cat.MASS) and not charms.is_on(), "and it is over")
	# who jumps out of a box, takes the weight along
	if not Sled.all.is_empty():
		var sled: Sled = Sled.all[0]
		sled._put(sled.home)
		sled._put(Transform3D(sled.home.basis, HOME - Vector3.UP * 0.02))
		await stand(HOME + Vector3.UP * 0.05)
		sled.mount(cat)
		charms.all[&"heavy"].rest = 0.0
		await tap()
		await bot.ticks(20)
		expect(sled.mass > sled.light + 20.0, "a box with the heavy cat in it: %.1f kg" % sled.mass)
		await tap("jump")
		await bot.until(func() -> bool: return sled.rider == null, 1.0)
		await bot.ticks(5)
		expect(charms.is_on() and is_equal_approx(sled.mass, sled.light), "jumped out: %.2f kg of %.2f" % [sled.mass, sled.light])
		charms.end_all(&"test")
		await bot.ticks(2)
		expect(is_equal_approx(sled.mass, sled.light), "and afterwards: %.2f kg" % sled.mass)
	# the sofa gives everything back
	charms.all[&"heavy"].rest = 0.0
	await stand(Vector3(-1.2, 0.50, 2.35))
	expect(CatBounce.of(cat.floor_body) > 0.0, "it stands on the sofa")
	await tap()
	await bot.ticks(40)
	await tap()
	top = 0.0
	for i in 60:
		top = maxf(top, cat.global_position.y)
		await bot.ticks()
	expect(top > 1.9 and said("Forty kilograms up"), "the sofa throws it %.2f m high" % top)
	expect(is_equal_approx(cat.weight, Cat.MASS), "with the weight of a cat")
	await bot.until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0)
	var t := FirTree.now
	if t:
		charms.all[&"heavy"].rest = 0.0
		var free := Vector3.INF                         # presents and other things lie around it
		for i in 12:
			var p := t.global_position + Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12)) * 1.3 + Vector3.UP * 0.1
			if cat.ray(p, t.global_position + Vector3.UP * 0.1 + (p - t.global_position) * Vector3(0.45, 0, 0.45), World.SOLID | World.L_PROPS).is_empty() and cat.ray(p + Vector3.UP, p + Vector3.DOWN * 0.08).is_empty(): free = p - Vector3.UP * 0.08
		print("        way to the tree from %s" % free.snappedf(0.01))
		await stand(free, CatBot.yaw_to(free, t.global_position))
		await tap()
		hold("forward")
		hold("run")
		await bot.until(func() -> bool: return t.state != FirTree.STAND, 4.0)
		bot.let_go_all()
		expect(t.state != FirTree.STAND, "the tree falls at a touch")
		charms.end_all(&"test")


# =====================================================================  rubber

func _part_rubber() -> void:
	_robin_away()
	own(9, ["rubber"])
	await stand(Vector3(-3.0, 0.02, 0.6))
	var speeds: Array = []
	var on_wall := func(_n: int, _at: Vector3, _w: Vector3) -> void: speeds.append(snappedf((cat.stunt.limp as CatFlop).linear_velocity.length(), 0.1))
	charms.all[&"rubber"].walled.connect(on_wall)
	World.cam.yaw = PI * 0.5
	await tap()
	expect(cat.mode == Cat.Mode.FLOP and cat.rubber == 1.0, "the key lets go of the bones")
	await bot.until(func() -> bool: return speeds.size() >= 4, 6.0)
	charms.all[&"rubber"].walled.disconnect(on_wall)
	expect(speeds.size() >= 3 and speeds[1] > speeds[0], "faster from wall to wall: %s" % [speeds])
	expect(speeds.all(func(v: float) -> bool: return v <= 11.01), "never faster than 11")
	expect(said("Pinball"), "%s" % [words().slice(-6)])
	await bot.until(func() -> bool: return cat.stunt.limp.lies > 0.4, 12.0)
	expect(cat.stunt.limp.lies > 0.4, "it comes to rest")
	await tap("jump")
	await bot.ticks(10)
	expect(cat.rubber == 0.0 and not charms.is_on(), "bones back, no rubber")


# =====================================================================  two charms

func _part_pairs() -> void:
	var only := World.arg("pair")
	for k: String in CharmPairs.LIST:
		if only != "" and k != only: continue
		own(9, Array(k.split("+")))
		tricks.clear()
		await stand(HOME)
		var l: Array[Prop] = []
		for i in 6: l.append(thing([&"sock", &"paper", &"mug", &"ball", &"letter", &"toy_mouse"][i], HOME + Vector3(cos(i * 1.0), 0.02, sin(i * 1.0)) * 0.75))
		await bot.ticks(20)
		charms.pairs.rest = 0.0
		await tap()
		var began: bool = charms.pairs.on == k
		await bot.ticks(100)
		await tap()
		await bot.ticks(100)
		var t := words().duplicate()
		own(9)                                    # rubber works as long as it is worn
		await bot.ticks(2)
		var left := clean()
		expect(began and not t.is_empty() and left.is_empty(), "%s (%s): %s %s" % [charms.pairs.title(Array(k.split("+"))), k, t.slice(0, 5), left])
		for p in l: if is_instance_valid(p): p.queue_free()
		await tap("jump")
	# the lightning is over when the cat stands on its paws again
	if only != "" and only != "rubber+static": return
	own(9, ["rubber", "static"])
	await stand(HOME)
	thing(&"sock", HOME + Vector3(0.4, 0.02, 0.2))
	await bot.ticks(20)
	charms.pairs.rest = 0.0
	await tap()
	await bot.ticks(60)
	await tap("jump")
	expect(await bot.until(func() -> bool: return not charms.is_on() and charms.pairs.on == "", 3.0), "on its paws again the ball lightning goes out by itself, mode %d" % cat.mode)


# =====================================================================  the seams

## In the middle of every charm: limp, thrown, carried, asleep, riding, teleported, paused, a new life.
func _part_seams() -> void:
	var stool := Node3D.new()
	World.stage.add_child(stool)
	stool.position = HOME + Vector3(0.5, 0.4, 0)
	var ways := {
		"limp": func() -> void: cat.flop(), "thrown": func() -> void: cat.launch(Vector3(2, 4, 0), &"bed"), "carried": func() -> void: cat.carry(stool), "riding": func() -> void: cat.ride(stool),
		"teleport": func() -> void: cat.teleport(HOME), "paused": func() -> void: World.set_state(&"paused"), "sleep": func() -> void: Bus.spells_end.emit(&"sleep"), "new life": func() -> void: charms.unpack({}),
	}
	var rows: Array = Charms.ORDER.map(func(i: StringName) -> Array: return [String(i)])
	for k: String in CharmPairs.LIST: rows.append(Array(k.split("+")))
	for row: Array in rows:
		var bad := []
		for w: String in ways:
			own(9, row)
			for id: StringName in charms.all: charms.all[id].rest = 0.0
			charms.all[&"toast"].butter = 8.0
			charms.pairs.rest = 0.0
			await stand(HOME)
			await tap()
			await bot.ticks(12)
			(ways[w] as Callable).call()
			await bot.ticks(20)
			if w in ["limp", "thrown", "riding", "teleport"]: charms.end_all(&"test")
			if row.has("rubber"): own(9)
			await bot.ticks(3)
			var left := clean()
			if not left.is_empty(): bad.append("%s: %s" % [w, left])
			if cat.mode == Cat.Mode.CARRIED: cat.release()
			if cat.mode == Cat.Mode.RIDE: cat.get_off()
			World.set_state(&"playing")
		expect(bad.is_empty(), "%s ends well %s" % ["+".join(row), bad])
	# things that go away while they stick
	own(9, ["static"])
	await stand(HOME)
	var sock := thing(&"sock", HOME + Vector3(0.4, 0.02, 0))
	await bot.ticks(10)
	charms.all[&"static"].rest = 0.0
	await tap()
	await bot.ticks(30)
	sock.queue_free()
	await bot.ticks(10)
	charms.end_all(&"test")
	expect(clean().is_empty(), "a thing that is freed on the fur does no harm")
	stool.queue_free()


# =====================================================================  a look at it

## Like a player who has just found it, from the camera of the game: --only=film --charm=thunder,static --resolution 640x360. One sheet for each, shots/charm_<id>.jpg
func _part_film() -> void:
	game_view()
	for id in World.arg("charm", "bell,thunder,static,toast,dot,heavy,rubber").split(","):
		var list: Array[Image] = []
		tricks.clear()
		await stand(HOME + Vector3(0.0, 0.0, -0.4), 0.4)
		var row: Array[Prop] = []
		if id != "bell":
			own(9, [id])
			for i in 7: row.append(thing([&"sock", &"paper", &"mug", &"ball", &"letter", &"feather", &"toy_mouse"][i], HOME + Vector3(-0.8 + 0.22 * i, 0.02, -1.35 - 0.2 * (i % 2))))
			await bot.ticks(40)
			list.append(await picture(480))
			await tap()
		else:
			own(1)
			charms.take_bell("fridge")
			await bot.ticks(100)
			list.append(await picture(480))
			charms.take_bell("wardrobe")
			await tap()
			look(Vector3(-3.9, 1.5, 3.1), Vector3(-3.1, 2.1, 2.1), 40.0)
			await bot.ticks(30)
		for i in 11 if id != "bell" else 1:
			match id:
				"static":
					if i == 4: hold("forward")
					if i == 7:
						release("forward")
						await tap()
				"toast":
					if i == 3: hold("forward")
					if i == 6: World.cam.yaw += 0.8
					if i == 8: await tap("flop")
				"heavy":
					if i == 2: await tap("jump")
					if i == 6: await tap()
				"dot": await bot.look_at([Vector3(-2.6, 0.0, 0.3), Vector3(-3.4, 0.0, 0.6), Vector3(-3.0, 0.0, -0.3)][(i / 2) % 3])
			if id == "dot" and i % 2:
				var d: Charm = charms.all[&"dot"]
				print("        dot %s at %s, seen %s, on the screen at %s, Robin in %s, %.1f m away" % [d.on, (d.spot as Vector3).snappedf(0.01), d._dot.is_visible_in_tree(), World.cam.unproject_position(d.spot).snappedf(1.0), (World.human as Human).mind.activity if World.human else &"", World.human.global_position.distance_to(d.spot) if World.human else 0.0])
				if i == 5: await snap("charm_dot_big")
			await bot.ticks([3, 16, 3, 2, 2, 2, 2, 3, 4, 6, 8][i] if id == "thunder" else 8 if id == "rubber" else 16)
			list.append(await picture(480))
		_let_go()
		paste("charm_" + id, list, 4)
		print("        %s: %s" % [id, words().slice(0, 8)])
		charms.end_all(&"test")
		game_view()
		for p in row: if is_instance_valid(p): p.queue_free()


func _let_go() -> void: for a: String in _down.keys(): release(a)


# =====================================================================  the saved life

func _part_save() -> void:
	own(9, ["dot", "toast"])
	var d: Dictionary = JSON.parse_string(JSON.stringify(charms.pack()))
	charms.unpack({})
	expect(charms.found.is_empty() and charms.worn.is_empty() and charms.bells.bells.all(func(b: LostBells.Bell) -> bool: return b.lost and b.looks.visible), "a new life has lost all bells again")
	charms.unpack(d)
	expect(charms.found.size() == 9 and charms.worn.size() == 2 and charms.bells.bells.all(func(b: LostBells.Bell) -> bool: return not b.lost), "the old one has them: %s" % [d])
	charms.unpack({"bells": ["shelf", "nonsense", "shelf"], "worn": ["rubber", "thunder", "x"]})
	expect(charms.found == ["shelf"] and charms.worn == [&"thunder"], "what cannot be is left out: %s %s" % [charms.found, charms.worn])
	if World.sim:
		expect((World.sim as Sim).keepers.get("charms") == charms, "it is kept in the life of the cat")
		var all := JSON.stringify((World.sim as Sim)._more())
		expect(all.contains("shelf"), "and in the file")


# =====================================================================  what it costs

func _part_cost() -> void:
	own(0)
	await stand(HOME)
	await bot.ticks(30)
	var sum := 0
	for i in 60:
		await bot.ticks()
		sum += charms.cost_usec
	expect(sum == 0, "nothing on the collar: %d us" % sum)
	for i in 14: thing([&"sock", &"paper", &"letter", &"sponge"][i % 4], HOME + Vector3(cos(i * 0.45), 0.02, sin(i * 0.45)) * (0.6 + 0.04 * i))
	for id: StringName in Charms.ORDER:
		own(9, [id])
		await stand(HOME)
		await bot.ticks(20)
		charms.all[id].rest = 0.0
		var worst := 0
		sum = 0
		var n := 0
		await tap()
		for i in 120:
			await bot.ticks()
			sum += charms.cost_usec
			worst = maxi(worst, charms.cost_usec)
			n += 1
		charms.end_all(&"test")
		expect(sum / n < 350, "%s: %.3f ms, at most %.2f ms" % [id, sum / 1000.0 / n, worst / 1000.0])
		await tap("jump")

extends CatBench
## Robin plays along and loses, and the house remembers: hands edges miss slip memory no robot photo save broken cost
##   FPS=60 LINES_MAX=300 TAG=h4 bash tools/gd.sh 200 --resolution 640x360 -- --auto=t_social --mods=core,gen,house,props,cat,human,sim,goat --mind --only=hands --film
## The paw is always the key. A film: --film (sheets shots/social/<name>.jpg from the camera of the game, with --side also from beside).

var cat: Cat
var robin: Human
var mind: HumanMind
var two: TwoHands
var tricks := {}
var said: Array[String] = []
var filming := false
var _shots: Array[Image] = []
var _side := []                  ## [from, to, fov] of a second eye


func go() -> void:
	cat = World.cat as Cat
	robin = World.human as Human
	mind = robin.mind
	two = TwoHands.me
	filming = World.args.has("film")
	dir = dir.path_join("social")
	DirAccess.make_dir_recursive_absolute(dir)
	seed(int(World.arg("seed", "3")))
	World.set_state(&"playing")
	(World.sim as Sim).begin_life()
	mind.has_day = false
	if Cucumber.now: Cucumber.now.process_mode = Node.PROCESS_MODE_DISABLED
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks[id] = int(tricks.get(id, 0)) + 1)
	Bus.human_said.connect(func(words: String, _m: StringName, _p: Vector3) -> void:
		said.append(words)
		if World.args.has("talk"): print("    %6.1f  says %s" % [mind.time, words]))
	World.clock.set_time(11.0)
	World.clock.running = true
	robin.dress(11.0)
	await secs(0.5)
	for part: String in World.arg("only", "hands,edges,miss").split(","):
		tricks.clear()
		said.clear()
		print(" ", part)
		await call(StringName("_" + part))
		for a: String in _down.keys(): release(a)


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


func until(test: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


func playing() -> bool: return mind.scene != null and mind.scene.id == &"two_hands"


func calm() -> void:
	await until(func() -> bool: return mind.scene == null and mind._wants.is_empty() and not robin.busy(), 20.0)
	mind.senses.findings.clear()
	two.rest_until = -1.0


# --- films ---

## Waits, and takes a picture every so many ticks when a film was asked for.
func roll(test: Callable, seconds: float, every := 24) -> bool:
	for i in int(seconds * 60.0):
		if test.call(): return true
		if filming and i % every == 0:
			if _side.is_empty(): game_view()
			else: look(_side[0], _side[1], _side[2])
			await wait(2)
			_shots.append(await picture(400))
		await get_tree().physics_frame
	return test.call()


func film_end(file: String) -> void:
	if filming and not _shots.is_empty():
		var n := mini(_shots.size(), 24)
		var list: Array[Image] = []
		for i in n: list.append(_shots[int(i * _shots.size() / float(n))])
		paste(file, list, 4)
	_shots.clear()


# --- things on an edge ---

## Every top on which something stands, for the list below.
func _list() -> void:
	for p in Props.all: if p.global_position.y > 0.35 and Plan.room_at(p.global_position) in [&"living", &"kitchen", &"office", &"bedroom"]: print("    %s %s %s %.2f kg %s" % [Plan.room_at(p.global_position), p.title, p.global_position.snappedf(0.01), p.mass, p.look.box.size.snappedf(0.01)])


## An empty piece of an edge: things that lie there go away. Gives back mugs in a row along the edge.
func row(edge: Vector3, out: Vector3, n: int, back := 0.13) -> Array[Prop]:
	var along := out.cross(Vector3.UP)
	for q in Props.near(edge - out * 0.2, 0.55): if not q.carried: q.queue_free()
	await ticks(2)
	var list: Array[Prop] = []
	for i in n:
		var at := edge - out * back + along * (i - (n - 1) * 0.5) * 0.24
		var h := World.ray(at + Vector3.UP * 0.2, at + Vector3.DOWN * 0.3, World.L_WORLD | World.L_FURNITURE)
		list.append(Props.make(&"mug", Transform3D(Basis.IDENTITY, h.position if not h.is_empty() else at), {"title": "mug %d" % i, "color": [Color(0.8, 0.5, 0.35), Color(0.4, 0.6, 0.7), Color(0.85, 0.8, 0.6)][i % 3]}))
	await ticks(10)
	return list


## The cat sits down behind a thing, looks at it and at the edge, and the key goes down.
func behind(p: Prop, out: Vector3) -> void:
	cat.teleport(p.global_position - out * 0.27 + Vector3.UP * 0.01, atan2(-out.x, -out.z))
	World.cam.yaw = atan2(-out.x, -out.z)
	World.cam.pitch = -0.25
	await ticks(12)


func shove(p: Prop, out: Vector3, ends: Callable, seconds := 14.0) -> bool:
	await behind(p, out)
	hold("paw")
	var ok: bool = await roll(ends, seconds)
	release("paw")
	return ok


## name -> a point on the top and the way out
const TOPS := {
	"coffee": [Vector3(-1.45, 0.415, 1.10), Vector3(0, 0, -1)], "bar": [Vector3(-4.45, 1.06, -1.10), Vector3(0, 0, -1)], "counter": [Vector3(-2.75, 0.92, -4.55), Vector3(0, 0, 1)],
	# beside the lamp of the bedside table, a paw does not reach through it
	"desk": [Vector3(4.55, 0.76, -4.45), Vector3(0, 0, 1)], "bedside": [Vector3(3.53, 0.56, -0.50), Vector3(0, 0, 1)],
}


## [the point where the top ends, the way out]
func top(named: String) -> Array:
	var from: Vector3 = TOPS[named][0]
	var out: Vector3 = TOPS[named][1]
	for i in 80:
		var q := from + out * 0.01 * i
		var h := World.ray(q + Vector3.UP * 0.05, q + Vector3.DOWN * 0.08, World.L_WORLD | World.L_FURNITURE)
		if h.is_empty(): return [q - out * 0.01, out]
	return [from, out]


## Robin stands somewhere near, as if by chance.
func robin_near(edge: Vector3, out: Vector3, far := 1.5) -> bool:
	for a: float in [0.6, -0.6, 0.2, 1.0, -1.0, 1.5, -1.5]:
		var q: Vector3 = robin.map.near(Vector3(edge.x, 0, edge.z) + out.rotated(Vector3.UP, a) * far)
		if q == Vector3.INF or Plan.room_at(q) != Plan.room_at(edge): continue
		var to := edge - q
		robin.teleport(q, atan2(-to.x, -to.z))
		return true
	return false


func _hands() -> void:
	var at := top(World.arg("top", "coffee"))
	var mugs := await row(at[0], at[1], 3)
	robin_near(at[0], at[1])
	two.luck = 0.0
	await calm()
	await shove(mugs[0], at[1], func() -> bool: return two.caught == 1 or mugs[0].global_position.y < at[0].y - 0.3)
	expect(two.caught == 1 and robin.hands.side_of(mugs[0]) >= 0, "the first one is caught: %s, missed %d" % [tricks, two.missed])
	await roll(func() -> bool: return tricks.has(&"caught"), 3.0)
	await shove(mugs[1], at[1], func() -> bool: return two.caught == 2 or mugs[1].global_position.y < at[0].y - 0.3)
	expect(two.caught == 2 and robin.hands.side_of(mugs[1]) >= 0, "the second one too, with the other hand: %s" % tricks)
	await roll(func() -> bool: return tricks.has(&"both_hands"), 3.0)
	await shove(mugs[2], at[1], func() -> bool: return tricks.has(&"capacity"))
	expect(tricks.has(&"capacity") and not tricks.has(&"mind_changed"), "the third one falls: %s" % tricks)
	expect(robin.hands.held[0] != null and robin.hands.held[1] != null, "and both hands are still full")
	await roll(func() -> bool: return not playing(), 40.0, 60)
	expect(mind.scene == null or not playing(), "Robin comes to an end")
	expect(robin.held("l") == null and robin.held("r") == null, "everything is put down again")
	film_end("hands")


## At every table: two are caught, or Robin has at least tried.
func _edges() -> void:
	two.luck = 0.0
	if Photograph.me: Photograph.me.day = World.clock.day          # no photograph today: Robin would walk away with the telephone
	for named: String in World.arg("tops", "coffee,bar,counter,desk,bedside").split(","):
		tricks.clear()
		var at := top(named)
		await calm()
		var mugs := await row(at[0], at[1], 1)
		if not robin_near(at[0], at[1], 1.2): print("    nowhere to stand")
		cat.teleport(mugs[0].global_position - at[1] * 0.27 + Vector3.UP * 0.01, 0.0)
		await calm()
		for i in 2:
			if i == 1: mugs.append_array(await row(at[0], at[1], 1))
			await shove(mugs[i], at[1], func() -> bool: return two.on and two.caught == i + 1 or mugs[i].is_broken or mugs[i].global_position.y < at[0].y - 0.3)
			await roll(func() -> bool: return tricks.has([&"caught", &"both_hands"][i]), 3.0)
		expect(two.caught == 2 and tricks.has(&"both_hands"), "%s, edge at %s: %d of 2 caught, robin at %s" % [named, (at[0] as Vector3).snappedf(0.01), two.caught, robin.global_position.snappedf(0.1)])
		film_end("edge_" + named)
		await roll(func() -> bool: return not playing(), 40.0, 9999)
		for m in mugs: if is_instance_valid(m): Secrets.away(m)
		_shots.clear()


## What did not work, and what would be magic.
func _miss() -> void:
	two.luck = 0.0
	var at := top("coffee")
	await calm()
	# a hard swat: a ball of paper weighs nothing, a mug flies past
	var mugs := await row(at[0], at[1], 1, 0.07)
	robin_near(at[0], at[1], 1.2)
	await calm()
	await shove(mugs[0], at[1], func() -> bool: return two.on, 3.0)
	await secs(1.2)
	await behind(mugs[0], at[1])
	await press("paw", 0.06)
	await roll(func() -> bool: return is_instance_valid(mugs[0]) and mugs[0].global_position.y < 0.2 or two.caught > 0, 3.0)
	expect(two.caught == 0, "a swat flies past the hand: caught %d, missed %d, hand %s" % [two.caught, two.missed, robin.motion.hand_at(1).snappedf(0.01)])
	await roll(func() -> bool: return not playing(), 40.0, 9999)
	await row(at[0], at[1], 0)
	# too heavy
	var heavy := Props.make(&"bowl", Transform3D(Basis.IDENTITY, at[0] - at[1] * 0.12), {"title": "heavy bowl"})
	heavy.mass = 1.6
	await calm()
	await shove(heavy, at[1], func() -> bool: return heavy.global_position.y < 0.2, 12.0)
	expect(two.caught == 0 or robin.hands.side_of(heavy) < 0, "nobody catches a heavy bowl")
	heavy.queue_free()
	await calm()
	# far away
	mugs = await row(at[0], at[1], 1)
	robin.teleport(robin.map.near(Vector3(-4.4, 0, -2.0)), 0.0)
	await calm()
	await shove(mugs[0], at[1], func() -> bool: return mugs[0].is_broken or mugs[0].global_position.y < 0.2, 12.0)
	expect(robin.hands.side_of(mugs[0]) < 0, "nobody catches from the kitchen")
	film_end("miss")


func _slip() -> void:
	two.luck = 1.0
	var at := top("coffee")
	await calm()
	var mugs := await row(at[0], at[1], 1)
	robin_near(at[0], at[1], 1.2)
	await calm()
	await shove(mugs[0], at[1], func() -> bool: return two.slipped > 0 or mugs[0].global_position.y < 0.1)
	expect(two.slipped == 1 and not tricks.has(&"caught"), "it slips out again, and that is no trick: %s" % tricks)
	await roll(func() -> bool: return not playing(), 30.0)
	expect(robin.held("l") == null and robin.held("r") == null and not playing(), "and it ends")
	film_end("slip")
	two.luck = 0.0


## The cat lets the third one be.
func _spare() -> void:
	two.luck = 0.0
	var at := top("coffee")
	await calm()
	var mugs := await row(at[0], at[1], 3)
	robin_near(at[0], at[1], 1.2)
	await calm()
	for i in 2:
		await shove(mugs[i], at[1], func() -> bool: return two.caught == i + 1 or mugs[i].global_position.y < 0.2)
		await roll(func() -> bool: return tricks.has([&"caught", &"both_hands"][i]), 3.0)
	await shove(mugs[2], at[1], func() -> bool: return two._p == mugs[2] and two.quiet() < 0.1, 6.0)
	await roll(func() -> bool: return tricks.has(&"mind_changed") or tricks.has(&"capacity"), 8.0)
	expect(tricks.has(&"mind_changed") and not tricks.has(&"capacity"), "it lets the third one be: %s" % tricks)
	film_end("spare")
	await roll(func() -> bool: return not playing(), 40.0, 9999)


# --- the house remembers ---

func kitchen_drawer() -> Leaf:
	var best: Leaf = null
	for l: Node in World.stage.find_children("Drawer*", "AnimatableBody3D", true, false):
		if l is Leaf and Plan.room_at((l as Leaf).global_position) == &"kitchen" and (best == null or (l as Leaf).global_position.y < best.global_position.y): best = l
	return best


func _memory() -> void:
	var m := HouseMemory.me
	robin.teleport(robin.map.near(Vector3(5.0, 0, 1.5)), 0.0)
	m.unpack({})
	expect(m.pack().stands.is_empty() and m._wait.is_empty(), "a new life remembers nothing")
	# what the cat does today, with the paw
	var at := top("coffee")
	var mugs := await row(at[0], at[1], 1)
	mugs[0].title = "favourite mug"
	await shove(mugs[0], at[1], func() -> bool: return m.today.has("mug"), 12.0)
	expect(m.today.has("mug"), "a mug that fell is remembered: %s" % m.today)
	var l := kitchen_drawer()
	l.last_touch = &"cat"
	Bus.mischief.emit(&"opened", l, 3, l.global_position)
	var spot := Vector3(-2.75, 0.93, -4.60)
	cat.teleport(spot, 0.0)
	await until(func() -> bool: return m.today.has("counter"), 9.0)
	print("    the cat stands at %s, %s, %.1f s up" % [cat.global_position.snappedf(0.01), Plan.room_at(cat.global_position), m._up])
	expect(m.today.has("counter") and m.today.has("drawer"), "the counter and the drawer too: %s" % m.today)
	var vase: Prop = null
	for p in Props.all: if p.title == "grandmother's vase": vase = p
	m.today["vase"] = {"title": vase.title}
	# the night
	var kept := JSON.parse_string(JSON.stringify(m.pack())) as Dictionary
	m.unpack(kept)
	cat.teleport(Vector3(5.5, 0.02, 1.0), 0.0)
	World.cam.snap() if World.cam.has_method(&"snap") else null
	Bus.morning.emit(2)
	await until(func() -> bool: return m._wait.is_empty(), 12.0)
	expect(m._wait.is_empty() and m.things.size() == 4, "all four stand there in the morning: %s, waits %s" % [m.things.keys(), m._wait])
	if m.things.size() < 4: return
	if filming:
		var c := m.things["counter"] as Node3D
		var mug := m.things["mug"] as Node3D
		var shots: Array[Image] = []
		for v: Array in [[c.global_transform * Vector3(0.12, 0.13, -0.42), c.global_position + Vector3.UP * 0.04, 45.0], [mug.global_position + Vector3(0.2, 0.18, -0.35), mug.global_position + Vector3.UP * 0.04, 40.0],
				[vase.global_transform * Vector3(0.25, 0.15, -0.6), vase.center(), 40.0], [l.global_position + Vector3(0.15, 0.25, 0.75), l.global_position + Vector3.UP * 0.08, 45.0]]:
			look(v[0], v[1], v[2])
			await wait(25)
			shots.append(await picture(480))
		paste("morning", shots, 2)
		game_view()
	# the mug
	tricks.clear()
	var mug := m.things["mug"] as Prop
	var out: Vector3 = at[1]
	for i in 3:
		await behind(mug, out)
		if i == 0: expect(mug.freeze and mug.has_node(^"Putty"), "the mug stands in putty")
		await press("paw", 0.06)
		await ticks(40)
		if i < 2: expect(mug.global_position.distance_to((mug.get_node(^"Putty") as Putty)._home.origin) < 0.02, "swat %d: it holds" % (i + 1))
	expect(not mug.freeze and tricks.has(&"putty"), "the third one tears it off: %s" % tricks)
	# the card
	var card := m.things["counter"] as Prop
	var way := -card.global_basis.z
	for i in 4:
		await behind(card, way)
		hold("paw")
		await until(func() -> bool: return tricks.has(&"no"), 5.0)
		release("paw")
		if tricks.has(&"no"): break
		await press("paw", 0.06)
		await ticks(50)
	expect(tricks.has(&"no") and m.pushed, "the NO goes over the edge: %s" % tricks)
	# the tape, with the key
	expect(l.locked, "the drawer is taped shut")
	var tape := l.get_node(^"Tape") as DrawerTape
	var o := tape.out()
	cat.teleport(l.global_position + o * 0.40 + Vector3.UP * (0.02 - l.global_position.y), atan2(o.x, o.z))
	await ticks(20)
	print("    the bite can %s, cat at %s, tape at %s" % [tape._bite.can(cat), cat.global_position.snappedf(0.01), tape._bite.global_position.snappedf(0.01)])
	await press("use", 0.1)
	await until(func() -> bool: return not l.locked, 6.0)
	expect(not l.locked and tricks.has(&"childproof"), "teeth open it: %s" % tricks)
	# the vase
	vase.touch(&"cat")
	vase.apply_impulse(vase.global_basis * Vector3(0.1, 0.3, -1.4) * vase.mass)
	await until(func() -> bool: return tricks.has(&"scarf"), 4.0)
	await secs(1.0)
	expect(tricks.has(&"scarf") and not vase.is_broken and vase.breaks_at > 0.0, "one fall is free: %s" % tricks)
	# four cards
	var words := []
	for d in range(3, 7):
		m.today["counter"] = {"at": [spot.x, spot.y, spot.z], "yaw": 0.0}
		cat.teleport(Vector3(5.5, 0.02, 1.0), 0.0)
		await ticks(5)
		Bus.morning.emit(d)
		await until(func() -> bool: return m.things.has("counter"), 8.0)
		words.append([m.level, (m.things["counter"] as Prop).look.box.size.x if m.things.has("counter") else 0.0])
		m.pushed = true
	print("    cards %s" % [words])
	expect(words[-1][0] == 4 and words[1][1] > words[0][1] and words[3][1] < words[1][1], "bigger, bigger, and then a small one that says please")
	# a day without crimes
	m.today = {}
	Bus.morning.emit(8)
	expect(m.things.is_empty() and m._wait.is_empty(), "and nothing after a good day")


# --- it was the robot ---

func _robot() -> void:
	var v := RobotVac.now
	Blame.me.rest_until = -1.0                    # the part before may have used it up
	mind.senses.findings.clear()
	# a thing that lies on it, and nobody has seen how it got there
	v.start(&"human")
	v._going_home = false
	v.global_position = Vector3(-3.0, 0.0, 0.6)
	v._home = v._home
	robin.teleport(robin.map.near(Vector3(-4.6, 0, -2.6)), 0.0)
	cat.teleport(Vector3(-2.4, 0.02, 0.2), 0.8)
	await calm()
	var sock := Props.make(&"book", Transform3D(Basis.IDENTITY, v.global_position + Vector3.UP * 0.11), {"size": Vector3(0.13, 0.025, 0.19), "title": "stolen book"}, false)
	sock.home = Transform3D(Basis.IDENTITY, Vector3(3, 1, 3))
	sock.touch(&"cat")
	mind.patience = 0.8
	await secs(1.5)
	expect(not Blame.cargo(v).is_empty(), "it lies on the robot: %s" % (v.global_transform.affine_inverse() * sock.center()).snappedf(0.01))
	robin.teleport(robin.map.near(v.global_position + Vector3(1.2, 0, -1.5)), 0.0)
	robin.teleport(robin.global_position, atan2(robin.global_position.x - v.global_position.x, robin.global_position.z - v.global_position.z))
	var ok: bool = await roll(func() -> bool: return tricks.has(&"blame"), 25.0)
	expect(ok and mind.patience >= 0.8, "the robot gets the talking-to: %s, patience %.2f" % [tricks, mind.patience])
	expect(int(mind.played.get(&"scold", 0)) + int(mind.played.get(&"find", 0)) == 0, "and nobody scolds the cat")
	await roll(func() -> bool: return mind.scene == null or mind.scene.id != &"blame_robot", 15.0)
	expect(v.is_physics_processing() and v._going_home, "it drives to its corner")
	film_end("blame")
	if is_instance_valid(sock): sock.queue_free()
	# Robin has seen it
	await calm()
	tricks.clear()
	Blame.me.rest_until = -1.0
	var f := {"kind": &"fell", "pos": v.global_position, "what": sock, "points": 5}
	var shoe := Props.make(&"shoe", Transform3D(Basis.IDENTITY, v.global_position + Vector3(0.4, 0.02, 0)), {})
	f.what = shoe
	Blame.me.witnessed[shoe.get_instance_id()] = 1.0
	expect(not Blame.me.takes(f), "what Robin has seen is not the fault of the robot")
	Blame.me.witnessed.clear()
	expect(Blame.me.takes(f), "what nobody has seen is")
	await until(func() -> bool: return mind.scene != null and mind.scene.id == &"blame_robot", 3.0)
	await until(func() -> bool: return not v.is_physics_processing(), 12.0)
	Bus.spells_end.emit(&"paused")
	expect(v.is_physics_processing(), "a pause lets it go")
	mind._cancel()
	shoe.queue_free()


# --- one nice photograph ---

func _photo() -> void:
	var ph := Photograph.me
	ph.unpack({})
	await calm()
	var spot := Vector3(-2.3, 0.02, 0.35)
	mind.row = -1                                 # the day of Robin stands still in this test, and a part of it that has no time left lets nobody take a picture
	for how: String in World.arg("photos", "sit,run,fall,away").split(","):
		tricks.clear()
		cat.teleport(spot, 0.0)
		var stands: Vector3 = robin.map.near(Vector3(-3.0, 0, 2.3))
		robin.teleport(stands, atan2(stands.x - spot.x, stands.z - spot.z))          # nearer than 1.5 m Robin pets the cat instead
		ph.day = 0
		mind.love = 0.6
		mind.patience = 0.8
		mind._last.clear()
		for side: String in ["l", "r"]: if robin.held(side): robin.drop(side)          # with something in the hand Robin takes no photo
		if how != "sit": await press("rest", 0.1)
		var began := false
		for again in 6:                               # Robin looks about in the room. Who wants to be in the photo goes and sits down before their eyes once more
			began = await roll(func() -> bool: return ph.left > 0.0, 5.0)
			if began: break
			if mind.scene == null and not mind.senses.seen: robin.teleport(stands, atan2(stands.x - spot.x, stands.z - spot.z))
		if not began: print("    %s: Robin sees the cat %s, the cat %s %s %.2f m/s, Robin %s, %.1f m away, love %.2f, patience %.2f, scene %s, hands %s %s, photo of day %d, today %d, %.1f o'clock, wants %s" % [how, mind.senses.seen, Cat.Mode.keys()[cat.mode], cat.pose, cat.speed, robin.motion.posture,
			cat.global_position.distance_to(robin.global_position), mind.love, mind.patience, mind.scene.id if mind.scene else &"none", robin.held("l"), robin.held("r"), ph.day, ph._today(), World.clock.hour, mind._wants])
		if not expect(began, "%s: the telephone stands there: %s" % [how, ph.find_stand(cat)]): continue
		var lens := ph.phone.global_position
		var way := lens - cat.global_position
		match how:
			"sit":
				cat.teleport(cat.global_position, atan2(-way.x, -way.z))
				await until(func() -> bool: return ph.left < 5.0, 9.0)
				await press("rest", 0.1)
			"fall":
				await until(func() -> bool: return ph.left < 3.0, 9.0)
				ph.phone.shove(ph.phone.global_position + Vector3.UP * 0.05, (way * Vector3(1, 0, 1)).normalized() * -0.5 * ph.phone.mass + Vector3(0.05, 0.02, 0))
			"run":
				await until(func() -> bool: return ph.left < 0.45, 12.0)
				hold("jump")
			"away": cat.teleport(Vector3(5.5, 0.02, 1.0), 0.0)
		var n := ph.photos.size()
		await roll(func() -> bool: return ph.photos.size() > n, 12.0, 60)
		release("jump")
		print("    %s: %s %s, cat %s %s, %d bytes" % [how, ph.last, tricks, cat.pose, Cat.Mode.keys()[cat.mode], str(ph.photos[-1].jpg).length() if not ph.photos.is_empty() else 0])
		expect(ph.last == {"sit": &"say_fish", "run": &"bomb", "fall": &"floor", "away": &"nobody"}[how] and tricks.has(&"photo"), "%s: what is on it" % how)
		if filming and not ph.photos.is_empty():
			var img := Image.new()
			img.load_jpg_from_buffer(Marshalls.base64_to_raw(ph.photos[-1].jpg))
			img.save_jpg(dir.path_join("photo_%s.jpg" % how), 0.9)
		await roll(func() -> bool: return mind.scene == null or mind.scene.id != &"nice_photo", 30.0, 60)
		film_end("photo_scene_" + how)
		await calm()
	cat.teleport(Vector3(-4.0, 0.02, -2.6), 0.0)
	await until(func() -> bool: return not ph._to_hang, 6.0)
	if DisplayServer.get_name() == "headless":      # nothing is drawn there, so there is nothing to hang
		print("    no window, no photos")
		return
	expect(ph._frames.size() == ph.photos.size() and ph.photos.size() > 0, "%d hang in the hall" % ph._frames.size())
	var kept := JSON.parse_string(JSON.stringify(ph.pack())) as Dictionary
	ph.unpack({})
	expect(ph._frames.is_empty(), "a new life has none")
	ph.unpack(kept)
	expect(ph._frames.size() == kept.photos.size(), "and they are there again in the old life")
	if filming:
		var shots: Array[Image] = []
		for v: Array in [[Vector3(1.6, 0.35, 0.5), Vector3(0.4, 1.2, 0.0), 60.0], [Vector3(1.15, 1.25, 0.1), Vector3(0.4, 1.28, 0.02), 50.0]]:
			look(v[0], v[1], v[2])
			await wait(25)
			shots.append(await picture(640))
		paste("hall", shots, 2)
		game_view()

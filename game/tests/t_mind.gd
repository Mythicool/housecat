extends CatBench
## The mind of Robin. Pictures land in shots/mind.
##   bash tools/side.sh <<< "m1 100 --auto=t_mind --mind --only=words,ears"          fast parts want FPS=60 (fixed steps, no pictures)
## Parts: words ears day (--from=6.4 --to=11.5) found fly chores cost.   Films: --film=<name of a scene>, see FILMS. One sheet each, seen from the height of a cat.

var robin: Human
var mind: HumanMind
var cat: Cat


func go() -> void:
	dir = dir.path_join("mind")
	DirAccess.make_dir_recursive_absolute(dir)
	robin = World.human as Human
	mind = robin.mind
	cat = World.cat as Cat
	seed(int(World.arg("seed", "5")))
	World.set_state(&"playing")
	World.clock.running = false
	Bus.human_said.connect(func(w: String, m: StringName, _p: Vector3) -> void: if World.args.has("talk"): print("    says (%s) %s" % [m, w]))
	for n in World.arg("only").split(",", false): await call("_part_" + n)
	for n in World.arg("film").split(",", false): await _film(StringName(n))


## Waits in the time of the game. True when the test came true.
func until(test: Callable, seconds: float) -> bool:
	var end := mind.time + seconds
	while mind.time < end:
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


## Without pictures, and three ticks in every one of them: a lot faster with FPS=60. A tick still counts as 1/60 s.
func blind() -> void:
	get_viewport().disable_3d = true
	Engine.physics_ticks_per_second = 180
	Engine.time_scale = 3.0


func hush() -> void:
	mind._cancel()
	mind._wants.clear()
	mind.senses.findings.clear()
	mind._last.clear()
	mind._hold = 0.0


# =====================================================================  parts

func _part_words() -> void:
	var n := MindWords.count()
	expect(n >= 150, "%d lines" % n)
	var one := MindWords.line("Smokey, no. Get off the counter!")
	expect(one == "SMOKEY, NO. get OFF the counter!", one)
	expect(MindWords.heard(one) == "SMOKEY, NO. blah OFF blah blah!", MindWords.heard(one))
	MindWords.learn("counter")
	expect(MindWords.heard(MindWords.line("Get off the counter!")) == "blah OFF blah COUNTER!", "a learned word is understood")
	var said := {}
	for i in 30: said[MindWords.pick(&"no", 0.2, 0.5)[1]] = true
	expect(said.size() >= 4, "%d different lines for one situation" % said.size())
	for s: StringName in MindActs.SAYS.values(): if not MindWords.LINES.has(s): expect(false, "no lines for " + s)
	for r: Array in MindDay.ROWS:
		if not Plan.stations.has(r[1]): expect(false, "no station " + r[1])
		if not mind.day.has_method(r[2]): expect(false, "no function " + r[2])
	for c: StringName in MindChores.NAMES.values(): if not mind.chores.has_method(c): expect(false, "no chore " + c)
	for i in 6: print("    ", MindWords.heard(MindWords.pick([&"broke", &"stare", &"found", &"pet", &"off", &"night_up"][i], 0.6, 0.6)[1]))


func _part_ears() -> void:
	hush()
	robin.teleport(Vector3(4.6, 0, -2.6), 0.0)
	await wait(20)
	var s := mind.senses
	var here := s.loudness(Vector3(5.5, 0, -1.6), 0.75)
	var hall := s.loudness(Vector3(1.5, 0, -1.7), 0.75)
	var far := s.loudness(Vector3(-5.5, 0, 3.5), 0.75)
	robin.door(Plan.OPENINGS.hall_office).open_to(0.0, 8.0)
	await secs(1.5)
	var shut := s.loudness(Vector3(1.5, 0, -1.7), 0.75)
	print("  a breaking glass: same room %.2f, hall %.2f, behind a shut door %.2f, other end of the house %.2f" % [here, hall, shut, far])
	expect(here > hall and hall > shut and shut > far, "distance, walls and doors make a noise softer")
	robin.door(Plan.OPENINGS.hall_office).open_to(62.0, 8.0)


## One piece of the day at the usual speed. Every row has to be reached, in its order and in time.
func _part_day() -> void:
	blind()
	hush()
	var from := float(World.arg("from", "6.4"))
	var to := float(World.arg("to", "11.6"))
	cat.teleport(Vector3(-1.05, 0.0, -4.5), 0.0)          # out of their way, else they stop to pet it
	if not World.args.has("quiet"): mind._last[&"quiet"] = INF          # a cat that does nothing for hours is looked for, which is right, but here only the plan counts
	World.clock.set_time(from)
	mind.row = -1
	mind._go_on()
	await until(func() -> bool: return mind.reached.get(mind.row, false), 40.0)
	World.clock.running = true
	var late := {}
	var before := -1
	var stuck := 0.0
	var was := robin.global_position
	var cost := 0
	var n := 0
	while World.clock.hour < to and World.clock.day < 3:
		await get_tree().physics_frame
		cost += mind.cost_usec
		n += 1
		if mind.row >= 0 and mind.reached.get(mind.row, false) and not late.has(mind.row):
			late[mind.row] = MindDay.ahead(MindDay.ROWS[mind.row][0], World.clock.hour)
			if late[mind.row] > 12.0: late[mind.row] = 0.0
			print("  %5s  %-10s %-10s late %2.0f min, at %s, %s" % [World.clock.text(), MindDay.ROWS[mind.row][1], MindDay.ROWS[mind.row][2], late[mind.row] * 60.0, robin.global_position.snappedf(0.1), robin.motion.posture])
		if World.args.has("trace") and n % 180 == 0: print("      %s %s at %s, order %s, trip %s, lost %s" % [World.clock.text(), mind.scene.id if mind.scene else &"-", robin.global_position.snappedf(0.1), robin.order, robin.trip.state if robin.trip else -1, mind.scene.lost if mind.scene else false])
		if mind.row != before: before = mind.row
		if robin.trip and robin.global_position.distance_to(was) < 0.02: stuck += 1.0 / 60.0
		else:
			was = robin.global_position
			stuck = 0.0
		if stuck > 12.0:
			print("  stands for 12 s at %s in %s" % [was.snappedf(0.01), mind.scene.id if mind.scene else &"-"])
			stuck = 0.0
	World.clock.running = false
	var missed := []
	for i in MindDay.ROWS.size():
		var h: float = MindDay.ROWS[i][0]
		if h >= from and h < to - 0.5 and not late.has(i): missed.append("%s %s" % [MindDay.ROWS[i][1], MindDay.ROWS[i][2]])
	expect(missed.is_empty(), "every place of the day was reached %s" % str(missed))
	var slow := late.keys().filter(func(i: int) -> bool: return MindDay.ROWS[i][0] > from + 0.3 and MindDay.ROWS[i][0] < to and MindDay.ROWS[i][2] != &"parcel" and late[i] > 0.2).map(func(i: int) -> String: return "%s %.0f min" % [MindDay.ROWS[i][2], late[i] * 60.0])
	expect(slow.size() <= 1, "not more than one place later than 12 minutes (the cat was petted on the way) %s" % str(slow))
	print("  the longest thought %.2f ms" % (mind.worst_usec / 1000.0))
	print("  scenes ", mind.played)


## Time in the scripts: an hour of the game with walks, a crash, and a cat in view. Run it with QUIET=1.
func _part_cost() -> void:
	hush()
	await put(Vector3(-4.6, 0, -3.0), Vector3(-2.4, 0, 0.6), 11.65)
	mind.row = -1
	World.clock.running = true
	game_view()
	mind.worst_usec = 0
	var thoughts := PackedInt32Array()
	var body := PackedInt32Array()
	var last := -1.0
	var end := mind.time + 40.0
	var crash := false
	while mind.time < end:
		await get_tree().process_frame
		body.append(robin.motion.cost_usec)
		if mind.time > end - 25.0 and not crash:
			crash = true
			var v := thing(&"vase", Vector3(-3.0, 0.02, 0.5))
			World.props.smash(v, v.global_position)
		if mind._next != last:
			last = mind._next
			thoughts.append(mind.cost_usec)
	World.clock.running = false
	thoughts.sort()
	body.sort()
	var sum := 0
	for u in thoughts: sum += u
	var all := 0
	for u in body: all += u
	var mean := sum / 1000.0 / thoughts.size()
	var each := mean * 5.0 * 40.0 / body.size()
	print("  a thought: %.2f ms on average, %.2f in 95 of 100, %.2f at most, %d thoughts" % [mean, thoughts[int(thoughts.size() * 0.95)] / 1000.0, thoughts[-1] / 1000.0, thoughts.size()])
	print("  a picture: mind %.3f ms, motion %.2f ms on average, %.2f in 95 of 100, %d pictures in 40 s" % [each, all / 1000.0 / body.size(), body[int(body.size() * 0.95)] / 1000.0, body.size()])
	expect(each + all / 1000.0 / body.size() < 1.5, "all scripts of Robin stay below 1.5 ms in a picture")


## A nap makes time fly: afterwards Robin is where the day is, and the bowls are full.
func _part_fly() -> void:
	blind()
	hush()
	if World.sim: World.sim.needs.frozen = true          # a hungry cat calls, and Robin comes with a treat instead
	cat.teleport(Vector3(4.6, 0.0, 4.4), 0.0)
	World.clock.set_time(16.6)
	mind.row = -1
	mind._go_on()
	await secs(3.0)
	mind.bowl(&"eat").left = 0.0
	World.clock.speed = 40.0
	World.clock.running = true
	await until(func() -> bool: return World.clock.hour > 20.5, 20.0)
	World.clock.speed = 1.0
	await until(func() -> bool: return robin.motion.posture == &"sit" and MindDay.ROWS[mind.row][1] == &"sofa", 25.0)
	World.clock.running = false
	expect(MindDay.ROWS[mind.row][1] == &"sofa" and robin.motion.posture == &"sit", "after the nap Robin sits on the sofa (%s, %s)" % [MindDay.ROWS[mind.row][1], robin.motion.posture])
	expect(mind.bowl(&"eat").left > 0.9, "the bowl was filled meanwhile, %d parts of the day were left out" % mind.skipped)


# =====================================================================  scenes: --film=a,b makes sheets, --only=scenes --list=a,b plays them without pictures

var filming := false
var _eye := Vector3.INF

const SCENES := ["look_up", "check", "broke", "scold", "wipe", "put_back", "stare", "spared", "no", "shoo", "laugh", "sigh", "facepalm", "resign", "carry", "timeout", "off", "photo", "pet", "play", "treat", "lap", "greet", "in_way", "night", "early",
	"tree", "tap", "tv", "record", "curtain", "paper", "robot", "leaf", "letter", "gift", "feed", "tripped"]


func _part_scenes() -> void:
	blind()
	var list := World.arg("list").split(",", false)
	for n in (list if not list.is_empty() else PackedStringArray(SCENES)): await _play(n)


func _film(n: StringName) -> void:
	filming = true
	await _play(n)


func _play(n: String) -> void:
	hush()
	mind.has_day = false
	mind.patience = 0.8
	mind.love = 0.6
	mind.played.clear()
	mind.acts._pushed.clear()
	mind.acts._heard.clear()
	cat.holding = null
	_eye = Vector3.INF
	print(" ", n)
	await call("_do_" + n)
	if mind.acts.door: mind.acts._unlock(true)
	hush()
	if robin.hands.cat_on_arm: robin.hands.free_cat()
	if robin.hands.broom: robin.hands.take_broom(false)


## Robin and the cat on their places, looking at each other.
func put(robin_at: Vector3, cat_at: Vector3, hour := 11.0, rest: StringName = &"") -> void:
	World.clock.set_time(hour)
	if World.light: World.light.refresh()
	var d := cat_at - robin_at
	robin.sleep(false)
	robin.teleport(robin_at, atan2(-d.x, -d.z))
	robin.dress(hour)
	cat.teleport(cat_at + Vector3.UP * 0.01, atan2(d.x, d.z))
	cat.acts.rest = rest
	for k: StringName in [&"greet", &"pet", &"pose", &"glance", &"play", &"cute"]: mind._last[k] = mind.time          # only what the scene is about
	await until(func() -> bool: return false, 0.7)


## Plays until ends() is true or the seconds are over. With --film it makes a sheet of 12 pictures meanwhile. Returns true when it ended by itself.
func roll(file: String, seconds: float, ends: Callable, every := 0.0) -> bool:
	if not filming:
		var said := [0.0]
		return await until(func() -> bool:
			if World.args.has("trace") and mind.time > said[0]:
				said[0] = mind.time + 3.0
				print("    %6.1f    at %s, order %s, play %s, trip %s, cat %.1f m away" % [mind.time, robin.global_position.snappedf(0.1), robin.order, robin.playing(), "state %d waits %.1f" % [robin.trip.state, robin.trip._waits] if robin.trip else "-", robin.global_position.distance_to(cat.global_position)])
			return ends.call(), seconds)
	var shots: Array[Image] = []
	var next := mind.time
	var end := mind.time + seconds
	var ok := false
	if every == 0.0: every = seconds / 12.0
	while mind.time < end and shots.size() < 16:
		if mind.time >= next:
			next += every
			_follow()
			await wait(2)
			shots.append(await picture(480))
		await get_tree().physics_frame
		if ends.call():
			if ok and mind.time > next - 0.05: break
			ok = true
	paste(file, shots, 4)
	return ok


## A place at the height of a cat from where Robin and the cat can be seen. It stays there as long as nothing is in between.
func _follow() -> void:
	var r := robin.motion.chest_at() - Vector3.UP * 0.15
	var c := cat.global_position + Vector3.UP * 0.15
	var far := _eye.distance_to(r) if _eye != Vector3.INF else 99.0
	if far > 4.2 or far < 1.4 or not World.ray(_eye, r, World.SOLID).is_empty():
		var top := -INF
		var best := r + Vector3(0, -0.5, 2.2)
		for y: float in [0.38, 0.75]:
			for ring: float in [1.9, 2.4, 3.0]:
				for k in 20:
					var q := Vector3(r.x, y, r.z) + Vector3(ring, 0, 0).rotated(Vector3.UP, TAU * k / 20.0)
					if Plan.room_at(q) == &"outside" or not World.ray(q, r, World.SOLID).is_empty(): continue
					if not World.ray(q, q + (r - q).normalized() * 0.4, 0x7fffffff).is_empty(): continue
					var face := (-robin.global_basis.z).dot((q - r).normalized())
					var score := face * 0.8 - absf(ring - 2.4) * 0.4 - y * 0.5 + (0.7 if World.ray(q, c, World.SOLID).is_empty() else 0.0)
					score -= 0.8 if q.distance_to(c) < 0.6 else 0.0
					if score > top:
						top = score
						best = q
		_eye = best
	var mid := r.lerp(c, 0.30) if c.distance_to(r) < 2.6 else r
	look(_eye, mid, 62.0)


func idle() -> bool: return mind.scene == null and mind._wants.is_empty() and mind.senses.next_finding().is_empty()
func did(what: StringName) -> bool: return int(mind.played.get(what, 0)) > 0


func start(what: StringName, about: Variant = null) -> void: mind._start(what, mind.STERN, about if about != null else cat)


## From how many places on the floor can Robin pick something up?
func _part_reach() -> void:
	robin.teleport(Vector3(-4.6, 0, -3.0))
	await wait(5)
	for room: StringName in [&"kitchen", &"living", &"office", &"bedroom", &"bath", &"entry"]:
		var box: Rect2 = (Plan.ROOMS[room] as Rect2).grow(-0.3)
		var free := 0
		var can := 0
		var bad := []
		for i in 160:
			var p := Vector3(box.position.x + randf() * box.size.x, 0.03, box.position.y + randf() * box.size.y)
			if not World.ray(p + Vector3.UP * 0.5, p).is_empty(): continue
			free += 1
			robin.global_position = robin.map.near(Vector3(p.x, 0, p.z), 4.0)
			if robin.hands.spot(p, "r").is_empty(): bad.append(Vector2(p.x, p.z).snappedf(0.1))
			else: can += 1
		print("  %-8s %d of %d, not: %s" % [room, can, free, str(bad.slice(0, 9))])
		expect(can > free * 0.8, "things on the floor of the %s can be picked up" % room)


## Plays one reaction by itself.
func one(what: StringName, seconds: float, robin_at := Vector3(-3.6, 0, 0.4), cat_at := Vector3(-2.3, 0, 0.2), rest: StringName = &"sit") -> void:
	await put(robin_at, cat_at, 11.0, rest)
	mind.has_day = false
	start(what)
	expect(await roll(String(what), seconds, func() -> bool: return idle() or mind.scene != null and mind.scene.id != what), what + " ends by itself")          # what Robin does after it is another matter


func _do_no() -> void: await one(&"no", 7.0)
func _do_shoo() -> void: await one(&"shoo", 9.0, Vector3(-4.4, 0, 0.6))
func _do_laugh() -> void: await one(&"laugh", 6.0)
func _do_sigh() -> void: await one(&"sigh", 7.0)
func _do_facepalm() -> void: await one(&"facepalm", 6.0)
func _do_resign() -> void: await one(&"resign", 10.0)
func _do_photo() -> void: await one(&"photo", 14.0, Vector3(-4.6, 0, 0.6), Vector3(-2.3, 0, 0.2), &"loaf")
func _do_pet() -> void: await one(&"pet", 14.0, Vector3(-3.9, 0, 0.6))
func _do_play() -> void: await one(&"play", 40.0, Vector3(-4.4, 0, 0.6))
func _do_treat() -> void: await one(&"treat", 50.0, Vector3(-3.6, 0, -2.6), Vector3(-4.6, 0, -2.4))
func _do_gift() -> void: await one(&"gift", 16.0)
func _do_greet() -> void: await one(&"greet", 14.0)
func _do_tripped() -> void: await one(&"tripped", 22.0)


func _do_look_up() -> void:
	await put(Vector3(-4.6, 0, -3.0), Vector3(-1.0, 0, 3.0))
	World.noise(Vector3(-1.0, 0, 3.0), 0.40, &"land", cat)
	expect(await roll("look_up", 7.0, func() -> bool: return did(&"look_up") and idle()), "a soft noise makes Robin look up")


func _do_check() -> void:
	await put(Vector3(-4.6, 0, -3.0), Vector3(-1.0, 0, 3.0))
	World.noise(Vector3(-1.0, 0, 2.2), 0.8, &"fall", null)
	expect(await roll("check", 30.0, func() -> bool: return did(&"check") and idle()), "a loud noise makes Robin come")
	expect(Plan.room_at(robin.global_position) == &"living", "Robin came into the living room")


func thing(kind: StringName, at: Vector3, o := {}) -> Prop:
	var p := Props.make(kind, Transform3D(Basis.IDENTITY, at), o)
	p.touch(&"cat")
	return p


## A vase breaks while Robin is in the kitchen. They hear it, come, find it, look for the culprit, and fetch the broom.
func _do_broke() -> void:
	await put(Vector3(-4.6, 0, -3.0), Vector3(-2.2, 0, 1.0), 11.0, &"sit")
	robin.look(null)
	robin.teleport(robin.global_position, 0.0)
	await until(func() -> bool: return false, 0.6)
	var v := thing(&"vase", Vector3(-3.0, 0.02, 0.5), {"title": "the test vase"})
	World.props.smash(v, v.global_position)
	var ok := await roll("broke", 95.0, func() -> bool: return did(&"sweep") and idle(), 5.0)
	expect(did(&"check") and did(&"find"), "Robin heard it, came and found it")
	expect(ok and PropShards.near(Vector3(-3.0, 0, 0.5), 1.8).is_empty(), "the shards are swept up, %d left" % PropShards.near(Vector3(-3.0, 0, 0.5), 1.8).size())


func _do_scold() -> void:
	await put(Vector3(-4.4, 0, 0.4), Vector3(-2.6, 0, 0.6), 11.0, &"sit")
	var v := thing(&"vase", Vector3(-2.9, 0.02, 0.2), {"title": "the other vase"})
	World.props.smash(v, v.global_position)
	expect(await roll("scold", 14.0, func() -> bool: return did(&"scold") and (mind.scene == null or mind.scene.id != &"scold")), "Robin saw it and says so")
	expect(mind.patience < 0.8, "patience %.2f" % mind.patience)


func _do_wipe() -> void:
	await put(Vector3(-4.0, 0, -2.6), Vector3(-3.0, 0, -1.9), 11.0, &"sit")
	Spills.pour(&"coffee", Vector3(-3.6, 0.4, -2.2), 0.18, Vector3.ZERO, true)
	expect(await roll("wipe", 34.0, func() -> bool: return did(&"wipe") and idle()), "a puddle is wiped away")
	expect(mind.senses.mess_at(Vector3(-3.6, 0, -2.2), 0.8) == null, "the floor is dry")


func _do_put_back() -> void:
	await put(Vector3(-3.7, 0, 0.7), Vector3(-2.4, 0, 0.2), 11.0, &"sit")
	var p: Prop = null
	for q in Props.all: if q.kind == &"book" and q.title.begins_with("a novel"): p = q
	expect(p != null, "there is a novel")
	p.touch(&"cat")
	p.global_position = Vector3(-3.4, 0.05, 0.1)
	Bus.mischief.emit(&"fell", p, 4, p.global_position)
	await until(func() -> bool: return false, 0.5)
	print("    the novel is at %s, a place to stand: %s, home %s" % [p.center().snappedf(0.01), robin.hands.spot(p.center(), "r"), robin.hands.spot(p.home.origin, "r")])
	expect(await roll("put_back", 40.0, func() -> bool: return did(&"put_back") and idle()), "a thing that fell is put back")
	expect(p.global_position.distance_to(p.home.origin) < 0.25, "it lies %.2f m from its place" % p.global_position.distance_to(p.home.origin))


## The cat on the low table with a glass before it. key: how long the paw pushes.
func _push(file: String, seconds: float) -> Prop:
	var hands := mind.takes_push                  # Robin with a hand free would catch it (TwoHands), and here they only stare
	mind.takes_push = Callable()
	mind._cancel()                                # what is left of the push before: Robin is still busy with that mug and does not stare
	mind._wants.clear()
	robin.stop()
	var t := Vector3.ZERO
	for q in Props.all: if q.title == "favourite mug": t = q.home.origin
	for q in Props.near(t, 0.40): q.global_position += Vector3(0, -5, 0)                   # room for one thing
	var p := Props.make(&"mug", Transform3D(Basis.IDENTITY, t), {"color": Color(0.62, 0.74, 0.78), "title": "the best mug", "worth": 20})
	var out := Vector3(signf(t.x + 3.3), 0, 0)
	var sofa: Vector3 = Plan.stations[&"sofa"].at.origin
	out = Vector3(t.x - sofa.x, 0, t.z - sofa.z).normalized()
	var way := out.rotated(Vector3.UP, PI * 0.5)
	if not World.ray(t + way * 0.26 + Vector3.UP * 0.2, t + way * 0.26 + Vector3.DOWN * 0.3).is_empty(): way = -way
	World.clock.set_time(11.0)
	cat.teleport(Vector3(t.x, t.y + 0.01, t.z) - way * 0.27, atan2(-way.x, -way.z))
	var spot: Variant = mind.place_before(Vector3(t.x, 0, t.z) + way * 0.6, 1.7)
	robin.teleport((spot as Transform3D).origin, (spot as Transform3D).basis.get_euler().y)
	robin.dress(11.0)
	await until(func() -> bool: return false, 0.8)
	var paw := cat.get_node("Paw") as CatPaw
	paw.target = p
	hold("paw")
	var t0 := mind.time
	await roll(file, 24.0, func() -> bool:
		if mind.time - t0 > seconds and _down.has("paw"): release("paw")
		return did(&"stare") and (mind.scene == null or mind.scene.id != &"stare"), 1.3)
	if _down.has("paw"): release("paw")
	mind.takes_push = hands
	return p


func _do_stare() -> void:
	mind.played.clear()
	mind.told.clear()
	var p := await _push("stare", 99.0)
	expect(did(&"stare"), "Robin sees the slow push")
	expect(int(mind.told.get(&"beaten", 0)) == 1, "the thing fell, and Robin has lost: %s, height %.2f" % [mind.told, p.global_position.y if is_instance_valid(p) else -1.0])


func _do_spared() -> void:
	mind.played.clear()
	mind.told.clear()
	var p := await _push("spared", 1.6)
	expect(int(mind.told.get(&"spared", 0)) == 1, "the cat let it be, and Robin is grateful: %s" % mind.told)
	if is_instance_valid(p): p.queue_free()


func _do_carry() -> void:
	await put(Vector3(4.6, 0, -2.4), Vector3(4.2, 0, -1.7), 11.0, &"sit")
	mind.patience = 0.1
	start(&"carry_out")
	var ok := await roll("carry", 60.0, idle, 3.6)
	expect(ok and int(mind.told.get(&"shut_out", 0)) > 0, "the cat was carried out of the office and the door is shut")
	expect(Plan.room_at(cat.global_position) != &"office", "the cat is in the %s" % Plan.room_at(cat.global_position))
	cat.teleport(Vector3(2.2, 0.01, -1.72), -PI * 0.5)
	mind.acts.door_time -= 30.0
	mind.played.erase(&"let_in")
	expect(await roll("let_in", 30.0, func() -> bool: return did(&"let_in") and idle()), "Robin lets it in again")
	expect(robin.door(Plan.OPENINGS.hall_office).angle > 0.8 and not robin.door(Plan.OPENINGS.hall_office).locked, "the door is open")


func _do_timeout() -> void:
	await put(Vector3(-3.6, 0, 0.4), Vector3(-2.9, 0, 0.6), 11.0, &"sit")
	mind.patience = 0.0
	mind.love = 0.4
	start(&"carry_out")
	var ok := await roll("timeout", 80.0, idle, 5.0)
	expect(ok and Plan.room_at(cat.global_position) == &"bedroom", "a time-out in the bedroom, the door is %s" % ("shut" if mind.acts.door else "open"))


func _do_off() -> void:
	await put(Vector3(-3.6, 0, -2.6), Vector3(-3.6, 0.92, -4.62), 11.0)
	mind.patience = 0.3
	expect(await roll("off", 40.0, func() -> bool: return did(&"off") and idle()), "a cat on the counter is told to come down")
	print("    the cat is at height %.2f" % cat.global_position.y)


func _do_lap() -> void:
	await put(Vector3(-3.6, 0, 0.4), Vector3(-2.3, 0, 0.2))
	robin.use(&"sofa")
	await until(func() -> bool: return not robin.busy(), 20.0)
	var l := robin.lap.global_transform * robin._lap_shape.position
	cat.teleport(l + Vector3.UP * 0.07, robin.yaw)
	cat.acts.rest = &"loaf"
	await until(func() -> bool: return false, 1.0)
	print("    the cat is on %s at %s, the lap at %s, mode %d" % [cat.floor_body, cat.global_position.snappedf(0.01), l.snappedf(0.01), cat.mode])
	expect(await roll("lap", 22.0, func() -> bool: return did(&"lap") and int(mind.told.get(&"pet", 0)) > 0 and mind.scene != null and mind.scene.age() > 10.0), "a cat on the lap is stroked, and Robin stays")
	cat.teleport(Vector3(-2.3, 0.01, 0.2), 0.0)
	expect(await until(idle, 16.0), "when it goes, the scene ends")


func _do_in_way() -> void:
	await put(Vector3(-0.6, 0, -1.7), Vector3(0.6, 0, -1.7), 11.0, &"loaf")
	start(&"in_way")
	expect(await roll("in_way", 36.0, idle), "Robin talks to the cat in the way and lifts it aside")


func _do_night() -> void:
	await put(Vector3(4.0, 0, 3.2), Vector3(1.4, 0, 1.0), 2.8)
	robin.use(&"bed")
	await until(func() -> bool: return not robin.busy(), 30.0)
	robin.dress(2.8)
	robin.sleep(true)
	World.noise(Vector3(1.4, 0, 1.0), 0.5, &"fall", null)
	await until(func() -> bool: return did(&"stir"), 3.0)
	expect(did(&"stir") or did(&"night"), "a noise in the night disturbs Robin")
	World.noise(Vector3(3.0, 0, 1.0), 1.0, &"break", null)
	expect(await roll("night", 50.0, func() -> bool: return did(&"night") and idle(), 4.0), "a loud one makes them get up")


func _do_early() -> void:
	await put(Vector3(4.0, 0, 3.2), Vector3(5.6, 0, 1.6), 5.6)
	mind.has_day = true                              # their own day puts them to bed. By hand they lay there twice, and the first call found them awake
	mind.bowl(&"eat").left = 0.0
	expect(await until(func() -> bool: return mind.acts.asleep() and robin.motion.posture == &"lie", 60.0), "Robin sleeps at 5:36")
	for i in 4:
		cat.meow(&"food")
		await until(func() -> bool: return false, 1.4)
	expect(await roll("early", 110.0, func() -> bool: return did(&"early") and idle(), 5.0) and mind.bowl(&"eat").left > 0.9, "a cat that calls before dawn gets its breakfast")


func _do_feed() -> void:
	await put(Vector3(-3.6, 0, -2.6), Vector3(-4.95, 0, -1.40), 8.02, &"sit")
	mind.bowl(&"eat").left = 0.0
	mind.row = 3
	mind._again = false
	mind._seat_done = true
	mind.has_day = true
	expect(await roll("feed", 26.0, func() -> bool: return mind.bowl(&"eat").left > 0.9 and mind.scene != null and mind.scene.age() > 12.0) , "the bowl is filled at eight o'clock")


func _do_tree() -> void:
	await put(Vector3(-3.4, 0, 1.2), Vector3(-2.3, 0, 0.6))
	var t := FirTree.now
	t._by_cat = true
	t.lean = Vector2(-0.30, -0.10)
	t.wake()
	await until(func() -> bool: return t.is_down(), 14.0)
	expect(t.is_down(), "the tree lies on the floor")
	expect(await roll("tree", 80.0, func() -> bool: return did(&"raise_tree") and not t.is_down() and mind.scene != null and mind.scene.id != &"raise_tree", 4.0), "Robin puts it up again")
	await until(idle, 60.0)
	print("    %d balls still lie around, %s" % [t.loose_balls().size(), mind.played])


func _do_tap() -> void:
	await put(Vector3(-3.4, 0, -2.2), Vector3(-4.4, 0, -2.0))
	var t: RunningTap = null
	for q in RunningTap.all: if Plan.room_at(q.global_position) == &"kitchen": t = q
	t.open(&"cat")
	expect(await roll("tap", 30.0, func() -> bool: return not t.is_on and idle()), "Robin shuts the tap")


func _do_tv() -> void:
	await put(Vector3(-2.6, 0, 2.4), Vector3(-2.0, 0, 1.4))
	Television.now.switch(true)
	expect(await roll("tv", 30.0, func() -> bool: return not Television.now.is_on and idle()), "Robin turns the television off")


func _do_record() -> void:
	var at: Vector3 = Plan.stations[&"records"].at * Vector3(0, 0, 1.4)
	await put(robin.map.near(Vector3(at.x, 0, at.z)), Vector3(-2.6, 0, 0.6))
	var r := RecordPlayer.now
	r.play(&"cat")
	Bus.mischief.emit(&"record_hangs", r, 25, r.global_position)
	robin.look(r)
	expect(await roll("record", 40.0, func() -> bool: return not r.is_on and idle()), "Robin stops the record")


func _do_curtain() -> void:
	var c: Curtain = null
	for q in Curtain.all: if Plan.room_at(Vector3(clampf(q.global_position.x, -6.4, 6.4), 0, clampf(q.global_position.z, -4.8, 4.8))) == &"bedroom": c = q
	var p := Vector3(c.global_position.x, 0, c.global_position.z)
	await put(robin.map.near(Vector3(4.2, 0, 2.6)), robin.map.near(Vector3(4.6, 0, 3.4)))
	for i in 6: if not c.is_down(): c._pop(3.0)
	if not c.is_down(): c._falls = true
	Bus.mischief.emit(&"curtain_down", c, 40, p)
	mind.senses.findings[-1].seen = true
	expect(await roll("curtain", 40.0, func() -> bool: return did(&"hang_curtain") and idle()), "Robin hangs up the curtain")
	expect(not c.is_down(), "it hangs")


func _do_paper() -> void:
	await put(Vector3(1.5, 0, -3.2), Vector3(2.0, 0, -3.6))
	var r := PaperRoll.now
	for i in 12:
		r.pull(3.0)
		await until(func() -> bool: return false, 0.4)
	await until(func() -> bool: return r.left <= 0.0, 12.0)
	mind.senses.findings.map(func(f: Dictionary) -> void: f.seen = true)
	expect(await roll("paper", 40.0, func() -> bool: return r.left > 0.0 and idle()), "a new roll of paper")


func _do_robot() -> void:
	await put(Vector3(-3.6, 0, -2.2), Vector3(-4.6, 0, -2.0))
	var r := RobotVac.now
	r.state = RobotVac.STUCK
	r.global_position = Vector3(-3.2, r.global_position.y, -3.0)
	Bus.mischief.emit(&"robot_sock", r, 25, r.global_position)
	mind.senses.findings[-1].seen = true
	expect(await roll("robot", 36.0, func() -> bool: return did(&"help_robot") and idle()), "Robin helps the robot")
	expect(not r.is_stuck(), "it drives again")
	r.go_home()


func _do_leaf() -> void:
	await put(Vector3(-3.4, 0, -2.6), Vector3(-4.6, 0, -2.0))
	var l := get_tree().get_first_node_in_group(&"treat_cupboard") as Leaf
	l.open(0.9)
	await until(func() -> bool: return false, 1.5)
	Bus.mischief.emit(&"opened", l, 3, l.global_position)
	mind.senses.findings[-1].seen = true
	expect(await roll("leaf", 26.0, func() -> bool: return l.amount < 0.1 and idle()), "Robin shuts the cupboard")


func _do_letter() -> void:
	await put(Vector3(4.6, 0, -2.4), Vector3(4.2, 0, -1.7))
	Bus.mischief.emit(&"letter_sent", TypingCat.now, 30, Vector3(4.9, 0.8, -4.5))
	mind.senses.findings[-1].seen = true
	expect(await roll("letter", 50.0, func() -> bool: return did(&"read_letter") and idle()), "Robin reads what the cat has sent")

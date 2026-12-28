extends CatBench
## The deed to the house: what the cat has rubbed its cheek on belongs to it, and Robin knows the law. Pictures land in shots/deed.
##   bash tools/hp.sh <<< "d1 200 --auto=t_deed --mind --only=rub"
## Parts: rub places save law day staff end cost review. A whole day in four pieces: --only=day --from=6.6 --to=11.8, 11.7 17.7, 17.6 23.6, 22.6 31.2
## Films (WIN=1): --film=sofa,leg,robin,nose,seats,near,staff, one sheet each

const T := 1.0 / 60.0

var cat: Cat
var robin: Human
var mind: HumanMind
var deed: Deed
var tricks := {}                 ## id -> how often
var did := {}                    ## verb -> how often
var filming := false


func go() -> void:
	dir = dir.path_join("deed")
	DirAccess.make_dir_recursive_absolute(dir)
	cat = World.cat as Cat
	robin = World.human as Human
	mind = robin.mind if robin else null
	deed = Deed.me
	seed(int(World.arg("seed", "5")))
	World.set_state(&"playing")
	World.clock.running = false
	Bus.trick.connect(func(id: StringName, _w: String, _n: int, _p: Vector3) -> void: tricks[id] = int(tricks.get(id, 0)) + 1)
	Bus.cat_did.connect(func(verb: StringName, _w: Node) -> void: did[verb] = int(did.get(verb, 0)) + 1)
	Bus.human_said.connect(func(w: String, m: StringName, _p: Vector3) -> void: if World.args.has("talk"): print("    says (%s) %s" % [m, w]))
	if not expect(deed != null, "the land register is open"): return
	for n in World.arg("only").split(",", false): await call("_part_" + n)
	for n in World.arg("film").split(",", false): await call("_film_" + n)


# --- helpers ---

## So many seconds of the game, counted in ticks.
func ticks(seconds: float) -> void:
	for i in roundi(seconds * 60.0): await get_tree().physics_frame


func until(test: Callable, seconds: float) -> bool:
	for i in roundi(seconds * 60.0):
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


## Robin does nothing by themselves and stands out of the way.
func hush(at := Vector3(4.6, 0.0, -2.4)) -> void:
	if mind == null: return
	mind._cancel()
	mind._wants.clear()
	mind.senses.findings.clear()
	mind._last.clear()
	mind.has_day = false
	mind._hold = 0.0
	robin.teleport(at, 0.0)


func put(at: Vector3, yaw: float) -> void:
	for a in ["groom", "forward", "back", "left", "right", "sense"]: release(a)
	await ticks(0.05)
	cat.teleport(at, yaw)
	if cat.camera: cat.camera.snap()
	if Tricks.me: Tricks.me.innocent.left = 0.0
	did.clear()
	tricks.clear()
	await ticks(0.2)


func rub_for(seconds: float) -> void:
	hold("groom")
	await ticks(seconds)
	release("groom")
	await ticks(0.1)


## Waits for the next thing worth a picture and draws nothing meanwhile.
func skip_to(test: Callable, seconds: float) -> bool:
	get_viewport().disable_3d = true
	var came := await until(test, seconds)
	get_viewport().disable_3d = false
	await ticks(0.4)
	return came


# =====================================================================  parts

func _part_rub() -> void:
	hush()
	const SOFA := Vector3(-2.46, 0.0, 2.75)
	# a tap washes the paw, also beside a sofa
	await put(SOFA, 0.0)
	expect(cheek_id() == &"sofa", "beside the sofa the cheek finds %s" % cheek_id())
	hold("groom")
	await ticks(0.08)
	release("groom")
	await ticks(0.15)
	expect(cat.acts.rest == &"groom" and int(did.get(&"groom", 0)) == 1 and deed.mine.is_empty(), "a tap washes the paw, once, and signs nothing (%s, %s)" % [cat.acts.rest, did])
	# half a stroke is no stroke
	await put(SOFA, 0.0)
	await rub_for(0.5)
	expect(int(did.get(&"groom", 0)) == 1 and deed.mine.is_empty() and cat.acts.rest == &"groom", "let go after half a second: the cat washes, once (%s)" % did)
	# a whole one
	await put(SOFA, 0.0)
	hold("groom")
	await ticks(0.6)
	expect(cat.acts.verb == &"rub" and cat.pose == &"rub", "after half a second the cat rubs (%s, %s)" % [cat.acts.verb, cat.pose])
	await ticks(0.55)
	var gap := -2.28 - cat.global_position.x
	expect(deed.owns(&"sofa") and int(tricks.get(&"deed", 0)) == 1, "after 0.8 s the sofa belongs to the cat, one trick (%s)" % tricks)
	expect(gap > 0.06 and gap < 0.13, "the flank is at the arm of the sofa, %.3f m" % gap)
	release("groom")
	await ticks(0.3)
	expect(cat.acts.verb == &"" and not cat.driver.is_valid() and cat.mode == Cat.Mode.GROUND and int(did.get(&"groom", 0)) == 0, "let go: it is free, and does not wash (%s, %s)" % [cat.acts.verb, did])
	expect((deed.mine[&"sofa"] as PackedVector3Array).size() >= 2, "the nose finds the line again, %d places" % (deed.mine[&"sofa"] as PackedVector3Array).size())
	var far := cat.global_position.distance_to(SOFA)
	expect(far > 0.10, "it has walked along, %.2f m" % far)
	tricks.clear()
	await rub_for(1.2)
	expect(int(tricks.get(&"deed", 0)) == 0 and deed.mine.size() == 1, "the same thing counts once a day")
	# with the stick it goes farther, round the corner
	await put(SOFA, 0.0)
	hold("groom")
	await ticks(0.3)
	hold("forward")
	await ticks(2.8)
	print("  with the stick along it: %.2f m, at %s, yaw %.0f" % [deed.cheek.gone, cat.global_position.snappedf(0.01), rad_to_deg(cat.yaw)])
	expect(deed.cheek.gone > 0.9 and deed.cheek.on and absf(angle_difference(cat.yaw, -PI * 0.5)) < 0.5, "with the stick it goes on along the edge and round the corner")
	release("forward")
	release("groom")
	await ticks(0.3)
	# only the key: slower, and never away from the edge
	await put(SOFA, 0.0)
	hold("groom")
	await ticks(0.6)
	var worst := 0.0
	var wags := 0.0
	var last := cat.yaw
	var near_eye := INF
	for i in 48:
		await ticks(0.1)
		if cat.camera: near_eye = minf(near_eye, cat.camera.global_position.distance_to(cat.global_position + Vector3.UP * 0.15))
		worst = maxf(worst, absf(deed.cheek._far - CheekRub.GAP))
		wags += maxf(angle_difference(last, cat.yaw), 0.0)
		last = cat.yaw
	print("  only the key: %.2f m, at %s, yaw %.0f, %.3f m off at most, %.0f degrees to and fro" % [deed.cheek.gone, cat.global_position.snappedf(0.01), rad_to_deg(cat.yaw), worst, rad_to_deg(wags)])
	expect(cat.global_position.x > -2.15 and absf(angle_difference(cat.yaw, -PI * 0.5)) < 0.3 and worst < 0.035 and wags < 0.35, "the key alone leads it round the corner too, with the cheek always at the edge")
	expect(cat.camera == null or near_eye > 0.7, "and the eye goes round with it, the sofa never comes between (%.2f m)" % near_eye)
	release("groom")
	await ticks(0.3)
	# away from it
	await put(SOFA, 0.0)
	hold("groom")
	await ticks(0.6)
	hold("left")
	await ticks(0.7)
	expect(cat.acts.verb == &"" and int(did.get(&"groom", 0)) == 0 and cat.global_position.x < SOFA.x - 0.05, "the stick away from it ends it (%s, %s, %s)" % [cat.acts.verb, did, cat.global_position.snappedf(0.01)])
	release("left")
	release("groom")
	await ticks(0.2)
	# nothing there, a wall, and a cat that has to look innocent
	await put(Vector3(-3.4, 0.0, 1.9), 0.0)
	expect(cheek_id() == &"", "in the middle of the room there is nothing (%s)" % cheek_id())
	hold("groom")
	await ticks(0.1)
	expect(cat.acts.rest == &"groom", "so the cat washes as soon as the key goes down")
	release("groom")
	await put(Vector3(0.30, 0.0, 1.9), PI)
	expect(cheek_id() == &"", "nobody owns a wall (%s)" % cheek_id())
	await put(SOFA, 0.0)
	if Tricks.me:
		Tricks.me.innocent._arm(20)
		hold("groom")
		await ticks(0.1)
		expect(cat.acts.rest == &"groom", "after a crime the key washes at once, also beside a sofa")
		release("groom")
	# the leg of a table
	await put(Vector3(-0.62, 0.0, 0.70), PI * 0.5)
	var from := cat.yaw
	hold("groom")
	await ticks(3.0)
	print("  the leg of the coffee table: %.2f m, turned %.0f degrees" % [deed.cheek.gone, rad_to_deg(absf(angle_difference(from, cat.yaw)))])
	expect(deed.owns(&"coffee_table") and cat.global_position.z < 0.88 and cat.global_position.x < -1.1, "the coffee table, along its low shelf and not through it (%s, %s)" % [str(deed.mine.keys()), cat.global_position.snappedf(0.01)])
	release("groom")
	await ticks(0.3)
	# a thing on a table, and it stays there
	var mug: Prop = null
	for p in Props.all: if is_instance_valid(p) and p.kind in [&"mug", &"vase", &"candle", &"plant_pot"] and p.global_position.y > 0.3 and p.global_position.y < 1.1 and absf(p.global_position.x) < 6.0 and absf(p.global_position.z) < 4.5 and not p.freeze and _stands_free(p): mug = p
	if expect(mug != null, "there is a mug or a vase somewhere"):
		var at := mug.global_position
		await put(_beside, _beside_yaw)
		print("  %s at %s, cat at %s, finds %s" % [mug.kind, at.snappedf(0.01), cat.global_position.snappedf(0.01), cheek_id()])
		await rub_for(1.3)
		expect(deed.mine.keys().any(func(id: StringName) -> bool: return String(id).begins_with("thing:")), "a %s can be owned, too (%s)" % [mug.kind, str(deed.mine.keys())])
		await ticks(0.8)
		expect(is_instance_valid(mug) and mug.global_position.distance_to(at) < 0.12, "and it stays where it is, %.3f m" % mug.global_position.distance_to(at))
	# the human
	if robin:
		robin.teleport(Vector3(-3.6, 0.0, 1.6), 0.0)
		await put(Vector3(-3.32, 0.0, 1.75), 0.0)
		await rub_for(1.4)
		expect(deed.owns(Belongings.ROBIN), "and a human (%s)" % str(deed.mine.keys()))
	# a lift in the middle of it
	await put(SOFA, 0.0)
	hold("groom")
	await ticks(0.6)
	Bus.spells_end.emit(&"carried")
	await ticks(0.1)
	expect(cat.acts.verb == &"" and not cat.driver.is_valid() and deed.held < 0.0, "somebody takes the cat: everything is given back")
	release("groom")
	await ticks(2.2)
	expect(CatSounds.content < 0.0 and deed._purr == 0, "the purr has ended (%.2f)" % CatSounds.content)


func cheek_id() -> StringName: return deed.cheek.feel().get("id", &"")


var _beside := Vector3.ZERO
var _beside_yaw := 0.0

## Is there room for a cat beside this thing, on what it stands on?
func _stands_free(p: Prop) -> bool:
	var c := p.center()
	for i in 12:
		var way := Vector3(sin(TAU * i / 12.0), 0.0, cos(TAU * i / 12.0))
		var at := c + way * (p.look.box.size.x * 0.5 + 0.16)
		var ok := true
		var y := 0.0
		for k: float in [-0.16, 0.0, 0.16]:
			var q := at + way.cross(Vector3.UP) * k
			var h := World.ray(q + Vector3.UP * 0.25, q + Vector3.DOWN * 0.3)
			if h.is_empty() or h.position.y > p.global_position.y + 0.03 or h.position.y < p.global_position.y - 0.03: ok = false
			else: y = h.position.y
		if not ok or not Props.near(Vector3(at.x, y + 0.1, at.z), 0.24).filter(func(o: Prop) -> bool: return o != p).is_empty(): continue
		_beside = Vector3(at.x, y, at.z)
		var along := way.cross(Vector3.UP)
		_beside_yaw = atan2(-along.x, -along.z)
		return true
	return false


## Every piece of the register can be reached by a cheek, from the floor or from the board on which it stands.
func _part_places() -> void:
	hush()
	var strangers := {}
	var missing := []
	for id: StringName in Belongings.ROWS:
		var a: Vector3 = Belongings.ROWS[id][1]
		var b: Vector3 = Belongings.ROWS[id][2]
		var floor_y := maxf(a.y, 0.0)
		var found := false
		for off: float in [0.13, 0.20]:
			var list := []
			for u in range(0, 21):
				var x := lerpf(a.x, b.x, u / 20.0)
				var z := lerpf(a.z, b.z, u / 20.0)
				list.append_array([Vector3(x, 0, a.z - off), Vector3(x, 0, b.z + off), Vector3(a.x - off, 0, z), Vector3(b.x + off, 0, z)])
				if off > 0.15: for w in range(0, 11): list.append(Vector3(x, 0, lerpf(a.z, b.z, w / 10.0)))         # below a table, beside its foot
			for q: Vector3 in list:
				if found: break
				var h := World.ray(Vector3(q.x, floor_y + 0.30, q.z), Vector3(q.x, floor_y - 0.45, q.z), World.SOLID)
				if h.is_empty() or h.normal.y < 0.9: continue
				cat.global_position = h.position
				var f := deed.cheek.feel()
				if f.get("id", &"") == id: found = true
				elif f.is_empty():
					for i in 16:
						var way := Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0))
						var r := World.ray(cat.global_position + Vector3.UP * 0.12, cat.global_position + Vector3.UP * 0.12 + way * 0.3, World.L_FURNITURE)
						if not r.is_empty(): strangers["%s %s" % [World.house.get_path_to(r.collider) if World.house.is_ancestor_of(r.collider) else r.collider.name, (r.position as Vector3).snappedf(0.1)]] = true
		if not found: missing.append(id)
	expect(missing.is_empty(), "a cheek reaches every piece of the register %s" % str(missing))
	print("  furniture without an owner: ", strangers.keys().slice(0, 40))
	var wrong := Belongings._of.keys().filter(func(s: StringName) -> bool: return not Plan.stations.has(s))
	expect(wrong.is_empty(), "all of its places exist %s" % str(wrong))
	expect(Belongings.of_station(&"desk").has(Belongings.CHAIR) and Belongings.of_station(&"bed") == [&"bed"], "chair and bed have their places")
	cat.teleport(Vector3(-3.4, 0.0, 1.9), 0.0)


func _part_save() -> void:
	hush()
	deed.clear()
	var p: Prop = null
	for q in Props.all: if is_instance_valid(q) and q.kind == &"mug": p = q
	var path := PackedVector3Array([Vector3(-2.28, 0.2, 2.7), Vector3(-2.28, 0.2, 2.6), Vector3(-2.28, 0.2, 2.5)])
	deed.take(&"sofa", path)
	deed.take(Belongings.CHAIR, PackedVector3Array([SwivelChair.now.global_position + Vector3(0.25, 0.2, 0.0), SwivelChair.now.global_position + Vector3(0.25, 0.2, 0.1)]))
	deed.take(Belongings.ROBIN)
	if p: deed.take(Belongings.find(p, p.global_position))
	var had := deed.mine.keys()
	var text := JSON.stringify(deed.pack())
	deed.unpack({})
	expect(deed.mine.is_empty(), "a new life owns nothing")
	deed.unpack(JSON.parse_string(text))
	expect(deed.mine.keys() == had and had.size() == (4 if p else 3), "saved and loaded: %s" % str(deed.mine.keys()))
	expect((deed.mine[&"sofa"] as PackedVector3Array).size() == 3 and (deed.mine[&"sofa"][1] as Vector3).distance_to(path[1]) < 0.002, "with the line of the cheek")
	deed.unpack({"mine": [{"id": "nonsense"}, 7, {"id": "sofa", "path": [[1, 2]]}, {"id": "thing:mug@9,9,9"}]})
	expect(deed.mine.keys() == [&"sofa"], "nonsense in a file is left out %s" % str(deed.mine.keys()))
	Bus.morning.emit(3)
	expect(deed.mine.is_empty(), "the next morning nothing belongs to anybody")


# =====================================================================  the law

func take_all() -> void:
	if World.args.has("free"): return            # the same day without the law, to compare
	for id: StringName in Belongings.ROWS: deed.mine[id] = PackedVector3Array()
	deed.mine[Belongings.CHAIR] = PackedVector3Array()
	deed.mine[Belongings.ROBIN] = PackedVector3Array()


## Without pictures, and three ticks in every one of them. A tick still counts as 1/60 s.
func blind() -> void:
	get_viewport().disable_3d = true
	Engine.physics_ticks_per_second = 180
	Engine.time_scale = 3.0


## How Robin has to be at a place of the cat: posture, and where the hips are at least from the seat.
const OTHERWISE := {&"desk": &"floor", &"sofa": &"floor", &"armchair": &"floor", &"table": &"stand", &"window": &"stand", &"piano": &"stand", &"bed": &"lie"}

## A piece of the day (--from=9 --to=13, over midnight: --to=31), and every place in the house belongs to the cat. Every row is reached, and Robin stands still nowhere.
func _part_day() -> void:
	blind()
	hush()
	mind.has_day = true
	HouseLaw.now.always = true
	var from := float(World.arg("from", "6.6"))
	var to := float(World.arg("to", "11.6"))
	cat.teleport(Vector3(-1.05, 0.0, -4.5), 0.0)          # out of their way, or they stop to pet it
	World.clock.set_time(from)
	take_all()
	mind.row = -1
	mind._go_on()
	await until(func() -> bool: return mind.reached.get(mind.row, false), 40.0)
	World.clock.running = true
	var day := World.clock.day
	var late := {}
	var wrong := []
	var ways := {}
	var stuck := 0.0
	var was := robin.global_position
	var stands := []
	var called := {}                             # row -> seconds in which something else kept Robin from it
	var n := 0
	while World.clock.hour + 24.0 * (World.clock.day - day) < to:
		await get_tree().physics_frame
		n += 1
		if mind.scene and mind.scene.level > HumanMind.DAY: for i in [mind.row, MindDay.wanted(World.clock.hour)]: called[i] = called.get(i, 0.0) + T
		var now := World.clock.hour + 24.0 * (World.clock.day - day)
		if deed.mine.is_empty() and World.clock.hour > 6.55 and World.clock.hour < 7.0:
			print("  %5s  the morning has taken everything back, and the cat signs again" % World.clock.text())
			take_all()
		if mind.row >= 0 and mind.reached.get(mind.row, false) and not late.has(mind.row):
			var row: Array = MindDay.ROWS[mind.row]
			late[mind.row] = MindDay.ahead(row[0], World.clock.hour)
			if late[mind.row] > 12.0: late[mind.row] = 0.0
			print("  %5s  %-10s %-10s late %2.0f min, at %s, %s" % [World.clock.text(), row[1], row[2], late[mind.row] * 60.0, robin.global_position.snappedf(0.1), robin.motion.posture])
			if OTHERWISE.has(row[1]):
				ways[row[1]] = robin.motion.posture
				if robin.motion.posture != OTHERWISE[row[1]]: wrong.append("%s %s: %s" % [row[1], row[2], robin.motion.posture])
		if World.args.has("trace") and n % 180 == 0: print("      %s %s at %s, order %s, posture %s" % [World.clock.text(), mind.scene.id if mind.scene else &"-", robin.global_position.snappedf(0.1), robin.order, robin.motion.posture])
		if robin.trip and robin.global_position.distance_to(was) < 0.02: stuck += T
		else:
			was = robin.global_position
			stuck = 0.0
		if stuck > 9.0:
			stands.append("%s in %s at %.2f" % [was.snappedf(0.01), mind.scene.id if mind.scene else &"-", now])
			stuck = 0.0
	World.clock.running = false
	var missed := []
	var left_out := []                           # a paper bag that falls down takes half an hour, and then there is no breakfast. That is an ordinary day in this house
	for i in MindDay.ROWS.size():
		var h: float = MindDay.ROWS[i][0]
		if not (h >= from and h < to - 0.5 or h + 24.0 < to - 0.5) or late.has(i): continue
		var why: float = called.get(i, 0.0) + called.get(i - 1, 0.0)
		(left_out if why > 5.0 else missed).append("%s %s" % [MindDay.ROWS[i][1], MindDay.ROWS[i][2]])
	print("  left out, because something else happened: ", left_out)
	expect(missed.is_empty(), "every other place of the day was reached %s" % str(missed))
	if not World.args.has("free"): expect(wrong.is_empty() and not ways.is_empty(), "nobody sits on what belongs to the cat: %s %s" % [str(ways), str(wrong)])
	expect(stands.is_empty(), "Robin stands still nowhere %s" % str(stands))
	var slow := late.keys().filter(func(i: int) -> bool: return MindDay.ROWS[i][0] > from + 0.3 and late[i] > 0.35 and called.get(i, 0.0) + called.get(i - 1, 0.0) < 5.0).map(func(i: int) -> String: return "%s %.0f min" % [MindDay.ROWS[i][2], late[i] * 60.0])
	expect(slow.size() <= 1, "not more than one place later than twenty minutes, all this politeness takes time %s" % str(slow))
	HouseLaw.now.always = false


## One order of Robin's day, from now on. The clock stands, so it goes on until the next one.
func do_row(what: StringName) -> void:
	mind._cancel()
	mind._wants.clear()
	mind.row = MindDay.ROWS.find_custom(func(r: Array) -> bool: return r[2] == what)
	World.clock.set_time(MindDay.ROWS[mind.row][0] + 0.02)
	mind._hour = World.clock.hour                # or a clock that goes back begins the day again
	mind._hold = 0.0
	mind._again = false                          # for the first time today
	robin.dress(World.clock.hour)
	mind._start(what, HumanMind.DAY, null)


## Robin knows the law, and forgets it when nobody looks.
func _part_law() -> void:
	blind()
	hush(Vector3(5.4, 0.0, -2.2))
	var law := HouseLaw.now
	# the cat is beside them: the floor
	await put(Vector3(4.2, 0.0, -2.4), -1.2)
	deed.take(Belongings.CHAIR)
	mind.has_day = true                          # they greet the cat, and go on
	do_row(&"work")
	expect(await until(func() -> bool: return FloorSeat.is_down(robin), 45.0), "the chair belongs to the cat, so Robin works on the floor (%s at %s)" % [robin.motion.posture, robin.global_position.snappedf(0.1)])
	await ticks(16.0)                            # who fell gets up again after twelve seconds, who works does not
	expect(await until(func() -> bool: return robin.motion.plays.title == &"type", 8.0) and robin.motion.posture == &"floor" and law.things.state == LawThings.LAP, "and types there, with the laptop on the knees (%s, %d, %s)" % [robin.motion.posture, law.things.state, robin.motion.plays.title])
	var lap := FloorSeat.lap(robin)
	expect(lap.y > 0.16 and lap.y < 0.36, "the lap is %.2f m above the floor" % lap.y)
	mind.has_day = false
	mind._cancel()
	robin.go_to(Vector3(5.0, 0.0, -1.2))
	expect(await until(func() -> bool: return robin.motion.posture == &"stand" and not robin.busy(), 15.0), "and gets up again when there is something to do (%s)" % robin.motion.posture)
	expect(law.things.state == LawThings.FLOOR and robin.global_position.distance_to(Vector3(5.0, 0.0, -1.2)) < 0.3, "the laptop stays on the floor (%d, Robin at %s)" % [law.things.state, robin.global_position.snappedf(0.1)])
	# nobody there: the chair, in secret. Then the cat comes in
	await put(Vector3(-4.8, 0.0, 3.4), 0.0)
	mind.has_day = false
	do_row(&"work")
	expect(await until(func() -> bool: return robin.motion.posture == &"sit" and not robin.busy(), 45.0), "the cat is away: Robin sits down on its chair (%s)" % robin.motion.posture)
	await ticks(1.0)
	await put(Vector3(4.3, 0.0, -4.2), -PI * 0.5)
	expect(await until(func() -> bool: return int(mind.played.get(&"deed_up", 0)) == 1, 8.0), "the cat comes in and has seen it")
	mind.has_day = true
	expect(await until(func() -> bool: return int(tricks.get(&"evict", 0)) == 1, 6.0) and robin.motion.posture == &"stand", "up, as if it were hot (%s, %s)" % [robin.motion.posture, tricks])
	expect(await until(func() -> bool: return FloorSeat.is_down(robin), 45.0), "and works on the floor then (%s)" % robin.motion.posture)
	# a dinner on two feet
	deed.take(&"table")
	await put(Vector3(-4.99, 0.47, -2.72), 0.0)
	do_row(&"eat")
	expect(await until(func() -> bool:
		nothing_else()
		return law.things.plate != null and robin.motion.hand_at(0).distance_to(law.things.before("l").global_position) < 0.10, 60.0), "the table belongs to the cat: Robin stands there with a plate in the hand (%s)" % robin.global_position.snappedf(0.01))
	var food := law.things._food
	expect(await until(func() -> bool:
		nothing_else()
		return law.things._food <= food - 2, 16.0) and robin.motion.posture == &"stand", "and eats, standing")
	mind._cancel()
	await ticks(0.2)
	expect(law.things.plate == null, "when something else happens the plate is gone")
	mind._last.clear()
	# signed below them
	deed.clear()
	do_row(&"read")
	await put(Vector3(-4.0, 0.0, 1.6), 0.8)
	expect(await until(func() -> bool: return robin.motion.posture == &"sit" and not robin.busy() and law._at == &"armchair", 90.0), "in an armchair that belongs to nobody Robin sits as always, beside the cat")
	var before := int(mind.played.get(&"deed_up", 0))
	deed.take(&"armchair", PackedVector3Array([Vector3(-4.3, 0.2, 2.0)]))
	expect(await until(func() -> bool: return int(mind.played.get(&"deed_up", 0)) > before and robin.motion.posture == &"stand", 10.0), "the armchair is signed while Robin sits in it: they get up (%s)" % robin.motion.posture)
	# a scene of another module that needs the desk for a moment: no floor for that
	deed.take(Belongings.CHAIR)
	law.always = true
	mind.has_day = false
	mind._cancel()
	World.scenes[&"t_letter"] = func(s: MindScene) -> void:
		await s.use(&"desk")
		await s.wait(4.0)
	mind.want(&"t_letter", HumanMind.STERN, cat, 60.0)
	expect(await until(func() -> bool: return mind.scene and mind.scene.id == &"t_letter" and mind.scene.other == &"stand" and robin.global_position.distance_to(HouseLaw.QUICK[&"desk"].to) < 0.6 and not robin.busy(), 90.0), "a letter is read standing beside the chair (%s)" % robin.global_position.snappedf(0.1))
	World.scenes.erase(&"t_letter")
	mind._cancel()
	law.always = false


# =====================================================================  staff

func _part_staff() -> void:
	blind()
	hush(Vector3(-3.4, 0.0, 1.4))
	var staff := HouseStaff.now
	var said: Array[String] = []
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	var heard := func(word: String) -> bool: return said.any(func(w: String) -> bool: return w.contains(word))
	await put(Vector3(-2.2, 0.0, 0.4), 1.2)
	for id: StringName in Belongings.BIG.slice(0, 4): deed.take(id)
	await ticks(0.3)
	expect(staff.left == 0.0 and deed.big() == 4, "four of five: Robin is still Robin")
	deed.take(Belongings.BIG[4])
	await ticks(0.2)
	expect(staff.left > 239.0 and int(tricks.get(&"staff", 0)) == 1, "the fifth: the house is signed over (%.0f s, %s)" % [staff.left, tricks])
	expect(await until(func() -> bool: return staff.bows > 0 and mind.scene == null, 40.0) and heard.call("STAFF"), "Robin says it, and bows (%s)" % str(said))
	# feet
	await put(Vector3(-2.4, 0.0, -0.4), 1.2)
	robin.go_to(Vector3(-4.2, 0.0, 0.2))
	await ticks(1.6)
	expect(robin.motion.feet.style == &"tiptoe" and robin.speed < 0.66 and robin.speed > 0.3, "on tiptoe beside the cat, %.2f m/s (%s)" % [robin.speed, robin.motion.feet.style])
	await put(Vector3(4.6, 0.0, 1.6), 0.0)
	robin.go_to(Vector3(-0.6, 0.0, 1.0))
	expect(await until(func() -> bool: return robin.motion.feet.style == &"walk" and robin.speed > 0.8, 6.0), "and walks as always where it does not hear them (%.2f m/s, %s)" % [robin.speed, robin.motion.feet.style])
	await until(func() -> bool: return not robin.busy(), 12.0)
	# glass
	await put(Vector3(-1.0, 0.0, -0.3), 0.6)
	mind.has_day = true
	World.clock.set_time(15.2)
	said.clear()
	var patience := mind.patience
	for i in 2:
		var g := Props.make(&"glass", Transform3D(Basis(), Vector3(-1.5 + i * 0.4, 0.6, 0.4)), {}, false)
		g.touch(&"cat")
		(World.props as Props).smash(g, g.global_position)
	expect(await until(func() -> bool: return staff.thanked == 2, 25.0), "two glasses, two thanks (%d, %s)" % [staff.thanked, str(said)])
	await ticks(3.0)
	expect(heard.call("THANK YOU. THANK YOU.") and mind.patience >= minf(patience, 0.85) and not mind.told.has(&"scold"), "and nobody is cross (%.2f, %s)" % [mind.patience, mind.told])
	# a treat
	await until(func() -> bool: return mind.scene == null or mind.scene.level == HumanMind.DAY, 90.0)
	await put(Vector3(-3.6, 0.0, -2.6), 0.6)
	staff.left = HouseStaff.TREATS[0] - 0.1
	expect(await until(func() -> bool: return staff.served == 1, 90.0), "a treat is served (%s)" % str(said.slice(-3)))
	var plates := get_tree().get_nodes_in_group(&"staff_saucer")
	expect(plates.size() == 1 and (plates[0] as Node3D).global_position.distance_to(cat.global_position) < 1.0, "on a saucer, before the cat (%s)" % (str((plates[0] as Node3D).global_position.snappedf(0.01)) if plates else "none"))
	# a slow push: Robin would help
	said.clear()
	mind._cancel()
	mind.want(&"stare", HumanMind.STARE, plates[0] if plates else null, 1.0)
	await ticks(1.0)
	expect(heard.call("EDGE") or heard.call("LEFT") or heard.call("PUSH") or heard.call("push"), "they do not stare, they would help (%s)" % str(said))
	deed.take(&"sofa")
	expect(int(tricks.get(&"staff", 0)) == 0 and staff.left < 239.0, "it begins once only")


## Four minutes are over, or something greater comes: everything is given back.
func _part_end() -> void:
	blind()
	hush(Vector3(-3.4, 0.0, 1.4))
	var staff := HouseStaff.now
	var said: Array[String] = []
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	await put(Vector3(-2.2, 0.0, 0.4), 1.2)
	for id: StringName in Belongings.BIG: deed.take(id)
	await until(func() -> bool: return staff.bows > 0 and mind.scene == null, 40.0)
	expect(World.scenes.has(&"scold") and mind.company.is_valid(), "while they are staff nobody scolds")
	Bus.spells_end.emit(&"pause")
	expect(staff.left > 0.0, "a pause does not end it")
	robin.go_to(Vector3(-4.6, 0.0, 0.4))
	await ticks(1.0)
	await put(Vector3(-1.0, 0.0, -1.6), 0.4)
	staff.left = 3.0
	said.clear()
	expect(await until(func() -> bool: return staff.left == 0.0, 30.0) and int(mind.played.get(&"staff_end", 0)) == 1, "then the telephone rings")
	expect(robin.global_position.distance_to(cat.global_position) < 2.2 and robin.motion.crouch.x > 0.5, "in the middle of the last bow, right before the cat (%.1f m, %.0f degrees)" % [robin.global_position.distance_to(cat.global_position), rad_to_deg(robin.motion.crouch.x)])
	expect(free_again(staff), "and everything is given back at that moment")
	expect(await until(func() -> bool: return said.any(func(w: String) -> bool: return w.contains("BOWING")) and mind.scene == null, 30.0), "Robin is Robin again (%s)" % str(said))
	expect(robin.motion.posture == &"stand" and robin.motion.low.at == Vector3.ZERO, "and stands upright")
	for why: StringName in [&"bath_day", &"title"]:
		deed.clear()
		for id: StringName in Belongings.BIG: deed.take(id)
		await ticks(1.0)
		var on := staff.left > 0.0
		Bus.spells_end.emit(why)
		expect(on and free_again(staff) and int(mind.played.get(&"staff_end", 0)) == 1, "%s ends it at once, and nobody calls" % why)
		await until(func() -> bool: return mind.scene == null, 40.0)
	# the last bow is broken off: it ends all the same
	deed.clear()
	for id: StringName in Belongings.BIG: deed.take(id)
	await ticks(0.5)
	staff.left = 1.0
	await until(func() -> bool: return mind.scene != null and mind.scene.id == &"staff_end", 6.0)
	mind._cancel()
	expect(await until(func() -> bool: return free_again(staff), 12.0), "a last bow that is broken off holds nobody for ever")
	# the next morning everything belongs to nobody
	Bus.morning.emit(World.clock.day + 1)
	expect(deed.mine.is_empty() and deed.big() == 0, "the morning takes everything back")
	deed.take(&"sofa")
	var life: Dictionary = deed.pack()
	for id: StringName in Belongings.BIG: deed.take(id)
	await ticks(0.3)
	deed.unpack(life)
	expect(staff.left == 0.0 and free_again(staff) and deed.mine.size() == 1, "in another life nobody is staff")


func free_again(staff: HouseStaff) -> bool:
	for id: StringName in HouseStaff.INSTEAD: if World.scenes.has(id): return false
	return staff.left == 0.0 and robin.pace == 1.0 and robin.motion.feet.style == robin.style and not mind.company.is_valid()


## What it costs in one tick, with everything taken and Robin at work. The HP is about three times faster than this computer.
func _part_cost() -> void:
	hush(Vector3(-3.4, 0.0, 1.4))
	var staff := HouseStaff.now
	await put(Vector3(-2.46, 0.0, 2.75), 0.0)
	hold("groom")
	await ticks(0.4)
	var sum := 0
	var worst := 0
	for i in 60:
		await get_tree().physics_frame
		sum += deed.cost_usec
		worst = maxi(worst, deed.cost_usec)
	release("groom")
	print("  the cheek: %.0f us on average, %d at most" % [sum / 60.0, worst])
	expect(sum / 60.0 < 400.0, "rubbing costs less than 0.4 ms")
	take_all()
	staff.begin()
	await ticks(1.0)
	sum = 0
	for i in 120:
		await get_tree().physics_frame
		sum += staff.cost_usec
	print("  the staff: %.0f us on average" % (sum / 120.0))
	expect(sum / 120.0 < 150.0, "staff costs less than 0.15 ms")
	staff.off()


# =====================================================================  review

func _part_review() -> void:
	hush(Vector3(-3.4, 0.0, 1.4))
	deed.let_go()
	deed.clear()
	var law := HouseLaw.now
	var staff := HouseStaff.now
	staff.off()
	law.new_day()
	# 19: stroking the cat on crossed legs keeps those legs down.
	await put(Vector3(-3.0, 0.0, 0.4), 0.0)
	FloorSeat.sit(robin, robin.global_transform)
	await until(func() -> bool: return FloorSeat.is_down(robin), 8.0)
	cat.teleport(FloorSeat.lap(robin) + Vector3(0.12, 0.08, 0.02))
	cat.floor_body = robin.sleeper
	robin.stroke_cat()
	var stroke_first: Callable = robin._jobs[0][0]
	stroke_first.call()
	expect(robin.motion.posture == &"floor" and robin._with in ["l", "r"], "19: a stroke keeps the cat's floor lap")
	cat.floor_body = null
	hush()
	# 20: fleeing the vacuum must reach the real seat, without a later eviction.
	deed.take(&"sofa")
	law._sits = &"sofa"
	var fleeing := MindScene.new(mind, &"robot_rage", HumanMind.REACT, cat)
	var answer: Variant = await law.ask(fleeing, &"sofa", &"hurry")
	expect(answer == null and law._sits == &"", "20: the vacuum escape keeps its raised seat")
	fleeing.over = true
	deed.clear()
	# 21: the target was found before the cat ran out of reach.
	await put(Vector3(-2.46, 0.0, 2.75), 0.0)
	hold("groom")
	await ticks(0.12)
	cat.teleport(Vector3(-3.4, 0.0, 1.4))
	await ticks(0.84)
	var air_unsigned := not deed.owns(&"sofa") and deed._on == 0.0
	release("groom")
	deed.let_go()
	await put(Vector3(-2.46, 0.0, 2.75), 0.0)
	hold("groom")
	await ticks(0.6)
	var touched := deed._on >= Deed.TOUCH
	deed.cheek.spot.origin = Vector3(-3.4, 0.0, 1.4)
	await ticks(0.3)
	expect(air_unsigned and touched and not deed.owns(&"sofa"), "21: losing contact cannot sign, even after enough earlier contact")
	release("groom")
	deed.let_go()
	# 22: a cat on the bed receives a saucer outside its blanket.
	hush(Vector3(4.95, 0.0, 1.8))
	await put(Vector3(4.95, 0.75, 0.35), 0.0)
	var served_before := staff.served
	mind.want(&"staff_treat", HumanMind.REACT, cat, 60.0)
	var served_now := await until(func() -> bool: return staff.served > served_before, 90.0)
	var plates := get_tree().get_nodes_in_group(&"staff_saucer")
	var saucer := plates.back() as Node3D if not plates.is_empty() else null
	var at := saucer.global_position if is_instance_valid(saucer) else Vector3.ZERO
	expect(served_now and is_instance_valid(saucer) and (at.x < 3.64 or at.x > 5.64 or at.z < -1.02 or at.z > 1.34), "22: the saucer stays outside the bed (%s)" % at)
	mind._cancel()
	await ticks(0.2)
	if is_instance_valid(saucer): Secrets.away(saucer)
	# 23: a moving support leaves the rubbing place without leaving a cat in the air.
	hush()
	var support := Kit.solid(World.stage, Vector3(0.5, 0.088, 0.5), Vector3(-2.46, 0.044, 2.75), &"plastic", null, World.L_PROPS)
	await put(Vector3(-2.46, 0.088, 2.75), 0.0)
	hold("groom")
	await ticks(0.35)
	var rubbing := deed.cheek.on
	support.position.z += 1.0
	await ticks(0.3)
	expect(rubbing and not deed.cheek.on and not cat.driver.is_valid() and cat.global_position.y < 0.06, "23: losing the moving support ends the rub and lets the cat fall")
	release("groom")
	support.queue_free()
	# 24: the lap goes to the cat, and the laptop on the floor has a real base and lid.
	deed.let_go()
	hush(Vector3(-3.4, 0.0, 1.4))
	await put(Vector3(-3.0, 0.0, 0.4), 0.0)
	var things := law.things
	things.laptop(LawThings.LAP)
	cat.floor_body = robin.sleeper
	things._process(0.5)
	cat.floor_body = null
	await ticks(0.6)
	var base := things._laptop.global_transform * Vector3(0.12, 0.0, 0.08)
	var lid := things._lid.global_transform * Vector3(0.10, 0.12, 0.0)
	var base_hit := World.ray(base + Vector3.UP * 0.08, base - Vector3.UP * 0.02, World.L_PROPS)
	var normal := things._lid.global_basis.z
	var lid_hit := World.ray(lid + normal * 0.04, lid - normal * 0.04, World.L_PROPS)
	expect(things.state == LawThings.FLOOR and not base_hit.is_empty() and not lid_hit.is_empty() and not things.is_processing(), "24: the cat gets the lap and the idle floor laptop has two solid parts")
	things.tidy()
	# 25: an opening offered by staff never advances the teasing ladder.
	var service := DoorService.now
	var door := (World.house as House).doors[&"hall_office"] as Door
	var angle_before := door.angle
	door.angle = 0.0
	door.speed = 0.0
	door._goal = -1.0
	door._apply()
	hush(door.place(door.wide * 0.5, 1.6))
	await put(door.place(door.wide * 0.5, -0.7), 0.0)
	var stage_before := service.stage
	var looked_before := service.looked
	var tricks_before := int(tricks.get(&"butler", 0))
	staff.left = 90.0
	staff._at_door = 1.0
	mind._last.erase(&"staff_door")
	staff._look_for_doors()
	var opened := await until(func() -> bool: return door.angle > 1.3, 50.0)
	await ticks(8.0)
	expect(opened and service.stage == stage_before and service.looked == looked_before and int(tricks.get(&"butler", 0)) == tricks_before, "25: staff open the door without an imagined request or trick")
	mind._cancel()
	staff.off()
	door.open_to(rad_to_deg(angle_before))
	# 26: even a deed without a saved cheek path remembers its toy.
	var toys := World.stage.find_children("*", "ToyBody", true, false)
	var cached_mark := false
	if not toys.is_empty():
		var toy := toys[0] as ToyBody
		var title_before := toy.title
		var id := StringName("toy:" + toy.title)
		deed.take(id)
		var middle := deed.marks._place_of(id)
		toy.title = "review cache"
		var cached := deed.marks._place_of(id)
		toy.title = title_before
		cached_mark = middle != Vector3.INF and cached.is_equal_approx(middle)
		deed.marks.forget(id)
	expect(cached_mark, "26: an empty cheek path reuses its anchor without another title search")
	# 27: a first silent tick and a pause both release the deep purr.
	deed._loud = 0.0
	deed._sound(true)
	var silent_loop := deed._purr != 0
	deed.let_go()
	var silent_stopped := deed._purr == 0
	deed._sound(true)
	deed._loud = 0.5
	World.set_state(&"paused")
	Bus.spells_end.emit(&"paused")
	expect(silent_loop and silent_stopped and deed._purr == 0 and deed._loud == 0.0 and CatSounds.content < 0.0, "27: neither a silent release nor a pause leaves a purr loop")
	World.set_state(&"playing")
	# 32: tea stays in view after the guest, then leaves Robin's hand safely when unseen.
	hush()
	var tea := Props.make(&"mug", Kit.put(-3.3, 0.0, 1.0), {}, true)
	var guest := Guest.new(Visits.now)
	guest.mug = tea
	var camera_before := World.cam
	look(tea.global_position + Vector3(0.0, 0.4, 1.0), tea.global_position)
	World.cam = eye
	guest.clean()
	await ticks(0.6)
	var stayed := is_instance_valid(tea) and not tea.is_queued_for_deletion()
	if stayed: robin.hands.grab(1, tea)
	look(Vector3(-3.3, 0.6, 1.0), Vector3(-3.3, 0.6, 4.0))
	await ticks(0.6)
	expect(stayed and not is_instance_valid(tea) and robin.held("r") == null, "32: visible tea stays, and unseen tea is released from the hand before removal")
	World.cam = camera_before
	game_view()
	# 35: staff do not reuse a cached yes from before their service began.
	var mug := Props.make(&"mug", Kit.put(-3.3, 0.5, 1.0), {}, true)
	var hands := TwoHands.me
	hands._asked = mug
	hands._asked_at = Props.now()
	hands._answer = true
	staff.left = 1.0
	expect(not hands.takes(mug), "35: staff let the cat push, even with a cached catch")
	staff.off()
	Secrets.away(mug)
	deed.clear()


# =====================================================================  films

## So many pictures of what happens now. from: where the eye is, in the space of the cat at the beginning (x right, y up, z behind).
func shoot(file: String, seconds: float, from: Vector3, count := 12, aim := Vector3(0, 0.16, 0), fov := 42.0, wide := 480) -> void:
	var shots: Array[Image] = []
	var x := cat.global_transform
	var at := x * from
	for i in count:
		look(at + (cat.global_position - x.origin) * 0.6, cat.global_position + aim, fov)
		await World.drawn()
		shots.append(await picture(wide))
		await ticks(seconds / count)
	paste(file, shots, 4)


func _film_sofa() -> void:
	hush()
	await put(Vector3(-2.46, 0.0, 2.40), 0.0)          # behind it stands the toy basket
	hold("groom")
	await shoot("rub_sofa", 3.6, Vector3(-0.75, 0.30, -0.65))
	release("groom")


func _film_leg() -> void:
	hush()
	await put(Vector3(-0.62, 0.0, 0.70), PI * 0.5)
	hold("groom")
	await shoot("rub_leg", 3.0, Vector3(0.55, 0.42, -0.85))
	release("groom")


func _film_robin() -> void:
	hush(Vector3(-3.6, 0.0, 1.6))
	await put(Vector3(-3.32, 0.0, 1.80), 0.0)
	hold("groom")
	await shoot("rub_robin", 3.0, Vector3(0.85, 0.35, -0.75), 12, Vector3(0, 0.26, 0), 48.0)
	release("groom")


## For a film: Robin does not greet, pet or photograph the cat, and looks after no noise.
func nothing_else() -> void:
	mind._wants.clear()
	mind.senses.findings.clear()
	if Photograph.me: Photograph.me.day = World.clock.day
	for what: StringName in [&"answer", &"call_cat", &"check", &"cute", &"extra", &"glance", &"greet", &"look_up", &"pet", &"play", &"pose", &"quiet", &"stir"]: mind._last[what] = INF


## row of the day -> where the eye is, what it looks at, where the cat is
const SEATS := {
	&"work": [Vector3(4.35, 0.45, -2.35), Vector3(5.75, 0.62, -3.65), Vector3(4.6, 0.0, -2.9)], &"watch": [Vector3(-3.30, 0.45, 0.30), Vector3(-2.70, 0.55, 2.00), Vector3(-2.2, 0.0, 0.9)],
	&"read": [Vector3(-5.75, 0.60, 4.40), Vector3(-5.25, 0.50, 2.85), Vector3(-4.3, 0.0, 3.4)], &"eat": [Vector3(-4.45, 0.95, -3.35), Vector3(-5.90, 0.90, -2.25), Vector3(-4.99, 0.47, -2.72)],
	&"dream": [Vector3(-3.05, 0.50, 2.95), Vector3(-1.90, 0.80, 3.90), Vector3(-2.8, 0.0, 3.6)], &"music": [Vector3(-3.95, 0.50, 0.95), Vector3(-5.35, 0.75, -0.05), Vector3(-4.3, 0.0, 0.3)],
	&"sleep": [Vector3(5.60, 1.45, 1.75), Vector3(4.95, 0.60, 0.15), Vector3(4.35, 0.62, 0.35)]}


## Robin at the places of the cat, one sheet each. --seat=work,eat takes only these
func _film_seats() -> void:
	hush(Vector3(-3.4, 0.0, 1.4))
	take_all()
	HouseLaw.now.always = true
	for row: String in World.arg("seat", ",".join(SEATS.keys())).split(",", false):
		var eye: Array = SEATS[StringName(row)]
		await put(eye[2], 0.0)
		var station: StringName = MindDay.ROWS[MindDay.ROWS.find_custom(func(r: Array) -> bool: return r[2] == StringName(row))][1]
		var goal := HouseLaw.place_of(station) * Vector3(1, 0, 1)
		robin.teleport(robin.map.near(goal + Vector3(0.0, 0.0, 1.2), 2.0), 0.0)
		do_row(StringName(row))
		var shots: Array[Image] = []
		for i in 16:
			look(eye[0], eye[1], 58.0)
			await World.drawn()
			shots.append(await picture(480))
			for k in 17:
				nothing_else()
				await ticks(0.1)
		print("  %s: %s at %s" % [row, robin.motion.posture, robin.global_position.snappedf(0.01)])
		paste("law_" + row, shots, 4)
		mind._cancel()
	HouseLaw.now.always = false


## What Robin has in the hands, from near: the laptop on the knees, the book, the plate, the saucer.
func _film_near() -> void:
	hush(Vector3(-3.4, 0.0, 1.4))
	take_all()
	HouseLaw.now.always = true
	for row: Array in [[&"work", Vector3(4.95, 0.75, -3.00), Vector3(5.80, 0.45, -3.42), 34.0], [&"read", Vector3(-6.15, 0.80, 2.45), Vector3(-5.32, 0.55, 2.90), 46.0], [&"eat", Vector3(-5.35, 1.35, -3.05), Vector3(-6.10, 1.16, -2.15), 44.0]]:
		await put(SEATS[row[0]][2], 0.0)
		HouseLaw.now.told[StringName("nearly:" + MindDay.ROWS[MindDay.ROWS.find_custom(func(r: Array) -> bool: return r[2] == row[0])][1])] = 1
		do_row(row[0])
		var there := func() -> bool:
			nothing_else()
			return mind.scene != null and mind.scene.other != &"" and mind.reached.get(mind.row, false) and not robin.busy()
		await skip_to(there, 45.0)
		look(row[1], row[2], row[3])
		await ticks(3.4)
		await snap("near_" + row[0])
		mind._cancel()
	HouseLaw.now.always = false
	await put(Vector3(-3.4, 0.0, -2.2), 0.6)
	HouseStaff.now.begin()
	await skip_to(func() -> bool: return mind.scene == null, 40.0)
	HouseStaff.now.left = HouseStaff.TREATS[0] - 0.1
	await skip_to(func() -> bool: return HouseStaff.now._saucer != null, 40.0)
	await ticks(1.0)
	var x := robin.global_transform
	look(x * Vector3(0.75, 1.35, -0.95), x * Vector3(0.10, 1.10, -0.20), 44.0)
	await snap("near_saucer")
	await skip_to(func() -> bool: return HouseStaff.now.served > 0, 30.0)
	await ticks(0.8)
	look(cat.global_position + (cat.global_position - robin.global_position).slide(Vector3.UP).normalized().rotated(Vector3.UP, 0.8) * 0.75 + Vector3.UP * 0.42, (get_tree().get_first_node_in_group(&"staff_saucer") as Node3D).global_position + Vector3.UP * 0.05, 44.0)
	await snap("near_served")


## The four minutes: the bow, a treat, a glass, the telephone. With --ui.
func _film_staff() -> void:
	hush(Vector3(-3.4, 0.0, 1.4))
	var staff := HouseStaff.now
	await put(Vector3(-2.2, 0.0, 0.2), 1.2)
	for id: StringName in Belongings.BIG: deed.take(id)
	await film_robin("staff_1", 12.0)
	await skip_to(func() -> bool: return mind.scene == null, 20.0)
	staff.left = HouseStaff.TREATS[0] - 0.1
	await skip_to(func() -> bool: return staff._saucer != null, 40.0)
	await film_robin("staff_2", 18.0)
	await skip_to(func() -> bool: return mind.scene == null, 20.0)
	var g := Props.make(&"glass", Transform3D(Basis(), cat.global_position + Vector3(0.5, 0.5, 0.4)), {}, false)
	g.touch(&"cat")
	(World.props as Props).smash(g, g.global_position)
	await film_robin("staff_3", 8.0)
	await skip_to(func() -> bool: return mind.scene == null, 20.0)
	staff.left = 8.0
	await skip_to(func() -> bool: return mind.scene != null and mind.scene.id == &"staff_end" and robin.motion.crouch.x > 0.1, 40.0)
	await film_robin("staff_4", 13.0)


## Robin from the height of the cat, over its back.
func film_robin(file: String, seconds: float) -> void:
	var shots: Array[Image] = []
	for i in 12:
		var to := (robin.global_position - cat.global_position).slide(Vector3.UP).normalized()
		look(cat.global_position - to * 0.75 + to.cross(Vector3.UP) * 0.30 + Vector3.UP * 0.42, robin.global_position + Vector3.UP * 0.85, 62.0)
		await World.drawn()
		shots.append(await picture(480))
		await ticks(seconds / 12.0)
	paste(file, shots, 4)


## What the key "sense" shows. With --ui.
func _film_nose() -> void:
	hush()
	for at: Array in [[Vector3(-2.46, 0.0, 2.85), 0.0], [Vector3(-0.62, 0.0, 0.70), PI * 0.5]]:
		await put(at[0], at[1])
		await rub_for(1.5)
	await put(Vector3(-3.3, 0.0, 1.2), -2.3)
	game_view()
	hold("sense")
	await ticks(1.0)
	await snap("nose")
	release("sense")

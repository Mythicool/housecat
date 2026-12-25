extends CatBench
## The deed to the house: what the cat has rubbed its cheek on belongs to it, and Robin knows the law. Pictures land in shots/deed.
##   bash tools/hp.sh <<< "d1 200 --auto=t_deed --mind --only=rub"
## Parts: rub places save day staff end cost.     Films (WIN=1): --film=sofa,leg,robin,mug,nose ..., one sheet each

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
	expect(deed.owns(&"coffee_table"), "the coffee table, %s" % str(deed.mine.keys()))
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
	mind._last[&"quiet"] = INF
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
	var n := 0
	while World.clock.hour + 24.0 * (World.clock.day - day) < to:
		await get_tree().physics_frame
		n += 1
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
	for i in MindDay.ROWS.size():
		var h: float = MindDay.ROWS[i][0]
		if (h >= from and h < to - 0.5 or h + 24.0 < to - 0.5) and not late.has(i): missed.append("%s %s" % [MindDay.ROWS[i][1], MindDay.ROWS[i][2]])
	expect(missed.is_empty(), "every place of the day was reached %s" % str(missed))
	expect(wrong.is_empty() and not ways.is_empty(), "nobody sits on what belongs to the cat: %s %s" % [str(ways), str(wrong)])
	expect(stands.is_empty(), "Robin stands still nowhere %s" % str(stands))
	var slow := late.keys().filter(func(i: int) -> bool: return MindDay.ROWS[i][0] > from + 0.3 and MindDay.ROWS[i][2] != &"parcel" and late[i] > 0.25).map(func(i: int) -> String: return "%s %.0f min" % [MindDay.ROWS[i][2], late[i] * 60.0])
	expect(slow.size() <= 1, "not more than one place later than a quarter of an hour %s" % str(slow))
	HouseLaw.now.always = false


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
	await put(Vector3(-2.46, 0.0, 2.85), 0.0)
	hold("groom")
	await shoot("rub_sofa", 2.4, Vector3(-0.75, 0.30, -0.65))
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

class_name MindDay
extends RefCounted
## The day of Robin as data, and what they do at each place. One row: hour, station, what (a function below), clothes from then on (or ""), how the walk is.
## Robin stays at a row until the hour of the next one has come. A row that was broken off begins again with s.again = true. HumanMind goes through the rows.

const ROWS := [
	[6.50, &"bed_edge", &"wake", "", &"tired"],
	[6.92, &"basin", &"wash", "robe", &"tired"],
	[7.15, &"coffee", &"coffee", "", &""],
	[7.45, &"table", &"breakfast", "", &""],
	[8.00, &"bowl", &"feed", "", &""],
	[8.40, &"shower", &"shower", "", &""],
	[8.75, &"wardrobe", &"clothes", "day", &""],
	[9.00, &"desk", &"work", "", &""],
	[10.00, &"desk", &"meeting", "", &""],
	[10.75, &"printer", &"paper", "", &""],
	[11.00, &"desk", &"work", "", &""],
	[11.70, &"washer", &"laundry", "", &""],
	[12.05, &"litter", &"litter", "", &""],
	[12.30, &"counter", &"chop", "", &""],
	[12.65, &"table", &"eat", "", &""],
	[13.15, &"sink", &"dishes", "", &""],
	[13.45, &"records", &"record", "", &""],
	[13.65, &"armchair", &"read", "", &""],
	[14.00, &"front_door", &"parcel", "", &"hurry"],
	[14.55, &"window", &"dream", "", &""],
	[15.00, &"desk", &"work", "", &""],
	[16.50, &"tree", &"tree", "", &""],
	[16.75, &"fireplace", &"fire", "", &""],
	[17.10, &"piano", &"music", "", &""],
	[17.60, &"stove", &"cook", "", &""],
	[18.00, &"bowl", &"feed", "", &""],
	[18.20, &"stove", &"cook", "", &""],
	[18.70, &"table", &"eat", "", &""],
	[19.15, &"sink", &"dishes", "", &""],
	[19.45, &"tv", &"tv_on", "", &""],
	[19.75, &"sofa", &"watch", "", &""],
	[22.00, &"tv", &"tv_off", "", &"tired"],
	[22.35, &"basin", &"wash", "pyjama", &"tired"],
	[22.95, &"bed", &"sleep", "", &"tired"],
]
## What others may read in Human.activity
const NAMES := {&"wake": &"waking", &"work": &"desk", &"meeting": &"call", &"sleep": &"sleep", &"watch": &"tv", &"feed": &"feed", &"cook": &"cook", &"chop": &"cook", &"shower": &"shower"}

var mind: HumanMind


func _init(of: HumanMind) -> void: mind = of


## The row that belongs to an hour. Before the first one it is still the night of the last one.
static func due(hour: float) -> int:
	var k := ROWS.size() - 1
	for i in ROWS.size():
		if hour >= ROWS[i][0]: k = i
	return k if hour >= ROWS[0][0] else ROWS.size() - 1


static var _far := {}            ## row -> metres to the next one, through the doors


static func _way(a: Vector3, b: Vector3) -> float:
	var r := World.human as Human
	var far := 0.0
	if r and r.map: for g: Array in r.map.gates(a, b):
		var p := Vector3(g[1].x, 0.0, g[1].y)
		far += a.distance_to(p)
		a = p
	return (far + a.distance_to(b)) * 1.12


## Hours that the way from the place of a row to the next one takes. Robin sets off so much earlier, else they are a quarter of an hour late all day long. The bell of the postman rings when it rings, and nobody gets up before the alarm.
static func lead(row: int) -> float:
	var next: Array = ROWS[(row + 1) % ROWS.size()]
	if next[2] in [&"wake", &"parcel"]: return 0.0
	var from: Dictionary = Plan.stations.get(&"bed_edge" if ROWS[row][1] == &"bed" else ROWS[row][1], {})
	var to: Dictionary = Plan.stations.get(&"bed_edge" if next[1] == &"bed" else next[1], {})
	if from.is_empty() or to.is_empty() or next[1] == ROWS[row][1]: return 0.0
	if not _far.has(row): _far[row] = _way((from.at as Transform3D).origin * Vector3(1, 0, 1), (to.at as Transform3D).origin * Vector3(1, 0, 1))
	var far: float = _far[row]
	var hour: float = next[0]
	var pace: float = Human.SPEEDS[&"tired" if hour < 6.6 or hour > 22.5 else &"walk"]
	var seconds := far / pace + (4.5 if from.pose != &"stand" else 1.5)
	var fast: float = World.clock.speed if World.clock else 1.0
	return minf(seconds / 60.0 * minf(fast, 2.0), ahead(ROWS[row][0], hour) * 0.75)


## The row that Robin should be busy with, the way there counted in.
static func wanted(hour: float) -> int:
	var k := due(hour)
	var next := (k + 1) % ROWS.size()
	return next if ahead(hour, ROWS[next][0]) <= lead(k) else k


## Hours from one hour to a later one, over midnight.
static func ahead(from: float, to: float) -> float: return fposmod(to - from, 24.0)


## What has to have happened although Robin never got to it (a nap of the cat made time fly).
func skip(row: int) -> void:
	match ROWS[row][2]:
		&"feed": _fill()
		&"parcel": _parcel(Vector3(1.05, 0.0, 3.25))
		&"tv_off": if Television.now: Television.now.switch(false, &"human")
		&"tv_on": if Television.now: Television.now.switch(true, &"human")


# =====================================================================  the rows

func wake(s: MindScene) -> void:
	await s.use(&"bed_edge")
	s.mood(&"sleepy")
	await s.play(&"yawn", 3.4)
	s.sound(&"yawn")
	await s.wait(0.6)
	await s.play(&"stretch", 4.0)
	if s.mind.senses.seen: await s.say(&"morning")
	s.mood(&"rest")


func wash(s: MindScene) -> void:
	await s.use(&"basin")
	s.mind.wear_now()
	s.mind.things.give(&"toothbrush", 1)
	s.mood(&"sleepy")
	if not s.over: s.human.play(&"phone")                      # the hand before the face, the look goes to the mirror
	while mind.stays(s):
		s.sound(&"brush_teeth", null, -4.0)
		await s.wait(2.4)
	s.mind.things.give(&"", 1)


func coffee(s: MindScene) -> void:
	await s.use(&"coffee")
	s.sound(&"coffee", _ahead(0.4, 1.0))
	await s.wait(3.0)
	if not s.over and s.human.held("r") == null and s.human.held("l") == null: mind.things.take_mug()
	await s.play(&"yawn", 3.0)
	while mind.stays(s):
		if s.human.held("r"): await s.play(&"drink", 5.6)
		await s.wait(4.0)


func breakfast(s: MindScene) -> void:
	await _set_mug_down(s, &"table")
	await eat(s)


func eat(s: MindScene) -> void:
	await s.use(&"table")
	while mind.stays(s):
		if s.instead.is_valid():                 # the chair belongs to somebody else
			await s.instead.call(s)
			continue
		if randf() < 0.5:
			s.sound(&"cutlery", _ahead(0.45, 0.8), -6.0)
			s.human.play(&"wipe", _table())
			await s.wait(2.4)
			if not s.over: s.human.stop_play()
		else:
			s.human.play(&"phone")
			s.mind.things.give(&"phone", 1)
			await s.wait(6.0)
			if not s.over: s.human.stop_play()
			s.mind.things.give(&"", 1)
			if randf() < 0.3: await s.say(&"alone")
		await s.wait(2.5)


## Food at 8 and at 18 o'clock. The most important moment of the day.
func feed(s: MindScene) -> void:
	if s.again and _full(): return
	await _set_mug_down(s, &"counter")           # the breakfast was broken off: here and now it would fall on the floor
	await s.empty_hands()
	if not s.over: s.say(&"feed_call", false)
	await s.use(&"bowl")
	s.tell(&"feed")
	if not s.over: mind.things.give(&"scoop", 1)
	var bowl := mind.bowl(&"eat")
	await s.order(s.human.crouch.bind(38.0, 0.55), 3.0)
	if bowl and not s.over:
		s.human.look(bowl)
		s.human.reach("r", bowl.global_position + Vector3.UP * 0.16, &"side")
		await s.wait(1.1)
		if not s.over: _fill()
		await s.wait(1.3)
	if not s.over:
		s.human.let_go("r")
		mind.things.give(&"", 1)
		mind.gain(0.05)
	await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)
	s.sound(&"pspsps")
	await s.wait(0.8)
	await s.say(&"feed")
	if mind.senses.seen: s.look(World.cat)
	while mind.stays(s): await s.wait(1.0)


func _full() -> bool:
	var b := mind.bowl(&"eat")
	return b != null and b.left > 0.9


func _fill() -> void:
	for what: StringName in [&"eat", &"drink"]:
		var b := mind.bowl(what)
		if b: b.fill()


## Behind a door that a cat can push open.
func shower(s: MindScene) -> void:
	await s.use(&"shower")
	var d: Door = s.human.doors.get(&"hall_bath")
	if d and d.angle > 0.1: await s.order(s.human.shut.bind(d), 14.0)
	await s.go(&"shower")
	var hum := Sfx.loop(&"shower", s.human) if not s.over else -1
	var shut := d != null and d.angle < 0.1
	while mind.stays(s):
		s.sound(&"hum", null, -3.0)
		await s.until(func() -> bool: return shut and d.angle > 0.35, 3.5)
		if shut and d.angle > 0.35 and not s.over:
			shut = false
			s.look(d.global_position + Vector3.UP * 0.2)
			await s.say(&"privacy")
			s.look(null)
	Sfx.stop(hum, 0.4)


func clothes(s: MindScene) -> void:
	await s.use(&"wardrobe")
	s.sound(&"cloth", _ahead(0.4, 1.2))
	s.mind.wear_now()
	await s.play(&"hips", 2.5)


func work(s: MindScene) -> void:
	await s.use(&"desk")
	while mind.stays(s):
		s.human.play(&"type", _table())
		for i in randi_range(4, 9):
			if not mind.stays(s): break
			s.sound(&"key", _table(), -4.0)
			await s.wait(randf_range(0.3, 0.9))
		if not s.over: s.human.stop_play()
		var chance := randf()
		if chance < 0.10: await s.play(&"stretch", 4.0)
		elif chance < 0.18: await s.play(&"yawn", 3.4)
		elif chance < 0.26: await s.say(&"alone")
		else: await s.wait(1.4)


## A video call. The cat makes it better.
func meeting(s: MindScene) -> void:
	if World.scenes.has(&"video_call"):          # src/goat/office/call_scenes.gd: with six people and a cat
		await World.scenes[&"video_call"].call(s)
		return
	await s.use(&"desk")
	s.mood(&"happy")
	while mind.stays(s):
		s.look(_table() + Vector3.UP * 0.35)
		await s.say(&"call")
		await s.wait(randf_range(1.0, 3.5))
		if randf() < 0.2: await s.play(&"laugh", 3.0)


func paper(s: MindScene) -> void:
	await s.use(&"printer")
	s.sound(&"printer", _ahead(0.4, 0.8))
	await s.wait(3.5)
	await s.play(&"hips", 2.0)
	if randf() < 0.5: await s.say(&"alone")


func laundry(s: MindScene) -> void:
	await s.use(&"washer")
	await s.order(s.human.crouch.bind(24.0, 0.5), 3.0)
	s.sound(&"washer", _ahead(0.4, 0.6))
	await s.wait(2.0)
	s.sound(&"cloth", _ahead(0.4, 0.6))
	await s.wait(1.6)
	await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)


func litter(s: MindScene) -> void:
	await s.use(&"litter")
	await s.order(s.human.crouch.bind(34.0, 0.6), 3.0)
	for i in 3:
		s.sound(&"dig", _ahead(0.45, 0.1))
		await s.wait(0.9)
	await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)
	await s.say(&"litter")


func chop(s: MindScene) -> void:
	await s.use(&"counter")
	while mind.stays(s):
		s.human.play(&"wipe", _table(0.92))
		for i in 5:
			s.sound(&"chop", _ahead(0.4, 0.92), -3.0)
			await s.wait(0.5)
		if not s.over: s.human.stop_play()
		s.sound(&"hum", null, -4.0)
		await s.wait(2.0)


func cook(s: MindScene) -> void:
	await s.use(&"stove")
	if not s.again: s.sound(&"igniter", _ahead(0.4, 0.95))
	while mind.stays(s):
		s.human.play(&"stir", _table(1.0))
		s.sound(&"sizzle", _ahead(0.4, 1.0), -4.0)
		await s.wait(4.0)
		s.sound(&"stir", _ahead(0.4, 1.0))
		if randf() < 0.3: s.sound(&"hum", null, -3.0)
		if randf() < 0.2: await s.say(&"cook")
	if not s.over: s.human.stop_play()


func dishes(s: MindScene) -> void:
	await _set_mug_down(s, &"sink")
	await s.use(&"sink")
	while mind.stays(s):
		s.human.play(&"wipe", _table(0.90))
		s.sound(&"splash", _ahead(0.45, 0.9), -10.0)
		await s.wait(2.2)
		if randf() < 0.5: s.sound(&"cutlery", _ahead(0.45, 0.9), -4.0)
	if not s.over: s.human.stop_play()


func record(s: MindScene) -> void:
	await s.use(&"records")
	var r := RecordPlayer.now
	if r and not s.over and not s.again and not r.is_on:
		s.human.reach("r", r.global_position + Vector3.UP * 0.08, &"down")
		await s.wait(1.0)
		if not s.over:
			r.play(&"human")
			s.human.let_go("r")
	await s.wait(1.0)
	s.mood(&"happy")
	await s.wait(1.5)


func read(s: MindScene) -> void:
	await s.use(&"armchair")
	if not s.over: s.human.play(&"phone")
	mind.things.give(&"book" if not s.over else &"", 1)
	while mind.stays(s):
		await s.wait(5.0)
		s.sound(&"page", _ahead(0.3, 0.9))
	if not s.over: mind.things.give(&"", 1)


## The bell rings, there is a parcel. A new box, for whom?
func parcel(s: MindScene) -> void:
	if s.again: return
	s.sound(&"doorbell", Vector3(1.4, 1.8, 4.9))
	s.look(Vector3(1.4, 1.4, 4.9))
	await s.say(&"bell", false)
	await s.empty_hands()
	await s.use(&"front_door", &"hurry")
	var d: Door = s.human.doors.get(&"front")
	if s.over: return
	if d:
		mind.things.block_door(true)                           # the cat stays inside
		s.sound(&"door_latch", d.global_position)
		s.human.reach("r", _ahead(0.55, 1.0), &"ahead")
		await s.wait(0.6)
		if s.over: return
		d.open_to(34.0, 1.0)
		s.sound(&"wind_gust", Vector3(1.4, 1.0, 5.0), -4.0)
	await s.wait(0.8)
	await s.say(&"door")
	if not s.over: s.human.let_go("r")
	var box := _parcel(Vector3(1.05, 0.0, 3.25)) if not s.over else null
	if box:
		var i := 1
		box.carried = true
		box.freeze = true
		box.global_position = _ahead(0.45, 0.85)
		s.human.hands.grab(i, box)
		s.human.hands.take_up(i)
	await s.wait(1.0)
	if d:
		d.close()
		mind.things.block_door(false)
	if box and not s.over: await s.order(s.human.put_down.bind("r", Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.95, 0.0, 2.55))), 16.0)
	if box and not s.over and s.human.held("r") == box: s.human.drop("r")
	s.sound(&"unpack", _ahead(0.5, 0.3))
	await s.say(&"box")


## At most three boxes stand around, the oldest one goes.
func _parcel(at: Vector3) -> Prop:
	if World.props == null: return null
	mind.boxes = mind.boxes.filter(func(b: Variant) -> bool: return is_instance_valid(b))
	if mind.boxes.size() >= 3:
		var old: Prop = mind.boxes.pop_front()
		Props.all.erase(old)
		old.queue_free()
	var b := Props.make(&"parcel", Transform3D(Basis(Vector3.UP, 0.5), at), {"size": Vector3(0.30, 0.22, 0.24), "title": "today's parcel"})
	mind.boxes.append(b)
	return b


func dream(s: MindScene) -> void:
	await s.use(&"window")
	while mind.stays(s):
		s.look(s.human.global_position + Vector3(-1.0 + 2.0 * randf(), 1.1, 6.0))
		await s.wait(4.0)
		if randf() < 0.3: s.sound(&"hum", null, -5.0)


func tree(s: MindScene) -> void:
	await s.use(&"tree")
	var t := FirTree.now
	if t and not s.over: s.look(t.global_position + Vector3.UP * 1.9)
	s.mood(&"happy")
	await s.play(&"hips", 3.0)
	if t and not s.over:
		s.human.reach("r", _ahead(0.5, 1.35), &"ahead")
		s.sound(&"baubles", _ahead(0.5, 1.35), -4.0)
		await s.wait(2.0)
		if not s.over: s.human.let_go("r")
	await s.say(&"tree")


func fire(s: MindScene) -> void:
	await s.use(&"fireplace")
	await s.order(s.human.crouch.bind(24.0, 0.85), 3.0)
	if not s.over: s.human.reach("r", _ahead(0.55, 0.35), &"ahead")
	s.sound(&"fire_pop", _ahead(0.6, 0.2))
	await s.wait(3.0)
	if not s.over: s.human.let_go("r")
	await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)
	await s.play(&"stretch", 4.0)


const TUNE := [64, 67, 72, 71, 67, 64, 65, 69, 72, 69, 65, 62, 64, 67, 71, 74, 72, 67, 64, 60]

func music(s: MindScene) -> void:
	await s.use(&"piano")
	s.mood(&"happy")
	var k := 0
	while mind.stays(s):
		s.human.play(&"type", _table(0.76))
		for i in 20:
			if s.over: break
			Sfx.note("piano", TUNE[k % TUNE.size()] + (12 if s.other != &"" else 0), _table(0.76))          # who stands beside the stool only gets the high ones
			k += 1
			await s.wait(0.4 if k % 5 else 1.0)
		if not s.over: s.human.stop_play()
		await s.wait(1.5)


func tv_on(s: MindScene) -> void:
	await s.use(&"tv")
	if Television.now and not s.over: Television.now.switch(true, &"human")
	await s.wait(0.8)


func watch(s: MindScene) -> void:
	await s.use(&"sofa")
	while mind.stays(s):
		if Television.now and not s.over and not mind.senses.near_cat(1.2): s.look(Television.now.global_position)
		await s.wait(randf_range(5.0, 10.0))
		var chance := randf()
		if chance < 0.12: await s.play(&"laugh", 3.0)
		elif chance < 0.20: await s.play(&"yawn", 3.4)
		elif chance < 0.28: await s.say(&"alone")


func tv_off(s: MindScene) -> void:
	await s.use(&"tv")
	if Television.now and not s.over: Television.now.switch(false, &"human")
	if RecordPlayer.now and RecordPlayer.now.is_on and not s.over: RecordPlayer.now.stop()
	await s.play(&"yawn", 3.4)
	if mind.senses.seen: await s.say(&"night")


func sleep(s: MindScene) -> void:
	s.most = INF
	await s.use(&"bed")
	if s.over: return
	s.mind.wear_now()
	if s.mind.hour() > 23.1 or s.mind.hour() < 6.5: s.mind.acts.bed_lamp(s, false)
	s.human.sleep(true)
	while mind.stays(s):
		await s.wait(randf_range(5.0, 8.0))
		s.sound(&"snore", null, -5.0)
		if randf() < 0.04: await s.order(s.human.turn_over.bind([1.0, 0.0, -1.0].pick_random()), 6.0)
	if not s.over: s.human.sleep(false)


# --- helpers ---

## A point before Robin at some distance and height.
func _ahead(far: float, high: float) -> Vector3:
	var p := mind.human.global_transform * Vector3(0.0, 0.0, -far)
	return Vector3(p.x, high, p.z)


## The middle of the table, desk or counter before Robin. On the floor it is what lies on their legs.
func _table(high := -1.0) -> Vector3:
	if mind.human.motion.posture == &"floor": return mind.human.motion._x * (mind.human.motion.rig.hips_at + Vector3(0.0, 0.215, -0.33))
	var p := _ahead(0.44, 1.0)
	if high > 0.0: return Vector3(p.x, high, p.z)
	var h := World.ray(p + Vector3.UP * 0.25, p + Vector3.DOWN * 0.7, World.L_FURNITURE)
	return h.position if not h.is_empty() else Vector3(p.x, 0.74, p.z)


## The mug goes near the edge of the table, of course. station: the table or the sink.
func _set_mug_down(s: MindScene, station: StringName) -> void:
	for side: String in ["r", "l"]:
		var p := s.human.held(side)
		if s.over or p == null: continue
		await s.go(station)
		var at: Variant = mind.surface_near(p)
		if at != null: await s.order(s.human.put_down.bind(side, at), 14.0)
		if not s.over and s.human.held(side): s.human.drop(side)

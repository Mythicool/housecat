extends Bench
## Films and measures the movement of Robin on a studio floor with lines every 10 cm. The time runs in fixed steps, so a slow computer changes nothing. Pictures land in shots/robin.
##   sheets:    TAG=hm bash tools/gd.sh 90 --fixed-fps 60 --audio-driver Dummy --resolution 640x720 -- --mods=core,gen --auto=t_human_motion --film=walk,sit
##   measures:  TAG=hm bash tools/gd.sh 90 --fixed-fps 240 --audio-driver Dummy --resolution 320x180 -- --mods=core,gen --auto=t_human_motion --only=walk,sit
## At 240 pictures per second a real jump of a joint stays a jump, while a fast but smooth motion gets small.
## films: walk tired hurry tiptoe start turn stand sit rise stool lie over bend reach plays       measures: walk styles square turn sit lie reach plays rest cost

const SHEETS := ["walk", "tired", "hurry", "tiptoe", "start", "turn", "stand", "sit", "rise", "stool", "lie", "over", "bend", "reach", "plays", "close", "house", "feet", "detail", "seats"]
const PARTS := ["walk", "styles", "square", "turn", "orders", "bed", "sit", "lie", "reach", "plays", "rest", "cost", "cat", "speed"]
## ten points for a hand: side, place before Robin (x right, y up, z back)
const POINTS := [["r", Vector3(0.22, 1.10, -0.45)], ["l", Vector3(-0.25, 1.02, -0.50)], ["r", Vector3(0.30, 1.78, -0.32)], ["l", Vector3(-0.10, 1.45, -0.55)], ["r", Vector3(0.62, 1.20, -0.15)],
	["l", Vector3(-0.30, 0.72, -0.52)], ["r", Vector3(0.12, 0.42, -0.50)], ["l", Vector3(-0.15, 0.05, -0.38)], ["r", Vector3(0.28, 0.04, -0.42)], ["r", Vector3(-0.18, 0.95, -0.46)]]

var robin: Human
var m: HumanMotion
var per := 1                     ## pictures in 1/60 s
var things: Array[Node] = []


func go() -> void:
	dir = dir.path_join("robin")
	DirAccess.make_dir_recursive_absolute(dir)
	if World.house == null:
		_stage()
		get_viewport().msaa_3d = Viewport.MSAA_4X
	robin = World.human
	if robin == null:
		robin = Human.new()
		World.stage.add_child(robin)
		World.human = robin
	m = robin.motion
	robin.body.wear(World.arg("wear", "day"))
	await wait(4)
	per = clampi(roundi(1.0 / 60.0 / get_process_delta_time()), 1, 8)
	for s in World.arg("film").split(",", false):
		if SHEETS.has(s) or s == "all":
			for n: String in (SHEETS if s == "all" else [s]):
				await place()
				await call("_film_" + n)
	var only := World.arg("only").split(",", false)
	if only.is_empty() and World.arg("film") == "": only = PackedStringArray(PARTS)
	var judge := Judge.new(self)
	for n in only:
		await place()
		await call("_part_" + n, judge)


func ticks(n := 1) -> void:
	for i in n * per: await get_tree().process_frame


func place(at := Vector3.ZERO, yaw := 0.0, n := 20) -> void:
	for t in things: t.queue_free()
	things.clear()
	robin.look(null)
	robin.mood(&"rest")
	robin.sleep(false)
	for s: String in ["l", "r"]: robin.grip(s, -1.0)
	robin.teleport(at, yaw)
	m._weight_wait = 99.0
	m._weight_goal = 0.0
	await ticks(n)


# --- pictures ---

const LOW := [Vector3(2.9, 0.30, -0.9), Vector3(0.0, 0.88, 0.0), 38.0]
const SIDE := [Vector3(4.6, 1.20, 0.0), Vector3(0.0, 0.90, 0.0), 24.0]
const FRONT := [Vector3(-1.1, 1.50, -4.4), Vector3(0.0, 0.90, 0.0), 24.0]
const NEAR := [Vector3(-0.5, 0.30, -2.6), Vector3(0.0, 0.92, 0.0), 42.0]

## Stops the time and looks at this moment from every view. Places count from Robin (or from the fixed place "from").
func moment(rows: Array, views: Array, size: Vector2i, from: Variant = null) -> void:
	var at: Vector3 = robin.global_position if from == null else from
	var turn := Basis(Vector3.UP, robin.yaw) if from == null else Basis.IDENTITY
	Engine.time_scale = 0.0
	if World.cat: World.cat.set_physics_process(false)          # a step of no time gives a body on the lap a place that is not a number. The game never stops the time like this
	for k in views.size():
		var v: Array = views[k]
		look(at + turn * (v[0] as Vector3), at + turn * (v[1] as Vector3), v[2])
		await wait(2)
		var i := await picture(0)
		var w := i.get_height() * size.x / size.y
		if w < i.get_width(): i = i.get_region(Rect2i((i.get_width() - w) / 2, 0, w, i.get_height()))
		i.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		while rows.size() <= k: rows.append([] as Array[Image])
		rows[k].append(i)
	Engine.time_scale = 1.0
	for i in 2: await get_tree().physics_frame          # the first step after it still counts no time
	if World.cat: World.cat.set_physics_process(true)


func save(file: String, rows: Array) -> void:
	var all: Array[Image] = []
	for r: Array in rows: all.append_array(r)
	paste(file, all, rows[0].size())


## count moments, one every few ticks.
func film(file: String, count: int, every: int, views := [SIDE, LOW], size := Vector2i(230, 400), from: Variant = null) -> void:
	var rows := []
	for i in count:
		if i > 0: await ticks(every)
		await moment(rows, views, size, from)
	save(file, rows)


func _film_walk() -> void: await _walk_sheet(&"walk", 1.9)
func _film_tired() -> void: await _walk_sheet(&"tired", 2.6)
func _film_hurry() -> void: await _walk_sheet(&"hurry", 1.9)
func _film_tiptoe() -> void: await _walk_sheet(&"tiptoe", 3.0)


## Eight moments of one full cycle.
func _walk_sheet(style: StringName, first: float) -> void:
	await place(Vector3(0, 0, 3))
	robin.walk([Vector3(0, 0, -5)], style)
	await ticks(int(first * 60.0))
	var cycle := 2.0 * m.feet.step_long(robin.speed) / maxf(robin.speed, 0.1)
	await film(String(style), 8, roundi(cycle * 60.0 / 8.0), [SIDE, LOW, FRONT])


func _film_start() -> void:
	robin.walk([Vector3(0, 0, -1.6)])
	await film("start", 10, 9, [[Vector3(5.2, 1.0, -0.7), Vector3(0, 0.85, -0.7), 27.0]], Vector2i(300, 300), Vector3.ZERO)
	await film("stop", 10, 9, [[Vector3(5.2, 1.0, -1.0), Vector3(0, 0.85, -1.0), 27.0]], Vector2i(300, 300), Vector3.ZERO)


func _film_turn() -> void:
	robin.face(Vector3(0, 0, 1))
	await film("turn", 9, 10, [FRONT, [Vector3(0, 4.2, -0.6), Vector3(0, 0.6, 0), 30.0]], Vector2i(230, 340), Vector3.ZERO)


func _film_stand() -> void:
	m._weight_wait = 0.0
	await ticks(130)
	await film("stand", 3, 200, [FRONT, NEAR, SIDE], Vector2i(300, 520))


func seat(high: float) -> Transform3D:
	things.append(_box(Vector3(0.52, high, 0.46), Vector3(0, high * 0.5, 0.06 + Human.seat_way(high)), &"fabric"))
	return Transform3D(Basis.IDENTITY, Vector3(0, high, Human.seat_way(high)))


func _film_sit() -> void:
	robin.sit(seat(0.45))
	await film("sit", 9, 12, [SIDE, NEAR], Vector2i(230, 330))
	await ticks(60)
	var rows := []
	for v: Array in [SIDE, NEAR, FRONT, [Vector3(0.9, 1.6, -1.5), Vector3(0, 0.7, 0.1), 40.0]]: await moment(rows, [v], Vector2i(420, 520))
	save("sitting", rows)


func _film_rise() -> void:
	robin.sit(seat(0.45))
	await ticks(170)
	robin.stand()
	await film("rise", 9, 11, [SIDE, NEAR], Vector2i(230, 330))


func _film_stool() -> void:
	var rows := []
	for h: float in [0.36, 0.58, 0.72]:
		await place()
		robin.sit(seat(h), 0.0)
		await ticks(190)
		await moment(rows, [SIDE, NEAR], Vector2i(330, 440))
	save("stool", rows)


func bed() -> Transform3D:
	things.append(_box(Vector3(1.5, 0.56, 2.1), Vector3(0, 0.28, 0.95), &"fabric"))
	things.append(_box(Vector3(0.62, 0.10, 0.42), Vector3(0.0, 0.61, 0.22), &"fabric"))
	return Transform3D(Basis.IDENTITY, Vector3(0, 0.56, 0.95))


const BED := [[Vector3(3.6, 1.5, -0.6), Vector3(0.2, 0.62, 0.8), 36.0], [Vector3(2.0, 3.0, 0.8), Vector3(0.1, 0.6, 0.8), 42.0]]

func to_bed() -> Transform3D:
	var b := bed()
	robin.teleport(Vector3(0.75 + 0.18, 0, 1.25), -PI * 0.5)
	await ticks(10)
	robin.sit(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.75 - 0.25, 0.56, 1.25)), 0.0)
	await ticks(190)
	return b


func _film_lie() -> void:
	var b: Transform3D = await to_bed()
	robin.lie(b)
	await film("lie", 8, 32, BED, Vector2i(330, 260), Vector3.ZERO)
	robin.sleep()
	await ticks(60)
	var rows := []
	await moment(rows, [[Vector3(1.35, 1.05, -0.1), Vector3(0.12, 0.68, 0.38), 36.0]], Vector2i(560, 420), Vector3.ZERO)
	await moment(rows, [[Vector3(1.5, 1.25, 1.2), Vector3(0.05, 0.62, 0.85), 58.0]], Vector2i(560, 420), Vector3.ZERO)
	robin.turn_over(0.0)
	await ticks(130)
	await moment(rows, [[Vector3(1.3, 1.45, 0.9), Vector3(0.0, 0.62, 0.75), 60.0]], Vector2i(560, 420), Vector3.ZERO)
	var all: Array[Image] = []
	all.append_array(rows[0])
	paste("asleep", all, 3)


func _film_over() -> void:
	var b: Transform3D = await to_bed()
	robin.lie(b)
	await ticks(260)
	robin.sleep()
	robin.turn_over(-1.0)
	await film("over", 7, 30, BED, Vector2i(330, 260), Vector3.ZERO)
	robin.sleep(false)
	robin.stand()
	await film("up", 8, 34, BED, Vector2i(330, 260), Vector3.ZERO)


func _film_bend() -> void:
	var rows := []
	for v: Array in [[30.0, 0.0], [65.0, 0.0], [25.0, 0.5], [35.0, 1.0]]:
		await place()
		robin.crouch(v[0], v[1])
		await ticks(130)
		await moment(rows, [SIDE, NEAR], Vector2i(330, 440))
	save("bend", rows)


func _film_reach() -> void:
	var rows := []
	for i in POINTS.size():
		await place()
		robin.look(POINTS[i][1])
		things.append(_ball(POINTS[i][1]))
		robin.reach(POINTS[i][0], POINTS[i][1])
		robin.grip(POINTS[i][0], 0.5)
		await ticks(130)
		await moment(rows, [SIDE, NEAR], Vector2i(230, 330))
	save("reach", rows)


func _film_plays() -> void:
	var list := [[&"type", 1.5], [&"drink", 1.9], [&"stir", 1.4], [&"wipe", 1.6], [&"sweep", 1.3], [&"phone", 1.4], [&"point", 1.4], [&"hips", 1.4], [&"facepalm", 1.5], [&"stretch", 2.1], [&"yawn", 1.7], [&"laugh", 1.2]]
	var rows := []
	for v: Array in list:
		if World.arg("plays") != "" and not World.arg("plays").split(",").has(String(v[0])): continue
		await place()
		robin.play(v[0])
		await ticks(int(v[1] * 60.0))
		await moment(rows, [NEAR, [Vector3(1.6, 1.5, -2.6), Vector3(0, 1.0, 0), 36.0]], Vector2i(260, 380))
	save("plays", rows)


## Hands, wrists and neck from near.
func _film_close() -> void:
	var rows := []
	var shots := [[&"", Vector3(0.75, 0.95, -0.75), Vector3(0.24, 0.86, 0.0), 26.0, 0.5], [&"type", Vector3(-0.75, 1.55, -0.95), Vector3(0.0, 1.10, -0.36), 30.0, 1.5], [&"drink", Vector3(0.75, 1.50, -1.0), Vector3(0.05, 1.50, -0.10), 30.0, 1.9],
		[&"phone", Vector3(0.9, 1.45, -0.9), Vector3(0.05, 1.32, -0.2), 34.0, 1.5], [&"hips", Vector3(1.2, 1.25, -1.0), Vector3(0.15, 1.10, 0.0), 32.0, 1.4], [&"facepalm", Vector3(0.5, 1.45, -1.2), Vector3(0.03, 1.50, -0.1), 30.0, 1.5],
		[&"yawn", Vector3(-0.7, 1.45, -1.1), Vector3(-0.03, 1.50, -0.1), 30.0, 1.7], [&"point", Vector3(-0.9, 1.35, -1.1), Vector3(0.12, 1.36, -0.4), 36.0, 1.5], [&"sweep", Vector3(1.0, 1.2, -1.3), Vector3(0.05, 1.08, -0.25), 34.0, 1.4]]
	for v: Array in shots:
		if World.arg("plays") != "" and not World.arg("plays").split(",").has(String(v[0])): continue
		await place()
		if v[0] != &"": robin.play(v[0])
		await ticks(int(v[4] * 60.0))
		await moment(rows, [[v[1], v[2], v[3]]], Vector2i(400, 400))
	await place()
	robin.sit(seat(0.45))
	await ticks(190)
	await moment(rows, [[Vector3(0.9, 1.05, -0.75), Vector3(0.08, 0.64, 0.10), 34.0]], Vector2i(400, 400))
	var all: Array[Image] = []
	all.append_array(rows[0])
	paste("close", all, 5)


## What a cat sees of a walk: the feet from near.
func _film_feet() -> void:
	await place(Vector3(0, 0, 3))
	robin.walk([Vector3(0, 0, -5)])
	await ticks(112)
	var cycle := 2.0 * m.feet.step_long(robin.speed) / maxf(robin.speed, 0.1)
	await film("feet", 8, roundi(cycle * 60.0 / 8.0), [[Vector3(1.5, 0.20, -0.25), Vector3(0.0, 0.17, 0.0), 40.0], [Vector3(-0.35, 0.22, -1.7), Vector3(0.0, 0.20, 0.0), 36.0]], Vector2i(300, 200))


## The head far down, far up and to the side, a mug in the hand, arms up.
func _film_detail() -> void:
	var rows := []
	for v: Array in [[Vector3(0.0, 0.15, -0.45), Vector3(1.3, 1.25, -1.1)], [Vector3(0.0, 0.15, -0.45), Vector3(-0.9, 1.75, 1.2)], [Vector3(0.1, 2.5, -0.8), Vector3(1.2, 1.35, -1.0)], [Vector3(-2.0, 1.2, 0.5), Vector3(-0.6, 1.5, -1.3)]]:
		await place()
		robin.look(v[0])
		await ticks(90)
		await moment(rows, [[v[1], Vector3(0.0, 1.45, -0.02), 30.0]], Vector2i(400, 400))
	for from: Vector3 in [Vector3(0.75, 1.35, -0.85), Vector3(-0.55, 1.2, -0.95)]:
		await place()
		robin.reach("r", Vector3(0.16, 1.12, -0.36), &"side")
		robin.grip("r", 0.6)
		await ticks(100)
		var mug := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.040
		c.bottom_radius = 0.038
		c.height = 0.095
		mug.mesh = c
		var x := m.palm(1)
		mug.transform = Transform3D(Basis(x.basis.x, -x.basis.z, x.basis.y), x.origin)
		World.stage.add_child(mug)
		things.append(mug)
		await moment(rows, [[from, Vector3(0.16, 1.12, -0.33), 22.0]], Vector2i(400, 400))
	await place()
	robin.play(&"stretch")
	await ticks(120)
	await moment(rows, [[Vector3(1.4, 1.2, -1.9), Vector3(0.0, 1.62, 0.0), 40.0]], Vector2i(400, 400))
	await place()
	robin.crouch(70.0, 0.0)
	robin.look(Vector3(0, 0, -0.3))
	await ticks(120)
	await moment(rows, [[Vector3(1.5, 1.3, -0.9), Vector3(0.0, 1.05, -0.1), 38.0]], Vector2i(400, 400))
	var all: Array[Image] = []
	all.append_array(rows[0])
	paste("detail", all, 4)


## On every real seat and bed of the house. --mods=core,gen,house,props,human
func _film_seats() -> void:
	World.clock.hour = float(World.arg("hour", "12"))
	await World.light.settle()
	var rows := []
	var list := World.arg("seats", "sofa,armchair,table,bar,desk,window,piano,toilet,bed_edge").split(",")
	for n in list:
		var s: Dictionary = Plan.stations[StringName(n)]
		var at: Transform3D = s.at
		var ahead := -at.basis.orthonormalized().z
		var high := at.origin.y
		var before := at.origin + ahead * Human.seat_way(high)
		robin.teleport(Vector3(before.x, 0.0, before.z), atan2(-ahead.x, -ahead.z))
		m._weight_wait = 99.0
		await ticks(6)
		robin.sit(at)
		await ticks(165)
		var side := 1.0 if n in ["sofa", "table", "desk"] else -1.0
		await moment(rows, [[Vector3((0.85 if n in ["desk", "toilet", "piano"] else 1.05) * side, 0.85 if n == "toilet" else 0.55, -0.25 if n in ["desk", "piano"] else -1.15), Vector3(0.0, 0.62, 0.22), 66.0]], Vector2i(400, 400))
		if n == "bed_edge":
			robin.lie(Plan.stations[&"bed"].at)
			await ticks(230)
			await moment(rows, [[Vector3(6.2, 1.5, 0.9), Vector3(4.75, 0.6, -0.1), 58.0]], Vector2i(400, 400), Vector3.ZERO)
		elif n == "sofa":
			var nap: Transform3D = Plan.stations[&"sofa_nap"].at
			robin.lie(nap)
			await ticks(230)
			await moment(rows, [[Vector3(0.9, 1.1, -1.6), Vector3(0.0, 0.5, 0.4), 62.0]], Vector2i(400, 400))
	var all: Array[Image] = []
	all.append_array(rows[0])
	paste("seats", all, 4)


## In the real house: Robin in the kitchen, then on the way to the living room, seen by a cat. --mods=core,gen,house,props,human
func _film_house() -> void:
	robin.teleport(Vector3(-4.6, 0, -3.2), deg_to_rad(12.0))
	World.clock.hour = float(World.arg("hour", "9.5"))
	robin.dress(World.clock.hour)
	await World.light.settle()
	var rows := []
	await ticks(30)
	await moment(rows, [[Vector3(-3.1, 0.3, -1.3), Vector3(-4.5, 1.0, -3.2), 58.0]], Vector2i(480, 480), Vector3.ZERO)
	robin.play(&"drink")
	await ticks(110)
	await moment(rows, [[Vector3(-5.6, 0.3, -4.0), Vector3(-4.6, 1.05, -3.2), 66.0]], Vector2i(480, 480), Vector3.ZERO)
	robin.stop_play()
	robin.walk([Vector3(-3.7, 0, -2.3), Vector3(-3.5, 0, 0.6)])
	await ticks(150)
	for i in 3:
		await moment(rows, [[Vector3(-3.2, 0.3, 1.4), Vector3(-3.55, 0.92, -0.6), 66.0]], Vector2i(480, 480), Vector3.ZERO)
		await ticks(28)
	await ticks(150)
	robin.look(Vector3(-2.7, 0.2, 1.5))
	robin.crouch(25.0, 0.95)
	await ticks(130)
	await moment(rows, [[Vector3(-2.7, 0.25, 1.6), Vector3(-3.4, 0.68, 0.6), 62.0]], Vector2i(480, 480), Vector3.ZERO)
	var all: Array[Image] = []
	all.append_array(rows[0])
	paste("house_%s" % World.arg("hour", "9"), all, 3)


# --- measures ---

func _part_walk(j: Judge) -> void:
	await place(Vector3(0, 0, 3))
	j.begin("walk")
	robin.walk([Vector3(0, 0, -2)])
	await j.until(func() -> bool: return not robin.busy(), 9.0)
	await j.look(40)
	j.tell(robin.global_position.distance_to(Vector3(0, 0, -2)) < 0.01, "ends %.0f mm from its goal" % (robin.global_position.distance_to(Vector3(0, 0, -2)) * 1000.0))


func _part_styles(j: Judge) -> void:
	for s: StringName in [&"tired", &"hurry", &"tiptoe"]:
		await place(Vector3(0, 0, 3))
		j.begin(s)
		robin.walk([Vector3(0, 0, 1.2 if s != &"hurry" else -1.0)], s)
		await j.until(func() -> bool: return not robin.busy(), 9.0)
		await j.look(40)
		j.tell()


func _part_square(j: Judge) -> void:
	j.begin("square")
	robin.walk([Vector3(0, 0, -1.8), Vector3(1.8, 0, -1.8), Vector3(1.8, 0, 0), Vector3(0, 0, 0)])
	await j.until(func() -> bool: return not robin.busy(), 16.0)
	await j.look(40)
	j.tell(robin.global_position.length() < 0.01 and j.steps > 9, "back at the start with %.0f mm" % (robin.global_position.length() * 1000.0))


func _part_turn(j: Judge) -> void:
	j.begin("turn")
	for a: float in [90.0, -60.0, 180.0, 20.0]:
		var to := robin.yaw + deg_to_rad(a)
		robin.face(Vector3(-sin(to), 0, -cos(to)))
		await j.until(func() -> bool: return not robin.busy(), 5.0)
		await j.look(20)
	var off := 0.0
	for i in 2: off = maxf(off, (m._inv * m.feet.at[i]).distance_to(Vector3(HumanMotionRig.SIDE[i] * HumanMotionFeet.HOME, 0, 0.036)))
	j.tell(off < 0.05, "the feet stand below the body, %.0f mm off" % (off * 1000.0))


## Orders that come while another one still runs.
func _part_orders(j: Judge) -> void:
	things.append(_box(Vector3(0.52, 0.46, 0.46), Vector3(-1.5, 0.23, -0.5), &"fabric"))
	var chair := Transform3D(Basis(Vector3.UP, 0.6), Vector3(-1.5, 0.46, -0.5))
	j.begin("orders")
	robin.walk([Vector3(0, 0, -4)])
	await j.look(100)
	robin.stop()
	await j.look(25)
	robin.walk([Vector3(0.4, 0, 1.5)], &"hurry")                 # back, while the last step is not done
	await j.look(130)
	robin.walk([Vector3(1.5, 0, -0.6), Vector3(0.4, 0, -1.6)])    # another way while walking
	await j.look(80)
	robin.reach("r", Vector3(1.0, 1.0, -1.6))
	await j.look(60)
	robin.let_go("r")
	robin.sit(chair)                                               # a seat that is far away
	await j.until(func() -> bool: return motion_is(&"sit"), 12.0)
	await j.look(30)
	robin.walk([Vector3(0, 0, 0.5)], &"tired")                    # gets up again before it really sits
	await j.look(150)
	robin.crouch(20.0, 0.9)
	await j.look(130)
	robin.play(&"stretch")
	robin.face(Vector3(1, 0, 0))
	await j.until(func() -> bool: return not robin.busy(), 8.0)
	await j.look(30)
	j.tell(absf(angle_difference(robin.yaw, -PI * 0.5)) < 0.02 and m.posture == &"stand", "stands and looks where the last order wanted it")


func motion_is(what: StringName) -> bool: return m.posture == what


## To bed from a place in the room with one order, and out of it with one.
func _part_bed(j: Judge) -> void:
	var b := bed()
	robin.teleport(Vector3(1.9, 0, 0.6), 1.0)
	await ticks(10)
	j.begin("bed")
	robin.lie(b, 0.0)
	await j.until(func() -> bool: return not robin.busy(), 16.0)
	var lies := m.posture == &"lie" and absf(m.roll) < 0.01 and m.head_at().distance_to(Vector3(0, 0.66, 0.30)) < 0.20
	robin.walk([Vector3(1.9, 0, 0.6)])
	await j.until(func() -> bool: return not robin.busy(), 16.0)
	j.tell(lies and robin.global_position.distance_to(Vector3(1.9, 0, 0.6)) < 0.01, "walks to the bed, lies on the back, gets up and walks away")


func _part_sit(j: Judge) -> void:
	for h: float in ([0.38, 0.47, 0.72] if World.arg("seat") == "" else [float(World.arg("seat"))]):
		await place()
		var s := seat(h)
		await ticks(4)
		j.begin("seat %.2f" % h)
		var feet := m.feet.at.duplicate()
		robin.sit(s)
		await j.until(func() -> bool: return not robin.busy(), 6.0)
		await j.look(60)
		var hips := m._x * m.rig.hips_at
		var on := absf(hips.y - h - HumanMotion.SEAT) < 0.02 and Vector2(hips.x - s.origin.x, hips.z - s.origin.z).length() < 0.03 and not robin._lap_shape.disabled
		var hand := maxf(_above_thigh(0), _above_thigh(1))
		robin.stand()
		await j.until(func() -> bool: return not robin.busy(), 6.0)
		await j.look(40)
		var up := m._x * m.rig.hips_at
		j.tell(on and up.y > 0.88 and robin._lap_shape.disabled and feet[0].distance_to(m.feet.at[0]) < 0.001 and hand < 0.03, "sits on it (hips %.0f mm above the seat), hands on the thighs (%.0f mm off), gets up" % [(hips.y - h) * 1000.0, hand * 1000.0])


func _above_thigh(i: int) -> float:
	var r := m.rig
	return r.grip(i, HumanMotionArms.REST).distance_to(m.arms.on_thigh(i))


func _part_lie(j: Judge) -> void:
	var b: Transform3D = await to_bed()
	j.begin("lie")
	robin.lie(b)
	await j.until(func() -> bool: return not robin.busy(), 8.0)
	robin.sleep()
	await j.look(60)
	var hips := m._x * m.rig.hips_at
	var head := m.head_at()
	var lies := absf(hips.y - 0.56) < 0.2 and head.y < 0.85 and head.z < hips.z - 0.4
	var hands := ""
	for i in 2:
		for q: Vector3 in [m.rig.wrist[i], m.rig.grip(i, Vector3(0, -0.10, 0))]:
			var over := (m._x * q).y - 0.56
			hands += " %.0f" % (over * 1000.0)
			if over < 0.012 or over > 0.24: lies = false
	robin.turn_over(-1.0)
	await j.until(func() -> bool: return not robin.busy(), 6.0)
	robin.sleep(false)
	robin.stand()
	await j.until(func() -> bool: return not robin.busy(), 9.0)
	await j.look(40)
	j.tell(lies and (m._x * m.rig.hips_at).y > 0.88, "lies with the head at the pillow, turns over, gets up. Wrists and hands above the mattress in mm:%s" % hands)


func _part_reach(j: Judge) -> void:
	j.begin("reach")
	var worst := 0.0
	var text := ""
	for v: Array in POINTS:
		var to: Vector3 = robin.global_transform * (v[1] as Vector3)
		var i := 0 if v[0] == "l" else 1
		var can := robin.reach(v[0], to)
		await j.look(110)
		var off := m.hand_at(i).distance_to(to)
		worst = maxf(worst, off)
		text += " %.0f%s" % [off * 1000.0, "" if can else "?"]
		robin.let_go(v[0])
		await j.look(50)
	j.tell(worst < 0.02, "ten points, off by mm:%s" % text)
	# while sitting, and with the tip of a finger on a thing that moves
	await place()
	robin.sit(seat(0.47))
	await ticks(180)
	var ball := _ball(Vector3(0.25, 0.80, -0.35))
	things.append(ball)
	robin.reach("r", ball, &"", true)
	await ticks(100)
	for k in 60:
		ball.position.x += 0.003
		await ticks(1)
	var miss := m._x * m.rig.grip(1, HumanMotionRig.TIP)
	expect(miss.distance_to(ball.position) < 0.02, "a finger follows a thing that moves, while Robin sits: %.0f mm" % (miss.distance_to(ball.position) * 1000.0))


func _part_plays(j: Judge) -> void:
	for n: StringName in HumanMotionPlays.LONG:
		if World.arg("plays") != "" and not World.arg("plays").split(",").has(String(n)): continue
		await place()
		j.begin(String(n))
		robin.play(n)
		await j.look(110)
		robin.stop_play()
		await j.look(45)
		j.tell()


## Between two shifts of weight no bone is touched.
func _part_rest(j: Judge) -> void:
	m._weight_wait = 0.0
	j.begin("rest")
	var quiet := 0
	var n := 0
	for i in 60 * 14:
		await j.look(1)
		n += 1
		if m.rig.writes == 0: quiet += 1
	j.tell(quiet > n * 0.55 and quiet < n * 0.98, "no bone moves in %d of 100 pictures" % (quiet * 100 / n))


func _part_cost(_j: Judge) -> void:
	var worst := 0.0
	for what: String in ["walk", "stand", "reach", "sit"]:
		await place(Vector3(0, 0, 3))
		match what:
			"walk": robin.walk([Vector3(0, 0, -3)])
			"reach":
				robin.reach("r", Vector3(0.2, 0.4, 2.5))
				robin.reach("l", Vector3(-0.3, 1.2, 2.5))
				robin.look(Vector3(0.2, 0.4, 2.5))
			"sit": robin.sit(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 3.43)))
		await ticks(20)
		var sum := 0.0
		var most := 0.0
		var n := 90 * per
		for i in n:
			await get_tree().process_frame
			sum += m.cost_usec / 1000.0
			most = maxf(most, m.cost_usec / 1000.0)
		worst = maxf(worst, sum / n)
		print("  cost  %s: %.2f ms per picture, longest %.2f" % [what, sum / n, most])
	expect(worst < 1.2, "the scripts cost at most %.2f ms per picture" % worst)


## The whole game at 2560 x 1440, nothing else may run: Robin hidden, at rest, and walking in the kitchen.
func _part_speed(_j: Judge) -> void:
	if World.house == null: return
	World.clock.speed = 0.0
	for hour: float in [13.0, 19.0]:
		World.clock.hour = hour
		robin.teleport(Vector3(-4.3, 0, -3.1), 0.2)
		await World.light.settle()
		look(Vector3(-3.0, 0.4, -0.3), Vector3(-4.0, 0.95, -2.9), 62.0)
		for what: String in ["hidden", "still", "walking"]:
			robin.body.visible = what != "hidden"
			m.set_process(what != "hidden")
			if what == "walking": robin.walk([Vector3(-3.4, 0, -2.6), Vector3(-3.2, 0, -3.4), Vector3(-4.3, 0, -3.3), Vector3(-3.3, 0, -2.5)])
			await wait(20)
			var r := await perf("%d o'clock, Robin %s" % [hour, what], 2.6)
			if what == "walking": expect(m.cost_usec < 1200 and r.fps > 58.0, "the motion takes %.2f ms, bones turned in the last picture: %d" % [m.cost_usec / 1000.0, m.rig.writes])


## With the cat (--mods=core,gen,cat): it cannot walk through Robin, is pushed aside softly, and jumps onto the lap.
func _part_cat(_j: Judge) -> void:
	var cat: Cat = World.cat
	if cat == null: return
	World.cam.set_process(false)
	await place()
	cat.teleport(Vector3(0.0, 0.0, -1.0), PI)
	World.cam.yaw = PI
	await ticks(20)
	hold("forward", 0.6)
	var near := INF
	for i in 120:
		await ticks(1)
		near = minf(near, Vector2(cat.global_position.x, cat.global_position.z).length())
	release("forward")
	expect(near > 0.19, "a cat that walks against the legs stays outside: %.0f mm from the middle" % (near * 1000.0))
	await place(Vector3(0, 0, 2.0))
	cat.teleport(Vector3(0.02, 0.0, 0.6), 1.2)
	await ticks(20)
	robin.walk([Vector3(0, 0, -1.4)])
	var fast := 0.0
	var high := 0.0
	var last := cat.global_position
	near = INF
	for i in 300:
		await ticks(1)
		fast = maxf(fast, cat.global_position.distance_to(last) * 60.0)
		high = maxf(high, cat.global_position.y)
		last = cat.global_position
		near = minf(near, Vector2(last.x - robin.global_position.x, last.z - robin.global_position.z).length())
	expect(near > 0.15 and fast < 3.0 and high < 0.05 and robin.way == null, "Robin walks against the cat: it is pushed aside with %.1f m/s at most, %.0f mm high, never nearer than %.0f mm" % [fast, high * 1000.0, near * 1000.0])
	await place()
	robin.sit(seat(0.45))
	await ticks(170)
	cat.teleport(Vector3(0.0, 0.0, -0.75), PI)
	var top := robin.global_transform * (robin._lap_shape.transform * Vector3(0.0, 0.05, 0.02))
	World.cam.set_process(true)
	World.cam.yaw = CatBot.yaw_to(cat.global_position, top)
	World.cam.pitch = CatCamera.RESTING
	await ticks(10)
	CatBot.new(self).look_at(top)
	await ticks(30)
	await press("jump", 0.1)
	await ticks(100)
	World.cam.set_process(false)
	expect(cat.floor_body == robin.lap and cat.is_warm(), "the cat jumps onto the lap and it is warm: it stands at %s on %s, the lap is at %s" % [cat.global_position.snappedf(0.01), cat.floor_body, top.snappedf(0.01)])
	await moment(_cat_rows, [[Vector3(1.5, 0.9, -1.4), Vector3(0, 0.65, 0.1), 44.0], NEAR], Vector2i(420, 480))
	robin.stand()
	await ticks(170)
	expect(cat.mode == Cat.Mode.GROUND and cat.global_position.y < 0.03, "Robin gets up, the cat lands on the floor: %s" % cat.global_position.snappedf(0.01))
	save("lap", _cat_rows)


var _cat_rows := []


## Looks at the real bones in every picture.
class Judge extends RefCounted:
	const WATCH := ["hips", "chest", "head", "thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r", "upperarm_l", "upperarm_r", "forearm_l", "forearm_r", "hand_l", "hand_r"]
	const ENDS := ["foot_l", "foot_r", "hand_l", "hand_r", "head"]
	var t: Variant
	var h: Human
	var m: HumanMotion
	var skel: Skeleton3D
	var part := ""
	var n := 0
	var steps := 0
	var slide := 0.0
	var deep := 0.0
	var wrong := 0.0
	var wrong_at := ""
	var pops := PackedStringArray()
	var short := 0.0
	var _first := [Vector3.INF, Vector3.INF]
	var _heel := [Vector3.INF, Vector3.INF]
	var _slip := [0.0, 0.0]
	var _tilt := [0.0, 0.0]
	var _was := {}
	var _change := {}

	func _init(bench: Variant) -> void:
		t = bench
		h = World.human
		m = h.motion
		skel = h.body.skel

	func begin(what: String) -> void:
		part = what
		n = 0
		steps = 0
		slide = 0.0
		deep = 0.0
		wrong = 0.0
		short = 0.0
		pops.clear()
		_was.clear()
		_change.clear()
		for i in 2:
			_first[i] = Vector3.INF
			_heel[i] = Vector3.INF

	func look(ticks: int) -> void:
		for i in ticks * t.per:
			await t.get_tree().process_frame
			if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw          # without a window nothing is drawn, and the state of the picture before is as good
			_picture()

	func until(done: Callable, most: float) -> void:
		var k := 0
		while not done.call() and k < most * 60.0:
			await look(1)
			k += 1
		if k >= most * 60.0: t.expect(false, "%s: not done after %.0f s" % [part, most])

	func _bone(b: String) -> Transform3D: return m._x * skel.get_bone_global_pose(HumanBones.id(b))

	func _picture() -> void:
		n += 1
		if World.args.has("trace") and absi(n - int(World.arg("trace"))) < 6:
			var f := m.feet
			print("  %d feet %s ready %s walks %s phase %.3f u %.2f %.2f pitch %.3f %.3f high %.3f %.3f rest %.3f %.3f at %s place %s low %s heel %.2f way %s" % [n, f.state, f._ready, f.walks, f.phase, f.u[0], f.u[1], f._pitch[0], f._pitch[1], f._high[0], f._high[1], f._rest[0].at.x, f._rest[1].at.x, (f.at[0] * 1000.0).round(), (f.place[0] * 1000.0).round(), m.low.at.snappedf(0.01), f.heel_up, h.way != null])
			print("  %d job %d elbow %.3f q %.2f n %s wrist %s shoulder %s chest %s" % [n, m.arms.job[0], m.arms._n[0].x, m.arms._q_speed[0].length(), m.arms._n_speed[0].snappedf(0.01), (m.rig.wrist[0] * 1000.0).snappedf(0.1), (m.rig.shoulder[0] * 1000.0).snappedf(0.1), (m.rig.chest_at * 1000.0).snappedf(0.1)])
		for i in 2: _foot(i)
		for i in 2:
			_hinge("upperarm", "forearm", "hand", i, 1.0)
			_hinge("thigh", "shin", "foot", i, -1.0)
		for b: String in WATCH:
			var x := _bone(b)
			var old: Array = _was.get(b, [])
			if not old.is_empty():
				var turn := rad_to_deg((old[0] as Quaternion).angle_to(x.basis.get_rotation_quaternion()))
				var way: Vector3 = x.origin - old[1]
				var c: Array = _change.get(b, [turn, turn, way])
				if c[1] > 1.2 and c[1] > 2.5 * maxf(c[0], turn) + 0.6: _pop("%s turned %.1f degrees in one picture (%.1f before, %.1f after)" % [b, c[1], c[0], turn])
				if ENDS.has(b) and way.distance_to(c[2]) > 0.0045: _pop("%s changed its speed by %.1f m/s" % [b, way.distance_to(c[2]) * 60.0 * t.per])
				_change[b] = [c[1], turn, way]
			_was[b] = [x.basis.get_rotation_quaternion(), x.origin]

	func _pop(what: String) -> void: pops.append("picture %d (%s u %.2f %.2f, v %.2f): %s" % [n, m.posture, m.feet.u[0] if m.feet.state[0] == 1 else -1.0, m.feet.u[1] if m.feet.state[1] == 1 else -1.0, h.speed, what])

	## A foot that stands: the ball of the foot stays where it is, or the round heel rolls without slipping.
	func _foot(i: int) -> void:
		var s := "_l" if i == 0 else "_r"
		var x := _bone("foot" + s)
		var toe := _bone("toes" + s).origin
		var tilt: float = m.feet._pitch[i]
		if m.feet.state[i] == HumanMotionFeet.STEP or m.posture == &"lie" or m.shape[HumanMotionPoses.KNEE].z < 0.999:
			if _first[i] != Vector3.INF or _heel[i] != Vector3.INF: steps += 1
			_first[i] = Vector3.INF
			_heel[i] = Vector3.INF
			return
		short = maxf(short, m._inv.basis.get_scale().x * (m.rig.ankle[i].distance_to(m.feet.place[i])))
		if tilt > 0.012:
			var heel := x * (HumanMotionFeet.HEEL - HumanMotionFeet.ANKLE)
			var ahead := -Vector3(x.basis.z.x, 0, x.basis.z.z).normalized()
			if _heel[i] == Vector3.INF: _slip[i] = 0.0
			else:
				var d: Vector3 = heel - _heel[i] - ahead * (0.036 * (_tilt[i] - tilt))
				_slip[i] += d.length()
				slide = maxf(slide, _slip[i])
			_heel[i] = heel
			_tilt[i] = tilt
			_first[i] = Vector3.INF
			return
		_heel[i] = Vector3.INF
		if _first[i] == Vector3.INF: _first[i] = toe
		slide = maxf(slide, toe.distance_to(_first[i]))
		deep = maxf(deep, 0.024 - toe.y)

	func _hinge(a: String, b: String, c: String, i: int, way: float) -> void:
		var s := "_l" if i == 0 else "_r"
		var p := _bone(b + s).origin
		var d1 := (p - _bone(a + s).origin).normalized()
		var d2 := (_bone(c + s).origin - p).normalized()
		var rest: Basis = m.rig._fix[i][0 if way > 0.0 else 3].inverse()
		var hinge := _bone(a + s).basis * rest.x
		var bent := rad_to_deg(atan2(d1.cross(d2).dot(hinge) * way, d1.dot(d2)))
		var aside := rad_to_deg(absf(asin(clampf(d2.dot(hinge), -1.0, 1.0))))
		var bad := maxf(-bent, aside)
		if bad > wrong:
			wrong = bad
			wrong_at = "%s%s picture %d" % [b, s, n]

	func tell(ok := true, more := "") -> void:
		t.expect(slide < 0.01 and deep < 0.006 and short < 0.01, "%s: standing feet slide %.1f mm at most, %.1f mm into the floor, legs too short by %.1f mm, %d steps" % [part, slide * 1000.0, deep * 1000.0, short * 1000.0, steps])
		t.expect(wrong < 2.0 and pops.is_empty(), "%s: %d jumps, no joint bends the wrong way (%.1f degrees, %s)" % [part, pops.size(), wrong, wrong_at])
		for p in pops.slice(0, int(World.arg("pops", "5"))): print("          ", p)
		if more != "": t.expect(ok, "%s: %s" % [part, more])


# --- the place ---

func _stage() -> void:
	(load("res://tests/t_cat_studio.gd") as GDScript).call("studio", World.stage)
	_box(Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), &"wood", false)
	var lines := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	lines.mesh = plane
	lines.position.y = 0.0006
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial;
render_mode blend_mix, unshaded, shadows_disabled;
varying vec3 w;
void vertex() { w = VERTEX; }
float line(vec2 p, float every, float wide) {
	vec2 g = abs(fract(p / every - 0.5) - 0.5) * every;
	vec2 f = fwidth(p);
	vec2 l = smoothstep(vec2(wide) + f, vec2(wide), g);
	return max(l.x, l.y);
}
void fragment() {
	ALBEDO = vec3(0.02);
	ALPHA = max(line(w.xz, 0.1, 0.0006) * 0.22, line(w.xz, 0.5, 0.0014) * 0.5);
}"
	lines.material_override = mat
	World.stage.add_child(lines)


func _ball(at: Vector3) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.025
	s.height = 0.05
	b.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.2, 0.1)
	b.material_override = mat
	b.position = at
	World.stage.add_child(b)
	return b


func _box(size: Vector3, at: Vector3, surf: StringName, seen := true) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = World.L_WORLD
	b.collision_mask = 0
	b.set_meta("surf", surf)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	if seen:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.42, 0.38)
		mat.roughness = 0.9
		mi.material_override = mat
		b.add_child(mi)
	b.position = at
	World.stage.add_child(b)
	return b

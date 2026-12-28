extends "res://tests/under_bench.gd"
## The records of the Under.
## --only=stand (a sitting cat stays on its spot), spin (running makes them fast, they run on, all three together), fling (the cat is thrown off), dice (they leave the rim too), arms, coins, blow, home, cost (QUIET=1, on the computer with the good card), look film (pictures)

var v: Node
var cat: Cat
var tricks: Array = []


func go() -> void:
	await there([&"vinyl"])
	v = under.part(&"vinyl")
	cat = World.cat
	if not expect(v != null, "the records are there"): return
	Bus.trick.connect(func(id: StringName, words: String, points: int, _at: Vector3) -> void: tricks.append([id, words, points]))
	var many := 0
	for id: StringName in [&"stand", &"spin", &"fling", &"dice", &"arms", &"coins", &"blow", &"home"]:
		if not wants(id): continue
		if many > 0:          # a visit of its own: the part before leaves the records turning and coins lying elsewhere
			await home()
			await there()
		many += 1
		await call("_" + id)
	if World.arg("only").contains("cost"): await _cost()
	if World.arg("only").contains("look"): await _look()          # they need a window
	expect(cat.rescues == 0, "the cat was never lost")


# --- helpers ---

func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


## Puts the cat on a record, r metres from the middle, on the side where the angle is a (degrees, 0 = east).
func put_on(i: int, r: float, a := 0.0) -> void:
	cat.driver = Callable()
	cat.teleport(v.records[i].global_position + Vector3(cos(deg_to_rad(a)) * r, 0.03, -sin(deg_to_rad(a)) * r))
	await ticks(12)


## The cat runs against the turn and steers a little, so that it stays r metres from the middle, as a player does.
func run_wheel(i: int, r: float, zoom: bool) -> void:
	cat.zooming = zoom
	cat.zoom_left = 99.0
	cat.driver = func(c: Cat) -> void:
		var p: Node3D = v.records[i]
		var out := c.global_position - p.global_position
		out.y = 0.0
		var against := Vector3(out.z, 0.0, -out.x).normalized() * -signf(v.records[i].speed)
		c.wish = (against - out.normalized() * clampf((out.length() - r) * 1.2, -0.7, 0.7)).normalized()
		c.running = true


func stop_running() -> void:
	cat.driver = Callable()
	cat.zooming = false


func has(id: StringName) -> Array: return tricks.filter(func(t: Array) -> bool: return t[0] == id)


# --- parts ---

func _stand() -> void:
	for row: Array in [[0, 3.6, 5.0], [0, 1.8, 40.0], [1, 2.6, 25.0], [2, 1.5, 30.0]]:
		v.speed = row[2] * TAU / 60.0 / absf(v.records[row[0]].gear)
		await put_on(row[0], row[1], 200.0)
		await ticks(30)
		var p: Node3D = v.records[row[0]]
		var first := p.to_local(cat.global_position)
		var worst := 0.0
		var shake := 0.0
		var last := first
		var turned := 0.0
		var a: float = v.records[row[0]].angle
		for i in 1200 if row[0] == 0 and row[1] > 3.0 else 420:
			v.speed = row[2] * TAU / 60.0 / absf(v.records[row[0]].gear)
			await get_tree().physics_frame
			var now := p.to_local(cat.global_position)
			worst = maxf(worst, now.distance_to(first))
			shake = maxf(shake, now.distance_to(last))
			last = now
			turned += absf(angle_difference(a, v.records[row[0]].angle))
			a = v.records[row[0]].angle
		expect(worst < 0.02, "record %d, %.1f m from the middle, %.0f turns a minute: the spot of the cat moved %.1f mm in %.1f turns, at most %.2f mm in a tick" % [row[0] + 1, row[1], row[2], worst * 1000.0, turned / TAU, shake * 1000.0])


func _spin() -> void:
	await put_on(0, 3.0, 180.0)
	print("  at first %.1f turns a minute" % v.turns(0))
	run_wheel(0, 3.0, false)
	await ticks(240)
	print("  4 s of running, 3 m from the middle: %.1f, the cat is %.2f m from it" % [v.turns(0), v.records[0].from_middle(cat.global_position)])
	expect(v.turns(0) > 12.0, "running makes the record fast")
	var from := cat.global_position
	run_wheel(0, 1.45, true)
	var t := 0
	while v.turns(0) < 45.0 and t < 600:
		await get_tree().physics_frame
		t += 1
	print("  %.1f s with zoomies near the label: %.1f, the cat has moved %.1f m in the hall, %.2f m from the middle" % [t / 60.0, v.turns(0), cat.global_position.distance_to(from), v.records[0].from_middle(cat.global_position)])
	expect(v.turns(0) >= 45.0, "45 turns a minute")
	expect(v.turns(1) > v.turns(0) * 1.2 and v.turns(2) > v.turns(1) * 1.2 and v.records[1].speed * v.records[0].speed < 0.0, "the others turn faster: %.0f and %.0f" % [v.turns(1), v.turns(2)])
	run_wheel(0, 0.75, true)
	await ticks(300)
	print("  as near to the middle as it can: %.1f" % v.turns(0))
	stop_running()
	await ticks(300)
	print("  5 s later: %.1f, cat %.2f m from the middle, mode %d" % [v.turns(0), v.records[0].from_middle(cat.global_position), cat.mode])
	expect(v.turns(0) > 20.0, "it keeps turning")
	expect(has(&"vinyl_spin").size() >= 2, "33 and 45 are paid: %s" % [tricks])


func _fling() -> void:
	for turns: float in [45.0, 70.0]:
		tricks.clear()
		await put_on(0, 3.9, 100.0)
		v.dancer.flown = 0.0
		var most := 0.0
		var t := 0
		while v.dancer.flown == 0.0 and t < 480:
			v.speed = move_toward(v.speed, turns * TAU / 60.0, 0.08)
			await get_tree().physics_frame
			if cat.mode == Cat.Mode.FALL: most = maxf(most, Vector3(cat.velocity.x, 0, cat.velocity.z).length())
			t += 1
		print("  %.0f turns: %.1f s until it lies elsewhere, %.1f m far, %.1f m/s, %s" % [turns, t / 60.0, v.dancer.flown, most, tricks])
		expect(v.dancer.flown > 2.0 and most > 4.0 and most < 11.2, "the cat is thrown off")


func _dice() -> void:
	var dice: Array[Prop] = []
	for i in 6: dice.append(Props.make(&"dice", Kit.put(28.5 + cos(i) * (2.4 + i * 0.3), 1.13, 14.5 + sin(i) * (2.4 + i * 0.3)), {}))
	await ticks(90)
	var still := 0
	for d in dice: if v.records[0].is_over(d.global_position): still += 1
	expect(still == 6, "slow, all six dice stay (%d)" % still)
	var best := {}
	for i in 420:
		v.speed = move_toward(v.speed, 60.0 * TAU / 60.0, 0.05)
		await get_tree().physics_frame
		for d in dice: if v.records[0].from_middle(d.global_position) > 4.5: best[d] = maxf(best.get(d, 0.0), d.linear_velocity.length())
	print("  they leave the rim with %s m/s" % [best.values().map(func(x: float) -> float: return snappedf(x, 0.1))])
	expect(best.size() == 6 and (best.values().min() as float) > 4.0 and (best.values().max() as float) < 10.0, "all dice leave the rim with more than 4 m/s")


func _arms() -> void:
	var a: Node3D = v.arms[0]
	# beside the head, with the nose to it, and a paw as a player gives it
	var head: Vector3 = a.needle()
	await put_on(0, 2.0, 180.0)
	var die := Props.make(&"dice", Kit.put(27.5, 1.13, 13.5), {})
	await ticks(20)
	var out: Vector3 = head - v.records[0].global_position
	out.y = 0.0
	var to: Vector3 = head - (v.records[0].global_position + out.normalized() * 4.02)
	cat.teleport(v.records[0].global_position + out.normalized().rotated(Vector3.UP, -0.05) * 4.02 + Vector3.UP * 0.02, atan2(-to.x, -to.z))
	await ticks(3)
	var top := 0.0
	await press("paw", 0.08)
	for i in 90:
		await get_tree().physics_frame
		top = maxf(top, die.global_position.y)
	if not v.needle(0): print("  state %d, cat mode %d, %s, busy %s" % [a.state, cat.mode, a.to_local(cat.global_position), cat.is_busy()])
	if not v.needle(0): print("  the paw was %.2f m from the needle and did not reach it" % to.length())
	expect(v.needle(0), "a swat puts the needle down")
	expect(has(&"needle_drop").size() >= 1 and top > 1.25, "scratch: it is paid, and a die on the record jumps up to %.2f" % top)
	if not v.needle(0): a.shove(a.needle(), Vector3.UP)
	var t := 0
	while a.state != 3 and t < 1500:
		v.speed = 30.0 * TAU / 60.0
		await get_tree().physics_frame
		t += 1
	print("  the arm is at the end after %.1f s" % (t / 60.0))
	var tail: Vector3 = a.global_transform * Vector3(0, 0, a._tail)
	expect(v.records[1].from_middle(tail) < 3.4 and tail.y > 2.36 and tail.y < 2.6, "its tail lies %.2f m over the second record, %.2f m high" % [3.6 - v.records[1].from_middle(tail), tail.y])
	v.speed = 5.0 * TAU / 60.0
	cat.teleport(a.global_transform * Vector3(0, 0.03, -3.4), 0.0)
	cat.driver = func(c: Cat) -> void: c.wish = Vector3(tail.x - c.global_position.x, 0, tail.z - c.global_position.z).normalized()
	t = 0
	while v.dancer.on != v.records[1] and t < 600:
		await get_tree().physics_frame
		t += 1
	stop_running()
	expect(v.dancer.on == v.records[1], "the cat walks over it to the second record in %.1f s (it is at %s)" % [t / 60.0, cat.global_position])


func _coins() -> void:
	var c: Node3D = v.coins
	print("  %d coins lie, %d of them are loose" % [c.lying, c.places.size()])
	var mesh := (c.get_node("LooseCoins") as MultiMeshInstance3D).multimesh.mesh as ArrayMesh
	var faces := mesh.get_faces()
	var empty := 0
	var area := Vector2.ZERO
	for i in range(0, faces.size(), 3):
		var normal := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i])
		if normal.is_zero_approx(): empty += 1
		area[int(normal.y < 0.0)] += absf(normal.y) * 0.5
	var footprint: float = PI * c.R * c.R
	expect(empty == 0 and minf(area.x, area.y) > footprint * 0.97,
		"both coin faces cover the rim, %d empty triangles in %d, %d vertices" % [empty, faces.size() / 3, mesh.surface_get_array_len(0)])
	var loose := {}
	for original: Transform3D in c._first:
		loose[Vector2(original.origin.x, original.origin.z)] = true
	var copies := 0
	var total := 0
	var span := Vector2.ZERO
	for patch: MultiMeshInstance3D in c.find_children("Coins*", "MultiMeshInstance3D", false, false):
		var pile := patch.multimesh
		var bounds := pile.get_aabb().size
		span = span.max(Vector2(bounds.x, bounds.z))
		total += pile.instance_count
		for j in pile.instance_count:
			var centre := pile.get_instance_transform(j).origin
			if loose.has(Vector2(centre.x, centre.z)): copies += 1
	expect(total == 3700 and total + loose.size() == c.lying and span.x < 6.0 and span.y < 6.0,
		"%d fixed coins, largest patch spans %.2f by %.2f m" % [total, span.x, span.y])
	expect(loose.size() == c.LOOSE and copies == 0, "%d loose coins have %d fixed copies below them" % [loose.size(), copies])
	# through the thickest heap of loose ones, at a run
	var best := 0
	var most := 0
	for i in c.places.size():
		var n := 0
		for j in c.places.size(): if (c.places[i] as Transform3D).origin.distance_to(c.places[j].origin) < 1.2: n += 1
		if n > most:
			most = n
			best = i
	var to: Vector3 = c.places[best].origin
	var from := to + Vector3(-2.2 if to.x > 34.0 else 2.2, 0.35, 0.3)
	cat.teleport(from, 0.0)
	await ticks(30)
	var was: Array = c.places.duplicate()
	cat.driver = func(k: Cat) -> void:
		k.wish = Vector3(to.x - from.x, 0, to.z - from.z).normalized()
		k.running = true
	var awake := 0
	for i in 80:
		await get_tree().physics_frame
		awake = maxi(awake, c.awake().size())
	stop_running()
	await ticks(240)
	var moved := 0
	var deep := 0
	for i in was.size():
		if (was[i] as Transform3D).origin.distance_to(c.places[i].origin) > 0.1: moved += 1
		if c.places[i].origin.y < 0.45: deep += 1
	expect(awake >= 3 and awake <= c.POOL and moved >= 3, "running through them: %d were awake, %d lie elsewhere now, %d still move" % [awake, moved, c.awake().size()])
	expect(deep == 0, "none fell through the floor")
	expect(cat.global_position.y > 0.45, "the cat walks on the coins")


func _blow() -> void:
	v.speed = v.IDLE
	await ticks(5)
	# along the south rim of the large one, then the other way
	var at: Vector3 = v.records[0].global_position + Vector3(-1.5, 0.2, 3.5)
	for way: float in [1.0, -1.0]:
		v.speed = v.IDLE
		get_tree().call_group(&"under_blow", &"blown", at, Vector3(way, 0, 0), 1.0)
		await ticks(5)
		expect(signf(v.records[0].speed) == way and v.turns(0) > 15.0, "a full nose along the rim, way %+.0f: %.0f turns a minute, to the %s" % [way, v.turns(0), "left" if v.records[0].speed > 0.0 else "right"])
	v.speed = v.IDLE
	get_tree().call_group(&"under_blow", &"blown", Vector3(24, 2.6, 0), Vector3(1, 0, 0), 1.0)
	await ticks(5)
	expect(v.turns(0) < 4.0, "from the overlook it does not reach them")


func _home() -> void:
	await put_on(0, 3.9, 30.0)
	v.arms[0].shove(v.arms[0].needle(), Vector3.ZERO)
	for i in 240:
		v.speed = move_toward(v.speed, 46.0 * TAU / 60.0, 0.1)
		await get_tree().physics_frame
		if v.dancer.slides: break
	print("  it slides: %s, slick %.2f" % [v.dancer.slides, cat.slick])
	await home()
	expect(cat.slick == 0.0 and cat.platform_on_leave == CharacterBody3D.PLATFORM_ON_LEAVE_ADD_VELOCITY and cat.global_position.x < 14.0, "nothing of the records stays on the cat at home")
	expect(not v.can_process(), "the records sleep")
	await there()
	await ticks(20)
	var away := 0
	for row: Array in v._things: if (row[0] as Node3D).global_position.distance_to(row[1].origin) > 1.5: away += 1
	expect(v.turns(0) < 4.0 and v.arms[0].state == 0 and away == 0, "at the next visit everything is in its place")


## With QUIET=1 on the computer with the good card.
func _cost() -> void:
	await put_on(0, 1.8, 200.0)
	run_wheel(0, 1.8, true)
	await ticks(60)
	var usec := 0
	var worst := 0
	for i in 240:
		await get_tree().physics_frame
		usec += v.cost_usec
		worst = maxi(worst, v.cost_usec)
	print("  the scripts of the records: %.3f ms in the middle, %.3f ms at most" % [usec / 240000.0, worst / 1000.0])
	expect(usec / 240000.0 < 0.5, "below half a millisecond")
	look(Vector3(24.6, 3.3, 9.6), Vector3(35.0, 1.6, 16.5), 62.0)
	await wait(30)
	await perf("all three records, 2 m above the shore", 4.0)
	game_view()
	await wait(30)
	await perf("the cat runs on the large one", 4.0)
	stop_running()


# --- pictures ---

const VIEWS := {
	"a": [Vector3(24.6, 3.3, 9.6), Vector3(35.0, 1.6, 16.5), 62.0],               # all of it, from the way
	"b": [Vector3(27.0, 1.42, 17.6), Vector3(31.5, 1.2, 12.6), 60.0],             # as the cat stands on the large one
	"c": [Vector3(28.9, 2.5, 16.9), Vector3(28.5, 1.1, 14.6), 50.0],              # the label
	"d": [Vector3(33.4, 1.35, 13.4), Vector3(36.6, 1.7, 18.6), 58.0],             # below the second one, the cords
	"e": [Vector3(43.8, 5.6, 21.5), Vector3(33.0, 1.6, 14.5), 62.0],              # from the other end
	"f": [Vector3(23.0, 8.5, 6.5), Vector3(34.5, 1.0, 16.5), 55.0],                # from high up
	"g": [Vector3(24.6, 0.95, 18.2), Vector3(29.0, 0.55, 20.5), 60.0],            # the sea of coins, from the height of the cat
	"h": [Vector3(31.2, 1.75, 17.9), Vector3(32.0, 1.35, 14.6), 60.0],            # the head of the arm
	"i": [Vector3(26.6, 0.86, 19.3), Vector3(27.1, 0.50, 20.0), 50.0]}            # coins, close


func _look() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	v.speed = 20.0 * TAU / 60.0
	v.arms[0].shove(v.arms[0].needle(), Vector3.UP)
	await put_on(0, 2.6, 150.0)
	if World.arg("bearings") != "": await _bearings()
	var list: Array = []
	for k: String in World.arg("views", "abcdefgh"): list.append(VIEWS[k])
	await sheet("under/vinyl_sheet", list, 2, 960)
	game_view()
	await wait(40)
	await snap("under/vinyl_game")


## The hub and record share their yaw. In the hub's frame the low
## and high points of a full revolution are both present at once.
func _bearings() -> void:
	for i in v.records.size():
		var disc: Node3D = v.records[i]
		var foot: Node3D = v.feet[i]
		var pad := disc.get_node(^"Mat") as MeshInstance3D
		var hub := foot.get_node(^"Turns" if i == 0 else ^"Ends") as MeshInstance3D
		var below := disc.global_transform.affine_inverse() * hub.global_transform
		var vinyl := (disc.get_node(^"Looks") as MeshInstance3D).mesh
		var low := vinyl.get_aabb().position.y
		var high := -INF
		for j in hub.mesh.get_surface_count():
			var points: PackedVector3Array = hub.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
			for point in points: high = maxf(high, (below * point).y)
		var gap := low - high
		var mat_to_hub := below.affine_inverse()
		var base := pad.mesh.get_aabb().position.y
		var far := -INF
		var rim: PackedVector3Array = pad.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in rim:
			if p.y < base + 0.0001: far = maxf(far, (mat_to_hub * p).y)
		var overlap := hub.mesh.get_aabb().end.y - far
		expect(gap > 0.0 and overlap > 0.0 and pad.mesh.get_aabb().end.y >= low,
			"record %d, %.1f mm clear of the rigid support, mat seated by %.1f mm or more" % [i + 1, gap * 1000.0, overlap * 1000.0])
	await sheet("under/bearings", [
		[Vector3(34.65, 2.14, 18.11), Vector3(36.5, 2.16, 19.5), 32.0],
		[Vector3(36.91, 1.21, 21.74), Vector3(36.63, 1.89, 20.61), 52.0],
		[Vector3(41.24, 3.47, 12.58), Vector3(43.0, 3.42, 13.0), 36.0],
		[Vector3(28.1, 0.93, 19.5), Vector3(28.5, 0.89, 18.1), 40.0]
	], 2, 800, 12)
	# The tack sits at the UV join. Stop only for these macro shots.
	v.set_physics_process(false)
	var views := []
	for i in [1, 2]:
		var foot: Node3D = v.feet[i]
		var spool := foot.get_node(^"Turns") as MeshInstance3D
		var around: float = spool.mesh.surface_get_material(0).get_shader_parameter("around")
		var uv: PackedVector2Array = spool.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var length := 0.0
		for st in uv: length = maxf(length, st.x)
		expect(absf(length - around) < 0.0001, "the winding on reel %d spans one full turn" % (i + 1))
		var r := around / TAU
		var high := (foot.get_node(^"Ends") as MeshInstance3D).mesh.get_aabb().end.y - 0.031
		views.append([foot.to_global(Vector3(r + 0.73, high - 0.52, 0.12)),
			foot.to_global(Vector3(r, high - 0.32, 0)), 44.0])
	await sheet("under/winding", views, 2, 750, 12)
	v.set_physics_process(true)

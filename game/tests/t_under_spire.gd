extends "res://tests/under_bench.gd"
## The spire and its bridge. --only=bridge,climb,crown,things,room  --speed=walk,run,hurry for climb. film with WIN=1, --view=far,near ..

const Pile := preload("res://src/under/spire/pile.gd")
const VIEWS := {
	"guide": [Vector3(33.27, 4.73, 1.055), Vector3(35.42, 4.75, 0.435), 42.0],
	"cup": [Vector3(33.00, 3.67, 0.52), Vector3(35.47, 3.60, 0.201), 43.0],
	"nap": [Vector3(33.19, 6.14, 0.69), Vector3(35.34, 6.20, 0.25), 44.0],
	"jacket": [Vector3(39.82, 10.62, 3.36), Vector3(38.89, 9.28, 1.49), 57.0],
	"opening": [Vector3(40.55, 9.34, 2.29), Vector3(39.93, 9.15, 1.72), 43.0],
	"edgeprint": [Vector3(39.26, 9.32, 3.40), Vector3(39.13, 9.23, 2.73), 45.0],
	"landing": [Vector3(38.24, 9.62, 2.63), Vector3(39.47, 9.18, 1.41), 61.0],
	"lead": [Vector3(35.41, 11.67, -4.01), Vector3(35.91, 11.53, -3.39), 53.0],
	"paint": [Vector3(35.28, 11.53, -2.70), Vector3(35.95, 11.52, -2.04), 52.0],
	"rubber": [Vector3(32.97, 2.29, 0.53), Vector3(32.62, 2.61, 0.10), 48.0],
	"measure": [Vector3(39.71, 10.74, -2.78), Vector3(37.91, 10.25, -1.25), 67.0],
	"fold": [Vector3(38.53, 11.56, -1.84), Vector3(37.82, 11.35, -1.31), 51.0],
	"bearing": [Vector3(36.38, 11.53, -4.62), Vector3(36.38, 11.55, -2.43), 38.0],
	"end": [Vector3(41.18, 10.66, -0.05), Vector3(40.55, 10.31, -0.21), 55.0],
	"scale": [Vector3(40.56, 10.79, 0.38), Vector3(39.95, 10.31, -0.42), 50.0],
	"pins": [Vector3(34.78, 14.78, 2.68), Vector3(35.75, 14.74, 1.88), 48.0],
	"felt": [Vector3(35.33, 15.48, 2.37), Vector3(35.75, 14.99, 1.88), 52.0],
	"tassel": [Vector3(34.81, 17.96, 1.96), Vector3(35.296, 17.80, 1.337), 42.5],
	"cord": [Vector3(35.90, 18.25, 1.36), Vector3(36.25, 18.01, 0.905), 43.0],
	"pages": [Vector3(37.80, 12.98, 0.76), Vector3(37.20, 13.06, 0.70), 54.0],
	"lid": [Vector3(37.31, 13.43, -2.89), Vector3(36.63, 12.96, -2.58), 51.0],
	"moon": [Vector3(36.54, 13.93, -2.93), Vector3(36.40, 12.95, -2.55), 49.0],
	"enamel": [Vector3(36.64, 13.20, -3.11), Vector3(36.40, 12.95, -2.55), 46.0],
	"lamp": [Vector3(33.64, 1.74, 0.40), Vector3(32.895, 1.87, 0.584), 42.0],
	"eye": [Vector3(33.42, 2.06, -0.26), Vector3(32.876, 2.39, -0.478), 58.0],
	"cotton": [Vector3(30.66, 0.94, 2.17), Vector3(31.69, 1.08, 1.78), 54.0],
	"ply": [Vector3(31.12, 0.97, 2.10), Vector3(31.67, 0.96, 1.78), 43.0],
	"draughts": [Vector3(35.47, 8.23, -1.96), Vector3(34.98, 8.24, -1.62), 40.0],
	"far": [Vector3(21.6, 3.35, 0.35), Vector3(33.0, 8.2, 0.0), 72.0], "south": [Vector3(38.5, 7.5, 15.0), Vector3(36.4, 8.6, 0.0), 68.0], "east": [Vector3(50.0, 8.0, -4.0), Vector3(36.4, 9.0, 0.0), 68.0], "north": [Vector3(33.0, 6.5, -15.0), Vector3(36.4, 8.8, 0.0), 68.0],
	"plinth": [Vector3(29.6, 0.85, 4.6), Vector3(34.4, 2.0, 1.6), 62.0], "books": [Vector3(33.4, 3.5, 2.2), Vector3(36.4, 5.2, 0.2), 62.0], "room": [Vector3(33.6, 0.9, 1.6), Vector3(37.4, 1.5, -0.9), 78.0],
	"passage": [Vector3(35.4, 8.32, -2.7), Vector3(35.4, 8.22, 1.0), 62.0], "ruler": [Vector3(40.9, 10.9, 1.6), Vector3(37.6, 10.9, -0.6), 62.0], "tin": [Vector3(38.4, 13.2, -3.4), Vector3(35.6, 13.0, -0.9), 62.0], "last": [Vector3(35.2, 14.8, 3.0), Vector3(36.1, 16.7, 0.0), 78.0],
	"crown": [Vector3(33.9, 19.0, 1.6), Vector3(36.1, 18.0, 0.0), 58.0], "close": [Vector3(34.6, 5.0, 1.0), Vector3(35.6, 5.35, 0.6), 50.0], "bridge": [Vector3(24.9, 2.75, 0.5), Vector3(28.5, 2.5, 0.0), 65.0], "bell": [Vector3(39.4, 4.2, 1.4), Vector3(40.6, 3.4, -0.5), 60.0], "pan": [Vector3(33.2, 4.1, 5.1), Vector3(35.2, 3.3, 3.6), 60.0], "cans": [Vector3(38.2, 1.2, -9.2), Vector3(36.6, 1.6, -6.0), 62.0], "edge": [Vector3(33.4, 9.2, 3.9), Vector3(35.8, 8.3, 2.2), 60.0], "side": [Vector3(28.0, 1.2, 4.2), Vector3(28.4, 2.3, 0.0), 65.0]}

## The way up: where the paws go next, and how. walk, jump, crawl (walk below a low roof), climb (up the cloth until the edge)
const WAY: Array[Array] = [
	["walk", Vector3(25.2, 2.4, 0.0)], ["walk", Vector3(28.1, 2.4, 0.0)], ["walk", Vector3(30.9, 3.2, 0.0)], ["walk", Vector3(33.2, 3.2, 2.3)], ["walk", Vector3(34.4, 3.2, 2.6)], ["jump", Vector3(35.3, 3.98, 2.5)], ["walk", Vector3(36.5, 3.98, 2.4)],
	["jump", Vector3(38.4, 5.0, 2.5)], ["walk", Vector3(38.7, 5.0, 2.0)], ["jump", Vector3(38.7, 5.9, 0.8)], ["walk", Vector3(39.3, 5.9, -0.3)], ["walk", Vector3(38.42, 7.2, -2.7)], ["walk", Vector3(37.9, 7.2, -3.5)], ["jump", Vector3(37.0, 8.1, -2.6)],
	["walk", Vector3(35.5, 8.1, -2.6)], ["walk", Vector3(35.5, 8.1, 0.0)], ["walk", Vector3(35.5, 8.1, 2.05)], ["walk", Vector3(36.4, 8.1, 2.15)], ["jump", Vector3(37.9, 9.3, 1.8)], ["walk", Vector3(39.1, 9.22, 1.0)], ["jump", Vector3(39.2, 10.3, -0.3)], ["walk", Vector3(38.75, 10.3, -0.35)],
	["climb", Vector3(37.9, 12.66, -0.35)], ["walk", Vector3(37.0, 12.66, -1.45)], ["jump", Vector3(36.4, 12.96, -2.4)], ["walk", Vector3(36.1, 12.96, -2.5)], ["jump", Vector3(34.7, 13.88, -0.9)], ["jump", Vector3(35.2, 14.4, 1.3)]]


func go() -> void:
	for id: StringName in [&"bridge", &"climb", &"crown", &"things", &"room"]: if wants(id): await call("_" + id)
	if World.arg("only").contains("probe"): await _probe()
	if World.arg("only").contains("film"): await _film()
	if World.arg("only").contains("play"): await _play()
	if World.arg("only").contains("cost"): await _cost()          # QUIET=1, on the computer with the good card


# --- a player with a plan ---

func _aim(at: Vector3) -> void:
	var cat := World.cat as Cat
	var to := at - cat.view_from()
	var flat := at - cat.global_position
	cat.camera.yaw = atan2(-flat.x, -flat.z)
	cat.camera.pitch = clampf(-asin(clampf(to.normalized().y, -1.0, 1.0)) - CatCamera.OVER, -1.0, 0.9)


func _walk(to: Vector3, run: bool, limit := 9.0) -> bool:
	var cat := World.cat as Cat
	var t := 0.0
	hold("forward")
	if run: hold("run")
	while t < limit:
		_aim(to + Vector3(0, 0.1, 0))
		var d := to - cat.global_position
		if Vector2(d.x, d.z).length() < 0.16 and absf(d.y) < 0.35: break
		if run and Vector2(d.x, d.z).length() < 0.9: release("run")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	release("forward")
	release("run")
	return t < limit


func _jump(to: Vector3, wait_: float) -> bool:
	var cat := World.cat as Cat
	for tries in 4:
		_aim(to + Vector3(0, 0.05, 0))
		await secs(wait_)
		_aim(to + Vector3(0, 0.05, 0))
		await press("jump", 0.1)
		await secs(0.25)
		for i in 150:
			if cat.mode == Cat.Mode.GROUND and cat.is_on_floor(): break
			await get_tree().physics_frame
		if absf(cat.global_position.y - to.y) < 0.25: return true
		print("  jump to %s ended at %s, the finder had %s" % [to, cat.global_position, cat.finder.spot.at if cat.finder.spot else "nothing"])
		if cat.global_position.y < to.y - 2.2: return false
	return false


func _climb_up(to: Vector3) -> bool:
	var cat := World.cat as Cat
	_aim(to - Vector3(0, 1.2, 0))
	await secs(0.3)
	await press("jump", 0.1)
	await secs(0.4)
	if cat.mode != Cat.Mode.CLIMB: print("  it does not hold on to the cloth: mode %s at %s" % [cat.mode, cat.global_position])
	hold("forward")
	var t := 0.0
	while t < 8.0 and not (cat.mode == Cat.Mode.GROUND and cat.global_position.y > to.y - 0.2):
		_aim(to)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	release("forward")
	return absf(cat.global_position.y - to.y) < 0.25


## Goes the whole way. pace: walk, run, hurry (runs and does not wait before a jump). Returns the step where it ended, WAY.size() when it is up.
func _go_up(pace: String, from := 0) -> int:
	var cat := World.cat as Cat
	for i in range(from, WAY.size()):
		var to: Vector3 = WAY[i][1]
		var ok := false
		match WAY[i][0]:
			"walk": ok = await _walk(to, pace != "walk")
			"jump": ok = await _jump(to, 0.05 if pace == "hurry" else 0.35)
			"climb": ok = await _climb_up(to)
		if not ok:
			print("  %s: step %d, %s to %s ended at %s, mode %s" % [pace, i, WAY[i][0], to, cat.global_position, cat.mode])
			return i
	return WAY.size()


func _climb() -> void:
	await there([&"spire"])
	var cat := World.cat as Cat
	for pace: String in ["walk", "run", "hurry"]:
		if World.args.has("speed") and not World.arg("speed").split(",").has(pace): continue
		cat.teleport(Under.HERE, Under.EAST)
		await wait(10)
		var rescues := cat.rescues
		var t0 := Engine.get_physics_frames()
		var end := await _go_up(pace)
		expect(end == WAY.size(), "%s: from the cushion to the last step, %d of %d places, %.0f s" % [pace, end, WAY.size(), (Engine.get_physics_frames() - t0) / 60.0])
		expect(cat.rescues == rescues, "%s: the cat was never rescued" % pace)


## --only=probe: each step from the place before it, so that one start tells everything that is wrong.
func _probe() -> void:
	await there([&"spire"])
	var cat := World.cat as Cat
	var bad := 0
	for i in range(1, WAY.size()):
		cat.teleport((WAY[i - 1][1] as Vector3) + Vector3(0, 0.03, 0), 0.0)
		await secs(0.3)
		var to: Vector3 = WAY[i][1]
		var ok := false
		match WAY[i][0]:
			"walk": ok = await _walk(to, false, 5.0)
			"jump": ok = await _jump(to, 0.35)
			"climb": ok = await _climb_up(to)
		if not ok:
			bad += 1
			print("  step %d, %s to %s ended at %s, mode %s, floor %s" % [i, WAY[i][0], to, cat.global_position, cat.mode, cat.floor_body])
	expect(bad == 0, "%d of %d steps work alone" % [WAY.size() - 1 - bad, WAY.size() - 1])


func _check_heap() -> void:
	var zone: Node3D = under.zone(&"spire")
	var heap := zone.get_node(^"Heap") as MeshInstance3D
	var shade := zone.get_node(^"HeapShade") as MeshInstance3D
	expect(heap.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and
		shade.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
		"only the silhouette casts the tower shadow")
	var full := heap.get_aabb()
	var outline := shade.get_aabb()
	expect(full.grow(0.05).encloses(outline) and outline.grow(0.05).encloses(full),
		"the silhouette reaches the floor, crown and edges of the tower")
	var detailed := heap.mesh as ArrayMesh
	var simple := shade.mesh as ArrayMesh
	var count := 0
	for i in detailed.get_surface_count(): count += detailed.surface_get_array_index_len(i) / 3
	var shadow_count := simple.surface_get_array_index_len(0) / 3
	expect(simple.get_surface_count() == 1 and shadow_count > 0 and shadow_count < count / 2,
		"one opaque surface for the tower shadows, %d triangles for %d visible" % [shadow_count, count])


func _bridge() -> void:
	await there([&"spire"])
	_check_heap()
	var cat := World.cat as Cat
	var bridge: Node3D = under.part(&"spire").bridge
	cat.teleport(Vector3(25.0, 2.42, 0.0), Under.EAST)
	await secs(0.5)
	expect(not bridge._awake, "it hangs still when nobody is on it")
	var low := 0.0
	var ok := true
	for way: Array in [[Vector3(31.2, 3.2, 0.0), false], [Vector3(25.0, 2.4, 0.0), true], [Vector3(31.2, 3.2, 0.2), true]]:
		cat.camera.yaw = 0.0
		var done_ := [false]
		var run := func() -> void:
			done_[0] = await _walk(way[0], way[1])
			done_.append(true)
		run.call()
		while done_.size() < 2:
			for y: float in bridge._y: low = minf(low, y)
			await get_tree().physics_frame
		ok = ok and done_[0] and cat.global_position.y > 2.2
	expect(ok, "the cat walks and runs over it, there and back")
	expect(low < -0.04 and low > -0.30, "the pegs give way: %.0f mm" % (-low * 1000.0))
	cat.teleport(bridge._pegs[8].global_position + Vector3(0, 0.05, 0), Under.EAST)
	await secs(0.5)
	bridge.still()
	cat.teleport(bridge._pegs[8].global_position + Vector3(0, 1.0, 0.1), Under.EAST)
	var far := 0.0
	var gaps: Array[float] = []
	var inspect := func() -> void:
		if bridge._awake: gaps.append(_bridge_gap(bridge))
	RenderingServer.frame_post_draw.connect(inspect)
	for i in 150:
		far = maxf(far, absf(bridge.swing))
		await get_tree().physics_frame
	RenderingServer.frame_post_draw.disconnect(inspect)
	if DisplayServer.get_name() != "headless":
		var gap: float = gaps.max() if not gaps.is_empty() else INF
		expect(gap < 0.0001, "cord ends and timber follow sixteen pegs within %.3f mm over %d rendered frames" % [gap * 1000.0, gaps.size()])
	expect(far > 0.12, "a hard landing on a loose peg swings it %.2f m" % far)
	expect(cat.global_position.y > 1.9 and cat.rescues == 0, "and the cat stays on it: %s" % cat.global_position)
	bridge.still()
	var hits := get_tree().get_nodes_in_group(&"under_blow").has(bridge)
	bridge.blown(Vector3(24.5, 2.6, 0.4), Vector3(0.95, 0.0, 0.3), 1.0)
	far = 0.0
	for i in 200:
		far = maxf(far, absf(bridge.swing))
		await get_tree().physics_frame
	expect(hits and far > 0.2 and far <= 0.63, "a full nose swings it %.2f m, with the cat on it: %s" % [far, cat.global_position])
	cat.teleport(Vector3(25.0, 2.42, 0.0), Under.EAST)
	await secs(14.0)
	expect(not bridge._awake, "after a while it hangs still again")
	expect(cat.rescues == 0, "nobody had to be rescued")


func _bridge_gap(bridge: Node3D) -> float:
	var gap := 0.0
	for i in bridge.PEGS:
		var body: Transform3D = bridge.global_transform.affine_inverse() * bridge._pegs[i].get_global_transform_interpolated()
		var batch: MultiMesh = bridge._wood[bridge._finish(i)]
		var wood := batch.get_instance_transform(bridge._slot[i])
		var tip := Vector3(0, 0, 0.75)
		gap = maxf(gap, (body * tip).distance_to(wood * (-tip if i * 5 % 3 == 1 else tip)))
		for side in 2:
			var anchor := body * Vector3(0, -bridge.PEG.y * 0.5 + 0.004, (side * 2 - 1) * bridge.CORD)
			var before: Transform3D = bridge._cord.get_instance_transform(i * 2 + side)
			var after: Transform3D = bridge._cord.get_instance_transform((i + 1) * 2 + side)
			gap = maxf(gap, maxf(anchor.distance_to(before * Vector3.FORWARD), anchor.distance_to(after.origin)))
	return gap


func _crown() -> void:
	await there([&"spire"])
	var cat := World.cat as Cat
	var best := 0.0
	for a: Array in [[Vector3(35.1, 14.42, 1.6), Vector3(36, 18.2, 0)], [Vector3(35.7, 14.42, 1.0), Vector3(36, 18.2, 0)], [Vector3(36.2, 14.42, 1.2), Vector3(36, 16.5, 0)], [Vector3(34.2, 13.9, -0.6), Vector3(36, 18.2, 0)]]:
		for run in [false, true]:
			cat.teleport(a[0], 0.0)
			await secs(0.3)
			_aim(a[1])
			if run:
				hold("forward")
				hold("run")
			for i in 3:
				await press("jump", 0.12)
				for f in 50:
					best = maxf(best, cat.global_position.y)
					await get_tree().physics_frame
			release("forward")
			release("run")
	expect(best < 17.2, "a jump from the last step ends at %.1f m, the crown lies at 18.2" % best)
	cat.teleport(Vector3(36.0, 18.4, 0.0), Under.EAST)
	await secs(0.8)
	expect(absf(cat.global_position.y - Pile.CROWN) < 0.12 and cat.is_on_floor(), "the cat stands on the crown: %.2f" % cat.global_position.y)
	var ball := PhysicsShapeQueryParameters3D.new()
	var can := CylinderShape3D.new()
	can.radius = 2.2          # beams run at x 33 and 39
	can.height = 4.3
	ball.shape = can
	ball.transform.origin = Vector3(36.0, 20.85, 0.0)
	ball.collision_mask = World.SOLID | World.L_PROPS
	expect(cat.space.intersect_shape(ball, 1).is_empty(), "above it there is room for the keys")


func _things() -> void:
	if under and under.inside: await home()          # a visit of its own: the cat of the climb pushes some of them
	await there([&"spire"])
	var drops: Node3D = under.part(&"spire").drops
	var cat := World.cat as Cat
	expect(drops.things.size() == 24, "24 things stand at the edges")
	await secs(1.5)
	var moved: Array[String] = []
	for d: Dictionary in drops.things:
		if not is_instance_valid(d.prop): moved.append("%s at %s is gone" % [d.kind, d.at.origin])
		elif (d.prop as Prop).global_position.distance_to(d.at.origin) > 0.05: moved.append("%s %s" % [d.kind, (d.prop as Prop).global_position])
	expect(moved.is_empty(), "nothing falls by itself %s" % [moved])
	for i in drops.cans.size(): if drops.cans[i].global_position.distance_to(drops._cans_at[i].origin) > 0.06: moved.append("can %d" % i)
	expect(moved.is_empty(), "the pyramid stands %s" % [moved])
	# each one is pushed away from the tower, as a paw does it
	var paid := []
	var told := func(id: StringName, words: String, points: int, _at: Vector3) -> void: if id == &"under_drop": paid.append([words, points])
	Bus.trick.connect(told)
	var rang := [0]
	Bus.noise.connect(func(_p: Vector3, _l: float, kind: StringName, _s: Node) -> void: if kind in [&"bell", &"pan"]: rang[0] += 1)
	cat.teleport(Under.HERE, Under.EAST)
	for d: Dictionary in drops.things:
		if not is_instance_valid(d.prop): continue
		var p := d.prop as Prop
		var out := Vector3(p.global_position.x - 36.4, 0.0, p.global_position.z)
		if d.kind == &"spring": out = Vector3.RIGHT
		if (d.at as Transform3D).origin.y > 14.0 and out.z > 0.5: out = Vector3(0.0, 0.0, 1.0)
		p.shove(p.center(), out.normalized() * p.mass * 1.5)
	await secs(5.0)
	var low: Array[String] = []
	for d: Dictionary in drops.things: if not d.paid: low.append("%s at %s" % [d.kind, (d.prop as Prop).global_position if is_instance_valid(d.prop) else "gone"])
	expect(low.size() <= 5, "%d of 24 fall far enough %s" % [24 - low.size(), low])
	expect(paid.size() == 24 - low.size() and paid.all(func(a: Array) -> bool: return a[0] == "Down you go" and a[1] >= 10 and a[1] <= 25), "paid once for each: %s" % [paid.map(func(a: Array) -> int: return a[1])])
	print("  bell and pan rang %d times" % rang[0])
	var n := paid.size()
	for d: Dictionary in drops.things: if is_instance_valid(d.prop) and not (d.prop as Prop).is_broken: (d.prop as Prop).shove((d.prop as Prop).center(), Vector3.UP * (d.prop as Prop).mass * 2.0)
	await secs(2.0)
	expect(paid.size() - n <= low.size(), "not twice")
	var lost: Array = drops.things.filter(func(d: Dictionary) -> bool: return is_instance_valid(d.prop) and (d.prop as Prop).global_position.y < 0.3)
	expect(lost.is_empty(), "none lies below the floor")
	for r: Area3D in drops.rungs:
		n = rang[0]
		var dice := Props.make(&"dice", Transform3D(Basis.IDENTITY, r.global_position + Vector3(0, 3.0, 0)), {}, false)
		await secs(1.2)
		expect(rang[0] > n, "%s rings when something falls on it" % r.get_parent().name)
		dice.queue_free()
	Bus.trick.disconnect(told)
	await home()
	await under.enter(&"test")
	await secs(1.0)
	moved.clear()
	for d: Dictionary in drops.things:
		if not is_instance_valid(d.prop) or (d.prop as Prop).is_broken or (d.prop as Prop).global_position.distance_to(d.at.origin) > 0.05: moved.append(String(d.kind))
	expect(moved.is_empty(), "at the next visit all of it stands at its edge again %s" % [moved])
	var draws := 0
	for s in (under.zone(&"spire").get_node(^"Heap") as MeshInstance3D).mesh.get_surface_count(): draws += 1
	expect(draws <= 12, "the heap is %d draws" % draws)


## The way in at floor height, and the two ways up from the floor. It also tells the longest bite of the building.
func _room() -> void:
	await load_place([&"spire"])
	await under.build()
	print("  longest bites (ms): %s" % under.bites)
	await there([&"spire"])
	var cat := World.cat as Cat
	cat.teleport(Vector3(31.7, 0.52, 4.3), 0.0)
	await secs(0.3)
	var ok := await _walk(Vector3(32.75, 0.5, 3.25), false)
	ok = ok and await _walk(Vector3(34.6, 0.5, 1.4), false)
	expect(ok, "the cat walks in through the door: %s" % cat.global_position)
	expect(await _walk(Vector3(38.6, 0.5, -0.6), true), "there is room inside")
	for a: Array in [[Vector3(36.7, 0.52, 6.3), Vector3(36.7, 3.2, 4.6), "south"], [Vector3(35.2, 0.52, -6.3), Vector3(35.2, 3.2, -4.6), "north"]]:
		cat.teleport(a[0], 0.0)
		await secs(0.3)
		expect(await _climb_up(a[1]), "up the cloth in the %s: %s" % [a[2], cat.global_position])


## Through the camera of the game: [where the cat stands, where it looks]
const PLAY := {"arrive": [Vector3(23.0, 2.42, 0.0), Vector3(36, 6.5, 0)], "on_bridge": [Vector3(28.0, 2.5, 0.05), Vector3(36, 5.5, 0)], "at_foot": [Vector3(33.0, 3.22, 2.2), Vector3(37, 5.6, 0.8)], "uphill": [Vector3(39.3, 5.92, -0.3), Vector3(38.2, 7.6, -3.0)],
	"on_ruler": [Vector3(40.2, 10.34, -0.42), Vector3(43.0, 6.0, -0.6)], "on_last": [Vector3(35.3, 14.42, 1.4), Vector3(36.0, 17.5, 0.0)], "in_room": [Vector3(34.2, 0.52, 1.6), Vector3(38.0, 1.0, -1.0)]}


func _play() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"spire"])
	await TexBaker.finish()
	game_view()
	for n: String in PLAY:
		World.cat.teleport(PLAY[n][0], 0.0)
		for i in 70:
			_aim(PLAY[n][1])
			await get_tree().process_frame
		await snap("under/play_" + n)


func _cost() -> void:
	await there([&"spire"])
	await TexBaker.finish()
	game_view()
	for n: String in ["arrive", "on_bridge", "at_foot", "on_last"]:
		World.cat.teleport(PLAY[n][0], 0.0)
		for i in 40:
			_aim(PLAY[n][1])
			await get_tree().process_frame
		if n == "on_bridge": under.part(&"spire").bridge.rock(1.0)
		var r := await perf(n, 2.0)
		expect(r.draws < 1000, "%d draws" % r.draws)
	look(VIEWS.far[0], VIEWS.far[1], VIEWS.far[2])
	await secs(0.6)
	await perf("far", 2.0)
	var t0 := Time.get_ticks_usec()
	for i in 100: under.part(&"spire").bridge._physics_process(0.0001)
	print("  one tick of the bridge: %.3f ms" % ((Time.get_ticks_usec() - t0) / 100000.0))


func _check_jacket() -> void:
	var sleeve := under.zone(&"spire").get_node(^"Loose/Sleeve") as Node3D
	var shape := sleeve.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
	var box := shape.shape as BoxShape3D
	expect(box.size.is_equal_approx(Vector3(2.6, 0.075, 2.6)) and
		shape.position.is_equal_approx(Vector3(0, 0.0375, 0)) and
		sleeve.get(&"hinge").is_equal_approx(Vector3(-1.3, 0, 0)), "original sleeve landing and hinge")
	var mesh := (sleeve.get_node(^"Looks") as MeshInstance3D).mesh as ArrayMesh
	var disc := AABB()
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as ShaderMaterial
		if mat == null or not mat.shader.resource_path.ends_with("/vinyl.gdshader"): continue
		var points: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		disc = AABB(points[0], Vector3.ZERO)
		for p in points: disc = disc.expand(p)
	var seam := box.size.z * 0.5 - maxf(-disc.position.z, disc.end.z) - 0.018
	expect(seam > 0.0 and disc.end.x > 1.65 and disc.position.x > -1.28,
		"record emerges %.0f mm at the opening, %.1f mm clear of the folds" % [(disc.end.x - 1.3) * 1000, seam * 1000])
	# Probe the empty end of the pocket, clear of the record and the folds.
	var inside := Vector3(-1.1, box.size.y * 0.5, 0.15)
	var floor_y := -INF
	var lid_y := INF
	var faces := mesh.get_faces()
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.segment_intersects_triangle(inside, inside + Vector3.DOWN * 0.1,
			faces[i], faces[i + 1], faces[i + 2])
		if hit != null: floor_y = maxf(floor_y, hit.y)
		hit = Geometry3D.segment_intersects_triangle(inside, inside + Vector3.UP * 0.1,
			faces[i], faces[i + 1], faces[i + 2])
		if hit != null: lid_y = minf(lid_y, hit.y)
	var gap := disc.position.y - floor_y
	expect(absf(gap) < 0.0001 and is_finite(lid_y) and disc.end.y < lid_y,
		"vinyl rests on the card, gap %.3f mm below and %.1f mm above" % [gap * 1000, (lid_y - disc.end.y) * 1000])


func _spines() -> void:
	var least := INF
	var titles := 0
	for volume: Array in Pile.BOOKS:
		var words := String(volume[0])
		if words.is_empty(): continue
		var size: Vector3 = volume[4]
		var high := Pile.Shapes.title_height(words, size)
		var edge := size.x * 0.20 - 0.058 - 0.0055
		least = minf(least, edge - words.length() * Pile.Letters.WIDE * high * 0.5)
		titles += 1
	expect(titles == 15 and least >= 0.0329,
		"%d spine titles have at least %.1f mm to the gold bands" % [titles, least * 1000.0])
	# The guide has the tightest bend. Test the emitted foil, including
	# the middle of each facet where a chord can vanish under the hide.
	var guide: Vector3 = Pile.BOOKS[2][4]
	var k := Kit.new()
	var gold := StandardMaterial3D.new()
	Pile.Shapes._back(k, {"leather": StandardMaterial3D.new(), "gilt": gold},
		guide, Color.WHITE, {"title": Pile.BOOKS[2][0]})
	var foil: Kit.Buf = k._bufs[gold]
	var pad_faces := 0
	var clearance := INF
	var reversed := 0
	for face in foil.tri:
		var a := foil.v[int(face.x)]
		var b := foil.v[int(face.y)]
		var c := foil.v[int(face.z)]
		var p := (a + b + c) / 3.0
		if absf(p.x + 0.285 * guide.x) > 0.132: continue
		var dy := 2.0 * p.y / guide.y - 1.0
		var hide := guide.z * 0.5 - 0.035 + 0.15 * guide.y * (1.0 - dy * dy)
		clearance = minf(clearance, p.z - hide)
		if (c - a).cross(b - a).z <= 0.0: reversed += 1
		pad_faces += 1
	expect(pad_faces > 0 and reversed == 0 and clearance > 0.0 and clearance <= 0.0021,
		"%d gilt paw faces, %d reversed, %.2f mm minimum clearance at centres" % [pad_faces, reversed, clearance * 1000.0])


func _spools() -> void:
	var heap := under.zone(&"spire").get_node(^"Heap") as MeshInstance3D
	var mesh := heap.mesh
	var seams := 0
	var gap := 0.0
	var mismatch := 0
	var nearest := INF
	var fringes := {}
	var lid_radius := float(Pile.TINS[-1][2]) + 0.026
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as ShaderMaterial
		if mat == null or not mat.shader.resource_path.ends_with("/spun.gdshader"): continue
		var arrays := mesh.surface_get_arrays(i)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var dye: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var start := 0
		for j in v.size():
			if dye[j].a < 0.75:
				if v[j].y > 17.0 and v[j].y < 17.83:
					var radial := Vector2(v[j].x - Pile.MID.x, v[j].z - Pile.MID.z)
					fringes[radial.sign()] = true
					nearest = minf(nearest, radial.length() - lid_radius)
				continue
			if uv[j].x == 0.0: start = j
			if uv[j].x != 1.0: continue
			seams += 1
			gap = maxf(gap, v[start].distance_to(v[j]))
			if dye[start] != dye[j] or uv[start].y != uv[j].y: mismatch += 1
	expect(seams > 0 and gap < 0.0001 and mismatch == 0,
		"%d winding joins, %.3f mm largest gap, %d breaks in dye or twist" % [seams, gap * 1000.0, mismatch])
	expect(mesh.get_surface_count() <= 12, "the spire with all the reels takes %d draws" % mesh.get_surface_count())
	if World.arg("view").split(",").has("tassel"):
		expect(fringes.size() == 4 and nearest > 0.0,
			"%d tassels, at least %.1f mm clear of the tin lid" % [fringes.size(), nearest * 1000.0])


func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"spire"])
	await TexBaker.finish()
	if World.arg("view").split(",").has("jacket"): _check_jacket()
	if World.arg("view").split(",").has("guide"): _spines()
	if World.arg("view").split(",").has("cotton"): _spools()
	for n: String in VIEWS:
		if World.args.has("view") and not World.arg("view").split(",").has(n): continue
		look(VIEWS[n][0], VIEWS[n][1], VIEWS[n][2])
		await wait(40)
		await snap("under/spire_" + n)

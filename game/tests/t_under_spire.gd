extends "res://tests/under_bench.gd"
## The spire and its bridge. --only=bridge,climb,crown,things,room  --speed=walk,run,hurry for climb. film with WIN=1, --view=far,near ..

const Pile := preload("res://src/under/spire/pile.gd")
const VIEWS := {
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


func _bridge() -> void:
	await there([&"spire"])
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
	for i in 150:
		far = maxf(far, absf(bridge.swing))
		await get_tree().physics_frame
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
	await there([&"spire"])
	var drops: Node3D = under.part(&"spire").drops
	var cat := World.cat as Cat
	expect(drops.things.size() == 24, "24 things stand at the edges")
	await secs(1.5)
	var moved: Array[String] = []
	for d: Dictionary in drops.things: if (d.prop as Prop).global_position.distance_to(d.at.origin) > 0.05: moved.append("%s %s" % [d.kind, (d.prop as Prop).global_position])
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


func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"spire"])
	await TexBaker.finish()
	for n: String in VIEWS:
		if World.args.has("view") and not World.arg("view").split(",").has(n): continue
		look(VIEWS[n][0], VIEWS[n][1], VIEWS[n][2])
		await wait(40)
		await snap("under/spire_" + n)

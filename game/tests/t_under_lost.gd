extends "res://tests/under_bench.gd"
## --auto=t_under_lost --ui --mind --only=fall,heap,door,five,home,save. look and smash need a window and bring pictures. No writes to a real life.
const Lost := preload("res://src/under/parts/lost.gd")
var lost: Lost
var cat: Cat
var mouth: CatMouth
var paid := []


func go() -> void:
	await load_place([&"lost", &"spire"] if World.arg("only") == "smash" else [&"lost", &"dunes", &"vinyl", &"cliffs", &"sleeper", &"spire"])
	await under.know_parts()
	lost = under.part(&"lost") as Lost
	if not expect(lost != null, "Lost and Home is installed"): return
	cat = World.cat as Cat
	mouth = cat.get_node("Mouth") as CatMouth
	Bus.trick.connect(func(id: StringName, words: String, n: int, _where: Vector3) -> void: paid.append([id, words, n]))
	if wants(&"fall"): await _fall()
	if wants(&"heap"): await _heap()
	if wants(&"door"): await _door()
	if wants(&"look") and World.arg("only") != "": await _look()
	if wants(&"smash") and World.arg("only") != "": await _smash()
	if wants(&"five"): await _five()
	if wants(&"home"): await _home()
	if wants(&"save"): await _save()
	if under.inside: await home()


func _fall() -> void:
	var mug := Props.make(&"mug", Kit.put(-2.11, 0.018, 0.8), {"title": "World's okayest human", "color": Color("cc9955")})
	var d: Dictionary = under.kept(&"lost")
	Bus.prop_fell.emit(mug, 2.8, false)
	expect(d.get("pending", []).is_empty(), "Robin's accident is not mine")
	Bus.prop_fell.emit(mug, 2.8, true)
	Bus.prop_broke.emit(mug, mug.global_position, true)
	expect(d.pending.size() == 1 and d.pending[0].broken and d.pending[0].title == mug.title, "one memory of the fall and the break")
	mug.queue_free()
	await there()
	var h := lost.heap
	for i in 100:
		if h.falling: break
		await get_tree().physics_frame
	if expect(is_instance_valid(h.falling), "something is coming through the boards"):
		expect(h.falling.kind == &"mug" and h.falling.title == d.heap[0].title and h.falling.get_meta(&"giant") >= 8.0, "the same mug, grown large")
		await wait(4)
		expect(h._shadow.visible, "a warning on the cushion")
		cat.teleport(h.PAD + Vector3.UP * 0.02, 0.0)
		look(h.PAD + Vector3(-2.9, 0.46, 0.35), h.PAD + Vector3.UP * 1.10)
		for i in 360:
			if not h.falling: break
			if h.falling.global_position.y < 2.34 and i > 0 and h.falling.global_position.y > 2.13 and DisplayServer.get_name() != "headless":
				await snap("lost_fall", 720)
			await get_tree().physics_frame
		expect(not h.falling and h._fragments.get_child_count() >= 3, "a broken thing leaves pieces")
		expect(paid.has([&"under_flat", "Flat", 20]), "the cat got there first")
		game_view()
	await home()


func _heap() -> void:
	var d: Dictionary = under.kept(&"lost")
	for visit in 2:
		for i in 26:
			var p := Props.make(&"button", Kit.put(-2.35, 0.025, 0.50 + i * 0.04), {"title": "little button %s" % [i + visit * 26]})
			Bus.prop_fell.emit(p, 1.0, true)
			p.queue_free()
		expect(d.pending.size() == 24, "only the last 24 are remembered")
		await there()
		expect(lost.heap._more.size() + lost.heap.drops == 5, "only five can fall this visit")
		await home()
	expect(d.heap.size() == 40 and d.heap[-1].title == "little button 51", "forty in all, newest kept")
	await there()
	for i in 400:
		if lost.heap.stacked == 40: break
		await get_tree().physics_frame
	expect(lost.heap.stacked == 40 and lost.heap.drops == 0, "things stay in the room of books")
	expect(lost.heap._pile.get_child_count() >= 40, "every kept thing has a shape")
	await home()


## The cat pushes real things of the house. from: which of the kinds, every second one breaks.
const KINDS: Array[StringName] = [&"mug", &"mug", &"vase", &"glass", &"plate", &"book", &"bowl", &"picture_frame", &"candle", &"plant_pot", &"remote", &"wine_glass", &"snow_globe", &"figure", &"magazine", &"jar", &"camera", &"bottle", &"coin", &"bowl", &"headphones", &"cushion", &"shoe", &"alarm_clock"]
func _push(from: int, many: int) -> void:
	for n in range(from, from + many):
		for p in Props.all:
			if not is_instance_valid(p) or p.kind != KINDS[n % KINDS.size()] or not Props.INSIDE.has_point(p.global_position): continue
			lost.heap._last.erase(p.get_instance_id())
			Bus.prop_fell.emit(p, 3.0, true)
			if n % 2 == 1 and p.breaks_at > 0.0: Bus.prop_broke.emit(p, p.global_position, true)
			break


## Five in one visit, and afterwards one can still get into the round room. No tick may stop the picture.
func _door() -> void:
	under.kept(&"lost").clear()
	lost.heap.reset()
	_push(0, 5)
	await there()
	var h := lost.heap
	var drawn := 0
	for item: Dictionary in h._more:
		var o: Dictionary = h._empty(item)
		var key: String = h.Giant._key(StringName(item.kind), h._times(item, o), h.Giant._sorted(o))
		if h.Giant._half.has(key) or h.Giant._made.has(key): drawn += 1
	expect(drawn == h._more.size() and h._more.size() + h.drops == 5, "what will fall in this visit was drawn behind shut eyes: %d of %d" % [drawn, h._more.size()])
	var worst := 0.0
	cat.teleport(Vector3(23.0, 2.45, 0.0), -PI * 0.5)
	for i in 700: await get_tree().physics_frame
	expect(h.drops == 1, "from the overlook one sees the first one fall, the others wait: %d" % h.drops)
	cat.teleport(h.PAD + Vector3(-3.4, -0.4, 1.2), 0.0)
	lost.set_physics_process(false)          # the test plays the ticks itself, so that it can hold a clock to them
	var bite := 0.0
	var last := Time.get_ticks_usec()
	for i in 2400:
		var t0 := Time.get_ticks_usec()
		h.tick(1.0 / 60.0)
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
		await get_tree().physics_frame
		if i > 0: bite = maxf(bite, (Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
		if h.drops == 5 and not h.falling and h._flying.is_empty(): break
	expect(h.drops == 5 and h._flying.is_empty(), "then all five come, and every piece lies still")
	lost.set_physics_process(true)
	print("  the dearest tick: %.1f ms, the longest time from tick to tick: %.1f ms" % [worst, bite])
	expect(worst < 12.0, "no tick stops the picture: %.1f ms" % worst)
	# A long sliver can reach into the doorway even if its centre is outside.
	# Exercise the sleeping path without relying on the random spray of pieces.
	var shard := RigidBody3D.new()
	var collider := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = PackedVector3Array([Vector3(-0.08, -0.05, 0.08), Vector3(0.03, 0.06, 0.11),
		Vector3(0.22, 0, -0.22), Vector3(-0.12, 0, -0.02)])
	collider.shape = hull
	shard.add_child(collider)
	shard.collision_layer = 0
	h._fragments.add_child(shard)
	shard.global_position = Vector3(31.72, 0.70, 4.28)
	shard.sleeping = true
	h._flying.append(shard)
	h.tick(1.0 / 60.0)
	var tip := shard.global_transform * hull.points[2]
	var approach := Geometry3D.get_closest_point_to_segment(tip, Vector3(31.9, 0.70, 4.1), Vector3(33.6, 0.70, 2.4))
	expect(shard.freeze and tip.distance_to(approach) > 0.20, "the tip of a sleeping shard clears the approach before freezing")
	await get_tree().physics_frame
	var s := SphereShape3D.new()
	s.radius = 0.16
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = World.SOLID | World.L_PROPS
	var free := true
	for i in 9:
		q.transform.origin = Vector3(31.9, 0.70, 4.1).lerp(Vector3(33.6, 0.70, 2.4), i / 8.0)
		for hit: Dictionary in under.get_world_3d().direct_space_state.intersect_shape(q):
			free = false
			print("  in the way: ", hit.collider.get_path(), " at ", hit.collider.global_position, " near ", q.transform.origin)
	expect(free, "the door of the round room is free")
	shard.free()
	var lost_ones := 0
	for p in h._landed: if not Under.BOX.has_point(p.global_position): lost_ones += 1
	expect(lost_ones == 0, "nothing has left the place")
	expect(h._fragments.get_children().filter(func(b: Node) -> bool: return b is RigidBody3D and (b as RigidBody3D).freeze and b.is_in_group(&"climbable")).size() >= 6, "one can climb on the pieces")
	await home()


func _look() -> void:
	under.kept(&"lost").clear()
	lost.heap.reset()
	_push(0, 24)
	await there()
	await home()
	_push(1, 5)
	await there()
	var h := lost.heap
	while h.stacked < h._lost.size(): await wait(1)
	await sheet("lost_heap", [[Vector3(33.4, 0.85, 1.9), Vector3(36.0, 0.9, 0.0), 62.0], [Vector3(38.6, 1.2, 1.6), Vector3(35.6, 0.8, 0.0), 62.0], [Vector3(34.6, 0.8, 2.3), Vector3(35.6, 0.6, 0.0), 50.0], [h.PAD + Vector3(-1.8, 0.2, 1.4), Vector3(30.5, 24.0, 5.85), 60.0]], 2, 480, 10)
	await home()


## A mug that stays whole, and one that does not.
func _smash() -> void:
	under.kept(&"lost").clear()
	lost.heap.reset()
	_push(0, 2)
	await there()
	var h := lost.heap
	cat.teleport(h.PAD + Vector3(-1.7, -0.4, 1.3), 0.0)
	look(h.PAD + Vector3(-3.6, 0.5, 2.2), h.PAD + Vector3.UP * 0.7, 64.0)
	var list: Array[Image] = []
	for i in 900:
		await get_tree().physics_frame
		if is_instance_valid(h.falling) and h.falling.global_position.y > 8.0: h.falling.global_position.y = 6.0          # the way down is long for a slow card
		var low := is_instance_valid(h.falling) and h.falling.global_position.y < 3.4
		if low and list.size() == h.drops - 1: list.append(await picture(480))
		if not h._flying.is_empty() and list.size() == 2: list.append(await picture(480))
		if h.drops == 2 and not h.falling and h._flying.is_empty(): break
	list.append(await picture(480))
	paste("lost_smash", list, 2)
	expect(list.size() == 4, "two falls, one of them to pieces")
	game_view()
	await home()


func _five() -> void:
	await there()
	expect(lost.count() == [0, 5] and lost.relics.size() == 5, "five losses with five different homes")
	hold(&"sense")
	await wait(6)
	for id: String in Lost.Relics.IDS:
		var p: Prop = lost.relics[id]
		expect(p.can_carry and not p.is_broken and Under.is_in(p.global_position), "%s can travel" % id)
		expect(lost._light[id].visible, "%s catches the light" % id)
	release(&"sense")
	await wait(4)
	expect(not lost._light["key"].visible, "without Sense the brass is quiet")
	if DisplayServer.get_name() != "headless":
		var pictures: Array[Image] = []
		for id: String in Lost.Relics.IDS:
			# The third record turns under the camera. Follow this piece until the shutter.
			for i in 6:
				var at: Vector3 = lost.relics[id].center()
				look(at + Vector3(-0.32, 0.28, 0.21), at, 38.0)
				await wait(1)
			pictures.append(await picture(440))
		look(Vector3(33.8, 0.8, 1.75), Vector3(36, 0.76, 0))
		await wait(6)
		pictures.append(await picture(440))
		paste("lost_five", pictures, 2)
		await _metal()
		game_view()
	await home()


func _metal() -> void:
	var views := []
	for id: String in ["key", "ring"]:
		var p: Prop = lost.relics[id]
		var shade: Decal = lost._contact[id]
		expect(shade.visible and shade.global_position.distance_to(p.global_position) < 0.005, "%s has a shadow at rest" % id)
		if id == "ring":
			var coin := under.zone(&"vinyl").get_node(^"RingPerch/Looks") as MeshInstance3D
			var face := -INF
			for i in coin.mesh.get_surface_count():
				var points: PackedVector3Array = coin.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for v in points:
					if Vector2(v.x, v.z).length() < 0.001:
						face = maxf(face, coin.to_global(v).y)
			var gap := (p.global_position.y - face) * 1000.0
			expect(absf(gap) < 1.0, "ring rests on the coin's die with %.3f mm clearance" % gap)
		var low := Vector3(-15, 0, -34) if id == "key" else Vector3(-12.3, -0.1, -12.3)
		var high := Vector3(15, 3.3, 37) if id == "key" else Vector3(15.1, 5.5, 12.3)
		var shape := p.look.shapes[0][0] as BoxShape3D
		var size := (high - low).max(Vector3.ONE * 5.0)
		var changed := maxf(low.distance_to(p.look.box.position * 1000.0), high.distance_to(p.look.box.end * 1000.0))
		expect(changed < 0.001 and size.distance_to(shape.size * 1000.0) < 0.001, "%s keeps its pickup box, mesh bounds changed by %.5f mm" % [id, changed])
		# The outer wall of the turned band must be visible from outside.
		var arrays := p.look.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var radius := 0.015 if id == "key" else 0.0123
		var outside := 0
		for i in vertices.size():
			var radial := Vector3(vertices[i].x, 0, vertices[i].z + (0.019 if id == "key" else 0.0))
			if absf(radial.length() - radius) < 0.000001 and normals[i].dot(radial.normalized()) > 0.80: outside += 1
		expect(outside >= 40, "%s has an outward-facing rim" % id)
		var at := p.center()
		var basis := p.global_basis.orthonormalized()
		var scale_ := 1.0 if id == "key" else 0.43
		views.append([at + basis * Vector3(-0.105, 0.074, 0.065) * scale_, at, 36.0])
		views.append([at + basis * Vector3(0.014, 0.118, 0.063) * scale_, at, 38.0])
	await sheet("lost_metal", views, 2, 700, 8)
	var photos: Array[Image] = []
	for id: String in ["key", "ring"]:
		var d: Decal = lost._contact[id]
		var view: Array = views[1 if id == "key" else 3]
		look(view[0], view[1], view[2])
		for opacity: float in [0.0, 1.0]:
			d.modulate.a = opacity
			await wait(6)
			photos.append(await picture(510))
		var darker := 0
		for y in range(65, 220, 2):
			for x in range(142, 338, 2):
				if photos[-2].get_pixel(x, y).get_luminance() - photos[-1].get_pixel(x, y).get_luminance() > 0.035:
					darker += 1
		expect(darker > 60, "%s contact darkens %d samples in the matched view" % [id, darker])
	paste("shadow_check", photos, 2)


func _home() -> void:
	for id: String in ["ring", "puzzle", "key", "letter", "sock"]:
		await there()
		var p: Prop = lost.relics[id]
		cat.teleport(p.global_position + Vector3(0, 0.018, 0.24), 0.0)
		await wait(3)
		mouth._grab(p)
		if not expect(cat.holding == p, "the cat takes the %s at %s" % [id, p.global_position]): return
		if id in ["key", "ring"]:
			await wait(3)
			expect(not lost._contact[id].visible, "no %s shadow left behind" % id)
		if id == "ring": await under.leave(&"bellows")
		elif id == "key":
			under.leave(&"bellows")
			for i in 120:
				if not under.inside: break
				await get_tree().physics_frame
			expect(not under.inside and under.is_travelling, "the key has crossed but the cat is still sliding")
			under.leave(&"title")
			expect(under.pack().lost.get(id) == "home", "quitting during the slide saves the key upstairs")
		else: await under.leave(&"test")
		cat.teleport(Vector3(-2.16, 0.024, 1.38), 0.0)
		await wait(8)
		expect(Props.INSIDE.has_point(p.global_position) and cat.holding == p and lost._data().get(id) == "home", "%s comes up in the mouth" % id)
		if id == "key":
			# A late drop event cannot give away a thing that has already been picked up again.
			lost._offered(p, p.global_position)
			expect(p.claimed_by == &"mouth" and lost.relics.get(id) == p and not lost.displays.gifts.has(id), "the key still belongs to the mouth")
		mouth.drop()
		await wait(6)
		expect(lost.displays.gifts.has(id), "Robin keeps the %s" % id)
		if id == "ring" and World.human and World.human.mind:
			for i in 300:
				if World.human.mind.played.has(&"under_found"): break
				await get_tree().physics_frame
			expect(World.human.mind.played.has(&"under_found"), "Robin notices the ring")
	expect(lost.count() == [5, 5] and lost.displays.bed != null and lost.displays.bed.verb == &"nap", "the soft place by the sofa is ready")
	expect(paid.count([&"under_found", "There it is", 60]) == 5 and paid.count([&"under_all_home", "All of it", 100]) == 1, "one payment each and one for all five")
	if DisplayServer.get_name() != "headless":
		lost.displays.settle()
		var gifts := lost.displays.gifts
		var key: Transform3D = gifts.key.global_transform
		var ring: Transform3D = gifts.ring.global_transform
		await sheet("metal_home", [[key * Vector3(-0.043, 0.163, 0.026), key.origin, 36.0],
			[ring * Vector3(0.026, 0.058, 0.068), ring * Vector3(0.004, 0.004, 0.001), 38.0]], 2, 650, 10)
		await sheet("lost_at_home", [[Vector3(-2.18, 0.35, 1.18), Lost.Home.BED], [gifts.ring.global_position + Vector3(0.04, 0.20, -0.04), gifts.ring.global_position, 36.0], [gifts.puzzle.global_position + Vector3(0.01, 0.42, 0.04), gifts.puzzle.global_position, 42.0], [Vector3(-6.10, 0.77, 0.82), gifts.sock.global_position, 44.0]], 2, 450, 8)
		game_view()


func _save() -> void:
	if under.inside: await home()
	var saved: Dictionary = under.pack()
	under.unpack({})
	await wait(2)
	expect(lost.count() == [0, 5] and lost.displays.gifts.is_empty(), "an old life without the hall starts empty")
	var d: Dictionary = under.kept(&"lost")
	for id: String in Lost.Relics.IDS: d[id] = "found"
	d.ring = "home"
	under.unpack(JSON.parse_string(JSON.stringify(under.pack())))
	await wait(2)
	expect(lost.count() == [4, 5] and lost.relics.has("ring") and Props.INSIDE.has_point(lost.relics.ring.global_position), "one delivery unfinished survives a reload")
	under.kept(&"lost").ring = "found"
	under.unpack(JSON.parse_string(JSON.stringify(under.pack())))
	await wait(2)
	expect(lost.count() == [5, 5] and lost.displays.gifts.size() == 5 and lost.displays.bed != null, "all five gifts and the bed survive JSON")
	if World.sim:
		var sim := World.sim as Sim
		var whole := sim._more()
		sim.keepers.erase("under")
		expect(whole.has("under") and not sim._more().has("under"), "a game without the separate place has no dependency on its keeper")
		sim.keepers["under"] = under
	under.unpack(saved)
	await wait(3)

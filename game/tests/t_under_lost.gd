extends "res://tests/under_bench.gd"
## --auto=t_under_lost --ui --mind --only=fall,heap,five,home,save. No writes to a real life.
const Lost := preload("res://src/under/parts/lost.gd")
var lost: Lost
var cat: Cat
var mouth: CatMouth
var paid := []


func go() -> void:
	await load_place([&"lost", &"dunes", &"vinyl", &"cliffs", &"sleeper", &"spire"])
	await under.know_parts()
	lost = under.part(&"lost") as Lost
	if not expect(lost != null, "Lost and Home is installed"): return
	cat = World.cat as Cat
	mouth = cat.get_node("Mouth") as CatMouth
	Bus.trick.connect(func(id: StringName, words: String, n: int, _where: Vector3) -> void: paid.append([id, words, n]))
	if wants(&"fall"): await _fall()
	if wants(&"heap"): await _heap()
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
	for i in 43: await get_tree().physics_frame
	expect(lost.heap._stack == 40 and lost.heap.drops == 0, "things stay in the room of books")
	expect(lost.heap._pile.get_child_count() >= 40, "every kept thing has a shape")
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
		game_view()
	await home()


func _home() -> void:
	for id: String in ["ring", "puzzle", "key", "letter", "sock"]:
		await there()
		var p: Prop = lost.relics[id]
		cat.teleport(p.global_position + Vector3(0, 0.018, 0.24), 0.0)
		await wait(3)
		mouth._grab(p)
		if not expect(cat.holding == p, "the cat takes the %s at %s" % [id, p.global_position]): return
		if id == "ring": await under.leave(&"bellows")
		else: await under.leave(&"test")
		cat.teleport(Vector3(-2.16, 0.024, 1.38), 0.0)
		await wait(8)
		expect(Props.INSIDE.has_point(p.global_position) and cat.holding == p and lost._data()[id] == "home", "%s comes up in the mouth" % id)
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

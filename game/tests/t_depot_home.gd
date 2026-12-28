extends "res://tests/depot_bench.gd"
## Run --only=write, then --only=read in separate processes with the same
## --life test name. No stage is allowed to read or write the player's life.
const Goods := preload("res://src/depot/home/gifts.gd")
const SPOT := Vector3(1.05, 0.008, 2.88)
var shelf: Node
var cat: Cat
var paw: CatPaw
var rewards: Array[StringName] = []
var write_only := false


class MoverChecks extends "res://tests/t_depot_courier.gd":
	func _run() -> void: pass


func go() -> void:
	if not expect(World.is_test and World.args.has("life") and World.sim != null and Save.file.begins_with("user://life_test_"), "isolated test life"): return
	await load_place([&"home"])
	await depot.know_parts()
	shelf = depot.part(&"home")
	cat = World.cat as Cat
	paw = cat.get_node(^"Paw")
	Bus.trick.connect(func(id: StringName, _words: String, _pay: int, _p: Vector3) -> void: rewards.append(id))
	if write_only:
		World.sim.begin_life()
		await _write()
		return
	if World.arg("only") != "" and wants(&"read"):
		await _read()
		if World.arg("only") == "read":
			await _finish_builds()
			return
	else: World.sim.begin_life()
	if wants(&"write"):
		await _write()
		if not failed and World.arg("only") == "": await _read()
	if wants(&"gifts"):
		await _gifts()
	if wants(&"courier"):
		var check := MoverChecks.new()
		add_child(check)
		await check.go()
		passed += check.passed
		failed += check.failed
		check.queue_free()
	if wants(&"look"):
		await _look()


func _write() -> void:
	await there([&"home"])
	if not expect(shelf.parcels.size() == 5, "all five parcels available"): return
	var stray: Prop = shelf.parcels[1]
	stray.global_position += Vector3.FORWARD * 1.32
	stray.sleeping = false
	await _pick(0)
	if not expect(cat.holding == shelf.parcels[0], "F reaches the wrapped gift from the floor"): return
	depot.tags.put(cat, &"fragile")
	if not await _board(): return
	await wait(12)
	if not expect(shelf.gifts.has(0) and cat.holding == shelf.gifts[0], "the real van delivers the gift in the mouth"): return
	expect(shelf.label_home() == &"fragile", "gift and label survive the same ride")
	await put_cat(SPOT + Vector3.BACK * 0.35)
	await press("mouth", 0.08)
	await wait(55)
	if not expect(cat.holding == null, "F puts the gift down"): return
	await _hit(0)
	if not expect(shelf.cooldown > 55 and rewards.count(&"depot_freeze") == 1, "a real paw opens STOP"): return
	expect(shelf._freeze > 0.0, "the freeze begins immediately")
	await there([&"home"])
	expect(shelf._paused.is_empty(), "re-entering the depot thaws the house")
	expect(shelf.parcels[1] == stray and stray.global_position.distance_to(stray.home.origin) < 0.01, "a lost parcel returns to its shelf next visit")
	expect(shelf.parcels[0] != shelf.gifts[0], "a fresh replacement on the shelf")
	var first: Prop = shelf.gifts[0]
	await _pick(0)
	if not expect(cat.holding == shelf.parcels[0], "the same shelf can be used twice"): return
	await home()
	expect(not is_instance_valid(first) and shelf.gifts.size() == 1, "one replacement instead of a duplicate")
	await put_cat(SPOT + Vector3.BACK * 0.35)
	await press("mouth", 0.08)
	await wait(55)
	await _hit(0)
	expect(rewards.count(&"depot_freeze") == 1 and rewards.count(&"depot_gift") == 1, "no extra prize or free cooldown reset")
	for i in [1, 2, 3, 4]:
		if not depot.inside: await there([&"home"])
		await _pick(i)
		if not expect(cat.holding == shelf.parcels[i], "collect " + String(Goods.GOODS[i])): return
		await home()
		if not expect(shelf.gifts.has(i) and cat.holding == shelf.gifts[i], "handover survives an interrupted ride"): return
		await put_cat(SPOT + Vector3(0.23 * (i - 2), 0, -0.56 if i < 3 else 0.95))
		await press("mouth", 0.08)
		await wait(50)
		if i != 3: await _hit(i)
		if i == 4: await _hit(i)
	if not expect(shelf.gifts[4].get_meta(&"depth", 0) == 2 and shelf.gifts[3].has_meta(&"surprise"), "two nested layers and one unopened surprise"): return
	expect(rewards.count(&"depot_gift") == 4, "only four first openings")
	if not expect(World.sim.leave(), "saved at quit"): return
	var d := Save.read()
	expect(d.more.depot.home.items.size() == 5, "five gifts in the on-disk life")
	expect(d.more.depot.home.rings == 1 and d.more.depot.home.cooldown > 0.0, "bell count and STOP timer on disk")


func _board() -> bool:
	var saved := cat.rescues
	var box: Vector3 = depot.way_out.box.global_position
	var parcel := cat.holding
	await press("use", 0.08)
	if not expect(not depot.is_travelling and depot.way_out._key == "", "E at the shelf cannot send a gift home"): return false
	if not await _walk(Vector3(box.x, 0, cat.global_position.z)): return false
	expect(shelf._hint > 0.0, "footsteps shake the surprise")
	if not await _walk(box + Vector3.FORWARD * 0.76): return false
	if not expect(cat.rescues == saved and cat.holding == parcel and not depot.is_travelling, "walk to the van with the same parcel"): return false
	if not expect(depot.way_out._key == KeyCap.word("use"), "the destination board offers the use key"): return false
	if wants(&"look"): await snap("boarding", 1100)
	await press("use", 0.08)
	if not expect(depot.is_travelling, "use while carrying the gift boards the van"): return false
	for i in 600:
		if not depot.is_travelling: break
		await wait()
	return expect(not depot.is_travelling and not depot.inside and cat.holding == parcel, "the same parcel reaches the doormat")


func _walk(to: Vector3) -> bool:
	var last := cat.global_position
	var step := 0.0
	hold("forward")
	for i in 360:
		var delta := to - cat.global_position
		delta.y = 0.0
		if delta.length() < 0.18: break
		cat.camera.yaw = atan2(-delta.x, -delta.z)
		await get_tree().physics_frame
		step = maxf(step, last.distance_to(cat.global_position))
		last = cat.global_position
	release("forward")
	await wait(18)
	return expect(cat.global_position.distance_to(to) < 0.28 and step < 0.15,
			"walked to %s, ended at %s, longest step %.3f m" % [to, cat.global_position, step])


func _finish_builds() -> void:
	# The read test ends just as the house starts constructing the other
	# locations. Let active builders return their meshes before engine teardown.
	var under: Node = Depot.Under.now
	if is_instance_valid(under) and under._building:
		print("  finishing background work in The Under: ", under._now_builds)
		await under.build(true)
	await get_tree().physics_frame
	await wait()
	if depot._building:
		print("  finishing background work in The Depot: ", depot._now_builds)
		await depot.build(true)
	await wait(2)
	expect(not depot._building and (not is_instance_valid(under) or not under._building), "background builds have finished at quit")


func _pick(i: int) -> void:
	var p: Prop = shelf.parcels[i]
	var at := p.global_position
	await put_cat(Vector3(at.x, 0, at.z - 0.326), PI)
	await press("mouth", 0.08)
	await wait(55)
	print("  shelf ", i, " cat ", cat.global_position, " parcel ", p.global_position, " in mouth ", cat.holding == p)


func _hit(i: int) -> void:
	var p: Prop = shelf.gifts[i]
	await put_cat(p.global_position + Vector3.BACK * 0.309)
	await wait(12)
	if not expect(paw.target == p, "paw selects " + String(Goods.GOODS[i]) + " at " + str(p.global_position)):
		print("  cat ", cat.global_position, " mode ", cat.mode, " target ", paw.target, " motion ", p.linear_velocity, " by ", p.who, " Robin ", World.human.global_position if World.human else null)
		return
	await press("paw", 0.075)
	await wait(40)


func _read() -> void:
	if not expect(Save.exists() and not Save.read().is_empty(), "prior process left a readable life"): return
	var before := Save.read()
	if not expect(before.get("more", {}).get("depot", {}).get("home", {}).get("items", {}).size() == 5, "five items saved by the previous process"): return
	World.sim.alive = false
	if not expect(World.sim.wake_up(), "the regular Continue path loads the life"): return
	await wait(3)
	if not expect(shelf.gifts.size() == 5, "all gifts return before another visit"): return
	for i in Goods.GOODS.size():
		var p: Prop = shelf.gifts[i]
		var d: Dictionary = before.more.depot.home.items[Goods.GOODS[i]]
		var at := Vector3(d.at[0], d.at[1], d.at[2])
		expect(p.global_position.distance_to(at) < 0.09, "remembered position for " + String(Goods.GOODS[i]))
		expect(p.get_meta(&"depth", 0) == int(d.depth), "remembered wrapping for " + String(Goods.GOODS[i]))
	expect(shelf.cooldown > 0 and shelf.rings == 1 and shelf.label_home() == &"fragile", "timer, doorbell and label restored")
	expect(is_instance_valid(shelf.courier) and shelf.courier.is_physics_processing(), "the motor starts without building the hall")
	expect(rewards.is_empty(), "no extra points just for continuing")
	await _hit(3)
	expect(shelf.gifts[3].has_node(^"Spill"), "saved wrapping opens into a foam spill")
	expect(rewards.count(&"depot_gift") == 1, "one first-open award after restart")
	for i in 3: await _hit(4)
	expect(shelf.gifts[4].get_meta(&"depth", 0) == 5 and shelf.gifts[4].has_node(^"JustRight"), "last box contains a ring")
	expect(rewards.count(&"depot_gift") == 1, "the three remaining layers give no duplicate prize")


func _gifts() -> void:
	rewards.clear()
	var old := {"home": {"bell": true, "motor": true, "button": true, "paper": true, "nest": true}}
	depot.unpack(old)
	await wait(4)
	expect(shelf.gifts.size() == 5, "migration restores old preview flags")
	var count := Props.all.size()
	depot.unpack(old)
	await wait(4)
	expect(Props.all.size() == count, "same life loaded twice without duplication")
	var modes := {}
	if Television.now: Television.now.switch(true, &"human")
	for n: Node in [World.human, RobotVac.now, Television.now]:
		if is_instance_valid(n): modes[n] = n.process_mode
	await _hit(0)
	for n: Node in modes:
		expect(n.process_mode == Node.PROCESS_MODE_DISABLED, "STOP stops " + String(n.name))
	if Television.now:
		var tv := Television.now
		expect(tv._screen.material_override == shelf._still_frame and tv._screen.material_override != tv._mat, "birds use a private stopped clock")
		if shelf._still_frame:
			var time: float = shelf._still_frame.get_shader_parameter(&"stopped_clock")
			expect(time < World._time, "the rest of the house keeps moving")
	await _hit(0)
	expect(rewards.count(&"depot_freeze") == 1, "no repeat while resting")
	await wait(114)
	for n: Node in modes:
		expect(n.process_mode == modes[n], "STOP releases " + String(n.name))
	if Television.now:
		expect(Television.now._screen.material_override == Television.now._mat, "regular bird channel restored")
		Television.now.switch(false, &"human")
	expect(shelf._paused.is_empty() and shelf.cooldown > 50, "three seconds elapsed with cooldown still running")
	for item: Prop in shelf.gifts.values():
		expect(not item.has_node(^"Fragile"), "no full-sized sticky label on " + item.title)
	shelf.cooldown = 0.05
	await wait(5)
	await _hit(0)
	expect(rewards.count(&"depot_freeze") == 2, "the button re-arms")
	await _hit(1)
	await _hit(1)
	expect(shelf.rings == 2, "ringing the bell twice is independent of STOP")
	await _hit(3)
	var spill := shelf.gifts[3].get_node(^"Spill") as MultiMeshInstance3D
	expect(spill.multimesh.instance_count > 100, "a batched bed of foam")
	depot.unpack({"home":{"button":true, "items":{"button":{"at":[88,"bad",0]}, "unknown":{"depth":1}}}})
	await wait(4)
	expect(shelf.gifts.size() == 1 and Props.INSIDE.has_point(shelf.gifts[0].global_position), "ignore unknown gifts and recover a bad transform")
	World.sim.begin_life()
	await wait(4)
	expect(shelf.gifts.is_empty() and not is_instance_valid(shelf.courier) and shelf.rings == 0 and shelf.cooldown == 0.0, "new life starts empty")


func _look() -> void:
	depot.unpack({"home":{"button":true, "bell":true, "motor":true, "nest":true, "items":{"nest":{"depth":5}}}})
	await put_cat(Vector3(0.62, 0.01, 2.94), PI)
	look(Vector3(1.26, 0.25, 4.04), Vector3(1.36, 0.04, 3.41), 57.0)
	await wait(30)
	await snap("gifts", 1100)
	depot.unpack({"home":{"paper":true}})
	look(Vector3(1.3, 0.64, 4.86), Vector3(1.3, 0.02, 3.61), 64.0)
	await wait(30)
	await snap("peanuts", 1100)
	game_view()

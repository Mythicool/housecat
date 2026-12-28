extends "res://tests/depot_bench.gd"
## Use a private life, the house and --mind. The real van is in t_depot_home.
var robin: Human
var mind: HumanMind
var shelf: Node
var box: Node3D


func go() -> void:
	if not expect(World.is_test and World.args.has("life") and Save.file.begins_with("user://life_test_"), "isolated delivery life"): return
	await load_place([&"home"])
	await depot.know_parts()
	robin = World.human as Human
	if not expect(robin != null and robin.mind != null, "Robin is home with --mind"): return
	mind = robin.mind
	mind.has_day = false
	shelf = depot.part(&"home")
	box = depot.way_in.home_box
	await put_cat(Vector3(1.05, 0.01, 2.45))
	if wants(&"labels"):
		await _labels()
	if wants(&"gifts"):
		await _gifts()
	if wants(&"cancel"):
		await _cancel()


func _ready_at_door(gap := 0.82) -> void:
	mind._cancel()
	mind._wants.clear()
	mind.senses.findings.clear()
	mind._hold = mind.time + 30.0
	mind.activity = &"idle"
	robin.teleport(Vector3(2.10 - gap, 0.0, 4.10), -PI * 0.5)
	robin.sleep(false)
	robin.stop_play()
	robin.look(null)
	robin.visible = true


func _labels() -> void:
	var at := box.global_transform
	for label: StringName in [&"fragile", &"heavy", &"dangerous", &"express", &"cat", &""]:
		_ready_at_door(1.28 if label == &"dangerous" else 0.82)
		depot.arrived.emit(label, null)
		var bent := false
		var seen := false
		var move: StringName = {&"heavy": &"flinch", &"dangerous": &"point", &"express": &"pant", &"cat": &"laugh", &"": &"facepalm"}.get(label, &"")
		for frame in 800:
			await wait()
			if not mind.scene or mind.scene.id != &"depot_parcel": break
			bent = bent or robin.motion.crouch.x > 0.35
			if label == &"fragile": seen = bent and robin.motion.crouch.y > 0.5
			elif robin.playing() == move:
				seen = label != &"cat" or robin.motion.posture == &"floor"
			if seen and wants(&"look"):
				look(Vector3(1.54, 0.55, 2.65), Vector3(1.65, 0.62, 4.10), 70.0)
				await wait(47 if label == &"fragile" else 24)
				await snap("robin_" + (String(label) if label else "again"), 960)
			if seen: break
		if eye: game_view()
		expect(seen and (label != &"heavy" or bent), "Robin acts out " + (String(label) if label else "again"))
		expect(box.global_transform == at and box.rider == null and World.cat.mode == Cat.Mode.GROUND, "cat and travel carton stay free")


func _gifts() -> void:
	for i in 5:
		_ready_at_door()
		var wrapped: Prop = shelf._make(i, Kit.put(1.55, 0.02, 3.43), 0, false)
		depot.arrived.emit(&"express", wrapped)
		await wait(40)
		if not expect(mind.scene and mind.scene.id == &"depot_parcel", "still reading on tear %s" % i): return
		shelf._swat(wrapped, wrapped.global_position)
		var response: StringName = [&"flinch", &"point", &"point", &"facepalm", &"laugh"][i]
		var seen := false
		for frame in 540:
			await wait()
			if not mind.scene or mind.scene.id != &"depot_parcel": break
			if robin.playing() == response:
				seen = true
				break
		expect(seen and not is_instance_valid(wrapped), "Robin follows the replacement for gift %s" % i)
		if i == 2: expect(robin.motion.face.target == shelf.gifts[2], "eyes follow the moving courier")
		if i == 0: expect(shelf._paused.is_empty(), "Robin continues after STOP")


func _cancel() -> void:
	_ready_at_door()
	robin.sleep()
	depot.arrived.emit(&"cat", null)
	shelf._delivery.ring(1)
	expect(mind._wants.is_empty() and robin.motion.face.asleep, "neither delivery nor bell wakes a sleeper")
	robin.sleep(false)
	mind.activity = &"shower"
	depot.arrived.emit(&"express", null)
	expect(mind._wants.is_empty(), "no interruption in the shower")
	mind.activity = &"idle"
	depot.arrived.emit(&"heavy", null)
	shelf._end(&"depot")
	expect(mind._wants.is_empty(), "travel clears a queued delivery")
	depot.arrived.emit(&"heavy", null)
	await wait(44)
	expect(mind.scene and mind.scene.id == &"depot_parcel", "delivery in progress")
	shelf._end(&"depot")
	await wait(5)
	expect(mind.scene == null and robin.motion.crouch == Vector2.ZERO, "travel cancels the reach")

extends "res://tests/depot_bench.gd"
## Play the separate Windows build with a disposable life. The first box and
## the trip back must work with the house, the human and the Under present.
class BootChecks extends "res://tests/t_boot.gd":
	func _run() -> void: pass

class DeliveryChecks extends "res://tests/t_depot_home.gd":
	func _run() -> void: pass

class RestartChecks extends "res://tests/t_depot_restart.gd":
	func _run() -> void: pass

class ChainChecks extends "res://tests/t_depot_chains.gd":
	func _run() -> void: pass


func go() -> void:
	# Run the ordinary boot checks in the same packaged game as the trip.
	var startup := BootChecks.new()
	add_child(startup)
	await startup.go()
	passed += startup.passed
	failed += startup.failed
	startup.queue_free()
	await load_place()
	if not expect(depot != null and World.main.scene_file_path == "res://depot.tscn", "running the Depot entry scene"): return
	await depot.build(true)
	var cat := World.cat as Cat
	var saved := cat.rescues
	var rewards: Array[StringName] = []
	Bus.trick.connect(func(id: StringName, _words: String, _points: int, _where: Vector3) -> void: rewards.append(id))
	for part: StringName in [&"belts", &"labels", &"scanner", &"movers", &"arm", &"pool", &"tube", &"city", &"fits", &"den", &"sort", &"desk", &"home", &"sound", &"first"]:
		expect(depot.part(part) != null, "loaded " + String(part))
	var sound: Node = depot.part(&"sound")
	if Sfx.bank:
		for i in 600:
			if sound._ready_to_play: break
			await wait()
		expect(sound._ready_to_play and Sfx.find(&"depot_scan") != &"", "scanner and motor sounds in the bank")
	await put_cat(Vector3(1.35, 0.0, 4.10), -PI * 0.5)
	await press("use", 0.1)
	for i in 1200:
		if depot.inside and not depot.is_travelling: break
		await wait()
	if not expect(depot.inside and cat.mode == Cat.Mode.RIDE, "the front door carton arrives on the conveyor"): return
	expect(not depot.way_out._shadow.visible, "no shadow in the van while the carton rides the belt")
	await wait(56)
	if wants(&"look"): await snap("first", 1280)
	var tube: Node = depot.part(&"tube")
	var pool: Node = depot.part(&"pool")
	var took := false
	for i in 1100:
		if tube.load_body == cat: took = true
		if pool.swimming: break
		await wait()
	expect(took, "the scanner sends the first parcel through the pipe")
	expect(depot.kept(&"first").get("offered", false), "the first ride is recorded in this life")
	expect(not rewards.has(&"depot_timber"), "automatic freight gives no free city points")
	expect(pool.swimming, "the cannon lands the cat in the foam: %s" % cat.global_position)
	if wants(&"look"): await snap("swimming", 1280)
	await press("jump", 0.09)
	await put_cat(Depot.HERE)
	await wait(40)
	expect(depot.way_out._shadow.visible, "the returned carton rests on the van floor")
	if wants(&"cost"):
		await _measure("Warehouse", Depot.at(-6.4,3.65,11.92), Depot.at(2.75,3.61,-3.5))
		await _measure("Scanner", Depot.at(.55,2.49,17.28), Depot.at(0,3.85,0))
		await _measure("Track", Depot.at(4,.34,4), Depot.at(10,1,-7))
		await _measure("Cartons", Depot.at(-8.8,.33,12.9), Depot.at(-12.1,1.9,5.8))
		await _measure("Foam", Depot.at(-10.2,1.7,-8.4), Depot.at(-12.5,1.17,-9))
		await _measure("Packing", Depot.at(6,1.1,-9), Depot.at(11,2,-13))
		await _measure("Loading dock", Depot.at(-13.9,0.34,16.45), Depot.at(-14,1.05,21.6))
		await _measure("Van", Depot.at(-13.93,0.33,21.58), Depot.at(-14,0.66,23.77))
		if wants(&"look"):
			look(Depot.at(-11.06,0.31,17.87), Depot.at(-11.61,0.20,18.82), 48)
			await wait(12)
			await snap("collection", 1440)
		game_view()
	var home_part: Node = depot.part(&"home")
	expect(home_part.parcels.size() == 5 and home_part.parcels[0].can_carry, "five small parcels by the van")
	await press("meow", 0.12)
	await wait(12)
	expect(pool.clinging == 0, "meowing shakes off the foam so labels can stick")
	await _wear(&"fragile")
	await _wear(&"return")
	await put_cat(depot.way_out.box.global_position + Vector3.FORWARD * 0.84, PI)
	for i in 60:
		if depot.is_travelling: break
		await wait()
	if not expect(depot.is_travelling, "RETURN calls the van"): return
	for i in 580:
		if not depot.inside and not depot.is_travelling: break
		await wait()
	expect(not depot.inside and Props.INSIDE.has_point(cat.global_position + Vector3.UP * 0.1), "the passenger returns to the doormat")
	expect(home_part.label_home() == &"fragile", "the redelivery carries the earlier label")
	expect(not depot.way_out._shadow.visible, "no contact left in the empty cargo hold")
	expect(sound._bed.is_empty(), "the warehouse falls silent at home")
	expect(cat.rescues == saved, "no rescue was needed")
	await wait(24)
	if wants(&"look"): await snap("doormat", 1280)
	if wants(&"cost"):
		await depot.enter(&"test")
		expect(not depot.part(&"first")._offer, "the complimentary ride is only offered once")
		await get_tree().physics_frame
		depot.pulse.add(100, &"test")
		await _measure("Great sort", Depot.at(-1.7,0.35,8.2), Depot.at(0,1.62,2.25))
		game_view()
		await home()
		expect(not depot.part(&"sort").is_on() and sound._bed.is_empty(), "leaving mid-sort stops the show and audio")
	if wants(&"restart"):
		var restart := RestartChecks.new()
		add_child(restart)
		await restart.full_stop()
		passed += restart.passed
		failed += restart.failed
		restart.queue_free()
		await home()
	if wants(&"chains"):
		var chains := ChainChecks.new()
		add_child(chains)
		await chains.tour()
		passed += chains.passed
		failed += chains.failed
		chains.queue_free()
	# Leave a real test life for a separate launch of t_depot_home --only=read.
	if wants(&"gifts") and World.args.has("life"):
		var delivery := DeliveryChecks.new()
		delivery.write_only = true
		add_child(delivery)
		await delivery.go()
		passed += delivery.passed
		failed += delivery.failed
		delivery.queue_free()


func _measure(title: String, eye_at: Vector3, focus: Vector3) -> void:
	look(eye_at, focus, 57)
	await wait(24)
	await perf(title, 2.5)


func _wear(kind: StringName) -> void:
	var labels: Node = depot.part(&"labels")
	var printer := labels.get_node(String(kind).capitalize()) as Node3D
	await put_cat(printer.global_position + printer.global_basis.z * 0.36, printer.rotation.y)
	await press("paw", 0.76)
	await wait(4)
	if not expect(labels.held() == kind, "holding the printer takes a %s ticket" % kind): return
	await put_cat(Depot.HERE)
	await press("paw", 0.08)
	await wait(22)
	expect(depot.tags.has(World.cat, kind), "an empty swat applies %s to the cat" % kind)

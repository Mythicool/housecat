extends "res://tests/depot_bench.gd"
## Same lenses in the fully populated hall, including the real ride in from the house.

const Carton := preload("res://src/depot/carton.gd")


func go() -> void:
	if wants(&"ride"):
		await load_place()
		await depot.build(true)
		await put_cat(Vector3(1.35, 0.0, 4.10), -PI * 0.5)
		await press("use", 0.1)
		for tick in 1200:
			if depot.inside and not depot.is_travelling: break
			await wait()
		if not expect(depot.inside and World.cat.mode == Cat.Mode.RIDE, "riding in from the door"): return
		await wait(56)
		await snap("first", 1440)
		await wait(55)
		await snap("approach", 1440)
		await home()
	await there()
	await TexBaker.finish()
	if wants(&"hall"):
		await _view("stage", Vector3(3.2, 0.35, 9.6), Vector3(-4.0, 1.6, -4.0), 68)
		await _view("aisle", Vector3(0.0, 2.3, 16.0), Vector3(0, 2.6, 0), 70)
		await _view("out", Vector3(-3.6, 0.35, 8.6), Vector3(-0.1, 1.5, 16.0), 64)
		await _view("floor", Vector3(5.4, 0.31, 5.7), Vector3(7.1, 0.03, 2.7), 57)
		await _view("city", Vector3(-8.8, 0.33, 12.9), Vector3(-12.1, 1.9, 5.8), 72)
		await _view("mounts", Vector3(1.18, 0.30, 16.65), Vector3(0.455, 0.16, 16), 46)
		await _view("web", Vector3(0.3, 2.32, 15.55), Vector3(0.09, 2, 14.82), 48)
		await _view("reader", Vector3(0.32, 2.58, 13.97), Vector3(0.81, 2.60, 13.25), 54)
		await _view("dock", Vector3(-11.2, 0.32, 16.5), Vector3(-14.0, 0.58, 21.2), 58)
		await _view("brake", Vector3(0.47, 1.36, 5.84), Vector3(0, 0.94, 5), 48)
		await _view("scuff", Vector3(-0.9, 0.33, 7.7), Vector3(-0.1, 0.01, 6.25), 43)
	if wants(&"tube"):
		await _view("intake", Vector3(3.00, 0.30, 14.35), Vector3(2.4, 1.10, 12), 53)
		await _view("liner", Vector3(3.0, 0.50, 10.65), Vector3(2.4, 1.36, 12), 48)
		await _view("bell", Vector3(4.4, 1.22, 10.6), Vector3(2.4, 1.10, 12), 64)
	if wants(&"desk"):
		var d := Vector3(0, 5.3, -17.22)
		await _view("desk", d + Vector3(0.07, 1.37, -1.95), d + Vector3(0, 0.025, 0), 51)
		await _view("mic", d + Vector3(-1.12, 0.275, -0.51), d + Vector3(-1.52, 0.15, 0), 46)
		await _view("coffee", d + Vector3(1.23, 0.27, -0.25), d + Vector3(1.57, 0.08, 0.19), 33)
		await _view("keys", d + Vector3(-0.93, 0.30, -0.59), d + Vector3(-0.4, 0.07, 0.1), 43)
		await _view("chair", d + Vector3(1.17, 0.16, -2.08), d + Vector3(0.13, -0.34, -1.04), 45)
	if wants(&"cartons"):
		var k := Kit.new()
		for i in 3:
			Carton.into(k, Kit.put(-40.5 + i * 0.69, 0, 5.6, 16 - 12 * i), Carton.SIZE[&"middle"],
					{"seed": 29 + i, "worn": 0.35 * i, "wet": 0.7 if i == 2 else 0.0})
		var row := k.build(depot.zone(&"stage"), "TestCartons")
		await _view("row", Vector3(-0.5, 0.33, 7.0), Vector3(-0.8, 0.17, 5.6), 49)
		await _view("tape", Vector3(-1.22, 0.61, 6.04), Vector3(-0.86, 0.27, 5.62), 45)
		row.queue_free()
	if wants(&"wall"): await _wall()
	if wants(&"stop"): await _stop()
	if wants(&"dock"): await _dock()
	game_view()
	await home()
	expect(not depot.inside, "returned from the photo run")


func _view(title: String, eye: Vector3, focus: Vector3, fov: float) -> void:
	look(Depot.MIDDLE + eye, Depot.MIDDLE + focus, fov)
	await wait(12)
	await snap(title, 1440)


func _dock() -> void:
	var carton: Vector3 = depot.way_out.box.global_position
	expect(carton.distance_to(Depot.at(-14.0, 0.004, 23.0)) < 0.003, "carton seated on the cargo floor")
	expect(depot.way_out._shadow.visible, "the contact follows the carton into the waiting van")
	await _view("approach_dock", Vector3(-11.2, 0.32, 16.5), Vector3(-14.0, 0.58, 21.2), 58)
	await _view("ramp", Vector3(-13.9, 0.34, 16.45), Vector3(-14, 1.05, 21.6), 55)
	await _view("post", Vector3(-12.8, 0.47, 18.85), Vector3(-11.95, 1.2, 20.77), 56)
	await _view("shutter", Vector3(-9.35, 0.45, 18.05), Vector3(-8.35, 1.3, 20.8), 62)
	await _view("return", Vector3(-12.12, 0.44, 17.73), Vector3(-12, 0.15, 17), 43)
	await _view("return_back", Vector3(-11.35, 0.32, 16.42), Vector3(-12, 0.15, 17), 40)
	await _view("collection", Vector3(-11.06, 0.31, 17.87), Vector3(-11.61, 0.20, 18.82), 48)
	await _view("sill", Vector3(-13.55, 0.3, 19.33), Vector3(-14, 0.1, 21.20), 48)
	await _view("tail", Vector3(-14.2, 0.46, 20.1), Vector3(-14.97, 0.73, 21.3), 55)
	await _view("hinge", Vector3(-15.30, 0.73, 20.82), Vector3(-15.02, 0.99, 21.35), 49)
	await _view("bridge", Vector3(-14.25, 0.41, 20.02), Vector3(-14.08, 0.01, 20.89), 56)
	await _view("deck", Vector3(-14.10, 0.35, 21.56), Vector3(-14.44, 0.06, 22.60), 55)
	await _view("inside", Vector3(-13.93, 0.33, 21.58), Vector3(-14, 0.66, 23.77), 65)
	await _view("lining", Vector3(-13.69, 0.33, 22.17), Vector3(-14.9, 0.5, 22.68), 55)
	await _view("ceiling", Vector3(-14, 0.45, 21.4), Vector3(-14.16, 1.79, 23.0), 68)
	await _view("reverse", Vector3(-13.45, 0.35, 23.25), Vector3(-14, 0.6, 19), 62)
	await put_cat(Depot.at(-14, 0, 22.05), PI)
	await _view("board", Vector3(-13.9, 0.45, 21.13), Vector3(-14, 0.56, 23.4), 58)


func _wall() -> void:
	var city: Node = depot.part(&"city")
	var feet: MultiMesh = city._contacts.multimesh
	var first: int = city.ROW
	var count: int = city.stacks.size()
	expect(feet.instance_count == count, "one floor patch per stack")
	await put_cat(Depot.at(-12, 0, 10.6))
	city.knock(first)
	await secs(2.0)
	var clear := 0
	for i in range(first, count):
		if city.stacks[i].gone and feet.get_instance_transform(i).origin.y < 0.0: clear += 1
	expect(clear == count - first, "all %d tipped columns leave the floor clear" % clear)
	var foot: Vector3 = city.stacks[0].base
	expect(feet.get_instance_transform(0).origin.distance_to(foot) < 0.003, "the permanent plinth keeps its shadow")
	city.rebuild(&"fort")
	await put_cat(Depot.at(-4, 0, 12))
	await secs(2.6)
	var landed := 0
	for i in range(first, count):
		var s: Dictionary = city.stacks[i]
		if not s.gone and feet.get_instance_transform(i).origin.distance_to(s.target) < 0.003: landed += 1
	expect(landed == count - first, "%d contacts land at the new fort" % landed)


func _stop() -> void:
	var button: Node = depot.part(&"belts").button
	await put_cat(Depot.at(-1.6, 0, 5.7))
	var eye := Vector3(0.47, 1.36, 5.84)
	var centre := Vector3(0, 0.94, 5)
	for i in 3:
		button.press()
		await wait(9)
		expect(depot.pulse.is_stopped() and button.presses == i + 1, "stop %d" % (i + 1))
		if i == 0: await _view("pressed", eye, centre, 48)
		if i < 2: await secs(4.1)
	await secs(1.1)
	expect(button.shut and button._lid.basis.y.y > 0.999, "the third stop closes the guard")
	var top: float = button._lid.position.y + 0.0145
	expect(absf(top - 1.0) < 0.002 and button._cap.position.y + 1.0 < top - 0.029, "the cover clears the button and meets the seat")
	await _view("closed", eye, centre, 48)

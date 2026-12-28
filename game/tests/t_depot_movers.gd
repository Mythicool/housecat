extends "res://tests/depot_bench.gd"

const Motor := preload("res://src/depot/movers/motor.gd")
var fleet: Node
var cat: Cat


func go() -> void:
	await there([&"movers"])
	fleet = depot.part(&"movers")
	if not expect(fleet != null and fleet.has_method(&"file"), "the grid opens"): return
	cat = World.cat as Cat
	for part: StringName in [&"drive", &"dot", &"steer", &"file", &"labels", &"jam", &"look"]:
		if not wants(part): continue
		fleet.sleep()
		depot.tags.sleep()
		depot.pulse.sleep()
		cat.teleport(Depot.at(0, 0.02, 8.6))
		fleet.wake()
		await wait(3)
		await call("_" + part)
	await home()
	expect(not depot.inside and cat.mode != Cat.Mode.RIDE, "no ride follows the cat home")


func _drive() -> void:
	expect(fleet.all.size() == 8 and fleet.route.size() == 84, "eight movers and 84 addresses")
	var m: Motor = fleet.all[0]
	var start := m.position
	await wait(45)
	expect(absf(m.position.distance_to(start) - 0.90) < 0.06, "a calm mover drives at 1.2 m/s")
	expect(m.dot.position.distance_to(m.position - m.basis.z * 1.5) < 0.02, "the dot leads by 1.5 m")
	depot.pulse.stop()
	await wait(18)
	var at := m.position
	await wait(32)
	expect(m.position.distance_to(at) < 0.001, "the STOP button stops the wheels")
	var focused := 0
	for robot: Motor in fleet.all:
		if robot.dot.position.distance_to(cat.global_position) < 0.05: focused += 1
	expect(focused == 8, "eight red dots stare at one cat")


func _dot() -> void:
	var m: Motor = fleet.all[0]
	var box := m.load
	if not expect(is_instance_valid(box), "a real parcel rides on the lifting plate"): return
	await put_cat(m.dot.position)
	await wait(24)
	expect(m.caught == 1 and m.velocity.length() < 0.05, "catching a dot brakes the right mover")
	expect(m.load == null and not box.carried and box.position.distance_to(m.position) > 0.44, "the parcel flies on")


func _sit(m: Motor) -> void:
	await put_cat(m.position + Vector3.UP * 0.28, m.rotation.y)
	if not expect(cat.floor_body == m, "the plate is solid under the paws"): return
	hold("rest")
	await wait(3)
	release("rest")
	await wait(5)
	expect(cat.mode == Cat.Mode.RIDE and cat.stunt.on == m and fleet.driver == m, "sitting takes the wheel")


func _steer() -> void:
	var m: Motor = fleet.all[0]
	await _sit(m)
	cat.camera.yaw = 0
	await wait(36)
	var before := m.position
	await wait(30)
	expect(m.position.z < before.z - 1.1, "the driven mover follows the eye at 2.5 m/s")
	cat.camera.yaw = PI * 0.5
	await wait(42)
	expect(m.position.x < before.x - 0.6 and m.dot.position.x < m.position.x - 1.4, "turning the eye turns the spot and the mover")
	hold("jump")
	await wait(4)
	release("jump")
	expect(cat.mode != Cat.Mode.RIDE and not fleet.driver, "the jump key lets go")


func _file() -> void:
	for m: Motor in fleet.all: Bus.cute.emit(&"rub", m.position, 1.0)
	expect(fleet.file() == 8, "rub eight noses, earn eight ducklings")
	var m: Motor = fleet.all[0]
	var at := m.position
	await wait(90)
	expect(m.mood == &"friend" and m.position.distance_to(at) > 1.0, "a friend leaves the grid")
	fleet.tidy(60)
	await wait(4)
	expect(fleet.file() == 0, "the great sort dismisses the file")


func _labels() -> void:
	var m: Motor = fleet.all[0]
	depot.tags.put(m, &"fragile")
	await wait(12)
	expect(absf(m.velocity.length() - 0.36) < 0.01, "a blue label slows the mover")
	depot.tags.put(m, &"express")
	await wait(12)
	expect(m.mood == &"express" and m.orders.pace < 1.0, "the latest goal wins but both paces matter")
	depot.tags.off(m)
	depot.tags.put(m, &"dangerous")
	await wait(12)
	expect(m.mood == &"panic", "a dangerous mover flees from itself")
	depot.tags.off(m)
	depot.tags.put(cat, &"heavy")
	await wait(12)
	expect(fleet.dispatch.crew.size() == 6, "it takes six machines to lift one cat")
	depot.tags.off(cat)
	await wait(3)
	expect(fleet.dispatch.crew.is_empty(), "a missing label releases the crew")
	depot.disguise = &"box"
	fleet.dispatch.tick(3.7, 1)
	expect(fleet.dispatch.cargo == cat, "a box walking by itself attracts a courier")
	depot.disguise = &""
	await wait(3)
	expect(fleet.dispatch.crew.is_empty(), "shedding the disguise cancels pickup")


func _jam() -> void:
	# Four game seconds per 60 dispatch ticks. Record actual path length, not just
	# the final position, since completing a loop can return a mover to its start.
	var elapsed := Time.get_ticks_usec()
	var minimum := INF
	for minute in 10:
		var old: Array[float] = []
		for m: Motor in fleet.all: old.append(m.odometer)
		for turn in 900: fleet._physics_process(4.0 / 60.0)
		for m: Motor in fleet.all: minimum = minf(minimum, m.odometer - old[m.number])
		expect(minimum > 0.6, "minute %d, least travel %.2f m" % [minute + 1, minimum])
	print("  movers, 9000 ticks, mean %.3f ms" % ((Time.get_ticks_usec() - elapsed) / 9000000.0))


func _look() -> void:
	var m: Motor = fleet.all[0]
	await _sit(m)
	depot.pulse.hold(&"photo", 0)
	await wait(42)
	var t := m.transform
	look(t * Vector3(-0.94, 0.34, -1.48), t * Vector3(0, 0.31, 0), 44.0)
	await wait(15)
	await snap("passenger", 1280)
	look(t * Vector3(1.45, 0.42, -2.5), t * Vector3(0, 0.16, -0.64), 56.0)
	await wait(15)
	await snap("dot", 1280)
	depot.pulse.release(&"photo")
	await perf("Eight movers", 3.0)

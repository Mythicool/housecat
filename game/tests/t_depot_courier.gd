extends "res://tests/depot_bench.gd"
## A gift restored on the living room floor, without ever building the hall.
const Goods := preload("res://src/depot/home/gifts.gd")
const Courier := preload("res://src/depot/home/courier.gd")
const FLOOR := Vector3(-3.30, 0.005, 0.40)
const PICKUP := FLOOR + Vector3.FORWARD * 0.32
var robot: Prop
var toy: Prop
var van: Courier
var layers: Array
var cat: Cat


func go() -> void:
	await load_place([&"home"])
	cat = World.cat as Cat
	await put_cat(FLOOR + Vector3.BACK * 1.22)
	var before := Props.all.size()
	robot = Goods.open(2, Transform3D(Basis.IDENTITY, FLOOR), 1)
	toy = Props.make(&"ball", Transform3D(Basis.IDENTITY, PICKUP))
	layers = [toy.collision_layer, toy.collision_mask, toy.freeze_mode, toy.gravity_scale]
	van = Courier.new()
	robot.add_child(van)
	van.setup(robot)
	expect(robot.can_carry and absf(robot.look.box.size.z - 0.18) < 0.01, "the pocket mover fits in the mouth")
	for mark: StringName in [&"surprise", &"depot_gift"]:
		toy.set_meta(mark, 0)
		expect(not van._fits(toy), "do not repackage a %s" % mark)
		toy.remove_meta(mark)
	expect(toy.claim(&"mouth") and not van._fits(toy), "a carryable already spoken for is off limits")
	toy.unclaim(&"mouth")
	if await _loaded():
		await _deliver()
		await _dot()
		await _interrupt()
	if is_instance_valid(robot): robot.queue_free()
	toy.queue_free()
	await wait(3)
	expect(Props.all.size() == before, "no extra prop or packing material persists after removal")


func _loaded() -> bool:
	for tick in 120:
		if van.cargo != null: break
		await get_tree().physics_frame
	if not expect(van.cargo == toy and toy.carried and toy.claimed_by == Courier.OWNER,
			"the mover reaches and claims the ball, mover %s ball %s" % [robot.global_position, toy.global_position]): return false
	expect(toy.freeze and toy.collision_layer == 0 and toy.collision_mask == 0, "only the lifting plate carries the ball")
	return true


func _back(why: String) -> void:
	expect(not toy.carried and not toy.freeze and toy.claimed_by == &"", "%s lets the toy go" % why)
	expect(layers == [toy.collision_layer, toy.collision_mask, toy.freeze_mode, toy.gravity_scale], "%s restores collision and gravity" % why)
	expect(toy.global_position.distance_to(PICKUP) < 0.025, "%s returns the same ball to its address %s" % [why, toy.global_position])


func _deliver() -> void:
	var carried := 0.0
	var packed := false
	for tick in 245:
		if van.deliveries > 0: break
		carried = maxf(carried, toy.global_position.distance_to(PICKUP))
		if van._box.visible and van.cargo == toy: packed = true
		await get_tree().physics_frame
	expect(carried > 0.32 and packed, "the ball rides away before the box appears (%.3f m)" % carried)
	expect(van.deliveries == 1 and van._box.visible and van._box.global_position.distance_to(PICKUP) < 0.025, "one open box at the pickup address")
	_back("A full round trip")
	if World.arg("only").split(",").has("look"):
		look(FLOOR + Vector3(0.34, 0.24, -0.58), FLOOR + Vector3(0, 0.036, -0.21), 42.0)
		await wait(5)
		await snap("smallest_mover", 1280)


func _dot() -> void:
	if not expect(van.dot.visible, "a red spot leads the little mover"): return
	var first := van.dot.global_position
	await secs(0.18)
	expect(first.distance_to(van.dot.global_position) > 0.01, "the light darts about while parked")
	var paw := cat.get_node(^"Paw") as CatPaw
	paw.swatted.emit(null, van.dot.global_position)
	expect(van.catches == 1 and not van.dot.visible, "one swat catches the light")
	await secs(1.5)
	expect(van.dot.visible, "the light comes back")
	await put_cat(van.dot.global_position)
	expect(van.catches == 2, "landing on the dot catches it too")
	await put_cat(FLOOR + Vector3.BACK * 1.22)
	await secs(1.5)


func _interrupt() -> void:
	van.activate()
	if not await _loaded(): return
	van.stop()
	van.stop()
	_back("Stopping twice before travel")
	await secs(0.25)
	expect(not van.dot.visible and van.cargo == null and not van.is_physics_processing(), "nothing restarts while away")
	van.activate()
	if not await _loaded(): return
	Bus.spells_end.emit(&"pause")
	_back("Pausing before delivery")
	if not await _loaded(): return
	# Picking up the courier must never let it smuggle a second prop along.
	cat.teleport(robot.global_position + Vector3(0, 0.025, 0.32), 0.0)
	var mouth := cat.get_node(^"Mouth") as CatMouth
	mouth._grab(robot)
	if not expect(cat.holding == robot and van.cargo == null and not van.dot.visible, "the mouth can take a loaded mover alone"): return
	_back("Picking up the mover")
	mouth.drop()
	van.stop()
	await put_cat(FLOOR + Vector3.BACK * 1.22)
	robot.global_transform = Transform3D(Basis.IDENTITY, FLOOR)
	robot.linear_velocity = Vector3.ZERO
	robot.angular_velocity = Vector3.ZERO
	robot.reset_physics_interpolation()
	van.activate()
	if not await _loaded(): return
	robot.queue_free()
	await wait(3)
	_back("Removing the mover in transit")

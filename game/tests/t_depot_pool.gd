extends "res://tests/depot_bench.gd"

class Plug extends Node3D:
	var brakes := 0.0
	var recoil := Vector3.ZERO

var cat: Cat
var tube: Node
var pool: Node


func go() -> void:
	await there([&"pool", &"tube"])
	cat = World.cat
	tube = depot.part(&"tube")
	pool = depot.part(&"pool")
	if not expect(tube != null and pool != null, "the pool and the tube are both present"): return
	if wants(&"shot"):
		for i in 3:
			await put_cat(Depot.at(2.4, 0, 12))
			expect(tube.load_body == cat, "the inlet took the cat, round %d" % i)
			await _ticks(405)
			expect(pool.swimming and cat.global_position.distance_to(Depot.at(-12.5, 1.1, -9)) < 2.45, "a real flight lands in foam at %s" % cat.global_position)
			await put_cat(Depot.at(0, 0, 8))
			await _ticks(50)
	if wants(&"swim"):
		await put_cat(Depot.at(-12.5, 1.2, -9))
		expect(pool.swimming, "the cat swims")
		var before := cat.global_position
		hold("forward")
		await _ticks(64)
		release("forward")
		expect(cat.global_position.distance_to(before) > 0.55, "the paws paddle through the foam")
		hold("jump")
		await _ticks(5)
		release("jump")
		expect(not pool.swimming, "jumping frees the cat")
	if wants(&"cling"):
		pool.cling(40)
		expect(pool.clinging == 30 and not depot.tags.can_wear(cat), "a coat full of peanuts sheds labels")
		cat.meow()
		await _ticks(4)
		expect(pool.clinging == 0 and depot.tags.can_wear(cat), "a meow shakes the foam off")
	if wants(&"aim"):
		await put_cat(Depot.at(0, 0, 8))
		expect(tube.swallow(cat), "the gun loads")
		await _ticks(238)
		cat.camera.yaw += 0.28
		await _ticks(3)
		hold("jump")
		await _ticks(4)
		release("jump")
		expect(cat.mode == Cat.Mode.FALL and cat.velocity.z > 2.0, "jump fires in the chosen direction before timeout")
		await _ticks(125)
	if wants(&"cork"):
		var motor := Plug.new()
		depot.zone(&"grid").add_child(motor)
		motor.add_to_group(&"depot_mover")
		motor.position = Depot.at(2.4, 0, 12)
		if not is_instance_valid(tube.load_body):
			tube._next = 0.0
			await _ticks(2)
		var mail := tube.load_body as Prop
		expect(mail != null and mail.carried, "an automatic parcel is in flight")
		expect(tube.swallow(motor) and tube.is_plugged, "a mover clears the automatic parcel but cannot fit")
		expect(not tube.swallow(cat) and tube.load_body == motor, "a cork blocks the rider")
		await _ticks(170)
		expect(tube.is_plugged and motor.recoil == Vector3.ZERO, "the plug holds until the whistle ends")
		await _ticks(18)
		expect(not tube.is_plugged and motor.recoil.length() > 14.0, "pressure builds for three seconds and the mover pops free")
		if is_instance_valid(mail) and expect(tube.swallow(mail), "the parcel can be posted again"):
			expect(not tube.swallow(motor) and tube.load_body == mail, "a mover cannot interrupt a manually posted parcel")
			tube.fire(mail)
		motor.queue_free()
	if wants(&"dive"):
		await put_cat(Depot.at(-12.5, 8.2, -9))
		await _ticks(80)
		expect(pool.swimming and pool.clinging >= 16, "a seven metre dive throws a crown of peanuts")
	if wants(&"look"):
		await put_cat(Depot.at(-12.5, 1.2, -9))
		await sheet("pool", [
			[Depot.at(-10.2, 1.7, -8.4), Depot.at(-12.5, 1.17, -9)],
			[Depot.at(4, 0.33, 14), Depot.at(2.4, 1.9, 12), 75],
			[Depot.at(-10, 4, -4), Depot.at(-13, 3, -9), 74],
			[Depot.at(-3, 9.3, -10), Depot.at(1, 9, -11)]], 2, 650)
	await home()
	expect(not tube.is_plugged and pool.clinging == 0, "the house has no foam or tube ride")


func _ticks(ticks: int) -> void:
	for i in ticks: await get_tree().physics_frame

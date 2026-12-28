extends "res://tests/depot_bench.gd"
## Real physics frames, including the handoff from static tread to ride and back.

var belts: Node
var cat: Cat


func go() -> void:
	await there([&"belts"])
	belts = depot.part(&"belts")
	cat = World.cat
	if not expect(belts != null, "the conveyor has been installed"): return
	if wants(&"ride"): await _ride()
	if wants(&"run"): await _run_against()
	if wants(&"chute"): await _chute()
	if wants(&"load"): await _load()
	if wants(&"stop"): await _stop()
	if wants(&"loop"): await _loop()
	if wants(&"look"): await _look()
	if wants(&"cost"): await perf("Belts")
	await home()


func _ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


func _ride() -> void:
	var bad := 0.0
	for i in 200:
		var s: float = -9.0 + (belts.course.length + 9.0) * i / 200.0
		bad = maxf(bad, absf(s - belts.near(belts.point(s).origin)))
	expect(bad < 0.005, "the hatch, the two turns and all the straights agree to %.4f m" % bad)
	await put_cat(Depot.at(4.5, 2.18, 9.4))
	var before: float = belts.near(cat.global_position)
	await _ticks(1200)
	var got: float = belts.near(cat.global_position) - before
	expect(absf(got - 16.0) < 0.02, "20 seconds up the incline, %.4f m carried, cat at %s" % [got, cat.global_position])
	await put_cat(Depot.at(0, 2, 16))
	depot.pulse.hold(&"reverse_test", -0.8)
	await _ticks(90)
	var at := cat.global_position
	await _ticks(60)
	expect(cat.global_position.z > at.z + 0.75, "the baggage line also runs backwards")
	depot.pulse.release(&"reverse_test")
	await _ticks(75)


func _run_against() -> void:
	await put_cat(Depot.at(-4.5, 1, 4))
	depot.pulse.hold(&"treadmill_test", 1.6)
	await _ticks(35)
	hold("forward")
	hold("run")
	await _ticks(90)
	var before := cat.global_position
	await _ticks(610)
	release("run")
	release("forward")
	expect(cat.global_position.distance_to(before) < 0.15 and cat.speed > 4.5, "running into the fast lane holds the cat in place, %s to %s" % [before, cat.global_position])
	depot.pulse.release(&"treadmill_test")


func _chute() -> void:
	await put_cat(Depot.at(0, 7.5, -4.45), PI)
	await _ticks(105)
	expect(cat.mode == Cat.Mode.RIDE and cat.stunt.on == belts.slide and cat.global_position.y < 6.8, "belly first down the spiral, %s" % cat.global_position)
	hold("jump")
	await _ticks(6)
	release("jump")
	expect(cat.mode != Cat.Mode.RIDE, "one jump leaves the chute")
	await put_cat(Depot.at(0, 7.5, -4.45), PI)
	await _ticks(390)
	expect(cat.global_position.x < -40.0 and absf(cat.global_position.y - 1.0) < 0.12, "the slide spits the cat onto the fast lane at %s" % cat.global_position)


func _load() -> void:
	var hits := []
	var track := func(p: Prop, at: StringName) -> void:
		if p != null and at == &"city": hits.append(p)
	# Watch from beside the transfer gap. Measure the flight, since the new
	# carton wall can bounce a parcel back across the gap after impact.
	await put_cat(Depot.at(-5.65, 0, 5.9))
	belts.passed.connect(track)
	belts.drop(&"small", belts.course.push_at - 2.4)
	var west := 0.0
	for i in 180:
		await get_tree().physics_frame
		for box: Prop in hits:
			if is_instance_valid(box): west = maxf(west, Depot.MIDDLE.x - box.global_position.x)
	belts.passed.disconnect(track)
	expect(west > 5.55, "the pusher diverts a real parcel west, %d dispatched, %.2f m west of centre" % [hits.size(), west])
	expect(belts.freight.real > 0 and belts.freight.real <= 16, "nearby loads have bodies, with the limit respected")
	var p := preload("res://src/depot/carton.gd").loose(Transform3D(Basis.IDENTITY, Depot.at(0, 2.015, 18)), &"small")
	p.touch(&"cat")
	await _ticks(75)
	expect(p.global_position.z < 17.5, "an ordinary loose carton rides without a script, z=%.3f" % p.global_position.z)
	p.queue_free()


func _stop() -> void:
	var button: Node = belts.button
	for i in 3:
		await put_cat(Depot.at(0, 1.12, 5))
		await _ticks(26)
		expect(depot.pulse.is_stopped() and is_zero_approx(depot.pulse.speed), "the paw on STOP halts every motor, hit %d" % (i + 1))
		await put_cat(Depot.at(0, 0, 6.3))
		await _ticks(255)
		expect(not depot.pulse.is_stopped() and depot.pulse.speed > 0.0, "the motors start again")
	expect(button.shut, "the guard shuts on the third stop")
	await put_cat(Depot.at(0, 1, 5))
	expect(not depot.pulse.is_stopped() and cat.is_warm(), "the closed lid is warm")
	cat.do_verb(&"sit")
	await _ticks(70)
	expect(depot.pulse.is_stopped(), "sitting on the lid stops the line too")
	await put_cat(Depot.at(0, 0, 6.3))
	await _ticks(300)


func _loop() -> void:
	var start: int = belts.slide.loops
	var rescues := cat.rescues
	depot.pulse.hold(&"loop_test", 2.4)
	await put_cat(Depot.at(0, 2, 16))
	for i in 100:
		await _ticks(60)
		if i % 4 == 0: print("  lap ", i, " ", cat.mode, " ", cat.global_position, " s ", belts.slide.place, " laps ", belts.slide.loops)
		if belts.slide.loops >= start + 3 or cat.global_position.y < 0.3: break
	expect(belts.slide.loops >= start + 3, "three trips round the real loaded line, cat at %s" % cat.global_position)
	expect(cat.rescues == rescues, "no rescue")
	depot.pulse.release(&"loop_test")


func _look() -> void:
	await put_cat(Depot.at(0, 2, 16))
	await sheet("belts", [
		[Depot.at(0.12, 2.35, 16.5), Depot.at(0, 3.5, 0), 72],
		[Depot.at(2.8, 0.3, 6.3), Depot.at(0, 3.25, 0.5), 73],
		[Depot.at(0.5, 1.3, 5.61), Depot.at(0, 0.93, 5), 54],
		[Depot.at(-2.5, 7.9, -5.2), Depot.at(-0.2, 5.8, -2), 68]], 2, 700, 12)

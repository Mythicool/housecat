extends "res://tests/depot_bench.gd"
## Walk the four keys, then let the microphone conduct a second pass.
var desk: Node3D
var _awards := {}


func _added(why: StringName, amount: float) -> void:
	_awards[why] = _awards.get(why, 0.0) + amount


func go() -> void:
	await there([&"desk", &"labels", &"tube", &"belts", &"movers"])
	desk = depot.part(&"desk")
	if wants(&"copy"): await _walk()
	await home()
	if wants(&"short"):
		await there()
		await _short()
		await home()
		expect(desk._notes.is_empty() and not desk._recording and desk._echo < 0, "leaving erases the tape")


func _start() -> bool:
	await put_cat(desk.centre + Vector3(-1.55, 0.04, 0), PI)
	await press("meow", 0.12)
	await wait(6)
	return expect(desk._recording and desk._notes.is_empty(), "meowing at the microphone opens a blank recording")


func _walk() -> void:
	depot.pulse.fuss_added.connect(_added)
	if not await _start(): return
	var cat := World.cat as Cat
	var printer: Node = depot.part(&"labels").get_node(^"Heavy")
	var before: int = printer.printed
	hold("forward")
	for tick in 150:
		cat.camera.yaw = -PI / 2
		if cat.global_position.x > desk.centre.x + 0.83: break
		await get_tree().physics_frame
	release("forward")
	await wait(4)
	if not expect(desk._notes == [0,1,2,3] and not desk._recording, "one walk records the four machines in order %s" % [desk._notes]): return
	expect(depot.pulse.goal_speed() == 1.2 and desk.dance > 0.0, "the first pass changes the belt and calls a dance")
	expect(_awards.get(&"desk", 0.0) == 20.0, "each real step scores five desk points")
	# Step clear of the last key before the cat can settle into a loaf,
	# which intentionally presses all four keys again.
	await put_cat(desk.centre + Vector3(1.54, 0.04, -0.12), PI)
	if wants(&"look"):
		look(desk.centre + Vector3(-0.12, 1.36, -1.66), desk.centre, 58)
		eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		await wait(12)
		await snap("console", 1100)
	depot.pulse.stop(0.9)
	var clock: float = desk._clock
	await wait(30)
	expect(desk._clock == clock and desk._next == 0, "STOP holds the next beat")
	var heard: Array[int] = []
	var ticks: Array[int] = []
	_awards.clear()
	for tick in 300:
		await get_tree().physics_frame
		if desk._next > heard.size():
			heard.append(desk._echo)
			ticks.append(tick)
		if heard.size() == 4: break
	if expect(heard == [0,1,2,3], "the desk echoes each step once %s" % [heard]):
		var elapsed: float = desk._times[3] - desk._times[0]
		expect(absf(float(ticks[3] - ticks[0]) / Engine.physics_ticks_per_second - elapsed) < 0.04, "the echo keeps the cat's rhythm")
		expect(depot.pulse.goal_speed() == 2.4 and desk.dance > 7.0, "the second pass speeds up the belt and calls another dance")
		if wants(&"look"): await snap("echo", 1100)
	await wait(45)
	expect(printer.printed == before + 2, "the black printer fired twice")
	print("  hall activity during playback ", _awards)
	expect(not _awards.has(&"desk"), "the replay adds no second desk award")
	depot.pulse.fuss_added.disconnect(_added)
	expect(desk._notes.is_empty() and desk._echo < 0, "the desk releases the keys at the end of the replay")
	if eye:
		game_view()
		eye.queue_free()


func _short() -> void:
	if not await _start(): return
	await put_cat(desk.centre + Vector3(-0.98, 0.04, 0), PI)
	await wait(370)
	expect(not desk._recording and desk._notes == [0], "one held key closes as a single note after six seconds")
	await wait(100)
	expect(depot.pulse.goal_speed() == 2.4 and desk._notes.is_empty(), "a short recording plays just once")
	await _start()

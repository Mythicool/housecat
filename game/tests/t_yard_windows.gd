extends Bench
## Exterior visibility from the lawn. --pictures compares unrestricted views
## with the identical cameras through the windows. --measure times both in
## one warmed session. The scheduler should give this test the whole GPU.

var view: VisibleRooms
var shared: Array[StringName]
const SOUTH := [&"living", &"entry", &"bedroom"]
const HOME := Vector3(-1.1, 0.04, 11.9)


func go() -> void:
	World.set_state(&"playing")
	World.clock.set_time(10)
	World.clock.speed = 0.0
	view = World.house.view
	if not expect(view != null, "house visibility enabled"): return
	shared = view.also.duplicate()
	var side := Plan.BOUNDS.end.x + 0.2
	for pos: Vector3 in [Vector3(side, 0.2, 10), Vector3(-side, 0.2, 10), Vector3(-4.2, 0.3, 5.1), Vector3(0, 0, -12)]:
		view.look(pos)
		expect(view.seen.size() == Plan.ROOMS.size(), "other facades and thresholds stay visible at %s" % pos)
	var gaps := []
	for j in 18:
		for i in 27:
			var p := Vector3(-6.5 + i * 0.5, 0.3, 5.35 + j * 0.58)
			view.look(p)
			if not view.seen.has_all(SOUTH): gaps.append(p)
	expect(gaps.is_empty(), "all south rooms stay furnished across the lawn")
	view.look(HOME)
	print("  rooms from lawn ", view.seen.keys())
	expect(view.seen.size() < Plan.ROOMS.size(), "hidden rooms behind south windows are culled")
	var remote := &""
	for r: StringName in Plan.ROOMS:
		if not view.seen.has(r): remote = r
	if remote != &"":
		view.also.append(remote)
		view.look(HOME)
		expect(view.seen.has(remote), "a second camera still sees %s" % remote)
		view.also.erase(remote)
	expect(view.reached(HOME).is_empty(), "exterior light reach stays separate")
	var y: float = World.house.garden.snow_level(-1.1, 10.9)
	World.cat.teleport(Vector3(-1.1, y + 0.018, 10.9), 0.0)
	World.cam.yaw = 0.0
	World.cam.pitch = 0.18
	World.cam.snap()
	await wait(30)
	if World.args.has("measure"):
		var samples := []
		for full: bool in [true, false, false, true]:
			await _rooms(full)
			samples.append(await perf("lawn %s" % ("all" if full else "windows"), 3.0))
		print("  camera ", World.cam.global_position, " rooms ", view.seen.keys())
		print("  pooled draws all %.1f, windows %.1f" % [(samples[0].draws + samples[3].draws) * 0.5, (samples[1].draws + samples[2].draws) * 0.5])
	if World.args.has("pictures"):
		World.house.garden.snowfall = 0.0
		for h: float in [10.0, 19.0]:
			World.clock.set_time(h)
			var pair: Array[Image] = []
			for camera: Array in [
				[HOME, Vector3(-1.15, 0.68, 5.0), 56.0],
				[Vector3(-2.97, 0.48, 7.13), Vector3(-3.80, 0.98, 4.6), 54.0],
				[Vector3(4.15, 0.64, 7.95), Vector3(3.22, 1.1, 5.0), 54.0]]:
				look(camera[0], camera[1], camera[2])
				for full: bool in [true, false]:
					await _rooms(full)
					pair.append(await picture(700))
			paste("windows_%d" % int(h), pair, 2)
	view.also.assign(shared)
	game_view()


func _rooms(full: bool) -> void:
	# Include all room geometry using the second-camera path. Disabling
	# visibility globally would also force unrelated lamps on.
	if full: view.also.assign(Plan.ROOMS.keys())
	else: view.also.assign(shared)
	view.look(get_viewport().get_camera_3d().global_position)
	# Allow the previous rooms' half-second linger and temporal lighting.
	await secs(0.70)
	await wait(12)

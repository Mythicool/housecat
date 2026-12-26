extends Bench
## --auto=t_clouds --mods=core,gen,house,props  [--pictures] [--film] [--measure] [--profile]
## Change the day with the clock held at the same hour. The two views then have
## identical sun angles, lamps and exposure rules, with different cloud positions.

var light: HouseLight


func go() -> void:
	light = World.light
	World.clock.running = false
	light.overcast = 0.0
	var days := _extremes(11.0)
	var nights := _extremes(0.5)
	_checks(days, nights)
	if DisplayServer.get_name() == "headless": return
	if World.args.has("pictures"):
		await _pictures(11.0, days, "day")
		_probe_heights()
		await _pictures(0.5, nights, "night")
	if World.args.has("film"): await _film()
	if World.args.has("profile"): await _profile(days.y)
	if World.args.has("measure"):
		look(Vector3(-0.4, 0.35, -0.2), Vector3(-5.6, 0.6, 3.6), 64.0)
		World.clock.set_time(11.0, days.y)
		await light.settle()
		World.clock.running = true
		var speed := await perf("moving sky", 3.0)
		expect(speed.fps >= 60.0, "the clock runs at full speed")


## Same camera, day, probe age and number of frames. Reverse the order on
## the second pass. Step time explicitly so a faster run sees the same sky.
## --measure above still uses the game's real clock and the usual Bench timer.
func _profile(day: int) -> void:
	var rooms := load("res://tests/t_rooms.gd")
	var cap := Engine.max_fps
	Engine.max_fps = 0
	var vp := get_viewport()
	print("  lighting profile %s, scale %.2f, MSAA %d, SSAO %s, SSR %s, fog %s" % [
		vp.get_visible_rect().size, vp.scaling_3d_scale, vp.msaa_3d, light.env.ssao_enabled, light.env.ssr_enabled, light.env.volumetric_fog_enabled])
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	for room in World.arg("look", "living,bedroom").split(","):
		var v: Array = rooms.VIEWS[room][1]
		look(v[0], v[1], v[2])
		World.clock.set_time(11.0, day)
		await light.settle(180)
		for moving: bool in [false, true, true, false]:
			World.clock.set_time(11.0, day)
			await light.settle(96)
			await _sample(room, moving)
	Engine.max_fps = cap
	_probe_heights()


## The exposure readback already contains the green coefficients. Check each
## room at every height after settling, without a synchronous GPU transfer.
func _probe_heights() -> void:
	var seen := light.bounce._seen
	if not expect(seen.size() == Bounce.CELLS.x * Bounce.CELLS.y * Bounce.CELLS.z * 8, "complete probe volume"): return
	var lit := 0
	for g in Bounce.GRID:
		for y in Bounce.CELLS.y:
			var energy := 0.0
			for z in g.z:
				for x in g.y: energy += seen.decode_half(Bounce._place(g.x + x, y, z))
			if is_finite(energy) and energy > 0.0: lit += 1
	expect(lit == Bounce.ROOMS * Bounce.CELLS.y, "daylight reaches all %d room layers" % lit)


func _sample(room: String, moving: bool) -> void:
	const FRAMES := 192
	var vp := get_viewport().get_viewport_rid()
	var frame := PackedFloat64Array()
	var gpu := 0.0
	var cpu := 0.0
	var bounce := Vector2.ZERO
	var draws := 0
	var shadows := 0
	var start := Time.get_ticks_usec()
	var last := start
	for i in FRAMES:
		if moving: World.clock.set_time(11.0 + (i + 1) / 5400.0)
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frame.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		bounce += light.bounce.cost()
		draws += RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		shadows += RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	frame.sort()
	print("  profile %s %s %.1f fps, p50 %.2f p95 %.2f ms, GPU %.3f probes %.3f reflections+copy %.3f render CPU %.3f ms, draws %.1f + %.1f shadow" % [
		room, "moving" if moving else "held", FRAMES * 1e6 / (last - start), frame[FRAMES / 2], frame[ceili(FRAMES * 0.95) - 1],
		gpu / FRAMES, bounce.x / FRAMES, bounce.y / FRAMES, cpu / FRAMES, float(draws) / FRAMES, float(shadows) / FRAMES])
	var end_hour := 11.0 + (FRAMES / 5400.0 if moving else 0.0)
	expect(is_equal_approx(World.clock.hour, end_hour) and gpu > 0.0, "rendered the matched clock interval")


func _extremes(hour: float) -> Vector2i:
	var best := -INF
	var worst := INF
	var days := Vector2i.ZERO
	for day in range(1, 33):
		World.clock.set_time(hour, day)
		light._follow_clock(false)
		var energy := light._ray_light.x
		if energy > best:
			best = energy
			days.x = day
		if energy < worst:
			worst = energy
			days.y = day
	expect(worst > 0.0 and worst < 0.6 * best, "hour %.1f, days %s, beam %.3f to %.3f" % [hour, days, best, worst])
	return days


func _checks(days: Vector2i, nights: Vector2i) -> void:
	expect(WinterClouds.drift(1, 24.0) == WinterClouds.drift(2, 0.0), "no wind jump at midnight")
	World.clock.set_time(11.0, days.x)
	light._follow_clock(true)
	var direct := light.sun.light_energy
	var snow := light.sky_down
	var zenith := light.sky_up
	var size := light.sun.light_angular_distance
	World.clock.set_time(11.0, days.y)
	light._follow_clock(false)
	expect(light.sky_down.y < snow.y and light.sky_up.y > zenith.y, "less glare from snow and more diffuse skylight in shade")
	expect(light.sun.light_angular_distance > size, "the solar penumbra widens")
	expect(is_equal_approx(light._ray_light.x, light.sun.light_energy), "bounce probes see the shaded sun")
	World.clock.set_time(11.0, days.x)
	light._follow_clock(false)
	expect(is_equal_approx(light.sun.light_energy, direct), "returning to a saved time restores the light")
	for sample: Vector2 in [Vector2(11.0, days.x), Vector2(11.0, days.y), Vector2(0.5, nights.x), Vector2(0.5, nights.y)]:
		World.clock.set_time(sample.x, int(sample.y))
		var previous := INF
		var dimmer := true
		for i in 21:
			light.overcast = i * 0.05
			dimmer = dimmer and light._ray_light.x <= previous
			previous = light._ray_light.x
		expect(dimmer, "increasing snow never brightens a beam at %.1f on day %d" % [sample.x, sample.y])
	World.clock.set_time(11.0, days.x)
	light._follow_clock(true)
	expect(is_zero_approx(light.sun.light_energy) and light._ray_light.is_zero_approx(), "snowstorm blocks the whole beam")
	light.overcast = 0.0
	World.clock.set_time(0.5, nights.x)
	light._follow_clock(true)
	var lamp: Light3D = light.lamps[&"street"].light
	var energy := lamp.light_energy
	World.clock.set_time(0.5, nights.y)
	light._follow_clock(false)
	expect(lamp.light_energy == energy and light.is_on(&"street"), "moon shadow leaves the street lamp alone")
	expect(light._ray_to.is_equal_approx(light.moon.global_basis.z) and light.sun.light_energy == 0.0, "only the moon supplies the night beam")
	var last := 0.0
	var peak := 0.0
	var span := Vector2(1.0, 0.0)
	for i in 1801:       # three hours at ten samples per real second
		var h := 10.0 + i / 600.0
		var cloud := light.clouds.cover(HouseLight.sun_at(h), WinterClouds.drift(1, h), 0.0)
		if i > 0: peak = maxf(peak, absf(cloud - last))
		span = Vector2(minf(span.x, cloud), maxf(span.y, cloud))
		last = cloud
	expect(span.y - span.x > 0.65 and peak < 0.08, "morning cover %s, largest change in 100 ms %.4f" % [span, peak])
	light._follow_clock(true)


func _pictures(hour: float, days: Vector2i, label: String) -> void:
	var frames: Array[Image] = []
	var views := [
		[Vector3(-5.4, 0.35, 4.0), Vector3(-1.0, 0.6, 0.6), 64.0],
		[Vector3(-3.3, 0.32, -0.4), Vector3(-2.2, 0.5, 4.4), 64.0],
		[Vector3(4.6, 0.35, 4.5), Vector3(4.6, 0.6, -0.8), 64.0],
	]
	for view: Array in views:
		look(view[0], view[1], view[2])
		for day: int in [days.x, days.y]:
			World.clock.set_time(hour, day)
			await light.settle(105)
			frames.append(await picture(720))
	var outside := Vector3(-4.0, 2.8, 7.5)
	look(outside, outside + light._ray_to, 55.0)
	for day: int in [days.x, days.y]:
		World.clock.set_time(hour, day)
		await light.settle(75)
		frames.append(await picture(720))
	paste(label, frames, 2)
	var change := 0.0
	for y in range(0, frames[0].get_height(), 4):
		for x in range(0, frames[0].get_width(), 4):
			change += absf(frames[0].get_pixel(x, y).get_luminance() - frames[1].get_pixel(x, y).get_luminance())
	change *= 16.0 / (frames[0].get_width() * frames[0].get_height())
	expect(change > 0.002, "%s living room mean absolute luminance change %.4f" % [label, change])


## Find a natural clearing on the first morning. Advance at two times game speed
## when viewed at 24 fps. Keep probe history throughout the transition.
func _film() -> void:
	var start := 0.0
	var best := -INF
	for i in 400:
		var h := 10.0 + i / 200.0
		var before := light.clouds.cover(HouseLight.sun_at(h), WinterClouds.drift(1, h), 0.0)
		var after := light.clouds.cover(HouseLight.sun_at(h + 0.20), WinterClouds.drift(1, h + 0.20), 0.0)
		if before - after > best:
			best = before - after
			start = h - 0.033
	look(Vector3(-5.4, 0.35, 4.0), Vector3(-1.0, 0.6, 0.6), 64.0)
	World.clock.set_time(start, 1)
	await light.settle(150)
	var low := INF
	var high := 0.0
	for frame in 192:
		World.clock.set_time(start + frame / 720.0)
		await wait(2)
		var shot := await picture(960)
		shot.save_jpg(dir.path_join("clearing_%03d.jpg" % frame), 0.93)
		low = minf(low, light.sun.light_energy)
		high = maxf(high, light.sun.light_energy)
	expect(high > low * 2.0, "continuous morning from %.3f, sunlight %.2f to %.2f" % [start, low, high])

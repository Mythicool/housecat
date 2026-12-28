extends Bench
## QUIET=1 TAG=steady bash tools/gd.sh 420 --resolution 2560x1440 --audio-driver Dummy -- --auto=t_sustained --ui --mind --fresh
## Uses real frame intervals in the garden and both kitchen views. --duration=12 seconds per view.
## --measure records misses without failing the run, --place=kitchen or --place=garden selects one area.
## Clock time stays fixed so the light stays comparable. The cat, Robin and the other systems keep running.

const ROOMS := preload("res://tests/t_rooms.gd")
const BUDGET := 1000.0 / 60.0
const CASES := [["garden", 10], ["kitchen", 13], ["kitchen", 19]]


func go() -> void:
	var vp := get_viewport()
	var duration := maxi(10, int(World.arg("duration", "12")))
	var place := World.arg("place")
	if not expect(place in ["", "kitchen", "garden"], "choose kitchen or garden"): return
	if not expect(World.cat and World.human and World.light and World.ui and World.human.mind, "requires cat, Robin, lighting, --ui and --mind"): return
	if not expect(DisplayServer.get_name() != "headless" and vp.get_visible_rect().size == Vector2(2560, 1440)
			and is_equal_approx(vp.scaling_3d_scale, 1.0) and int(Cfg.v("video/quality")) == 2, "native 1440p High"): return
	if not expect(not OS.get_cmdline_args().has("--fixed-fps"), "measured in real time"): return
	World.set_state(&"playing")
	await secs(10.0)
	var running: bool = World.clock.running
	World.clock.running = false
	for pair: Array in CASES:
		var room: String = pair[0]
		var hour: int = pair[1]
		if place != "" and place != room: continue
		World.clock.set_time(float(hour))
		if room == "garden":
			World.cat.teleport(Vector3(-1.1, 0.25, 10.9), 0.0)
			game_view()
		else:
			var v: Array = ROOMS.VIEWS[room][1]
			look(v[0], v[1], v[2])
			ROOMS.bring(v[0], v[1])
		await World.light.settle(90)
		await secs(4.0 if room == "garden" else 2.0)
		var stem := "%s_%s%d" % [World.arg("side_name", "steady").validate_filename(), room, hour]
		await _time_view(stem, duration)
		await snap(stem, 800)
	World.clock.running = running


func _time_view(stem: String, seconds: int) -> void:
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var cap := Engine.max_fps
	Engine.max_fps = 0
	await wait(20)
	var stamps: Array[int] = []
	var frame: Array[float] = []
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	var visible: Array[int] = []
	var shadow: Array[int] = []
	var bins: Array[int] = []
	bins.resize(seconds)
	bins.fill(0)
	var tree := get_tree()
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < seconds * 1000000:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		stamps.append(now - start)
		var b := floori((now - start) / 1e6)
		if b < seconds: bins[b] += 1
		frame.append((now - last) / 1e3)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
		visible.append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		shadow.append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	Engine.max_fps = cap
	RenderingServer.viewport_set_measure_render_time(rid, false)
	# Defer formatting and disk writes until after timing. Sum both counters for the same frame.
	var rows := PackedStringArray(["elapsed_us,frame_ms,gpu_ms,draw_cpu_ms,visible_calls,shadow_calls"])
	var peak := 0
	var missed := 0
	var n := frame.size()
	for i in n:
		rows.append("%d,%.3f,%.3f,%.3f,%d,%d" % [stamps[i], frame[i], gpu[i], cpu[i], visible[i], shadow[i]])
		peak = maxi(peak, visible[i] + shadow[i])
		if frame[i] > BUDGET: missed += 1
	var file := FileAccess.open(dir.path_join(stem + ".csv"), FileAccess.WRITE)
	if file:
		file.store_string("\n".join(rows) + "\n")
		file.close()
	expect(file != null and gpu.max() > 0.0, "%s recorded rendered frames" % stem)
	frame.sort()
	var fps := n * 1e6 / (last - start)
	var p95 := frame[ceili(n * 0.95) - 1]
	var steady := fps >= 60.0 and int(bins.min()) >= 60 and p95 <= BUDGET
	print("STEADY ", JSON.stringify({"view": stem, "frames": n, "fps": fps, "windows": bins,
		"p50": frame[ceili(n * 0.5) - 1], "p95": p95, "p99": frame[ceili(n * 0.99) - 1],
		"worst_ms": frame[-1], "missed": missed, "peak": peak, "steady": steady}))
	if not World.args.has("measure"):
		expect(steady, "%s sustained 60 FPS, every second and 95%% of frames within budget" % stem)
		expect(peak < 2500, "%s fewer than 2500 simultaneous draws" % stem)

class_name Bench
extends Node
## Base of all tests. Write `extends Bench` and `func go() -> void:`. It ends the program with a RESULT line.
## Pictures and logs land in shots/ (or --dir=...). Keep pictures small: 960 wide is enough to judge most things.

var dir := ""
var passed := 0
var failed := 0
var eye: Camera3D                ## the free test camera, made by look()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	dir = World.arg("dir", OS.get_environment("SHOT_DIR"))
	if dir == "": dir = ProjectSettings.globalize_path("res://").path_join("../shots").simplify_path()
	DirAccess.make_dir_recursive_absolute(dir)
	_run.call_deferred()


func _run() -> void:
	await go()
	if World.args.has("gpu-memory"):
		await wait(3)  # Let the last frames reach the renderer before sampling.
		var memory := gpu_memory()
		if memory.is_empty():
			expect(false, "GPU memory unavailable. Run with a window and a renderer that reports memory (unset BLIND).")
		else:
			expect(true, "GPU memory (MiB) video %.2f, textures %.2f, buffers %.2f" % [memory.video, memory.textures, memory.buffers])
	done()


func go() -> void: pass


# --- time ---
func wait(frames := 1) -> void:
	for i in frames: await get_tree().process_frame

func secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


# --- judging ---
func expect(ok: bool, what: String) -> bool:
	if ok: passed += 1
	else: failed += 1
	print("  ok    " if ok else "  FAIL  ", what)
	return ok

func done() -> void:
	print("RESULT %s, %d passed, %d failed" % ["ok" if failed == 0 else "BAD", passed, failed])
	get_tree().quit(0 if failed == 0 else 1)


# --- pictures ---
## Puts the free camera somewhere and looks at a point.
func look(from: Vector3, to: Vector3, fov := 60.0) -> void:
	if eye == null:
		eye = Camera3D.new()
		eye.near = 0.02
		eye.far = 400.0
		World.stage.add_child(eye)
		if World.cam and World.cam.attributes: eye.attributes = World.cam.attributes
	eye.fov = fov
	eye.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.FORWARD)
	eye.reset_physics_interpolation()
	eye.make_current()

## Gives the view back to the game's own camera.
func game_view() -> void:
	if World.cam: World.cam.make_current()

func picture(width := 960) -> Image:
	await World.drawn()
	var i := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if i == null: i = Image.create(16, 9, false, Image.FORMAT_RGB8)          # BLIND=1: there is no picture
	i.convert(Image.FORMAT_RGB8)
	if width > 0 and i.get_width() > width: i.resize(width, i.get_height() * width / i.get_width(), Image.INTERPOLATE_LANCZOS)
	return i

func snap(file: String, width := 960) -> void:
	var i := await picture(width)
	i.save_jpg(dir.path_join(file + ".jpg"), 0.9)
	print("  shot  ", file)

## Many pictures in one file, to look at them all at once. views: [[from, to, fov], ...]
func sheet(file: String, views: Array, columns := 2, width := 800, settle := 30) -> void:
	var list: Array[Image] = []
	for w: Array in views:
		look(w[0], w[1], w[2] if w.size() > 2 else 60.0)
		await wait(settle)
		list.append(await picture(width))
	paste(file, list, columns)

func paste(file: String, list: Array[Image], columns := 2) -> void:
	if list.is_empty(): return
	var w := list[0].get_width()
	var h := list[0].get_height()
	var rows := ceili(list.size() / float(columns))
	var big := Image.create(w * columns, h * rows, false, Image.FORMAT_RGB8)
	for k in list.size(): big.blit_rect(list[k], Rect2i(0, 0, w, h), Vector2i(k % columns * w, k / columns * h))
	big.save_jpg(dir.path_join(file + ".jpg"), 0.88)
	print("  sheet ", file, "  ", list.size(), " pictures")


# --- keys, through the same path as a person ---
func press(action: String, seconds := 0.1, strength := 1.0) -> void:
	hold(action, strength)
	await secs(seconds)
	release(action)

func hold(action: String, strength := 1.0) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	e.strength = strength
	Input.parse_input_event(e)

func release(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = false
	Input.parse_input_event(e)

## Moves the mouse by this many pixels, as a person would.
func mouse(rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = rel
	e.screen_relative = rel
	Input.parse_input_event(e)


# --- speed ---
## Godot counters in MiB, independent of --extra-gpu-memory-tracking. Video includes other allocations too.
## Append --gpu-memory after -- on a Bench run, or use -- --auto=bench --gpu-memory for a boot snapshot.
## Live: t.say(t.gpu_memory()). An empty dictionary means the renderer has no reading.
func gpu_memory() -> Dictionary:
	if DisplayServer.get_name() == "headless": return {}
	var video := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	if video <= 0: return {}
	const MIB := 1048576.0
	return {
		"video": video / MIB,
		"textures": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MIB,
		"buffers": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / MIB,
	}


## Measures the frame rate without a limit. The target is 60 frames per second at 2560 x 1440 with quality 2.
func perf(label: String, seconds := 4.0) -> Dictionary:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var cap := Engine.max_fps
	Engine.max_fps = 0
	await wait(20)
	var n := 0
	var worst := 0.0
	var gpu := 0.0
	var cpu := 0.0
	var logic := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < seconds * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		logic += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		n += 1
	Engine.max_fps = cap
	var r := {"fps": n / ((last - t0) / 1e6), "worst_ms": worst, "gpu_ms": gpu / n, "render_cpu_ms": cpu / n, "logic_ms": logic / n,
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "tris": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
	print("  speed %s: %.0f fps, longest %.1f ms, gpu %.1f ms, render cpu %.1f ms, logic %.1f ms, %d draws, %.2f M triangles, window %s" % [label, r.fps, r.worst_ms, r.gpu_ms, r.render_cpu_ms, r.logic_ms, r.draws, r.tris / 1e6, get_viewport().get_visible_rect().size])
	return r

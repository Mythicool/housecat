extends Node
## Starts the game. It collects the boot steps of all modules, runs them in order, shows real progress, then starts play or a test.
## Command line after "--":  --auto=t_shots runs tests/t_shots.gd   --mods=core,gen,cat loads only these modules   --hour=8   --fresh ignores saved settings

const MODULES: Array[String] = ["core", "gen", "house", "props", "cat", "human", "sim", "audio", "ui", "goat"]
const TIMES := "user://boot_times.json"

var loading: Node                ## has tell(share: float, words: String) and finish()
var timings := {}
var _before := Time.get_ticks_msec()


func _ready() -> void:
	World.main = self
	World.stage = $Stage
	World.read_args()
	if World.is_test:            # a locked or dark screen must not slow a test down
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = int(World.arg("fps", "60"))
		if not World.args.has("show") and not WebPage.here: get_window().position = Vector2i(12000, 300)      # outside the screens, a person works on this computer
	elif not WebPage.here and DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS):          # override.cfg hides the windows of tests, a person wants to see the game
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, false)
		get_window().move_to_center()
		get_window().grab_focus()
	_make_loading()
	await get_tree().process_frame
	await _boot()
	World.is_booted = true
	World.booted.emit()
	if World.is_test: _start_test(World.arg("auto"))


func _boot() -> void:
	var wanted := World.arg("mods")
	var steps: Array[Dictionary] = []
	for m in MODULES:
		if wanted != "" and not wanted.split(",").has(m): continue
		var p := "res://src/%s/boot.gd" % m
		if not ResourceLoader.exists(p): continue
		for s: Dictionary in load(p).steps(): steps.append(s)
	steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	var known := _known_times()
	var total := 0.0
	for s in steps: total += known.get(s.name, 0.3)
	var done := 0.0
	for s in steps:
		loading.tell(done / maxf(total, 0.001), s.name)
		if WebPage.here and s.at >= 790 and get_viewport().disable_3d:          # the page prepares the shaders beside the building (web/warm.js), the first look at the house waits for the rest of them
			while JavaScriptBridge.eval("warm.all > 0 && warm.done < warm.all", true): await get_tree().process_frame
		if WebPage.here: get_viewport().disable_3d = s.at < 790          # nobody sees the half built house behind the page, and drawing it costs as much as building. The steps after that draw to get ready
		await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		await s.run.call()
		timings[s.name] = (Time.get_ticks_usec() - t0) / 1e6
		if WebPage.here and World.args.has("times"): print("step %.2f s  %s  (%d MB, kits %s)" % [timings[s.name], s.name, OS.get_static_memory_usage() / 1048576, Kit.asked])
		done += known.get(s.name, 0.3)
	if World.web or World.args.has("times"):       # what the start costs, the slowest first
		var slow := timings.keys()
		slow.sort_custom(func(a: String, b: String) -> bool: return timings[a] > timings[b])
		print("start: %.1f s in %d steps, engine and scripts before that %.1f s. %s" % [timings.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0), steps.size(), _before / 1000.0, ", ".join(slow.slice(0, 14).map(func(n: String) -> String: return "%s %.1f" % [n, timings[n]]))])
	loading.tell(1.0, "Ready")
	await get_tree().process_frame
	loading.finish()
	if World.is_test and World.arg("auto") != "t_boot": return          # half a house has other times, and tests that run side by side would write over each other
	var f := FileAccess.open(TIMES, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(timings))


func _known_times() -> Dictionary:
	if not FileAccess.file_exists(TIMES): return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIMES))
	return d if d is Dictionary else {}


func _make_loading() -> void:
	if WebPage.here:
		loading = load("res://src/ui/loading_page.gd").new()
		add_child(WebPage.new())
		Engine.physics_ticks_per_second = 30             # half of the usual steps: scripts and bodies in a step were the dearest part of a picture. What moves is smoothed between two steps (physics_interpolation)
		Engine.max_physics_steps_per_frame = 2          # after one slow picture the browser would only work off steps, and that makes the next picture slow. Two steps are 15 pictures per second at full speed
	elif ResourceLoader.exists("res://src/ui/loading.gd"): loading = load("res://src/ui/loading.gd").new()
	else: loading = PlainLoading.new()
	add_child(loading)


func _start_test(test: String) -> void:
	var p := "res://tests/%s.gd" % test
	if not ResourceLoader.exists(p):
		print("RESULT no such test: ", test)
		get_tree().quit(2)
		return
	var n: Node = load(p).new()
	n.name = "Test"
	add_child(n)


## Used until the ui module brings its own loading screen.
class PlainLoading extends CanvasLayer:
	var _l := Label.new()
	func _ready() -> void:
		layer = 100
		var r := ColorRect.new()
		r.color = Color(0.055, 0.05, 0.047)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(r)
		_l.set_anchors_preset(Control.PRESET_CENTER)
		add_child(_l)
	func tell(share: float, words: String) -> void: _l.text = "%d%%  %s" % [int(share * 100.0), words]
	func finish() -> void: queue_free()

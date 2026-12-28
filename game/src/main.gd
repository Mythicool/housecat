extends Node
## Starts the game. It collects the boot steps of all modules, runs them in order, shows real progress, then starts play or a test.
## Command line after "--":  --auto=t_shots runs tests/t_shots.gd   --mods=core,gen,cat loads only these modules   --hour=8   --fresh ignores saved settings

const MODULES: Array[String] = ["core", "gen", "house", "props", "cat", "human", "sim", "audio", "ui", "goat"]
const TIMES := "user://boot_times.json"
const SCRIPTS := "Learning the house rules"

var loading: Node                ## has tell(share: float, words: String) and finish()
var timings := {}                ## seconds inside run(), including its own awaits (used by room tests)
var frames := {}                 ## seconds from a step returning to the next step starting, including the last Ready frame
var engine_seconds := 0.0        ## Godot's monotonic clock starts before autoloads and main.gd
var scripts_seconds := 0.0
var boot_seconds := 0.0
var _reader: Thread


func _ready() -> void:
	engine_seconds = Time.get_ticks_usec() / 1e6
	World.main = self
	World.stage = $Stage
	World.read_args()
	if World.is_test:            # a locked or dark screen must not slow a test down
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = int(World.arg("fps", "60"))
		if not World.args.has("show"): get_window().position = Vector2i(12000, 300)      # outside the screens, a person works on this computer
	elif DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS):          # override.cfg hides the windows of tests, a person wants to see the game
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, false)
		get_window().move_to_center()
		get_window().grab_focus()
	_make_loading()
	await _boot()
	boot_seconds = Time.get_ticks_usec() / 1e6
	World.is_booted = true
	World.booted.emit()
	if World.is_test: _start_test(World.arg("auto"))


## One reader: many modules depend on the same scripts. Keep all references until steps() has run on the main thread.
static func _read_scripts(paths: PackedStringArray) -> Array[GDScript]:
	var scripts: Array[GDScript] = []
	for path in paths: scripts.append(load(path))
	var goat := paths.find("res://src/goat/boot.gd")
	if goat >= 0 and scripts[goat]: scripts.append_array(scripts[goat].warm())
	return scripts


func _exit_tree() -> void:
	if _reader and _reader.is_started(): _reader.wait_to_finish()


func _collect() -> Array[Dictionary]:
	var wanted := World.arg("mods")
	var selected := wanted.split(",")
	var paths := PackedStringArray()
	for m in MODULES:
		if wanted != "" and not selected.has(m): continue
		var p := "res://src/%s/boot.gd" % m
		if ResourceLoader.exists(p): paths.append(p)
	var scripts: Array[GDScript] = []
	var steps: Array[Dictionary] = []
	if paths.is_empty():
		await get_tree().process_frame
		return steps
	_reader = Thread.new()
	var started := _reader.start(_read_scripts.bind(paths)) == OK
	await get_tree().process_frame
	if started:
		while _reader.is_alive(): await get_tree().process_frame
		scripts = _reader.wait_to_finish()
	else:
		scripts = _read_scripts(paths)
	_reader = null
	for i in paths.size():
		for s: Dictionary in scripts[i].steps(): steps.append(s)
	steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	return steps


func _boot() -> void:
	loading.tell(0.0, SCRIPTS)
	var start := Time.get_ticks_usec()
	var steps := await _collect()
	scripts_seconds = (Time.get_ticks_usec() - start) / 1e6
	var known := _known_times()
	var done := scripts_seconds
	var total := done
	for s in steps: total += known.get(s.name, 0.3)
	total = maxf(total, 0.001)
	if steps.is_empty(): loading.tell(1.0, "Ready")
	else: loading.tell(done / total, steps[0].name)
	await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in steps.size():
		var s := steps[i]
		await s.run.call()
		var end := Time.get_ticks_usec()
		timings[s.name] = (end - t0) / 1e6
		done += known.get(s.name, 0.3)
		if i + 1 < steps.size(): loading.tell(done / total, steps[i + 1].name)
		else: loading.tell(1.0, "Ready")
		await get_tree().process_frame
		t0 = Time.get_ticks_usec()
		frames[s.name] = (t0 - end) / 1e6
	loading.finish()
	if World.arg("mods") != "" or World.arg("rooms") != "": return
	if World.is_test and World.arg("auto") != "t_boot": return
	# The loading screen sums these weights. It never sees the time before main, nor a second copy of the total.
	var weights := {SCRIPTS: scripts_seconds}
	for step: String in timings: weights[step] = timings[step] + frames[step]
	var f := FileAccess.open(TIMES, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(weights))


func _known_times() -> Dictionary:
	if not FileAccess.file_exists(TIMES): return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIMES))
	return d if d is Dictionary else {}


func _make_loading() -> void:
	if ResourceLoader.exists("res://src/ui/loading.gd"): loading = load("res://src/ui/loading.gd").new()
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

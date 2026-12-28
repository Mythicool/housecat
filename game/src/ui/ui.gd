class_name Ui
extends CanvasLayer
## Everything flat on the screen (World.ui): title, pause, settings, notes, stickers, prompts. All is drawn by code, see pen.gd and paper.gd.
## Everything below `root` counts in units of a screen that is 1080 high, `wide` is its width then. So it looks the same at every size.
## Tests: the game begins at once and the screen stays empty, as before. "--ui" shows notes and prompts in a test, "--title" the title.

static var pad := false          ## the player holds a gamepad

var root := Control.new()
var wide := 1920.0
var menu: Menu
var pages: Pages
var hud: Node                    ## notes, prompts and stickers while you play
var title: TitleView
var eyes: Eyelids
var cost_usec := 0
var _save_warning: Ink
var _play_fps := 0
var _last_fps := -1
var _resume_3d := false


func _init() -> void:
	name = "Ui"
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	# Godot must wait for leave_game() to decide whether it is safe to close.
	get_tree().auto_accept_quit = false
	if World.sim is Sim: (World.sim as Sim).save_status_changed.connect(_save_status)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	if ResourceLoader.exists("res://src/ui/hud.gd"):
		hud = load("res://src/ui/hud.gd").new()
		hud.set("ui", self)
		root.add_child(hud)
	menu = Menu.new(self)
	root.add_child(menu)
	menu.make_veil(self)
	if hud: hud.scents.make_eyes(self)
	eyes = Eyelids.new()
	add_child(eyes)
	pages = Pages.new(self)
	get_viewport().size_changed.connect(_fit)
	_fit()
	Cfg.changed.connect(func(k: String) -> void:
		if k in ["video/fullscreen", "video/vsync"]: use_screen())
	for p: Node in Sfx._flat: p.process_mode = Node.PROCESS_MODE_ALWAYS      # paper and pencil can be heard while the game rests


## Shaders are made at their first use, and that takes up to a tenth of a second. So everything is drawn once behind the loading screen.
func warm_up() -> void:
	eyes.half(0.3)
	menu.veil(true)
	if hud: hud.scents.show_eyes(0.01)
	var all := Control.new()
	root.add_child(all)
	for kind in 7: all.add_child(Paper.new(Vector2(60, 40), kind))
	var i := Ink.new("a", 30.0, Ink.CHALK).outlined()
	all.add_child(i)
	for w: float in [1.0, 1.15, 1.2, 1.3, 1.35, 1.5, 1.2 * 2.6, 1.35 * 2.6, 1.15 * 2.6]:      # every letter in the pens that are used while playing. Making them later cost up to 12 ms
		for c: String in PenLetters.LETTERS: for take in Pen.TAKES: Pen.shape(c, take, w)
		await get_tree().process_frame
	all.queue_free()
	eyes.half(0.0)
	if hud: hud.scents.show_eyes(0.0)
	menu.veil(false)


func _fit() -> void:
	var s := Vector2(get_viewport().get_visible_rect().size)
	root.scale = Vector2.ONE * s.y / 1080.0
	wide = 1080.0 * s.x / s.y
	root.size = Vector2(wide, 1080.0)
	if hud: hud.call(&"place")


## Full screen and vsync as the player wants it. Tests have their own window.
static func use_screen() -> void:
	preload("res://src/ui/loading.gd").use_screen()


func _process(_delta: float) -> void:
	if not World.is_booted or World.is_test: return
	# Focus and window mode can change in either order, even while the tree is paused.
	var window := get_window()
	_update_drawing(window.has_focus(), window.mode == Window.MODE_MINIMIZED)


func _update_drawing(focused: bool, minimized: bool) -> void:
	var limit := 0
	if minimized or not focused: limit = 10
	elif World.state == &"title" or World.state == &"paused": limit = 30
	_apply_limits(limit, minimized)


func _apply_limits(limit: int, minimized: bool) -> void:
	# Only undo a suspension we started. A visible window needs its picture even without focus.
	if minimized and not get_viewport().disable_3d:
		get_viewport().disable_3d = true
		_resume_3d = true
	elif not minimized and _resume_3d:
		get_viewport().disable_3d = false
		_resume_3d = false

	# Zero means unlimited. Keep any outside cap, including changes made during a pause.
	var fps := Engine.max_fps
	if fps != _last_fps: _play_fps = fps
	if limit == 0 or (_play_fps > 0 and _play_fps < limit): limit = _play_fps
	if fps != limit: Engine.max_fps = limit
	_last_fps = limit


func _exit_tree() -> void:
	_apply_limits(0, false)


# --- title, play, pause ---

func begin() -> void:
	if World.is_test and not World.args.has("title"):
		World.set_state(&"playing")
		return
	if World.args.has("play"):       # straight into the game, for a quick look
		play()
		return
	show_title()


func show_title() -> void:
	World.set_state(&"title")
	title = TitleView.new()
	World.stage.add_child(title)
	menu.veil(true, 1.0)
	pages.title()


## From the title into the game: the eyes close, and open again in the cat bed.
func play() -> void:
	menu.close_all()
	await eyes.shut(0.7)
	menu.veil(false)
	if World.sim and World.sim.has_method(&"wake_up"):
		if not World.sim.call(&"wake_up"):
			# A failed restore must not turn into a playable, unsaved life.
			if title:
				menu.veil(true, 1.0)
				pages.title()
			else: show_title()
			eyes.open(0.7)
			return
	elif World.clock: World.clock.set_time(7.2, 1)
	if World.clock: World.clock.running = false          # hold the restored hour until play begins
	if title: title.leave()
	title = null
	if World.cat:
		for n in Plan.nests:
			if (n.words as String).contains("your bed"): World.cat.teleport((n.at as Transform3D).origin + Vector3.UP * 0.03, (n.at as Transform3D).basis.get_euler().y)
		World.cat.acts.rest = &"loaf"
	await get_tree().create_timer(0.5).timeout          # let the light settle at the restored hour
	if World.clock:
		World.clock.speed = 1.0
		World.clock.running = true
	World.set_state(&"playing")
	eyes.open(1.6)


func pause() -> void:
	_rest(pages.pause)


## A page over the resting game: the notes of the day (key Tab).
func show_notes() -> void: _rest(pages.notes)


func show_diary(page: Dictionary) -> void: _rest(pages.diary.bind(page))


func _rest(open: Callable) -> void:
	if World.state != &"playing": return
	World.set_state(&"paused")
	get_tree().paused = true
	menu.veil(true)
	open.call()


func go_on() -> void:
	menu.close_all()
	menu.veil(false)
	get_tree().paused = false
	World.set_state(&"playing")


func _save_status(failed: bool) -> void:
	if failed and not _save_warning:
		_save_warning = Ink.new("Save failed. Will retry during play.", 34.0, Ink.CHALK).outlined()
		root.add_child(_save_warning)
		_save_warning.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE, 36)
	if _save_warning: _save_warning.visible = failed


func leave_game() -> void:
	if World.sim and World.sim.has_method(&"leave") and not World.sim.call(&"leave"):
		pause()
		pages.failed_exit()
		return
	quit_game()


func quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: leave_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and World.is_booted and not World.is_test: pause()


func _input(e: InputEvent) -> void:
	var was := pad
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.5: pad = true
	elif e is InputEventKey or e is InputEventMouseButton: pad = false
	if was != pad and hud: hud.call(&"new_keys")


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"pause") and not e.is_echo() and not menu.is_open():
		get_viewport().set_input_as_handled()
		pause()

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
var cost_usec := 0


func _init() -> void:
	name = "Ui"
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	if ResourceLoader.exists("res://src/ui/hud.gd"):
		hud = load("res://src/ui/hud.gd").new()
		hud.set("ui", self)
		root.add_child(hud)
	menu = Menu.new(self)
	root.add_child(menu)
	menu.make_veil(self)
	pages = Pages.new(self)
	get_viewport().size_changed.connect(_fit)
	_fit()
	Cfg.changed.connect(func(k: String) -> void:
		if k in ["video/fullscreen", "video/vsync"]: use_screen())
	for p: Node in Sfx._flat: p.process_mode = Node.PROCESS_MODE_ALWAYS      # paper and pencil can be heard while the game rests


func _fit() -> void:
	var s := Vector2(get_viewport().get_visible_rect().size)
	root.scale = Vector2.ONE * s.y / 1080.0
	wide = 1080.0 * s.x / s.y
	root.size = Vector2(wide, 1080.0)
	if hud: hud.call(&"place")


## Full screen and vsync as the player wants it. Tests have their own window.
static func use_screen() -> void:
	if World.is_test: return
	var full: bool = Cfg.v("video/fullscreen")
	var now := DisplayServer.window_get_mode()
	if full and now != DisplayServer.WINDOW_MODE_FULLSCREEN: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not full and now == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var room := DisplayServer.screen_get_usable_rect()
		DisplayServer.window_set_size(Vector2i(room.size * 0.8))
		DisplayServer.window_set_position(room.position + Vector2i(room.size * 0.1))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Cfg.v("video/vsync") else DisplayServer.VSYNC_DISABLED)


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


## From the title into the game.
func play() -> void:
	menu.close_all()
	menu.veil(false)
	if title: title.leave()
	title = null
	World.set_state(&"playing")
	if World.clock:
		World.clock.speed = 1.0
		World.clock.running = true


func pause() -> void:
	if World.state != &"playing": return
	World.set_state(&"paused")
	get_tree().paused = true
	menu.veil(true)
	pages.pause()


func go_on() -> void:
	menu.close_all()
	menu.veil(false)
	get_tree().paused = false
	World.set_state(&"playing")


func leave_game() -> void:
	if World.sim and World.sim.has_method(&"keep"): World.sim.call(&"keep")
	get_tree().paused = false
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and World.sim and World.sim.has_method(&"keep"): World.sim.call(&"keep")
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

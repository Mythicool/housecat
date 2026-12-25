class_name Ui
extends CanvasLayer
## Everything flat on the screen (World.ui): title, pause, settings, notes, stickers, prompts. All is drawn by code, see pen.gd and paper.gd.
## Everything below `root` counts in units of a screen that is 1080 high, `wide` is its width then. So it looks the same at every size.
## Tests: the game begins at once and the screen stays empty, as before. "--ui" shows notes and prompts in a test, "--title" the title.

const PENS: Array[float] = [1.0, 1.15, 1.2, 1.3, 1.35, 1.5, 1.2 * 2.6, 1.35 * 2.6, 1.15 * 2.6]

static var pad := false          ## the player holds a gamepad

var root := Control.new()
var wide := 1920.0
var menu: Menu
var pages: Pages
var hud: Node                    ## notes, prompts and stickers while you play
var title: TitleView
var eyes: Eyelids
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
	if WebPage.here: _letters()  # in the browser 5 s in one piece, so they are made beside the title and the first minutes
	else: for w: float in PENS:  # every letter in the pens that are used while playing. Making them later cost up to 12 ms
		for c: String in PenLetters.LETTERS: for take in Pen.TAKES: Pen.shape(c, take, w)
		await get_tree().process_frame
	await get_tree().process_frame
	all.queue_free()
	eyes.half(0.0)
	if hud: hud.scents.show_eyes(0.0)
	menu.veil(false)


## The same in small pieces, 2 ms in each picture.
func _letters() -> void:
	var t0 := Time.get_ticks_usec()
	for w: float in PENS: for c: String in PenLetters.LETTERS: for take in Pen.TAKES:
		Pen.shape(c, take, w)
		if Time.get_ticks_usec() - t0 < 2000: continue
		await get_tree().process_frame
		t0 = Time.get_ticks_usec()


func _fit() -> void:
	var s := Vector2(get_viewport().get_visible_rect().size)
	root.scale = Vector2.ONE * s.y / 1080.0
	wide = 1080.0 * s.x / s.y
	root.size = Vector2(wide, 1080.0)
	if hud: hud.call(&"place")


## Full screen and vsync as the player wants it. Tests have their own window.
static func use_screen() -> void:
	if World.is_test or WebPage.here: return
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


## From the title into the game: the eyes close, and open again in the cat bed.
func play() -> void:
	menu.close_all()
	await eyes.shut(0.7)
	menu.veil(false)
	if World.sim and World.sim.has_method(&"wake_up"): World.sim.call(&"wake_up")          # sets the hour and the day
	elif World.clock: World.clock.set_time(7.2, 1)
	if title: title.leave()
	title = null
	if World.cat:
		for n in Plan.nests:
			if (n.words as String).contains("your bed"): World.cat.teleport((n.at as Transform3D).origin + Vector3.UP * 0.03, (n.at as Transform3D).basis.get_euler().y)
		World.cat.acts.rest = &"loaf"
	if World.clock:
		World.clock.speed = 1.0
		World.clock.running = true
	await get_tree().create_timer(0.5).timeout          # the house needs a moment to get used to the new light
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


func leave_game() -> void:
	if World.sim and World.sim.has_method(&"leave"): World.sim.call(&"leave")
	get_tree().paused = false
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and World.sim and World.sim.has_method(&"leave"): World.sim.call(&"leave")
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

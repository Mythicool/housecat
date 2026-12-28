extends CanvasLayer
## The loading screen: a sheet of paper on which a pencil draws a cat at a window. The drawing, the percentage and the time left follow the real progress (main.gd calls tell and finish).

const TIMES := "user://boot_times.json"
const WORDS := [
	"The cat is not lost. The cat is under something.", "Nothing on this table was important.", "It was like that when I got here.", "Please do not tap on the glass. That is my job.",
	"No vases were harmed. Yet.", "The box is better than what came in it.", "Sleep is also a plan.", "Closed doors are a kind of question.",
]
var _root := Control.new()
var _sheet: Paper
var _picture: Ink
var _percent: Ink
var _step: Ink
var _left: Ink
var _share := 0.0
var _shown := 0.0
var _start := Time.get_ticks_msec()
var _known := 0.0                ## seconds that the last start took


## Apply the same settings as the menu without loading Ui and all its gameplay dependencies before the first frame.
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


func _ready() -> void:
	layer = 100
	use_screen()
	var back := ColorRect.new()
	back.color = Color(0.105, 0.09, 0.082)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	add_child(_root)
	_sheet = Paper.new(Vector2(900, 800), Paper.NOTE, Paper.BOTTOM, 4.0)
	_sheet.rotation_degrees = -1.2
	_root.add_child(_sheet)
	_sheet.tape(Vector2(450, 4), 2.0, 130.0)
	_picture = Ink.drawing(&"window", 480.0, Ink.LEAD, Ink.PENCIL, 1.7)
	_picture.position = Vector2(88, 60)
	_picture.drawn = 0.0
	_sheet.add_child(_picture)
	_percent = Ink.new("0%", 88.0, Ink.BLUE, Ink.PEN, {"weight": 1.15, "seed": 3})
	_percent.position = Vector2(96, 566)
	_sheet.add_child(_percent)
	_step = Ink.new(" ", 38.0, Ink.BLUE)
	_step.position = Vector2(330, 574)
	_sheet.add_child(_step)
	_left = Ink.new(" ", 28.0, Ink.LEAD, Ink.PENCIL, {"seed": 5})
	_left.position = Vector2(332, 622)
	_sheet.add_child(_left)
	var joke := Ink.new(WORDS[randi() % WORDS.size()], 28.0, Ink.RED, Ink.PEN, {"wide": 700.0})
	joke.position = Vector2(98, 696)
	_sheet.add_child(joke)
	if FileAccess.file_exists(TIMES):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIMES))
		if d is Dictionary:
			for t: Variant in d.values(): _known += float(t)
	get_viewport().size_changed.connect(_place)
	_place()


func _place() -> void:
	var s := Vector2(get_viewport().get_visible_rect().size)
	_root.scale = Vector2.ONE * s.y / 1080.0
	_sheet.position = Vector2(s.x / s.y * 540.0 - 450.0, 128.0)


func tell(share: float, words: String) -> void:
	_share = maxf(_share, share)
	_step.put(words)
	_show(_share)


func _process(dt: float) -> void:
	if _shown < _share: _show(minf(_share, _shown + maxf(dt * 0.4, (_share - _shown) * 0.2)))


func _show(share: float) -> void:
	_shown = maxf(_shown, share)
	_percent.put("%d%%" % int(_shown * 100.0))
	_picture.drawn = maxf(_shown, 0.001) if _shown < 1.0 else 1.0
	var gone := (Time.get_ticks_msec() - _start) / 1000.0
	var all := _known
	if _shown > 0.12: all = lerpf(_known, gone / _shown, clampf(_shown * 1.4, 0.0, 1.0)) if _known > 0.0 else gone / _shown
	var left := all * (1.0 - _shown)
	_left.put("Ready" if _shown >= 1.0 else ("The first time takes longer" if all <= 0.0 else ("a moment" if left < 1.5 else "about %d seconds" % ceili(left))))


func finish() -> void:
	set_process(false)
	_show(1.0)
	if World.is_test:
		queue_free()
		return
	for i in 3: await get_tree().process_frame          # the first pictures of the game are slow, nobody has to see them
	var t := create_tween().set_parallel()
	for c in get_children():
		if c is CanvasItem: t.tween_property(c, ^"modulate:a", 0.0, 0.8)
	t.chain().tween_callback(queue_free)

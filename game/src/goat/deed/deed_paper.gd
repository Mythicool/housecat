class_name DeedPaper
extends Control
## The deed itself, for some seconds on the screen: five things, one signature. It is signed with a paw.

const WIDE := Vector2(620.0, 560.0)
const SMALL := 0.78
const TIME := 6.5
const LINES := ["the chair", "the sofa", "the bed", "the refrigerator", "the coffee table"]


static func show_now(who: String) -> void:
	var hud: Control = World.ui.get("hud") if World.ui else null
	if hud: hud.add_child(DeedPaper.new(who))


func _init(who: String) -> void:
	name = "DeedPaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := Paper.new(WIDE, Paper.NOTE, Paper.BOTTOM)
	add_child(p)
	_write(p, "This house", 64.0, Vector2(40, 26), Ink.BLUE, 0.1, {"weight": 1.25})
	_write(p, "with everything in it, that is", 29.0, Vector2(42, 104), Ink.LEAD, 0.5)
	for i in LINES.size(): _write(p, LINES[i], 33.0, Vector2(74, 146 + i * 40), Ink.LEAD, 0.8 + i * 0.16)
	_write(p, "belongs to %s." % who, 44.0, Vector2(40, 356), Ink.RED, 1.8, {"weight": 1.2, "wide": 540.0})
	_write(p, "Robin may stay, and dusts.", 29.0, Vector2(42, 420), Ink.LEAD, 2.3)
	var paw := Ink.drawing(&"paw", 120.0, Ink.BLUE, Ink.CRAYON, 2.4)
	paw.position = Vector2(WIDE.x - 176.0, 392.0)
	paw.rotation = 0.22
	paw.pivot_offset = paw.size * 0.5
	paw.scale = Vector2.ZERO
	p.add_child(paw)
	scale = Vector2.ONE * SMALL
	rotation_degrees = -1.6
	position = Vector2(-WIDE.x * SMALL - 60.0, 210.0)
	ready.connect(_move.bind(paw))


static func _write(p: Paper, words: String, high: float, at: Vector2, tint: Color, after: float, more := {}) -> void:
	var i := Ink.new(words, high, tint, Ink.PEN, more)
	i.position = at
	p.add_child(i)
	i.write_in(0.45, after)


func _move(paw: Control) -> void:
	Sfx.ui(&"ui_note")
	var t := create_tween()
	t.tween_property(self, ^"position:x", 38.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.3)
	t.tween_property(paw, ^"scale", Vector2.ONE * 1.25, 0.09).set_ease(Tween.EASE_OUT)          # the stamp
	t.tween_callback(func() -> void: Sfx.ui(&"ui_sticker"))
	t.tween_property(paw, ^"scale", Vector2.ONE, 0.10)
	t.tween_interval(TIME - 2.6)
	t.tween_property(self, ^"position:x", -WIDE.x * SMALL - 60.0, 0.32).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)

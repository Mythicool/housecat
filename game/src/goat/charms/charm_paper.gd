class_name CharmPaper
extends Control
## What the bells and charms write on the screen: a slip with the name of a cat that lived here, and a small label with the charm that is worn now.

var _slip: Paper
var _label: Paper
var _move: Tween
var _fade: Tween
const SMALL := 0.75
const LEFT_X := 38.0
const TIME := 3.8


func _init() -> void:
	name = "CharmPaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	Bus.state_changed.connect(func(s: StringName) -> void: visible = s == &"playing")


func _wide() -> float: return (World.ui as Ui).wide if World.ui else 1920.0


func _hud() -> Control: return (World.ui as Ui).hud if World.ui else null


## A slip hangs there now, so other papers wait.
func shows() -> bool: return is_instance_valid(_slip)


## It hangs below the wish at the left. When the cat or a face comes there it steps aside.
func _process(dt: float) -> void:
	if not is_instance_valid(_slip) or not _slip.has_meta(&"home") or _hud() == null: return
	var home: Vector2 = _slip.get_meta(&"home")
	_slip.position = _slip.position.lerp(home + _hud().clear_of(Rect2(home, _slip.size * SMALL), [Vector2.LEFT]), 1.0 - exp(-dt * 15.0))


## who: the cat. line: what one knows about it. fresh: a charm that this bell has set free, or null
## more: there are others already, so it says how to change
func slip(who: String, line: String, count: int, fresh: Charm, more := false) -> void:
	if _slip: _slip.queue_free()
	if _move: _move.kill()
	var p := Paper.new(Vector2(560.0, (366.0 if more else 316.0) if fresh else 214.0), Paper.NOTE, Paper.TOP | Paper.BOTTOM)
	_slip = p
	add_child(p)
	var y := 24.0
	for i: Ink in [Ink.new(who, 60.0, Ink.BLUE, Ink.PEN, {"weight": 1.2}), Ink.new(line, 32.0, Ink.LEAD, Ink.PEN, {"wide": 500.0})]:
		i.position = Vector2(34, y)
		p.add_child(i)
		i.write_in(0.5, 0.1 + y * 0.004)
		y += i.size.y + 4.0
	var n := Ink.new("%d of 9 bells" % count, 27.0, Ink.RED, Ink.CRAYON)
	n.position = Vector2(526.0 - n.size.x, 22)
	p.add_child(n)
	if fresh:
		var k := KeyCap.with(KeyCap.word("charm"), 42.0)
		k.position = Vector2(34, 224)
		p.add_child(k)
		var f := Ink.new("%s. %s" % [fresh.title, fresh.words], 28.0, Ink.RED, Ink.PEN, {"wide": 450.0 - k.size.x})
		f.position = Vector2(48 + k.size.x, 222)
		p.add_child(f)
		f.write_in(0.7, 0.9)
		if more:
			var h := Ink.new("Hold it: another one.", 28.0, Ink.LEAD, Ink.PEN)
			h.position = Vector2(48 + k.size.x, f.position.y + f.size.y + 4.0)
			p.add_child(h)
			h.write_in(0.4, 1.6)
	p.pivot_offset = Vector2.ZERO
	p.scale = Vector2.ONE * SMALL
	var y0: float = _hud().column_y() if _hud() else 190.0
	p.position = Vector2(-p.size.x * SMALL - 60.0, y0)
	p.rotation_degrees = -1.4
	Sfx.ui(&"ui_note")
	_move = create_tween()
	_move.tween_property(p, ^"position:x", LEFT_X, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_move.tween_callback(p.set_meta.bind(&"home", Vector2(LEFT_X, y0)))
	_move.tween_interval(TIME)
	_move.tween_callback(p.remove_meta.bind(&"home"))
	_move.tween_property(p, ^"position:x", -p.size.x * SMALL - 60.0, 0.3).set_ease(Tween.EASE_IN)
	_move.tween_callback(func() -> void:
		p.queue_free()
		if _slip == p: _slip = null)


## The player has understood it and uses the key: the slip goes, it hung before the very thing that they look at.
func away() -> void:
	if _slip == null: return
	var p := _slip
	_slip = null
	if _move: _move.kill()
	var t := create_tween()
	p.remove_meta(&"home")
	t.tween_property(p, ^"position:x", -p.size.x * SMALL - 60.0, 0.18).set_ease(Tween.EASE_IN)
	t.tween_callback(p.queue_free)


## The small paper label at the cat, when another charm is chosen.
func label(words: String, _ids: Array) -> void:
	if _label: _label.queue_free()
	if _fade: _fade.kill()
	if words == "": return
	var i := Ink.new(words, 40.0, Ink.BLUE, Ink.PEN, {"weight": 1.15})
	var p := Paper.new(Vector2(i.size.x + 56.0, 74.0), Paper.NOTE, Paper.LEFT | Paper.RIGHT)
	_label = p
	i.position = Vector2(28, 14)
	p.add_child(i)
	add_child(p)
	p.position = Vector2(_wide() * 0.5 - p.size.x * 0.5, 880.0)
	p.scale = Vector2.ONE * 1.25
	_fade = create_tween()
	_fade.tween_property(p, ^"scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_OUT)
	_fade.tween_interval(1.1)
	_fade.tween_property(p, ^"modulate:a", 0.0, 0.25)
	_fade.tween_callback(func() -> void:
		p.queue_free()
		if _label == p: _label = null)

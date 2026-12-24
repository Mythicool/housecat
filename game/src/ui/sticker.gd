class_name Sticker
extends Paper
## A paper sticker for mischief: slaps on, stays, curls at a corner and falls off. The louder the crime, the brighter the paper.

const TINTS := [Color(0.42, 0.58, 0.66), Color(0.47, 0.62, 0.36), Color(0.90, 0.66, 0.24), Color(0.91, 0.47, 0.22), Color(0.82, 0.22, 0.17)]
const STAYS := 3.0

var falling := false
var _tilt := 0.0


func _init(words: String, points: int, top: String = "", loud := -1) -> void:
	var level := 0 if points < 8 else (1 if points < 20 else (2 if points < 45 else (3 if points < 100 else 4)))
	if loud >= 0: level = loud
	var big: float = [32.0, 35.0, 40.0, 45.0, 52.0][level]
	var ink := Ink.new(words, big, Color(0.995, 0.985, 0.95), Ink.PEN, {"wide": 330.0 + level * 22.0, "weight": 1.5, "align": 0.5, "gap": 0.92})
	var room := Vector2(30.0, 20.0)
	var above := 26.0 if top != "" else 0.0
	super(ink.size + room * 2.0 + Vector2(0, above), Paper.STICKER)
	tint = TINTS[level]
	ink.position = room + Vector2(0, above)
	add_child(ink)
	if top != "":
		var t := Ink.new(top, 25.0, Color(0.15, 0.10, 0.10, 0.85), Ink.PEN, {"weight": 1.2})
		t.position = Vector2((size.x - t.size.x) * 0.5, 14.0)
		add_child(t)
	var p := Paper.new(Vector2(58, 58) if points < 100 else Vector2(72, 72), Paper.STAR if points >= 45 else Paper.SCRAP)
	p.tint = Color(0.97, 0.80, 0.30) if points >= 45 else Paper.CREAM
	var n := Ink.new(str(points), 29.0, Color(0.20, 0.10, 0.08), Ink.PEN, {"weight": 1.3})
	n.position = (p.size - n.size) * 0.5
	p.add_child(n)
	p.position = Vector2(size.x - p.size.x * 0.62, -p.size.y * 0.42)
	p.rotation = 0.15
	add_child(p)


func slap() -> void:
	_tilt = randf_range(-0.085, 0.085)
	scale = Vector2.ONE * 1.9
	modulate.a = 0.0
	rotation = _tilt + 0.25 * signf(_tilt)
	var t := create_tween()
	t.tween_property(self, ^"modulate:a", 1.0, 0.05)
	t.parallel().tween_property(self, ^"scale", Vector2.ONE * 0.94, 0.11).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(self, ^"rotation", _tilt, 0.11)
	t.tween_callback(Sfx.ui.bind(&"ui_sticker"))
	t.tween_property(self, ^"scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(STAYS)
	t.tween_callback(fall)


## Lets go: the corner curls first, then the paper sails down.
func fall() -> void:
	if falling: return
	falling = true
	var t := create_tween()
	t.tween_method(func(u: float) -> void: peel(Vector2(1, 0.55), u), 0.0, 0.16, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, ^"position:y", position.y + 1100.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, ^"rotation", rotation + (0.9 if _tilt > 0.0 else -0.9), 0.85)
	t.tween_callback(queue_free)

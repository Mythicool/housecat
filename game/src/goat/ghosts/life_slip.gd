class_name LifeSlip
extends Control
## A small slip at the upper edge: how many lives there were, crossed out, and how many there are now.

const SIZE := Vector2(196.0, 108.0)


func _init(before: int) -> void:
	name = "LifeSlip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := Paper.new(SIZE, Paper.NOTE, Paper.BOTTOM)
	add_child(p)
	var old := Ink.new(str(before), 66.0, Ink.LEAD, Ink.PEN, {"weight": 1.3})
	old.position = Vector2(34.0, 14.0)
	p.add_child(old)
	var cross := Ink.drawing(&"cross", 58.0, Ink.RED, Ink.CRAYON, 1.6)
	cross.position = Vector2(24.0, 24.0)
	p.add_child(cross)
	cross.write_in(0.3, 0.45)
	var now := Ink.new(str(before - 1), 66.0, Ink.BLUE, Ink.PEN, {"weight": 1.35})
	now.position = Vector2(116.0, 14.0)
	p.add_child(now)
	now.write_in(0.25, 0.85)
	rotation_degrees = -1.2


func _ready() -> void:
	position = Vector2(((World.ui as Ui).wide - SIZE.x) * 0.5, -SIZE.y - 40.0)
	var t := create_tween()
	t.tween_property(self, ^"position:y", 128.0 if Ghosts.me and Ghosts.me.walls.on else 22.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.8)
	t.tween_property(self, ^"position:y", -SIZE.y - 60.0, 0.3).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)
	Sfx.ui(&"ui_note")

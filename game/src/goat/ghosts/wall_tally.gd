class_name WallTally
extends Control
## A small slip at the upper edge of the screen: how often nothing was caught, as strokes in groups of five, and a pencil line for the time that is left. It is there as long as the hunt.

const SIZE := Vector2(470.0, 88.0)
const Y := 22.0
const STEP := 13.0               ## between two strokes
const GROUP := 26.0              ## between two groups of five

var _paper := Paper.new(SIZE, Paper.NOTE, Paper.BOTTOM)
var _fuse := Ink.drawing(&"under", 9.0, Ink.LEAD, Ink.PENCIL, 2.6)
var _strokes: Array[Ink] = []
var _nod: Tween


func _init() -> void:
	name = "WallTally"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	var i := Ink.new("Nothing:", 38.0, Ink.BLUE, Ink.PEN, {"weight": 1.2})
	i.position = Vector2(28.0, 12.0)
	_paper.add_child(i)
	_fuse.scale.x = (SIZE.x - 60.0) / _fuse.size.x
	_fuse.position = Vector2(30.0, SIZE.y - 26.0)
	_paper.add_child(_fuse)
	rotation_degrees = 0.6


func _ready() -> void:
	position = Vector2(((World.ui as Ui).wide - SIZE.x) * 0.5, -SIZE.y - 40.0)
	create_tween().tween_property(self, ^"position:y", Y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.ui(&"ui_note")


## One more. The fifth of a group goes across the other four.
func add() -> void:
	var n := _strokes.size()
	var in_group := n % 5
	var x := 178.0 + (n / 5) * (4.0 * STEP + GROUP) + in_group * STEP
	var i := Ink.new("l", 40.0, Ink.RED, Ink.CRAYON, {"weight": 1.3, "seed": n})          # the pen has no letter for a bare stroke
	i.position = Vector2(x, 10.0)
	if in_group == 4:
		i.pivot_offset = i.size * 0.5
		i.rotation_degrees = 62.0
		i.scale.y = 1.35
		i.position.x = x - 2.6 * STEP
	_paper.add_child(i)
	_strokes.append(i)
	i.write_in(0.14)
	if _nod: _nod.kill()
	_paper.pivot_offset = SIZE * 0.5
	_paper.scale = Vector2.ONE * 1.12
	_nod = create_tween()
	_nod.tween_property(_paper, ^"scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func time(share: float) -> void:
	_fuse.drawn = clampf(share, 0.0, 0.999)
	_fuse.color = Ink.RED if share < 0.12 else Ink.LEAD


func away() -> void:
	var t := create_tween()
	t.tween_interval(1.6)
	t.tween_property(self, ^"position:y", -SIZE.y - 60.0, 0.3).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)

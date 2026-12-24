class_name RunStrip
extends Control
## A torn strip of paper at the lower edge, left of the cat: the words of the run, what it is worth, a pencil line for the time that is left, and the record of this room on a scrap below it.
## The HUD makes one for each run (from the second word or 40 points on) and calls grow() for every word. finish() stamps the number, then the strip flies to the stickers and becomes one.

const X := 44.0
const Y := 806.0                 ## as low as it goes
const HIGH := 96.0
const NUMBER := 222.0            ## room for number and factor at the right end
const LETTERS := 35.0
const STAMP := [70.0, 88.0, 112.0, 138.0]

var hud: Control
var run: TrickRun
var over := false                ## it was stamped
var _paper: Paper
var _window := Control.new()     ## cuts the words off at the left
var _line := Control.new()
var _words: Array[Ink] = []
var _number: Ink
var _factor: Ink
var _fuse: Ink
var _goal: Paper
var _goal_ink: Ink
var _room: StringName = &""
var _beaten := false
var _stamped := false
var _long := 0.0                 ## of all words
var _wide := 0.0                 ## of the paper
var _shown := 0
var _count := 0.0
var _nod: Tween


func _init(of: Control, r: TrickRun) -> void:
	hud = of
	run = r
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper = Paper.new(Vector2(340.0, HIGH), Paper.NOTE, Paper.LEFT | Paper.RIGHT)
	add_child(_paper)
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.position = Vector2(20.0, 4.0)
	_paper.add_child(_window)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(_line)
	_number = Ink.new(str(r.points()), 66.0, Ink.BLUE, Ink.PEN, {"weight": 1.35, "seed": 3})
	_shown = r.points()
	_factor = Ink.new(" ", 31.0, Ink.LEAD, Ink.PENCIL, {"seed": 5})
	_fuse = Ink.drawing(&"under", 9.0, Ink.LEAD, Ink.PENCIL, 2.6)
	for i: Ink in [_number, _factor, _fuse]: _paper.add_child(i)
	for i in run.items: _word(i.words, i.crime)
	_fit(true)
	position = Vector2(X - 60.0, Y)
	rotation_degrees = -0.7
	modulate.a = 0.0


func _ready() -> void:
	var t := create_tween().set_parallel()
	t.tween_property(self, ^"modulate:a", 1.0, 0.08)
	t.tween_property(self, ^"position:x", X, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _words: i.write_in(0.16)


func most_wide() -> float: return minf(hud.ui.wide * 0.5 - 250.0 - X, 940.0)


## One more word, or the last one of its kind has become greater.
func grow(item: Dictionary, grew: bool) -> void:
	if grew:
		var k := run.items.find(item)
		if k >= 0 and k < _words.size():
			_words[k].put(_plus(item.words, k))
			_words[k].write_in(0.12)
			_words[k].color = Ink.RED
			_words[k].create_tween().tween_property(_words[k], ^"color", Ink.BLUE, 0.5)
	else: _word(item.words, item.crime).write_in(0.16)
	_fit()
	nod(0.05 if not grew else 0.08)


func nod(much: float) -> void:
	if _nod: _nod.kill()
	_paper.scale = Vector2.ONE * (1.0 + much)
	_paper.rotation = -much * 0.35
	_nod = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_nod.tween_property(_paper, ^"scale", Vector2.ONE, 0.24)
	_nod.tween_property(_paper, ^"rotation", 0.0, 0.24)


static func _plus(words: String, k: int) -> String: return words if k == 0 else "{+} " + words


func _word(words: String, crime: bool, tint := Ink.BLUE) -> Ink:
	var i := Ink.new(_plus(words, _words.size()), LETTERS, Ink.RED if crime else tint, Ink.PEN, {"weight": 1.15, "pale": Color(0.9, 0.9, 0.9, 0.55)})
	_line.add_child(i)
	_words.append(i)
	if _words.size() > 14 and _words[_words.size() - 14].visible: _words[_words.size() - 14].hide()       # far outside at the left
	return i


func _fit(at_once := false) -> void:
	_long = 6.0
	for i in _words:
		i.position = Vector2(_long, 17.0)
		_long += i.size.x + 11.0
	_wide = clampf(_long + NUMBER + 44.0, 400.0, most_wide())
	_window.size = Vector2(_wide - NUMBER - 24.0, HIGH - 26.0)
	_paper.resize(Vector2(_wide, HIGH))
	_paper.pivot_offset = Vector2(_wide * 0.8, HIGH)
	_fuse.scale.x = (_wide - 62.0) / _fuse.size.x
	_fuse.position = Vector2(30.0, HIGH - 25.0)
	if at_once: _line.position.x = _slide()
	_factor.put("× %.1f" % run.factor() if run.factor() > 1.0 else " ")
	_put_numbers()


## Old words leave at the left, always whole ones.
func _slide() -> float:
	for i in _words: if _long - i.position.x <= _window.size.x: return 6.0 - i.position.x
	return minf(0.0, _window.size.x - _long + 6.0)


func _put_numbers() -> void:
	_number.position = Vector2(_wide - 26.0 - _number.size.x, 8.0)
	_factor.position = Vector2(_number.position.x - 12.0 - _factor.size.x, 30.0)


## The record that hangs in this room. 0 = none yet.
func goal(room: StringName, points: int) -> void:
	if room == _room or over: return
	_room = room
	_beaten = false
	if _goal: _goal.queue_free()
	_goal = null
	if points <= 0: return
	_goal_ink = Ink.new("%s record {%d}" % [Tricks.room_name(room), points], 27.0, Ink.LEAD, Ink.PENCIL, {"pale": Color(1, 1, 1, 1)})
	_goal = Paper.new(_goal_ink.size + Vector2(34.0, 12.0), Paper.NOTE, Paper.BOTTOM)
	_goal.tint = Color(0.90, 0.88, 0.80)
	_goal.set_meta(&"points", points)
	_goal_ink.position = Vector2(17.0, 5.0)
	_goal.add_child(_goal_ink)
	_goal.rotation_degrees = 1.6
	_goal.show_behind_parent = true
	add_child(_goal)
	move_child(_goal, 0)
	_put_goal()


func _put_goal() -> void:
	if _goal: _goal.position = Vector2(_wide - _goal.size.x - 30.0, HIGH - 2.0)


func _cross_out() -> void:
	_beaten = true
	var l := Ink.drawing(&"under", 12.0, Ink.RED, Ink.CRAYON, 1.5)
	l.scale.x = (_goal_ink.size.x + 10.0) / l.size.x
	l.position = _goal_ink.position + Vector2(-5.0, 12.0)
	_goal.add_child(l)
	l.write_in(0.18)
	nod(0.10)


func _process(dt: float) -> void:
	var low: float = hud.words_top(X + _wide)
	position.y = lerpf(position.y, minf(Y, low - HIGH - 16.0 - (34.0 if _goal else 0.0)) if not over else position.y, 1.0 - exp(-dt * 12.0))
	_line.position.x = lerpf(_line.position.x, _slide(), 1.0 - exp(-dt * 14.0))
	for i in _words: i.modulate.a = clampf(1.0 + (i.position.x + _line.position.x) / 50.0, 0.0, 0.62 if _stamped else 1.0)
	if over: return
	_fuse.drawn = clampf(run.left / TrickRun.GRACE, 0.0, 0.999)
	_fuse.color = Ink.RED if run.left < 0.9 else Ink.LEAD
	_put_goal()
	_count -= dt
	var want := run.points()
	if _count > 0.0 or _shown == want: return
	_count = 0.035
	_shown = want if absi(want - _shown) < 3 else _shown + ceili((want - _shown) * 0.4)
	_number.put(str(_shown))
	_put_numbers()
	if _goal and not _beaten and _shown > int(_goal.get_meta(&"points")): _cross_out()


## It counts: what made it special, the stamp, and away. on_top: the small line of the sticker.
func finish(bill: Dictionary, comment: String, on_top: String) -> void:
	if over: return
	over = true
	var level := Comments.size_of_run(bill.points)
	_fuse.hide()
	for b: Array in bill.bonus: _word("%s × %s" % [b[0], str(b[1]).trim_suffix(".0")], false, Ink.RED).write_in(0.2)
	_fit()
	var t := create_tween()
	t.tween_interval(0.12 if bill.bonus.is_empty() else 0.45)
	t.tween_callback(_stamp.bind(bill.points, level))
	t.tween_interval(0.95 + level * 0.18)
	t.tween_callback(_fly.bind(bill.points, comment, on_top, level))


func _stamp(points: int, level: int) -> void:
	_number.hide()
	_factor.hide()
	_stamped = true
	var s := Ink.new(str(points), STAMP[level], Ink.RED, Ink.CRAYON, {"weight": 1.55, "seed": 7})
	s.pivot_offset = s.size * 0.5
	s.position = Vector2(_wide - 26.0 - s.size.x, (HIGH - s.size.y) * 0.5 - 8.0)
	s.rotation = -0.07
	_paper.add_child(s)
	var ring := Ink.drawing(&"circle", s.size.y * 0.98, Ink.RED, Ink.CRAYON, 0.55)
	ring.scale.x = (s.size.x + 44.0) / ring.size.x
	ring.position = Vector2(-22.0, s.size.y * 0.0)
	s.add_child(ring)
	s.position.x -= 14.0
	_window.size.x = s.position.x - 46.0
	s.scale = Vector2.ONE * 2.2
	s.modulate.a = 0.2
	var t := s.create_tween()
	t.tween_property(s, ^"scale", Vector2.ONE * 0.93, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(s, ^"modulate:a", 1.0, 0.08)
	t.tween_callback(nod.bind(0.05 + 0.03 * level))
	t.tween_callback(Sfx.ui.bind(&"ui_sticker", 2.0))
	t.tween_property(s, ^"scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _fly(points: int, comment: String, on_top: String, level: int) -> void:
	Sfx.ui(&"ui_note")
	var t := create_tween().set_parallel()
	pivot_offset = Vector2(_wide * 0.5, HIGH * 0.5)
	var to: Vector2 = hud.sticker_place() - pivot_offset
	t.tween_property(self, ^"position:x", to.x, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(self, ^"position:y", to.y, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, ^"rotation", 0.5, 0.42)
	t.tween_property(self, ^"scale", Vector2.ONE * 0.34, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(self, ^"modulate:a", 0.0, 0.08).set_delay(0.36)
	t.chain().tween_callback(func() -> void:
		hud.stick(comment, points, on_top, level + 1)
		queue_free())


## A new run begins before this strip is gone: it makes room at once.
func hurry() -> void:
	if over: position.y -= HIGH + 24.0

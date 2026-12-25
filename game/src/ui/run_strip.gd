class_name RunStrip
extends Control
## A torn strip of paper at the lower edge, left of the cat: the words of the run, what it is worth, a pencil line for the time that is left, and the record of this room on a scrap below it.
## The newest words stand big in the lowest row. What has no room there any more goes up into small rows, and the paper grows upwards with them. After ROWS rows the oldest row is torn off.
## The HUD makes one for each run (from the second word or 40 points on) and calls grow() for every word. finish() stamps the number, then the strip flies to the stickers and becomes one.

const X := 44.0
const Y := 806.0                 ## as low as it goes
const HIGH := 96.0
const NUMBER := 222.0            ## room for number and factor at the right end
const LETTERS := 35.0
const SMALL := 0.70              ## size of the words in the upper rows
const ROW := 29.0
const ROWS := 3
const STAMP := [70.0, 88.0, 112.0, 138.0]

var hud: Control
var run: TrickRun
var over := false                ## it was stamped
var _paper: Paper
var _line := Control.new()
var _words: Array[Ink] = []      ## all that are still on the paper, the oldest first
var _first := 0                  ## number of the first of them in the run
var _rows: Array = [[]]          ## of small words, the last one is still being filled
var _low: Array[Ink] = []        ## the big ones
var _number: Ink
var _factor: Ink
var _fuse: Ink
var _goal: Paper
var _goal_ink: Ink
var _room: StringName = &""
var _beaten := false
var _tall := 0.0                 ## how much higher the paper is than at the beginning
var _room_right := NUMBER        ## for the number, or for the stamp
var _wide := 0.0                 ## of the paper
var _shown := 0
var _count := 0.0
var _nod: Tween
var _aside := Vector2.ZERO       ## a step to the left or down, off the cat
var _age := 0.0
var _away := false               ## it flies to the stickers


func _init(of: Control, r: TrickRun) -> void:
	hud = of
	run = r
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper = Paper.new(Vector2(340.0, HIGH), Paper.NOTE, Paper.LEFT | Paper.RIGHT)
	add_child(_paper)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.position = Vector2(26.0, 4.0)
	_paper.add_child(_line)
	_number = Ink.new(str(r.points()), 66.0, Ink.BLUE, Ink.PEN, {"weight": 1.35, "seed": 3})
	_shown = r.points()
	_factor = Ink.new(" ", 31.0, Ink.LEAD, Ink.PENCIL, {"seed": 5})
	_fuse = Ink.drawing(&"under", 9.0, Ink.LEAD, Ink.PENCIL, 2.6)
	for i: Ink in [_number, _factor, _fuse]: _paper.add_child(i)
	for i in run.items: _word(i.words, i.crime)
	_fit()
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
		var k := run.items.find(item) - _first
		if k >= 0 and k < _words.size():
			_words[k].put(_plus(item.words, k + _first))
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
	var i := Ink.new(_plus(words, _words.size() + _first), LETTERS, Ink.RED if crime else tint, Ink.PEN, {"weight": 1.15, "pale": Color(0.9, 0.9, 0.9, 0.55)})
	_line.add_child(i)
	_words.append(i)
	_low.append(i)
	i.set_meta(&"new", true)
	return i


static func _long_of(row: Array, scale_ := 1.0) -> float:
	var l := 0.0
	for i: Ink in row: l += (i.size.x + 11.0) * scale_
	return l


## Room that the number and its factor need now.
func _needs() -> float: return maxf(NUMBER, 26.0 + _number.size.x + 12.0 + (_factor.size.x if run.factor() > 1.0 else 0.0) + 18.0)


## Finds the place of every word, and the size of the paper.
func _fit() -> void:
	_factor.put("× " + String.num(run.factor(), 2) if run.factor() > 1.0 else " ")
	if not over: _room_right = maxf(_room_right, _needs())
	var room := most_wide() - _room_right - 52.0
	_rows = [[]]                               # from the beginning: a word in a row above may have grown
	_low.assign(_words)
	while _low.size() > 1 and _long_of(_low) > room: _go_up(_low.pop_front())
	while _rows.size() > ROWS:
		for i: Ink in _rows.pop_front():
			_words.erase(i)
			_first += 1
			i.queue_free()
	var n := _rows.size() if not (_rows[0] as Array).is_empty() else 0
	_wide = clampf(_long_of(_low) + _room_right + 50.0, 400.0 if n == 0 else most_wide(), most_wide())
	var before := _tall
	_tall = ROW * n
	for i in _words: i.position.y += _tall - before             # the paper grows upwards, the words stay
	for r in n: _set_row(_rows[r], 12.0 + ROW * r, SMALL)
	_set_row(_low, 13.0 + _tall, minf(1.0, room / maxf(_long_of(_low), 1.0)))
	_paper.resize(Vector2(_wide, HIGH + _tall))
	_paper.position.y = -_tall
	_paper.pivot_offset = Vector2(_wide * 0.8, HIGH + _tall)
	_fuse.scale.x = (_wide - 62.0) / _fuse.size.x
	_fuse.position = Vector2(30.0, HIGH + _tall - 25.0)
	_put_numbers()


func _set_row(row: Array, y: float, big: float) -> void:
	var x := 0.0
	for i: Ink in row:
		var other_row: bool = absf(i.position.y - y) > 20.0 and not i.has_meta(&"new")
		i.set_meta(&"to", Vector2(x, y + (1.0 - big) * 8.0))
		i.set_meta(&"big", big)
		x += (i.size.x + 11.0) * big
		if other_row:                       # it does not fly over the others, it is written again up there
			i.set_meta(&"new", true)
			i.modulate.a = 0.0
			i.create_tween().tween_property(i, ^"modulate:a", 1.0, 0.16)
		if not i.has_meta(&"new"): continue
		i.remove_meta(&"new")
		i.position = i.get_meta(&"to")
		i.scale = Vector2.ONE * big


func _go_up(i: Ink) -> void:
	if not (_rows[-1] as Array).is_empty() and _long_of(_rows[-1] + [i], SMALL) > most_wide() - 52.0: _rows.append([])
	(_rows[-1] as Array).append(i)


func _put_numbers() -> void:
	_number.position = Vector2(_wide - 26.0 - _number.size.x, 8.0 + _tall)
	_factor.position = Vector2(_number.position.x - 12.0 - _factor.size.x, 30.0 + _tall)


## The record that hangs in this room. 0 = none yet.
func goal(room: StringName, points: int) -> void:
	if room == _room or over: return
	_room = room
	_beaten = false
	if _goal: _goal.queue_free()
	_goal = null
	if points <= 0: return
	_goal_ink = Ink.new("%s record {%d}" % [Tricks.room_name(room), points], 31.0, Ink.LEAD, Ink.PENCIL, {"pale": Color(1, 1, 1, 1)})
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
	_age += dt
	if not _away:
		var home := Vector2(X, minf(Y, low - HIGH - 16.0 - (34.0 if _goal else 0.0)))
		var step := Vector2.ZERO
		if hud.has_method(&"clear_of"): step = hud.clear_of(Rect2(home - Vector2(0, _tall), Vector2(_wide, HIGH + _tall + (40.0 if _goal else 0.0))), [Vector2.LEFT, Vector2.DOWN])
		_aside = _aside.lerp(step, 1.0 - exp(-dt * 30.0))
		position.y = lerpf(position.y, home.y + step.y, 1.0 - exp(-dt * (30.0 if step != Vector2.ZERO else 12.0)))
		if _age > 0.24: position.x = X + _aside.x
	var share := 1.0 - exp(-dt * 14.0)
	for row: Array in _rows + [_low]:                          # one behind the other: a word that moves waits for the one before it
		var from := -INF
		for i: Ink in row:
			var to: Vector2 = i.get_meta(&"to")
			i.scale = i.scale.lerp(Vector2.ONE * float(i.get_meta(&"big")), share)
			i.position = Vector2(maxf(lerpf(i.position.x, to.x, share), from), to.y)
			from = i.position.x + (i.size.x + 6.0) * i.scale.x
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
	if _needs() > _room_right: _fit()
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
	var s := Ink.new(str(points), STAMP[level], Ink.RED, Ink.CRAYON, {"weight": 1.55, "seed": 7})
	s.pivot_offset = s.size * 0.5
	s.position = Vector2(_wide - 26.0 - s.size.x, _tall + (HIGH - s.size.y) * 0.5 - 8.0)
	s.rotation = -0.07
	_paper.add_child(s)
	var ring := Ink.drawing(&"circle", s.size.y * 0.98, Ink.RED, Ink.CRAYON, 0.55)
	ring.scale.x = (s.size.x + 44.0) / ring.size.x
	ring.position = Vector2(-22.0, s.size.y * 0.0)
	s.add_child(ring)
	s.position.x -= 14.0
	_line.modulate.a = 0.62
	_room_right = _wide - s.position.x + 6.0
	var wide := _wide
	_fit()                                                # words make room for the stamp
	s.position = Vector2(s.position.x + _wide - wide, _tall + (HIGH - s.size.y) * 0.5 - 8.0)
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
	_away = true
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

class_name Page
extends Control
## One sheet of a menu with rows: buttons, sliders, ticks, choices, a line to type a name. Menu tells it what the player presses. Everything works with mouse, keys and gamepad.

signal selection_changed(index: int)

const ROW := 54.0
const WORDS := 38.0

class Row extends Control:
	var page: Page
	var label: Ink
	var value: Ink                   ## words at the right side
	var line: Ink                    ## a pencil line under the chosen row
	var bead: Ink
	var kind := &"button"
	var act: Callable
	var read: Callable               ## the present value
	var store: Callable              ## put(value)
	var low := 0.0
	var high := 1.0
	var step := 0.1
	var names: Array = []
	var values: Array = []
	var show_as: Callable
	var hint := ""
	var is_on := false

	func words_wide() -> float: return size.x * 0.52 if kind != &"button" else size.x

	func refresh() -> void:
		match kind:
			&"slider":
				var u := inverse_lerp(low, high, float(read.call()))
				bead.position = Vector2(words_wide() + u * (size.x - words_wide() - 112.0) - bead.size.x * 0.5, 15.0)
				value.put(show_as.call(read.call()))
				value.position = Vector2(size.x - value.size.x, 5.0)
			&"tick":
				value.put("yes" if read.call() else "no")
				value.position = Vector2(words_wide(), 5.0)
				value.color = Ink.BLUE if read.call() else Color(Ink.LEAD, 0.65)
			&"choice":
				var i := maxi(values.find(read.call()), 0)
				value.put("← " + str(names[i]) + " →" if is_on else str(names[i]))
				value.position = Vector2(words_wide() - (24.0 if is_on else 0.0), 5.0)
			&"name":
				value.put(str(read.call()) + ("_" if is_on else ""))
				value.position = Vector2(words_wide(), 5.0)

	func turn(by: int) -> void:
		match kind:
			&"slider": store.call(clampf(snappedf(float(read.call()) + by * step, step), low, high))
			&"tick": store.call(not read.call())
			&"choice": store.call(values[posmod(values.find(read.call()) + by, values.size())])
			_: return
		Sfx.ui(&"ui_tick")
		refresh()

	func press() -> void:
		if kind == &"button":
			Sfx.ui(&"ui_pick")
			act.call()
		elif kind != &"slider" and kind != &"name": turn(1)

	func drag(x: float) -> void:
		var u := clampf((x - words_wide()) / (size.x - words_wide() - 112.0), 0.0, 1.0)
		var v := snappedf(lerpf(low, high, u), step)
		if not is_equal_approx(v, float(read.call())):
			store.call(v)
			refresh()

	func choose(on: bool) -> void:
		if on == is_on: return
		is_on = on
		if line == null:
			line = Ink.drawing(&"under", 10.0, Ink.RED, Ink.CRAYON, 0.9)
			add_child(line)
			line.scale.x = (label.size.x + 14.0) / maxf(line.size.x, 1.0)
			line.position = Vector2(-6.0, 43.0)
		line.visible = on
		if on: line.write_in(0.16)
		create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(label, ^"position:x", 9.0 if on else 0.0, 0.12)
		refresh()


var sheet: Paper
var rows: Array[Row] = []
var chosen := -1
var back: Callable               ## what Escape does here
var by_tab := false              ## the key for the notes closes it too
var foot: Ink
var typing: Row
var _dragged: Row


func _init(wide: Vector2, title := "", torn := Paper.BOTTOM) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = wide
	custom_minimum_size = wide
	sheet = Paper.new(wide, Paper.NOTE, torn)
	add_child(sheet)
	if title != "":
		var t := Ink.new(title, 60.0, Ink.BLUE, Ink.PEN, {"weight": 1.2})
		t.position = Vector2(64, 34)
		sheet.add_child(t)
		t.write_in(0.45)


func text(words: String, at: Vector2, letters := 28.0, tint := Ink.LEAD, wide := 0.0, style := Ink.PENCIL) -> Ink:
	var i := Ink.new(words, letters, tint, style, {"wide": wide})
	i.position = at
	sheet.add_child(i)
	return i


func row(words: String, at: Vector2, wide: float, kind := &"button") -> Row:
	var r := Row.new()
	r.page = self
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.kind = kind
	r.position = at
	r.size = Vector2(wide, ROW)
	r.label = Ink.new(words, WORDS, Ink.BLUE)
	r.label.position.y = 5.0
	r.add_child(r.label)
	if kind != &"button":
		r.value = Ink.new(" ", WORDS if kind != &"slider" else 32.0, Ink.BLUE, Ink.PEN, {"seed": 2})
		r.add_child(r.value)
	if kind == &"slider":
		var l := Ink.drawing(&"slider", 6.0, Color(Ink.LEAD, 0.6), Ink.PENCIL, 0.7)
		l.position = Vector2(r.words_wide(), 24.0)
		l.scale.x = (wide - r.words_wide() - 112.0) / l.size.x
		r.add_child(l)
		r.bead = Ink.drawing(&"paw", 26.0, Ink.RED, Ink.PEN, 1.0)
		r.add_child(r.bead)
	sheet.add_child(r)
	rows.append(r)
	return r


func button(words: String, at: Vector2, act: Callable, hint := "") -> Row:
	var r := row(words, at, Pen.measure(words, WORDS) + 20.0)
	r.act = act
	r.hint = hint
	return r


func slider(words: String, at: Vector2, wide: float, key: String, low: float, high: float, step: float, show_as: Callable) -> void:
	var r := row(words, at, wide, &"slider")
	r.low = low
	r.high = high
	r.step = step
	r.show_as = show_as
	_bind(r, key)


func tick(words: String, at: Vector2, wide: float, key: String) -> void:
	_bind(row(words, at, wide, &"tick"), key)


func choice(words: String, at: Vector2, wide: float, key: String, values: Array, names: Array) -> Row:
	var r := row(words, at, wide, &"choice")
	r.values = values
	r.names = names
	if key != "": _bind(r, key)
	return r


func _bind(r: Row, key: String) -> void:
	r.read = func() -> Variant: return Cfg.v(key)
	r.store = func(v: Variant) -> void: Cfg.put(key, v)
	r.refresh()


# --- what the player does ---

func choose(i: int, loud := true) -> void:
	if rows.is_empty() or i == chosen: return
	if chosen >= 0: rows[chosen].choose(false)
	chosen = i
	if i < 0: return
	rows[i].choose(true)
	if loud: Sfx.ui(&"ui_tick")
	if foot: foot.put(rows[i].hint if rows[i].hint != "" else " ")
	selection_changed.emit(i)


func step(by: int) -> void:
	if not rows.is_empty(): choose(posmod(chosen + by, rows.size()) if chosen >= 0 else 0)


func turn(by: int) -> void:
	if chosen >= 0: rows[chosen].turn(by)


func press() -> void:
	if chosen >= 0: rows[chosen].press()


## p: place in the space of the sheet
func mouse_at(p: Vector2) -> int:
	for i in rows.size():
		if Rect2(rows[i].position - Vector2(12, 0), rows[i].size + Vector2(24, 0)).has_point(p): return i
	return -1


func mouse(e: InputEventMouse) -> void:
	var p := sheet.get_global_transform().affine_inverse() * e.global_position
	var i := mouse_at(p)
	if e is InputEventMouseMotion:
		if _dragged: _dragged.drag(p.x - _dragged.position.x)
		elif i >= 0: choose(i)
		return
	var b := e as InputEventMouseButton
	if b.button_index != MOUSE_BUTTON_LEFT: return
	if not b.pressed: _dragged = null
	elif i >= 0:
		choose(i, false)
		if rows[i].kind == &"slider":
			_dragged = rows[i]
			_dragged.drag(p.x - _dragged.position.x)
		elif rows[i].kind == &"choice" and p.x - rows[i].position.x < rows[i].words_wide(): rows[i].turn(-1)
		else: rows[i].press()


func key(e: InputEventKey) -> bool:
	if chosen < 0 or rows[chosen].kind != &"name": return false
	var r := rows[chosen]
	var now := str(r.read.call())
	if e.keycode == KEY_BACKSPACE: r.store.call(now.left(-1))
	else:
		var c := char(e.unicode) if e.unicode >= 32 else ""
		if c == "" or not PenLetters.has(c) or now.length() >= 14: return false
		r.store.call(now + c)
	Sfx.ui(&"ui_pencil")
	r.refresh()
	return true

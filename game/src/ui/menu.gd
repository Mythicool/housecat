class_name Menu
extends Control
## Holds the open page of the menu and hands it the keys, the gamepad and the mouse. The pages themselves are made in pages.gd.

const REPEAT := 0.13

var ui: Node
var page: Page
var _held := 0.0
var _hold_way := Vector2i.ZERO
var _veil: ColorRect
var _mat := ShaderMaterial.new()
var _before: Array[Page] = []
var _fade: Tween


func _init(of: Node) -> void:
	ui = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


## The veil lies under the menu, in real pixels.
func make_veil(under: CanvasLayer) -> void:
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = load("res://shaders/ui/veil.gdshader")
	_veil.material = _mat
	_veil.visible = false
	under.add_child(_veil)
	under.move_child(_veil, 0)


func veil(on: bool, side := 0.0) -> void:
	if on: _mat.set_shader_parameter(&"side", side)
	if on and not _veil.visible: _mat.set_shader_parameter(&"amount", 0.0)
	_veil.visible = true
	if _fade: _fade.kill()
	var t := create_tween()
	_fade = t
	t.tween_property(_mat, ^"shader_parameter/amount", 1.0 if on else 0.0, 0.25)
	if not on: t.tween_callback(_veil.hide)


func is_open() -> bool:
	return page != null


## Shows a page. The one below waits until this one closes.
func open(p: Page, at: Vector2, tilt := 0.0) -> void:
	if page:
		_before.append(page)
		page.hide()
	_show(p)
	p.position = at
	p.pivot_offset = p.size * 0.5
	p.rotation_degrees = tilt
	add_child(p)
	if Ui.pad or p.back.is_valid(): p.choose(0, false)
	Sfx.ui(&"ui_note")
	p.modulate.a = 0.0
	p.position.y += 40.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(p, ^"modulate:a", 1.0, 0.15)
	t.tween_property(p, ^"position:y", at.y, 0.28)


func _show(p: Page) -> void:
	page = p
	if p: p.show()


## Closes the page on top.
func close() -> void:
	if page == null: return
	Sfx.ui(&"ui_note", -4.0)
	page.queue_free()
	_show(_before.pop_back() if not _before.is_empty() else null)


func close_all() -> void:
	while page: close()


func _input(e: InputEvent) -> void:
	if page == null: return
	if e is InputEventMouse:
		page.mouse(e)
		return
	if e is InputEventKey and e.pressed and page.key(e):
		get_viewport().set_input_as_handled()
		return
	if e.is_echo(): return
	var used := true
	var name_row := page.chosen >= 0 and page.rows[page.chosen].kind == &"name" and e is InputEventKey
	if e.is_action_pressed(&"ui_accept") or e.is_action_pressed(&"use") and not e is InputEventJoypadButton and not name_row: page.press()
	elif e.is_action_pressed(&"ui_cancel") or e.is_action_pressed(&"pause") or page.by_tab and e.is_action_pressed(&"notes"):
		if page.back.is_valid(): page.back.call()
	else: used = false
	if used: get_viewport().set_input_as_handled()


func _way() -> Vector2i:
	var typing := page.chosen >= 0 and page.rows[page.chosen].kind == &"name"
	var x := int(Input.is_action_pressed(&"ui_right")) - int(Input.is_action_pressed(&"ui_left"))
	var y := int(Input.is_action_pressed(&"ui_down")) - int(Input.is_action_pressed(&"ui_up"))
	if not typing:
		if x == 0: x = int(Input.is_action_pressed(&"right")) - int(Input.is_action_pressed(&"left"))
		if y == 0: y = int(Input.is_action_pressed(&"back")) - int(Input.is_action_pressed(&"forward"))
	return Vector2i(0, y) if y != 0 else Vector2i(x, 0)


func _process(dt: float) -> void:
	if page == null: return
	var w := _way()
	if w == Vector2i.ZERO:
		_hold_way = w
		return
	if w == _hold_way:
		_held -= dt
		if _held > 0.0: return
		_held = REPEAT
	else:
		_hold_way = w
		_held = 0.38
	if w.y != 0: page.step(w.y)
	else: page.turn(w.x)

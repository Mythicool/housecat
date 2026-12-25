class_name Ink
extends Control
## Words or a drawing on the screen, made by Pen. Give it a text (or a doodle) and it takes the size that it needs. write_in(seconds) lets the pen write it.
##   var i := Ink.new("Good morning", 40.0, Ink.BLUE)      paper.add_child(i)
## With `rim` the letters get a dark edge, so light words can be read on any picture.

const BLUE := Color(0.13, 0.17, 0.33)
const LEAD := Color(0.22, 0.21, 0.22)
const RED := Color(0.72, 0.13, 0.12)
const CHALK := Color(0.99, 0.97, 0.92)
enum { PEN, PENCIL, CRAYON }

static var _mat: ShaderMaterial  ## the browser version gives each one a copy: numbers of its own for each thing (instance uniforms) do not reach a flat shader in WebGL, and nothing was drawn

var written: Pen.Written
var color := BLUE: set = set_color
var text := ""
var doodle: StringName = &""
var letters := 30.0              ## size of the letters, or height of the drawing
var rim := Color(0, 0, 0, 0)
var options := {}
var drawn := 1.0: set = set_drawn          ## 0..1 of the way of the pen
var _rim: Node2D
var _fat: Pen.Written           ## the mesh of the rim, it must live as long as it is drawn
var _tween: Tween


func _init(words := "", size_ := 30.0, tint := BLUE, style := PEN, o := {}) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/ui/ink.gdshader")
	material = _mat.duplicate()
	letters = size_
	color = tint
	options = o
	(material as ShaderMaterial).set_shader_parameter(&"style", float(style))
	if words != "": put(words)


static func drawing(what: StringName, high: float, tint := BLUE, style := PEN, weight := 1.0) -> Ink:
	var i := Ink.new("", high, tint, style, {"weight": weight})
	i.picture(what)
	return i


func put(words: String) -> Ink:
	if words == text and written: return self
	text = words
	written = Pen.write(words, letters, options)
	_fit()
	return self


func picture(what: StringName) -> Ink:
	doodle = what
	written = Pen.draw(what, letters, options.get("weight", 1.0))
	_fit()
	return self


## A dark edge around the letters.
func outlined(tone := Color(0.05, 0.04, 0.06, 0.85), wide := 2.6) -> Ink:
	rim = tone
	if _rim == null:
		_rim = Node2D.new()
		_rim.show_behind_parent = true
		_rim.material = _mat.duplicate()
		_rim.draw.connect(func() -> void:
			var fat := options.duplicate()
			fat.weight = float(options.get("weight", 1.0)) * wide
			if not fat.has("seed"): fat.seed = hash(text)
			_fat = Pen.write(text, letters, fat) if text != "" else Pen.draw(doodle, letters, fat.weight)
			_rim.draw_mesh(_fat.mesh, null, Transform2D.IDENTITY, rim))
		add_child(_rim)
	return self


func set_color(c: Color) -> void:
	color = c
	queue_redraw()


func set_drawn(share: float) -> void:
	drawn = share
	var far := 1e6 if share >= 1.0 or written == null else written.length * share
	(material as ShaderMaterial).set_shader_parameter(&"drawn", far)
	if _rim: (_rim.material as ShaderMaterial).set_shader_parameter(&"drawn", far)


## The pen writes it now. Returns the seconds that it takes, at the usual speed when seconds = 0.
func write_in(seconds := 0.0, wait := 0.0) -> float:
	if written == null: return 0.0
	if seconds <= 0.0: seconds = clampf(written.length / 900.0, 0.25, 2.5)
	if _tween: _tween.kill()
	drawn = 0.0
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(self, ^"drawn", 1.0, seconds).set_delay(wait)
	return seconds + wait


func peel(line: Vector4) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"fold", line)


func _fit() -> void:
	custom_minimum_size = written.size
	size = written.size
	drawn = drawn
	queue_redraw()
	if _rim: _rim.queue_redraw()


func _draw() -> void:
	if written: draw_mesh(written.mesh, null, Transform2D.IDENTITY, color)

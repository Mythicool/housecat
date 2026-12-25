class_name Paper
extends Control
## A piece of paper on the screen, everything about it is drawn by paper.gdshader. Children (Ink) lie on it.
##   var p := Paper.new(Vector2(400, 300), Paper.NOTE, Paper.TOP | Paper.BOTTOM)

enum { NOTE, TAPE, STICKER, KEY, SCRAP, RING, STAR }
const TOP := 1
const BOTTOM := 2
const LEFT := 4
const RIGHT := 8
const CREAM := Color(0.955, 0.925, 0.85)
const ROOM := 26.0               ## for the shadow around it

static var _mat: ShaderMaterial  ## the browser version gives each one a copy: numbers of its own for each thing (instance uniforms) do not reach a flat shader in WebGL, and nothing was drawn

var kind := NOTE
var tint := CREAM: set = set_tint
var seed_ := 0.0
var torn := 0
var lines := 0.0                 ## distance of ruled lines, 0 = none
var first := 0.0                 ## height of the first one
var _flap: Control


func _init(wide: Vector2, what := NOTE, torn_sides := 0, sd := -1.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/ui/paper.gdshader")
	material = _mat.duplicate()
	kind = what
	torn = torn_sides
	seed_ = sd if sd >= 0.0 else randf() * 90.0
	resize(wide)


func resize(to: Vector2) -> void:
	custom_minimum_size = to
	size = to
	pivot_offset = to * 0.5
	(material as ShaderMaterial).set_shader_parameter(&"box", to)
	show_look()


func show_look() -> void:
	(material as ShaderMaterial).set_shader_parameter(&"look", Vector4(kind, seed_, torn, lines))
	(material as ShaderMaterial).set_shader_parameter(&"extra", Vector4(1.0, 0.0, first, 0.0))
	queue_redraw()


func ruled(gap: float, from: float) -> Paper:
	lines = gap
	first = from
	show_look()
	return self


## For a RING: how full it is, 0..1.
func fill(share: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"extra", Vector4(1.0, share, 0.0, 0.0))


func set_tint(c: Color) -> void:
	tint = c
	queue_redraw()


## A strip of tape that holds it. at: middle of the strip.
func tape(at: Vector2, degrees := -4.0, long := 96.0) -> Paper:
	var t := Paper.new(Vector2(long, 27.0), TAPE, LEFT | RIGHT)
	t.tint = Color(0.93, 0.87, 0.66)
	add_child(t)
	t.position = at - t.size * 0.5
	t.rotation_degrees = degrees
	return t


## A corner comes off. way: direction to that corner, share 0..1 of the paper that is gone. All Ink on it is cut too.
func peel(way: Vector2, share: float) -> void:
	way = way.normalized()
	var far := absf(way.x) * size.x * 0.5 + absf(way.y) * size.y * 0.5
	var z := way.dot(size * 0.5) + far * (1.0 - 2.0 * share)
	(material as ShaderMaterial).set_shader_parameter(&"fold", Vector4(way.x, way.y, z, 0.0))
	for c in get_children():
		if c is Ink: (c as Ink).peel(Vector4(way.x, way.y, z - way.dot((c as Ink).position), 0.0))
	if share <= 0.0: return
	if _flap == null:
		_flap = Control.new()
		_flap.material = _mat.duplicate()
		_flap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flap.draw.connect(func() -> void: _flap.draw_rect(Rect2(Vector2.ZERO, size).grow(ROOM), Color.WHITE))
		add_child(_flap)
	(_flap.material as ShaderMaterial).set_shader_parameter(&"box", size)
	(_flap.material as ShaderMaterial).set_shader_parameter(&"look", Vector4(kind, seed_, torn, 0.0))
	(_flap.material as ShaderMaterial).set_shader_parameter(&"fold", Vector4(way.x, way.y, z, 1.0))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size).grow(ROOM), tint)

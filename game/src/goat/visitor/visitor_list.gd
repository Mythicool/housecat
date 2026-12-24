class_name VisitorList
extends Node3D
## His list: a long roll of paper out of his pocket. One end hangs from his hand, the other one rolls over the floor. The names are written by the pen of the game, once, into a small picture.
##   var l := VisitorList.new()     stage.add_child(l)     l.unroll(hand, way)     l.strike_out()     the cat was good after all

const WIDE := 0.25
const LONG := 2.7
const PIX := Vector2i(400, 1600)          ## the first LONG * 0.6 metres. After that the names are too far away to be read
const BIG := 1262.0                        ## pixels from the top: here the paper lies on the floor
const NAMES := ["Ada", "Ben", "Carla", "Dino", "Emil", "Flora", "Gus", "Hanna", "Ida", "Jon", "Karl", "Lena", "Mia", "Nils", "Olga", "Paul", "Rosa", "Sam", "Tom", "Uma", "Vera", "Will", "Yara", "Zoe"]

var _mi := MeshInstance3D.new()
var _view: SubViewport
var _bad: Control
var _good: Control
var foot := Vector3.ZERO                  ## the middle of what lies on the floor


func _init() -> void:
	name = "TheList"
	add_child(_mi)


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = PIX
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	var paper := ColorRect.new()
	paper.color = Color(0.93, 0.89, 0.79)
	paper.size = Vector2(PIX)
	_view.add_child(paper)
	var cat := String(Cfg.v("game/cat_name")).to_upper()
	for top: float in [20.0, BIG]:                    # above, for him, and once more where the paper meets the floor, for a cat
		_word("GOOD", 74, Vector2(100, top), Ink.LEAD, 1.4)
		_word("NOT", 74, Vector2(300, top), Ink.RED, 1.4)
	for i in 64:
		var col := 0 if i < 40 else 1
		var row := i if col == 0 else i - 40
		var y := 118.0 + row * 48.0
		if y > BIG - 60.0: y += 330.0
		if y < PIX.y - 40: _word(NAMES[(i * 7 + 3) % NAMES.size()], 44, Vector2(100 + col * 200, y), Ink.BLUE, 0.9)
	_good = _word(cat, 150, Vector2(100, BIG + 110.0), Ink.BLUE, 1.5)
	_line(_good, Ink.RED)
	_bad = _word(cat, 150, Vector2(300, BIG + 110.0), Ink.RED, 2.2)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/visitor_list.gdshader")
	m.set_shader_parameter("names", _view.get_texture())
	_mi.material_override = m


func _word(text: String, size: float, mid: Vector2, tone: Color, weight: float) -> Ink:
	var i := Ink.new(text, size, tone, Ink.PEN, {"weight": weight})
	_view.add_child(i)
	var k := minf(1.0, 186.0 / maxf(i.size.x, 1.0))
	i.scale = Vector2(k, k)
	i.position = mid - Vector2(i.size.x * 0.5 * k, 0.0)
	return i


func _line(over: Control, tone: Color) -> void:
	for k in 2:
		var r := Line2D.new()
		r.width = 5.0
		r.default_color = tone
		var w := over.size.x
		for i in 9: r.add_point(Vector2(-8.0 + (w + 16.0) * i / 8.0, over.size.y * (0.42 + 0.10 * k) + 5.0 * sin(i * 1.7 + k * 2.0)))
		over.add_child(r)


## He crosses out the other one.
func strike_out() -> void:
	_line(_bad, Ink.LEAD)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## From the hand down to the floor and on along way, with a curl at the end.
func unroll(hand: Vector3, way: Vector3, share := 1.0) -> void:
	way = (way * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var line := PackedVector3Array([hand + Vector3.UP * 0.02])
	var drop := hand.y - 0.012
	var all := lerpf(0.45, LONG, share)
	for i in range(1, 15):
		var k := i / 14.0
		if drop * k > all: break
		line.append(hand + Vector3.DOWN * drop * k + way * (0.16 * k * k + 0.05 * sin(k * 5.0)))
	var left := all - drop
	var at := line[-1]
	if left > 0.0:
		var steps := int(left / 0.05)
		for i in steps: line.append(at + way * 0.05 * (i + 1) + Vector3.UP * (0.004 + 0.010 * absf(sin(i * 0.55))) + side * 0.10 * sin(i * 0.10))
	at = line[-1]
	for i in 26:                                    # what is not unrolled yet
		var a := i * 0.62
		var r := 0.034 - i * 0.0010
		line.append(at + Vector3.UP * (0.034 - cos(a) * r) + way * (sin(a) * r + 0.004))
	foot = (hand * Vector3(1, 0, 1) + way * maxf(left, 0.1) * 0.6)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var id := PackedInt32Array()
	var s := 0.0
	for i in line.size():
		if i > 0: s += line[i].distance_to(line[i - 1])
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var up := side.cross(d).normalized()
		for e: float in [-0.5, 0.5]:
			v.append(line[i] + side * e * WIDE)
			n.append(up)
			uv.append(Vector2(0.5 - e, s / (LONG * 0.6)))
		if i > 0:
			var k := i * 2
			id.append_array([k - 2, k, k - 1, k - 1, k, k + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mi.mesh = m

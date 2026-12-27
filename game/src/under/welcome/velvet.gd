extends Node3D
## The velvet of the cushion on which the cat arrives. Its looks are shaders/under/velvet.gdshader, this node knows what has happened to it:
##   stroke(at, way, wide, much)      something slid over it. way: where it went, in the world. The tips of the pile lie down that way
##   press(i, at, wide)               something stands on it now, place i of 12. The cloth goes down to the height of it. lift(i) lets go
##   weigh(at, wide, deep)            something heavy has always stood there. While building only
## The strokes are a picture of the cushion from above. Each one is drawn once by the graphics card and stays, so a thousand of them cost as much as one.

const Close := preload("res://src/under/close.gd")
const Work := preload("res://src/under/shell_work.gd")

const TOP := 2.4                               ## where paws stand
const MID := Vector2(21.775, 0.0)              ## these four stand in velvet_shape.gdshaderinc, too
const HALF := Vector2(3.725, 3.5)
const CELL := Vector2(1.24, 1.16)
const FOLD := 0.066
const DENTS := 12
const PIXELS := Vector2i(1066, 1000)           ## 7 mm each
const NAP := Vector2(-0.10, 0.20)              ## the way the pile has lain since it was woven
const BUTTON := Vector3(0.066, 0.030, 0.066)
const HAIRS := 420
const TUFTS := 260                             ## balls of lint

var top: ShaderMaterial                        ## the tufted upper side
var plain: ShaderMaterial                      ## sides, slide and buttons

var _canvas: SubViewport
var _hand: _Hand
var _dents := PackedVector4Array()
var _weights := PackedVector4Array()
var _dirty := false


## Draws what is waiting and forgets it. The picture itself is never wiped.
class _Hand extends Node2D:
	var brush: Texture2D
	var waiting: Array[Array] = []             ## [place in pixels, half size in pixels, colour]
	func _draw() -> void:
		for w in waiting: draw_texture_rect(brush, Rect2(w[0] - Vector2.ONE * w[1], Vector2.ONE * w[1] * 2.0), false, w[2])
		waiting.clear()


func _init() -> void:
	name = "Velvet"
	_dents.resize(DENTS)
	_weights.resize(6)
	set_process(false)


## The two materials, before anybody draws a mesh with them.
func prepare(tint: Color, under: Node3D) -> void:
	Close.need_cracks()
	var shader := load("res://shaders/under/velvet.gdshader") as Shader
	await under.call(&"breath")
	top = _material(shader, tint)
	top.set_shader_parameter("top", true)
	plain = _material(shader, tint)
	_make_canvas()
	await under.call(&"breath")


func _material(shader: Shader, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("cloth_tint", tint)
	Close.give_maps(m)
	var pile := Close.texture(&"velvet_pile")
	if not pile.is_empty(): m.set_shader_parameter("pile_map", pile.albedo)
	return m


func _make_canvas() -> void:
	_canvas = SubViewport.new()
	_canvas.name = "Strokes"
	_canvas.size = PIXELS
	_canvas.disable_3d = true
	_canvas.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_hand = _Hand.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 64
	g.height = 64
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.82), Color(1, 1, 1, 0.0)])
	_hand.brush = g
	_canvas.add_child(_hand)
	add_child(_canvas)
	for m: ShaderMaterial in [top, plain]: m.set_shader_parameter("strokes", _canvas.get_texture())


# --- building ---

func build(under: Node3D) -> void:
	var cloth: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void:
		var flat := PlaneMesh.new()
		flat.size = HALF * 2.0
		flat.subdivide_width = 370
		flat.subdivide_depth = 348
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, flat.get_mesh_arrays())
		cloth.append(m))
	var see := Work.show(self, "Cloth", cloth[0])
	see.material_override = top
	see.position = Vector3(MID.x, TOP, MID.y)
	see.custom_aabb = AABB(Vector3(-HALF.x, -0.55, -HALF.y), Vector3(HALF.x * 2.0, 0.65, HALF.y * 2.0))
	await under.call(&"breath")
	Work.show(self, "Buttons", await Work.mesh(under, func(k: Kit) -> void:
		for at in buttons(): k.sphere(BUTTON, Vector3(at.x, TOP - FOLD - 0.008, at.y), plain, 28)))
	var hair := ShaderMaterial.new()
	hair.shader = load("res://shaders/under/velvet_hair.gdshader")
	var lint: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void: lint.append(_lint()))
	var lies := Work.show(self, "Lint", lint[0], false)
	lies.material_override = hair
	lies.custom_aabb = AABB(Vector3(MID.x - HALF.x, TOP - 0.5, -HALF.y), Vector3(HALF.x * 2.0, 0.7, HALF.y * 2.0))
	_give_weights(hair)
	_history()


## x and z of every button, where the folds of velvet_form() meet.
static func buttons() -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in range(-8, 9):
		for j in range(-8, 9):
			var goal := Vector2(i + j, i - j) * 0.5 * CELL
			var p := goal
			for k in 6: p = goal - _bend(p)
			if absf(p.x) < HALF.x - 0.22 and absf(p.y) < HALF.y - 0.22: r.append(p + MID)
	return r


static func _bend(p: Vector2) -> Vector2:
	return 0.020 * Vector2(sin(p.y * 4.1 + 0.7) + 0.6 * sin(p.x * 7.3 + 2.0), sin(p.x * 3.7 + 1.9) + 0.6 * sin(p.y * 6.7 + 0.4))


func weigh(at: Vector2, wide: float, deep: float) -> void:
	for i in _weights.size():
		if _weights[i].w > 0.0: continue
		_weights[i] = Vector4(at.x, at.y, wide, deep)
		return


func _give_weights(also: ShaderMaterial) -> void:
	for m: ShaderMaterial in [top, also]: m.set_shader_parameter("weights", _weights)


## Hairs of the cat, balls of lint, crumbs. The graphics card puts them onto the cloth: UV2.x says how high above it a point is.
static func _lint() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	for h in HAIRS + TUFTS * 5:
		var ball := h >= HAIRS
		if not ball or (h - HAIRS) % 5 == 0: rng.seed = 11 + (h if not ball else HAIRS + (h - HAIRS) / 5)
		var p := Vector3(rng.randf_range(-1.0, 1.0) * (HALF.x - 0.25) + MID.x, 0.0, rng.randf_range(-1.0, 1.0) * (HALF.y - 0.25))
		if ball: rng.seed = 5000 + h
		var tone := rng.randf()
		var long := rng.randf_range(0.03, 0.12) if not ball else rng.randf_range(0.015, 0.04)
		var turn := rng.randf() * TAU
		var bend := rng.randf_range(-22.0, 22.0) if not ball else rng.randf_range(60.0, 210.0)
		var up := rng.randf_range(0.0, 0.022) if not ball else rng.randf_range(0.002, 0.016)
		var steps := 9
		for s in steps + 1:
			var u := s / float(steps)
			var n := v.size()
			for side: float in [-1.0, 1.0]:
				v.append(p + Vector3(0.0, 0.003 + up * sin(PI * u), 0.0))
				uv.append(Vector2(u, side))
				c.append(Color(cos(turn) * 0.5 + 0.5, sin(turn) * 0.5 + 0.5, tone, 1.0 if ball else 0.0))
			if s > 0: id.append_array([n - 2, n - 1, n + 1, n - 2, n + 1, n])
			p += Vector3(cos(turn), 0.0, sin(turn)) * long / steps
			turn += bend * long / steps
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# --- strokes ---

## way: the direction, its length does not count. wide: metres from rim to rim. much: 0..1.
func stroke(at: Vector3, way: Vector3, wide: float, much := 0.8) -> void:
	var w := Vector2(way.x, way.z)
	if w.length() > 0.001: w = w.normalized()
	_lay(Vector2(at.x, at.z), w * 0.92, wide, much, 1.0)


func _lay(at: Vector2, lies: Vector2, wide: float, much: float, fresh: float) -> void:
	if _hand == null: return
	var px := (at - MID + HALF) / (HALF * 2.0) * Vector2(PIXELS)
	_hand.waiting.append([px, wide * 0.5 / (HALF.x * 2.0) * PIXELS.x, Color(lies.x * 0.5 + 0.5, lies.y * 0.5 + 0.5, fresh, clampf(much, 0.0, 1.0))])
	_dirty = true
	set_process(true)


func _process(_dt: float) -> void:
	if _dirty:
		_dirty = false
		_hand.queue_redraw()
		_canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	else: set_process(false)


## How it was before today: few hands have brushed it, a thing was dragged away long ago, and somebody small has gone from the slide to the bridge, again and again.
func _history() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	_lay(MID, NAP, HALF.x * 9.0, 1.0, 0.0)
	_lay(MID, NAP, HALF.x * 9.0, 1.0, 0.0)
	for i in 34:
		var p := MID + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * HALF
		var way := Vector2.from_angle(rng.randf() * TAU)
		var turn := rng.randf_range(-0.5, 0.5)
		for s in 7:
			_lay(p, way * rng.randf_range(0.30, 0.62), rng.randf_range(0.20, 0.30), 0.42, 0.10)
			way = way.rotated(turn / 7.0)
			p += way * 0.085
	for walk in 3:
		var x := 23.2
		var side := 1.0
		var off := rng.randf_range(-0.10, 0.10)
		while x < 25.42:
			var z := off * (1.0 - (x - 23.2) / 2.4) + 0.05 * sin(x * 3.0 + walk)
			_lay(Vector2(x, z + side * 0.034), Vector2(-0.40, 0.08 * side), 0.078, 0.42, 0.25)
			x += rng.randf_range(0.085, 0.115)
			side = -side


# --- what stands on it now ---

## at: the under side of the paw. wide: its radius.
func press(i: int, at: Vector3, wide: float) -> void: _dents[i] = Vector4(at.x, at.z, wide, at.y - TOP)


func lift(i: int) -> void: _dents[i] = Vector4.ZERO


## Once in each picture, after all press() and lift().
func show_dents() -> void:
	var low := Vector2(INF, INF)
	var most := Vector2(-INF, -INF)
	for d in _dents:
		if d.z <= 0.0: continue
		low = low.min(Vector2(d.x, d.y))
		most = most.max(Vector2(d.x, d.y))
	top.set_shader_parameter("pressed_near", Vector3((low.x + most.x) * 0.5, (low.y + most.y) * 0.5, low.distance_to(most) * 0.5 + 0.45) if low.x < INF else Vector3.ZERO)
	top.set_shader_parameter("dents", _dents)

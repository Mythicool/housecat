extends MeshInstance3D
## A heap of deep dust. It carries nobody: the cat goes through it to the floor, and whatever it does stays as a trench until the dust has settled again (minutes, and never while the cat is near).
##   deep_at(p)            metres of dust that lie here now
##   press(p, r, y)        pushed down to the height y in a circle, the walls slide after
##   dive(p, r, fast)      somebody falls in
##   blow(from, way, far)  a sneeze
## One height for each cell of a square grid. All drifts share one flat mesh, the graphics card lifts it (shaders/under/dust_drift.gdshader).

const Ground := preload("res://src/under/shell_floor.gd")
const Close := preload("res://src/under/close.gd")
const Cloud := preload("res://src/under/sneeze/cloud.gd")

const N := 88                    ## cells to each side
const FLOOR := 0.5
const STEEP := 1.7               ## so steep a wall of dust stands, metres up for each metre out
const LAYERS := 9               ## of fluff, one above the other
const SETTLES := 90.0            ## seconds until half of a trench is gone
const AWAY := 4.0                ## and only when the cat is so far from the edge

static var _flat: ArrayMesh
static var _fluff: MultiMesh

var wide := 1.0                  ## radius
var high := 0.4
var full := PackedFloat32Array() ## above the floor, metres
var now := PackedFloat32Array()
var touched := false
var _cell := 0.03
var _tex: ImageTexture
var _dirty := false
var _row := 0
var _remaining := 0.0


func build(under: Node3D, d: Vector4) -> void:
	name = "Drift"
	wide = d.z
	high = d.w
	position = Vector3(d.x, FLOOR, d.y)
	_cell = wide * 2.0 / (N - 1)
	await under.call(&"aside", func() -> void:
		if _flat == null: _flat = _grid()
		if _fluff == null: _fluff = _layers()
		full = _heap(Vector2(d.x, d.y)))
	now = full.duplicate()
	mesh = _flat
	scale = Vector3(wide, 1.0, wide)
	custom_aabb = AABB(Vector3(-1.0, -0.1, -1.0), Vector3(2.0, 1.0, 2.0))
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tex = ImageTexture.create_from_image(_picture())
	Close.need_cracks()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/under/dust_drift.gdshader")
	m.set_shader_parameter("high", _tex)
	m.set_shader_parameter("untouched", ImageTexture.create_from_image(_picture()))
	m.set_shader_parameter("cell", _cell)
	m.set_shader_parameter("cells", float(N))
	var t := Close.texture(&"tex_felt")
	if not t.is_empty():
		m.set_shader_parameter("felt_col", t.albedo)
		m.set_shader_parameter("felt_relief", t.relief)
	material_override = m
	var f := MultiMeshInstance3D.new()          # from near it is fluff, from afar the heap itself is enough
	f.name = "Fluff"
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF          # or the engine reads the whole field back from the card
	f.multimesh = _fluff
	f.custom_aabb = custom_aabb
	f.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visibility_range_end = 11.0
	var fluff := ShaderMaterial.new()
	fluff.shader = load("res://shaders/under/dust_fluff.gdshader")
	for k: String in ["high", "untouched", "cell", "cells", "felt_col"]: fluff.set_shader_parameter(k, m.get_shader_parameter(k))
	fluff.set_shader_parameter("wide", wide)
	f.material_override = fluff
	add_child(f)


## The same grid again and again. The number of the layer is its height.
static func _layers() -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _flat
	mm.instance_count = LAYERS
	for i in LAYERS: mm.set_instance_transform(i, Transform3D.IDENTITY)
	return mm


static func _grid() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var tri := PackedInt32Array()
	for z in N:
		for x in N:
			v.append(Vector3(x * 2.0 / (N - 1) - 1.0, 0.0, z * 2.0 / (N - 1) - 1.0))
			uv.append(Vector2((x + 0.5) / N, (z + 0.5) / N))
			if x == 0 or z == 0: continue
			var c := Vector2(x - N * 0.5, z - N * 0.5).length() / (N * 0.5)
			if c > 1.03: continue                      # nothing lies in the corners
			var i := z * N + x
			tri.append_array([i - N - 1, i - N, i, i - N - 1, i, i - 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = tri
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Blown together, not poured: a long back on one side, and lumps. At the edge it dips below the dust of the floor.
func _heap(at: Vector2) -> PackedFloat32Array:
	var noise := FastNoiseLite.new()
	noise.seed = int(at.x * 7.0 + at.y * 13.0)
	noise.frequency = 1.0
	noise.fractal_octaves = 4
	var turn := Vector2.from_angle(at.x + at.y)
	var h := PackedFloat32Array()
	h.resize(N * N)
	for z in N:
		for x in N:
			var q := Vector2(x, z) * 2.0 / (N - 1) - Vector2.ONE
			var p := q * wide
			var r := (q - turn * 0.16 * (1.0 - q.length_squared())).length() * (1.0 + 0.16 * noise.get_noise_2dv(q * 1.3))
			var up := pow(maxf(1.0 - r * r, 0.0), 1.7) * (1.0 + 0.42 * noise.get_noise_2dv(p * 0.8 + Vector2(9, 0)) + 0.05 * noise.get_noise_2dv(p * 2.6))
			h[z * N + x] = maxf(Ground.depth(at + p, Ground.trodden(at + p)) - 0.03 + high * up, 0.0)
	return h


func _picture() -> Image: return Image.create_from_data(N, N, false, Image.FORMAT_RF, now.to_byte_array())


# --- questions ---

func has(p: Vector3) -> bool: return Vector2(p.x - position.x, p.z - position.z).length_squared() < wide * wide


func deep_at(p: Vector3) -> float:
	var x := (p.x - position.x + wide) / _cell
	var z := (p.z - position.z + wide) / _cell
	if x < 0.0 or z < 0.0 or x >= N - 1 or z >= N - 1: return 0.0
	var i := int(z) * N + int(x)
	var f := x - int(x)
	return lerpf(lerpf(now[i], now[i + 1], f), lerpf(now[i + N], now[i + N + 1], f), z - int(z))


# --- what happens to it ---

## r: metres, y: height in the world. Returns the litres that had to go.
func press(p: Vector3, r: float, y: float) -> float:
	var cx := (p.x - position.x + wide) / _cell
	var cz := (p.z - position.z + wide) / _cell
	var low := maxf(y - FLOOR, 0.004)
	var out := (r + (high * 1.4 - low) / STEEP) / _cell
	var gone := 0.0
	for z in range(maxi(ceili(cz - out), 0), mini(floori(cz + out), N - 1) + 1):
		for x in range(maxi(ceili(cx - out), 0), mini(floori(cx + out), N - 1) + 1):
			var d := sqrt((x - cx) * (x - cx) + (z - cz) * (z - cz)) * _cell
			var i := z * N + x
			var to := low + maxf(d - r, 0.0) * STEEP
			if now[i] <= to: continue
			gone += now[i] - to
			now[i] = to
	if gone <= 0.0: return 0.0
	_remaining = INF          # the new mark could be in a row already checked
	_dirty = true
	touched = true
	return gone * _cell * _cell * 1000.0


## A cat falls into it and is gone for a moment.
func dive(p: Vector3, r: float, fast: float) -> void:
	press(p, r * 0.75, p.y + 0.01)
	Cloud.puff(get_parent() as Node3D, p + Vector3.UP * 0.12, clampf(0.45 + fast * 0.05, 0.5, 0.95))
	Grains.toss(&"fluff", p + Vector3.UP * 0.25, Vector3.UP * 1.2, 22, 1.1, Color(0.62, 0.58, 0.53))
	Sfx.play(&"land_snow", p, 5.0, 0.7)
	Sfx.play(&"land_fabric", p, 2.0, 0.6)


## What lies in the way of a sneeze is thrown up and comes down thin and far away.
func blow(from: Vector3, way: Vector3, far: float) -> void:
	var flat := Vector3(way.x, 0.0, way.z)
	if Vector2(from.x - position.x, from.z - position.z).length() > far + wide: return
	var gone := 0.0
	var d := 0.25
	while d < far:
		var p := from + way * d
		var radius := minf(0.10 + 0.30 * d, far - d)
		if p.y + radius < FLOOR: break
		if p.y - radius <= FLOOR + high * 1.4:
			gone += press(p, radius, maxf(p.y - radius, FLOOR + 0.02 + 0.06 * d))
		d += maxf(0.35, radius * 0.6)          # far away the breath is wide, and smaller steps would dig the same furrow again and again (up to 57,000 cells in one tick)
	if gone > 8.0: Cloud.puff(get_parent() as Node3D, from + flat * 0.8 + Vector3.UP * 0.1, 0.9)


func tick(_dt: float, cat: Vector3) -> void:
	if touched and Vector2(cat.x - position.x, cat.z - position.z).length() > wide + AWAY: _settle_some()
	if not _dirty or Engine.get_physics_frames() % 2 == 1: return
	_dirty = false
	_tex.update(_picture())


## Two rows in every tick.
func _settle_some() -> void:
	var share := 0.693 / SETTLES * (N / 2.0 / 60.0)
	for i in range(_row * N, (_row + 2) * N):
		now[i] = lerpf(now[i], full[i], share)
		_remaining = maxf(_remaining, absf(full[i] - now[i]))
	_row += 2
	if _row < N: return
	_row = 0
	if _remaining < 0.001:
		now = full.duplicate()
		touched = false
	_remaining = 0.0
	_dirty = true


## Nobody looks: most of it has settled when the cat comes back.
func settle() -> void:
	if not touched: return
	for i in now.size(): now[i] = lerpf(now[i], full[i], 0.8)
	_dirty = true

extends RefCounted
## The one material of all knitted things, and what it remembers: paws, and the last fall. Shapes come from land.gd (hills) and wear.gd (jumper, socks, mitten, hat).
##   Buf: points of a mesh that is drawn on another core. grid() turns rows of points into cloth, the normals come out by themselves.

const Close := preload("res://src/under/close.gd")
const SHADERS: Array[String] = ["res://shaders/under/wool.gdshader", "res://shaders/under/wool_fluff.gdshader"]
const STITCH := Vector2(0.08, 0.064)          ## metres: one column, one row
const PRINTS := 12
const CLOSES := 7.0                            ## seconds until a dent is gone

var mat: ShaderMaterial
var fluff: ShaderMaterial                    ## the second pass: single fibres that stand off
var _dents := PackedVector4Array()
var _next := 0
var _thump := Vector4.ZERO
var _swing := 0.0
var _hit := 0.0
var _last := Vector3.INF
var _side := 1.0


class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	## rows: Array of PackedVector3Array, all of the same length. uvs: the same with Vector2. colors, marks: one for each row. wrap: the last point of a row is the first one again.
	## out: a point that lies on the inner side of the cloth, near the middle of the rows. Vector3.INF: up is outside.
	func grid(rows: Array, uvs: Array, colors: Array, marks: Array, wrap: bool, inner := Vector3.INF) -> void:
		var base := v.size()
		var w := (rows[0] as PackedVector3Array).size()
		var h := rows.size()
		var mid: PackedVector3Array = rows[h / 2]
		var turn := 1.0
		for j in h:
			var r: PackedVector3Array = rows[j]
			var a: PackedVector3Array = rows[maxi(j - 1, 0)]
			var b: PackedVector3Array = rows[mini(j + 1, h - 1)]
			for i in w:
				var l := r[i - 1] if i > 0 else (r[w - 2] if wrap else r[0])
				var m := r[i + 1] if i < w - 1 else (r[1] if wrap else r[w - 1])
				var du := m - l
				var dv := b[i] - a[i]
				var nn := du.cross(dv)
				nn = nn.normalized() if nn.length_squared() > 1e-14 else Vector3.ZERO
				v.append(r[i])
				n.append(nn)
				var tt := du.normalized() if du.length_squared() > 1e-12 else Vector3.RIGHT
				t.append_array([tt.x, tt.y, tt.z, 1.0])
				c.append(colors[j])
				uv.append((uvs[j] as PackedVector2Array)[i])
				uv2.append(marks[j])
		var probe := base + (h / 2) * w + w / 3
		turn = signf(n[probe].dot(mid[w / 3] - inner)) if inner != Vector3.INF else signf(n[probe].y)
		if turn == 0.0: turn = 1.0
		for i in range(base, v.size()):
			n[i] = n[i] * turn if n[i] != Vector3.ZERO else Vector3.UP
			t[i * 4 + 3] = -turn          # as in Kit: the binormal points against +v
		for j in h - 1:
			for i in w - 1:
				var p := base + j * w + i
				if turn > 0.0: idx.append_array([p, p + w, p + 1, p + 1, p + w, p + w + 1])
				else: idx.append_array([p, p + 1, p + w, p + 1, p + w + 1, p + w])

	func faces() -> PackedVector3Array:
		var f := PackedVector3Array()
		f.resize(idx.size())
		for i in idx.size(): f[i] = v[idx[i]]
		return f

	func mesh(m: Material) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = t
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = idx
		var r := ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		r.surface_set_material(0, m)
		return r


## Reads the shader beside the game (see vinyl/looks.gd) and gives it its pictures.
func prepare(who: Node, under: Node3D) -> void:
	Close.need_cracks()
	var read: Array[Shader] = []
	for f in SHADERS: ResourceLoader.load_threaded_request(f)
	for f in SHADERS:
		while ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await who.get_tree().process_frame
		read.append(ResourceLoader.load_threaded_get(f))
	await under.call(&"aside", func() -> void: for s in read: s.get_rid())
	mat = ShaderMaterial.new()
	mat.shader = read[0]
	Close.give_maps(mat)
	fluff = ShaderMaterial.new()
	fluff.shader = read[1]
	Close.give_maps(fluff)
	mat.next_pass = fluff
	var t := Close.texture(&"wool_knit")
	if not t.is_empty():
		mat.set_shader_parameter("knit_map", t.albedo)
		mat.set_shader_parameter("knit_relief", t.relief)
	_dents.resize(PRINTS)
	mat.set_shader_parameter("dents", _dents)


static func body(parent: Node3D, name: String, shape: ConcavePolygonShape3D, bounce: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = name
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = shape
	b.add_child(c)
	Kit.mark(b, &"fabric")
	b.set_meta(&"bounce", bounce)
	b.set_meta(&"dust", 0.35)
	b.add_to_group(&"climbable")
	parent.add_child(b)
	return b


# --- what it remembers ---

## Once in each picture. on_wool: the cat stands on it.
func tick(cat: Cat, on_wool: bool, dt: float) -> void:
	var busy := _thump.w != 0.0
	for i in PRINTS:
		if _dents[i].w > 0.0:
			_dents[i].w = maxf(_dents[i].w - dt / CLOSES, 0.0)
			busy = true
	if on_wool and cat.global_position.distance_squared_to(_last) > 0.012:
		_last = cat.global_position
		_side = -_side
		_print(cat.global_transform * Vector3(0.035 * _side, 0.0, -0.10))
		_print(cat.global_transform * Vector3(-0.035 * _side, 0.0, 0.11))
		busy = true
	if _swing > 0.0:
		_swing -= dt
		var u := 1.1 - _swing
		_thump.w = _hit * exp(-u * 3.6) * cos(u * 13.0) if _swing > 0.0 else 0.0
	if not busy: return
	mat.set_shader_parameter("dents", _dents)
	mat.set_shader_parameter("thump", _thump)
	fluff.set_shader_parameter("thump", _thump)


func _print(p: Vector3) -> void:
	_dents[_next] = Vector4(p.x, p.y, p.z, 1.0)
	_next = (_next + 1) % PRINTS


## A cat, a jar, anything has fallen onto the wool.
func fell(at: Vector3, speed: float) -> void:
	_hit = clampf(speed * 0.028, 0.03, 0.20)
	_swing = 1.1
	_thump = Vector4(at.x, at.y, at.z, _hit)


func smooth() -> void:
	_dents.fill(Vector4.ZERO)
	_thump = Vector4.ZERO
	_swing = 0.0
	mat.set_shader_parameter("dents", _dents)
	mat.set_shader_parameter("thump", _thump)
	fluff.set_shader_parameter("thump", _thump)

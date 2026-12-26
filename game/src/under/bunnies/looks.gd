extends RefCounted
## How dust bunnies are drawn: one mesh with everything in it (shells of fluff, two tufts, a tail, 460 single hairs, seven things that can get caught), one MultiMesh for the whole herd, and a plain ball that throws the shadow. Two draws.
##   var l := Looks.new(); await l.build(parent, under, 14)       l.show(i, place, custom, colour) and l.send() once in each picture
## The tangle in the fluff is a volume of 64 x 64 x 64 points in which 1000 hairs were drawn, by code, on another core.

const Close := preload("res://src/under/close.gd")
const PATH := "res://shaders/under/bunny.gdshader"
const N := 64
const HAIRS := 1000
const SHELLS := 13
const TUFT_SHELLS := 7
const FLOATS := 20                                  ## of one bunny in the MultiMesh: place 12, colour 4, custom 4

static var _mesh: ArrayMesh
static var _tangle: ImageTexture3D

var _buf := PackedFloat32Array()
var _all: MultiMesh
var _shadow: MultiMesh
var _mat: ShaderMaterial


func build(parent: Node3D, under: Node3D, count: int) -> void:
	Close.need_cracks()
	ResourceLoader.load_threaded_request(PATH)
	while ResourceLoader.load_threaded_get_status(PATH) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await parent.get_tree().process_frame
	var s := ResourceLoader.load_threaded_get(PATH) as Shader
	await under.call(&"aside", func() -> void:
		s.get_rid()                                  # only now the engine reads it
		if _tangle == null: _tangle = _volume()
		if _mesh == null: _mesh = _bunny())
	_mat = ShaderMaterial.new()
	_mat.shader = s
	_mat.set_shader_parameter("fluff", _tangle)
	_buf.resize(count * FLOATS)
	_all = _many(parent, "Bunnies", _mesh, count, _mat)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.7
	ball.radial_segments = 14
	ball.rings = 8
	_shadow = _many(parent, "BunnyShadows", ball, count, null)
	await under.call(&"breath")


func _many(parent: Node3D, called: String, m: Mesh, count: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = count
	var i := MultiMeshInstance3D.new()
	i.name = called
	i.multimesh = mm
	i.material_override = mat
	i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mat else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	i.custom_aabb = AABB(Vector3(14.5, -0.5, -30.0), Vector3(43.5, 29.5, 60.0))
	parent.add_child(i)
	return mm


## They are made of what this cat has lost.
func dye(coat: Dictionary) -> void:
	var c: Color = coat.fur_color
	_mat.set_shader_parameter("pale", c.lerp(coat.fur_pale, 0.45))
	_mat.set_shader_parameter("gloom", (coat.fur_dark as Color).lerp(Color(0.30, 0.27, 0.24), 0.4))


func show(i: int, at: Transform3D, custom: Color, colour: Color) -> void:
	var o := i * FLOATS
	var b := at.basis
	var p := at.origin
	_buf[o] = b.x.x; _buf[o + 1] = b.y.x; _buf[o + 2] = b.z.x; _buf[o + 3] = p.x
	_buf[o + 4] = b.x.y; _buf[o + 5] = b.y.y; _buf[o + 6] = b.z.y; _buf[o + 7] = p.y
	_buf[o + 8] = b.x.z; _buf[o + 9] = b.y.z; _buf[o + 10] = b.z.z; _buf[o + 11] = p.z
	_buf[o + 12] = colour.r; _buf[o + 13] = colour.g; _buf[o + 14] = colour.b; _buf[o + 15] = colour.a
	_buf[o + 16] = custom.r; _buf[o + 17] = custom.g; _buf[o + 18] = custom.b; _buf[o + 19] = custom.a


func send() -> void:
	_all.buffer = _buf
	var low := _buf.duplicate()                      # the ball sits with its middle on the floor of the bunny, and one that is only dust throws no shadow
	for o in range(0, low.size(), FLOATS):
		var w := clampf(low[o + 19] * 2.0 - 1.0, 0.0, 1.0) * 0.98
		for r in 3:
			low[o + r * 4 + 3] += low[o + r * 4 + 1] * 0.80
			for c in 3: low[o + r * 4 + c] *= w
	_shadow.buffer = low


# --- the tangle ---

## r: how near a hair is, g: the number of that hair. Every hair wanders and comes in again on the other side, so the tile has no edge.
static func _volume() -> ImageTexture3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var near := PackedByteArray()
	var tone := PackedByteArray()
	near.resize(N * N * N)
	tone.resize(N * N * N)
	tone.fill(110)
	for k in HAIRS:
		var p := Vector3(rng.randf(), rng.randf(), rng.randf()) * N
		var d := _any(rng)
		var bend := _any(rng) * 0.09
		var shade := rng.randi_range(20, 235)
		for s in rng.randi_range(40, 85):
			var c := p.floor()
			var f := p - c
			for q in 8:
				var x := q & 1
				var y := (q >> 1) & 1
				var z := q >> 2
				var w := (f.x if x else 1.0 - f.x) * (f.y if y else 1.0 - f.y) * (f.z if z else 1.0 - f.z)
				var i := posmod(int(c.x) + x, N) + N * (posmod(int(c.y) + y, N) + N * posmod(int(c.z) + z, N))
				var v := int(255.0 * sqrt(w))
				if v > near[i]:
					near[i] = v
					tone[i] = shade
			d = (d + bend).normalized()
			if s % 16 == 0: bend = _any(rng) * 0.11
			p += d * 0.9
	var data: Array[Image] = []
	var n := N
	while true:
		for z in n:
			var b := PackedByteArray()
			b.resize(n * n * 2)
			var o := z * n * n
			for i in n * n:
				b[i * 2] = near[o + i]
				b[i * 2 + 1] = tone[o + i]
			data.append(Image.create_from_data(n, n, false, Image.FORMAT_RG8, b))
		if n == 1: break
		var h := n / 2
		near = _half(near, n)
		tone = _half(tone, n)
		n = h
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RG8, N, N, N, true, data)
	return t


static func _any(rng: RandomNumberGenerator) -> Vector3:
	return Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()


static func _half(a: PackedByteArray, n: int) -> PackedByteArray:
	var h := n / 2
	var r := PackedByteArray()
	r.resize(h * h * h)
	for z in h: for y in h: for x in h:
		var i := 2 * x + n * (2 * y + n * 2 * z)
		r[x + h * (y + h * z)] = (a[i] + a[i + 1] + a[i + n] + a[i + n + 1] + a[i + n * n] + a[i + n * n + 1] + a[i + n * n + n] + a[i + n * n + n + 1]) / 8
	return r


# --- the mesh ---

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var some := PackedFloat32Array()
	var idx := PackedInt32Array()

	func point(p: Vector3, out: Vector3, along: Vector3, a: Vector2, kind: Vector2, r: Color) -> void:
		v.append(p)
		n.append(out)
		t.append_array([along.x, along.y, along.z, 1.0])
		uv.append(a)
		uv2.append(kind)
		some.append_array([r.r, r.g, r.b, r.a])


static func _bunny() -> ArrayMesh:
	var b := Buf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_shells(b, 0, SHELLS, 30, 17, func(d: Vector3) -> Array: return [_ball(d), _ball_out(d)])
	_shells(b, 1, 7, 12, 7, func(d: Vector3) -> Array: return [Vector3(0, -0.22, 0.86) + d * 0.20, d])
	for part in [2, 3]: _shells(b, part, TUFT_SHELLS, 12, 9, func(d: Vector3) -> Array: return _tuft(d))
	for i in 460: _hair(b, rng, 0)
	for i in 70: _hair(b, rng, 2)
	for i in 70: _hair(b, rng, 3)
	_caught(b, rng)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.v
	arr[Mesh.ARRAY_NORMAL] = b.n
	arr[Mesh.ARRAY_TANGENT] = b.t
	arr[Mesh.ARRAY_TEX_UV] = b.uv
	arr[Mesh.ARRAY_TEX_UV2] = b.uv2
	arr[Mesh.ARRAY_CUSTOM0] = b.some
	arr[Mesh.ARRAY_INDEX] = b.idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## A little like a pear that sits, with a snub place where a nose would be.
static func _ball(d: Vector3) -> Vector3:
	var p := d * Vector3(0.74, 0.70, 0.78)
	p.x *= 1.0 - 0.13 * d.y
	p.z -= 0.07 * maxf(-d.z, 0.0) * (1.0 - absf(d.y))
	return p


static func _ball_out(d: Vector3) -> Vector3: return (d / Vector3(0.74, 0.70, 0.78)).normalized()


## A long soft leaf, hollow to the front.
static func _tuft(d: Vector3) -> Array:
	var up := d.y * 0.5 + 0.5
	var wide := sin(PI * pow(up, 0.75)) * 0.5 + 0.5 * sqrt(maxf(1.0 - d.y * d.y, 0.0))
	var side := Vector3(d.x, 0.0, d.z)
	if side.length() > 0.001: side = side.normalized()
	var p := Vector3(side.x * 0.125 * wide, up * 0.90 - 0.08, side.z * 0.050 * wide)
	p.z += 0.10 * p.x * p.x / 0.013 * 0.12
	return [p, Vector3(side.x, 0.12 + 0.25 * d.y, side.z * 1.3).normalized() if side != Vector3.ZERO else Vector3.UP]


static func _shells(b: Buf, part: int, layers: int, around: int, rows: int, form: Callable) -> void:
	for l in layers:
		var h := l / float(layers - 1)
		var from := b.v.size()
		for j in rows + 1:
			var a := PI * j / rows
			for i in around + 1:
				var c := TAU * i / around
				var r: Array = form.call(Vector3(sin(a) * cos(c), cos(a), sin(a) * sin(c)))
				b.point(r[0], r[1], Vector3.RIGHT, Vector2(h, 0.0), Vector2(part, 0), Color(0.5, fposmod(i * 0.37 + j * 0.61, 1.0), 0.5, 0.5))
				if i > 0 and j > 0:
					var k := b.v.size() - 1
					b.idx.append_array([k - around - 2, k - around - 1, k, k - around - 2, k, k - 1])


## It stands off, bends and falls.
static func _hair(b: Buf, rng: RandomNumberGenerator, part: int) -> void:
	var d := _any(rng)
	if part == 0 and d.y < -0.5: d.y *= -1.0
	var r := [_ball(d), _ball_out(d)] if part == 0 else _tuft(Vector3(d.x, absf(d.y) * 1.3 - 0.3, d.z).normalized())
	var p: Vector3 = r[0]
	var out: Vector3 = r[1]
	var go := (out + _any(rng) * 0.75 + (Vector3.UP * 0.9 if part >= 2 else Vector3.ZERO)).normalized()
	var long := (0.42 + 0.45 * pow(rng.randf(), 2.2)) if part == 0 else rng.randf_range(0.20, 0.42)
	var curl := _any(rng) * rng.randf_range(0.15, 0.75)
	var some := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
	const STEPS := 6
	for s in STEPS + 1:
		var u := s / float(STEPS)
		for side: float in [-1.0, 1.0]: b.point(p, out, go, Vector2(u, side), Vector2(part, 1), some)
		if s > 0:
			var k := b.v.size() - 4
			b.idx.append_array([k, k + 1, k + 3, k, k + 3, k + 2])
		p += go * long / STEPS
		go = (go + curl * 0.38 + Vector3.DOWN * 0.13).normalized()


## Things that it rolled over: a red thread, a crumb, a scrap of paper, a gold star, a bit of blue wool. Two of the seven places are empty.
static func _caught(b: Buf, rng: RandomNumberGenerator) -> void:
	_thread(b, rng, 0, Vector3(0.52, 0.42, -0.45), 0.030, 1.5)
	_thread(b, rng, 4, Vector3(-0.60, 0.36, -0.42), 0.020, 1.1)
	var at := Vector3(-0.42, 0.62, -0.50)          # the crumb
	var from := b.v.size()
	var some := Color(1.5 / 7.9, 0, 0, 0)
	for j in 5: for i in 7:
		var a := PI * j / 4.0
		var c := TAU * i / 6.0
		var d := Vector3(sin(a) * cos(c), cos(a), sin(a) * sin(c))
		b.point(at + d * 0.095 * (1.0 + 0.25 * sin(i * 2.6 + j * 4.1)), d, Vector3.RIGHT, Vector2(1, 0), Vector2(0, 2), some)
		if i > 0 and j > 0:
			var k := b.v.size() - 1
			b.idx.append_array([k - 8, k - 7, k, k - 8, k, k - 1])
	from = b.v.size()                               # the scrap of paper
	some = Color(2.5 / 7.9, 0, 0, 0)
	var turn := Basis.from_euler(Vector3(0.7, 0.5, 0.3))
	for q: Vector3 in [Vector3(-0.13, 0, -0.08), Vector3(0.11, 0.03, -0.10), Vector3(0.14, 0, 0.07), Vector3(-0.09, 0.04, 0.10)]: b.point(Vector3(0.50, 0.60, -0.38) + turn * q, turn.y, Vector3.RIGHT, Vector2(1, 0), Vector2(0, 2), some)
	b.idx.append_array([from, from + 1, from + 2, from, from + 2, from + 3])
	from = b.v.size()                               # the star that fell from a card
	some = Color(3.5 / 7.9, 0, 0, 0)
	turn = Basis.from_euler(Vector3(-0.9, 0.35, 0.2))
	at = Vector3(-0.36, 0.52, -0.66)
	b.point(at, turn.y, Vector3.RIGHT, Vector2(1, 0), Vector2(0, 2), some)
	for i in 10: b.point(at + turn * (Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0)) * (0.13 if i % 2 == 0 else 0.055)), turn.y, Vector3.RIGHT, Vector2(1, 0), Vector2(0, 2), some)
	for i in 10: b.idx.append_array([from, from + 1 + i, from + 1 + (i + 1) % 10])


static func _thread(b: Buf, rng: RandomNumberGenerator, kind: int, at: Vector3, thick: float, long: float) -> void:
	var p := at
	var go := (at.normalized() + _any(rng) * 0.6).normalized()
	var some := Color((kind + 0.5) / 7.9, 0, 0, 0)
	const STEPS := 26
	for s in STEPS + 1:
		var x := go.cross(Vector3(0.3, 1, 0.2)).normalized()
		var y := x.cross(go)
		for i in 5:
			var d := x * cos(TAU * i / 4.0) + y * sin(TAU * i / 4.0)
			b.point(p + d * thick, d, go, Vector2(1, 0), Vector2(0, 2), some)
			if s > 0 and i > 0:
				var k := b.v.size() - 1
				b.idx.append_array([k - 6, k - 5, k, k - 6, k, k - 1])
		p += go * long / STEPS
		go = (go + x * 0.30 + (at * 1.35 - p) * 0.55).normalized()

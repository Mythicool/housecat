class_name LivingRug
extends Node3D
## The thick wool rug. Its shader looks for the single tufts of wool below one flat mesh (shaders/house/living_rug.gdshader). Paws sink in and leave prints that rise again within a minute.
## rug.stamp(place, 0.022, 0.8) presses it down: radius in metres, depth 0..1. The rug does it by itself for the paws of the cat, feet of people can use it too.

const SIZE := Vector2(2.7, 1.9)
const BASE := 0.008              ## woven ground
const TOP := 0.016               ## here paws find hold
const CELL := 0.0125             ## metres per pixel of the prints

var _tread: Image
var _tread_tex: ImageTexture
var _dirty := false
var _rest := 0.0


static func make(root: Node3D, at: Transform3D) -> LivingRug:
	var r := LivingRug.new()
	r.name = "Rug"
	r.transform = at
	root.add_child(r)
	r._build()
	return r


func _build() -> void:
	var px := Vector2i((SIZE / CELL).ceil())
	_tread = Image.create(px.x, px.y, false, Image.FORMAT_RGF)
	_tread.fill(Color(0, -1000, 0))
	_tread_tex = ImageTexture.create_from_image(_tread)
	var hidden := ShaderMaterial.new()
	hidden.shader = load("res://shaders/house/living_hidden.gdshader")
	var k := Kit.new()
	k.slab(Vector3(SIZE.x - 0.012, BASE, SIZE.y - 0.012), 0.012, Vector3(0, BASE * 0.5, 0), hidden, 0.003)
	# whipped edge, thicker than the ground
	var ring := []
	for p: Vector2 in Kit.round_rect(SIZE.x, SIZE.y, 0.02, 3): ring.append(Vector3(p.x, 0.0062, p.y))
	ring.append(ring[0])
	k.tube(ring, 0.0062, Kit.HERE, Mats.of("sisal", Color(1.0, 0.96, 0.90), 0.6), false, 0, 7)
	k.build(self, "Ground", Kit.HERE, false)
	_fringe()
	# upper side of the pile, and a rim that goes down to the ground
	var nx := 72
	var nz := 50
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var n := PackedVector3Array()
	var tri := PackedInt32Array()
	var w := nx + 3
	for j in nz + 3: for i in w:
		var p := Vector2(clampi(i - 1, 0, nx) / float(nx) - 0.5, clampi(j - 1, 0, nz) / float(nz) - 0.5) * (SIZE - Vector2(0.006, 0.006))
		var low := i == 0 or j == 0 or i == w - 1 or j == nz + 2
		v.append(Vector3(p.x, BASE, p.y))
		uv.append(p)
		uv2.append(Vector2(0.0 if low else 1.0, 0.0))
		n.append(Vector3.UP)
	for j in nz + 2: for i in w - 1:
		var a := j * w + i
		tri.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = tri
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/house/living_rug.gdshader")
	m.render_priority = -100
	var s := TexBaker.get_set(&"living_pile")
	m.set_shader_parameter("tex_col", s.albedo)
	m.set_shader_parameter("tex_relief", s.relief)
	m.set_shader_parameter("tile", s.tile)
	m.set_shader_parameter("gain", s.gain)
	m.set_shader_parameter("tread", _tread_tex)
	m.set_shader_parameter("size", SIZE)
	m.set_shader_parameter("ground", BASE)
	mesh.surface_set_material(0, m)
	var top := MeshInstance3D.new()
	top.name = "Pile"
	top.mesh = mesh
	top.custom_aabb = AABB(Vector3(-SIZE.x * 0.5, 0.0, -SIZE.y * 0.5), Vector3(SIZE.x, 0.05, SIZE.y))
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(top)
	Kit.solid(self, Vector3(SIZE.x, TOP, SIZE.y), Vector3(0, TOP * 0.5, 0), &"carpet", Color(0.86, 0.82, 0.74)).name = "RugSolid"


## Knotted fringe at the two short ends: three different knots, many times.
func _fringe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var cord := Mats.of("cotton", Color(0.93, 0.88, 0.79))
	var places := [[], [], []]
	for s: float in [-1.0, 1.0]:
		var z := -SIZE.y * 0.5 + 0.012
		while z < SIZE.y * 0.5 - 0.01:
			places[rng.randi() % 3].append(Kit.put(s * (SIZE.x * 0.5 + 0.004), 0.0, z, -90.0 * s + rng.randf_range(-9, 9)) * Transform3D(Basis.from_scale(Vector3(1, 1, rng.randf_range(0.85, 1.1))), Vector3.ZERO))
			z += rng.randf_range(0.013, 0.017)
	for i in 3:
		var k := Kit.new()
		k.sphere(Vector3(0.0034, 0.0031, 0.0046), Vector3(0, 0.0045, -0.007), cord, 8)
		for j in 3:
			var side := rng.randf_range(-0.010, 0.010) + (j - 1) * 0.004
			var far := rng.randf_range(0.050, 0.066)
			var y := rng.randf_range(0.0016, 0.0030)
			k.tube([Vector3(0, 0.0045, -0.007), Vector3(side * 0.4, y, -far * 0.55), Vector3(side, y * 0.8, -far)], [0.0017, 0.0015, 0.0010], Kit.HERE, cord, true, 0, 4)
		Kit.spread(self, "Fringe%d" % i, k.mesh(), places[i], false)


func _ready() -> void:
	if World.is_booted: _meet_cat()
	else: World.booted.connect(_meet_cat, CONNECT_ONE_SHOT)


func _meet_cat() -> void:
	if World.cat and World.cat.has_signal(&"stepped"): World.cat.connect(&"stepped", _cat_stepped)


## Order of the paws in one stride: hind left, front left, hind right, front right.
func _cat_stepped(beat: int, _strength: float) -> void:
	if World.cat.get("floor_body") == null or (World.cat.floor_body as Node).get_parent() != self: return
	var paw: Vector3 = [Vector3(-0.04, 0, 0.13), Vector3(-0.04, 0, -0.13), Vector3(0.04, 0, 0.13), Vector3(0.04, 0, -0.13)][beat % 4]
	stamp(World.cat.global_transform * paw, 0.024, 0.85)


func _process(dt: float) -> void:
	# a cat that sits or lies there presses with its whole body
	var cat := World.cat
	if cat and absf(cat.global_position.y - global_position.y) < 0.1 and cat.get("floor_body") != null and (cat.floor_body as Node).get_parent() == self and absf(float(cat.get("speed"))) < 0.05:
		_rest -= dt
		if _rest < 0.0:
			_rest = 0.8
			for paw: Vector3 in [Vector3(-0.04, 0, 0.13), Vector3(-0.04, 0, -0.13), Vector3(0.04, 0, 0.13), Vector3(0.04, 0, -0.13)]: stamp(cat.global_transform * paw, 0.026, 0.9)
			if cat.get("pose") in [&"lie", &"sleep", &"loaf"]: stamp(cat.global_position, 0.12, 0.85)
	if _dirty:
		_dirty = false
		_tread_tex.update(_tread)


func stamp(at: Vector3, radius: float, depth: float) -> void:
	var p := global_transform.affine_inverse() * at
	var c := (Vector2(p.x, p.z) + SIZE * 0.5) / CELL
	var r := radius / CELL
	var now: float = World._time
	for y in range(maxi(int(c.y - r - 1.5), 0), mini(int(c.y + r + 2.5), _tread.get_height())):
		for x in range(maxi(int(c.x - r - 1.5), 0), mini(int(c.x + r + 2.5), _tread.get_width())):
			var old := _tread.get_pixel(x, y)
			var left := old.r * exp(-maxf(now - old.g, 0.0) / 45.0)
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / r
			_tread.set_pixel(x, y, Color(maxf(left, depth * (1.0 - smoothstep(0.55, 1.15, d))), now, 0))
	_dirty = true

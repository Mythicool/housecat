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
var _toys := 0.0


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
	_binding(k)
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
	var corner := SIZE * 0.5 - Vector2.ONE * 0.020
	for j in nz + 3: for i in w:
		var low := i == 0 or j == 0 or i == w - 1 or j == nz + 2
		# Lean the rim over the binding. The lower ring goes inside the cord.
		var span := SIZE - Vector2.ONE * (0.002 if low else 0.016)
		var p := Vector2(clampi(i - 1, 0, nx) / float(nx) - 0.5, clampi(j - 1, 0, nz) / float(nz) - 0.5) * span
		var core := p.clamp(-corner, corner)
		p = core + (p - core).limit_length(0.019 if low else 0.012)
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


## Whip the selvedge with a continuous wrapping of yarn. Map the twisted
## strands over the roll and skew each stitch along the edge as it turns.
func _binding(k: Kit) -> void:
	var yarn := Mats.of("sisal", Color(1.0, 0.96, 0.90), 0.6)
	var path := Kit.round_rect(SIZE.x, SIZE.y, 0.020, 7)
	path.reverse()
	path.append(path[0])
	var core := SIZE * 0.5 - Vector2.ONE * 0.020
	var profile := PackedVector2Array([Vector2(-0.009, 0.0001), Vector2(0.001, 0.0001),
		Vector2(0.004, 0.0012), Vector2(0.0058, 0.0037), Vector2(0.0061, 0.0078),
		Vector2(0.0053, 0.0108), Vector2(0.0031, 0.0127), Vector2(0, 0.0134),
		Vector2(-0.005, 0.0135), Vector2(-0.010, 0.0105), Vector2(-0.012, 0.006)])
	var width := profile.size()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var run := 0.0
	for j in path.size():
		var p: Vector2 = path[j]
		if j > 0: run += p.distance_to(path[j - 1])
		var edge := p - p.clamp(-core, core)
		var out := Vector3(edge.x, 0, edge.y).normalized()
		var arc := 0.0
		for i in width:
			if i > 0: arc += profile[i].distance_to(profile[i - 1])
			var d := (profile[mini(i + 1, width - 1)] - profile[maxi(i - 1, 0)]).normalized()
			var along := out * d.x + Vector3.UP * d.y
			v.append(Vector3(p.x, 0, p.y) + out * profile[i].x + Vector3.UP * profile[i].y)
			n.append(out * d.y - Vector3.UP * d.x)
			t.append(Vector4(along.x, along.y, along.z, 1))
			uv.append(Vector2(arc, run + arc * 0.19))
			if i > 0 and j > 0:
				var a := (j - 1) * width + i - 1
				tri.append(Vector3(a, a + 1, a + width + 1))
				tri.append(Vector3(a, a + width + 1, a + width))
	k.raw(yarn, Kit.HERE, v, n, t, uv, tri)


## Paired warp ends are tied close to the roll, then open out into loose tails.
## Three instanced knots, all with their roots buried in the binding.
func _fringe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var cord := Mats.of("cotton", Color(0.93, 0.88, 0.79))
	var places := [[], [], []]
	for s: float in [-1.0, 1.0]:
		var z := -SIZE.y * 0.5 + 0.020
		while z < SIZE.y * 0.5 - 0.018:
			var yaw := -90.0 * s + rng.randf_range(-8, 8)
			var scale_z := rng.randf_range(0.85, 1.10)
			var pose := Kit.put(s * (SIZE.x * 0.5 + 0.004), 0.0, z, yaw)
			pose = pose * Transform3D(Basis.from_scale(Vector3(1, 1, scale_z)), Vector3.ZERO)
			places[rng.randi() % 3].append(pose)
			z += rng.randf_range(0.013, 0.017)
	for i in 3:
		var k := Kit.new()
		k.tint = Color("e6d9c6")
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(0.0043 * s, 0.008, 0.001), Vector3(0.0032 * s, 0.0068, -0.002),
				Vector3(0.0006 * s, 0.0044, -0.007)], 0.00165, Kit.HERE, cord, false, 0, 5)
		k.tint = Color.WHITE
		k.tube([Vector3(0, 0.0052, -0.004), Vector3(-0.0004, 0.0043, -0.006),
			Vector3(0.0005, 0.0039, -0.008), Vector3(0, 0.0032, -0.0105)],
			[0.002, 0.0038, 0.0036, 0.0023], Kit.HERE, cord, false, 0, 7)
		k.tint = Color("f4e8d4")
		k.tube([Vector3(-0.0028, 0.002, -0.006), Vector3(-0.0037, 0.005, -0.0068),
			Vector3(-0.002, 0.0072, -0.0076), Vector3(0.0016, 0.0071, -0.0085),
			Vector3(0.0035, 0.0046, -0.009), Vector3(0.002, 0.002, -0.0092)],
			0.0013, Kit.HERE, cord, false, 0, 5)
		var drift := rng.randf_range(-0.005, 0.005)
		for j in 4:
			var split := j - 1.5
			var side := split * 0.0038 + drift + rng.randf_range(-0.002, 0.002)
			var far := rng.randf_range(0.046, 0.066)
			var bend := rng.randf_range(-0.0022, 0.0022)
			var root_x := 0.0012 * split
			k.tint = [Color.WHITE, Color("e9e2d9"), Color("f7f4ec")][(j + i) % 3]
			k.tube([Vector3(root_x, 0.0036, -0.008),
				Vector3(lerpf(root_x, side, 0.16) + bend * 0.46, 0.002, -0.016),
				Vector3(lerpf(root_x, side, 0.52) + bend, 0.0014, -far * 0.60),
				Vector3(lerpf(root_x, side, 0.84) + bend * 0.5, 0.0012, -far * 0.87),
				Vector3(side, 0.001, -far), Vector3(side - bend * 0.09, 0.0009, -far - 0.0006)],
				[0.0015, 0.0015, 0.00135, 0.00115, 0.00090, 0], Kit.HERE, cord, false, 0, 5)
		k.lod_edge = 0.0012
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


## A plush mouse sits below the tips of the wool. Let the nap recover
## like a paw print when the cat carries the toy off. Use the toy's
## resting pose, so the same impression works after it has been moved.
func _press_toys() -> void:
	var local := global_transform.affine_inverse()
	for p in Props.all:
		if p.kind != &"toy_mouse" or not p.sleeping: continue
		var pose := p.global_transform
		var q := local * pose.origin
		if absf(q.x) > SIZE.x * 0.5 or absf(q.z) > SIZE.y * 0.5 or absf(q.y - TOP) > 0.01: continue
		stamp(pose * Vector3(0, 0, -0.019), 0.055, 0.88)
		stamp(pose * Vector3(0, 0, 0.021), 0.055, 0.88)
		stamp(pose * Vector3(0, 0, 0.067), 0.045, 0.90)


func _process(dt: float) -> void:
	if World.is_booted and World.props and is_visible_in_tree():
		_toys -= dt
		if _toys <= 0.0:
			_toys = 3.0
			_press_toys()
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

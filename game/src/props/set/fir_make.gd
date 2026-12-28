class_name FirMake
extends RefCounted
## Grows the fir tree: whorls of branches around a trunk, twigs along every branch, needles as real triangles. Everything comes from one seed, so it is the same tree every day.
## Space of the tree: the foot of the trunk is the origin, the trunk goes up.

const HIGH := 2.02               ## the tip, the star sits on it
const LOW := 0.31                ## the first branches. Below them a cat can walk, and drink from the stand
const WIDE := 0.57               ## radius of the lowest branches
const GREEN := Color(0.030, 0.066, 0.030)            ## linear light
const YOUNG := Color(0.066, 0.115, 0.042)            ## the growth of this year at the tips

var twigs: Array[Transform3D] = []
var tones: PackedColorArray = []
var tips: Array[Dictionary] = []           ## places for balls: {at, high, out: 0..1 along the branch, yaw}
var lights: PackedVector3Array = []
var wood := Kit.new()
var _n := RandomNumberGenerator.new()


## Radius of the tree at a height.
static func radius(y: float) -> float:
	return 0.035 + (WIDE - 0.035) * pow(clampf((HIGH - y) / (HIGH - LOW), 0.0, 1.0), 0.88)


func _init(wood_mat: Material) -> void:
	_n.seed = 1224
	wood.lod_edge = 0.0012
	_trunk(wood_mat)
	var y := LOW + 0.02
	var turn := 0.0
	while y < HIGH - 0.10:
		var up := (y - LOW) / (HIGH - LOW)
		var count := 7 if up < 0.55 else 6 if up < 0.8 else 5
		turn += 2.4
		for i in count: _branch(y + _n.randf_range(-0.02, 0.02), turn + TAU * i / count + _n.randf_range(-0.22, 0.22), _n.randf_range(0.90, 1.08), wood_mat)
		# short ones between the whorls close the gaps
		for i in count + 1: _branch(y + _n.randf_range(0.035, 0.115), turn + 0.5 + TAU * i / (count + 1) + _n.randf_range(-0.35, 0.35), _n.randf_range(0.50, 0.88), wood_mat, _n.randf_range(-0.12, 0.34))
		y += lerpf(0.148, 0.098, up)
	for i in 6: _twig(Vector3(0, HIGH - 0.12 + i * 0.018, 0), Vector3(cos(i * 2.4) * 0.55, 1.0, sin(i * 2.4) * 0.55).normalized(), 0.075, 1.0)
	_cable(wood_mat)


## Shallow, broken flutes low on the bole. Most rings are below the first
## whorl, where the bark and cut ends of the pruned branches are in reach.
func _trunk(mat: Material) -> void:
	wood.tint = Color(0.42, 0.33, 0.27, 0.5)     # half alpha marks the trunk for the bark shader
	var upper := [Vector4(0.006, 0.70, 0.004, 0.026), Vector4(0.001, 1.08, 0.002, 0.021),
		Vector4(-0.004, 1.40, 0.0, 0.016), Vector4(0.0, HIGH - 0.03, 0.0, 0.005)]
	var bark := func(u: float, v: float) -> Vector3:
		var ring := roundi(v * 21.0)
		if ring > 17:
			var row: Vector4 = upper[ring - 18]
			return Vector3(row.x + row.w * cos(TAU * u), row.y, row.z + row.w * sin(TAU * u))
		var t := ring / 17.0
		# Below 10 cm the bend shader compresses the bole towards the floor.
		# A zero-height first ring comes to rest on the 40 mm basin floor.
		var y := 0.0 if ring == 0 else 0.05 + 0.43 * t
		var a := TAU * u + 0.055 * sin(27.0 * y + 2.0 * TAU * u)
		var r := 0.031 - 0.0036 * t + 0.0016 * sin(8.0 * a + 16.0 * y)
		r += 0.0012 * sin(13.0 * a - 21.0 * y) + 0.0008 * sin(5.0 * a + 46.0 * y)
		return Vector3(r * cos(a) + 0.004 * t, y, r * sin(a) + 0.002 * t)
	wood.sheet(32, 21, bark, Kit.HERE, mat, Vector2(0.19, 0.53))
	wood.tint = Color(0.42, 0.33, 0.27)
	wood.lathe([[0.005, HIGH - 0.03], [0, HIGH - 0.03]], Kit.HERE, mat, 0, 32)
	for i in 4:
		var a := 2.36 * i - 1.94
		var out := Vector3(cos(a), 0, sin(a))
		var axis := (out + Vector3.UP * (0.25 + i * 0.14)).normalized()
		var side := out.cross(Vector3.UP)
		var knot := Transform3D(Basis(side, axis, side.cross(axis)),
			out * 0.022 + Vector3.UP * (0.159 + i * 0.030))
		wood.tint = Color(0.265, 0.202, 0.17)
		wood.lathe([[0.011, 0], [0.008, 0.008], [0.005, 0.013], [0.004, 0.0135]], knot, mat, 0, 9)
		wood.tint = Color(0.60, 0.42, 0.26)
		wood.lathe([[0.004, 0.0135], [0, 0.0135]], knot, mat, 0, 9)


func _branch(y: float, yaw: float, share: float, mat: Material, more := 0.0) -> void:
	var up := clampf((y - LOW) / (HIGH - LOW), 0.0, 1.0)
	var out := Vector3(cos(yaw), 0, sin(yaw))
	var long := radius(y) * share
	var rise := lerpf(0.10, 0.75, pow(up, 1.3)) + _n.randf_range(-0.09, 0.09) + more
	var sag := lerpf(0.24, 0.05, up)
	var place := func(s: float) -> Vector3: return Vector3(0, y - long * rise * 0.45, 0) + out * long * s + Vector3.UP * long * (rise * s - sag * s * s)
	# Follow the parabola directly, including a ring exactly at the hook.
	# The swollen collar and taper replace a smooth tube of uniform wire.
	var points := []
	var shoulder := 0.0035 + long * 0.010
	for s: float in [0.0, 0.06, 0.22, 0.43, 0.66, 0.86 if share > 0.88 else 0.92, 1.0]:
		points.append(place.call(s))
	var shade := 0.94 + 0.08 * cos(4.0 * yaw + y)
	wood.tint = Color(0.35 * shade, 0.255 * shade, 0.18 * shade)
	wood.tube(points, [shoulder * 1.38, shoulder, shoulder * 0.84, shoulder * 0.72,
		shoulder * 0.57, 0.00235, 0.0014], Kit.HERE, mat, false, 0, 5)
	var steps := maxi(ceili(long / 0.040), 2)
	for i in steps:
		var s := (i + 0.6) / steps
		if s < 0.16: continue                      # near the trunk it is bare
		var at: Vector3 = place.call(s)
		var along: Vector3 = ((place.call(minf(s + 0.05, 1.05)) as Vector3) - at).normalized()
		var side := along.cross(Vector3.UP).normalized()
		var size := lerpf(0.155, 0.075, s) * clampf(long / 0.40, 0.62, 1.05) * _n.randf_range(0.85, 1.15)
		for k: float in [-1.0, 1.0]:
			var d := (along * 0.75 + side * k * 0.80 + Vector3.UP * _n.randf_range(-0.34, 0.30)).normalized()
			_twig(at, d, size, s * share)
			if size > 0.115:                       # long twigs have twigs of their own
				_twig(at + d * size * 0.42, (d + along * 0.75 + Vector3.UP * _n.randf_range(-0.2, 0.1)).normalized(), size * 0.62, s * share)
				_twig(at + d * size * 0.30, (d - along * 0.35 + side * k * 0.3 + Vector3.UP * _n.randf_range(-0.25, 0.05)).normalized(), size * 0.52, s * share)
		_twig(at, (along * 0.8 + side * _n.randf_range(-0.4, 0.4) + Vector3.UP * (0.60 if i % 2 == 0 else -0.45)).normalized(), size * 0.66, s * share)
	var tip: Vector3 = place.call(0.94)
	var ahead := (tip - (place.call(0.8) as Vector3)).normalized()
	_twig(tip, ahead, 0.105, 1.0)
	_twig(place.call(0.80), (ahead + Vector3.UP * 0.12).normalized(), 0.10, 0.95)
	if share > 0.88: tips.append({"at": place.call(0.86), "high": y, "yaw": yaw})
	elif share > 0.55 and long > 0.10: tips.append({"at": place.call(0.92), "high": y, "yaw": yaw, "deep": true})


func _twig(at: Vector3, dir: Vector3, size: float, out: float) -> void:
	var x := Vector3.UP.cross(dir).normalized()
	var b := Basis(x, dir.cross(x), dir).rotated(dir, _n.randf_range(-0.35, 0.35))
	twigs.append(Transform3D(b.scaled_local(Vector3.ONE * size / 0.10), at))
	var c := GREEN.lerp(YOUNG, clampf(out * out * 0.55 + _n.randf_range(-0.15, 0.25), 0.0, 1.0))
	var flush := 0.5 + 0.5 * sin(32.0 * at.y + 21.0 * at.x - 19.0 * at.z)
	c = c.lerp(Color(0.029, 0.086, 0.069), flush * 0.34)
	c.a = smoothstep(0.05, 0.95, out)
	tones.append(c)


## One twig of 10 cm along +z: needles to both sides and above, as a fir has them.
static func twig(variant: int) -> ArrayMesh:
	var n := RandomNumberGenerator.new()
	n.seed = 77 + variant
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var ta := PackedFloat32Array()
	var uv := PackedVector2Array()
	var vertex := func(p: Vector3, side: Vector3, normal: Vector3, u: float, tip: float) -> void:
		v.append(p)
		uv.append(Vector2(u, tip))
		no.append(normal)
		ta.append_array([side.x, side.y, side.z, 1.0])
	# Two ranks of needles fan out from a curved shoot. The short needles
	# underneath close the gaps. Both shoots turn upwards at the bud.
	var hand := 1.0 if variant == 0 else -1.0
	var path := [Vector3.ZERO, Vector3(0.001 * hand, -0.001, 0.034),
		Vector3(-0.001 * hand, 0.000, 0.068), Vector3(-0.003 * hand, 0.006, 0.102)]
	for i in 100:
		var t := 0.038 + 0.956 * (i + n.randf()) / 100.0
		var fan := n.randf_range(-0.42, 0.84)
		var length := n.randf_range(0.0155, 0.024)
		if i % 10 == 4: continue              # same three draws per site, 90 needles plus 12 stem triangles
		var j := int(t * 3.0)
		var root := (path[j] as Vector3).lerp(path[j + 1], t * 3.0 - j)
		var end := smoothstep(0.66, 1.0, t)
		var x := (1.0 if i % 2 else -1.0) * hand
		var up := fan + 0.16 * end
		if i % 5 == 0: up = -0.42 - absf(fan)
		elif i % 3 == 0: up += 0.66
		var d := Vector3(x, up, 0.53 + 0.22 * fan + end * 1.55).normalized()
		var across := d.cross(Vector3.UP).normalized()
		var normal := across.cross(d)
		var half := 0.00142 * (1.0 - 0.18 * end + 0.12 * fan)
		vertex.call(root + across * half, across, normal, 1.0, 0.0)
		vertex.call(root - across * half, across, normal, -1.0, 0.0)
		vertex.call(root + d * length * (1.0 - 0.35 * end), across, normal, 0.0, 1.0)
	var stems := v.size()
	# Crossed tapering ribbons stay continuous when viewed edge-on.
	for across: Vector3 in [Vector3.LEFT, Vector3.UP]:
		for i in 3:
			var a: Vector3 = path[i]
			var b: Vector3 = path[i + 1]
			var normal := across.cross(b - a).normalized()
			var x := across * (0.00146 - i * 0.00032)
			var y := across * (0.00114 - i * 0.00032)
			for p: Vector3 in [a + x, a - x, b - y, a + x, b - y, b + y]:
				vertex.call(p, across, normal, 0.0, 0.08)
	# Keep every shoot and both stem ribbons. Sample both ranks along their whole
	# length, widening the surviving needles (including their pixel floor in the
	# shader) to keep the same cover. Only the two root vertices need a new copy.
	var full := PackedInt32Array(range(v.size()))
	var lods := {}
	for count in [3, 2]:
		var far := full.slice(stems)
		var width := 1.55 if count == 3 else 2.25
		for i in range(0, stems, 3):
			if ((i / 3) * 2) % 5 >= count: continue # interleave the survivors along the shoot
			var root := (v[i] + v[i + 1]) * 0.5
			var half := (v[i] - root) * width
			var across := half.normalized()
			far.append_array([v.size(), v.size() + 1, i + 2])
			vertex.call(root + half, across, no[i], width, 0.0)
			vertex.call(root - half, across, no[i], -width, 0.0)
		lods[0.0013 if count == 3 else 0.003] = far
	return _mesh(v, no, ta, uv, full, lods)


## Two crossed leaves follow the shoot into the shadow map.
static func shadow_twig() -> ArrayMesh:
	var v := PackedVector3Array()
	for w: Vector3 in [Vector3(0.011, 0.0, 0), Vector3(0, 0.009, 0)]: v.append_array([Vector3(0, 0, -0.005), w + Vector3(0, 0, 0.05), Vector3(0, 0, 0.115), Vector3(0, 0, -0.005), Vector3(0, 0, 0.115), Vector3(0, 0, 0.05) - w])
	return _mesh(v, PackedVector3Array(), PackedFloat32Array(), PackedVector2Array())


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, t: PackedFloat32Array, uv: PackedVector2Array, full := PackedInt32Array(), lods := {}) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	if not n.is_empty():
		a[Mesh.ARRAY_INDEX] = full
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = t
		a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	return m


## The cable of the lights goes around the tree and hangs a little between the branches.
func _cable(mat: Material) -> void:
	var line := []
	var turns := 8.5
	var steps := 150
	for i in steps:
		var s := i / float(steps - 1)
		var y := lerpf(0.42, HIGH - 0.10, 1.0 - pow(1.0 - s, 1.35))
		var a := s * turns * TAU
		var r := radius(y) * (0.70 + 0.07 * sin(i * 2.1))
		line.append(Vector3(cos(a) * r, y + 0.018 * sin(i * 1.3) - r * 0.02, sin(a) * r))
	wood.tint = Color(0.10, 0.17, 0.10)
	wood.tube(line, 0.0012, Kit.HERE, mat, true, 1, 4)
	var way := 0.0
	for i in range(1, steps):
		way += (line[i] as Vector3).distance_to(line[i - 1])
		if way > 0.155:
			way = 0.0
			lights.append(line[i])


## A set of the same mesh. low, high: the box that it can reach, wherever the tree falls.
static func many(parent: Node3D, name: String, mesh: Mesh, places: Array, colors := PackedColorArray(), mat: Material = null) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = not colors.is_empty()
	m.mesh = mesh
	m.instance_count = places.size()
	for i in places.size():
		m.set_instance_transform(i, places[i])
		if m.use_colors: m.set_instance_color(i, colors[i])
	var n := MultiMeshInstance3D.new()
	n.name = name
	n.multimesh = m
	if mat: n.material_override = mat
	parent.add_child(n)
	return n

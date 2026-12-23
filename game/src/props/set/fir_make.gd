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
	wood.tint = Color(0.30, 0.235, 0.19)
	wood.tube([Vector3(0, 0.05, 0), Vector3(0.006, 0.7, 0.004), Vector3(-0.004, 1.4, 0.0), Vector3(0, HIGH - 0.03, 0)], [0.031, 0.026, 0.016, 0.005], Kit.HERE, wood_mat, true, 1, 10)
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


func _branch(y: float, yaw: float, share: float, mat: Material, more := 0.0) -> void:
	var up := clampf((y - LOW) / (HIGH - LOW), 0.0, 1.0)
	var out := Vector3(cos(yaw), 0, sin(yaw))
	var long := radius(y) * share
	var rise := lerpf(0.10, 0.75, pow(up, 1.3)) + _n.randf_range(-0.09, 0.09) + more
	var sag := lerpf(0.24, 0.05, up)
	var place := func(s: float) -> Vector3: return Vector3(0, y - long * rise * 0.45, 0) + out * long * s + Vector3.UP * long * (rise * s - sag * s * s)
	var points := []
	for i in 5: points.append(place.call(i / 4.0))
	wood.tint = Color(0.30, 0.22, 0.15)
	wood.tube(points, [0.0035 + long * 0.010, 0.0016], Kit.HERE, mat, true, 0, 5)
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
	var needle := func(root: Vector3, d: Vector3, long: float, half: float) -> void:
		var across := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.BACK).normalized()
		var normal := across.cross(d).normalized()
		for c: Array in [[root - across * half, Vector2(-1, 0)], [root + across * half, Vector2(1, 0)], [root + d * long, Vector2(0, 1)]]:
			v.append(c[0])
			uv.append(c[1])
			no.append(normal)
			ta.append_array([across.x, across.y, across.z, 1.0])
	for i in 100:
		var z := 0.004 + 0.096 * (i + n.randf()) / 100.0
		var round_ := n.randf_range(-0.55, PI + 0.55) if i % 5 else n.randf_range(PI, TAU)
		var end := smoothstep(0.7, 1.0, z / 0.1)
		var d := Vector3(cos(round_), sin(round_) * 0.62, lerpf(0.55, 1.5, end)).normalized()
		needle.call(Vector3(0, 0, z), d, n.randf_range(0.015, 0.023) * (1.0 - 0.35 * end), 0.00135)
	for k in 2: needle.call(Vector3.ZERO, Vector3(0, 0, 1), 0.10, 0.0011)          # the stem
	return _mesh(v, no, ta, uv)


## Two leaves instead of 92 needles.
static func shadow_twig() -> ArrayMesh:
	var v := PackedVector3Array()
	for w: Vector3 in [Vector3(0.011, 0.0, 0), Vector3(0, 0.009, 0)]: v.append_array([Vector3(0, 0, -0.005), w + Vector3(0, 0, 0.05), Vector3(0, 0, 0.115), Vector3(0, 0, -0.005), Vector3(0, 0, 0.115), Vector3(0, 0, 0.05) - w])
	return _mesh(v, PackedVector3Array(), PackedFloat32Array(), PackedVector2Array())


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, t: PackedFloat32Array, uv: PackedVector2Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	if not n.is_empty():
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = t
		a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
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

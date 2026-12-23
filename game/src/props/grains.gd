class_name Grains
extends MultiMeshInstance3D
## Many small bits that fly once and then lie there: soil, sugar, flakes, splinters, drops. The graphics card moves them, the processor only throws them once.
##   Grains.burst(&"glass_dust", at, 34, 1.5)                    splinters in all directions
##   Grains.heap(&"soil", from, to_ground, 420, 0.13)            falls out of something and makes a heap
## Heaps are in the group "mess" and can be swept: clean(share).

## colour, second colour, size in metres (x, y, z), roughness, shine, seconds that they stay (0 = until swept)
const KINDS := {
	&"glass_dust": [Color(0.86, 0.92, 0.92), Color(1, 1, 1), Vector3(0.0022, 0.0009, 0.0016), 0.12, 0.6, 75.0], &"clay_dust": [Color(0.86, 0.80, 0.72), Color(0.74, 0.60, 0.48), Vector3(0.0022, 0.0014, 0.0018), 0.9, 0.2, 75.0],
	&"soil": [Color(0.22, 0.15, 0.10), Color(0.36, 0.25, 0.17), Vector3(0.0044, 0.0032, 0.0038), 0.95, 0.1, 0.0], &"cereal": [Color(0.86, 0.58, 0.20), Color(0.94, 0.74, 0.36), Vector3(0.0110, 0.0022, 0.0080), 0.7, 0.25, 0.0],
	&"sugar": [Color(0.97, 0.97, 0.96), Color(1, 1, 1), Vector3(0.0013, 0.0011, 0.0013), 0.35, 0.5, 0.0], &"flour": [Color(0.96, 0.94, 0.90), Color(0.99, 0.98, 0.95), Vector3(0.0016, 0.0009, 0.0016), 1.0, 0.0, 0.0],
	&"rice": [Color(0.95, 0.93, 0.85), Color(0.98, 0.97, 0.92), Vector3(0.0062, 0.0018, 0.0019), 0.5, 0.35, 0.0], &"oats": [Color(0.83, 0.72, 0.53), Color(0.90, 0.81, 0.64), Vector3(0.0064, 0.0014, 0.0046), 0.9, 0.1, 0.0],
	&"pasta": [Color(0.92, 0.74, 0.38), Color(0.95, 0.80, 0.48), Vector3(0.0240, 0.0060, 0.0060), 0.55, 0.3, 0.0], &"beans": [Color(0.42, 0.12, 0.09), Color(0.52, 0.18, 0.12), Vector3(0.0120, 0.0066, 0.0074), 0.35, 0.45, 0.0],
	&"lentils": [Color(0.78, 0.40, 0.18), Color(0.86, 0.50, 0.24), Vector3(0.0046, 0.0022, 0.0046), 0.6, 0.3, 0.0], &"corn": [Color(0.94, 0.70, 0.17), Color(0.97, 0.80, 0.30), Vector3(0.0074, 0.0052, 0.0066), 0.4, 0.4, 0.0],
	&"nuts": [Color(0.55, 0.34, 0.18), Color(0.70, 0.47, 0.27), Vector3(0.0160, 0.0130, 0.0190), 0.6, 0.3, 0.0], &"shells": [Color(0.93, 0.85, 0.76), Color(0.84, 0.70, 0.62), Vector3(0.0170, 0.0060, 0.0150), 0.4, 0.4, 0.0],
	&"buttons": [Color(0.66, 0.24, 0.20), Color(0.22, 0.35, 0.48), Vector3(0.0120, 0.0028, 0.0120), 0.35, 0.5, 0.0], &"drops": [Color(0.80, 0.86, 0.88), Color(0.92, 0.96, 0.97), Vector3(0.0040, 0.0040, 0.0040), 0.05, 0.5, 0.35],
	&"crumbs": [Color(0.78, 0.55, 0.30), Color(0.88, 0.68, 0.42), Vector3(0.0034, 0.0026, 0.0030), 0.9, 0.1, 0.0], &"litter": [Color(0.80, 0.77, 0.72), Color(0.66, 0.63, 0.60), Vector3(0.0030, 0.0024, 0.0028), 0.95, 0.1, 0.0],
	&"kibble": [Color(0.45, 0.26, 0.13), Color(0.55, 0.33, 0.17), Vector3(0.0095, 0.0060, 0.0095), 0.8, 0.2, 0.0], &"feathers": [Color(0.95, 0.94, 0.92), Color(0.85, 0.83, 0.80), Vector3(0.0180, 0.0010, 0.0060), 0.9, 0.1, 0.0],
}

static var _meshes := {}
var kind: StringName
var left := 1.0                  ## how much of it is still there
var mound: Mound


static func burst(of: StringName, at: Vector3, count: int, speed: float, tint := Color.WHITE) -> Grains:
	var g := _new(of, count, at)
	var ground := _Ground.new(at + Vector3.UP * 0.05, 0.22 * speed)
	for i in count:
		var a := randf() * TAU
		var up := randf_range(0.4, 2.0) * speed
		var out := randf_range(0.15, 1.15) * speed
		var v := Vector3(cos(a) * out, up, sin(a) * out)
		var y := ground.under(at)
		var flight := (v.y + sqrt(v.y * v.y + 19.6 * maxf(at.y - y, 0.0))) / 9.8
		var end := at + Vector3(v.x, 0, v.z) * flight
		var low := ground.under(end)
		if low < y - 0.02:                       # over the edge: it falls on
			flight = (v.y + sqrt(v.y * v.y + 19.6 * maxf(at.y - low, 0.0))) / 9.8
			end = at + Vector3(v.x, 0, v.z) * flight
		end.y = low + g._half_height()
		g._put(i, end, at - end, flight, 0.0, tint)
	return g


## Falls from a place down to the ground and piles up. wide: radius of the heap, seconds: how long it pours.
## body: the height of a closed heap below the grains, compared with its radius. 0 = only grains.
static func heap(of: StringName, from: Vector3, count: int, wide: float, seconds := 0.5, drift := Vector3.ZERO, body := 0.0) -> Grains:
	var g := _new(of, count, from)
	var ground := _Ground.new(from, wide * 2.2)
	var size: Vector3 = KINDS[of][2]
	var pile := count * size.x * size.y * size.z * 1.9 / (wide * wide)         # height of the middle
	var middle := from + Vector3(drift.x, 0, drift.z) * 0.12
	var m: Mound = null
	if body > 0.0 and ground.is_flat():                    # on the edge of a shelf everything runs down
		m = Mound.new(of, wide * 0.50, wide * 0.50 * body, seconds)
		g.add_child(m)
		m.global_position = Vector3(middle.x, ground.under(middle), middle.z)
		g.mound = m
	for i in count:
		var a := randf() * TAU
		var r := wide * absf(randfn(0.0, 0.42))
		var end := from + Vector3(cos(a) * r, 0, sin(a) * r) + Vector3(drift.x, 0, drift.z) * randf_range(0.05, 0.22)
		var low := ground.under(end)
		end.y = low + g._half_height() + (pile * maxf(1.0 - r / wide * 1.3, 0.0) * randf() if m == null else m.height(end - m.global_position))
		var start := from + Vector3(randf_range(-0.012, 0.012), randf_range(-0.01, 0.01), randf_range(-0.012, 0.012))
		var flight := sqrt(maxf(2.0 * (start.y - end.y), 0.0) / 9.8) + 0.05
		g._put(i, end, start - end, flight, randf() * seconds, Color.WHITE)
	g.add_to_group(&"mess")
	return g


static func _new(of: StringName, count: int, at: Vector3) -> Grains:
	var g := Grains.new()
	g.kind = of
	var k: Array = KINDS.get(of, KINDS[&"clay_dust"])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _mesh(k[2])
	mm.instance_count = count
	mm.custom_aabb = AABB(Vector3(-1.6, -1.6, -1.6), Vector3(3.2, 3.4, 3.2))
	g.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/props/grain.gdshader")
	m.set_shader_parameter("born", World._time)
	m.set_shader_parameter("life", k[5])
	m.set_shader_parameter("rough", k[3])
	m.set_shader_parameter("spec", k[4])
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_range_end = 9.0
	World.props.add_child(g)
	g.global_position = at
	if k[5] > 0.0: World.get_tree().create_timer(k[5] + 6.0).timeout.connect(g.queue_free)
	return g


static func _mesh(size: Vector3) -> Mesh:
	if not _meshes.has(size):
		var s := SphereMesh.new()                  # six corners are enough for something of 4 mm
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 5 if size.x < 0.007 else 8
		s.rings = 2 if size.x < 0.007 else 4
		var a := s.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size(): v[i] *= size
		a[Mesh.ARRAY_VERTEX] = v
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_meshes[size] = m
	return _meshes[size]


func _half_height() -> float:
	return (KINDS.get(kind, KINDS[&"clay_dust"])[2] as Vector3).y * 0.4


func _put(i: int, end: Vector3, away: Vector3, flight: float, wait: float, tint: Color) -> void:
	var k: Array = KINDS.get(kind, KINDS[&"clay_dust"])
	var lie := Basis.from_euler(Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))).scaled(Vector3.ONE * randf_range(0.65, 1.35))
	multimesh.set_instance_transform(i, Transform3D(lie, end - global_position))
	multimesh.set_instance_custom_data(i, Color(away.x, away.y, away.z, flight))
	var c: Color = (k[0] as Color).lerp(k[1], randf()) * tint
	c.a = wait * 0.1
	multimesh.set_instance_color(i, c)


## Sweeps a share of it away. Returns true when nothing is left.
func clean(share := 0.34) -> bool:
	left = maxf(left - share, 0.0)
	multimesh.visible_instance_count = int(multimesh.instance_count * left)
	if mound: mound.shrink(left)
	if left <= 0.0: queue_free()
	return left <= 0.0


## The height of the ground at a few places around a point, so that things also fall over the edge of a table.
class _Ground:
	var at := Vector3.ZERO
	var reach := 0.1
	var y := PackedFloat32Array()

	func _init(center: Vector3, wide: float) -> void:
		at = center
		reach = maxf(wide, 0.03)
		for z in 5:
			for x in 5:
				var p := center + Vector3((x - 2) * 0.5 * reach, 0, (z - 2) * 0.5 * reach)
				var h := World.ray(p + Vector3.UP * 0.02, p + Vector3.DOWN * 3.0)
				y.append(h.position.y if not h.is_empty() else 0.0)

	func is_flat() -> bool:
		for h in y:
			if absf(h - y[12]) > 0.008: return false
		return true

	func under(p: Vector3) -> float:
		var x := clampi(roundi((p.x - at.x) / reach * 2.0) + 2, 0, 4)
		var z := clampi(roundi((p.z - at.z) / reach * 2.0) + 2, 0, 4)
		return y[z * 5 + x]


## The closed body of a heap, so that no floor shows between the grains. It rises while it is poured.
class Mound extends MeshInstance3D:
	const RINGS := 9
	const SIDES := 30
	var _r := 0.1
	var _h := 0.02
	var _wave := PackedFloat32Array()
	var _mat := ShaderMaterial.new()

	func _init(of: StringName, r: float, h: float, seconds: float) -> void:
		_r = r
		_h = h
		var a := randf() * TAU
		for i in SIDES:
			var t := TAU * i / SIDES
			_wave.append(1.0 + 0.13 * sin(t * 2.0 + a) + 0.08 * sin(t * 3.0 + a * 2.7) + 0.05 * sin(t * 7.0 + a * 5.1))
		var k: Array = KINDS[of]
		_mat.shader = load("res://shaders/props/mound.gdshader")
		_mat.set_shader_parameter("dark", k[0])
		_mat.set_shader_parameter("light", k[1])
		_mat.set_shader_parameter("grain", maxf((k[2] as Vector3).x, 0.0022))
		_mat.set_shader_parameter("rough", k[3])
		_mat.set_shader_parameter("bump", {&"soil": 0.70, &"flour": 0.06, &"sugar": 0.16, &"rice": 0.34}.get(of, 0.5))
		_mat.set_shader_parameter("born", World._time)
		_mat.set_shader_parameter("pour", seconds)
		material_override = _mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visibility_range_end = 9.0
		mesh = _build()

	func _rim(angle: float) -> float:
		var f := fposmod(angle, TAU) / TAU * SIDES
		return _r * lerpf(_wave[int(f) % SIDES], _wave[(int(f) + 1) % SIDES], f - floorf(f))

	## The height of the heap at a place, seen from its middle.
	func height(p: Vector3) -> float:
		var q := Vector2(p.x, p.z).length() / _rim(atan2(p.z, p.x))
		return _h * pow(maxf(1.0 - q * q, 0.0), 1.35)

	func shrink(left: float) -> void:
		scale = Vector3(0.6 + 0.4 * left, maxf(left, 0.02), 0.6 + 0.4 * left)

	func _build() -> ArrayMesh:
		var v := PackedVector3Array([Vector3(0, _h, 0)])
		var tri := PackedInt32Array()
		for j in range(1, RINGS + 1):
			for i in SIDES:
				var a := TAU * i / SIDES
				var r := _rim(a) * j / float(RINGS)
				var p := Vector3(cos(a) * r, 0, sin(a) * r)
				p.y = height(p) * randf_range(0.93, 1.07) if j < RINGS else -0.0015
				v.append(p)
		for i in SIDES: tri.append_array([0, 1 + i, 1 + (i + 1) % SIDES])
		for j in RINGS - 1:
			for i in SIDES:
				var a := 1 + j * SIDES + i
				var b := 1 + j * SIDES + (i + 1) % SIDES
				tri.append_array([a, a + SIDES, b, b, a + SIDES, b + SIDES])
		var n := PackedVector3Array()
		n.resize(v.size())
		for i in range(0, tri.size(), 3):
			var c := (v[tri[i + 2]] - v[tri[i]]).cross(v[tri[i + 1]] - v[tri[i]])
			if c.y < 0.0:
				c = -c
				var s := tri[i + 1]
				tri[i + 1] = tri[i + 2]
				tri[i + 2] = s
			for j in 3: n[tri[i + j]] += c
		for i in n.size(): n[i] = n[i].normalized()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_INDEX] = tri
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

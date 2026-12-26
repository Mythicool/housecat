extends RefCounted
## How the records look, and what they stand on: a cast plate with dots around its edge, two thread reels, and two crossed cords that make one record drive the next.
## Every mesh is drawn on another core (shell_work.gd). What turns gets its own node, but no more than one for each record.

const Giant := preload("res://src/under/giant.gd")
const Close := preload("res://src/under/close.gd")
const Work := preload("res://src/under/shell_work.gd")

const PLATE := Vector2(4.2, 0.26)          ## radius and height of the cast plate below the large record
const HUBS := [1.30, 1.04, 0.8089]         ## what the cords run around. Their sizes make the gears
const CORD := 0.045
const LOW := 0.68                          ## height of the first cord, and of the second one
const HIGH := 1.55
const FLOOR := 0.42
const PATH := "res://shaders/under/%s.gdshader"
const SHADERS: Array[String] = ["vinyl", "vinyl_platter", "vinyl_thread", "coin_sea", "coin_sea_bed"]
const DYES := [Color(0.60, 0.13, 0.09), Color(0.05, 0.17, 0.19), Color(0.50, 0.30, 0.07)]
const LABELS := [[Color("c4391d"), Color("f3dfae"), Color("23282e")], [Color("d8a02c"), Color("fbf0cf"), Color("5a2115")], [Color("1f6a66"), Color("f2e3bd"), Color("2a2320")]]


static var _shaders := {}


# --- materials ---

## Reading a shader takes up to 20 ms, so another core does it.
static func read_shaders(who: Node, under: Node3D) -> void:
	Close.need_cracks()
	for file in SHADERS: ResourceLoader.load_threaded_request(PATH % file)
	for file in SHADERS:
		while ResourceLoader.load_threaded_get_status(PATH % file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await who.get_tree().process_frame
		_shaders[file] = ResourceLoader.load_threaded_get(PATH % file)
	await under.call(&"aside", func() -> void: for file in SHADERS: (_shaders[file] as Shader).get_rid())          # only now the engine really reads them


static func vinyl(i: int, radius: float) -> ShaderMaterial:
	var m := _own("vinyl")
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("number", i)
	for n: Array in [["paper", 0], ["ink", 1], ["second", 2]]: m.set_shader_parameter(n[0], LABELS[i][n[1]])
	return m


static func thread(dye: Color, wound := true) -> ShaderMaterial:
	var m := _own("vinyl_thread")
	m.set_shader_parameter("dye", dye)
	m.set_shader_parameter("wound", wound)
	if not wound: m.set_shader_parameter("thick", 0.075)
	return m


static func _own(file: String) -> ShaderMaterial:
	Close.need_cracks()
	var m := ShaderMaterial.new()
	m.shader = _shaders[file] if _shaders.has(file) else load(PATH % file)
	Close.give_maps(m)
	return m


# --- forms ---

## A round thing from a line of [radius, height], from the inside of the top over the rim to the bottom. UV: metres around, metres along the line. sharp: corners stay corners.
static func lathe(line: Array, sides: int, mat: Material, sharp := false) -> ArrayMesh:
	var rings: Array = []          # [point, normal, way along the line]
	var way := 0.0
	for j in line.size() - 1:
		var a := Vector2(line[j][0], line[j][1])
		var b := Vector2(line[j + 1][0], line[j + 1][1])
		var n := Vector2(b.y - a.y, a.x - b.x).normalized() * -1.0
		rings.append([a, n, way])
		way += a.distance_to(b)
		rings.append([b, n, way])
	if not sharp:
		for j in range(1, rings.size() - 1, 2):
			var n: Vector2 = ((rings[j][1] as Vector2) + (rings[j + 1][1] as Vector2)).normalized()
			if (rings[j][1] as Vector2).dot(rings[j + 1][1]) > 0.3:
				rings[j][1] = n
				rings[j + 1][1] = n
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var far := 0.0
	for q: Array in line: far = maxf(far, q[0])
	for r: Array in rings:
		for i in sides + 1:
			var c := cos(TAU * i / sides)
			var s := sin(TAU * i / sides)
			v.append(Vector3(c * r[0].x, r[0].y, s * r[0].x))
			nn.append(Vector3(c * r[1].x, r[1].y, s * r[1].x))
			t.append_array([-s, 0.0, c, 1.0])
			uv.append(Vector2(TAU * far * i / sides, r[2]))
	for j in range(0, rings.size(), 2):
		for i in sides:
			var a := j * (sides + 1) + i
			var b := a + sides + 1
			idx.append_array([a, b + 1, a + 1, a, b, b + 1])
	return _mesh(v, nn, t, uv, idx, mat)


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, t: PackedFloat32Array, uv: PackedVector2Array, idx: PackedInt32Array, mat: Material, onto: ArrayMesh = null) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TANGENT] = t
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := onto if onto else ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(m.get_surface_count() - 1, mat)
	return m


## The record: a raised label, the empty groove, a rim like a bead. All heights lie below the body of the record, except the bead.
static func disc(r: float, mat: Material) -> ArrayMesh:
	var line := [[0.0, 0.006], [r * 0.325, 0.006], [r * 0.330, 0.004], [r * 0.334, -0.004], [r * 0.342, -0.006]]
	for i in 9: line.append([r * lerpf(0.36, 0.978, i / 8.0), -0.004])
	line.append_array([[r * 0.984, 0.002], [r * 0.992, 0.008], [r * 0.998, 0.002], [r, -0.022], [r, -0.040], [r * 0.997, -0.062], [r * 0.985, -0.070], [0.0, -0.068]])
	return lathe(line, 144, mat)


## A closed line of points as a round cord. UV.x: metres along it, whole twists fit in.
static func cord(p: PackedVector3Array, thick: float, mat: Material) -> ArrayMesh:
	const SIDES := 8
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var way := 0.0
	var m := p.size()
	for i in m + 1:
		var here := p[i % m]
		var on := (p[(i + 1) % m] - p[(i - 1 + m) % m]).normalized()
		var side := on.cross(Vector3.UP).normalized()
		var top := side.cross(on)
		if i > 0: way += here.distance_to(p[i - 1])
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			var d := side * cos(a) + top * sin(a)
			v.append(here + d * thick)
			n.append(d)
			t.append_array([on.x, on.y, on.z, 1.0])
			uv.append(Vector2(way, a * thick))
	for i in m:
		for k in SIDES:
			var a := i * (SIDES + 1) + k
			var b := a + SIDES + 1
			idx.append_array([a, a + 1, b + 1, a, b + 1, b])
	return _mesh(v, n, t, uv, idx, mat)


## A cord around two wheels that crosses itself in the middle: so the second one turns the other way round.
static func crossed(a: Vector3, ra: float, b: Vector3, rb: float, y: float) -> PackedVector3Array:
	var u := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var d := u.length()
	u /= d
	var n := Vector3(-u.z, 0.0, u.x)
	var c := (ra + rb) / d
	var open := acos(c)
	var mid_a := Vector3(a.x, y, a.z)
	var mid_b := Vector3(b.x, y, b.z)
	var p := PackedVector3Array()
	var at := func(angle: float) -> Vector3: return u * cos(angle) + n * sin(angle)
	var one: Vector3 = mid_a + at.call(open) * ra
	var two: Vector3 = mid_b - at.call(open) * rb
	for i in 10: p.append(one.lerp(two, i / 10.0) + Vector3.UP * CORD * 1.1 * sin(PI * i / 10.0))
	for i in 24: p.append(mid_b + at.call(PI + open + (TAU - 2.0 * open) * i / 24.0) * rb)
	var three: Vector3 = mid_b - at.call(-open) * rb
	var four: Vector3 = mid_a + at.call(-open) * ra
	for i in 10: p.append(three.lerp(four, i / 10.0) - Vector3.UP * CORD * 1.1 * sin(PI * i / 10.0))
	for i in 24: p.append(mid_a + at.call(-open - (TAU - 2.0 * open) * i / 24.0) * ra)
	return p


# --- building ---

## The record and what turns with it. Returns the node that turns without the warp.
static func dress(p: Node3D, i: int, radius: float, zone: Node3D, under: Node3D) -> Node3D:
	var mat := vinyl(i, radius)
	var m: Array[ArrayMesh] = [null, null]
	var below: Material = _own("vinyl_platter") if i == 0 else thread(DYES[i])
	var wood: Material = Giant.old("birch", Color(0.80, 0.68, 0.52), 1.0, {"dust": 0.5, "worn": 0.6, "grime": 0.7}) if i > 0 else null
	var y: float = p.position.y
	await under.call(&"aside", func() -> void:
		m[0] = disc(radius, mat)
		m[1] = _plate(below) if i == 0 else _reel(HUBS[i], y - 0.12 - FLOOR, below))
	Work.show(p, "Looks", m[0])
	var foot := Node3D.new()
	foot.name = "Foot%d" % (i + 1)
	foot.position = Vector3(p.position.x, y - 0.085 if i == 0 else FLOOR, p.position.z)
	zone.add_child(foot)
	Work.show(foot, "Turns", m[1])
	if i == 0: (below as ShaderMaterial).set_shader_parameter("high", PLATE.y)
	else: Work.show(foot, "Ends", await Work.mesh(under, func(k: Kit) -> void: _ends(k, HUBS[i], y - 0.12 - FLOOR, wood)))
	return foot


static func _plate(mat: Material) -> ArrayMesh:
	var r := PLATE.x
	return lathe([[r - 0.6, 0.0], [r - 0.02, 0.0], [r, -0.02], [r, -PLATE.y], [r - 0.1, -PLATE.y - 0.02], [HUBS[0], -PLATE.y - 0.02], [HUBS[0], -0.72]], 128, mat, true)


## The thread on the reel, with the hollow that it always has in the middle.
static func _reel(r: float, high: float, mat: Material) -> ArrayMesh:
	var line := []
	for i in 13: line.append([r + 0.035 * sin(i * 2.3) * sin(PI * i / 12.0), high - lerpf(0.13, high - 0.12, i / 12.0)])
	return lathe(line, 56, mat)


static func _ends(k: Kit, r: float, high: float, wood: Material) -> void:
	var out := r * 1.42
	k.lathe([[0.0, 0.0], [out - 0.03, 0.0], [out, 0.03], [out, 0.08], [out - 0.10, 0.13], [r - 0.05, 0.16]], Kit.HERE, wood, 0.01, 56)
	k.lathe([[r - 0.05, high - 0.16], [out - 0.10, high - 0.13], [out, high - 0.08], [out, high - 0.03], [out - 0.03, high], [0.0, high]], Kit.HERE, wood, 0.01, 56)

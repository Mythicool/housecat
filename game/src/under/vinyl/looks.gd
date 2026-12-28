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
const BELOW := 0.12                         ## top of the rigid reel or casting, below the label
const BOTTOM := 0.068                       ## underside of the record at the spindle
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
static func lathe(line: Array, sides: int, mat: Material, sharp := false, uv_radius := 0.0) -> ArrayMesh:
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
	var far := uv_radius
	if far == 0.0:
		for q: Array in line: far = maxf(far, q[0])
	# The two sides of a smoothed join share position, tangent and UV.
	# Keep separate vertices at a crease and at the seam around the rim.
	var starts := PackedInt32Array()
	for j in rings.size():
		var r: Array = rings[j]
		if j > 0 and j % 2 == 0 and r[1] == rings[j - 1][1]:
			starts.append(starts[j - 1])
			continue
		starts.append(v.size())
		for i in sides + 1:
			var c := cos(TAU * i / sides)
			var s := sin(TAU * i / sides)
			v.append(Vector3(c * r[0].x, r[0].y, s * r[0].x))
			nn.append(Vector3(c * r[1].x, r[1].y, s * r[1].x))
			t.append_array([-s, 0.0, c, 1.0])
			uv.append(Vector2(TAU * far * i / sides, r[2]))
	for j in range(0, rings.size(), 2):
		for i in sides:
			var a := starts[j] + i
			var b := starts[j + 1] + i
			# At the spindle only one triangle has area.
			if rings[j][0].x != 0.0: idx.append_array([a, b + 1, a + 1])
			if rings[j + 1][0].x != 0.0: idx.append_array([a, b, b + 1])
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


## The record. A shallow domed spindle and the ring left by the press are part of
## the same surface as the label, low enough to walk over without a separate body.
static func disc(r: float, mat: Material) -> ArrayMesh:
	var line := [[0.0, 0.033], [r * 0.017, 0.031], [r * 0.022, 0.024], [r * 0.0235, 0.016],
		[r * 0.0235, 0.001], [r * 0.025, 0.001], [r * 0.027, 0.006],
		[r * 0.241, 0.006], [r * 0.245, 0.001], [r * 0.248, 0.001], [r * 0.252, 0.006],
		[r * 0.325, 0.006], [r * 0.330, 0.004], [r * 0.334, -0.004], [r * 0.342, -0.006]]
	for i in 9: line.append([r * lerpf(0.36, 0.978, i / 8.0), -0.004])
	line.append_array([[r * 0.984, 0.002], [r * 0.992, 0.008], [r * 0.998, 0.002], [r, -0.022], [r, -0.040], [r * 0.997, -0.062], [r * 0.985, -0.070], [0.0, -BOTTOM]])
	return lathe(line, 144, mat)


## The mat turns with the slightly tilted disc. Its underside stays
## inside the level hub even on the high side of a complete revolution.
static func _mat(i: int, radius: float, rubber: Material) -> ArrayMesh:
	var r: float = PLATE.x - 0.115 if i == 0 else HUBS[i] * 0.92
	var top := -BOTTOM - 0.002 * r / (radius * 0.985) + 0.0005
	var base := -0.163 if i == 0 else -0.107
	return lathe([[0, -BOTTOM + 0.0005], [r - 0.006, top], [r, top - 0.006],
		[r, top - 0.015], [r - 0.005, top - 0.019], [r, top - 0.023],
		[r, base], [0, base]], 128 if i == 0 else 72, rubber)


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
	var m: Array[ArrayMesh] = [null, null, null]
	var below: Material = _own("vinyl_platter") if i == 0 else thread(DYES[i])
	var wood: Material = Giant.old("birch", Color(0.56, 0.42, 0.30), 1.0, {"dust": 0.5, "worn": 0.6, "grime": 0.7}) if i > 0 else null
	var brass := Giant.old("brass", Color(0.70, 0.64, 0.56), 1.0, {"dust": 0.6, "worn": 0.35, "grime": 1.0}) if i > 0 else null
	var rubber := Giant.old("rubber", Color(0.16, 0.13, 0.11), 1.0, {"dust": 0.30, "worn": 0.25})
	var y: float = p.position.y
	var high := y - BELOW - FLOOR
	if i > 0:
		(below as ShaderMaterial).set_shader_parameter("spool_height", high)
		(below as ShaderMaterial).set_shader_parameter("around", TAU * HUBS[i])
	await under.call(&"aside", func() -> void:
		m[0] = disc(radius, mat)
		m[1] = _plate(below) if i == 0 else _reel(HUBS[i], high, below)
		m[2] = _mat(i, radius, rubber))
	Work.show(p, "Looks", m[0])
	Work.show(p, "Mat", m[2], false)
	var foot := Node3D.new()
	foot.name = "Foot%d" % (i + 1)
	foot.position = Vector3(p.position.x, y - BELOW if i == 0 else FLOOR, p.position.z)
	zone.add_child(foot)
	Work.show(foot, "Turns", m[1])
	if i == 0: (below as ShaderMaterial).set_shader_parameter("high", PLATE.y)
	else:
		var tail := thread(DYES[i].lightened(0.09), false)
		tail.set_shader_parameter("thick", TAU * 0.014 / 3.0)
		Work.show(foot, "Ends", await Work.mesh(under, func(k: Kit) -> void:
			_ends(k, HUBS[i], high, wood, brass)
			_tuck(k, HUBS[i], high, i, tail)))
	return foot


static func _plate(mat: Material) -> ArrayMesh:
	var r := PLATE.x
	return lathe([[r - 0.6, 0.0], [r - 0.02, 0.0], [r, -0.02], [r, -PLATE.y], [r - 0.1, -PLATE.y - 0.02], [HUBS[0], -PLATE.y - 0.02], [HUBS[0], -0.72]], 128, mat, true)


## The thread on the reel, with the hollow that it always has in the middle.
static func _reel(r: float, high: float, mat: Material) -> ArrayMesh:
	var line := []
	for i in 13: line.append([r + 0.035 * sin(i * 2.3) * sin(PI * i / 12.0), high - lerpf(0.13, high - 0.12, i / 12.0)])
	return lathe(line, 80, mat, false, r)


static func _ends(k: Kit, r: float, high: float, wood: Material, brass: Material) -> void:
	var out := r * 1.42
	k.lathe([[0.0, 0.0], [out - 0.03, 0.0], [out, 0.03], [out, 0.08], [out - 0.10, 0.13], [r - 0.05, 0.16]], Kit.HERE, wood, 0.01, 72)
	var end := Vector3.UP * high
	k.lathe([[r - 0.05, -0.16], [r + 0.04, -0.149], [r + 0.07, -0.131],
		[out - 0.13, -0.131], [out - 0.102, -0.145], [out - 0.069, -0.145],
		[out, -0.08], [out, -0.03], [out - 0.03, 0], [r + 0.025, 0],
		[r, 0.028], [0, 0.028]], end, wood, 0.006, 72)
	var timber: Kit.Buf = k._bufs[wood]
	for j in timber.v.size():
		var p := timber.v[j]
		var rad := Vector2(p.x, p.z).length()
		var light := smoothstep(r, r + 0.20, rad)
		if p.y > high - 0.05: light *= 0.65
		timber.c[j] = Color(0.38, 0.29, 0.24).lerp(Color.WHITE, light)
	# A turned brass lip and the little peened heads on the underside
	# catch the light as the reel takes up the drive cord.
	k.lathe([[out - 0.008, -0.074], [out + 0.003, -0.068], [out + 0.003, -0.048],
		[out - 0.008, -0.042]], end, brass, 0.002, 72)
	k.lathe([[r * 1.05, 0.0], [r * 1.035, 0.022], [r * 0.985, 0.031],
		[r * 0.885, 0.031], [r * 0.885, 0.0]], end, brass, 0.002, 72)
	for j in 12:
		var a := TAU * j / 12.0
		var at := end + Vector3(cos(a) * r * 1.17, -0.13, sin(a) * r * 1.17)
		k.sphere(Vector3(0.038, 0.014, 0.038), at, brass, 10)


## The last turn slips over the earlier winding. A little loop around
## one brass tack keeps the frayed end away from the moving drive belt.
static func _tuck(k: Kit, r: float, high: float, i: int, yarn: Material) -> void:
	var side := 1.0 if i == 1 else -1.0
	var wrap := []
	# The taut part is tangent to both circles, right up to the brass.
	var nail := 0.043
	var outer := r + 0.022
	var lift := acos((outer - nail) / (1.17 * r))
	for j in 81:
		var u := j / 80.0
		var a := side * lerpf(-TAU * 1.15, -lift, u)
		var radius := lerpf(r - 0.045, outer, smoothstep(0.0, 0.16, u))
		radius += 0.007 * sin(9.0 * u) * (1.0 - smoothstep(0.85, 1.0, u))
		var y := -0.45 + u * 0.25 + 0.018 * sin(a * 2.0) * (1.0 - smoothstep(0.8, 1.0, u))
		wrap.append(Vector3(cos(a) * radius, y, sin(a) * radius))
	var head := Vector3(1.17 * r, -0.148, 0)
	var start := head + Vector3(nail * cos(lift), -0.004, -side * nail * sin(lift))
	var from: Vector3 = wrap.back()
	for j in range(1, 6):
		var f := j / 6.0
		wrap.append(from.lerp(start, f) - Vector3.UP * 0.006 * sin(PI * f))
	for j in 15:
		var a := side * lerpf(-lift, 2.42, j / 14.0)
		wrap.append(head + Vector3(nail * cos(a), -0.004, nail * sin(a)))
	var tip: Vector3 = wrap.back()
	wrap.append(tip + Vector3(-0.022, -0.009, -0.024 * side))
	tip += Vector3(-0.045, -0.052, -0.043 * side)
	wrap.append(tip)
	k.tube(wrap, 0.014, Vector3.UP * high, yarn, false, 1, 9)
	for j in 5:
		var split := Vector3(-0.02 + 0.011 * j, -0.024, -0.026 * side)
		var loose := split + Vector3(-0.06, -0.04 - 0.009 * sin(j * 6.9), 0.03 * cos(4.1 * j))
		k.tube([tip, tip + split, tip + loose], [0.007, 0.004, 0.0008], Vector3.UP * high, yarn, true, 0, 4)

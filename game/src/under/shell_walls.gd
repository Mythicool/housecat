extends RefCounted
## The walls of the cellar: bricks three metres long with soft old mortar, a copper pipe with green joints along the north wall, a cable in woven cloth along the south wall.

const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Close := preload("res://src/under/close.gd")

const BRICK := Vector3(3.0, 0.92, 0.7)
const JOINT := 0.16
const HEAD := 1.42                             ## the short side of a brick. Every sixth row lies across the wall and shows it, that holds the wall together

const WALLS := [["WallWest", [18.0, 0, 0, 90], 56.0], ["WallEast", [54.0, 0, 0, -90], 56.0], ["WallNorth", [36.0, 0, -28.0, 0], 36.0], ["WallSouth", [36.0, 0, 28.0, 180], 36.0]]
const SOOT := {2: Vector4(-5.4, 11.4, 9.8, 12.2)}          ## wall -> two places where the pipe has smoked, in the frame of the wall
const BED := -0.17                             ## so deep lies the mortar behind the face of the bricks

static var _forms: Array[Kit.Buf] = []
static var _heads: Array[Kit.Buf] = []


static func build(shell: Node3D, under: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var felt := Giant.old("cotton", Color(0.60, 0.56, 0.50), 1.0, {"dust": 0.5, "worn": 0.0, "grime": 0.6})
	await under.call(&"breath")
	await under.call(&"aside", func() -> void: _make_forms(rng, felt))
	var holes: Array[Transform3D] = []
	# each wall in its own frame: x along the wall from its middle, z = 0 its face, +z into the hall
	for i in WALLS.size():
		var frame: Transform3D = Kit.put.callv(WALLS[i][1])
		var long: float = WALLS[i][2]
		var clay := _stone(frame, long, i, false)
		var mortar := _stone(frame, long, i, true)
		await under.call(&"breath")
		Work.show(shell, WALLS[i][0], await Work.mesh(under, func(k: Kit) -> void:
			k.frame = frame
			_bricks(k, rng, i, long, clay, mortar, holes)), false)
	Work.show(shell, "HoleWebs", await Work.mesh(under, func(k: Kit) -> void:
		for h in holes: _web(k, rng, h, felt)), false)
	_forms.clear()
	_heads.clear()
	var copper := Giant.old("copper", Color(0.62, 0.60, 0.58), 3.0, {"dust": 0.95, "worn": 0.5, "grime": 1.0})
	var green := Giant.old("copper", Color(0.40, 0.66, 0.60), 3.0, {"dust": 0.8, "worn": 0.5, "grime": 1.0})
	var iron := Giant.old("black_metal", Color(1.3, 1.0, 0.82), 4.0, {"dust": 0.6, "worn": 0.6, "grime": 1.0})
	await under.call(&"breath")
	var cloth := Giant.old("cotton", Color(0.44, 0.29, 0.17), 3.0, {"dust": 0.8, "worn": 0.0, "grime": 0.9})
	var white := Giant.old("glazed_ceramic", Color(0.96, 0.93, 0.86), 3.0, {"dust": 0.9, "worn": 0.5, "grime": 0.9})
	await under.call(&"breath")
	Work.show(shell, "Pipe", await Work.mesh(under, func(k: Kit) -> void: _pipe(k, copper, green, iron)), false)
	Work.show(shell, "Cable", await Work.mesh(under, func(k: Kit) -> void: _cable(k, cloth, white)), false)


static func _stone(frame: Transform3D, long: float, number: int, mortar: bool) -> Material:
	Close.need_cracks()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/under/stone.gdshader")
	m.set_shader_parameter("mid", frame.origin)
	m.set_shader_parameter("way", frame.basis.x)
	m.set_shader_parameter("face", frame.basis.z)
	m.set_shader_parameter("half_long", long * 0.5)
	m.set_shader_parameter("number", float(number))
	m.set_shader_parameter("mortar", mortar)
	m.set_shader_parameter("soot", SOOT.get(number, Vector4.ZERO))
	Close.give_maps(m)
	var t := Close.texture(&"stone_tex")
	if not t.is_empty():
		m.set_shader_parameter("stone_map", t.albedo)
		m.set_shader_parameter("stone_relief", t.relief)
	return m


## The house has stood on this wall for a hundred years, and its rows have sunk. x: metres from the middle of the wall.
static func sag(x: float, wall: int) -> float: return 0.045 * sin(x * 0.23 + wall * 1.7) + 0.020 * sin(x * 0.61 + wall * 4.1)


static func lies_across(row: int) -> bool: return row % 6 == 3


## The shader finds row and number of a brick from its place, so the grid here and there has to be the same (CELL, HEAD, sag and the sixth rows in stone.gdshader).
static func _bricks(k: Kit, rng: RandomNumberGenerator, wall: int, long: float, clay: Material, mortar: Material, holes: Array[Transform3D]) -> void:
	var end := long * 0.5 + 0.6          # past the corner, or light comes in from outside
	_flat(k, mortar, wall, -end, end, -0.2, 0.35)
	var y := 0.35
	var row := 0
	while y < 24.6:
		var across := lies_across(row)
		var size := HEAD if across else BRICK.x
		var x := -long * 0.5 - (BRICK.x + JOINT) * (0.25 if across else row % 2 * 0.5)
		var from := -end
		while x < long * 0.5:
			var low := sag(x, wall)
			var tilt := atan((sag(x + size, wall) - low) / size)
			var mid := Vector3(x + size * 0.5, y + BRICK.y * 0.5 + sag(x + size * 0.5, wall), 0.0)
			if not across and rng.randf() < 0.014 and y > 2.4 and y < 21.0 and x > -long * 0.5 + 1.0 and x < long * 0.5 - 4.0:
				_flat(k, mortar, wall, from, x, y, y + BRICK.y + JOINT)
				_flat(k, mortar, wall, x, x + size, y + BRICK.y, y + BRICK.y + JOINT)
				from = x + size
				_hole(k, mortar, wall, x, y)
				holes.append(k.frame * Transform3D(Basis.IDENTITY, mid + Vector3(0, 0, -0.1)))
			else:
				var pick := rng.randf()
				mid.z = rng.randf_range(-0.07, 0.05) if pick > 0.15 else (rng.randf_range(0.09, 0.17) if pick > 0.06 else -0.11)
				var forms := _heads if across else _forms
				var b := forms[rng.randi() % forms.size()]
				var turn := Basis.from_euler(Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.012, 0.012), PI * float(rng.randi() % 2) + tilt + rng.randf_range(-0.013, 0.013)))
				k.raw(clay, k.frame * Transform3D(turn, mid), b.v, b.n, _along(b.v.size(), k.frame.basis * turn.x), b.uv, b.tri)
			x += size + JOINT
		_flat(k, mortar, wall, from, end, y, y + BRICK.y + JOINT)
		y += BRICK.y + JOINT
		row += 1


## The bed of mortar. It sinks with the rows, so it is made of short pieces.
static func _flat(k: Kit, mat: Material, wall: int, x0: float, x1: float, y0: float, y1: float) -> void:
	var many := maxi(ceili((x1 - x0) / 2.0), 1)
	for i in many:
		var a := lerpf(x0, x1, i / float(many))
		var b := lerpf(x0, x1, (i + 1) / float(many))
		var low := Vector2(sag(a, wall), sag(b, wall))
		k.quad(Vector3(a, y1 + low.x + 0.004, BED), Vector3(b, y1 + low.y + 0.004, BED), Vector3(b, y0 + low.y, BED), Vector3(a, y0 + low.x, BED), mat)


## A brick is missing: one looks into the wall, and it gets black very soon.
static func _hole(k: Kit, mat: Material, wall: int, x: float, y: float) -> void:
	var x1 := x + BRICK.x
	var y1 := y + BRICK.y
	var l := sag(x, wall)          # how much its two ends have sunk
	var r := sag(x1, wall)
	var z := BED
	for step_: Array in [[-0.42, 0.50], [-0.75, 0.17], [-1.30, 0.045]]:
		var b: float = step_[0]
		k.tint = Color.WHITE * float(step_[1])
		k.quad(Vector3(x, y + l, b), Vector3(x1, y + r, b), Vector3(x1, y + r, z), Vector3(x, y + l, z), mat)
		k.quad(Vector3(x, y1 + l, z), Vector3(x1, y1 + r, z), Vector3(x1, y1 + r, b), Vector3(x, y1 + l, b), mat)
		k.quad(Vector3(x, y1 + l, z), Vector3(x, y1 + l, b), Vector3(x, y + l, b), Vector3(x, y + l, z), mat)
		k.quad(Vector3(x1, y1 + r, b), Vector3(x1, y1 + r, z), Vector3(x1, y + r, z), Vector3(x1, y + r, b), mat)
		z = b
	k.tint = Color.WHITE * 0.012
	k.quad(Vector3(x, y1 + l, z), Vector3(x1, y1 + r, z), Vector3(x1, y + r, z), Vector3(x, y + l, z), mat)
	k.tint = Color.WHITE


## Somebody with eight legs lives in the hole.
static func _web(k: Kit, rng: RandomNumberGenerator, at: Transform3D, felt: Material) -> void:
	k.frame = at
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var corner := Vector3(side * BRICK.x * 0.5, BRICK.y * 0.5, 0.0)
	var ends: Array[Vector3] = []
	for i in 6: ends.append(corner + Vector3(-side * lerpf(0.10, 2.1, i / 5.0), -lerpf(0.92, 0.06, i / 5.0), rng.randf_range(-0.12, 0.05)))
	for e in ends: k.rod(corner, e, 0.007, felt, 0)
	for ring in 5:
		for i in 5:
			if rng.randf() < 0.2: continue
			var f := (ring + 1.4) / 6.0
			var a := corner.lerp(ends[i], f)
			var b := corner.lerp(ends[i + 1], f)
			k.tube([a, a.lerp(b, 0.5).lerp(corner, 0.08) - Vector3(0, 0.02, 0), b], [0.004, 0.007, 0.004], Kit.HERE, felt, true, 0, 5)
	k.frame = Transform3D.IDENTITY


static func _along(count: int, way: Vector3) -> PackedVector4Array:
	var t := PackedVector4Array()
	t.resize(count)
	t.fill(Vector4(way.x, way.y, way.z, 1.0))
	return t


## Fourteen different bricks and eight short sides are enough for a thousand, each may stand on its head. None is quite as long as the next.
static func _make_forms(rng: RandomNumberGenerator, clay: Material) -> void:
	_forms.clear()
	_heads.clear()
	for i in 22:
		var k := Kit.new()
		k.shift = false
		_brick(k, rng, Vector3.ZERO, Vector2((BRICK.x if i < 14 else HEAD) - rng.randf_range(0.0, 0.07), BRICK.y - rng.randf_range(0.0, 0.05)), clay)
		(_forms if i < 14 else _heads).append(k._bufs[clay])


## The front of a brick: a field that bulges and has lost its corners. Its back is in the mortar, nobody needs it.
static func _brick(k: Kit, rng: RandomNumberGenerator, at: Vector3, size: Vector2, mat: Material) -> void:
	var seed_ := rng.randf() * 60.0
	var chip := Vector3(1.0 if rng.randf() < 0.5 else 0.0, 1.0 if rng.randf() < 0.5 else 0.0, rng.randf_range(0.0, 0.42) if rng.randf() < 0.35 else 0.0)
	var f := func(u: float, v: float) -> Vector3:
		var e := Vector2(minf(u, 1.0 - u) * size.x, minf(v, 1.0 - v) * size.y)          # metres to the edge
		var deep := 0.17 * pow(1.0 - minf(e.x / 0.12, 1.0), 2.0) + 0.17 * pow(1.0 - minf(e.y / 0.12, 1.0), 2.0) if minf(e.x, e.y) > 0.004 else 0.44          # the last row of points makes its sides, so that it may stand out of the wall
		var c := Vector2((u - chip.x) * size.x, (v - chip.y) * size.y).length()
		if chip.z > 0.0: deep += 0.22 * smoothstep(chip.z * 1.5, chip.z * 0.5, c + 0.05 * sin(u * 31.0 + seed_))
		var wave := 0.014 * sin(u * 7.0 + seed_) * sin(v * 5.0 + seed_ * 1.7) + 0.006 * sin(u * 23.0 + seed_ * 2.0) * sin(v * 17.0)
		var edge := 0.010 * sin(u * size.x * 6.0 + seed_) * (1.0 if e.y < 0.05 else 0.0)
		return at + Vector3((u - 0.5) * size.x, (0.5 - v) * size.y + edge, wave - deep)
	# the points stand close at the edges, where the shape is
	var su := func(t: float) -> float: return _to_edge(t, 0.11 / size.x)
	var sv := func(t: float) -> float: return _to_edge(t, 0.11 / size.y)
	var g := func(u: float, v: float) -> Vector3: return f.call(su.call(u), sv.call(v))
	k.sheet(12 if size.x > 2.0 else 9, 8, g, Kit.HERE, mat, size)


## 0..1 onto 0..1: the outer fifth of the steps lies within `rim` of the edge.
static func _to_edge(t: float, rim: float) -> float:
	if t < 0.2: return t / 0.2 * rim
	if t > 0.8: return 1.0 - (1.0 - t) / 0.2 * rim
	return lerpf(rim, 1.0 - rim, (t - 0.2) / 0.6)


static func _pipe(k: Kit, copper: Material, green: Material, iron: Material) -> void:
	var z := -27.1
	k.tube([Vector3(17.6, 13.2, z), Vector3(29.0, 13.0, z), Vector3(30.2, 12.7, z), Vector3(30.6, 11.6, z), Vector3(30.6, 7.0, z), Vector3(31.0, 5.9, z), Vector3(32.2, 5.6, z), Vector3(54.4, 5.4, z)], 0.36, Kit.HERE, copper, true, 0, 28)
	k.tube([Vector3(17.6, 14.3, z - 0.15), Vector3(44.0, 13.9, z - 0.15), Vector3(45.4, 13.6, z - 0.15), Vector3(45.8, 12.4, z - 0.15), Vector3(45.8, 5.6, z - 0.15)], 0.24, Kit.HERE, copper, true, 0, 22)
	for a: Array in [[Vector3(28.2, 13.02, z), Vector3.RIGHT, 0.36], [Vector3(30.6, 10.8, z), Vector3.UP, 0.36], [Vector3(30.6, 7.6, z), Vector3.UP, 0.36], [Vector3(33.0, 5.59, z), Vector3.RIGHT, 0.36], [Vector3(42.0, 5.51, z), Vector3.RIGHT, 0.36], [Vector3(22.0, 13.12, z), Vector3.RIGHT, 0.36], [Vector3(43.0, 13.93, z - 0.15), Vector3.RIGHT, 0.24], [Vector3(45.8, 11.6, z - 0.15), Vector3.UP, 0.24], [Vector3(45.8, 6.0, z - 0.15), Vector3.UP, 0.24]]:
		var at: Vector3 = a[0]
		var way: Vector3 = a[1]
		var r: float = a[2]
		k.tube([at - way * 0.42, at - way * 0.38, at + way * 0.38, at + way * 0.42], [r * 1.10, r * 1.20, r * 1.20, r * 1.10], Kit.HERE, copper, false, 0, 28)
		for s: float in [-1.0, 1.0]: k.tube([at + way * s * 0.40, at + way * s * 0.47, at + way * s * 0.55], [r * 1.16, r * 1.13, r * 1.005], Kit.HERE, green, true, 0, 24)
	for x: float in [20.0, 25.4, 36.5, 48.5]:          # hooks that hold it
		var y := 13.2 - (x - 17.6) * 0.0175 if x < 30.0 else 5.6 - (x - 32.0) * 0.009
		k.tube([Vector3(x, y + 0.9, -28.0), Vector3(x, y + 0.75, z + 0.1), Vector3(x, y + 0.2, z + 0.44), Vector3(x, y - 0.32, z + 0.28), Vector3(x, y - 0.44, z - 0.1)], 0.055, Kit.HERE, iron, true, 1, 10)


static func _cable(k: Kit, cloth: Material, white: Material) -> void:
	var z := 27.35
	var knobs := [Vector3(17.8, 15.6, z), Vector3(24.0, 15.2, z), Vector3(31.0, 15.6, z), Vector3(38.0, 15.0, z), Vector3(44.5, 11.0, z), Vector3(49.5, 10.6, z), Vector3(54.2, 10.9, z)]
	for strand in 2:
		var p := []
		for i in knobs.size() - 1:
			var a: Vector3 = knobs[i]
			var b: Vector3 = knobs[i + 1]
			for j in 12:
				var f := j / 12.0
				var turn := (i * 12 + j) * 0.72 + strand * PI
				p.append(a.lerp(b, f) + Vector3(0, -4.0 * f * (1.0 - f) * a.distance_to(b) * 0.12, 0) + Vector3(0, cos(turn), sin(turn)) * 0.105)
		k.tube(p, 0.10, Kit.HERE, cloth, true, 0, 12)
	for i in range(1, knobs.size() - 1):
		k.lathe([[0, 0], [0.34, 0], [0.36, 0.08], [0.20, 0.18], [0.20, 0.34], [0.38, 0.46], [0.36, 0.60], [0.12, 0.66], [0, 0.66]], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), (knobs[i] as Vector3) + Vector3(0, -0.34, 0.62)), white, 0.03, 32)

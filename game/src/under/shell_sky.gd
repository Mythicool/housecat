extends RefCounted
## The sky: the floor of the house from below. Boards 3.2 m wide along x, dark beams across, points of nails as long as a cat, cobwebs like ropes. The cracks stand in air.gd.

const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Air := preload("res://src/under/air.gd")

const UNDER := 24.0                            ## the under side of the boards
const WIDE := 3.2
const THICK := 0.30                            ## thin enough that the low sun still comes through a crack
const BEAMS: Array[float] = [21.0, 27.0, 33.0, 39.0, 45.0, 51.0]
const BEAM := Vector3(1.1, 2.6, 57.0)
const RIM := 0.13                              ## half of the soft rim of the sun on the floor, see _lid


static func build(shell: Node3D, under: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 16
	var oak := Giant.old("oak", Color(0.62, 0.55, 0.47), 7.0, {"dust": 0.0, "worn": 0.35, "grime": 1.0})
	await under.call(&"breath")
	var dark := Giant.old("oak", Color(0.42, 0.34, 0.27), 5.0, {"dust": 0.0, "worn": 0.6, "grime": 0.9})
	var iron := Giant.old("black_metal", Color(1.25, 0.95, 0.78), 6.0, {"dust": 0.2, "worn": 0.7, "grime": 0.9})
	await under.call(&"breath")
	var felt := Giant.old("cotton", Color(0.60, 0.56, 0.50), 1.0, {"dust": 0.5, "worn": 0.0, "grime": 0.6})
	var black := Mats.plain(Color(0.02, 0.016, 0.012), 1.0)
	await under.call(&"breath")
	Work.show(shell, "Boards", await Work.mesh(under, func(k: Kit) -> void:
		for row in range(-9, 9): _boards(k, rng, row * WIDE, oak)), false)
	Work.show(shell, "Beams", await Work.mesh(under, func(k: Kit) -> void: _beams(k, rng, dark, iron)), false)
	Work.show(shell, "Cobwebs", await Work.mesh(under, func(k: Kit) -> void: _webs(k, rng, felt)), false)
	Work.show(shell, "Lid", await Work.mesh(under, func(k: Kit) -> void: _lid(k, black))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Beams of a darker, older tree. They are split along the grain, and one is mended with iron straps.
static func _beams(k: Kit, rng: RandomNumberGenerator, dark: Material, iron: Material) -> void:
	k.grain = 2
	for x in BEAMS:
		k.tint = Color.WHITE * rng.randf_range(0.82, 1.08)
		var at := Vector3(x, UNDER - BEAM.y * 0.5, 0.0)
		k.box(BEAM, at, dark, 0.09)
		for i in 5:          # a fillet of wood that has split off, still hanging on
			var z := rng.randf_range(-26.0, 26.0)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			k.box(Vector3(0.05, rng.randf_range(0.10, 0.28), rng.randf_range(2.0, 5.5)), at + Vector3(side * (BEAM.x * 0.5 + 0.015), rng.randf_range(-1.1, 0.8), z), dark, 0.02)
	k.grain = -1
	k.tint = Color.WHITE
	for z: float in [-9.0, 14.0]:
		k.box(Vector3(BEAM.x + 0.14, 0.06, 0.7), Vector3(33.0, UNDER - BEAM.y - 0.03, z), iron, 0.015)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.06, 1.9, 0.7), Vector3(33.0 + s * (BEAM.x * 0.5 + 0.04), UNDER - BEAM.y + 0.9, z), iron, 0.015)
			for y: float in [0.35, 1.45]: k.sphere(Vector3(0.05, 0.13, 0.13), Vector3(33.0 + s * (BEAM.x * 0.5 + 0.08), UNDER - BEAM.y + y, z), iron)
	_nails(k, rng, iron)


## One row of boards from z to z + 3.2. A board is one outline, so its edge may be chewed, and a crack is a bay in it.
static func _boards(k: Kit, rng: RandomNumberGenerator, z: float, mat: Material) -> void:
	var x := 16.4 - rng.randf_range(0.0, 9.0)
	while x < 55.6:
		var end := x + rng.randf_range(11.0, 19.0)
		var a := maxf(x, 16.4)
		var b := minf(end, 55.6)
		if b - a > 0.5:
			var o := PackedVector2Array()
			var seed_ := rng.randf() * 100.0
			var n := int((b - a) / 0.45) + 1
			for i in n + 1:
				var px := lerpf(a, b, i / float(n))
				o.append(Vector2(px + 0.012, -(z + _bay(px, z) + 0.02 + 0.035 * _chewed(px + seed_))))
			for i in n + 1:
				var px := lerpf(b, a, i / float(n))
				o.append(Vector2(px - 0.012, -(z + WIDE - _bay(px, z + WIDE) - 0.02 - 0.035 * _chewed(px * 1.1 + seed_ + 40.0))))
			var shade := rng.randf_range(0.70, 1.12)
			k.tint = Color(shade, shade * rng.randf_range(0.94, 1.0), shade * rng.randf_range(0.86, 1.0))
			k.extrude(Array(o), THICK, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, UNDER + THICK * 0.5 + rng.randf_range(0.0, 0.035), 0)), mat, 0.03)
		x = end
	k.tint = Color.WHITE


static func _chewed(x: float) -> float: return maxf(sin(x * 1.7) * sin(x * 0.61 + 1.0) + 0.5 * sin(x * 5.3) * sin(x * 2.1), 0.0)


## Half the width of the crack that lies on this joint.
static func _bay(x: float, joint: float) -> float:
	for c in Air.LINES:
		if absf(c.z - joint) > 0.1: continue
		var in_ := minf(x - c.x, c.y - x)
		return c.w * 0.72 * smoothstep(-0.25, 0.9, in_) * (0.92 + 0.10 * sin(x * 2.3 + joint) + 0.07 * sin(x * 7.1))
	return 0.0


static func _nails(k: Kit, rng: RandomNumberGenerator, iron: Material) -> void:
	for row in range(-8, 9):
		for x in BEAMS:
			for side: float in [-1.0, 1.0]:
				if rng.randf() < 0.30: continue
				var at := Vector3(x + side * rng.randf_range(0.75, 1.0), UNDER + 0.05, row * WIDE + side * 0.35 + rng.randf_range(-0.2, 0.2))
				var long := rng.randf_range(0.35, 0.75)
				var bent := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * (3.0 if rng.randf() < 0.18 else 1.0)
				k.tube([at, at + Vector3(0, -long * 0.55, 0) + bent * 0.2, at + Vector3(0, -long, 0) + bent], [0.055, 0.045, 0.004], Kit.HERE, iron, true, 1, 6)
				# where the point has come through, the wood is torn up
				for i in 4:
					var a := rng.randf() * TAU
					k.rod(at + Vector3(cos(a) * 0.07, -0.02, sin(a) * 0.07), at + Vector3(cos(a) * 0.16, -0.05 - rng.randf() * 0.08, sin(a) * 0.16), [0.022, 0.003], iron, 0)


## Old cobwebs. Dust hangs on them, so they are as thick as ropes. They hang from beam to beam, in the corners, and single threads go straight down.
static func _webs(k: Kit, rng: RandomNumberGenerator, felt: Material) -> void:
	for i in BEAMS.size() - 1:
		for j in 5:
			var z := rng.randf_range(-26.0, 26.0)
			_thread(k, rng, Vector3(BEAMS[i] + 0.55, UNDER - rng.randf_range(0.5, 2.5), z), Vector3(BEAMS[i + 1] - 0.55, UNDER - rng.randf_range(0.5, 2.5), z + rng.randf_range(-3.0, 3.0)), rng.randf_range(0.5, 2.2), felt)
	for i in 16:          # single threads with a clot at the end
		var at := Vector3(BEAMS[rng.randi() % 6] + rng.randf_range(-0.5, 0.5), UNDER - BEAM.y, rng.randf_range(-26.0, 26.0))
		var long := rng.randf_range(0.8, 3.6)
		k.tube([at, at + Vector3(0.05, -long * 0.5, 0.04), at + Vector3(0, -long, 0)], [0.008, 0.012, 0.030], Kit.HERE, felt, true, 2, 5)
	for w: Array in [[Vector3(21.55, 21.5, -20.0), Vector3(0, 1, 0), Vector3(1, 0, 0.35)], [Vector3(38.45, 21.5, 11.0), Vector3(0, 1, 0), Vector3(-1, 0, 0.25)], [Vector3(45.55, 21.5, -8.0), Vector3(0, 1, 0), Vector3(1, 0, -0.2)], [Vector3(27.55, 21.5, 16.0), Vector3(0, 1, 0), Vector3(1, 0, 0.3)]]:
		_wheel(k, rng, w[0], w[1], (w[2] as Vector3).normalized(), felt)


static func _thread(k: Kit, rng: RandomNumberGenerator, a: Vector3, b: Vector3, sag: float, mat: Material) -> void:
	var p := []
	var r := []
	for i in 9:
		var f := i / 8.0
		p.append(a.lerp(b, f) - Vector3(0, sag * 4.0 * f * (1.0 - f), 0) + Vector3(0, 0, rng.randf_range(-0.04, 0.04)))
		r.append(rng.randf_range(0.008, 0.026))
	k.tube(p, r, Kit.HERE, mat, true, 0, 5)


## A quarter of a wheel in the corner of beam and board: spokes, and rings that sag between them.
static func _wheel(k: Kit, rng: RandomNumberGenerator, corner: Vector3, up: Vector3, out: Vector3, mat: Material) -> void:
	var ends: Array[Vector3] = []
	for i in 7:
		var a := i / 6.0 * PI * 0.5
		ends.append((up * sin(a) * 2.4 + out * cos(a) * 3.4) * rng.randf_range(0.86, 1.05))
		k.rod(corner, corner + ends[i], 0.011, mat, 0)
	for ring in 7:
		var f := (ring + 1.6) / 8.6
		for i in 6:
			if rng.randf() < 0.16: continue          # torn
			var a := corner + ends[i] * f
			var b := corner + ends[i + 1] * f
			k.tube([a, a.lerp(b, 0.5) * 1.0 + (corner - a.lerp(b, 0.5)) * 0.07 - Vector3(0, 0.05, 0), b], [0.006, 0.010, 0.006], Kit.HERE, mat, true, 0, 5)


## What the shadow picture of the sun knows of boards and beams. Nobody ever sees it. Its cracks are a paw wider than the real ones and its beams a paw thinner, because the soft rim of the light is worked out exactly (cave_sun in cave.gdshaderinc):
## the raster of the shadow filter then lies where it is dark already. Things from the house, whose material knows nothing of that, get this wider strip.
static func _lid(k: Kit, black: Material) -> void:
	var from := -48.0
	var lines := Air.LINES.duplicate()
	lines.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z < b.z)
	for l: Vector4 in lines:
		var a := l.z - l.w * 0.78 + 0.165 - RIM          # the boards are 30 cm thick, and the sun comes through them at a slant
		var b := l.z + l.w * 0.78 + RIM
		_plate(k, 10.0, 70.0, from, a, black)
		_plate(k, 10.0, l.x - 0.4, a, b, black)
		_plate(k, l.y + 0.4, 70.0, a, b, black)
		from = b
	_plate(k, 10.0, 70.0, from, 34.0, black)
	for x in BEAMS: k.box(Vector3(BEAM.x - 0.40, BEAM.y - 0.20, BEAM.z), Vector3(x, UNDER - (BEAM.y - 0.20) * 0.5, 0.0), black, 0.0)


static func _plate(k: Kit, x0: float, x1: float, z0: float, z1: float, mat: Material) -> void:
	k.box(Vector3(x1 - x0, 0.06, z1 - z0), Vector3((x0 + x1) * 0.5, UNDER + 0.03, (z0 + z1) * 0.5), mat, 0.0)

extends RefCounted
## Tawny grasses and the last coneflowers left for the finches. The two
## largest clumps meet the shrubs at (-4.8, 14.4) and (9.4, 14.2).

# x along the fence, inset from the pickets, size, standing seed heads.
const CLUMPS := [
	Vector4(-9.25, 0.48, 0.65, 0), Vector4(-8.93, 0.55, 1.00, 3),
	Vector4(-8.61, 0.72, 0.78, 2), Vector4(-8.46, 0.42, 0.88, 1),
	Vector4(-5.55, 0.63, 0.83, 2), Vector4(-5.26, 0.51, 1.09, 4),
	Vector4(-4.12, 0.87, 0.92, 3), Vector4(-3.84, 0.54, 1.19, 4),
	Vector4(-3.55, 0.71, 0.79, 1), Vector4(-2.94, 0.47, 0.56, 0),
	Vector4(0.40, 0.49, 0.65, 1), Vector4(0.77, 0.52, 0.93, 3),
	Vector4(0.99, 0.73, 0.67, 0), Vector4(4.85, 0.46, 0.77, 2),
	Vector4(5.11, 0.60, 0.62, 0), Vector4(8.66, 0.59, 0.97, 3),
	Vector4(8.94, 0.82, 1.15, 3), Vector4(9.98, 0.72, 0.89, 2),
	Vector4(10.32, 0.53, 1.06, 4), Vector4(10.68, 0.48, 0.64, 0),
]


static func make(root: Node3D, garden: Garden) -> void:
	var k := Kit.new()
	var dry := Garden.mat(&"", Color.WHITE, 0.12, 1.0, true)
	var border := Kit.Buf.new()
	k._bufs[dry] = border
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	for clump: Vector4 in CLUMPS:
		var z := Garden.FENCE.end.y - clump.y
		var p := Vector3(clump.x, garden.snow_level(clump.x, z) - 0.035, z)
		var phase := rng.randf() * TAU
		for i in roundi(22.0 * clump.z):
			var out := Vector3.RIGHT.rotated(Vector3.UP, phase + i * 2.40)
			_blade(border, rng, p, out, clump.z)
		for i in int(clump.w):
			var out := Vector3.RIGHT.rotated(Vector3.UP, phase + i * 2.40)
			_cone(k, dry, rng, p, out, clump.z)
	k.build(root, "WinterBorder")


static func _vertex(b: Kit.Buf, p: Vector3, normal: Vector3, tangent: Vector3, shade: Color) -> void:
	b.v.append(p)
	b.n.append(normal)
	b.t.append(Vector4(tangent.x, tangent.y, tangent.z, 1.0))
	b.uv.append(Vector2(p.x, p.z))
	b.c.append(shade)


static func _blade(b: Kit.Buf, rng: RandomNumberGenerator, p: Vector3, out: Vector3, size: float) -> void:
	# The long outer blades curl back down to the snow. Each flat blade
	# turns a little around its own length as it dries.
	var reach := rng.randf_range(0.035, 0.24)
	var rise := (0.38 - reach * 0.80) * rng.randf_range(0.68, 1.10)
	var fall := reach * rng.randf_range(0.45, 0.93)
	var straw := Color("9e6535").lerp(Color("dec089"), rng.randf())
	var frost := straw.lerp(Color("eef1ec"), rng.randf_range(0.06, 0.42))
	var twist := rng.randf_range(-1.6, 1.6)
	var width := rng.randf_range(0.003, 0.007)
	for j in 7:
		var t := j / 6.0
		var mid := p + size * (out * reach * (0.18 + 0.82 * t * t) + Vector3.UP * t * (rise * (2.0 - t) - fall * t))
		var slope := (out * reach * 1.64 * t + Vector3.UP * 2.0 * (rise * (1.0 - t) - fall * t)).normalized()
		var across := Vector3.UP.cross(out).rotated(slope, t * twist)
		var n := slope.cross(across)
		var w := across * width * (1.0 - 0.96 * t * t)
		var colour := straw.lerp(frost, t * t).darkened(0.34 * (1.0 - t))
		var i := b.v.size()
		_vertex(b, mid - w, n, across, colour)
		_vertex(b, mid + w, n, across, colour)
		if j > 0:
			b.tri.append(Vector3(i - 2, i - 1, i + 1))
			b.tri.append(Vector3(i - 2, i + 1, i))


static func _cone(k: Kit, dry: Material, rng: RandomNumberGenerator, p: Vector3, out: Vector3, size: float) -> void:
	var h := size * rng.randf_range(0.37, 0.55)
	var bend := out * rng.randf_range(0.07, 0.20) * size
	var drift := Vector3.RIGHT * rng.randf_range(0.006, 0.040)
	# The thin upper stem yields to the wind. Sample the tightest part
	# of the bend more often, keeping the same foot and flower positions.
	var stem: Array[Vector3] = []
	var bow := out.cross(Vector3.UP) * 0.012 * sin(43.0 * h)
	for t: float in [0.0, 0.30, 0.57, 0.76, 0.88, 0.955, 1.0]:
		stem.append(p + bend * (0.26 + 0.74 * t) + Vector3.UP * h * t + bow * sin(PI * t) + drift * pow(t, 6))
	k.tint = Color("68472e").lerp(Color("ac864d"), rng.randf())
	k.tube(stem, [0.004, 0.0034, 0.003, 0.0025, 0.0022, 0.0019, 0.0024], Kit.HERE, dry, false, 0, 4)
	# A dry leaf at a stem joint, then a skirt of much shorter sepals.
	var b: Kit.Buf = k._bufs[dry]
	_curl(b, rng, stem[2], Vector3.UP, out, 0.062 * size)
	var tip := stem[-1]
	var axis := (tip - stem[-2]).normalized()
	var basis := Basis(Quaternion(Vector3.UP, axis))
	var r := rng.randf_range(0.018, 0.026)
	var height := r * (1.68 + 0.32 * sin(tip.x * 15.0 + h * 23.0))
	_seeds(b, rng, tip, basis, r, height)
	var sepals := rng.randi_range(5, 8)
	for i in sepals:
		var dir := basis * out.rotated(Vector3.UP, TAU * i / sepals + rng.randf_range(-0.19, 0.19))
		_curl(b, rng, tip + dir * r * 0.31, axis, dir, r * rng.randf_range(0.42, 1.45))
	if rng.randf() < 0.63:
		_powder(b, tip + axis * height, basis, r, rng.randf_range(0.54, 0.81))


static func _curl(b: Kit.Buf, rng: RandomNumberGenerator, start: Vector3, axis: Vector3, dir: Vector3, length: float) -> void:
	var twist := rng.randf_range(-1.4, 1.4)
	var droop := rng.randf_range(0.55, 1.52)
	var straw := Color("70442e").lerp(Color("c09661"), rng.randf())
	var side := axis.cross(dir)
	for j in 4:
		var t := j / 3.0
		var reach := 1.8 - (0.72 + droop * 0.34) * t
		var mid := start + length * t * (dir * reach - axis * (0.20 + droop * t) + side * (0.24 * twist * t))
		var slope := (dir * (2.0 * reach - 1.8) - axis * (0.20 + 2.0 * droop * t) + side * (0.48 * twist * t)).normalized()
		var across := side.rotated(slope, twist * t)
		var n := slope.cross(across).normalized()
		var colour := straw.darkened(0.40 * (1.0 - t))
		var i := b.v.size()
		if j == 3:
			_vertex(b, mid, n, across, colour)
			b.tri.append(Vector3(i - 2, i - 1, i))
			break
		var w := across * length * (0.14 - 0.52 * (t - 0.33) * (t - 0.33))
		_vertex(b, mid - w, n, across, colour)
		_vertex(b, mid + w, n, across, colour)
		if j > 0:
			b.tri.append(Vector3(i - 2, i - 1, i + 1))
			b.tri.append(Vector3(i - 2, i + 1, i))


# A dark, rounded core, with two staggered rows of fine, broken bristles
# per band. Keep the same two random draws per cell for the next clump.
const SIDES := 12
const PROFILE := [Vector2(0.69, 0.03), Vector2(0.91, 0.35), Vector2(0.75, 0.68), Vector2(0.39, 0.92)]


static func _seeds(b: Kit.Buf, rng: RandomNumberGenerator, tip: Vector3, basis: Basis, r: float, height: float) -> void:
	var base := b.v.size()
	var shade := Color("815237").lerp(Color("af8049"), rng.randf())
	_vertex(b, tip - basis.y * r * 0.18, -basis.y, basis.x, shade.darkened(0.32))
	_vertex(b, tip + basis.y * height, basis.y, basis.x, shade.lightened(0.10))
	for row in PROFILE.size():
		var shape: Vector2 = PROFILE[row]
		for i in SIDES:
			var fleck := sin(8.3 * i + 2.7 * row + tip.x * 31.0)
			var angle := TAU * (i + 0.42 * row + 0.13 * fleck) / SIDES
			var dir := basis * Vector3.RIGHT.rotated(Vector3.UP, angle)
			var n := (dir + basis.y * (0.61 * row - 0.55)).normalized()
			var radius := r * shape.x * (1.0 + 0.08 * sin(angle * 2.0 + tip.z * 7.0) + 0.05 * fleck)
			var centre := tip + basis.y * height * (shape.y + 0.036 * fleck)
			_vertex(b, centre + dir * radius, n, basis.y.cross(dir), shade.darkened(0.08 + 0.12 * fleck))
	for row in PROFILE.size():
		for i in SIDES:
			var a := base + 2 + row * SIDES + i
			var z := base + 2 + row * SIDES + ((i + 1) % SIDES)
			if row == 0: b.tri.append(Vector3(base, a, z))
			if row == PROFILE.size() - 1:
				b.tri.append(Vector3(a, base + 1, z))
				continue
			b.tri.append(Vector3(a, a + SIDES, z))
			b.tri.append(Vector3(a + SIDES, z + SIDES, z))
			_bristle(b, a, z, a + SIDES, basis.y, r, rng.randf())
			_bristle(b, a + SIDES, z + SIDES, z, basis.y, r, rng.randf())


static func _bristle(b: Kit.Buf, a: int, z: int, other: int, axis: Vector3, r: float, growth: float) -> void:
	# Root each bristle on its own triangle, partway towards the next row.
	var n := (b.n[a] + b.n[z] + b.n[other]).normalized()
	var side := axis.cross(n).normalized()
	var lean := sin(growth * 19.0)
	var root := b.v[a].lerp(b.v[z], 0.50 + 0.15 * lean).lerp(b.v[other], 0.18 + 0.24 * growth)
	var width := side * r * (0.045 + 0.034 * growth)
	var point := root + (n * 0.63 + axis * 0.82 + side * lean * 0.22) * r * (0.07 + 0.25 * growth)
	var i := b.v.size()
	_vertex(b, root - width, n, side, b.c[a])
	_vertex(b, point, n, side, Color("a97a46").lerp(Color("e1bc82"), growth))
	_vertex(b, root + width, n, side, b.c[z])
	b.tri.append(Vector3(i, i + 1, i + 2))


# Powder settles farther down the upward-facing shoulder of a leaning head.
static func _powder(b: Kit.Buf, crown: Vector3, basis: Basis, r: float, cover: float) -> void:
	var base := b.v.size()
	var rise := basis.y.lerp(Vector3.UP, 0.6).normalized()
	_vertex(b, crown + rise * r * 0.32, rise, basis.x, Color("edf2f7"))
	for i in 9:
		var dir := basis * Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 9.0)
		var side := basis.y.cross(dir)
		var drift := clampf(0.11 * sin(i * 4.2 + crown.x * 12.0) + dir.y * 0.32, -0.15, 0.28)
		var lip := crown + r * (dir * (cover + drift) - basis.y * (0.16 + drift))
		# Tuck the open edge of the powder inside the core on every side.
		var inner := crown + r * (dir * 0.32 - basis.y * (0.36 + drift * 0.5))
		_vertex(b, inner, (dir - basis.y).normalized(), side, Color("afbfcf"))
		_vertex(b, lip, dir, side, Color("d7e1ec"))
		_vertex(b, crown.lerp(lip, 0.62) + rise * r * 0.31, (dir + rise * 1.6).normalized(), side, Color("e6edf3"))
		var j := base + 1 + i * 3
		var k := base + 1 + ((i + 1) % 9) * 3
		for row in 2:
			b.tri.append(Vector3(j + row, j + row + 1, k + row))
			b.tri.append(Vector3(j + row + 1, k + row + 1, k + row))
		b.tri.append(Vector3(j + 2, base, k + 2))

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
	var joint := p + bend * 0.65 + Vector3.UP * h * 0.57
	var neck := p + bend * 0.90 + Vector3.UP * h * 0.91
	var tip := p + bend + Vector3.UP * h + Vector3.RIGHT * rng.randf_range(0.006, 0.040)
	k.tint = Color("68472e").lerp(Color("ac864d"), rng.randf())
	k.tube([p + bend * 0.26, joint, neck, tip], [0.004, 0.003, 0.0023, 0.002], Kit.HERE, dry, false, 0, 5)
	# A dry leaf at a stem joint, then a skirt of much shorter sepals.
	_curl(k, dry, rng, joint, Vector3.UP, out, 0.062 * size)
	var axis := (tip - neck).normalized()
	var basis := Basis(Quaternion(Vector3.UP, axis))
	var r := rng.randf_range(0.018, 0.026)
	_seeds(k._bufs[dry], rng, tip, basis, r)
	var sepals := rng.randi_range(5, 8)
	for i in sepals:
		var dir := basis * out.rotated(Vector3.UP, TAU * i / sepals + rng.randf_range(-0.19, 0.19))
		_curl(k, dry, rng, tip + dir * r * 0.36 - axis * 0.002, axis, dir, r * rng.randf_range(0.82, 1.36))
	if rng.randf() < 0.63:
		k.tint = Color("e0e7ef")
		var cap := tip + axis * r * 1.37 + Vector3.UP * r * 0.09
		k.sphere(Vector3(r * rng.randf_range(0.61, 0.84), r * 0.31, r * 0.70), cap, dry, 8)


static func _curl(k: Kit, dry: Material, rng: RandomNumberGenerator, start: Vector3, axis: Vector3, dir: Vector3, length: float) -> void:
	var w := axis.cross(dir) * length * 0.17
	var shoulder := start + dir * length * 0.72
	var fold := shoulder + (dir * 0.33 - axis * 0.46) * length
	var tail := fold + (dir * rng.randf_range(-0.30, 0.25) - axis * rng.randf_range(0.41, 0.98)) * length
	var straw := Color("885632").lerp(Color("ca9e64"), rng.randf())
	k.tint = straw.darkened(0.27)
	k.quad(start - w * 0.5, start + w * 0.5, shoulder + w, shoulder - w, dry)
	k.tint = straw
	k.quad(shoulder - w, shoulder + w, fold + w * 0.75, fold - w * 0.75, dry)
	k.quad(fold - w * 0.75, fold + w * 0.75, tail + w * 0.05, tail - w * 0.05, dry)


# Stagger the rows of seeds around the cone. Each seed has a raised
# ochre tip and shares the darker valleys with its neighbours.
const SIDES := 12
const PROFILE := [Vector2(0.94, 0.05), Vector2(0.92, 0.60), Vector2(0.69, 1.04), Vector2(0.36, 1.35)]


static func _seeds(b: Kit.Buf, rng: RandomNumberGenerator, tip: Vector3, basis: Basis, r: float) -> void:
	var base := b.v.size()
	var shade := Color("43251b").lerp(Color("70462b"), rng.randf())
	_vertex(b, tip - basis.y * 0.005, -basis.y, basis.x, shade)
	_vertex(b, tip + basis.y * r * 1.46, basis.y, basis.x, shade.lightened(0.18))
	for row in PROFILE.size():
		var shape: Vector2 = PROFILE[row]
		for i in SIDES:
			var angle := TAU * (i + 0.42 * row + 0.18 * sin(7.3 * i + 2.7 * row + tip.x)) / SIDES
			var dir := basis * Vector3.RIGHT.rotated(Vector3.UP, angle)
			var n := (dir + basis.y * (0.52 * row - 0.24)).normalized()
			var height := shape.y + 0.11 * sin(3.6 * i + 1.7 * row + tip.z)
			_vertex(b, tip + (dir * shape.x + basis.y * height) * r, n, basis.y.cross(dir), shade)
	for row in PROFILE.size():
		for i in SIDES:
			var a := base + 2 + row * SIDES + i
			var z := base + 2 + row * SIDES + ((i + 1) % SIDES)
			if row == 0: b.tri.append(Vector3(base, a, z))
			if row == PROFILE.size() - 1:
				b.tri.append(Vector3(a, base + 1, z))
				continue
			var mid := (b.v[a] + b.v[z] + b.v[a + SIDES] + b.v[z + SIDES]) * 0.25
			var n := (b.n[a] + b.n[z + SIDES]).normalized()
			var colour := Color("6a432f").lerp(Color("bc8951"), rng.randf())
			var peak := b.v.size()
			var point := mid + (n + basis.y * 0.49) * r * rng.randf_range(0.11, 0.39)
			_vertex(b, point, n, basis.y.cross(n).normalized(), colour)
			b.tri.append(Vector3(a, a + SIDES, peak))
			b.tri.append(Vector3(a + SIDES, z + SIDES, peak))
			b.tri.append(Vector3(z + SIDES, z, peak))
			b.tri.append(Vector3(z, a, peak))

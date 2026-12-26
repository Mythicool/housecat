extends RefCounted
## Windfall at the outer edge of the root drifts. A separate small batch
## under the feeder keeps the thin prints out of the shadow maps.


static func make(root: Node3D, garden: Garden) -> void:
	var k := Kit.new()
	var m := Garden.mat(&"", Color.WHITE, 0.0, 1.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2361
	for centre: Vector2 in [Vector2(-8.37, 11.81), Vector2(1.92, 11.46), Vector2(6.62, 13.58)]:
		k.frame = _rest(garden, centre, rng.randf_range(0.85, 2.4))
		_twig(k, m, garden, sin(centre.x * 7.0))
		# The same wind turns most of the tips east, with a few caught
		# crosswise against the stick. Leave the scratch approach clear.
		for i in 5:
			var spread := 0.074 + 0.007 * i * i
			var p := centre + Vector2.from_angle(2.4 * i + centre.x) * Vector2(spread, spread * 0.71)
			k.frame = _rest(garden, p, rng.randf_range(0.6, 2.5) + (PI if i == 2 else 0.0))
			_leaf(k, m, garden, rng)
	# Just beyond the drooping tips of the lowest boughs.
	for p: Vector2 in [Vector2(-10.15, 12.98), Vector2(-10.09, 13.11),
			Vector2(10.67, 9.53), Vector2(10.72, 9.67), Vector2(10.81, 9.61)]:
		k.frame = _rest(garden, p, rng.randf() * TAU)
		_cone(k, m, garden, rng.randf_range(0.78, 1.13))
	_under_berries(k, m, garden)
	k.build(root, "Windfall")
	k = Kit.new()
	rng.seed = 2361
	_feeder(k, m, garden, rng)
	k.build(root, "SeedSpill", Kit.HERE, false)


## Clumps shaken off the snow caps beside the doorstep. Leave gaps between
## them and the berries that have rolled past the lowest sprays.
static func _under_berries(k: Kit, m: Material, garden: Garden) -> void:
	k.frame = Kit.HERE
	k.tint = Color("e7ecf4")
	for drift: Vector3 in [Vector3(-0.19, 6.68, 0.12), Vector3(0.12, 6.82, 0.093),
			Vector3(0.39, 6.74, 0.14), Vector3(2.53, 6.68, 0.11), Vector3(2.88, 6.65, 0.16),
			Vector3(3.28, 6.91, 0.13), Vector3(3.50, 7.015, 0.074), Vector3(3.87, 6.90, 0.105),
			Vector3(4.01, 6.79, 0.082)]:
		var p := Vector2(drift.x, drift.y)
		var r := drift.z
		var kick := sin(p.x * 13.0)
		_powder(k, m, garden, p, r, 6)
		_powder(k, m, garden, p + Vector2(0.69, 0.69 + 0.29 * kick) * r, 0.37 * r, 4)
		_powder(k, m, garden, p + Vector2(-0.34 + 0.56 * kick, 0.99) * r, 0.17 * r, 4)
	for p: Vector2 in [Vector2(-0.015, 6.97), Vector2(0.022, 6.95), Vector2(0.285, 6.936),
			Vector2(2.63, 6.91), Vector2(3.48, 7.189), Vector2(3.70, 7.226)]:
		k.frame = _rest(garden, p, 0.0)
		_fruit(k, m, garden, Vector3.ZERO, p.x * 23.0)
	k.frame = _rest(garden, Vector2(3.84, 7.122), 0.88)
	var base := Vector3(-0.082, -0.002, 0.012)
	var fork := Vector3(-0.008, 0.007, -0.006)
	var tip := Vector3(0.066, 0.004, -0.005)
	_nest(k, m, garden, base, tip, 0.014)
	k.tint = Color("603122")
	k.tube([base, fork, tip], [0.0036, 0.0024, 0.0008], Kit.HERE, m, false, 0, 5)
	# A folded leaf still on the broken sprig.
	k.tint = Color("516237")
	k.sheet(4, 5, func(u: float, v: float) -> Vector3:
		var w := (u - 0.5) * (0.001 + 0.032 * sin(PI * v))
		var lift := 0.36 * absf(w) + 0.007 * sin(PI * v) - 0.008 * v
		return fork + Vector3(-0.038 * v + w, lift, 0.054 * v + w * 0.7), Kit.HERE, m)
	for i in 3:
		var joint := fork.lerp(tip, 0.18 + 0.37 * i)
		var end := joint + Vector3(0.013, 0.0, 0.024 if i == 1 else -0.022)
		end.y = 0.004
		k.tint = Color("71402a")
		k.tube([joint, end], [0.0017, 0.0009], Kit.HERE, m, false, 0, 4)
		_fruit(k, m, garden, Vector3(end.x, 0, end.z), 1.2 + 2.37 * i)


static func _powder(k: Kit, m: Material, garden: Garden, centre: Vector2, r: float, steps: int) -> void:
	k.sheet(steps, steps, func(u: float, v: float) -> Vector3:
		var a := 2.0 * u - 1.0
		var b := 2.0 * v - 1.0
		var p := centre + Vector2(a + 0.17 * b, 0.83 * b) * r
		var crest := 0.28 + 0.07 * sin(6.0 * a + centre.y * 13.0) + 0.05 * cos(8.0 * b + centre.x * 3.0)
		var rise := r * crest * maxf(0.0, 1.0 - a * a - b * b)
		return Vector3(p.x, garden.snow_level(p.x, p.y) + rise - 0.002, p.y), Kit.HERE, m)


static func _fruit(k: Kit, m: Material, garden: Garden, p: Vector3, phase: float) -> void:
	var r := 0.009 + 0.0014 * cos(phase)
	var edge := Vector3.RIGHT * r * 2.25
	_nest(k, m, garden, p - edge, p + edge, r * 2.18, 0.34)
	var up := Vector3(cos(phase), 0.84, sin(phase)).normalized()
	var pose := Transform3D(Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * r), p + Vector3.UP * r * 0.44)
	k.tint = Color("821428").lerp(Color("cc251b"), 0.48 + 0.43 * sin(phase))
	k.lathe([[0, -0.96], [0.81, -0.58], [1, 0.04], [0.68, 0.74], [0.20, 0.91], [0, 0.76]], pose, m, 0.0, 8)
	var buf: Kit.Buf = k._bufs[m]
	for i in 9: buf.c[buf.c.size() - 1 - i] = Color("411922")


## A tangent to the triangulated crust. The low points of each object
## sink a few millimetres into the snow.
static func _rest(garden: Garden, p: Vector2, angle: float) -> Transform3D:
	var x := garden.snow_level(p.x - 0.018, p.y) - garden.snow_level(p.x + 0.018, p.y)
	var z := garden.snow_level(p.x, p.y - 0.018) - garden.snow_level(p.x, p.y + 0.018)
	var normal := Vector3(x, 0.036, z).normalized()
	var b := Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, angle)
	return Transform3D(b, Vector3(p.x, garden.snow_level(p.x, p.y), p.y))


## Snow rises a few millimetres against the underside of the litter. The
## shaded centre follows the crust itself even where the tangent changes.
static func _nest(k: Kit, m: Material, garden: Garden, a: Vector3, b: Vector3, width: float, core := 0.10) -> void:
	var along := (b - a) * 0.5
	var across := Vector3.UP.cross(along).normalized() * width
	var centre := (a + b) * 0.5
	k.sheet(12, 4, func(u: float, v: float) -> Vector3:
		var angle := -TAU * u
		var ray := along * sin(angle) + across * cos(angle)
		return centre + ray * (0.015 + v * (1.0 + 0.078 * sin(3 * angle + a.z * 21.0))), Kit.HERE, m)
	var buf: Kit.Buf = k._bufs[m]
	var first := buf.v.size() - 13 * 5
	for i in range(first, buf.v.size()):
		var p := buf.v[i]
		var r := buf.uv[i].y - buf.uv[first].y
		var rise := 0.0014 + 0.0015 * sin(PI * r) - 0.003 * smoothstep(0.71, 1.0, r)
		buf.v[i].y = garden.snow_level(p.x, p.z) + rise
		buf.n[i] = k.frame.basis.y
		buf.c[i] = Color("8295ad").lerp(Color("e7ecf4"), smoothstep(core, 0.87, r))


static func _twig(k: Kit, m: Material, garden: Garden, bend: float) -> void:
	var base := Vector3(-0.021, -0.004, -0.145)
	var fork := Vector3(0, 0.004, -0.024)
	var joint := Vector3(-0.008 + 0.012 * bend, 0.007, 0.048)
	var tip := Vector3(0.016, 0.001, 0.13)
	var spur := Vector3(0.065 + bend * 0.026, 0.005, 0.083)
	_nest(k, m, garden, base, fork + Vector3.BACK * 0.018, 0.017)
	_nest(k, m, garden, fork, tip, 0.013)
	_nest(k, m, garden, fork, spur, 0.010)
	k.tint = Color("654534")
	k.tube([base, base.lerp(fork, 0.44) + Vector3(0.002, 0.003, 0), fork, joint, tip],
		[0.006, 0.0054, 0.0048, 0.003, 0.001], Kit.HERE, m, false, 0, 6)
	k.tint = Color("856044")
	k.tube([fork, Vector3(0.038, 0.009, 0.012), spur],
		[0.0035, 0.002, 0.0004], Kit.HERE, m, false, 0, 5)
	k.tube([joint, joint + Vector3(-0.022, 0.005, 0.013), Vector3(-0.057, 0.010, 0.106 - 0.025 * bend)],
		[0.0026, 0.0015, 0.0004], Kit.HERE, m, false, 0, 5)
	# A strip of peeling bark on the thicker end.
	k.tint = Color("c5ac8f")
	k.tube([fork + Vector3(-0.006, 0.001, -0.041), fork + Vector3(-0.002, 0.004, -0.009)],
		[0.0048, 0.0022], Kit.HERE, m, false, 0, 5)


## Width across half a dried oak leaf. Round the contours between the
## vein tips and let one folded edge disappear into the snow.
const LOBES := [0.04, 0.36, 0.55, 0.57, 0.33, 0.75, 0.91, 0.90, 0.51,
	0.93, 1.0, 0.92, 0.44, 0.68, 0.60, 0.42, 0.015]


static func _leaf(k: Kit, m: Material, garden: Garden, rng: RandomNumberGenerator) -> void:
	var rust := Color("773c25").lerp(Color("c98538"), rng.randf())
	var length := rng.randf_range(0.077, 0.108)
	var width := length * rng.randf_range(0.24, 0.32)
	var roll := rng.randf_range(-0.5, 0.5)
	_nest(k, m, garden, Vector3.FORWARD * length * 0.60, Vector3.BACK * length * 0.63, width * 1.36)
	var spine := PackedVector3Array()
	for i in 33:
		var v := i / 32.0
		var h := 0.0047 + length * (0.27 * (v - 0.46) * (v - 0.46) + 0.012 * sin(7.0 * v + roll * 8))
		spine.append(Vector3(roll * width * 0.56 * sin(PI * v), h, (v - 0.5) * length))
	var rib := rust.lerp(Color("e4af65"), 0.54)
	for side: float in [-1.0, 1.0]:
		# One width and three colours per original landmark. Interpolate
		# between them without changing the windfall random sequence.
		var spans := PackedFloat32Array()
		for lobe: float in LOBES: spans.append(width * lobe * rng.randf_range(0.94, 1.05))
		var tones := PackedColorArray()
		for i in 51: tones.append(rust.darkened(rng.randf_range(0.05, 0.23)))
		var blade := PackedVector3Array()
		for i in 33:
			var j := i >> 1
			var next := mini(j + 1, 16)
			var span := lerpf(spans[j], spans[next], 0.5)
			if i % 2 == 0:
				span = 0.82 * spans[j] + 0.09 * (spans[maxi(j - 1, 0)] + spans[next])
			var lean := roll * 0.59 + 0.14 * sin(0.26 * i + roll)
			for u: float in [0.0, 0.54, 1.0]:
				var lift := u * (0.35 * u + lean * side + 0.06 * cos(i * 0.8)) - 0.05 * sin(PI * u)
				var p := spine[i] + Vector3(side * u, lift, u * 0.22) * span
				# Keep the fold on top of the powder. If the middle drops
				# below it and the edge rises again the leaf looks perforated.
				if u < 1.0: p.y = maxf(p.y, 0.0036)
				blade.append(p)
		var buf: Kit.Buf = k._bufs[m]
		var offset := buf.c.size()
		k.sheet(2, 32, func(u: float, v: float) -> Vector3:
			return blade[roundi(v * 32) * 3 + roundi(u * 2)], Kit.HERE, m)
		for i in blade.size():
			var j := floori(i / 6.0) * 3 + i % 3
			var tone := tones[j] if i % 6 < 3 else tones[j].lerp(tones[j + 3], 0.5)
			buf.c[offset + i] = tone.lerp(rib, 0.24 if i % 3 == 2 else 0.0)
		k.tint = rib
		for i in [3, 7, 11, 14]:
			var j := int(i) * 6 - 6
			_vein(k, m, blade[j], blade[j + 4], 0.00053, 0.00035)
			_vein(k, m, blade[j + 4], blade[j + 8], 0.00035, 0.00008)
	for i in 32:
		_vein(k, m, spine[i], spine[i + 1], 0.00095 - 0.000025 * i, 0.000925 - 0.000025 * i)
	k.tube([Vector3(0, -0.002, -length * 0.74), spine[0]], [0.0008, 0.0011], Kit.HERE, m, false, 0, 4)


static func _vein(k: Kit, m: Material, a: Vector3, b: Vector3, w: float, end: float) -> void:
	var side := Vector3.UP.cross(b - a).normalized()
	a.y += 0.00032
	b.y += 0.00032
	k.quad(a - side * w, a + side * w, b + side * end, b - side * end, m)


## The broken stem nests inside a rosette of short scales. Longer scales
## overlap along the axis, each with a narrow heel and a pale rolled lip.
static func _cone(k: Kit, m: Material, garden: Garden, size: float) -> void:
	var phase := size * 32.0
	var spread := 1.0 + 0.12 * sin(phase)
	var base := Vector3(0, 0.013, -0.044) * size
	var step := Vector3(0, -0.0009, 0.010) * size
	_nest(k, m, garden, base - step * 1.25, base + step * 10.3, 0.038 * size * spread)
	k.tint = Color("402519")
	k.tube([base - step * 0.92, base - step * 0.64, base, base + step * 2, base + step * 5, base + step * 8.2, base + step * 8.9],
		[0.0, 0.0026 * size, 0.005 * size, 0.012 * size, 0.009 * size, 0.003 * size, 0.0], Kit.HERE, m, false, 0, 8)
	for i in 8:
		var radius := (0.008 + 0.014 * sin(0.40 * i + 0.38)) * size * spread
		for j in 9:
			var twist := sin(phase + 3.4 * i + 7.8 * j)
			var ray := Vector3.RIGHT.rotated(Vector3.BACK, phase + j * TAU / 9 + 0.32 * i + 0.031 * twist)
			if ray.y < -0.72: continue
			var r := radius * (1.0 + 0.055 * twist)
			var half := ray.cross(Vector3.BACK) * (r * 0.355)
			var heel := base + step * (i - 0.33) + ray * (0.33 * r)
			var shoulder := base + step * (i + 0.50 + 0.13 * twist) + ray * (0.91 * r)
			var ridge := shoulder + ray * (0.08 * r) + step * 0.12
			var brow := shoulder + step * 0.48 + ray * (0.07 * r)
			var crest := brow + step * 0.11 + ray * (0.045 * r)
			var lip := brow + step * 0.42 - ray * (0.035 * r)
			var shade := Color("512e1b").lerp(Color("995c33"), 0.42 + 0.36 * twist + 0.12 * cos(phase))
			k.tint = shade.darkened(0.23)
			k.quad(heel - half * 0.42, heel, ridge, shoulder - half, m)
			k.quad(heel, heel + half * 0.42, shoulder + half, ridge, m)
			k.tint = shade
			k.quad(shoulder - half, ridge, crest, brow - half * 0.85, m)
			k.quad(ridge, shoulder + half, brow + half * 0.85, crest, m)
			k.tint = shade.lerp(Color("c89762"), 0.41)
			k.quad(brow - half * 0.85, crest, lip + step * 0.12, lip - half * 0.43, m)
			k.quad(crest, brow + half * 0.85, lip + half * 0.43, lip + step * 0.12, m)


## First surface in SeedSpill. The tight inner edge follows the square
## metal sleeve. Wind has scoured the east side almost flush with the lawn.
static func _post_drift(k: Kit, m: Material, garden: Garden, post: Vector2) -> void:
	k.sheet(32, 8, func(u: float, v: float) -> Vector3:
		var angle := -TAU * u
		var ray := Vector2.from_angle(angle)
		var local := ray.rotated(0.4)
		var wall := 0.038 / maxf(absf(local.x), absf(local.y))
		var lee := 0.5 - 0.38 * ray.x + 0.28 * ray.y
		var ripple := sin(3.0 * angle + 0.4) + 0.5 * cos(5.0 * angle)
		var edge := 0.096 + 0.055 * lee + 0.006 * ripple
		var p := post + ray * lerpf(wall - 0.009, edge, v)
		var crest := 0.006 + 0.017 * lee + 0.002 * ripple
		var h := lerpf(0.002, crest, smoothstep(0.08, 0.38, v))
		h = lerpf(h, -0.003, smoothstep(0.38, 0.96, v))
		return Vector3(p.x, garden.snow_level(p.x, p.y) + h, p.y), Kit.HERE, m)
	var buf: Kit.Buf = k._bufs[m]
	var normal := _rest(garden, post, 0.0).basis.y
	for i in buf.v.size():
		var d := (Vector2(buf.v[i].x, buf.v[i].z) - post).rotated(0.4)
		var gap := maxf(absf(d.x), absf(d.y)) - 0.038
		buf.c[i] = Color("708299").lerp(Color("e7ecf4"), smoothstep(-0.004, 0.031, gap))
		var blend := smoothstep(0.52, 0.82, buf.uv[i].y - buf.uv[0].y)
		buf.n[i] = buf.n[i].lerp(normal, blend).normalized()


static func _feeder(k: Kit, m: Material, garden: Garden, rng: RandomNumberGenerator) -> void:
	var post := Vector2(Garden.FEEDER.x, Garden.FEEDER.z)
	_post_drift(k, m, garden, post)
	for i in 32:
		var ray := Vector2.from_angle(rng.randf_range(-0.45, 1.63))
		var p := post + ray * rng.randf_range(0.135, 0.35)
		k.frame = _rest(garden, p, rng.randf() * TAU)
		k.frame.origin.y -= 0.0003 + 0.00015 * (i % 4)
		var a := Vector3(0, -0.0004, -0.005)
		var b := Vector3(0, 0.0025, -0.001)
		var c := Vector3(0, 0.0006, rng.randf_range(0.005, 0.009))
		var shell := Color("382c26").lerp(Color("947044"), rng.randf())
		for side: float in [-1.0, 1.0]:
			k.tint = shell.lightened(0.29 if side > 0 and i % 3 == 0 else 0.0)
			k.quad(a, Vector3(0.002 * side, 0, -0.003), Vector3(0.003 * side, 0.0005, 0.001), b, m)
			k.quad(b, Vector3(0.003 * side, 0.0005, 0.001), c + Vector3.RIGHT * side * 0.0004, c, m)
	# Paired hops toward the seed, three toes forward and one pointing back.
	for i in 4:
		var pair := post + Vector2(0.175 + 0.043 * sin(i * 1.4), 0.67 - 0.121 * i)
		for side: float in [-1.0, 1.0]:
			var p := pair + Vector2(0.018, 0.006 * sin(1.8 * i)) * side
			k.frame = _rest(garden, p, 0.24 - 0.18 * side - 0.54 * cos(i * 1.4))
			for angle: float in [-0.80, 0.0, 0.80, PI]:
				var d := Vector3.FORWARD.rotated(Vector3.UP, angle)
				var tip := d * (0.021 if angle == 0.0 else 0.014) + Vector3.UP * 0.00065
				var w := Vector3.UP.cross(d) * 0.0018
				var heel := Vector3.UP * 0.0009
				k.tint = Color("879bb1")
				k.quad(heel - w, heel + w, tip + w * 0.23, tip - w * 0.23, m)

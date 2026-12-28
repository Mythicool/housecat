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
			var phase := centre.x + 1.43 * i
			var spread := 0.074 + 0.007 * i * i + 0.013 * sin(phase)
			var p := centre + Vector2.from_angle(2.4 * i + centre.x) * Vector2(spread, spread * 0.71)
			k.frame = _rest(garden, p, rng.randf_range(0.6, 2.5) + (PI if i == 2 else 0.0))
			_leaf(k, m, garden, rng, phase)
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


# Snow along the sprig picks up the cooler shade of the low leaves.
const UNDER_SHRUB := Color("d3dfea")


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
	var heel := Vector3(-0.058, 0.004, 0.009)
	var fork := Vector3(-0.008, 0.008, -0.006)
	var tip := Vector3(0.066, 0.003, -0.005)
	_nest(k, m, garden, base, tip, 0.014, 0.10, 0.0, UNDER_SHRUB)
	k.tint = Color("603122")
	k.tube([base, heel, fork, tip], [0.0036, 0.0031, 0.0024, 0.0008], Kit.HERE, m, false, 0, 5)
	_sprig_leaf(k, m, garden, fork)
	for i in 3:
		var joint := fork.lerp(tip, 0.18 + 0.37 * i)
		# The last fruit hangs from the tip, clear of the shrub behind it.
		var end := joint + Vector3(0.013, 0.0, [-0.022, 0.024, -0.002][i])
		var at := k.frame * end
		end.y += (garden.snow_level(at.x, at.z) - at.y) / k.frame.basis.y.y
		var bend := joint.lerp(end, 0.53) + Vector3(-0.003, 0.004, 0)
		k.tint = Color("71402a")
		k.tube([joint, bend, end + Vector3.UP * 0.004], [0.0017, 0.0013, 0.0009], Kit.HERE, m, false, 0, 4)
		_fruit(k, m, garden, end, 1.2 + 2.37 * i, UNDER_SHRUB)


## The heel stays on the twig. One edge curls up and the other settles
## into a dusting of snow. The three close middle columns form the rib.
static func _sprig_leaf(k: Kit, m: Material, garden: Garden, fork: Vector3) -> void:
	const ACROSS := [-1.0, -0.53, -0.063, 0.0, 0.063, 0.53, 1.0]
	const WIDTH := [0.04, 0.33, 0.65, 0.83, 0.95, 1.0, 0.98, 0.90, 0.75, 0.49, 0.04]
	var along := Vector3(-0.046, 0.0, 0.048)
	var side := Vector3.UP.cross(along).normalized()
	_nest(k, m, garden, fork, fork + along, 0.025, 0.36, 0.001, UNDER_SHRUB)
	var blade := PackedVector3Array()
	var tones := PackedColorArray()
	for j in WIDTH.size():
		var v := j / 10.0
		var bow := sin(PI * v)
		var spine := fork + along * v + side * (0.004 * bow)
		spine.y += 0.006 * bow - 0.004 * v + 0.002 * smoothstep(0.79, 1.0, v)
		for u: float in ACROSS:
			var w := 0.022 * float(WIDTH[j]) * u * (1.0 + 0.12 * u * cos(4.2 * v))
			var roll := 0.43 * sin(3.6 * v - 0.54) + 0.36 * u
			var p := spine + (side * cos(roll) + Vector3.UP * sin(roll)) * w
			p.y -= (0.0085 - 0.0035 * u) * u * u * bow
			if u == 0.0: p.y += 0.0007 * bow
			blade.append(p)
			var tint := Color("294936").lerp(Color("70804a"), 0.24 + 0.47 * v + 0.22 * u)
			if u == 0.0: tint = Color("a7a567")
			if absf(u) == 1.0:
				var frost := smoothstep(0.25, 1.0, sin(j * 2.8 + u)) * smoothstep(0.35, 0.85, v)
				tint = tint.lerp(Color("d7e2ec"), 0.73 * frost)
			tones.append(tint)
	var buf: Kit.Buf = k._bufs[m]
	var first := buf.v.size()
	k.sheet(6, 10, func(u: float, v: float) -> Vector3:
		return blade[roundi(v * 10) * 7 + roundi(u * 6)], Kit.HERE, m)
	for i in tones.size(): buf.c[first + i] = tones[i]
	k.tint = Color("899059")
	for sign_x: int in [-1, 1]:
		for row in [2, 4, 6]:
			var a := int(row) * 7 + 3 + (7 if sign_x == 1 else 0)
			_vein(k, m, blade[a], blade[a + 7 + sign_x * 2], 0.00042, 0.00011)


static func _powder(k: Kit, m: Material, garden: Garden, centre: Vector2, r: float, steps: int) -> void:
	k.sheet(steps, steps, func(u: float, v: float) -> Vector3:
		var a := 2.0 * u - 1.0
		var b := 2.0 * v - 1.0
		var p := centre + Vector2(a + 0.17 * b, 0.83 * b) * r
		var crest := 0.28 + 0.07 * sin(6.0 * a + centre.y * 13.0) + 0.05 * cos(8.0 * b + centre.x * 3.0)
		var rise := r * crest * maxf(0.0, 1.0 - a * a - b * b)
		return Vector3(p.x, garden.snow_level(p.x, p.y) + rise - 0.002, p.y), Kit.HERE, m)


static func _fruit(k: Kit, m: Material, garden: Garden, p: Vector3, phase: float,
		rim := Color("e7ecf4")) -> void:
	var r := 0.0104 + 0.0012 * cos(phase)
	var edge := Vector3.RIGHT * r * 2.25
	_nest(k, m, garden, p - edge, p + edge, r * 2.18, 0.36, 0.0, rim)
	var up := Vector3(cos(phase), 0.84, sin(phase)).normalized()
	var pose := Transform3D(Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * r), p + Vector3.UP * r * 0.44)
	k.tint = Color("821428").lerp(Color("cc251b"), 0.48 + 0.43 * sin(phase))
	var buf: Kit.Buf = k._bufs[m]
	var first := buf.v.size()
	k.lathe([[0, -0.96], [0.81, -0.58], [1, 0.04], [0.68, 0.74], [0.20, 0.91], [0, 0.76]], pose, m, 0.0, 10)
	# A dark collar at the snow line and a small pit at the blossom end.
	var origin := k.frame * p
	for i in range(first, buf.v.size()):
		var h := (buf.v[i].y - origin.y) / r
		buf.c[i] = k.tint.darkened(0.49 * (1.0 - smoothstep(0.20, 0.95, h)))
	for i in 11: buf.c[buf.c.size() - 1 - i] = Color("411922")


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
static func _nest(k: Kit, m: Material, garden: Garden, a: Vector3, b: Vector3, width: float,
		core := 0.10, bank := 0.0, rim := Color("e7ecf4")) -> void:
	var along := (b - a) * 0.5
	var across := Vector3.UP.cross(along).normalized() * width
	var centre := (a + b) * 0.5
	# The larger litter hides the middle ring. Put the extra snow on
	# the sheltered side, following the same wind across the whole yard.
	var rings := 3 if bank > 0.0 else 4
	k.sheet(12, rings, func(u: float, v: float) -> Vector3:
		var angle := -TAU * u
		var ray := along * sin(angle) + across * cos(angle)
		return centre + ray * (0.015 + v * (1.0 + 0.078 * sin(3 * angle + a.z * 21.0))), Kit.HERE, m)
	var buf: Kit.Buf = k._bufs[m]
	var first := buf.v.size() - 13 * (rings + 1)
	for i in range(first, buf.v.size()):
		var p := buf.v[i]
		var r := buf.uv[i].y - buf.uv[first].y
		var rise := 0.0014 + 0.0015 * sin(PI * r) - 0.003 * smoothstep(0.71, 1.0, r)
		if bank > 0.0:
			var lee := smoothstep(0.0, width, p.x - k.frame.origin.x)
			rise += bank * lee * sin(PI * r) * (0.72 + 0.28 * sin(p.z * 228.0))
		buf.v[i].y = garden.snow_level(p.x, p.z) + rise
		buf.n[i] = k.frame.basis.y
		buf.c[i] = Color("8295ad").lerp(rim, smoothstep(core, 0.87, r))


static func _twig(k: Kit, m: Material, garden: Garden, bend: float) -> void:
	var base := Vector3(-0.021, -0.004, -0.145)
	var heel := Vector3(-0.018 + bend * 0.004, 0.003, -0.096)
	var knot := Vector3(-0.003, 0.006, -0.055)
	var fork := Vector3(0, 0.004, -0.024)
	var joint := Vector3(-0.012 + 0.008 * bend, 0.009, 0.048)
	var tip := Vector3(0.016, 0.001, 0.13)
	var elbow := Vector3(0.039 + 0.005 * bend, 0.012, 0.005)
	var spur := Vector3(0.065 + bend * 0.026, 0.001, 0.083)
	_nest(k, m, garden, base, fork + Vector3.BACK * 0.018, 0.017, 0.10, 0.003)
	_nest(k, m, garden, fork, tip, 0.013, 0.10, 0.002)
	_nest(k, m, garden, fork, spur, 0.010, 0.10, 0.002)
	k.tint = Color("654534")
	k.tube([base, heel, knot, fork, fork + Vector3(-0.011, 0.003, 0.042), joint,
			joint + Vector3(0.019, -0.002, 0.037), tip],
		[0.006, 0.0052, 0.0046, 0.0053, 0.0031, 0.0037, 0.002, 0.0007], Kit.HERE, m, false, 0, 6)
	k.tint = Color("856044")
	k.tube([fork, elbow, elbow.lerp(spur, 0.52) + Vector3(-0.005, 0.002, 0), spur],
		[0.0035, 0.0026, 0.0016, 0.0004], Kit.HERE, m, false, 0, 5)
	k.tube([joint, joint + Vector3(-0.022, 0.005, 0.013), Vector3(-0.051, 0.011, 0.074),
			Vector3(-0.057, 0.006, 0.106 - 0.017 * bend)],
		[0.0026, 0.0018, 0.0012, 0.0004], Kit.HERE, m, false, 0, 4)
	# A split sliver of sapwood and the last two pointed winter buds.
	k.tint = Color("b28a60")
	k.tube([heel + Vector3(-0.002, 0.004, 0), knot + Vector3(-0.002, 0.004, 0),
			knot + Vector3(-0.003, 0.006, 0.013)], [0.001, 0.0023, 0.0003], Kit.HERE, m, false, 0, 4)
	k.tint = Color("573022")
	for bud: Vector3 in [knot, elbow]:
		var axis := Vector3(-0.009 if bud == knot else 0.011, 0.007, 0.006)
		k.tube([bud, bud + axis * 0.53, bud + axis], [0.0017, 0.0031, 0.0003], Kit.HERE, m, false, 0, 4)


## Width across half a dried oak leaf. Round the contours between the
## vein tips and let one folded edge disappear into the snow.
const LOBES := [0.04, 0.36, 0.55, 0.57, 0.33, 0.75, 0.91, 0.90, 0.51,
	0.93, 1.0, 0.92, 0.44, 0.68, 0.60, 0.42, 0.015]


static func _leaf(k: Kit, m: Material, garden: Garden, rng: RandomNumberGenerator, phase: float) -> void:
	var rust := Color("773c25").lerp(Color("c98538"), rng.randf())
	var length := rng.randf_range(0.077, 0.108)
	var width := length * rng.randf_range(0.24, 0.32)
	var roll := rng.randf_range(-0.5, 0.5)
	var curl := 0.5 + 0.5 * cos(phase)
	var bow := roll * 0.62 + 0.24 * sin(phase)
	rust = rust.lerp(Color("dfac68"), 0.42 * smoothstep(-0.5, 1.0, sin(phase)))
	_nest(k, m, garden, Vector3.FORWARD * length * 0.60, Vector3.BACK * length * 0.61,
		width * (1.26 - 0.24 * curl), 0.10, 0.0035)
	# A dry tip pulls back as it rises. Keep the rib just clear of the
	# powder even when the leaf has settled low enough to bury a margin.
	var spine := PackedVector3Array()
	for i in 33:
		var v := i / 32.0
		var hook := curl * smoothstep(0.68, 1.0, v)
		var h := 0.0045 + length * (0.16 * (v - 0.45) * (v - 0.45) + 0.014 * sin(TAU * v + phase) + 0.11 * hook)
		var x := width * (bow * sin(PI * v) + 0.25 * hook * sin(phase * 3.0))
		spine.append(Vector3(x, maxf(h, 0.0039), (v - 0.5 - 0.076 * hook) * length))
	var rib := rust.lerp(Color("e4af65"), 0.43)
	for side: float in [-1.0, 1.0]:
		# One width and three colours per original landmark. Interpolate
		# between them without changing the windfall random sequence.
		var spans := PackedFloat32Array()
		for lobe: float in LOBES: spans.append(width * lobe * rng.randf_range(0.87, 1.12))
		# Some leaves have lost the shoulder of one lobe along a vein.
		var wear := smoothstep(0.32, 0.94, sin(phase + 1.73 * side))
		var torn := 8 + roundi(5.0 * sin(2.7 * phase + side))
		spans[torn] *= 1.0 - 0.61 * wear
		spans[torn + 1] *= 1.0 - 0.31 * wear
		var tones := PackedColorArray()
		for i in 51: tones.append(rust.darkened(rng.randf_range(0.02, 0.26)))
		var blade := PackedVector3Array()
		for i in 33:
			var j := i >> 1
			var next := mini(j + 1, 16)
			var span := lerpf(spans[j], spans[next], 0.5)
			if i % 2 == 0:
				span = 0.82 * spans[j] + 0.09 * (spans[maxi(j - 1, 0)] + spans[next])
			var lean := side * (roll * 0.97 + 0.30 * sin(0.22 * i + phase))
			var fold := 0.16 + 0.54 * curl + 0.16 * cos(0.72 * i + side * phase)
			for u: float in [0.0, 0.54, 1.0]:
				var angle := lean + fold * u
				var p := spine[i] + Vector3(side * cos(angle), sin(angle), 0.18 + 0.07 * side * sin(phase)) * span * u
				# Keep the fold on top of the powder. If the middle drops
				# below it and the edge rises again the leaf looks perforated.
				if u > 0.0:
					p.y = maxf(p.y, 0.0058 if u < 1.0 else -0.001)
				blade.append(p)
		var buf: Kit.Buf = k._bufs[m]
		var offset := buf.c.size()
		k.sheet(2, 32, func(u: float, v: float) -> Vector3:
			return blade[roundi(v * 32) * 3 + roundi(u * 2)], Kit.HERE, m)
		for i in blade.size():
			var j := floori(i / 6.0) * 3 + i % 3
			var tone := tones[j] if i % 6 < 3 else tones[j].lerp(tones[j + 3], 0.5)
			if i % 3 == 2:
				var torn_edge := 1.0 - smoothstep(0.0, 1.6, absf((i - 2) / 6.0 - torn))
				tone = tone.lerp(Color("d9ae72"), 0.10 + 0.42 * wear * torn_edge)
			buf.c[offset + i] = tone
		k.tint = rib
		for i in [3, 7, 11, 14]:
			var j := int(i) * 6 - 6
			_vein(k, m, blade[j], blade[j + 4], 0.00053, 0.00035)
			_vein(k, m, blade[j + 4], blade[j + 8], 0.00035, 0.00008)
	for i in 32:
		_vein(k, m, spine[i], spine[i + 1], 0.00095 - 0.000025 * i, 0.000925 - 0.000025 * i)
	k.tint = rust.darkened(0.18)
	k.tube([Vector3(-bow * width, -0.002, -length * (0.69 + 0.09 * curl)), spine[0]],
		[0.0008, 0.0011], Kit.HERE, m, false, 0, 4)


static func _vein(k: Kit, m: Material, a: Vector3, b: Vector3, w: float, end: float) -> void:
	var side := Vector3.UP.cross(b - a).normalized()
	a.y += 0.00032
	b.y += 0.00032
	k.quad(a - side * w, a + side * w, b + side * end, b - side * end, m)


## The broken stem nests inside a rosette of short scales. Longer scales
## overlap along the axis, each with a narrow heel and a pale rolled lip.
static func _cone(k: Kit, m: Material, garden: Garden, size: float) -> void:
	var phase := size * 32.0
	var spread := 1.0 + 0.18 * sin(phase)
	var base := Vector3(0, 0.012, -0.044) * size
	var step := Vector3(0, -0.0009, 0.010) * size
	_nest(k, m, garden, base - step * 1.25, base + step * 10.3, 0.035 * size * spread, 0.14, 0.006)
	k.tint = Color("402519")
	k.tube([base - step * 0.92, base - step * 0.64, base, base + step * 2, base + step * 5, base + step * 8.2, base + step * 8.9],
		[0.0, 0.0026 * size, 0.005 * size, 0.012 * size, 0.009 * size, 0.003 * size, 0.0], Kit.HERE, m, false, 0, 6)
	for i in 8:
		var radius := (0.008 + 0.014 * sin(0.40 * i + 0.38)) * size * spread
		for j in 9:
			var twist := sin(phase + 2.17 * i + 4.71 * j + 0.52 * i * j)
			var ray := Vector3.RIGHT.rotated(Vector3.BACK, phase + j * TAU / 9 + 0.32 * i + 0.043 * twist)
			if ray.y < -0.72: continue
			var wear := cos(phase + 1.2 * i - 2.7 * j)
			var r := radius * (1.0 + 0.095 * twist)
			var half := ray.cross(Vector3.BACK) * (r * (0.38 + 0.035 * wear))
			# Stagger the belts and roll the edges back towards the core.
			# Each scale has one continuous crown, darker under its neighbours.
			var row := i + 0.23 * sin(phase + i * 0.83 + j * TAU / 9.0)
			var heel := base + step * (row - 0.42) + ray * (0.28 * r)
			var shoulder := base + step * (row + 0.43 + 0.21 * twist) + ray * (0.84 * r)
			var ridge := shoulder + ray * (0.112 * r) + step * 0.10
			var brow := shoulder + step * (0.52 + 0.09 * wear) + ray * (0.085 * r)
			var crest := brow + step * 0.13 + ray * (0.103 * r) + half * (0.13 * twist)
			var lip := brow + step * (0.43 - 0.10 * wear) - ray * (0.024 * r) + half * (0.16 * twist)
			var tip := lip + step * (0.13 + 0.12 * twist) + ray * (0.062 * r)
			var points := PackedVector3Array([
				heel - half * 0.39, heel, heel + half * 0.39,
				shoulder - half, ridge, shoulder + half,
				brow - half * 0.91, crest, brow + half * 0.91,
				lip - half * (0.55 + 0.13 * wear), tip, lip + half * (0.55 - 0.13 * wear)])
			var rows := 2 if wear > 0.93 else 3 # some tips have snapped off
			var buf: Kit.Buf = k._bufs[m]
			var start := buf.c.size()
			k.sheet(2, rows, func(u: float, v: float) -> Vector3:
				return points[roundi(v * rows) * 3 + roundi(u * 2)], Kit.HERE, m)
			var shade := Color("502d1d").lerp(Color("936446"), 0.46 + 0.24 * twist + 0.22 * cos(phase))
			var edge := shade.lerp(Color("c99e72"), 0.40 + 0.19 * wear)
			var colours := [shade.darkened(0.55), shade.darkened(0.36), shade, edge]
			for band in rows + 1:
				var tint: Color = colours[band]
				buf.c[start + band * 3] = tint.darkened(0.16 + 0.09 * twist)
				buf.c[start + band * 3 + 1] = tint.lightened(0.057)
				buf.c[start + band * 3 + 2] = tint.darkened(0.16 - 0.09 * twist)
	_needles(k, m, garden, phase)


## Loose needles stop at the drift beside each cone. Their thin tips sink
## into the crust even where the mesh bends away from the cone's tangent.
static func _needles(k: Kit, m: Material, garden: Garden, phase: float) -> void:
	var pose := k.frame
	k.frame = Kit.HERE
	for i in 5:
		var angle := phase + i * 2.42
		var drift := sin(phase * 1.7 + i * 4.1)
		var p := pose * (Vector3(cos(angle), 0.0, 1.48 * sin(angle)) * (0.052 + 0.015 * drift))
		# Wind turns the loose needles. A few come to rest crosswise.
		var axis := Vector3.BACK.rotated(Vector3.UP, angle * 0.77 + drift * 0.83)
		var side := Vector3.UP.cross(axis)
		k.tint = Color("3d542e").lerp(Color("926337"), 0.46 + 0.41 * sin(phase + i * 0.78))
		k.sheet(2, 2, func(u: float, v: float) -> Vector3:
			var bend := sin(PI * v)
			var across := (u - 0.5) * (0.00053 + 0.00115 * bend)
			var q := p + axis * ((v - 0.5) * (0.024 + 0.008 * drift)) + side * (across + bend * drift * 0.0016)
			q.y = garden.snow_level(q.x, q.z) + 0.00042 + bend * 0.0008 - absf(across) * 0.65 - v * 0.00063
			return q, Kit.HERE, m)
	k.frame = pose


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
		var p := post + ray * rng.randf_range(0.15, 0.35)
		var pose := Transform2D(-rng.randf() * TAU, p)
		var span := rng.randf_range(0.010, 0.014)
		var coat := Color("291f1c").lerp(Color("94613c"), rng.randf())
		_husk(k, m, garden, pose, span, coat, i)
	# The robin turns in towards the spill and shortens its last step.
	for i in 6:
		var t := (i + 0.14 * sin(1.95 * i)) / 5.0
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := post + Vector2(0.17 + 0.045 * sin(3.3 * t), 0.665 - 0.355 * t)
		var yaw := atan(0.42 * cos(3.3 * t))
		p += Vector2.RIGHT.rotated(yaw) * side * 0.015
		var foot := Transform2D(yaw + 0.13 * side, p)
		_bird_print(k._bufs[m], garden, foot, 0.82 + 0.17 * cos(i * 2.18))


## Half shells still joined at the blunt end. The torn edges curl inwards
## at different heights, exposing a sliver of the light lining.
static func _husk(k: Kit, m: Material, garden: Garden, pose: Transform2D, span: float, coat: Color, i: int) -> void:
	var buf: Kit.Buf = k._bufs[m]
	var width := span * (0.24 + 0.035 * cos(2.3 * i))
	var split := 0.12 + 0.11 * sin(i * 1.65)
	var lean := 0.29 * cos(i * 4.7)
	# A contact shadow just under the exposed shell. SeedSpill casts none.
	k.tint = Color("e7ecf4")
	k.sheet(2, 2, func(u: float, v: float) -> Vector3:
		var p := pose * Vector2((u - 0.5) * width * 3.6, (v - 0.5) * span * 1.45)
		var h := 0.00045 if u == 0.5 and v == 0.5 else -0.0003
		return Vector3(p.x, garden.snow_level(p.x, p.y) + h, p.y), Kit.HERE, m)
	buf.c[buf.c.size() - 5] = Color("788aa2")
	for side: float in [-1.0, 1.0]:
		k.tint = coat.darkened(0.32)
		var first := buf.v.size()
		k.sheet(2, 4, func(u: float, v: float) -> Vector3:
			var t := u if side > 0.0 else 1.0 - u
			var radius := width * (0.08 + (1.18 - 0.54 * v) * sin(PI * pow(v, 0.73)))
			var gap := split * v * 2.0
			var x := side * radius * (gap + t * (1.0 - 0.42 * gap))
			var p := pose * Vector2(x, span * (v - 0.5))
			var arch := 0.86 + side * lean - 0.73 * t * t - 0.28 * gap
			var h := radius * arch * (1.0 - t) + radius * 0.57 * sin(PI * t) - 0.00027
			return Vector3(p.x, garden.snow_level(p.x, p.y) + h, p.y), Kit.HERE, m)
		for row in 5:
			var j := first + row * 3
			var lining := 0.34 + 0.26 * sin(1.9 * i + side + row * 0.7)
			buf.c[j + (0 if side > 0 else 2)] = coat.lerp(Color("f2d099"), lining)
			buf.c[j + 1] = coat


## The outline of one side in millimetres, heel to middle claw. Each
## spoke pairs the compressed bed (xy) with the outside of the bank (zw).
## A single contour keeps snow ridges from crossing at the base of the toes.
static func _bird_print(buf: Kit.Buf, garden: Garden, foot: Transform2D, depth: float) -> void:
	var outline: Array[Vector4] = [
		Vector4(0, 5, 0, 8.5), Vector4(-1.8, 2, -4.7, 4), Vector4(-2.75, -0.6, -5.65, 0.9),
		Vector4(-7.9, -5.7, -10.5, -3.9), Vector4(-11.7, -10.8, -14.9, -10.8),
		Vector4(-11.4, -11.5, -12.4, -14.4), Vector4(-6.5, -8.1, -5.3, -11.3),
		Vector4(-1.3, -3.3, -3.65, -9.6), Vector4(-1.15, -10.8, -3.6, -12.6),
		Vector4(-0.7, -17, -3.4, -18.3), Vector4(0, -20.2, 0, -22.9)]
	var base := buf.v.size()
	var count := 2 * (outline.size() - 1)
	var snow := Color("e7ecf4")
	var shade := snow.lerp(Color("667e9e"), depth)
	_print_point(buf, garden, foot.origin, 0.00044, Vector3.UP, shade.darkened(0.12))
	for i in count:
		var q := outline[mini(i, count - i)]
		var scale := Vector2(-0.001 if i >= outline.size() else 0.001, 0.001)
		var bed := foot * (Vector2(q.x, q.y) * scale)
		var edge := foot * (Vector2(q.z, q.w) * scale)
		var outward := Vector3(edge.x - bed.x, 0.0, edge.y - bed.y).normalized()
		var lump := sin(i * 2.23 + foot.origin.y * 85.0)
		var rim := bed.lerp(edge, 0.5 + 0.09 * lump)
		var crest := 0.00065 + depth * (0.0011 + 0.00048 * lump)
		_print_point(buf, garden, bed, 0.0005, Vector3.UP - outward * 0.48, shade)
		_print_point(buf, garden, rim, crest, Vector3.UP + outward * 0.08, snow)
		_print_point(buf, garden, edge, -0.0006, Vector3.UP + outward * 0.28, snow)
		var j := base + 1 + i * 3
		var next := base + 1 + ((i + 1) % count) * 3
		buf.tri.append(Vector3(base, j, next))
		for r in 2:
			buf.tri.append(Vector3(j + r, j + r + 1, next + r + 1))
			buf.tri.append(Vector3(j + r, next + r + 1, next + r))


static func _print_point(buf: Kit.Buf, garden: Garden, p: Vector2, h: float, normal: Vector3, tint: Color) -> void:
	buf.v.append(Vector3(p.x, garden.snow_level(p.x, p.y) + h, p.y))
	buf.n.append(normal.normalized())
	buf.t.append(Vector4(1, 0, 0, 1))
	buf.uv.append(p)
	buf.c.append(tint)

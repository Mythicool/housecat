class_name LivingPlants
extends RefCounted
## Big plants of the living room: a monstera that takes a whole corner, a pothos that hangs from a shelf, a fern. `at` is the place the pot stands on.

static var _stalk: Material


## The round planting surface is sampled in the same space as the bits of
## bark and perlite, so no grains hover above the crown of the soil.
static func _soil(k: LivingKit, radius: float, level: float, chips: int) -> void:
	if k.known: return k.only("soil")
	var surface := func(p: Vector2) -> Vector3:
		var mound := maxf(0.0, 1.0 - p.length_squared())
		var ripple := 0.011 * sin(15.0 * p.x + 4.0 * p.y) * sin(13.0 * p.y)
		return Vector3(p.x * radius, level + radius * mound * (0.062 + ripple), p.y * radius)
	k.sheet(12, 12, func(u: float, v: float) -> Vector3:
		var x := 2.0 * u - 1.0
		var z := 2.0 * v - 1.0
		return surface.call(Vector2(x * sqrt(1.0 - 0.5 * z * z), z * sqrt(1.0 - 0.5 * x * x))),
		Kit.HERE, "soil", Vector2.ONE * radius * 2.0)
	for i in chips:
		var a := i * 2.39996
		var p: Vector3 = surface.call(Vector2(cos(a), sin(a)) * sqrt((i + 0.5) / chips) * 0.91)
		var flake := i % 4 != 1
		var r := (0.0048 if flake else 0.0025) * (1.0 + 0.25 * sin(11.6 * i))
		var xf := Transform3D(Basis(Vector3.UP, sin(a * 2.7) * 3.0), p)
		if flake: xf = xf.scaled_local(Vector3(1.55, 0.75, 0.76))
		k.tint = Color(1.52, 1.28, 1.10) if flake else Color(3.5, 3.9, 4.1)
		k.lathe([[r, -0.002], [r * 0.78, r * 0.44], [0, r]], xf, "soil", 0.0, 5)
	k.tint = Color.WHITE


## The two lighter planters have feet and rings of slip brushed on at the wheel.
## Each colour change follows the profile rings, leaving the glaze continuous.
static func _glaze(k: LivingKit, mat: Material, profile: Array, sides: int, bands: Dictionary) -> void:
	k.lathe(profile, Kit.HERE, mat, 0.0, sides)
	if k.known: return
	var buf: Kit.Buf = k._bufs[mat]
	var stride := sides + 1
	var first := buf.c.size() - stride * profile.size()
	for ring: int in bands:
		var ink: Color = bands[ring]
		for i in stride:
			var a := TAU * i / sides
			var fade := 0.048 * sin(7.0 * a + 0.10 * ring) + 0.019 * cos(17.0 * a)
			buf.c[first + ring * stride + i] = ink.lerp(Color.WHITE, 0.065 + fade)


## Shadow plates use the real edges and bends of the leaves. Inset each
## side a little to admit mottled light through the translucent blades.
static func _leaf_shade(k: LivingKit, leaf: Material, first: int, width: int, rows: Array, inset: float) -> void:
	var b: Kit.Buf = k._bufs[leaf]
	var v := PackedVector3Array()
	var tri := PackedVector3Array()
	for row: int in rows:
		var left := first + width * row
		var right := left + width - 1
		var c := v.size()
		v.append(b.v[left].lerp(b.v[right], inset))
		v.append(b.v[right].lerp(b.v[left], inset))
		if c > 0:
			tri.append(Vector3(c - 2, c - 1, c))
			tri.append(Vector3(c - 1, c + 1, c))
	k.ghost = true
	k.raw(leaf, Kit.HERE, v, PackedVector3Array(), PackedVector4Array(), PackedVector2Array(), tri)
	k.ghost = false


static func _planter(k: LivingKit) -> void:
	var glaze := Mats.of("glazed_ceramic", Color(0.86, 0.80, 0.70))
	k.lathe([[0, 0], [0.151, 0], [0.159, 0.001], [0.177, 0.007], [0.184, 0.017], [0.186, 0.025],
		[0.184, 0.028], [0.179, 0.028], [0.176, 0.025], [0.172, 0.016], [0.162, 0.009],
		[0.153, 0.008], [0, 0.008]], Kit.HERE, "terracotta", 0.0, 48)
	var slip := Color(0.35, 0.51, 0.52)
	var iron := Color(0.59, 0.41, 0.27)
	_glaze(k, glaze, [[0, 0.008], [0.113, 0.008], [0.117, 0.010], [0.118, 0.018],
		[0.123, 0.019], [0.129, 0.025], [0.134, 0.037], [0.136, 0.044], [0.137, 0.046],
		[0.141, 0.061], [0.1415, 0.062], [0.155, 0.130], [0.166, 0.215], [0.169, 0.248],
		[0.169, 0.250], [0.169, 0.254], [0.169, 0.256], [0.170, 0.262], [0.170, 0.263],
		[0.171, 0.276], [0.171, 0.278], [0.171, 0.283], [0.169, 0.286], [0.169, 0.289],
		[0.175, 0.292], [0.177, 0.298], [0.175, 0.303], [0.171, 0.306], [0.164, 0.306],
		[0.160, 0.302], [0.159, 0.296], [0.151, 0.262]], 56,
		{1: iron, 2: iron, 3: iron, 8: slip, 9: slip, 14: iron, 15: iron, 18: slip, 19: slip,
		22: iron, 23: iron, 29: Color(0.91, 0.85, 0.77), 31: Color(0.54, 0.42, 0.32)})
	_soil(k, 0.155, 0.268, 30)
	k.ghost = true
	k.lathe([[0, 0], [0.174, 0], [0.184, 0.025], [0.126, 0.025], [0.157, 0.15], [0.174, 0.302], [0, 0.302]], Kit.HERE, glaze, 0.0, 22)
	k.ghost = false


## Leaf stalks and aerial roots grow from the vine beside the stake.
static func _vine(y: float) -> Vector3:
	return Vector3(-0.003 + 0.008 * sin(17.0 * y), y, 0.025 + 0.008 * cos(y * 13.0))


## Growth bends along the window. Leave room for the curtain folds behind
## the pot, including where a broad blade curls back past its petiole.
static func _bend(p: Vector3, window: Vector3) -> Vector3:
	var depth := maxf(0.0, p.dot(window) - 0.036)
	return p - window * (depth * depth / (0.114 + depth))


static func monstera(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("Monstera")
	k.frame = at
	k.quiet = true
	_stalk = Mats.of("leaf", Color(0.95, 1.05, 0.75), 0.6)
	_planter(k)
	var bark := Mats.of("bark")
	k.tube([Vector3(0.02, 0.24, 0.03), Vector3(0.035, 1.18, 0.05)], 0.017, Kit.HERE, bark, false, 1, 12)
	var stem := []
	for i in 15: stem.append(_vine(0.265 + i * 0.04))
	k.tint = Color(1.02, 0.88, 0.66)
	k.tube(stem, 0.013, Kit.HERE, _stalk, false, 1, 8)
	k.ghost = true
	k.tube([Vector3(0.02, 0.263, 0.03), Vector3(0.035, 1.18, 0.05)], 0.017, Kit.HERE, bark, false, 0, 6)
	k.ghost = false
	for y: float in [0.32, 0.68]:
		var pole := Vector3(0.02, 0.24, 0.03).lerp(Vector3(0.035, 1.18, 0.05), (y - 0.24) / 0.94)
		var centre := _vine(y).lerp(pole, 0.55)
		var axis := (pole - _vine(y)).normalized()
		var long := pole.distance_to(_vine(y)) * 0.5 + 0.016
		var twine := []
		for j in 25:
			var a := j * PI / 6.0
			twine.append(centre + axis * long * cos(a) + axis.cross(Vector3.UP) * 0.021 * sin(a) + Vector3.UP * j * 0.00042)
		k.tint = Color(1.8, 1.65, 1.32)
		k.tube(twine, 0.0029, Kit.HERE, bark, false, 0, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# leaves: [turn in degrees, height of the tip of the stalk, reach, size]
	var window := at.basis.inverse() * Vector3.BACK
	var leaves := [[200.0, 1.30, 0.20, 0.33], [150.0, 1.16, 0.34, 0.36], [255.0, 1.08, 0.36, 0.35], [22.0, 1.22, 0.14, 0.27], [175.0, 0.92, 0.44, 0.38], [225.0, 0.82, 0.47, 0.36], [120.0, 0.88, 0.40, 0.33],
		[290.0, 0.86, 0.34, 0.30], [195.0, 0.69, 0.50, 0.34], [145.0, 0.76, 0.39, 0.30], [250.0, 0.55, 0.45, 0.30], [95.0, 1.02, 0.24, 0.27], [320.0, 1.10, 0.18, 0.25]]
	for l: Array in leaves:
		var yaw := deg_to_rad(l[0] + rng.randf_range(-8, 8))
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var h0 := lerpf(0.27, float(l[1]) * 0.72, rng.randf_range(0.35, 0.7))
		var foot := _vine(h0)
		var tip := Vector3(0.025, h0, 0.035) + out * float(l[2]) + Vector3(0, float(l[1]) - h0, 0)
		var knee := foot + out * float(l[2]) * 0.38 + Vector3(0, (float(l[1]) - h0) * 0.74, 0)
		var path := [foot, _bend(knee, window), _bend(tip, window)]
		k.tint = Color(0.82, 0.92, 0.70)
		k.tube(path, [0.0085, 0.0062, 0.0046], Kit.HERE, _stalk, true, 0, 6)
		k.ghost = true
		k.tube(path, [0.0075, 0.0056, 0.0042], Kit.HERE, _stalk, false, 0, 4)
		k.ghost = false
		_monstera_leaf(k, rng, tip, out, float(l[3]), rng.randf_range(0.55, 1.05))
	# Aerial roots curve down from nodes on the stem and enter the soil.
	for i in 5:
		var a := rng.randf() * TAU
		var y := rng.randf_range(0.40, 0.75)
		var foot := Vector3(cos(a) * 0.105, 0.266, sin(a) * 0.105)
		var bend := foot + Vector3.UP * (y - 0.30)
		k.tint = Color(1.56, 1.30, 1.05)
		k.tube([_vine(y), _vine(y).lerp(bend, 0.60), bend.lerp(foot, 0.18),
			bend.lerp(foot, 0.82) + Vector3(0.012, 0, -0.010), foot], [0.005, 0.0042, 0.0036, 0.0031, 0.0022], Kit.HERE, bark, true, 0, 5)
	k.quiet = false
	k.tint = Color.WHITE
	k.place(root)
	Kit.solid(root, Vector3(0.27, 0.27, 0.27), at * Kit.put(0, 0.135, 0), &"ceramic", Color(0.75, 0.70, 0.61))
	Kit.solid(root, Vector3(0.60, 0.62, 0.60), at * Kit.put(0, 0.95, 0), &"plant", Color(0.22, 0.34, 0.14), 0)      # only for the light: a cat walks through leaves


## Opposite edges share a boundary from the midrib to the split, except at
## an oval window on the older leaves. The last two lobes meet in a drip tip.
const REACH := [0.0, 0.095, 0.15, 0.218, 0.286, 0.335, 0.415, 0.64, 0.91, 1.0]


static func _split(cut: float, reach: float, mature: bool) -> float:
	if cut == 0.0: return 0.0
	var slit := smoothstep(0.80 - 0.42 * cut, 0.98, reach) * (0.15 + 0.095 * cut)
	if mature and cut > 0.66:
		var window := maxf(0.0, 1.0 - pow((reach - 0.219) / 0.114, 2.0))
		slit += sqrt(window) * (0.085 + 0.065 * cut)
	return slit


static func _monstera_leaf(k: LivingKit, rng: RandomNumberGenerator, tip: Vector3, out: Vector3, size: float, droop: float) -> void:
	var leaf := Mats.of("leaf", Color.WHITE, 0.42)
	if k.known: return k.only(leaf)
	var window := k.frame.basis.inverse() * Vector3.BACK
	var down := out * cos(droop) - Vector3.UP * sin(droop)
	var roll := rng.randf_range(-0.3, 0.3)
	var side := out.cross(Vector3.UP).rotated(down, roll)
	var up := side.cross(down)
	var fingers := 6 if size > 0.29 else 5
	var green := Color(0.84, 0.99, 0.82).lerp(Color(1.16, 1.23, 0.64), rng.randf() * 0.60)
	for s: float in [-1.0, 1.0]:
		var previous := 0.0
		for i in fingers:
			var cut := 0.0 if i == fingers - 1 else rng.randf_range(0.55, 0.9)
			var part := func(u: float, v: float) -> Vector3:
				var across := u if s > 0.0 else 1.0 - u
				var q: float = REACH[roundi(v * 9.0)]
				var lo := _split(previous, q, fingers == 6)
				var hi := _split(cut, q, fingers == 6)
				# The outer edge turns back sooner on either side of the rib.
				var corner := pow(absf(2.0 * across - 1.0), 2.2)
				var r := q - corner * smoothstep(0.6, 1.0, q) * 0.116
				# Keep the rib fair as the two sides narrow independently.
				var offset := lo * maxf(1.0 - 2.0 * across, 0.0) - hi * maxf(2.0 * across - 1.0, 0.0)
				var f := (i + across + offset) / fingers
				if i == fingers - 1: f -= 0.088 * r * r * across
				var w := 0.515 * pow(maxf(0.0, sin(PI * pow(0.024 + 0.976 * f, 0.62))), 0.78)
				var along := f + r * r * (0.43 * f - 0.22) * (1.0 - f)
				var curl := 0.102 * r * (1.0 - r) - 0.096 * r * r - 0.19 * f * f
				curl += 0.018 * sin(PI * across) * sin(PI * r)
				curl += r * r * (0.021 * sin(19.0 * f + 11.0 * roll + s) + 0.027 * s * (f - 0.4))
				return _bend(tip + (side * (s * w * r) + down * along + up * curl) * size, window)
			var tone := rng.randf_range(0.96, 1.04)
			k.tint = green * Color(tone, tone, tone)
			k.sheet(4, 9, part, Kit.HERE, leaf, Vector2(size / fingers, size * 0.52))
			var buf: Kit.Buf = k._bufs[leaf]
			var first := buf.c.size() - 50
			for j in 10:
				var mid := first + 5 * j + 2
				buf.c[mid] = k.tint.lerp(Color(1.35, 1.32, 0.82), 0.32 - j * 0.028)
			_leaf_shade(k, leaf, first, 5, [0, 3, 7, 9], 0.085)
			var rib := []
			for j in [0, 2, 4, 6, 7, 8]: rib.append((part.call(0.5, j / 9.0) as Vector3) - up * 0.00036)
			k.tint = Color(1.49, 1.42, 1.10)
			k.tube(rib, [0.0020, 0.0018, 0.0015, 0.0012, 0.0008, 0.0003], Kit.HERE, leaf, false, 0, 3)
			previous = cut
	var line := []
	for i in 9:
		var f := i / 8.0
		line.append(_bend(tip + (down * f - up * (0.19 * f * f)) * size, window))
	k.tint = Color(1.65, 1.54, 1.12)
	k.tube(line, [0.0043, 0.0038, 0.0035, 0.0032, 0.0028, 0.0022, 0.0016, 0.0010, 0.0003], Kit.HERE, leaf, false, 0, 5)
	k.tint = Color.WHITE


## Heart shaped leaves on long vines that hang over the edge of a shelf (towards -z).
static func pothos(root: Node3D, at: Transform3D, falls := [0.62, 0.85, 0.45, 0.70, 0.34]) -> void:
	var k := LivingKit.start("Pothos")
	k.frame = at
	var stalk := Mats.of("leaf", Color(1.0, 1.05, 0.7), 0.6)
	var glaze := Mats.of("glazed_ceramic", Color(0.55, 0.60, 0.62))
	k.quiet = true
	_glaze(k, glaze, [[0, 0], [0.045, 0], [0.049, 0.001], [0.050, 0.007], [0.055, 0.009],
		[0.058, 0.014], [0.066, 0.055], [0.069, 0.077], [0.069, 0.078], [0.069, 0.084],
		[0.069, 0.085], [0.070, 0.091], [0.069, 0.094], [0.071, 0.096], [0.073, 0.107],
		[0.073, 0.112], [0.070, 0.115], [0.065, 0.115], [0.063, 0.111], [0.063, 0.096]], 36,
		{2: Color(0.60, 0.46, 0.42), 3: Color(0.60, 0.46, 0.42), 8: Color(0.40, 0.63, 0.56),
		9: Color(0.40, 0.63, 0.56), 12: Color(0.47, 0.60, 0.61), 19: Color(0.47, 0.60, 0.61)})
	_soil(k, 0.065, 0.099, 10)
	k.ghost = true
	k.lathe([[0, 0], [0.052, 0], [0.072, 0.113], [0, 0.113]], Kit.HERE, glaze, 0.0, 14)
	k.ghost = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 16:                                    # leaves of the crown
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var r := rng.randf_range(0.03, 0.10) * (1.0 - 0.34 * smoothstep(0.42, 1.0, d.z))
		var p := d * r + Vector3(0, 0.105 + rng.randf_range(0.02, 0.10) * (1.2 - r * 6.0), 0)
		k.tint = Color(0.9, 1.0, 0.7)
		k.tube([d * 0.015 + Vector3(0, 0.10, 0), d * r * 0.5 + Vector3(0, p.y + 0.01, 0), p], 0.0013, Kit.HERE, stalk, true, 0, 4)
		_heart(k, rng, p, d, rng.randf_range(0.055, 0.085))
	for i in falls.size():
		var x := (i - (falls.size() - 1) * 0.5) * 0.034
		var line := [Vector3(x * 0.4, 0.10, -0.03), Vector3(x * 0.9, 0.125, -0.070), Vector3(x * 1.4, 0.095, -0.105)]
		var y := 0.09
		var p := Vector3(x * 1.5, y, -0.112)
		while p.y > 0.09 - falls[i]:
			p += Vector3(rng.randf_range(-0.014, 0.014), -rng.randf_range(0.045, 0.065), rng.randf_range(-0.008, 0.006))
			line.append(p)
		# Bow towards the room, clear of the shelf lip and moving turntable cover.
		# Scale the longest fall after the last generated internode, including overshoot.
		var stretch := minf(1.0, 0.68 / maxf(0.01, 0.09 - p.y))
		for j in range(3, line.size()):
			var joint: Vector3 = line[j]
			var drop := (0.09 - joint.y) * stretch
			joint.y = 0.09 - drop
			joint.z = minf(joint.z, -0.116) - 0.127 * smoothstep(0.0, 0.46, drop)
			line[j] = joint
		k.tint = Color(1.04, 1.12, 0.61)
		k.tube(line, 0.0021, Kit.HERE, stalk, true, 2, 5)
		for j in range(2, line.size()):
			var a := j * 2.4 + i
			var d := Vector3(cos(a) * 0.9, 0, -0.45 + 0.55 * sin(a)).normalized()
			var q: Vector3 = line[j] + d * 0.030 + Vector3(0, 0.012, 0)
			k.tint = Color(0.9, 0.98, 0.66)
			k.tube([line[j], line[j] + d * 0.010 + Vector3.UP * 0.010,
				line[j] + d * 0.020 + Vector3.UP * 0.014, q], [0.0016, 0.0012, 0.0011, 0.0010], Kit.HERE, stalk, false, 0, 4)
			_heart(k, rng, q, d, rng.randf_range(0.050, 0.082) * (1.0 - 0.35 * j / line.size()))
	k.quiet = false
	k.tint = Color.WHITE
	k.place(root)


## The two lobes turn back past the petiole. A small twist changes how
## each heart meets the light. Streaks of gold follow a few lateral veins.
const HEART := [0.0, 0.053, 0.19, 0.36, 0.56, 0.75, 0.91, 1.0]


static func _heart(k: LivingKit, rng: RandomNumberGenerator, at: Vector3, out: Vector3, size: float) -> void:
	if k.known: return k.only("leaf")
	var leaf := Mats.of("leaf")
	var droop := rng.randf_range(0.5, 1.2)
	var phase := (at.x + at.y + 1.7 * at.z) * 67.0
	var down := out * cos(droop) - Vector3.UP * sin(droop)
	var side := out.cross(Vector3.UP).rotated(down, 0.38 * sin(phase))
	var up := side.cross(down)
	var young := pow(rng.randf(), 2.5)
	var green := Color(0.76, 0.91, 0.90).lerp(Color(0.98, 1.0, 0.62), young)
	k.tint = green
	k.sheet(6, 7, func(u: float, v: float) -> Vector3:
		var s := 1.0 - 2.0 * u
		var f: float = HEART[roundi(7.0 * v)]
		var w := (0.21 + 0.31 * sin(PI * pow(f, 0.58))) * pow(1.01 - f, 0.72)
		var across := s * w + 0.069 * f * f * sin(phase)
		var along := f - sin(2.1 * absf(s)) * 0.16 * pow(1.0 - f, 3.0)
		var fold := w * (0.26 * absf(s) - 0.13 * s * s + 0.12 * s * sin(phase + f * 4.0))
		return at + (side * across + down * along + up * (fold - 0.17 * f * f)) * size,
		Kit.HERE, leaf, Vector2(size, size) * 1.95)
	var buf: Kit.Buf = k._bufs[leaf]
	var first := buf.v.size() - 56
	var gold := Color(1.0, 0.89, 0.32)
	for j in 8:
		for i in 7:
			var streak := sin(phase + 3.4 * j - absf(i - 3) * 1.2) + 0.48 * sin(2.0 * phase + i)
			var cream := smoothstep(0.66, 1.40, streak) * (0.32 + young * 0.65)
			if i == 3: cream = maxf(cream, 0.19 * (1.0 - j / 7.0))
			buf.c[first + j * 7 + i] = green.lerp(gold, cream)
	_leaf_shade(k, leaf, first, 7, [0, 2, 4, 7], 0.08)
	k.tint = Color(1.88, 1.62, 0.95)
	var rib := []
	for j in [0, 2, 4, 5, 6]: rib.append(buf.v[first + j * 7 + 3])
	k.tube(rib, [0.00072, 0.00054, 0.00033, 0.00022, 0.00012], k.frame.affine_inverse(), leaf, false, 0, 3)


static func fern(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("Fern")
	k.frame = at
	k.quiet = true
	_fern_pot(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var leaf := Mats.of("leaf", Color(1.15, 1.22, 0.70), 0.35)
	k.only(leaf)
	for i in 46:
		var a := i * 2.39996 + rng.randf_range(-0.2, 0.2)
		var inner := i / 46.0
		var out := Vector3(cos(a), 0, sin(a))
		var long := lerpf(0.30, 0.42, rng.randf()) * lerpf(0.65, 1.0, inner)
		var shade := rng.randf()
		if k.known: continue
		# Shorten growth toward the piano (-z) and wall (-x), keeping the long
		# arching fronds on the open sides. The newest fronds stand almost upright.
		var reach := out
		reach.z *= 1.0 - 0.52 * smoothstep(0.24, 0.90, -out.z)
		reach.x *= 1.0 - 0.50 * smoothstep(0.24, 0.90, -out.x)
		var side := reach.cross(Vector3.UP).normalized()
		var rise := lerpf(1.43, 0.68, inner) + 0.085 * sin(i * 4.7)
		var line := []
		var p := out * (0.012 + inner * 0.020) + Vector3.UP * 0.155
		line.append(p)
		for j in range(1, 11):
			var f := j * 0.10
			var bend := rise - f * f * lerpf(0.72, 2.35, inner)
			var sway := side * 0.078 * sin(a + f * 3.0)
			p += (reach * cos(bend) + Vector3.UP * sin(bend) + sway) * long * 0.10
			line.append(p)
		k.tint = Color(0.86, 0.91, 0.51)
		k.tube(line, [0.0019, 0.0017, 0.0015, 0.0014, 0.0012, 0.0011, 0.0010, 0.0009, 0.0008, 0.0007, 0.0005], Kit.HERE, leaf, false, 0, 3)
		k.tint = Color(1.08, 1.10, 0.60).lerp(Color(0.74, 0.93, 0.94), 0.68 * inner + 0.32 * shade)
		_frond(k, line, side, long, a, leaf)
	if not k.known:
		# Two young fiddleheads still unrolling above the darker canopy.
		for s: float in [-1.0, 1.0]:
			var across := Vector3(0.75, 0, -0.66) * s
			var crown := Vector3(0.018, 0.406 + 0.018 * s, 0.008) + across * 0.041
			var curl := [Vector3.UP * 0.158, crown * Vector3(0.65, 0.78, 0.65), crown]
			for j in range(1, 17):
				var angle := j * 0.51
				var r := 0.018 - j * 0.0009
				curl.append(crown + across * (0.018 - r * cos(angle)) + Vector3.UP * r * sin(angle))
			k.tint = Color(1.0, 1.0, 0.46)
			k.tube(curl, 0.0023, Kit.HERE, leaf, false, 1, 5)
	k.quiet = false
	k.tint = Color.WHITE
	k.place(root)
	Kit.solid(root, Vector3(0.18, 0.17, 0.18), at * Kit.put(0, 0.085, 0), &"ceramic")


## Each pinna has a shallow keel, a swept upper edge and a recurved tip.
## The last small spear closes over the end of each frond.
const PINNA := [
	Vector3(0.43, 0, 0.060), Vector3(0, 0, 0), Vector3(0.18, 0.43, 0.018),
	Vector3(0.43, 0.52, 0.018), Vector3(0.76, 0.34, -0.025), Vector3(1.0, 0.06, -0.095),
	Vector3(0.80, -0.25, -0.032), Vector3(0.48, -0.42, 0.008), Vector3(0.14, -0.34, 0.020)
]


static func _frond(k: LivingKit, line: Array, side: Vector3, length: float, phase: float, leaf: Material) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var shade := PackedVector3Array()
	var idx := PackedVector3Array()
	var pairs := roundi(7.0 + 25.0 * length)
	for i in pairs * 2 + 1:
		var end := i == pairs * 2
		var s := -1.0 if i % 2 == 0 else 1.0
		var j := floori(i * 0.5)
		var f := 0.925 if end else 0.155 + 0.834 * (j + 0.20 + s * 0.18) / float(pairs)
		var g := f * (line.size() - 1)
		var m := int(g)
		var p: Vector3 = (line[m] as Vector3).lerp(line[m + 1], g - m)
		var d := ((line[m + 1] as Vector3) - (line[m] as Vector3)).normalized()
		var twist := 0.38 * sin(phase * 2.0 + f * 3.2) + 0.10 * sin(phase + j * 4.2)
		var span := side.rotated(d, twist)
		var up := span.cross(d).normalized()
		var leaf_size := pow(sin(PI * pow(f, 0.80)), 0.70)
		var len := length * (0.165 + 0.016 * sin(j * 2.4 + s * phase)) * leaf_size
		var w := length * (0.027 + 0.027 * leaf_size)
		var way := (span * s + d * (0.28 + 0.55 * f) - up * 0.14).normalized()
		var across := (d - way * way.dot(d)).normalized() * s
		if end:
			len = 0.088 * length
			way = d
			across = up.cross(d).normalized()
		var face := way.cross(across).normalized()
		var base := v.size()
		for q: Vector3 in PINNA:
			var normal := (face + way * (0.38 * q.x - 0.08) + across * (0.51 * q.y)).normalized()
			var tangent := k.frame.basis * (way - normal * way.dot(normal)).normalized()
			v.append(p + way * (len * q.x) + across * (w * q.y) + face * (len * q.z))
			n.append(normal)
			t.append(Vector4(tangent.x, tangent.y, tangent.z, -1.0))
			uv.append(Vector2(q.x * len * 1.6 + f, q.y * w * 1.6 + phase * 0.03))
		for index in 8:
			tri.append(Vector3(base, base + 1 + index, base + 1 + (index + 1) % 8))
		# Two inset triangles per pinna keep breaks in the dappled shadow.
		var c := shade.size()
		for h in [1, 3, 5, 7]: shade.append(v[base + h].lerp(v[base], 0.07))
		idx.append(Vector3(c, c + 1, c + 2))
		idx.append(Vector3(c, c + 2, c + 3))
	k.raw(leaf, k.frame, v, n, t, uv, tri)
	var buf: Kit.Buf = k._bufs[leaf]
	for i in range(buf.c.size() - v.size(), buf.c.size(), 9):
		buf.c[i] = k.tint.lerp(Color(1.30, 1.32, 0.68), 0.29)
		buf.c[i + 5] = k.tint.lerp(Color(1.39, 1.30, 0.64), 0.38)
	k.ghost = true
	k.raw(leaf, k.frame, shade, PackedVector3Array(), PackedVector4Array(), PackedVector2Array(), idx)
	k.ghost = false


static func _fern_pot(k: LivingKit) -> void:
	# A separate drainage saucer rests on the crossed birch rails. The pot has a
	# wheel-cut foot, a rolled lip and two shallow throwing lines under the rim.
	k.tint = Color(0.77, 0.69, 0.62)
	k.lathe([[0, 0], [0.093, 0], [0.103, 0.003], [0.113, 0.016], [0.113, 0.020],
		[0.107, 0.020], [0.097, 0.008], [0, 0.008]], Kit.HERE, "terracotta", 0.001, 36)
	k.tint = Color.WHITE
	k.lathe([[0, 0.008], [0.074, 0.008], [0.081, 0.012], [0.081, 0.019], [0.084, 0.022],
		[0.104, 0.123], [0.103, 0.126], [0.105, 0.129], [0.106, 0.134], [0.105, 0.137],
		[0.107, 0.140], [0.108, 0.149], [0.115, 0.152], [0.118, 0.176], [0.117, 0.181],
		[0.113, 0.184], [0.106, 0.184], [0.102, 0.155], [0, 0.150]], Kit.HERE, "terracotta", 0.0007, 40)
	k.tint = Color(0.79, 0.66, 0.54)
	k.lathe([[0.115, 0.157], [0.1165, 0.157], [0.117, 0.160], [0.115, 0.160]], Kit.HERE, "terracotta", 0, 40)
	k.tint = Color.WHITE
	_soil(k, 0.104, 0.156, 15)
	k.ghost = true
	k.lathe([[0, 0], [0.102, 0], [0.112, 0.018], [0.083, 0.018], [0.117, 0.176], [0, 0.180]], Kit.HERE, "terracotta", 0.0, 18)
	k.ghost = false
	# Match LivingTables.stand. Bearing blocks on the lower diagonal bring both rails
	# level. End-grain dowels mark the joints on the outer faces of the uprights.
	var birch := Mats.of("birch", Color(0.92, 0.84, 0.74))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var along := Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO)
		var lower := i % 2 == 0
		if lower:
			var block := along * Kit.put(0.080, -0.013, 0)
			k.box(Vector3(0.087, 0.026, 0.020), block, birch, 0.001)
			k.ghost = true
			k.box(Vector3(0.087, 0.026, 0.020), block, birch, 0.0)
			k.ghost = false
		k.tint = Color(0.59, 0.49, 0.44)
		k.cylinder(0.0046, 0.003, along * Kit.put(0.146, -0.039 if lower else -0.013, 0, 0, 0, -90), birch, 0.0005)
		k.tint = Color.WHITE

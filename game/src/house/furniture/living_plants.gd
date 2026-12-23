class_name LivingPlants
extends RefCounted
## Big plants of the living room: a monstera that takes a whole corner, a pothos that hangs from a shelf, a fern. `at` is the place the pot stands on.

static var _stalk: Material


static func monstera(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("Monstera")
	k.frame = at
	_stalk = Mats.of("leaf", Color(0.95, 1.05, 0.75), 0.6)
	# a big glazed pot on a dish
	var glaze := Mats.of("glazed_ceramic", Color(0.86, 0.80, 0.70))
	k.lathe([[0.0, 0.0], [0.155, 0.0], [0.180, 0.012], [0.186, 0.024], [0.178, 0.024], [0.150, 0.008], [0.0, 0.008]], Kit.HERE, "terracotta", 0.002, 48)
	k.lathe([[0.0, 0.012], [0.112, 0.012], [0.122, 0.020], [0.158, 0.17], [0.172, 0.285], [0.176, 0.300], [0.166, 0.306], [0.158, 0.290], [0.150, 0.262], [0.0, 0.262]], Kit.HERE, glaze, 0.003, 52)
	k.sheet(20, 6, func(u: float, v: float) -> Vector3: return Vector3(cos(TAU * u) * v * 0.156, 0.268 + 0.012 * sin(u * 25.0) * v * (1.0 - v) + 0.010 * (1.0 - v), -sin(TAU * u) * v * 0.156), Kit.HERE, "soil", Vector2(0.95, 0.16))
	k.rod(Vector3(0.02, 0.24, 0.03), Vector3(0.035, 1.18, 0.05), 0.017, Mats.of("bark"), 2)      # moss pole
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# leaves: [turn in degrees, height of the tip of the stalk, reach, size]
	var leaves := [[200.0, 1.30, 0.20, 0.33], [150.0, 1.16, 0.34, 0.36], [255.0, 1.08, 0.36, 0.35], [40.0, 1.22, 0.14, 0.27], [175.0, 0.92, 0.44, 0.38], [225.0, 0.82, 0.47, 0.36], [120.0, 0.80, 0.40, 0.33],
		[290.0, 0.86, 0.34, 0.30], [195.0, 0.62, 0.50, 0.34], [145.0, 0.55, 0.46, 0.30], [250.0, 0.55, 0.45, 0.30], [85.0, 1.02, 0.24, 0.27], [320.0, 1.10, 0.18, 0.25]]
	for l: Array in leaves:
		var yaw := deg_to_rad(l[0] + rng.randf_range(-8, 8))
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var h0 := lerpf(0.27, float(l[1]) * 0.72, rng.randf_range(0.35, 0.7))
		var foot := Vector3(0.025, h0, 0.035)
		var tip: Vector3 = foot + out * float(l[2]) + Vector3(0, float(l[1]) - h0, 0)
		var knee := foot + out * float(l[2]) * 0.38 + Vector3(0, (float(l[1]) - h0) * 0.74, 0)
		k.tint = Color(0.82, 0.92, 0.70)
		k.tube([foot, knee, tip], [0.0085, 0.0062, 0.0046], Kit.HERE, _stalk, true, 0, 8)
		_monstera_leaf(k, rng, tip, out, float(l[3]), rng.randf_range(0.55, 1.05))
	# air roots
	for i in 5:
		var a := rng.randf() * TAU
		var y := rng.randf_range(0.40, 0.75)
		k.tint = Color(0.60, 0.47, 0.33)
		k.tube([Vector3(0.03, y, 0.04), Vector3(0.03 + cos(a) * 0.07, y - 0.05, 0.04 + sin(a) * 0.07), Vector3(cos(a) * 0.10, y - 0.20, sin(a) * 0.10), Vector3(cos(a) * 0.09, 0.27, sin(a) * 0.09)], 0.0035, Kit.HERE, _stalk, true, 0, 5)
	k.tint = Color.WHITE
	k.place(root)
	Kit.solid(root, Vector3(0.27, 0.27, 0.27), at * Kit.put(0, 0.135, 0), &"ceramic", Color(0.75, 0.70, 0.61))
	Kit.solid(root, Vector3(0.60, 0.62, 0.60), at * Kit.put(0, 0.95, 0), &"plant", Color(0.22, 0.34, 0.14), 0)      # only for the light: a cat walks through leaves


## A leaf of about `size` metres, hanging from the end of its stalk. Every half is made of fingers that grow together near the middle vein.
static func _monstera_leaf(k: LivingKit, rng: RandomNumberGenerator, tip: Vector3, out: Vector3, size: float, droop: float) -> void:
	var leaf := Mats.of("leaf", Color.WHITE, 0.42)
	if k.known: return k.only(leaf)
	var side := out.cross(Vector3.UP).normalized()
	var roll := rng.randf_range(-0.3, 0.3)
	# the leaf plane: `down` runs along the middle vein, `up` is its upper side
	var down := (out * cos(droop) - Vector3.UP * sin(droop)).normalized()
	var up := side.cross(down).normalized()
	side = side.rotated(down, roll)
	up = up.rotated(down, roll)
	var fingers := 6 if size > 0.29 else 5
	var green := Color(0.80, 0.95, 0.72).lerp(Color(1.05, 1.12, 0.62), rng.randf() * 0.5)
	for s: float in [-1.0, 1.0]:
		for i in fingers:
			var a := i / float(fingers)
			var b := (i + 1) / float(fingers)
			var cut := 0.0 if i == fingers - 1 else rng.randf_range(0.55, 0.9)         # how deep the slit to the next finger is
			var part := func(u: float, v: float) -> Vector3:
				# u: across the finger, v: from the middle vein to the edge of the leaf
				var narrow := 1.0 - 0.34 * smoothstep(0.42, 1.0, v) * (1.0 if cut > 0.0 else 0.4) * absf(u - 0.5) * 2.0
				var f := lerpf(a, b, 0.5 + (u - 0.5) * narrow)
				# outline of a heart: wide near the stalk, lobes reach back behind it
				var w := size * 0.56 * pow(sin(PI * pow(clamp(f * 0.93 + 0.055, 0.0, 1.0), 0.62)), 0.72)
				var along := (f * 1.02 - 0.02) * size
				var back := -size * 0.23 * v * v * (1.0 - f) * (1.0 - f)
				var fall := size * (0.10 * v * v + 0.20 * f * f)
				var fold := 0.10 * size * v * (1.0 - v)                                  # both halves rise a little from the middle vein
				var quilt := 0.012 * size * sin(PI * u) * sin(PI * clampf(v * 1.3, 0.0, 1.0))
				var end := 1.0 - (0.16 if cut > 0.0 else 0.05) * pow(absf(u - 0.5) * 2.0, 2.4) * smoothstep(0.55, 1.0, v)
				return tip + side * (s * w * v * end) + down * (along + back + 0.22 * size * v * v * f) + up * (fold - fall + quilt)
			k.tint = green * rng.randf_range(0.93, 1.06)
			k.tint.a = 1.0
			k.sheet(4, 7, part, Kit.HERE, leaf, Vector2(size / fingers, size * 0.56))
			var rib := []
			for j in 6: rib.append((part.call(0.5, j / 5.0 * 0.93) as Vector3) + up * 0.0008)
			k.tint = Color(1.45, 1.40, 1.05)
			k.tube(rib, [size * 0.0060, size * 0.0050, size * 0.0042, size * 0.0032, size * 0.0022, size * 0.0010], Kit.HERE, leaf, false, 0, 4)
	# middle vein
	k.tint = Color(1.6, 1.55, 1.2)
	var line := []
	for i in 7:
		var f := i / 6.0
		line.append(tip + down * ((f * 1.02 - 0.02) * size) + up * (-size * 0.20 * f * f + 0.0015))
	k.tube(line, [size * 0.012, size * 0.010, size * 0.009, size * 0.007, size * 0.006, size * 0.004, size * 0.002], Kit.HERE, leaf, false, 0, 5)
	k.tint = Color.WHITE


## Heart shaped leaves on long vines that hang over the edge of a shelf (towards -z).
static func pothos(root: Node3D, at: Transform3D, falls := [0.62, 0.85, 0.45, 0.70, 0.34]) -> void:
	var k := LivingKit.start("Pothos")
	k.frame = at
	var stalk := Mats.of("leaf", Color(1.0, 1.05, 0.7), 0.6)
	k.lathe([[0.0, 0.0], [0.050, 0.0], [0.054, 0.004], [0.070, 0.095], [0.073, 0.112], [0.067, 0.115], [0.064, 0.098], [0.0, 0.096]], Kit.HERE, Mats.of("glazed_ceramic", Color(0.55, 0.60, 0.62)), 0.002, 40)
	k.lathe([[0.066, 0.099], [0.03, 0.103], [0.0, 0.102]], Kit.HERE, "soil", 0.0, 24)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 16:                                    # leaves of the crown
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var r := rng.randf_range(0.03, 0.10)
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
		k.tint = Color(0.9, 0.98, 0.66)
		k.tube(line, 0.0021, Kit.HERE, stalk, true, 2, 5)
		for j in range(2, line.size()):
			var a := j * 2.4 + i
			var d := Vector3(cos(a) * 0.9, 0, -0.45 + 0.55 * sin(a)).normalized()
			var q: Vector3 = line[j] + d * 0.030 + Vector3(0, 0.012, 0)
			k.tint = Color(0.9, 0.98, 0.66)
			k.tube([line[j], line[j] + d * 0.015 + Vector3(0, 0.014, 0), q], 0.0011, Kit.HERE, stalk, true, 0, 4)
			_heart(k, rng, q, d, rng.randf_range(0.050, 0.082) * (1.0 - 0.35 * j / line.size()))
	k.tint = Color.WHITE
	k.place(root)


static func _heart(k: LivingKit, rng: RandomNumberGenerator, at: Vector3, out: Vector3, size: float) -> void:
	if k.known: return k.only("leaf")
	var droop := rng.randf_range(0.5, 1.2)
	var side := out.cross(Vector3.UP).normalized()
	var down := (out * cos(droop) - Vector3.UP * sin(droop)).normalized()
	var up := side.cross(down).normalized()
	var c := Color(0.95, 1.10, 0.72).lerp(Color(1.55, 1.60, 0.95), pow(rng.randf(), 2.5))        # some are nearly yellow
	k.tint = c
	k.sheet(6, 6, func(u: float, v: float) -> Vector3:
		var s := (u - 0.5) * 2.0
		var w := size * 0.46 * pow(sin(PI * pow(clampf(v * 0.97 + 0.03, 0.0, 1.0), 0.58)), 0.8)
		return at + side * (s * w) + down * (v * size - absf(s) * (1.0 - v) * size * 0.16) + up * (absf(s) * w * 0.28 - size * 0.18 * v * v), Kit.HERE, "leaf", Vector2(size, size))


static func fern(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("Fern")
	k.frame = at
	k.lathe([[0.0, 0.0], [0.080, 0.0], [0.085, 0.005], [0.108, 0.150], [0.116, 0.152], [0.118, 0.182], [0.106, 0.184], [0.102, 0.155], [0.0, 0.150]], Kit.HERE, "terracotta", 0.002, 44)
	k.lathe([[0.103, 0.156], [0.05, 0.161], [0.0, 0.160]], Kit.HERE, "soil", 0.0, 24)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var leaf := Mats.of("leaf", Color(1.15, 1.22, 0.70), 0.35)
	for i in 46:
		var a := i * 2.39996 + rng.randf_range(-0.2, 0.2)
		var inner := i / 46.0
		var out := Vector3(cos(a), 0, sin(a))
		var long := lerpf(0.30, 0.42, rng.randf()) * lerpf(0.65, 1.0, inner)
		var rise := lerpf(1.35, 0.62, inner)                     # inner fronds stand, outer ones hang over
		var side := out.cross(Vector3.UP).normalized()
		var line := []
		for j in 13:
			var f := j / 12.0
			var bend := rise - 2.0 * f * f * lerpf(0.5, 1.05, inner)
			var prev: Vector3 = line[-1] if j > 0 else out * 0.02 + Vector3(0, 0.155, 0)
			line.append(prev + (out * cos(bend) + Vector3.UP * sin(bend)) * (long / 12.0 if j > 0 else 0.0))
		k.tint = Color(0.80, 0.85, 0.45)
		k.tube(line, [0.0018, 0.0016, 0.0015, 0.0014, 0.0013, 0.0012, 0.0011, 0.0010, 0.0009, 0.0008, 0.0007, 0.0006, 0.0005], Kit.HERE, leaf, false, 0, 4)
		k.tint = Color(1.05, 1.18, 0.70).lerp(Color(0.80, 0.98, 0.60), rng.randf())
		var pairs := 27
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var t := PackedVector4Array()
		var uv := PackedVector2Array()
		var tri := PackedVector3Array()
		for j in pairs:
			var f := 0.10 + 0.90 * j / float(pairs - 1)
			var g := f * 12.0
			var m := mini(int(g), 11)
			var p: Vector3 = (line[m] as Vector3).lerp(line[m + 1], g - m)
			var d := ((line[m + 1] as Vector3) - (line[m] as Vector3)).normalized()
			var up := side.cross(d).normalized()
			var len := long * 0.235 * pow(sin(PI * pow(f * 0.94 + 0.04, 0.75)), 0.8)
			for s: float in [-1.0, 1.0]:
				var way := (side * s + d * 0.42 - up * 0.22).normalized()
				var w := long * 0.026
				var base := v.size()
				# a small leaf of four triangles, bent down at its end
				for q: Array in [[0.0, -0.8, 0.0], [0.0, 0.8, 0.0], [0.45, -1.0, 0.015], [0.45, 1.0, 0.015], [1.0, 0.1, -0.10]]:
					v.append(p + way * len * q[0] + d * w * q[1] * 0.5 + up * len * q[2])
					n.append((up + way * 0.3 * q[0]).normalized())
					t.append(Vector4(way.x, way.y, way.z, 1.0))
					uv.append(Vector2(q[0] * len, q[1] * w))
				tri.append_array([Vector3(base, base + 2, base + 1), Vector3(base + 1, base + 2, base + 3), Vector3(base + 2, base + 4, base + 3)])
		for j in t.size():
			var w: Vector3 = k.frame.basis * Vector3(t[j].x, t[j].y, t[j].z)
			t[j] = Vector4(w.x, w.y, w.z, 1.0)
		k.raw(leaf, k.frame, v, n, t, uv, tri)
	k.tint = Color.WHITE
	k.place(root)
	Kit.solid(root, Vector3(0.18, 0.17, 0.18), at * Kit.put(0, 0.085, 0), &"ceramic")

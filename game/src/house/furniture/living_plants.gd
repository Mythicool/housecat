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
		k.tube(line, [0.0019, 0.0017, 0.0015, 0.0014, 0.0012, 0.0011, 0.0010, 0.0009, 0.0008, 0.0007, 0.0005], Kit.HERE, leaf, false, 0, 4)
		k.tint = Color(1.0, 1.0, 0.57).lerp(Color(0.65, 0.83, 0.89), 0.68 * inner + 0.32 * shade)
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
	k.tint = Color.WHITE
	k.place(root)
	Kit.solid(root, Vector3(0.18, 0.17, 0.18), at * Kit.put(0, 0.085, 0), &"ceramic")


## From the leaflet's midrib to its six edge points. A raised crease and a curled tip
## catch light as the whole frond twists. Both banks face up around the same stalk.
const PINNA := [
	Vector3(0.43, 0, 0.050), Vector3(0, 0, 0), Vector3(0.23, 0.51, 0.015),
	Vector3(0.73, 0.37, -0.018), Vector3(1.0, 0.04, -0.085),
	Vector3(0.69, -0.40, -0.013), Vector3(0.19, -0.46, 0.009)
]


static func _frond(k: LivingKit, line: Array, side: Vector3, length: float, phase: float, leaf: Material) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var pairs := roundi(7.0 + 25.0 * length)
	for j in pairs:
		for s: float in [-1.0, 1.0]:
			var f := 0.155 + 0.834 * (j + 0.20 + s * 0.18) / float(pairs)
			var g := f * (line.size() - 1)
			var m := int(g)
			var p: Vector3 = (line[m] as Vector3).lerp(line[m + 1], g - m)
			var d := ((line[m + 1] as Vector3) - (line[m] as Vector3)).normalized()
			var twist := 0.38 * sin(phase * 2.0 + f * 3.2)
			var span := side.rotated(d, twist)
			var up := span.cross(d).normalized()
			var leaf_size := pow(sin(PI * pow(f, 0.80)), 0.70)
			var len := length * (0.165 + 0.016 * sin(j * 2.4 + s * phase)) * leaf_size
			var w := length * (0.033 + 0.024 * leaf_size)
			var way := (span * s + d * (0.28 + 0.55 * f) - up * 0.14).normalized()
			var across := (d - way * way.dot(d)).normalized() * s
			var face := way.cross(across).normalized()
			var base := v.size()
			for q: Vector3 in PINNA:
				var normal := (face + way * (0.32 * q.x - 0.08) + across * (0.36 * q.y)).normalized()
				var tangent := k.frame.basis * (way - normal * way.dot(normal)).normalized()
				v.append(p + way * (len * q.x) + across * (w * q.y) + face * (len * q.z))
				n.append(normal)
				t.append(Vector4(tangent.x, tangent.y, tangent.z, -1.0))
				uv.append(Vector2(q.x * len + f, q.y * w + phase * 0.03))
			for index in 6:
				tri.append(Vector3(base, base + 1 + index, base + 1 + (index + 1) % 6))
	k.raw(leaf, k.frame, v, n, t, uv, tri)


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
	k.lathe([[0.103, 0.156], [0.05, 0.161], [0.0, 0.160]], Kit.HERE, "soil", 0.0, 24)
	# Match LivingTables.stand. Bearing blocks on the lower diagonal bring both rails
	# level. End-grain dowels mark the joints on the outer faces of the uprights.
	var birch := Mats.of("birch", Color(0.92, 0.84, 0.74))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var along := Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO)
		var lower := i % 2 == 0
		if lower:
			k.box(Vector3(0.087, 0.026, 0.020), along * Kit.put(0.080, -0.013, 0), birch, 0.001)
		k.tint = Color(0.59, 0.49, 0.44)
		k.cylinder(0.0046, 0.003, along * Kit.put(0.146, -0.039 if lower else -0.013, 0, 0, 0, -90), birch, 0.0005)
		k.tint = Color.WHITE

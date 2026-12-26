class_name PropPlants
extends RefCounted
## Small plants for pots. s: size number of the pot (see PropWalls: the rim has a radius of s * 1.05, the soil lies at s * 1.55). The same mesh is the plant that lies on the floor when the pot is broken.

## One material for all leaves, the colour of each leaf is in its corners. A material for every shade would make 20 surfaces out of one plant.
static func _m(k: Kit, name: String, c := Color.WHITE) -> Material:
	k.tint = c
	return Mats.of(name)


static func grow(k: Kit, plant: String, s: float, o: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(plant) + int(s * 1000.0)
	var y := s * 1.55
	k.lathe([[0.0, s * 0.35], [s * 0.60, s * 0.36], [s * 0.86, y - 0.004], [s * 0.70, y + 0.002], [0.0, y + 0.004]], Kit.HERE, _m(k, "soil"), 0.0, 20)
	if plant.contains("cactus"): _cactus(k, s, y, r)
	elif plant.contains("succulent"): _rosette(k, s, y, r)
	elif plant.contains("ivy") or plant.contains("pothos"): _trail(k, s, y, r, o)
	elif plant.contains("fern"): _fern(k, y, r, float(o.get("spread", s * 3.4)), float(o.get("height", s * 5.0)) - y)
	elif plant in ["basil", "chives", "parsley"]: _herb(k, plant, s, y, r)
	else: _grass(k, s, y, r)
	k.tint = Color.WHITE


# One two-sided surface for the whole crown. Alpha selects the leaf or
# flower on the shader. All sizes and both states of the pot share it.
static var _green: ShaderMaterial


static func _foliage() -> ShaderMaterial:
	if not _green:
		_green = ShaderMaterial.new()
		_green.shader = preload("res://shaders/house/herb.gdshader")
	return _green


static func _cactus(k: Kit, s: float, y: float, r: RandomNumberGenerator) -> void:
	var skin := _foliage()
	var shift := k.shift
	k.shift = false
	var phase := r.randf_range(0.0, TAU)
	var twist := r.randf_range(-0.19, 0.19)
	var radius: Array[float] = [0.334, 0.408, 0.461, 0.492, 0.505, 0.511, 0.507, 0.499, 0.477, 0.423, 0.340, 0.205, 0.019]
	var rise: Array[float] = [0.0, 0.21, 0.43, 0.65, 0.87, 1.09, 1.30, 1.49, 1.67, 1.81, 1.93, 2.014, 2.052]
	# Four samples per rib. The spines start on the actual raised vertices
	# of the skin, including the rows curving over the shoulder.
	var flesh := func(u: float, v: float) -> Vector3:
		var row := roundi(v * 12.0)
		var a := TAU * u + phase + twist * v
		var w := radius[row] * (1.0 + 0.111 * cos(TAU * u * 10.0) + 0.023 * sin(3.0 * a + v))
		return Vector3(cos(a) * w * s, y + s * rise[row], sin(a) * w * s)
	k.tint = Color(Color("477455").lerp(Color("63865c"), r.randf()), 0.20)
	k.sheet(40, 12, flesh, Kit.HERE, skin)
	var bone := Mats.of("plastic")
	for i in 10:
		var u := i / 10.0
		for j: int in [1, 3, 5, 7, 9, 10]:
			var v := j / 12.0
			var a := TAU * u + phase + twist * v
			var lift := 0.10 + 0.85 * smoothstep(0.48, 0.95, v)
			var axis := Vector3(cos(a), lift, sin(a)).normalized()
			var across := Vector3.UP.cross(axis).normalized()
			var p: Vector3 = flesh.call(u, v)
			k.tint = Color("c5ac7a")
			k.lathe([[0.036 * s, -0.027 * s], [0, 0.034 * s]],
					Transform3D(Basis(Quaternion(Vector3.UP, axis)), p), bone, 0.0, 5)
			# A short fan from a single tawny pad. The younger spines
			# at the top stay clear of the flower.
			var turn := r.randf_range(-0.42, 0.42)
			for n in 3:
				var ray := across.rotated(axis, turn + n * TAU / 3.0)
				var aim := (axis * 0.87 + ray).normalized()
				var long := s * r.randf_range(0.085, 0.154) * (1.0 - 0.34 * v)
				k.tint = Color("e6c687") if n == 0 else Color("f0dfb2")
				k.lathe([[s * 0.009, 0], [0, long]],
						Transform3D(Basis(Quaternion(Vector3.UP, aim)), p + axis * (s * 0.009)), bone, 0.0, 3)
	_cactus_flower(k, skin, bone, s, y, phase)
	k.shift = shift


static func _cactus_flower(k: Kit, skin: Material, bone: Material, s: float, y: float, phase: float) -> void:
	var centre := Vector3.UP * (y + 2.013 * s)
	for ring in 2:
		var count := 8 if ring == 0 else 5
		for i in count:
			var a := phase + TAU * i / count + 0.42 * ring
			var out := Vector3(cos(a), 0, sin(a))
			var across := Vector3.UP.cross(out)
			var reach := 0.231 - 0.098 * ring + 0.018 * sin(a * 3.0)
			var lift := 0.109 + 0.077 * ring + 0.014 * cos(a * 4.0)
			k.tint = Color(Color("b6334e").lerp(Color("ed655d"), 0.33 + 0.31 * ring + 0.25 * sin(a)), 0.05)
			var petal := func(u: float, v: float) -> Vector3:
				var side := u * 2.0 - 1.0
				var w := (0.080 - 0.024 * ring) * sin(PI * (0.09 + 0.88 * v))
				var lip := lift * v + 0.020 * sin(PI * v) + w * (0.18 * absf(side) + 0.11 * side)
				return centre + s * (out * (reach * v) + across * (w * side + 0.018 * v) + Vector3.UP * lip)
			k.sheet(2, 4, petal, Kit.HERE, skin)
	k.tint = Color("862b3c")
	k.lathe([[0.049 * s, 0], [0.052 * s, s * 0.121]], centre, bone, 0.0, 8)
	k.tint = Color("d68e33")
	k.lathe([[0.052 * s, s * 0.121], [0, s * 0.157]], centre, bone, 0.0, 8)
	k.tint = Color("ffdb75")
	for i in 6:
		var a := TAU * i / 6.0
		k.lathe([[s * 0.015, 0], [0, s * 0.047]], centre + Vector3(0.034 * cos(a), 0.121, 0.034 * sin(a)) * s, bone, 0.0, 4)


static func _leaf(k: Kit, at: Transform3D, long: float, wide: float, droop: float, color: Color, mat := "leaf") -> void:
	k.sheet(3, 6, func(u: float, v: float) -> Vector3:
		var side := (u - 0.5) * 2.0
		var w := wide * 0.5 * pow(sin(PI * clampf(v * 0.90 + 0.07, 0.0, 1.0)), 0.75)
		return Vector3(side * w, absf(side) * w * 0.28 - droop * v * v * long, -v * long), at, _m(k, mat, color), Vector2(wide, long))


static func _rosette(k: Kit, s: float, y: float, r: RandomNumberGenerator) -> void:
	for ring in 4:
		var n: int = [9, 8, 6, 4][ring]
		for i in n:
			var a := 360.0 * i / n + ring * 23.0
			var tilt := [12.0, 32.0, 52.0, 72.0][ring] as float
			_leaf(k, Kit.put(0, y + 0.004 + ring * s * 0.13, 0, a + r.randf_range(-5, 5)) * Kit.put(0, 0, -s * 0.06, 0, tilt), s * (0.95 - ring * 0.16), s * 0.42, -0.25, Color(0.60 + ring * 0.05, 0.86, 0.72))


static func _trail(k: Kit, s: float, y: float, r: RandomNumberGenerator, o: Dictionary) -> void:
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var fall := s * r.randf_range(0.8, 2.4)
		var pts := [Vector3(0, y, 0) + d * s * 0.3, Vector3(0, y + s * 0.9, 0) + d * s * 0.8, Vector3(0, y + s * 0.5, 0) + d * s * 1.45, Vector3(0, maxf(y - fall, 0.012), 0) + d * s * 1.75]
		k.tube(pts, [0.0012, 0.0008], Kit.HERE, _m(k, "leaf", Color(0.55, 0.62, 0.40)), true, 0, 4)
		for j in 7:
			var q: Vector3 = (pts[1] as Vector3).lerp(pts[2], j / 3.0) if j < 3 else (pts[2] as Vector3).lerp(pts[3], (j - 3) / 3.0)
			_leaf(k, Kit.put(q.x, q.y, q.z, rad_to_deg(-a) - 90.0 + r.randf_range(-70, 70), r.randf_range(-35, 25)), s * r.randf_range(0.42, 0.62), s * 0.44, 0.3, Color(0.75, 0.95, 0.66).lerp(Color(0.92, 0.98, 0.80), r.randf() * 0.5))


static func _fern(k: Kit, y: float, r: RandomNumberGenerator, spread: float, high: float) -> void:
	for i in 22:
		var a := i * 2.39996
		var d := Vector3(cos(a), 0, sin(a))
		var far := spread * r.randf_range(0.55, 1.0)
		var up := high * r.randf_range(0.55, 1.0) * (1.15 - 0.6 * far / spread)
		var p := func(t: float) -> Vector3: return Vector3(0, y, 0) + d * far * (t * 0.55 + t * t * 0.45) + Vector3(0, up * (1.9 * t - 1.35 * t * t), 0)
		var pts := []
		for j in 7: pts.append(p.call(j / 6.0))
		k.tube(pts, [0.0017, 0.0005], Kit.HERE, _m(k, "leaf", Color(0.45, 0.55, 0.30)), true, 0, 4)
		var n := int(clampf(far / 0.016, 8, 22))
		for j in range(2, n):
			var t := float(j) / n
			var q: Vector3 = p.call(t)
			var w := 0.050 * sin(PI * pow(t, 0.7)) + 0.010
			for side: float in [-1.0, 1.0]:
				_leaf(k, Kit.put(q.x, q.y, q.z, rad_to_deg(-a) - 90.0 + side * 74.0, -14.0), w * minf(spread / 0.3 + 0.25, 1.2), 0.013, 0.25, Color(0.70, 0.95, 0.52).lerp(Color(0.85, 1.0, 0.62), t))


static func _herb(k: Kit, plant: String, s: float, y: float, r: RandomNumberGenerator) -> void:
	var green := _foliage()
	var shift := k.shift
	k.shift = false
	if plant == "chives": _chives(k, green, s, y, r)
	elif plant == "parsley": _parsley(k, green, s, y, r)
	else: _basil(k, green, s, y, r)
	k.shift = shift


## Rewrap the tube from metres to a single blade. Keep the join on
## the stem behind the first row of leaf vertices, even on a broken pot.
static func _stalk(k: Kit, green: Material, pts: Array, radii: Array, hue: Color, sides: int) -> void:
	k.tint = hue
	k.tube(pts, radii, Kit.HERE, green, false, 0, sides)
	var buf: Kit.Buf = k._bufs[green]
	var size := buf.uv[-1]
	for i in range(buf.uv.size() - pts.size() * (sides + 1), buf.uv.size()):
		var q := buf.uv[i] / size
		buf.uv[i] = Vector2(q.y, q.x)


## Groups of tubular leaves rise from a shared bulb. Snipped leaves
## have a small open rim, while the longest ones arch out over the pot.
static func _chives(k: Kit, green: Material, s: float, y: float, r: RandomNumberGenerator) -> void:
	for i in 13:
		var a := 2.39996 * i + r.randf_range(-0.14, 0.14)
		var outward := Vector3(cos(a), 0, sin(a))
		var root := Vector3.UP * y + outward * (s * 0.63 * sqrt(i / 12.0))
		for j in 4:
			var d := outward.rotated(Vector3.UP, (j - 1.5) * 0.70 + r.randf_range(-0.24, 0.24))
			var toe := root + d * (s * 0.060)
			var clipped := (i * 4 + j) % 9 == 3
			var high := s * (r.randf_range(1.47, 2.10) if clipped else r.randf_range(2.10, 3.40))
			var lean := s * (r.randf_range(0.23, 0.60) if clipped else r.randf_range(0.31, 1.02))
			var bow := Vector3.UP.cross(d) * (s * r.randf_range(-0.18, 0.18))
			var points := [toe, toe + Vector3.UP * high * 0.30 + d * lean * 0.063 + bow * 0.06,
					toe + Vector3.UP * high * 0.56 + d * lean * 0.25 + bow * 0.30,
					toe + Vector3.UP * high * 0.80 + d * lean * 0.56 + bow * 0.66,
					toe + Vector3.UP * high + d * lean + bow]
			var w := s * r.randf_range(0.022, 0.030)
			var hue := Color("417940").lerp(Color("7eac53"), r.randf())
			var sides := 4 if clipped or w > s * 0.026 else 3
			_stalk(k, green, points, [w, w * 0.97, w * 0.85, w * 0.72, w * (0.69 if clipped else 0.20)], Color(hue, 0.60), sides)


## Paired leaves rotate a quarter turn at each swollen node. Anchor
## the petioles to the same points that the bent main stalk passes through.
static func _basil(k: Kit, green: Material, s: float, y: float, r: RandomNumberGenerator) -> void:
	var stem := Color(Color("71a044"), 0.40)
	for i in 10:
		var a := i * 2.39996 + r.randf_range(-0.13, 0.13)
		var d := Vector3(cos(a), 0, sin(a))
		var radius := sqrt(i / 9.0)
		var high := s * (2.52 - 0.71 * radius + r.randf_range(-0.15, 0.15))
		var foot := Vector3.UP * y + d * (s * 0.41 * radius)
		var reach := d * s * (0.09 + 0.39 * radius)
		var bend := Vector3.UP.cross(d) * s * r.randf_range(-0.12, 0.12)
		var stalk := [foot, foot + reach * 0.22 + Vector3.UP * high * 0.40,
				foot + reach * 0.64 + Vector3.UP * high * 0.72 + bend,
				foot + reach + Vector3.UP * high + bend * 0.65]
		_stalk(k, green, stalk, [s * 0.038, s * 0.033, s * 0.025, s * 0.016], stem, 4)
		var offset := r.randf_range(-0.75, 0.75)
		for j in 3:
			var node: Vector3 = stalk[j + 1]
			for side: float in [-1.0, 1.0]:
				var out := d.rotated(Vector3.UP, offset + j * 0.5 * PI + r.randf_range(-0.10, 0.10)) * side
				var start := node + (out + Vector3.UP * (0.46 + j * 0.17)) * (s * (0.107 - 0.018 * j))
				_stalk(k, green, [node, start], [s * 0.018, s * 0.012], stem, 3)
				var long := s * (0.79 - 0.12 * j) * r.randf_range(0.89, 1.08)
				var lift := -0.26 + j * 0.29 + r.randf_range(-0.11, 0.11)
				var hue := Color("427837").lerp(Color("8bb844"), j * 0.21 + r.randf_range(0.04, 0.54))
				k.tint = Color(hue, 1.0)
				_basil_leaf(k, green, start, out, long, lift, r.randf_range(-1.0, 1.0))


static func _basil_leaf(k: Kit, green: Material, start: Vector3, out: Vector3, long: float, lift: float, curl: float) -> void:
	var across := Vector3.UP.cross(out)
	var blade := func(u: float, v: float) -> Vector3:
		var side := 2.0 * u - 1.0
		var t := lerpf(v, 0.5 - 0.5 * cos(PI * v), 0.48)
		var bowl := sin(PI * (0.013 + 0.976 * t))
		var w := 0.385 * pow(bowl, 0.72) * (1.17 - 0.38 * t)
		var rib := 0.189 * sin(PI * t) + t * lift
		var rim := (0.22 - 0.46 * t + 0.087 * sin(9.0 * t + curl)) * side * side + curl * side * (t - 0.23) * 0.62
		var x := w * side * (1.0 + 0.07 * side * sin(t * 5.0 + curl)) + curl * t * t * 0.12
		return start + long * (out * t + across * x + Vector3.UP * (rib + w * rim))
	k.sheet(4, 5, blade, Kit.HERE, green)


## Three toothed leaflets on each branching stalk, with younger side
## sprays halfway up the more established stems.
static func _parsley(k: Kit, green: Material, s: float, y: float, r: RandomNumberGenerator) -> void:
	var stem := Color(Color("669340"), 0.40)
	for i in 16:
		var a := i * 2.39996 + r.randf_range(-0.22, 0.22)
		var outward := Vector3(cos(a), 0, sin(a))
		var radius := sqrt(i / 15.0)
		var high := s * (2.51 - 1.03 * radius + r.randf_range(-0.19, 0.17))
		var root := Vector3.UP * y + outward * (s * 0.48 * radius)
		var spread := outward * s * (0.073 + 0.39 * radius)
		var elbow := root + spread * 0.30 + Vector3.UP * high * 0.54
		var top := root + spread + Vector3.UP * high
		_stalk(k, green, [root, elbow, top], [s * 0.029, s * 0.023, s * 0.012], stem, 4)
		var d := outward.rotated(Vector3.UP, r.randf_range(-0.67, 0.67))
		_parsley_spray(k, green, top, d, s, r)
		if i % 4 == 1:
			var side := d.rotated(Vector3.UP, 1.53)
			var branch := elbow + (side * 0.38 + Vector3.UP * 0.43) * s
			_stalk(k, green, [elbow, branch], [s * 0.018, s * 0.012], stem, 3)
			_parsley_spray(k, green, branch, side, s * 0.85, r)


static func _parsley_spray(k: Kit, green: Material, at: Vector3, d: Vector3, s: float, r: RandomNumberGenerator) -> void:
	var hue := Color("326934").lerp(Color("79a548"), r.randf())
	var margin: Array[float] = [0.045, 0.45, 0.80, 0.55, 0.86, 0.97, 0.59, 0.67, 0.42, 0.022]
	for j in range(-1, 2):
		var out := d.rotated(Vector3.UP, j * 1.10 + r.randf_range(-0.08, 0.08))
		var across := Vector3.UP.cross(out)
		var start := at + (out + Vector3.UP * 0.58) * (s * (0.147 if j == 0 else 0.104))
		_stalk(k, green, [at, start], [s * 0.014, s * 0.009], Color(hue.lightened(0.10), 0.40), 3)
		var long := s * (0.54 if j == 0 else 0.43) * r.randf_range(0.88, 1.07)
		var roll := r.randf_range(-0.54, 0.54)
		var lift := r.randf_range(-0.17, 0.33)
		k.tint = Color(hue.lightened(r.randf_range(0.0, 0.046)), 0.80)
		var blade := func(u: float, v: float) -> Vector3:
			var side := 2.0 * u - 1.0
			var wide := margin[roundi(9.0 * v)]
			var x := side * wide * (0.39 + 0.054 * sin(13.0 * v + side + roll * 5.0))
			var rib := 0.165 * sin(PI * v) + lift * v
			var curl := x * roll + absf(x) * (0.12 + 0.16 * sin(11.0 * v))
			return start + long * (out * (v + absf(x) * 0.12) + across * x + Vector3.UP * (rib + curl))
		k.sheet(2, 9, blade, Kit.HERE, green)


static func _grass(k: Kit, s: float, y: float, r: RandomNumberGenerator) -> void:
	for i in 26: _leaf(k, Kit.put(0, y, 0, i * 137.5) * Kit.put(0, 0.004, 0, 0, 74.0 - i * 1.9), s * r.randf_range(2.2, 3.3), s * 0.34, 0.75, Color(0.8, 1.0, 0.65))

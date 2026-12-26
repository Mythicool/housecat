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
	elif plant.contains("succulent") or plant == "aloe":
		_rosette(k, s, y, r, plant == "aloe")
	elif plant.contains("ivy") or plant.contains("pothos"):
		_trail(k, s, y, r, plant.contains("pothos"))
	elif plant.contains("fern"):
		var spread := float(o.get("spread", s * 3.4))
		var height := float(o.get("height", s * 5.0))
		# A shattered pot supplies these two fallback dimensions even
		# when the original shelf fern grew to the scale of its pot.
		var shelf := (plant == "small fern" and is_equal_approx(s, 0.032)) or (plant == "fern" and is_equal_approx(s, 0.060))
		if shelf and is_equal_approx(spread, 0.15) and is_equal_approx(height, 0.25):
			spread = s * 3.4
			height = s * 5.0
		_fern(k, s, y, r, spread, height - y)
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


# A single material per plant, with each species identified in the
# vertex alpha. Both faces of a fleshy blade use the same 0..1 UVs.
static var _indoor: ShaderMaterial


static func _houseplant() -> ShaderMaterial:
	if not _indoor:
		_indoor = ShaderMaterial.new()
		_indoor.shader = preload("res://shaders/house/houseplant.gdshader")
	return _indoor


static func _rosette(k: Kit, s: float, y: float, r: RandomNumberGenerator, aloe: bool) -> void:
	var green := _houseplant()
	var shift := k.shift
	k.shift = false
	var count := 16 if aloe else 24
	var phase := r.randf_range(0.0, TAU)
	# A short central stem supports the inner leaves well above the soil.
	k.tint = Color(Color("567641"), 0.05)
	k.lathe([[s * 0.18, y], [s * 0.134, y + s * 0.23], [s * 0.080, y + s * 0.32],
			[0, y + s * 0.35]], Kit.HERE, green, 0.0, 8)
	for i in count:
		var bud := i / float(count - 1)
		var a := i * 2.39996 + phase + r.randf_range(-0.08, 0.08)
		var d := Vector3(cos(a), 0, sin(a))
		var root := Vector3.UP * (y + s * (0.035 + 0.245 * bud)) + d * s * (0.105 - 0.059 * bud)
		var scale := r.randf_range(0.92, 1.06)
		var roll := r.randf_range(-0.36, 0.36)
		var reach := (0.861 - 0.72 * pow(bud, 1.20)) * scale
		var rise := (0.48 + 0.29 * bud) * scale
		var arch := -0.018 - 0.066 * bud
		var width := (0.263 - 0.15 * bud * bud) * scale
		var colour := Color("456a5b").lerp(Color("91ada0"), 0.25 + 0.45 * bud + r.randf_range(-0.09, 0.16))
		if aloe:
			reach = (2.38 * pow(1.0 - bud, 1.16) + 0.138) * scale
			rise = (0.71 + 1.74 * bud) * scale
			arch = 0.51 * (1.0 - bud)
			width = (0.25 - 0.09 * bud) * scale
			colour = Color("305c45").lerp(Color("89ae61"), 0.14 + 0.56 * bud + r.randf_range(-0.07, 0.18))
		k.tint = Color(colour, 1.0 if aloe else 0.80)
		_fleshy_leaf(k, green, root, d, reach * s, rise * s, arch * s, width * s, roll, aloe)
	k.shift = shift


## A scooped, tapering spear for aloe and a convex spoon for echeveria.
## Both faces meet at the edges and turn with the same curved midrib.
static func _fleshy_leaf(k: Kit, green: Material, root: Vector3, d: Vector3, reach: float,
		rise: float, arch: float, width: float, roll: float, aloe: bool) -> void:
	var side := Vector3.UP.cross(d)
	var bend := 0.72 if aloe else -0.12
	# Reserve finer sections for the outer spears that arch over the rim.
	var steps := 4
	if aloe: steps = 8 if reach > rise else 5
	for face: float in [1.0, -1.0]:
		var blade := func(u: float, v: float) -> Vector3:
			var q := face * (2.0 * u - 1.0)
			var t := v * (1.0 - bend + bend * v)
			var h := rise * v + arch * sin(PI * v)
			var vein := d * reach * (1.0 - bend + 2.0 * bend * v) + Vector3.UP * (rise + PI * arch * cos(PI * v))
			var across := side.rotated(vein.normalized(), v * roll)
			var normal := vein.cross(across).normalized()
			var w := width * pow(sin(PI * (0.056 + 0.943 * pow(v, 1.36))), 0.58)
			if aloe: w = width * (0.012 + 0.83 * pow(1.0 - v, 0.66) + 0.21 * sin(PI * v))
			var turn := width * roll * v * v
			var cup := 0.31 * q * q if aloe else 0.11 * q * q
			var thick := sqrt(1.0 - q * q) * sin(PI * v) * (0.215 if aloe else 0.40)
			return root + d * (t * reach) + Vector3.UP * h + side * turn + across * (q * w) + normal * (w * (cup + face * thick))
		k.sheet(4, steps, blade, Kit.HERE, green)


## The descending runners turn over the rim. Use the points on the
## runner itself for the petioles, so even the hanging tips stay attached.
static func _trail(k: Kit, s: float, y: float, r: RandomNumberGenerator, pothos: bool) -> void:
	var green := _houseplant()
	var shift := k.shift
	k.shift = false
	var stem := Color(Color("637840") if pothos else Color("6a6838"), 0.05)
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-0.16, 0.16)
		var d := Vector3(cos(a), 0, sin(a))
		var across := Vector3.UP.cross(d)
		var bend := across * s * r.randf_range(-0.41, 0.41)
		var rise := r.randf_range(0.70, 1.03)
		var out := r.randf_range(1.35, 1.66)
		var low := r.randf_range(0.34, 1.21) if i % 3 != 0 else r.randf_range(0.96, 1.53)
		var pts := [d * s * 0.21 + Vector3.UP * y]
		var radii := [s * 0.029]
		for j in range(1, 9):
			var t := j / 8.0
			var fall := smoothstep(0.42, 1.0, t)
			var h := rise * sin(PI * t) + (low - 1.55) * fall
			var reach := 0.21 + (out - 0.21) * sin(t * PI * 0.50)
			pts.append(d * reach * s + Vector3.UP * (y + s * h) + bend * sin(t * 4.6))
			radii.append(s * lerpf(0.028, 0.012, t))
		_stalk(k, green, pts, radii, stem, 4)
		for j: int in [2, 3, 4, 5, 7, 8]:
			var node: Vector3 = pts[j]
			var side := 1.0 if (i + j + int(j > 5)) % 2 == 0 else -1.0
			var angle := side * r.randf_range(0.52, 1.23)
			if j == 2: angle *= 2.53
			var aim := d.rotated(Vector3.UP, angle)
			var long := s * r.randf_range(0.58, 0.75) * (1.0 if pothos else 0.88)
			var start := node + s * (aim * 0.150 + Vector3.UP * (0.19 if j < 5 else 0.069))
			# The last petiole follows the descending runner into the tip leaf.
			if j == 8: start = node + s * (aim * 0.095 + Vector3.DOWN * 0.104)
			_stalk(k, green, [node, start], [s * 0.016, s * 0.009], stem, 3)
			var lift := r.randf_range(-0.27, 0.10) if j < 5 else r.randf_range(-0.91, -0.42)
			lift = maxf(lift, (0.005 - start.y) / long)
			var hue := Color("3d692f").lerp(Color("7b9e45"), r.randf())
			if not pothos: hue = Color("264734").lerp(Color("578459"), r.randf())
			k.tint = Color(hue, 0.20 if pothos else 0.40)
			_vine_leaf(k, green, start, aim, long, lift, r.randf_range(-0.36, 0.36), pothos)
	k.shift = shift


## The heart-shaped pothos extends either side of its stalk. Ivy has
## a pair of basal lobes and two longer shoulders pointing outwards.
static func _vine_leaf(k: Kit, green: Material, start: Vector3, aim: Vector3, long: float,
		lift: float, roll: float, pothos: bool) -> void:
	var mid := aim * sqrt(1.0 - lift * lift) + Vector3.UP * lift
	var across := Vector3.UP.cross(aim).rotated(mid, roll)
	var normal := mid.cross(across)
	var width: Array[float] = [0.16, 0.354, 0.395, 0.302, 0.463, 0.244, 0.144, 0.012]
	if pothos: width = [0.23, 0.38, 0.408, 0.38, 0.30, 0.18, 0.014]
	var steps := width.size() - 1
	var blade := func(u: float, v: float) -> Vector3:
		var side := u * 2.0 - 1.0
		var x := side * width[roundi(v * steps)]
		var notch := -0.12 * (1.0 - smoothstep(0.0, 0.37, v)) * sin(2.30 * absf(side))
		if not pothos:
			x *= 1.0 + side * roll * cos(8.0 * v) * 0.23
			notch += side * side * (0.047 * sin(PI * (3.0 * v - 1.8)) - 0.064 * (1.0 - v))
		var arch := 0.11 * sin(PI * v) + absf(x) * (0.21 - 0.36 * v)
		var p := start + long * (mid * (v + notch) + across * (x + roll * v * v * 0.22) + normal * arch)
		p.y = maxf(p.y, 0.003)
		return p
	k.sheet(4, steps, blade, Kit.HERE, green)


## Taller young fronds in the centre, with the longest, older ones
## bending out over the rim. Sample the midrib at the bases of its pinnae.
static func _fern(k: Kit, s: float, y: float, r: RandomNumberGenerator, spread: float, high: float) -> void:
	var green := _houseplant()
	var shift := k.shift
	k.shift = false
	var count := 21 if spread > 0.25 else (17 if spread > 0.14 else 13)
	var stem := Color(Color("63793a"), 0.05)
	for i in count:
		var age := sqrt(i / float(count - 1))
		var a := i * 2.39996 + r.randf_range(-0.13, 0.13)
		var d := Vector3(cos(a), 0, sin(a))
		var across := Vector3.UP.cross(d)
		var far := spread * (0.29 + 0.67 * age) * r.randf_range(0.87, 1.01)
		var up := high * (0.57 - 0.245 * age) * r.randf_range(0.90, 1.06)
		var root := Vector3.UP * y + d * (s * (0.075 + 0.24 * age))
		var curve := across * far * r.randf_range(-0.16, 0.16)
		var a1 := root + d * 0.083 * far + Vector3.UP * (up * 0.89)
		var a2 := d * (0.81 * far) + Vector3.UP * (y + up * 1.37) + curve
		var end := d * far + Vector3.UP * (y + up * (0.96 - 0.86 * age * age))
		var steps := clampi(roundi(5.0 + far * 32.0 + up * 20.0), 8, 19)
		var thickness := clampf(s * 0.019, 0.0008, 0.0021)
		var rib := []
		var radii := []
		for j in steps + 1:
			var t := j / float(steps)
			rib.append(root.bezier_interpolate(a1, a2, end, t))
			radii.append(thickness * (1.0 - 0.84 * t))
		_stalk(k, green, rib, radii, stem, 4)
		var hue := Color("366431").lerp(Color("78a445"), 0.51 * (1.0 - age) + 0.41 * r.randf())
		var roll := r.randf_range(-0.50, 0.50)
		var leaf_size := minf(1.0, spread / 0.30 + 0.19)
		for j in range(2, steps):
			var t := j / float(steps)
			var point: Vector3 = rib[j]
			var along := (rib[j - 1] as Vector3).direction_to(rib[j + 1])
			var normal := along.cross(across).normalized().rotated(along, roll * sin(PI * t))
			var span := normal.cross(along)
			var width := leaf_size * (0.0026 + 0.0056 * sin(PI * t))
			var length := leaf_size * (0.007 + 0.053 * sin(PI * pow(t, 0.72)))
			for side: float in [-1.0, 1.0]:
				var start := point if side < 0.0 else point.lerp(rib[j + 1], 0.34)
				var axis := (side * span + along * (0.27 + t * 0.48)).normalized()
				k.tint = Color(hue.lightened(0.09 * t + 0.029 * cos(j * 2.1 + side)), 0.60)
				_pinna(k, green, start, axis, normal, length * (1.0 + 0.08 * cos(j + side)), width, 0.24 + 0.15 * age)
		var tip := (rib[-2] as Vector3).direction_to(end)
		k.tint = Color(hue.lightened(0.14), 0.60)
		_pinna(k, green, end, tip, tip.cross(across).normalized(), 0.018 * leaf_size, 0.0042 * leaf_size, 0.10)
	k.shift = shift


static func _pinna(k: Kit, green: Material, start: Vector3, axis: Vector3, normal: Vector3,
		length: float, width: float, droop: float) -> void:
	var across := normal.cross(axis)
	var blade := func(u: float, v: float) -> Vector3:
		var q := u * 2.0 - 1.0
		var w := width * pow(sin(PI * (0.064 + v * 0.931)), 0.76) * (1.20 - 0.46 * v)
		var height := length * (0.064 * sin(PI * v) - droop * v * v) + absf(q) * w * 0.21
		return start + axis * (v * length) + across * (q * w + width * v * v * 0.47) + normal * height
	k.sheet(2, 4 if length > 0.029 else 3, blade, Kit.HERE, green)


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

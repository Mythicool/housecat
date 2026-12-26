class_name PropShapesLiving
extends RefCounted
## Looks of the loose things in the living room. Origin: middle of the underside, front to -z.


static func build(k: Kit, kind: StringName, o: Dictionary) -> bool:
	var c: Color = o.get("color", Color(0.9, 0.88, 0.82))
	var at := k.frame
	match kind:
		&"cushion":
			var s: float = o.get("size", 0.42) if not o.get("size") is Vector3 else o.size.x
			k.pillow(Vector3(s, s * 0.38, s), Kit.HERE, Mats.of(o.get("cloth", "linen"), c), 0.0035)
		&"book":
			var s: Vector3 = o.get("size", Vector3(0.14, 0.024, 0.21))
			if o.get("upright", false):       # the size of a standing book is thickness, height, depth. The back looks to the front
				LivingBooks.book(k, Kit.put(0, 0, -s.z * 0.5), Vector3(s.x, s.y, s.z), c)
				return true
			LivingBooks.book(k, Kit.put(-s.x * 0.5, s.y * 0.5, 0, 90) * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(s.z * 0.5, 0, 0)), Vector3(s.y, s.z, s.x), c)
		&"remote": _remote(k)
		&"yarn_ball":
			var n := RandomNumberGenerator.new()
			n.seed = 4
			var wool := Mats.of("cotton", c)
			k.sphere(0.036, Vector3(0, 0.038, 0), wool, 20)
			for i in 26:
				var axis := Vector3(n.randf_range(-1, 1), n.randf_range(-1, 1), n.randf_range(-1, 1)).normalized()
				var a := axis.cross(Vector3.UP).normalized()
				var b := axis.cross(a)
				var ring := []
				for j in 25: ring.append(Vector3(0, 0.038, 0) + (a * cos(TAU * j / 24.0) + b * sin(TAU * j / 24.0)) * 0.0372 + axis * n.randf_range(-0.004, 0.004))
				k.tube(ring, 0.0015, Kit.HERE, wool, false, 0, 5)
			k.tube([Vector3(0.03, 0.01, 0.02), Vector3(0.056, 0.0016, 0.036), Vector3(0.082, 0.0016, 0.018), Vector3(0.105, 0.0016, 0.036)], 0.0015, Kit.HERE, wool, true, 1, 5)
		&"slipper":
			var felt := Mats.of("terry", c)
			k.slab(Vector3(0.088, 0.014, 0.255), 0.042, Vector3(0, 0.007, 0), Mats.of("rubber", Color(0.2, 0.17, 0.15)), 0.004)
			k.sheet(14, 10, func(u: float, v: float) -> Vector3:
				var a := PI * u
				var z := -0.122 + v * 0.135
				var w := 0.044 * sqrt(clampf(1.0 - pow(maxf(0.35 - v, 0.0) / 0.36, 2.0), 0.0, 1.0))
				return Vector3(cos(a) * w * 1.02, 0.012 + sin(a) * (0.030 + 0.030 * v), z), Kit.HERE, felt, Vector2(0.14, 0.14), 0.005)
			k.slab(Vector3(0.080, 0.008, 0.245), 0.038, Vector3(0, 0.017, 0), Mats.of("carpet", Color(0.86, 0.80, 0.70)), 0.003)
		&"sock": k.sheet(10, 10, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.085, 0.008 + 0.010 * sin(u * 9.0 + v * 4.0) * sin(v * 7.0) + 0.008, (v - 0.5) * 0.17 + 0.05 * u * v), Kit.HERE, Mats.of("knit", c, 0.35), Vector2(0.1, 0.18), 0.006)
		&"headphones": _headphones(k, o.get("hanging", false))
		&"camera":
			k.box(Vector3(0.132, 0.078, 0.036), Vector3(0, 0.039, 0), Mats.of("leather", Color(0.10, 0.10, 0.10)), 0.004)
			for y: float in [0.071, 0.007]: k.box(Vector3(0.134, 0.016, 0.038), Vector3(0, y, 0), Mats.of("brushed_metal"), 0.004)
			k.lathe([[0.0, 0.0], [0.029, 0.0], [0.029, 0.018], [0.025, 0.020], [0.025, 0.038], [0.021, 0.038], [0.019, 0.030], [0.0, 0.028]], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.038, -0.018)), Mats.of("black_metal"), 0.001)
		&"paper_sheet":
			k.box(Vector3(0.21, 0.0006, 0.29), Vector3(0, 0, 0), Mats.of("paper", Color(0.97, 0.95, 0.89)), 0.0)
			for i in 40: k.box(Vector3(0.175, 0.0003, 0.0006), Vector3(0, 0.0005, -0.115 + (i / 5) * 0.030 + (i % 5) * 0.0036), Mats.plain(Color(0.2, 0.19, 0.18), 0.8), 0.0)
			for i in 90: k.box(Vector3(0.0036, 0.0003, 0.0028), Vector3(-0.080 + (i % 12) * 0.0145 + 0.003 * sin(i * 2.3), 0.0006, -0.113 + (i / 12) * 0.030 + 0.0018 * ((i * 7) % 8)), Mats.plain(Color(0.1, 0.1, 0.1), 0.8), 0.0)
		&"metronome":
			var wood := Mats.of("walnut")
			for i in 1: k.lathe([[0.075, 0.0], [0.080, 0.004], [0.080, 0.018], [0.068, 0.024], [0.034, 0.205], [0.0, 0.222]], Transform3D(Basis(Vector3.UP, PI * 0.25)), wood, 0.002, 4)
			k.box(Vector3(0.004, 0.15, 0.002), Kit.put(0.012, 0.115, -0.048, 0, 9, -6), Mats.of("chrome"), 0.0005)
			k.box(Vector3(0.016, 0.014, 0.006), Kit.put(0.019, 0.155, -0.040, 0, 9, -6), Mats.of("brass"), 0.001)
		&"record":
			k.box(Vector3(0.315, 0.0032, 0.315), Vector3(0, 0.0016, 0), Mats.of("paper", Color(0.72, 0.40, 0.22)), 0.0005)
			k.lathe([[0.095, 0.0034], [0.0, 0.0034]], Kit.HERE, Mats.of("paper", Color(0.93, 0.86, 0.68)), 0.0, 40)
			k.lathe([[0.050, 0.0036], [0.0, 0.0036]], Kit.put(0.03, 0, 0.03), Mats.of("paper", Color(0.16, 0.26, 0.30)), 0.0, 40)
		&"controller": _controller(k)
		&"dice":
			k.box(Vector3.ONE * 0.016, Vector3(0, 0.008, 0), Mats.of("gloss", Color(0.95, 0.94, 0.90)), 0.0022)
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2.ZERO]: k.sphere(Vector3(0.0014, 0.0004, 0.0014), Vector3(q.x * 0.0042, 0.016, q.y * 0.0042), Mats.plain(Color(0.05, 0.05, 0.05)), 6)
		&"alarm_clock":
			k.box(Vector3(0.11, 0.115, 0.045), Vector3(0, 0.060, 0), Mats.of("leather", Color(0.45, 0.24, 0.13)), 0.012)
			k.lathe([[0.0, 0.0], [0.040, 0.0], [0.043, 0.003], [0.043, 0.006], [0.040, 0.007], [0.038, 0.004], [0.0, 0.004]], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.062, -0.0215)), Mats.of("brass"), 0.0005)
			k.cylinder(0.037, 0.0006, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.062, -0.0258)), Mats.of("paper", Color(0.96, 0.94, 0.86)), 0.0)
			for a: float in [-0.9, 0.55]: k.box(Vector3(0.0022, 0.026, 0.0008), Transform3D(Basis(Vector3(0, 0, 1), a), Vector3(-sin(a) * 0.012, 0.062 + cos(a) * 0.012, -0.0270)), Mats.plain(Color(0.05, 0.05, 0.05)), 0.0)
		&"feather":
			k.tint = Color(0.92, 0.90, 0.86)
			k.sheet(8, 12, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.038 * sin(PI * pow(v * 0.92 + 0.06, 0.8)), 0.003 + 0.018 * v * v + 0.004 * absf(u - 0.5) * 2.0, 0.07 - v * 0.16), Kit.HERE, Mats.of("cotton"), Vector2(0.04, 0.16), 0.0006)
			k.tint = Color.WHITE
		_: return false
	return true


## One print surface per prop. The integer part of U selects an engraved legend,
## leaving a full cell for the pad shape. V increases towards the player.
static func _legends() -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/handset.gdshader")
	return ink


static func _finish(k: Kit, kind: StringName, colour: Color) -> Material:
	k.tint = colour
	return Mats.of(kind)


static func _key(k: Kit, ink: Material, at: Transform3D, id: int, colour: Color, radius: float, height: float, aspect := 1.0, sides := 16) -> void:
	var xf := at * Transform3D(Basis.from_scale(Vector3(aspect, 1.0, 1.0)), Vector3.ZERO)
	var first := (k._bufs[ink] as Kit.Buf).v.size() if k._bufs.has(ink) else 0
	k.tint = colour
	var b := minf(radius * 0.18, height * 0.35)
	k.lathe([[radius, -0.00025], [radius, height - b], [radius - b * 0.46, height - b * 0.20],
		[radius - b, height], [0, height]], xf, ink, 0, sides)
	var buf: Kit.Buf = k._bufs[ink]
	var local := (k.frame * xf).affine_inverse()
	for i in range(first, buf.v.size()):
		var p: Vector3 = local * buf.v[i]
		buf.uv[i] = Vector2(id + 0.5, 0.5) + Vector2(p.x, p.z) * (0.498 / radius)


static func _remote(k: Kit) -> void:
	var ink := _legends()
	var slate := Color("3e484f")
	var graphite := Color("242a30")
	var shadow := Color("10151b")
	var bright := Color("a7b0af")
	# Split case and the smoked window over the IR diode. The thin battery
	# cover and the front rubber foot lie on the original y=1.5 mm plane.
	k.slab(Vector3(0.042, 0.0074, 0.1643), 0.010, Vector3(0, 0.0059, 0.00035), _finish(k, &"plastic", graphite), 0.0031)
	k.slab(Vector3(0.0411, 0.002, 0.1634), 0.0096, Vector3(0, 0.0095, 0.00035), _finish(k, &"rubber", shadow), 0.00035)
	k.slab(Vector3(0.042, 0.0047, 0.1643), 0.010, Vector3(0, 0.01225, 0.00035), _finish(k, &"plastic", Color("29323b")), 0.0015)
	k.slab(Vector3(0.020, 0.0013, 0.0056), 0.0023, Kit.put(0, 0.0085, -0.08185, 0, -90), _finish(k, &"plastic", Color("2c131a")), 0.0004)
	k.slab(Vector3(0.031, 0.0012, 0.071), 0.004, Vector3(0, 0.00229, 0.036), _finish(k, &"plastic", Color("31383d")), 0.00032)
	k.slab(Vector3(0.025, 0.0011, 0.005), 0.002, Vector3(0, 0.00205, -0.066), _finish(k, &"rubber", shadow), 0.00028)
	for i in 3:
		k.box(Vector3(0.010, 0.00036, 0.00063), Vector3(0, 0.00168, 0.008 + i * 0.0017), &"rubber", 0)
	# Power, input and silence. Group the numeral bank above the thumb wheel.
	for j in 3:
		_key(k, ink, Kit.put((j - 1) * 0.0115, 0.0146, -0.067), 10 + j,
			Color("c43c31") if j == 0 else slate, 0.0041, 0.0026, 1.0, 16)
	for i in 12:
		var id: int = i + 1 if i < 9 else [13, 0, 15][i - 9]
		var x := (i % 3 - 1) * 0.0115
		var z := -0.052 + floorf(i / 3.0) * 0.011
		_key(k, ink, Kit.put(x, 0.0146, z), id, slate if id < 10 else graphite, 0.00346, 0.00205, 1.28)
	var center := Kit.put(0, 0.0146, 0.0044)
	k.lathe([[0.0161, -0.0002], [0.016, 0.0002], [0.0154, 0.00065], [0.0148, 0.00065], [0.0146, 0.0001]],
		center, _finish(k, &"plastic", bright), 0, 32)
	k.lathe([[0.0149, -0.00015], [0.0145, 0.00115], [0.014, 0.00145], [0.0066, 0.00145], [0.0062, 0.001], [0.0062, -0.0001]],
		center, _finish(k, &"rubber", graphite), 0, 32)
	for j in 4:
		var step := Vector2.UP.rotated(j * PI * 0.5) * 0.0103
		_key(k, ink, center * Kit.put(step.x, 0.00145, step.y), j + 16, graphite, 0.00335, 0.0004)
	_key(k, ink, center, 20, Color("46706d"), 0.0056, 0.0026, 1.0, 20)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.0116
		k.slab(Vector3(0.0092, 0.002, 0.021), 0.0045, Vector3(x, 0.0154, 0.037), _finish(k, &"rubber", slate), 0.0006)
		for j in 2:
			_key(k, ink, Kit.put(x, 0.0164, 0.0315 + j * 0.011), (21 + j) if s < 0 else (16 + 2 * j), slate, 0.0039, 0.00064)
	_key(k, ink, Kit.put(0, 0.0146, 0.037), 14, graphite, 0.0042, 0.0019)
	for j in 3:
		var id: int = [24, 23, 25][j]
		_key(k, ink, Kit.put((j - 1) * 0.0115, 0.0146, 0.058), id, slate, 0.0038, 0.0021, 1.19)
	for i in 3:
		k.box(Vector3(0.016 - i * 0.002, 0.00032, 0.00054), Vector3(0, 0.01464, 0.069 + i * 0.00155),
			_finish(k, &"rubber", shadow), 0)
	k.tint = Color.WHITE


## Both halves of the mould use a common parting line. The palms drop
## towards the table, while the button wells stay on the flat upper deck.
static func _pad_layer(k: Kit, outline: Array, mat: Material, center: float, depth: float, bevel: float, inset := 1.0) -> void:
	var first := (k._bufs[mat] as Kit.Buf).v.size() if k._bufs.has(mat) else 0
	var at := Kit.put(0, center, 0, 0, -90) * Transform3D(Basis.from_scale(Vector3(inset, inset, 1)), Vector3.ZERO)
	k.extrude(outline, depth, at, mat, bevel)
	var buf: Kit.Buf = k._bufs[mat]
	for i in range(first, buf.v.size()):
		var p := buf.v[i]
		var u := clampf((p.z - 0.019) / 0.042, 0.0, 1.0)
		var blend := u * u * (3.0 - 2.0 * u)
		var drop := 0.005849 + 0.2 * (p.y - 0.010)
		var slope := drop * 6 * u * (1.0 - u) / 0.042
		var scale := 1.0 - 0.2 * blend
		buf.v[i] = Vector3(p.x, p.y - drop * blend, p.z)
		var normal := buf.n[i]
		normal.y /= scale
		normal.z += normal.y * slope
		buf.n[i] = normal.normalized()
		var t := buf.t[i]
		var along := Vector3(t.x, t.y * scale - t.z * slope, t.z).normalized()
		buf.t[i] = Vector4(along.x, along.y, along.z, t.w)


static func _thumbstick(k: Kit, at: Transform3D) -> void:
	k.lathe([[0.0116, -0.00015], [0.0114, 0.00085], [0.0105, 0.00115], [0.0098, 0.0011],
		[0.009, 0.00036], [0.0087, 0.0002], [0, 0.0002]], at, _finish(k, &"plastic", Color("232931")), 0, 24)
	k.lathe([[0.008, 0.00007], [0.0077, 0.00062], [0.006, 0.0015], [0.0048, 0.002], [0.0045, 0.0028],
		[0.0045, 0.0090]], at, _finish(k, &"plastic", Color("434f55")), 0, 20)
	k.lathe([[0.0044, 0.00795], [0.0076, 0.00865], [0.0084, 0.00955], [0.0085, 0.01095],
		[0.0079, 0.0117], [0.007, 0.012], [0.0061, 0.01172], [0.0052, 0.01093], [0, 0.0105]],
		at, _finish(k, &"rubber", Color("414b53")), 0, 24)


static func _controller(k: Kit) -> void:
	var ink := _legends()
	var dark := Color("20262e")
	var charcoal := Color("374149")
	var edge := [Vector2(0.024, 0.0355), Vector2(0.039, 0.035), Vector2(0.048, 0.032),
		Vector2(0.055, 0.028), Vector2(0.0605, 0.021), Vector2(0.065, 0.010), Vector2(0.071, -0.009),
		Vector2(0.076, -0.029), Vector2(0.078158, -0.046), Vector2(0.077, -0.056), Vector2(0.074, -0.062),
		Vector2(0.069, -0.0656), Vector2(0.0635, -0.066866), Vector2(0.058, -0.0658), Vector2(0.052, -0.062),
		Vector2(0.0475, -0.055), Vector2(0.041, -0.039), Vector2(0.036, -0.032), Vector2(0.030, -0.0275),
		Vector2(0.024, -0.0257), Vector2(0.017, -0.0248)]
	var outline := edge.duplicate()
	for i in range(edge.size() - 1, -1, -1):
		var p: Vector2 = edge[i]
		outline.append(Vector2(-p.x, p.y))
	_pad_layer(k, outline, _finish(k, &"rubber", Color("303840")), 0.018, 0.016, 0.0047)
	_pad_layer(k, outline, _finish(k, &"plastic", dark), 0.026, 0.0084, 0.0013, 0.986)
	_pad_layer(k, outline, _finish(k, &"plastic", Color("e5e1d6")), 0.033, 0.014, 0.0047)
	# Each trigger has a curved finger rest below a separate shoulder key.
	for s: float in [-1.0, 1.0]:
		var shoulder := Kit.put(s * 0.041, 0, -0.031665, -6.0 * s)
		k.slab(Vector3(0.024, 0.015, 0.014), 0.005, shoulder * Kit.put(0, 0.011651, 0), _finish(k, &"rubber", dark), 0.003)
		k.slab(Vector3(0.023, 0.0128, 0.0155), 0.0055, shoulder * Kit.put(0, 0.0262, 0), _finish(k, &"plastic", charcoal), 0.002)
		for j in 3:
			k.box(Vector3(0.013, 0.00065, 0.0007), shoulder * Kit.put(0, 0.0095 + j * 0.002, -0.007),
				_finish(k, &"rubber", charcoal), 0)
		_thumbstick(k, Kit.put(s * 0.022, 0.040, 0.008))
	# Charge socket and the recessed contact tongue at the nose.
	k.slab(Vector3(0.0135, 0.0014, 0.0055), 0.0026, Kit.put(0, 0.031, -0.0355, 0, -90), _finish(k, &"rubber", dark), 0.00032)
	k.box(Vector3(0.008, 0.00075, 0.0008), Vector3(0, 0.031, -0.0362), _finish(k, &"plastic", Color("949e9f")), 0)
	# The two control islands use the same pitch so a thumb can roll between them.
	var left := Kit.put(-0.041, 0.040, -0.011)
	var right := Kit.put(0.041, 0.040, -0.011)
	k.lathe([[0.015, -0.0003], [0.0148, 0.0005], [0.0139, 0.00085], [0, 0.00085]],
		left, _finish(k, &"plastic", Color("adb5b3")), 0, 28)
	var cross := []
	for i in 4:
		for corner: Vector2 in [Vector2(-0.0041, -0.0115), Vector2(-0.0029, -0.0127), Vector2(0.0029, -0.0127),
				Vector2(0.0041, -0.0115), Vector2(0.0041, -0.0041)]:
			cross.append(corner.rotated(PI * 0.5 * i))
	k.extrude(cross, 0.0043, left * Kit.put(0, 0.0028, 0, 0, -90), _finish(k, &"rubber", charcoal), 0.00075)
	for i in 4:
		var direction := Vector2.UP.rotated(i * PI * 0.5)
		var push := left * Kit.put(direction.x * 0.0084, 0.00495, direction.y * 0.0084)
		_key(k, ink, push, 16 + i, charcoal, 0.00318, 0.00026)
		var socket := right * Kit.put(direction.x * 0.0106, 0, direction.y * 0.0106)
		k.lathe([[0.00565, -0.0003], [0.00540, 0.00044], [0.00455, 0.00044]], socket, _finish(k, &"plastic", dark), 0, 20)
		var tint: Color = [Color("aa7625"), Color("c45d43"), Color("427a88"), Color("557e63")][i]
		_key(k, ink, socket, [29, 26, 28, 27][i], tint, 0.00476, 0.0051, 1.0, 20)
	_key(k, ink, Kit.put(0, 0.040, -0.013), 31, dark, 0.00475, 0.00125, 1.0, 20)
	for s: float in [-1.0, 1.0]:
		k.slab(Vector3(0.0082, 0.0024, 0.0043), 0.0021, Kit.put(0.0157 * s, 0.0408, -0.017, 12 * s),
			_finish(k, &"plastic", charcoal), 0.00052)
	for i in 5:
		k.lathe([[0.00072, -0.0002], [0.00055, 0.00015], [0, 0.00015]], Kit.put((i - 2) * 0.00255, 0.04, -0.0025),
			_finish(k, &"plastic", dark), 0, 8)
	k.tint = Color.WHITE


## Two continuous strips meet under the rolled edge of the strap. The
## hanging pair compresses to fit the 17 mm rubber saddle on the desk.
static func _headband(k: Kit, hanging: bool) -> void:
	var spring := [Vector2(0.0034, -0.0073), Vector2(0.0058, -0.0067), Vector2(0.0068, -0.0052),
		Vector2(0.0070, 0), Vector2(0.0068, 0.0052), Vector2(0.0058, 0.0067), Vector2(0.0034, 0.0073),
		Vector2(0.0018, 0.0060), Vector2(0.0018, -0.0060)]
	var pad := [Vector2(0.0032, -0.0062), Vector2(0.0032, 0.0062), Vector2(0.0015, 0.0075),
		Vector2(-0.0029, 0.0073), Vector2(-0.0057, 0.0056), Vector2(-0.0065, 0.0032),
		Vector2(-0.0065, -0.0032), Vector2(-0.0057, -0.0056), Vector2(-0.0029, -0.0073), Vector2(0.0015, -0.0075)]
	for layer in 2:
		var section: Array = spring if layer == 0 else pad
		var arch := func(u: float, v: float) -> Vector3:
			var q: Vector2 = section[roundi(u * section.size()) % section.size()]
			var a := PI * v
			var crown := sin(a)
			var outward := Vector3(0.069 * cos(a), 0, -0.0835 * crown).normalized()
			var centre := Vector3(0.0835 * cos(a), 0.031 - 0.019 * crown, -0.046 - 0.069 * crown)
			var width := q.y * (0.81 + 0.19 * crown)
			if not hanging: width *= 1.0 + 0.273 * crown
			return centre + Vector3.UP * width + outward * q.x * (0.49 + 0.51 * crown)
		var mat := _finish(k, &"plastic", Color("252934")) if layer == 0 else _finish(k, &"leather", Color("473934"))
		k.sheet(section.size(), 24, arch, Kit.HERE, mat, Vector2(0.039, 0.241))


static func _headphones(k: Kit, hanging: bool) -> void:
	var ink := _legends()
	var dark := Color("171c24")
	var steel := Color("b4b2ab")
	var warm := Color("cf9d66")
	_headband(k, hanging)
	for s: float in [-1.0, 1.0]:
		# Keep the original tilt. The rim of each cup just meets the surface.
		var cup := Kit.put(s * 0.080, 0.036, 0, 0, 0, 78.0 * s)
		k.lathe([[0, 0], [0.021, 0], [0.024, 0.00035], [0.026, 0.0006], [0.029, 0.0015],
			[0.033, 0.0036], [0.0352, 0.0059], [0.036, 0.008], [0.036, 0.0113],
			[0.0351, 0.012], [0.0351, 0.0147], [0.033, 0.0164], [0, 0.0164]],
			cup, _finish(k, &"plastic", Color("303641")), 0, 36)
		k.lathe([[0.024, 0.0005], [0.0244, -0.00002], [0.0251, 0.00006], [0.0255, 0.0008]],
			cup, _finish(k, &"brushed_metal", warm), 0, 36)
		k.lathe([[0.035, 0.0119], [0.03555, 0.01235], [0.03555, 0.0136], [0.035, 0.014]],
			cup, _finish(k, &"brushed_metal", steel), 0, 36)
		# A turned, rolled lip around a recessed, woven driver. Small gathers
		# break up the curve where the cloth is pulled into the opening.
		_key(k, ink, cup * Kit.put(0, 0.0164, 0), 30, Color("434345"), 0.021, 0.0026, 1.0, 32)
		var hide := _finish(k, &"leather", Color("413735"))
		var first := (k._bufs[hide] as Kit.Buf).v.size()
		k.lathe([[0.0208, 0.0162], [0.0338, 0.0157], [0.0359, 0.0177], [0.0372, 0.022],
			[0.0366, 0.0254], [0.0343, 0.0281], [0.0307, 0.02975], [0.0269, 0.03],
			[0.0237, 0.0291], [0.0208, 0.0267], [0.01945, 0.0237], [0.0192, 0.021], [0.0201, 0.0162]],
			cup, hide, 0, 40)
		var buf: Kit.Buf = k._bufs[hide]
		var local := cup.affine_inverse()
		for i in range(first, buf.v.size()):
			var p: Vector3 = local * buf.v[i]
			var r := Vector2(p.x, p.z).length()
			if r > 0.030: continue
			var a := atan2(p.z, p.x)
			var pinch := pow(0.5 + 0.5 * sin(13 * a + 2 * sin(5 * a) + s), 2)
			var compress := pinch * (1.0 - smoothstep(0.019, 0.030, r))
			p *= Vector3(1.0 + 0.038 * compress, 1.0 - 0.025 * compress, 1.0 + 0.038 * compress)
			buf.v[i] = cup * p
			buf.c[i] = k.tint.darkened(0.14 * compress)
		# Slide, metal leaf and the captive pin. The leaf bends inwards
		# alongside the case so it meets the pivot without cutting the disc.
		var joint := Kit.put(s * 0.0835, 0.031, -0.0465)
		k.slab(Vector3(0.0116, 0.0144, 0.0166), 0.0032, joint, _finish(k, &"plastic", dark), 0.0018)
		k.slab(Vector3(0.0124, 0.0149, 0.0025), 0.0012, joint * Kit.put(0, 0, -0.004),
			_finish(k, &"brushed_metal", warm), 0.0006)
		var arm := cup * Kit.put(-0.0021 * s, -0.0037, -0.020, 5.7 * s, -2.0)
		k.slab(Vector3(0.0082, 0.0029, 0.043), 0.0038, arm, _finish(k, &"brushed_metal", steel), 0.0007)
		k.lathe([[0, -0.0056], [0.008, -0.0056], [0.0095, -0.0051], [0.0105, -0.0043],
			[0.0105, -0.0008], [0.0095, 0.0004]], cup, _finish(k, &"plastic", dark), 0, 24)
		k.lathe([[0, -0.0062], [0.0057, -0.0062], [0.0066, -0.00545]], cup,
			_finish(k, &"brushed_metal", warm), 0, 24)
		k.box(Vector3(0.0054, 0.00045, 0.0008), cup * Kit.put(0, -0.00618, 0, s * 32), _finish(k, &"plastic", dark), 0)
	# Finer grain on thin glove leather than on the room upholstery.
	var leather: Kit.Buf = k._bufs[Mats.of(&"leather")]
	for i in leather.uv.size(): leather.uv[i] *= 3.4
	k.tint = Color.WHITE

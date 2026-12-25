class_name OfficeDetails
extends RefCounted
## Attached notes, cloth, cables and the packing corner give the office its recent history.

const P := preload("res://src/house/furniture/office_parts.gd")


static func board(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(4.90, 1.82, -4.952)
	P.block(root, k, Vector3(1.12, 0.64, 0.016), Kit.HERE, &"cork")
	# Mitred, stepped frame. The cork meets its inside lip on all four sides.
	var path := [Vector3(-0.559, -0.319, 0), Vector3(0.559, -0.319, 0), Vector3(0.559, 0.319, 0), Vector3(-0.559, 0.319, 0)]
	k.trim([[0.022, -0.0125], [0.022, 0.010], [0.020, 0.0125], [0.007, 0.0125],
		[0.005, 0.011], [0.003, 0.013], [-0.001, 0.012], [-0.003, 0.008], [-0.003, -0.0125], [0.022, -0.0125]],
		path, Vector3.BACK, P.m(k, &"oak"), true, 0)
	var cork := k.frame
	# A market list, a reminder for the post and a small likeness of the household critic.
	_note(k, cork * Kit.put(-0.421, 0.146, 0.009, 0, 0, -6), 0.181, 0.236, Color("f4da89"), P.RUST)
	_word(k, 0, 0.066, "MARKET", P.INK, 0.0048)
	_mark(k, -0.068, 0.045, 0.136, 0.002, P.RUST)
	for i in 3:
		var y := 0.018 - 0.036 * i
		_mark(k, -0.068, y, 0.014, 0.014, P.GREEN)
		_mark(k, -0.066, y, 0.010, 0.010, Color("f4da89"), 0.00065)
		_word(k, -0.020 + 0.008 * i, y, ["TEA", "OATS", "APPLES"][i], P.INK, 0.0036)
		if i < 2:
			_line(k, [Vector2(-0.068, y + 0.002), Vector2(-0.061, y - 0.004), Vector2(-0.049, y + 0.010)], P.RUST, 0.003, 0.001)
	_note(k, cork * Kit.put(-0.201, 0.187, 0.009, 0, 0, 5), 0.167, 0.149, Color("abc9bc"), P.GREEN)
	_word(k, -0.007, 0.022, "POST", P.GREEN, 0.006)
	_word(k, 0.008, -0.019, "CARDS!", P.INK, 0.0044)
	_line(k, [Vector2(-0.047, -0.043), Vector2(0.015, -0.038), Vector2(0.062, -0.040)], P.RUST, 0.003)
	_note(k, cork * Kit.put(0.036, 0.137, 0.009, 0, 0, -2), 0.212, 0.226, Color("f4e8d1"), P.RUST)
	_cat_sketch(k)
	# A pair of ticket stubs, the next walk and a date pinned up alongside it.
	k.frame = cork * Kit.put(-0.422, -0.089, 0.009, 0, 0, 9)
	k.box(Vector3(0.191, 0.112, 0.0007), Vector3.ZERO, P.m(k, &"paper", Color("c1bdac")), 0)
	_pin(k, -0.030, 0.044, P.GREEN)
	_note(k, cork * Kit.put(-0.411, -0.151, 0.011, 0, 0, -4), 0.199, 0.115, Color("e8bfa1"), P.RUST)
	_mark(k, -0.090, 0.028, 0.135, 0.017, P.RUST)
	_word(k, -0.030, 0.028, "FERRY", Color("fff8e1"), 0.0024)
	_word(k, -0.026, -0.009, "07:40", P.INK, 0.0053)
	for i in 8:
		_mark(k, 0.054, 0.044 - i * 0.011, 0.0014, 0.006, P.RUST)
	for i in 9:
		_mark(k, 0.064 + i * 0.0034, 0, 0.0023 if i % 3 == 0 else 0.001, 0.063, P.INK)
	_note(k, cork * Kit.put(-0.160, -0.097, 0.009, 0, 0, -3), 0.209, 0.255, Color("dad6af"), P.GREEN)
	_map(k)
	_note(k, cork * Kit.put(0.075, -0.142, 0.009, 0, 0, 7), 0.150, 0.151, Color("eaca70"), P.RUST)
	_word(k, 0, 0.019, "SUN", P.RUST, 0.005)
	_word(k, 0, -0.021, "10 AM", P.INK, 0.0052)
	for i in 2:
		k.frame = cork * Kit.put(0.342 - i * 0.020, 0.147 - i * 0.284, 0.009, 0, 0, 4.0 - i * 10.0)
		k.box(Vector3(0.294, 0.239, 0.001), Vector3(0, 0, -0.0005), P.m(k, &"paper", P.CREAM), 0)
		_pin(k, 0.008, 0.111, P.GREEN)
		_print(k, i == 0)
		_word(k, 0, -0.099, "FIRST SNOW" if i == 0 else "LAST FERRY", P.GREEN, 0.0032)
	var node := k.build(root, "CorkboardAndPinnedPrints")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = cork
		shade.box(Vector3(1.16, 0.68, 0.020), Vector3(0, 0, -0.002), &"cork", 0)
		node.set_meta(&"kit", shade)


## The paper is drawn in its own frame, with its written face at zero.
## Only the lower sixth curls away from the cork, below the last line.
static func _note(k: Kit, pose: Transform3D, w: float, h: float, tint: Color, pin: Color) -> void:
	k.frame = pose
	var bias := sin(pose.origin.x * 14.0)
	k.sheet(2, 6, func(u: float, v: float) -> Vector3:
		var curl := maxf(0.0, 6.0 * v - 5.0)
		return Vector3((u - 0.5) * w, (0.5 - v) * h + 0.002 * curl, curl * (0.009 + 0.013 * (u - 0.5) * bias)),
		Kit.HERE, P.m(k, &"paper", tint), Vector2(w, h), 0.0005)
	_pin(k, bias * 0.021, h * 0.5 - 0.013, pin)


static func _pin(k: Kit, x: float, y: float, tint: Color) -> void:
	k.lathe([[0.001, -0.006], [0.001, 0.0002], [0.005, 0.0002], [0.005, 0.0023],
		[0.0031, 0.004], [0.0033, 0.008], [0.0053, 0.009], [0.005, 0.011], [0, 0.0116]],
		Kit.put(x, y, 0, 0, 90), P.m(k, &"plastic", tint), 0, 8)


static func _word(k: Kit, x: float, y: float, title: String, tint: Color, pitch: float) -> void:
	var note := k.frame
	k.frame = note * Kit.put(x, y, 0.0008, 0, 90)
	# On the larger cards the three-column M, W, N and K resemble an H.
	# Keep the stamp spacing but draw their diagonals with the pen.
	OfficeTech.stamp(k, Vector3.ZERO, title.replace("M", " ").replace("W", " ").replace("N", " ").replace("K", " "), tint, pitch, &"paper")
	k.frame = note
	for i in title.length():
		var ch: String = title[i]
		if ch not in ["M", "W", "N", "K"]: continue
		var cx := x + (i - (title.length() - 1) * 0.5) * 4.0 * pitch
		var top := y + 2.25 * pitch
		var bottom := y - 2.25 * pitch
		var left := cx - 1.10 * pitch
		var right := cx + 1.10 * pitch
		_mark(k, cx - 1.5 * pitch, y, pitch * 0.8, pitch * 5.0, tint, 0.0008)
		if ch != "K": _mark(k, cx + 0.7 * pitch, y, pitch * 0.8, pitch * 5.0, tint, 0.0008)
		if ch == "K":
			_line(k, [Vector2(right, top), Vector2(left, y), Vector2(right, bottom)], tint, pitch * 0.9, 0.0008)
		elif ch == "N":
			_line(k, [Vector2(left, top), Vector2(right, bottom)], tint, pitch * 0.72, 0.0008)
		else:
			var end := top if ch == "M" else bottom
			_line(k, [Vector2(left, end), Vector2(cx, y), Vector2(right, end)], tint, pitch * 0.75, 0.0008)


static func _mark(k: Kit, x: float, y: float, w: float, h: float, tint: Color, z := 0.00035) -> void:
	var a := Vector3(x, y + h * 0.5, z)
	var b := a + Vector3.RIGHT * w
	k.quad(a, b, b + Vector3.DOWN * h, a + Vector3.DOWN * h, P.m(k, &"paper", tint))


static func _line(k: Kit, points: Array, tint: Color, weight: float, z := 0.0007) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var side := (b - a).normalized().rotated(PI * 0.5) * (weight * 0.5)
		k.quad(Vector3(a.x + side.x, a.y + side.y, z), Vector3(b.x + side.x, b.y + side.y, z),
			Vector3(b.x - side.x, b.y - side.y, z), Vector3(a.x - side.x, a.y - side.y, z), P.m(k, &"paper", tint))


static func _cat_sketch(k: Kit) -> void:
	k.extrude([[-0.068, 0.078], [-0.030, 0.048], [0.018, 0.052], [0.060, 0.084], [0.059, 0.023],
		[0.067, -0.005], [0.045, -0.029], [0.010, -0.041], [-0.029, -0.037], [-0.061, -0.012], [-0.063, 0.024]],
		0.0003, Vector3(0, 0, 0.0004), P.m(k, &"paper", Color("384349")), 0)
	for s: float in [-1.0, 1.0]:
		var x := 0.028 * s
		k.sphere(Vector3(0.015, 0.010, 0.00045), Vector3(x, 0.014, 0.00095), P.m(k, &"paper", Color("d5be6c")), 8)
		_mark(k, x - 0.005, 0.014, 0.006, 0.019, P.INK, 0.00155)
		for i in 3:
			_line(k, [Vector2(s * 0.042, -0.015 + i * 0.005), Vector2(s * 0.090, -0.025 + i * 0.012)], P.INK, 0.002, 0.001)
	k.extrude([[-0.009, 0], [0.009, 0], [0, -0.008]], 0.0003, Vector3(0, -0.003, 0.0008), P.m(k, &"paper", Color("ecad95")), 0)
	_word(k, 0, -0.061, "SUPERVISOR", P.RUST, 0.0034)


static func _map(k: Kit) -> void:
	_word(k, 0, 0.081, "LAKE WALK", P.GREEN, 0.0036)
	for i in 7:
		_mark(k, -0.087, 0.060 - 0.022 * i, 0.174, 0.0009, Color("bcb795"))
		_mark(k, -0.066 + 0.022 * i, -0.006, 0.0009, 0.132, Color("bcb795"))
	k.extrude([[-0.046, 0.015], [-0.031, 0.030], [0.023, 0.009], [0.038, -0.042], [0.016, -0.045],
		[0.001, -0.024], [-0.034, -0.020]], 0.0003, Vector3(0, 0, 0.0006), P.m(k, &"paper", Color("729ba6")), 0)
	_line(k, [Vector2(-0.068, -0.055), Vector2(-0.051, -0.033), Vector2(-0.066, 0.020),
		Vector2(-0.016, 0.049), Vector2(0.012, 0.033), Vector2(0.059, 0.023), Vector2(0.051, 0.008),
		Vector2(0.069, -0.045), Vector2(0.022, -0.063), Vector2(-0.051, -0.033)], P.RUST, 0.004, 0.001)
	_mark(k, -0.074, -0.055, 0.012, 0.012, P.INK, 0.0013)


## Two small cut-paper views from the same day out.
static func _print(k: Kit, snow: bool) -> void:
	_mark(k, -0.134, 0.013, 0.268, 0.18, Color("9dbac4") if snow else Color("d99574"))
	var sun := Vector3(0.080, 0.062, 0.00065) if snow else Vector3(-0.053, 0.027, 0.00065)
	k.lathe([[0.023, 0], [0, 0]], Kit.put(sun.x, sun.y, sun.z, 0, 90), P.m(k, &"paper", Color("ffebbb")), 0, 20)
	if snow:
		k.extrude([[-0.134, -0.05], [0.134, -0.05], [0.134, 0.030], [0.105, 0.016], [0.067, 0.039],
			[0.048, 0.030], [-0.008, 0.087], [-0.031, 0.063], [-0.047, 0.066], [-0.091, 0.021], [-0.134, 0.035]],
			0.0003, Vector3(0, 0, 0.001), P.m(k, &"paper", Color("5b7483")), 0)
		k.extrude([[-0.061, 0.050], [-0.047, 0.066], [-0.031, 0.063], [-0.008, 0.087], [0.029, 0.048],
			[0.008, 0.054], [0.003, 0.044], [-0.009, 0.062], [-0.036, 0.030], [-0.029, 0.051]],
			0.0002, Vector3(0, 0, 0.0014), P.m(k, &"paper", Color("faf5e7")), 0)
		k.extrude([[-0.134, -0.077], [0.134, -0.077], [0.134, 0.010], [0.016, -0.017], [-0.134, 0.003]],
			0.0003, Vector3(0, 0, 0.0018), P.m(k, &"paper", Color("e6e9dd")), 0)
		for pine: Vector2 in [Vector2(-0.105, 0.075), Vector2(-0.071, 0.057), Vector2(-0.043, 0.037), Vector2(0.102, 0.053)]:
			var r := pine.y * 0.23
			k.extrude([[-r, 0], [-r * 0.57, pine.y * 0.37], [-r * 0.76, pine.y * 0.34], [0, pine.y],
				[r * 0.76, pine.y * 0.34], [r * 0.57, pine.y * 0.37], [r, 0]],
				0.0002, Vector3(pine.x, -0.037, 0.0022), P.m(k, &"paper", Color("264a47")), 0)
	else:
		k.extrude([[-0.134, -0.014], [0.134, -0.014], [0.134, 0.056], [0.089, 0.041], [0.066, 0.044],
			[0.025, 0.013], [-0.019, 0.006], [-0.060, -0.006], [-0.093, 0.013], [-0.134, 0.019]],
			0.0003, Vector3(0, 0, 0.001), P.m(k, &"paper", Color("745365")), 0)
		_mark(k, -0.134, -0.043, 0.268, 0.068, Color("446073"), 0.0014)
		for i in 7:
			var w := 0.037 + 0.017 * cos(2.3 * i)
			_mark(k, -0.054 - w * 0.5 + 0.005 * sin(i * 4.0), -0.017 - 0.008 * i, w, 0.0025, Color("ffa96f"), 0.0018)
		k.extrude([[-0.055, 0], [0.046, 0], [0.036, -0.012], [-0.039, -0.012]],
			0.0002, Vector3(0.045, -0.020, 0.002), P.m(k, &"paper", P.INK), 0)
		_mark(k, 0.012, -0.012, 0.062, 0.016, Color("fff0c6"), 0.0023)
		_mark(k, 0.016, 0.001, 0.011, 0.010, P.RUST, 0.0023)
		for i in 5: _mark(k, 0.019 + i * 0.011, -0.012, 0.006, 0.006, P.INK, 0.0027)


static func floor_details(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(4.96, 0, -3.18)
	# A flat field under the castors. Woven border, selvedge and the underside
	# of the lifted corner all use the same profile, down to the last stitch.
	var field := Color("867969")
	k.sheet(1, 1, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 1.34, 0.009, (v - 0.5) * 1.72), Kit.HERE,
		P.m(k, &"carpet", field), Vector2(2.412, 3.096))
	var borders := [[0.004, Color("91694c")], [0.019, Color("58473e")], [0.026, Color("d6b485")],
		[0.034, Color("965f47")], [0.041, Color("615949")], [0.064, Color("615949")], [0.080, Color("615949")],
		[0.102, Color("965f47")], [0.109, Color("ccb68f")], [0.117, Color("695848")], [0.134, Color("b49c79")], [0.14, field]]
	var rim: Array[Vector3] = []
	for side in 4:
		var length := 1.62 if side % 2 == 0 else 2.0
		# Spend subdivisions only on the two sides that turn up.
		var cuts := 36 if side < 2 else 1
		for i in cuts: rim.append(_rug_point(side, float(i) / cuts, 0.004))
		for i in borders.size() - 1:
			var outer: float = borders[i][0]
			var inner: float = borders[i + 1][0]
			var thread: Color = borders[i][1]
			var weave := &"carpet" if i in [1, 4, 5, 6, 9] else &"linen"
			k.sheet(cuts, 1, func(u: float, v: float) -> Vector3:
				return _rug_point(side, u, lerpf(inner, outer, v)), Kit.HERE,
				P.m(k, weave, thread), Vector2(length - inner - outer, inner - outer) * 1.8)
		# A two-colour lozenge repeat, with a split weft through the centre.
		var count := 16 if side % 2 == 0 else 20
		for i in count:
			var u := (i + 0.5) / count
			var c := Color("cfab7f") if i % 2 == 0 else Color("b47554")
			_diamond(k, side, u, 0.345 / count, 0.024, c, 0.00065)
			_diamond(k, side, u, 0.169 / count, 0.011, Color("716858"), 0.0010)
		# Short diagonal stitches take the tape over the outside return.
		var stitches := roundi(length / 0.019)
		for i in stitches:
			var u := (i + 0.36) / stitches
			var a := _rug_point(side, u, 0.015, 0.00055)
			var b := _rug_point(side, u + 0.003, 0.005, 0.00125)
			var step := (_rug_point(side, 1, 0.015) - _rug_point(side, 0, 0.015)).normalized() * 0.0018
			k.quad(a, a + step, b + step, b, P.m(k, &"linen", Color("c29e72")))
	k.trim([[0.003, -0.009], [0.004, -0.006], [0.004, -0.002], [0.002, 0.0009], [0, 0.0011], [-0.002, 0]],
		rim, Vector3.UP, P.m(k, &"linen", Color("866047")), true, 0)
	k.sheet(6, 6, func(u: float, v: float) -> Vector3:
		var p := Vector3(0.810 - 0.16 * u, 0, 0.84 + 0.16 * v)
		return Vector3(p.x, _curl(p.x, p.z) + 0.0002, p.z), Kit.HERE,
		P.m(k, &"linen", Color("654f40")), Vector2(0.16, 0.16))
	k.build(root, "BoundWoolRug", Kit.HERE, false)
	Kit.solid(root, Vector3(1.62, 0.009, 2.0), Kit.put(4.96, 0.0045, -3.18), &"carpet", Mats.color(&"carpet", Color("7c7160")))
	_cables(root)
	_bin(root)


static func _curl(x: float, z: float) -> float:
	var corner := maxf(0, (x - 0.67) / 0.14) * maxf(0, (z - 0.86) / 0.14)
	return 0.012 * corner * corner


static func _rug_point(side: int, u: float, inset: float, lift := 0.0) -> Vector3:
	var x := 0.810 - inset
	var z := 1.0 - inset
	var along := (2.0 * u - 1.0) * (1.0 if side < 2 else -1.0)
	if side % 2 == 0:
		x *= along
		if side == 2: z = -z
	else:
		z *= -along
		if side == 3: x = -x
	return Vector3(x, 0.009 + _curl(x, z) + lift, z)


static func _diamond(k: Kit, side: int, u: float, width: float, depth: float, tint: Color, lift: float) -> void:
	k.quad(_rug_point(side, u, 0.071 + depth, lift), _rug_point(side, u + width, 0.071, lift),
		_rug_point(side, u, 0.071 - depth, lift), _rug_point(side, u - width, 0.071, lift), P.m(k, &"linen", tint))


static func _cables(root: Node3D) -> void:
	var k := Kit.new()
	var centre := Vector3(4.99, 0.02, -4.80)
	P.board(root, k, Vector3(0.34, 0.040, 0.066), Transform3D(Basis.IDENTITY, centre), &"plastic", P.CREAM)
	# Moulded lower shell, seam, four receptacles and a recessed rocker.
	var charcoal := Color("454c51")
	k.slab(Vector3(0.341, 0.002, 0.067), 0.012, Vector3(4.99, 0.012, -4.80), P.m(k, &"rubber", Color("a89882")), 0.0003)
	for i in 4:
		var x := 4.87 + 0.071 * i
		k.slab(Vector3(0.043, 0.002, 0.049), 0.012, Vector3(x, 0.040, -4.8), P.m(k, &"plastic", Color("ad9e89")), 0.0004)
		k.slab(Vector3(0.039, 0.0016, 0.045), 0.010, Vector3(x, 0.0412, -4.8), P.m(k, &"plastic", Color("f0eede")), 0.0004)
		if i == 3:
			for s: float in [-1, 1]:
				k.box(Vector3(0.0025, 0.0005, 0.0078), Vector3(x + 0.0065 * s, 0.0421, -4.805), P.m(k, &"plastic", P.INK), 0)
			k.cylinder(0.0027, 0.0006, Vector3(x, 0.042, -4.792), P.m(k, &"plastic", P.INK), 0)
			continue
		var coat := charcoal if i != 1 else Color("7d8582")
		k.slab(Vector3(0.036, 0.028, 0.039), 0.007, Vector3(x, 0.0555, -4.80), P.m(k, &"plastic", coat), 0.002)
		k.slab(Vector3(0.0366, 0.0016, 0.0396), 0.007, Vector3(x, 0.050, -4.80), P.m(k, &"rubber", P.INK), 0.0003)
		for j in 3:
			k.box(Vector3(0.019, 0.0012, 0.0016), Vector3(x, 0.0695, -4.810 + j * 0.004), P.m(k, &"rubber", coat), 0.0004)
		k.lathe([[0.008, 0], [0.007, 0.007], [0.005, 0.008], [0.005, 0.014], [0.003, 0.015]],
				Kit.put(x, 0.06, -4.782, 0, 90), P.m(k, &"rubber", coat), 0, 10)
		# The first run passes through an inline adapter. Route the other
		# two round the ends of the strip without ever piercing its shell.
		var cable := P.m(k, &"rubber", coat)
		if i == 0:
			k.tube([Vector3(x, 0.06, -4.77), Vector3(x, 0.06, -4.751), Vector3(4.86, 0.044, -4.708),
					Vector3(4.816, 0.016, -4.68), Vector3(4.77, 0.015, -4.68)], 0.0033, Kit.HERE, cable, true, 0, 8)
			k.tube([Vector3(4.67, 0.015, -4.68), Vector3(4.639, 0.015, -4.68), Vector3(4.616, 0.011, -4.706),
					Vector3(4.641, 0.006, -4.786), Vector3(4.724, 0.004, -4.866), Vector3(4.90, 0.004, -4.895),
					Vector3(4.943, 0.011, -4.904), Vector3(4.96, 0.039, -4.91), Vector3(4.96, 0.078, -4.91)], 0.0033, Kit.HERE, cable, true, 0, 8)
		else:
			var spread := (2 - i) * 0.049
			var turn := 5.208 + spread
			k.tube([Vector3(x, 0.06, -4.77), Vector3(x, 0.06, -4.749), Vector3(x + 0.014, 0.028, -4.694),
					Vector3(x + 0.068, 0.007, -4.656 + spread), Vector3(5.137, 0.004, -4.66 + spread),
					Vector3(turn, 0.004, -4.731 + spread), Vector3(turn, 0.004, -4.849 - spread),
					Vector3(5.153, 0.006, -4.878 - spread), Vector3(x + 0.12, 0.012, -4.898 - spread * 0.48),
					Vector3(x + 0.09, 0.039, -4.91), Vector3(x + 0.09, 0.078, -4.91)], 0.0033, Kit.HERE, cable, true, 0, 8)
		var grommet := P.DESK + Vector3(0.060 + i * 0.071, P.TOP - 0.044, -0.345)
		k.tube([Vector3(grommet.x, 0.077, grommet.z), grommet], 0.0033, Kit.HERE, cable, false, 0, 8)
	k.slab(Vector3(0.03, 0.004, 0.046), 0.006, Vector3(5.13, 0.04, -4.80), P.m(k, &"rubber", P.INK), 0.001)
	var switch := Kit.put(5.13, 0.043, -4.80, 0, 9)
	k.slab(Vector3(0.023, 0.009, 0.036), 0.003, switch, P.m(k, &"gloss", Color("c84027")), 0.001)
	k.box(Vector3(0.0013, 0.0005, 0.007), switch * Kit.put(0, 0.0046, -0.008), P.m(k, &"plastic", P.CREAM), 0)
	k.lathe([[0.0028, 0.0045], [0.003, 0.0048], [0.004, 0.0048], [0.004, 0.0045]], switch * Kit.put(0, 0, 0.008),
			P.m(k, &"plastic", P.CREAM), 0, 12)
	_adapter(k, charcoal)
	# Keep the straight run above the floor and curve up to the existing wall plug.
	k.tube([Vector3(4.823, 0.02, -4.80), Vector3(4.796, 0.02, -4.80), Vector3(4.76, 0.014, -4.828),
			Vector3(4.664, 0.006, -4.919), Vector3(4.552, 0.005, -4.94), Vector3(3.475, 0.005, -4.948),
			Vector3(3.439, 0.009, -4.95), Vector3(3.411, 0.025, -4.95), Vector3(3.4, 0.06, -4.951),
			Vector3(3.40, 0.265, -4.951)], 0.004, Kit.HERE, P.m(k, &"rubber", P.CREAM), false, 0, 8)
	k.tube([Vector3(4.82, 0.02, -4.80), Vector3(4.801, 0.02, -4.80)], [0.008, 0.005], Kit.HERE, P.m(k, &"rubber", P.CREAM), false, 1, 10)
	var mesh := k.build(root, "PowerStripAndCableNest")
	if Kit.keep:
		var shade := Kit.new()
		shade.box(Vector3(0.34, 0.04, 0.066), centre, &"plastic", 0)
		shade.box(Vector3(0.18, 0.03, 0.037), Vector3(4.941, 0.055, -4.8), &"plastic", 0)
		shade.box(Vector3(0.105, 0.028, 0.052), Vector3(4.72, 0.014, -4.68), &"plastic", 0)
		mesh.set_meta(&"kit", shade)


static func _adapter(k: Kit, coat: Color) -> void:
	var at := Kit.put(4.72, 0.014, -4.68)
	k.box(Vector3(0.105, 0.028, 0.052), at, P.m(k, &"plastic", coat), 0.004)
	k.slab(Vector3(0.106, 0.0012, 0.053), 0.004, at, P.m(k, &"rubber", P.INK), 0.0002)
	for s: float in [-1, 1]:
		k.tube([Vector3(s * 0.051, 0.001, 0), Vector3(s * 0.066, 0.001, 0)], [0.006, 0.0042],
				at, P.m(k, &"rubber", coat), false, 1, 9)
	for i in 10:
		k.box(Vector3(0.0016, 0.0006, 0.029), at * Kit.put(-0.018 + i * 0.004, 0.014, 0), P.m(k, &"rubber", P.INK), 0)
	k.cylinder(0.002, 0.001, at * Kit.put(0.039, 0.014, 0), P.m(k, &"gloss", Color("acd17e")), 0)


static func _bin(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(3.88, 0, -3.48)
	# Pressed foot with a raised crimp, rolled top edge and welded diamond mesh.
	# Sloping strands terminate inside the returns. The paper rests at 9 mm.
	k.lathe([[0, 0], [0.105, 0], [0.109, 0.002], [0.111, 0.006], [0.111, 0.016],
		[0.110, 0.018], [0.107, 0.018], [0.106, 0.016], [0.106, 0.010], [0.101, 0.009], [0, 0.009]],
		Kit.HERE, P.m(k, &"black_metal"), 0, 36)
	k.lathe([[0.123, 0.273], [0.128, 0.273], [0.128, 0.278], [0.129, 0.279], [0.129, 0.283],
		[0.1275, 0.285], [0.124, 0.285], [0.122, 0.283], [0.122, 0.280], [0.123, 0.278], [0.123, 0.273]],
		Kit.HERE, P.m(k, &"black_metal"), 0, 36)
	var shade := Kit.new()
	shade.frame = k.frame
	for i in 24:
		for side: float in [-1.0, 1.0]:
			var strand: Array[Vector3] = []
			for j in 7:
				var a := TAU * (i + j * 0.5 * side) / 24.0
				var r := lerpf(0.1084, 0.1253, j / 6.0) + side * 0.0006
				strand.append(Vector3(cos(a) * r, lerpf(0.015, 0.276, j / 6.0), sin(a) * r))
			k.tube(strand, 0.00115, Kit.HERE, P.m(k, &"black_metal"), false, 0, 4)
			if Kit.keep and i % 3 == 0:
				shade.tube([strand[0], strand[3], strand[6]], 0.0018, Kit.HERE, &"black_metal", false, 0, 3)
	var node := k.build(root, "WireWastebasket")
	if Kit.keep:
		shade.lathe([[0, 0], [0.11, 0], [0.11, 0.014], [0, 0.014]], Kit.HERE, &"black_metal", 0, 14)
		shade.lathe([[0.127, 0.273], [0.127, 0.285], [0.123, 0.285], [0.123, 0.273]], Kit.HERE, &"black_metal", 0, 16)
		node.set_meta(&"kit", shade)
	Kit.solid(root, Vector3(0.216, 0.009, 0.216), k.frame * Kit.put(0, 0.0045, 0), &"metal", Mats.color(&"black_metal"))
	# Four thin boxes retain a hollow inside instead of making paper float on an invisible lid.
	for side: float in [-1.0, 1.0]:
		Kit.solid(root, Vector3(0.009, 0.285, 0.24), k.frame * Kit.put(side * 0.123, 0.1425, 0), &"metal", Mats.color(&"black_metal"))
		Kit.solid(root, Vector3(0.24, 0.285, 0.009), k.frame * Kit.put(0, 0.1425, side * 0.123), &"metal", Mats.color(&"black_metal"))


static func boxes(root: Node3D) -> void:
	_box(root, Kit.put(5.35, 0, -1.85), Vector3(0.58, 0.40, 0.55), true)                 # with a free way to the door
	_box(root, Kit.put(6.26, 0, -1.36), Vector3(0.48, 0.34, 0.48), false)


## An open box is a thing of its own, a cat can ride in it: Sled.
static func _box(root: Node3D, f: Transform3D, s: Vector3, opened: bool, named := "moving box") -> void:
	if opened:
		Sled.box(root, f, s, named)
		return
	var k := Kit.new()
	k.frame = f
	P.block(root, k, Vector3(s.x, 0.008, s.z), Kit.put(0, 0.004, 0), &"cardboard")
	for side: float in [-1.0, 1.0]:
		P.block(root, k, Vector3(0.008, s.y, s.z), Kit.put(side * (s.x * 0.5 - 0.004), s.y * 0.5, 0), &"cardboard")
		P.block(root, k, Vector3(s.x - 0.016, s.y, 0.008), Kit.put(0, s.y * 0.5, side * (s.z * 0.5 - 0.004)), &"cardboard")
	P.block(root, k, Vector3(s.x, 0.008, s.z), Kit.put(0, s.y + 0.004, 0), &"cardboard")
	# Preserve the 0.55 mm under the loose inventory book. A dark pinch
	# down the packing tape shows where the two lid flaps meet.
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.026, 0.0005, s.z - 0.004), Vector3(side * 0.014, s.y + 0.0083, 0), P.m(k, &"plastic", Color("b69b72")), 0)
	k.box(Vector3(0.002, 0.0005, s.z - 0.004), Vector3(0, s.y + 0.0083, 0), P.m(k, &"plastic", Color("8d7557")), 0)
	for side: float in [-1.0, 1.0]:
		k.frame = f * Kit.put(0, 0, side * s.z * 0.5, 0 if side > 0 else 180)
		_tape_end(k, s.y, side)
		# Dark channels and torn flutes inside the corrugated lid edge.
		for sign_x: float in [-1.0, 1.0]:
			var x := sign_x * 0.132
			k.box(Vector3(0.207, 0.004, 0.0006), Vector3(x, s.y + 0.004, 0), P.m(k, &"cardboard", Color("997451")), 0)
			for j in 31:
				var tip := Vector3(x - 0.102 + j * 0.0066, s.y + 0.002, 0.0005)
				var offset := Vector3(0.0028, 0.004, 0)
				k.quad(tip + offset, tip + offset + Vector3.RIGHT * 0.0013, tip + Vector3.RIGHT * 0.0013, tip,
					P.m(k, &"cardboard", Color("eac493")))
		if side < 0:
			_packing_label(k)
			_up_arrows(k, 0.160, 0.082)
		k.frame = f * Kit.put(side * s.x * 0.5, 0, 0, side * 90)
		# The hand hole has a dark finger recess and an inward-folded upper edge.
		k.extrude(Kit.round_rect(0.110, 0.029, 0.013, 4), 0.0009, Vector3(0, 0.264, 0),
			P.m(k, &"cardboard", Color("191916")), 0)
		k.extrude(Kit.round_rect(0.100, 0.015, 0.006, 3), 0.0006, Vector3(0, 0.270, 0.0006),
			P.m(k, &"cardboard", Color("866c53")), 0)
		k.box(Vector3(0.083, 0.0017, 0.001), Vector3(0, 0.2625, 0.0008), P.m(k, &"cardboard", Color("e5c09d")), 0)
		if side < 0:
			_up_arrows(k, -0.151, 0.082)
			k.frame = k.frame * Kit.put(0.118, 0.062, 0.00045, 0, 90)
			OfficeTech.stamp(k, Vector3.ZERO, "04 / 12", Color("664e3f"), 0.0042, &"cardboard")
	k.frame = f
	var node := k.build(root, "SealedMovingBox")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = f
		shade.box(Vector3(s.x, s.y + 0.008, s.z), Vector3(0, s.y * 0.5 + 0.004, 0), &"cardboard", 0)
		node.set_meta(&"kit", shade)
	root.set_meta("scratch", true)


static func _tape_end(k: Kit, y: float, side: float) -> void:
	var top := y + 0.00855
	var length := 0.095 if side < 0 else 0.066
	for i in 10:
		var left := (i - 5) * 0.0054
		var right := left + 0.0054
		var crease := i == 2 or i == 8
		var tape := P.m(k, &"plastic", Color("ac916b") if crease else Color("b69b72"))
		var a := Vector3(left, top - 0.003, 0.00055)
		var b := Vector3(right, top - 0.003, 0.00055)
		k.quad(Vector3(left, top, -0.002), Vector3(right, top, -0.002), b, a, tape)
		var tip := Vector3(0.007 * side, -length, 0.0002)
		var end_a := a + tip + Vector3.UP * 0.002 * sin(i * 2.3)
		var end_b := b + tip + Vector3.UP * 0.002 * sin((i + 1) * 2.3)
		k.quad(a, b, end_b, end_a, tape)


static func _up_arrows(k: Kit, x: float, y: float) -> void:
	for side: float in [-1.0, 1.0]:
		k.extrude([[-0.005, 0], [0.005, 0], [0.005, 0.031], [0.013, 0.031], [0, 0.049],
			[-0.013, 0.031], [-0.005, 0.031]], 0.0003, Vector3(x + 0.018 * side, y, 0.0004),
			P.m(k, &"cardboard", Color("684f3f")), 0)
	k.box(Vector3(0.067, 0.005, 0.0005), Vector3(x, y - 0.006, 0.0003), P.m(k, &"cardboard", Color("684f3f")), 0)


static func _packing_label(k: Kit) -> void:
	var face := k.frame
	k.frame = face * Kit.put(-0.082, 0.172, 0.00055, 0, 0, 3)
	k.box(Vector3(0.196, 0.115, 0.0008), Kit.HERE, P.m(k, &"plastic", P.CREAM), 0)
	k.box(Vector3(0.174, 0.034, 0.0004), Vector3(0, 0.031, 0.0006), P.m(k, &"plastic", P.GREEN), 0)
	for i in 25:
		var width := 0.0027 if i % 4 in [1, 2] else 0.0013
		var a := Vector3(-0.087 + 0.004 * i, -0.023, 0.00075)
		var b := a + Vector3.RIGHT * width
		k.quad(a, b, b + Vector3.DOWN * 0.023, a + Vector3.DOWN * 0.023, P.m(k, &"plastic", P.INK))
	k.frame = k.frame * Kit.put(0, 0, 0.00105, 0, 90)
	OfficeTech.stamp(k, Vector3(0, 0, -0.031), "STUDY", P.CREAM, 0.0041)
	OfficeTech.stamp(k, Vector3(-0.040, 0, 0.005), "BOOKS", P.INK, 0.0039)
	OfficeTech.stamp(k, Vector3(0.055, 0, 0.021), "04", P.RUST, 0.0078)
	k.frame = face


static func guitar(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(4.22, 0, -1.48)
	var base := k.frame
	var room := base * Kit.put(0, 0, 0, 180)
	# The instrument faces the room, leaning back on the padded stand.
	# Work in soundboard coordinates, with +Z toward the strings.
	var lean := Kit.put(0, 0.350, -0.003, 0, -4.15) * Kit.put(0, -0.350, 0)
	var shade := Kit.new()
	k.frame = room * lean
	shade.frame = k.frame
	_soundbox(k, shade)
	_neck(k)
	_bridge(k)
	_headstock(k)
	if Kit.keep:
		shade.box(Vector3(0.050, 0.36, 0.027), Vector3(0, 0.750, 0.025), &"walnut", 0)
		shade.box(Vector3(0.078, 0.126, 0.018), Kit.put(0, 0.982, 0.019, 0, -8), &"walnut", 0)
	k.frame = room
	shade.frame = room
	_stand(k, shade, lean)
	k.frame = base
	var node := k.build(root, "GuitarAndStand")
	if Kit.keep: node.set_meta(&"kit", shade)
	Kit.solid(root, Vector3(0.32, 0.45, 0.09), k.frame * Kit.put(0, 0.35, 0), &"wood", Mats.color(&"walnut"))
	Kit.solid(root, Vector3(0.066, 0.51, 0.030), k.frame * Kit.put(0, 0.79, 0.02), &"wood", Mats.color(&"walnut"))


## Four tangent-continuous curves from the tail to the neck, mirrored about the centre seam.
static func _soundbox(k: Kit, shade: Kit) -> void:
	var controls := [Vector2(0, 0.125), Vector2(0.097, 0.125), Vector2(0.16, 0.166), Vector2(0.16, 0.253),
		Vector2(0.16, 0.331), Vector2(0.094, 0.340), Vector2(0.094, 0.401),
		Vector2(0.094, 0.436), Vector2(0.125, 0.446), Vector2(0.125, 0.491),
		Vector2(0.125, 0.547), Vector2(0.068, 0.575), Vector2(0, 0.575)]
	var edge: Array[Vector2] = []
	for i in 4:
		var j := i * 3
		var start: Vector2 = controls[j]
		for t in 8:
			edge.append(start.bezier_interpolate(controls[j + 1], controls[j + 2], controls[j + 3], t / 8.0))
	edge.append(controls[-1])
	for i in range(edge.size() - 2, 0, -1):
		edge.append(Vector2(-edge[i].x, edge[i].y))
	var path: Array[Vector3] = []
	var simple: Array[Vector2] = []
	for i in edge.size():
		path.append(Vector3(edge[i].x, edge[i].y, 0))
		if i % 4 == 0: simple.append(edge[i])
	if Kit.keep: shade.extrude(simple, 0.076, Vector3(0, 0, -0.004), &"walnut", 0)
	# Hollow walnut ribs and back. A cream binding and dark purfling wrap the top.
	k.extrude(edge, 0.004, Vector3(0, 0, -0.040), P.m(k, &"walnut", Color("c69f90")), 0.0016, true)
	# Share normals around the bent outer rib. The inside return stays crisp.
	k.sheet(path.size(), 1, func(u: float, v: float) -> Vector3:
		var i := roundi(u * path.size()) % path.size()
		var outward := (path[(i + 1) % path.size()] - path[i - 1]).cross(Vector3.BACK).normalized()
		return path[i] + outward * (0.0002 * v) + Vector3.BACK * lerpf(0.032, -0.0405, v),
		Kit.HERE, P.m(k, &"walnut", Color("cf9c87")), Vector2(1.23, 0.0725))
	k.trim([[0, 0.032], [-0.002, 0.032], [-0.002, -0.039]],
		path, Vector3.BACK, P.m(k, &"walnut", Color("cf9c87")), true, 0)
	k.trim([[0.0002, 0.030], [0.0004, 0.033], [-0.0008, 0.0345], [-0.003, 0.0345], [-0.003, 0.033]],
		path, Vector3.BACK, P.m(k, &"plastic", Color("e4cc99")), true, 0)
	k.trim([[-0.0027, 0.03435], [-0.0046, 0.03435]], path, Vector3.BACK, P.m(k, &"walnut", Color("695040")), true, 0)
	_top_plate(k, edge)
	var hole := Kit.put(0, 0.412, 0, 0, 90)
	k.lathe([[0.044, 0.0343], [0.042, 0.0342], [0.0418, 0.0335], [0.0418, 0.030]], hole, P.m(k, &"oak"), 0, 40)
	for ring: Vector2 in [Vector2(0.047, 0.0455), Vector2(0.0535, 0.0485), Vector2(0.0562, 0.055)]:
		k.lathe([[ring.x, 0.0343], [ring.y, 0.0343]], hole, P.m(k, &"walnut", Color("563c36")), 0, 48)
	for i in 36:
		var a := i * TAU / 36.0
		var centre := Vector3(0.051 * cos(a), 0.412 + 0.051 * sin(a), 0.03455)
		var along := Vector3(-sin(a), cos(a), 0) * 0.0034
		var across := Vector3(cos(a), sin(a), 0) * 0.0018
		k.quad(centre + along, centre + across, centre - along, centre - across,
			P.m(k, &"plastic", Color("d7c99c") if i % 2 else Color("a9b9a7")))
	# Teardrop guard follows the outside of the rosette, on the treble side.
	k.extrude([[0.021, 0.354], [0.031, 0.360], [0.041, 0.368], [0.049, 0.377], [0.055, 0.388],
		[0.059, 0.400], [0.060, 0.412], [0.059, 0.424], [0.055, 0.436], [0.049, 0.447],
		[0.041, 0.457], [0.040, 0.464], [0.044, 0.473], [0.049, 0.476], [0.054, 0.474],
		[0.060, 0.466], [0.070, 0.448], [0.075, 0.430], [0.077, 0.395], [0.084, 0.356],
		[0.084, 0.347], [0.082, 0.339], [0.078, 0.332], [0.072, 0.328], [0.064, 0.327],
		[0.055, 0.329], [0.030, 0.339], [0.023, 0.344], [0.020, 0.349]],
		0.001, Vector3(0, 0, 0.03455), P.m(k, &"walnut", Color("754339")), 0.00035)
	k.lathe([[0.003, 0], [0.003, 0.004], [0.006, 0.006], [0.006, 0.008], [0, 0.008]],
		Kit.put(0, 0.126, -0.005, 0, 180), P.m(k, &"brushed_metal"), 0, 10)


## A true open sound hole. Map the top in one piece so its grain runs up the instrument.
static func _top_plate(k: Kit, edge: Array[Vector2]) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var centre := Vector2(0, 0.412)
	var grain := k.frame.basis.y
	for i in edge.size():
		var a := i * 2
		var b := (a + 2) % (edge.size() * 2)
		for point: Vector2 in [edge[i], centre + (edge[i] - centre).normalized() * 0.043]:
			v.append(Vector3(point.x, point.y, 0.034))
			n.append(Vector3.BACK)
			t.append(Vector4(grain.x, grain.y, grain.z, 1.0))
			uv.append(Vector2(point.y, point.x))
		tri.append(Vector3(a, a + 1, b))
		tri.append(Vector3(b, a + 1, b + 1))
	k.raw(P.m(k, &"oak", Color("ffe6c0")), k.frame, v, n, t, uv, tri)


## The open string length runs from the saddle to the nut. The 12th fret bisects it.
static func _fret(n: int) -> float:
	return 0.286 + 0.636 * pow(2.0, -n / 12.0)


static func _neck(k: Kit) -> void:
	# Rounded neck, flared heel and a single tapered fingerboard over the body joint.
	k.sheet(10, 1, func(u: float, v: float) -> Vector3:
		var angle := PI * (u - 0.5)
		return Vector3(lerpf(0.0273, 0.022, v) * sin(angle), lerpf(0.570, 0.925, v), 0.0345 - lerpf(0.022, 0.018, v) * cos(angle)),
		Kit.HERE, P.m(k, &"walnut"), Vector2(0.080, 0.355))
	k.lathe([[0.023, 0], [0.024, 0.012], [0.021, 0.025], [0.017, 0.042], [0.013, 0.058], [0, 0.058]],
		Kit.put(0, 0.568, 0.004), P.m(k, &"walnut"), 0, 14)
	k.extrude([[-0.029, 0.481], [0.029, 0.481], [0.022, 0.921], [-0.022, 0.921]],
		0.005, Vector3(0, 0, 0.0364), P.m(k, &"walnut", Color("423b39")), 0.0005, true)
	for i in range(1, 21):
		var y := _fret(i)
		var half := lerpf(0.0286, 0.0218, (y - 0.481) / 0.44)
		k.tube([Vector3(-half, y, 0.0389), Vector3(half, y, 0.0389)], 0.00085, Kit.HERE,
			P.m(k, &"brushed_metal", Color("dfd7b8")), false, 0, 6)
		if i in [3, 5, 7, 9, 12, 15, 17, 19]:
			var centre := (y + _fret(i - 1)) * 0.5
			for x: float in ([-0.009, 0.009] if i == 12 else [0.0]):
				k.lathe([[0.0027, 0], [0, 0]], Kit.put(x, centre, 0.0392, 0, 90), P.m(k, &"plastic", P.CREAM), 0, 10)
	k.box(Vector3(0.045, 0.005, 0.007), Vector3(0, 0.923, 0.0378), P.m(k, &"plastic", P.CREAM), 0.0007)


static func _bridge(k: Kit) -> void:
	var bridge := [[-0.063, 0.006], [-0.060, -0.004], [-0.044, -0.005], [-0.031, -0.013], [0.031, -0.013],
		[0.044, -0.005], [0.060, -0.004], [0.063, 0.006], [0.059, 0.012], [-0.059, 0.012]]
	k.extrude(bridge, 0.009, Vector3(0, 0.279, 0.038), P.m(k, &"walnut", Color("6b4941")), 0.0012)
	k.box(Vector3(0.067, 0.003, 0.004), Kit.put(0, 0.286, 0.044, 0, 0, 2.0), P.m(k, &"plastic", P.CREAM), 0.0005)
	for i in 6:
		var x := (i - 2.5) * 0.0107
		k.lathe([[0.003, 0], [0.003, 0.001], [0.002, 0.0022], [0, 0.0022]],
			Kit.put(x, 0.274, 0.0423, 0, 90), P.m(k, &"plastic", P.CREAM), 0, 9)
		k.lathe([[0.0012, 0], [0, 0]], Kit.put(x, 0.274, 0.0447, 0, 90), P.m(k, &"plastic", P.INK), 0, 8)


## Three machines per side. Each string passes over both saddle and nut
## before meeting the inner side of a separate post on the pitched head.
static func _headstock(k: Kit) -> void:
	var guitar_frame := k.frame
	var head := Kit.put(0, 0.922, 0.025, 0, -8)
	var profile := [[-0.022, -0.005], [0.022, -0.005], [0.024, 0.006], [0.033, 0.016], [0.032, 0.088],
		[0.034, 0.111], [0.029, 0.118], [0.012, 0.117], [0, 0.122], [-0.012, 0.117], [-0.029, 0.118],
		[-0.034, 0.111], [-0.032, 0.088], [-0.033, 0.016], [-0.024, 0.006]]
	k.extrude(profile, 0.019, head, P.m(k, &"walnut", Color("a88678")), 0.0018, true)
	k.frame = guitar_frame * head
	# A small three-leaf pearl inlay.
	for s: float in [-1.0, 0.0, 1.0]:
		var top := Vector3(s * 0.013, 0.114 - absf(s) * 0.007, 0.0099)
		var base := Vector3(0, 0.097, 0.0099)
		var mid := top.lerp(base, 0.4)
		var offset := Vector3(0.003, -0.003 * s, 0)
		k.quad(top, mid + offset, base, mid - offset, P.m(k, &"plastic", Color("d5d5bd")))
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		var row := i if i < 3 else 5 - i
		var x := (0.021 - row * 0.002) * side
		var y := 0.025 + row * 0.031
		var post := Kit.put(x, y, 0, 0, 90)
		k.lathe([[0, -0.016], [0.007, -0.015], [0.007, -0.009], [0.0057, 0.009], [0.0057, 0.011],
			[0.003, 0.012], [0.003, 0.017], [0.0034, 0.018], [0.0029, 0.019], [0, 0.019]],
			post, P.m(k, &"brushed_metal"), 0, 9)
		k.lathe([[0.003, 0.012], [0.0034, 0.0125], [0.0034, 0.0145], [0.003, 0.015]],
			post, P.m(k, &"brass"), 0, 8)
		k.tube([Vector3(x, y, -0.012), Vector3(0.045 * side, y, -0.012)], 0.0023,
			Kit.HERE, P.m(k, &"brushed_metal"), false, 0, 6)
		k.sphere(Vector3(0.006, 0.009, 0.0045), Kit.put(side * 0.046, y, -0.012, 0, sin(i * 2.0) * 54),
			P.m(k, &"brushed_metal"), 8)
		k.frame = guitar_frame
		var pin := (i - 2.5) * 0.0107
		var wire: float = [0.00071, 0.00061, 0.00049, 0.00040, 0.00032, 0.00026][i]
		k.tube([Vector3(pin, 0.275, 0.043), Vector3(pin, 0.286 + 0.035 * pin, 0.0462),
			Vector3((i - 2.5) * 0.007, 0.922, 0.0414), head * Vector3(x - side * 0.0028, y, 0.014)],
			wire, Kit.HERE, P.m(k, &"brass" if i < 4 else &"brushed_metal"), false, 0, 5)
		k.frame = guitar_frame * head
	k.frame = guitar_frame


## Three rubber feet, a centre pivot and two bent cradles underneath the lower bout.
## The padded yoke follows the neck above the heel. The stand feet remain level.
static func _stand(k: Kit, shade: Kit, lean: Transform3D) -> void:
	var hub := Vector3(0, 0.089, -0.076)
	for s: float in [-1.0, 0.0, 1.0]:
		var foot := Vector3(s * 0.184, 0.014, -0.134 if s == 0.0 else 0.128)
		var leg := [hub, foot.lerp(hub, 0.10), foot]
		k.tube(leg, 0.009, Kit.HERE, P.m(k, &"black_metal"), false, 0, 8)
		k.lathe([[0, 0], [0.013, 0], [0.014, 0.002], [0.014, 0.017], [0.011, 0.022], [0, 0.022]],
			Vector3(foot.x, 0, foot.z), P.m(k, &"rubber", P.INK), 0, 10)
		if Kit.keep: shade.tube([hub, foot], 0.011, Kit.HERE, &"black_metal", false, 0, 5)
	var yoke := lean * Vector3(0, 0.645, -0.048)
	var mid := hub.lerp(yoke, 0.54)
	k.tube([hub, mid], 0.013, Kit.HERE, P.m(k, &"black_metal"), false, 0, 10)
	k.tube([mid, yoke], 0.009, Kit.HERE, P.m(k, &"brushed_metal"), false, 0, 8)
	k.lathe([[0, -0.019], [0.019, -0.016], [0.020, 0.016], [0.015, 0.019], [0.013, 0.019]],
		hub, P.m(k, &"black_metal"), 0, 12)
	k.lathe([[0.012, -0.012], [0.017, -0.010], [0.017, 0.010], [0.015, 0.013], [0.009, 0.013]],
		mid, P.m(k, &"rubber", P.INK), 0, 12)
	if Kit.keep: shade.tube([hub, yoke], 0.012, Kit.HERE, &"black_metal", false, 0, 6)
	var room := k.frame
	k.frame = room * lean
	var cradle := Vector3(0, 0.140, -0.084)
	k.tube([cradle, Vector3(0.0, 0.140, -0.060)], 0.017, Kit.HERE, P.m(k, &"black_metal"), false, 1, 8)
	k.lathe([[0.006, 0], [0.006, 0.002], [0, 0.002]], Kit.put(0, 0.14, -0.0603, 0, 90),
		P.m(k, &"brushed_metal"), 0, 8)
	k.tube([Vector3(0, 0.645, -0.048), Vector3(0, 0.645, 0.004)], 0.010,
		Kit.HERE, P.m(k, &"black_metal"), false, 0, 8)
	k.tube([Vector3(-0.036, 0.645, 0.061), Vector3(-0.036, 0.645, 0.017), Vector3(-0.028, 0.645, 0.006),
		Vector3(0.028, 0.645, 0.006), Vector3(0.036, 0.645, 0.017), Vector3(0.036, 0.645, 0.061)],
		0.009, Kit.HERE, P.m(k, &"rubber", P.INK), false, 1, 8)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.109
		var joint := Vector3(x, 0.140, -0.058)
		k.tube([cradle, joint, Vector3(x, 0.140, -0.034)], 0.008, Kit.HERE, P.m(k, &"black_metal"), false, 0, 8)
		k.tube([Vector3(x, 0.140, -0.051), Vector3(x, 0.140, 0.037), Vector3(x, 0.143, 0.048),
			Vector3(x, 0.151, 0.053), Vector3(x, 0.178, 0.056)], 0.0105, Kit.HERE, P.m(k, &"rubber", P.INK), false, 1, 9)
		if Kit.keep:
			shade.tube([lean * cradle, lean * joint, lean * Vector3(x, 0.14, 0.055)],
				0.010, Kit.HERE, &"black_metal", false, 0, 5)
	k.frame = room

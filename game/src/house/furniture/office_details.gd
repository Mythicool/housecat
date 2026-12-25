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
	# Flat under the castors, with rolled binding and a slightly lifted worn corner.
	k.sheet(36, 40, func(u: float, v: float) -> Vector3:
		var corner := pow(maxf(0.0, (u - 0.84) / 0.16), 2.0) * pow(maxf(0.0, (v - 0.88) / 0.12), 2.0)
		return Vector3((u - 0.5) * 1.62, 0.009 + corner * 0.012, (v - 0.5) * 2.0), Kit.HERE, P.m(k, &"carpet", Color("7c7160")), Vector2(1.62, 2.0), 0.007)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(1.60, 0.002, 0.025), Vector3(0, 0.010, side * 0.97), P.m(k, &"linen", Color("bca98a")), 0.0005)
		k.box(Vector3(0.023, 0.002, 1.92), Vector3(side * 0.79, 0.010, 0), P.m(k, &"linen", Color("bca98a")), 0.0005)
	k.build(root, "BoundWoolRug", Kit.HERE, false)
	Kit.solid(root, Vector3(1.62, 0.009, 2.0), Kit.put(4.96, 0.0045, -3.18), &"carpet", Mats.color(&"carpet", Color("7c7160")))
	_cables(root)
	_bin(root)


static func _cables(root: Node3D) -> void:
	var k := Kit.new()
	P.board(root, k, Vector3(0.34, 0.040, 0.066), Kit.put(4.99, 0.020, -4.80), &"plastic", P.CREAM)
	for i in 4:
		for side: float in [-1.0, 1.0]:
			k.cylinder(0.0025, 0.001, Vector3(4.87 + i * 0.071, 0.0405, -4.80 + side * 0.010), P.m(k, &"plastic", P.INK), 0.0)
	for i in 3:
		k.box(Vector3(0.040, 0.032, 0.036), Vector3(4.87 + i * 0.071, 0.057, -4.80), P.m(k, &"plastic", P.INK))
		var x := 4.87 + i * 0.071
		k.tube([Vector3(x, 0.07, -4.80), Vector3(x - 0.025, 0.03, -4.71), Vector3(x + 0.10, 0.014, -4.56), Vector3(x + 0.22, 0.014, -4.62), Vector3(x + 0.13, 0.014, -4.72), Vector3(x + 0.07, 0.10, -4.90), Vector3(x + 0.09, 0.73, -4.91)], 0.0032, Kit.HERE, P.m(k, &"rubber", P.INK), true, 1, 6)
	k.box(Vector3(0.015, 0.001, 0.024), Vector3(5.13, 0.041, -4.80), P.m(k, &"plastic", P.RUST))
	k.box(Vector3(0.105, 0.028, 0.052), Vector3(4.72, 0.014, -4.68), P.m(k, &"plastic", P.INK))
	# Keep the floor run linear: spline tangents at the rising socket otherwise dip below the floor.
	k.tube([Vector3(4.82, 0.02, -4.80), Vector3(4.70, 0.012, -4.87), Vector3(4.05, 0.012, -4.94), Vector3(3.40, 0.02, -4.94), Vector3(3.40, 0.28, -4.95)], 0.004, Kit.HERE, P.m(k, &"rubber", P.CREAM), false, 1, 6)
	k.build(root, "PowerStripAndCableNest")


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
	k.box(Vector3(0.054, 0.0005, s.z), Vector3(0, s.y + 0.0083, 0), P.m(k, &"plastic", Color("b69b72")), 0.0)
	for i in 4:
		k.box(Vector3(0.065 + (i % 2) * 0.022, 0.003, 0.0005), Vector3(-0.04, 0.16 + i * 0.018, s.z * 0.5 + 0.0004), P.m(k, &"cardboard", Color("5d503f")), 0.0)
	k.build(root, "SealedMovingBox")
	root.set_meta("scratch", true)


static func guitar(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(4.22, 0, -1.48)
	for side: float in [-1.0, 1.0]:
		k.rod(Vector3(0, 0.12, 0), Vector3(side * 0.19, 0.014, 0.14), 0.009, P.m(k, &"black_metal"))
		k.tube([Vector3(side * 0.11, 0.13, 0), Vector3(side * 0.11, 0.13, 0.10), Vector3(side * 0.11, 0.17, 0.12)], 0.010, Kit.HERE, P.m(k, &"rubber", P.INK), true, 1, 8)
	k.rod(Vector3(0, 0.018, -0.12), Vector3(0, 0.62, -0.075), 0.010, P.m(k, &"black_metal"))
	# A pinched continuous outline gives the body shoulders and a waist rather than two ellipsoids.
	var outline: Array[Vector2] = []
	for i in 64:
		var a := TAU * i / 64.0
		var y := 0.35 + cos(a) * 0.225
		var width := 0.17 - 0.073 * exp(-pow((y - 0.40) / 0.060, 2.0))
		outline.append(Vector2(sin(a) * width, y))
	k.extrude(outline, 0.085, Kit.put(0, 0, 0), P.m(k, &"walnut"), 0.006)
	k.extrude(outline, 0.004, Kit.put(0, 0, 0.045), P.m(k, &"oak"), 0.002)
	k.cylinder(0.044, 0.001, Kit.put(0, 0.418, 0.048, 0, 90), P.m(k, &"plastic", Color("171510")), 0.0)
	k.box(Vector3(0.050, 0.43, 0.022), Vector3(0, 0.73, 0.020), P.m(k, &"walnut"))
	k.box(Vector3(0.045, 0.39, 0.006), Vector3(0, 0.73, 0.035), P.m(k, &"black_metal"))
	k.box(Vector3(0.066, 0.125, 0.022), Kit.put(0, 0.98, 0.018, 0, -7), P.m(k, &"walnut"))
	k.box(Vector3(0.106, 0.016, 0.012), Vector3(0, 0.278, 0.050), P.m(k, &"walnut"))
	for i in 18:
		k.rod(Vector3(-0.023, 0.535 + i * 0.021, 0.039), Vector3(0.023, 0.535 + i * 0.021, 0.039), 0.0007, P.m(k, &"brass"))
	for i in 6:
		var x := (i - 2.5) * 0.006
		k.rod(Vector3(x, 0.28, 0.058), Vector3(x, 0.98, 0.042), 0.00035, P.m(k, &"brass"))
		k.sphere(Vector3(0.009, 0.005, 0.006), Vector3(-0.043 if i < 3 else 0.043, 0.95 + (i % 3) * 0.026, 0.018), P.m(k, &"brushed_metal"), 8)
	k.build(root, "GuitarAndStand")
	Kit.solid(root, Vector3(0.32, 0.45, 0.09), k.frame * Kit.put(0, 0.35, 0), &"wood", Mats.color(&"walnut"))
	Kit.solid(root, Vector3(0.066, 0.51, 0.030), k.frame * Kit.put(0, 0.79, 0.02), &"wood", Mats.color(&"walnut"))

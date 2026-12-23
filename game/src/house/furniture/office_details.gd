class_name OfficeDetails
extends RefCounted
## Attached notes, cloth, cables and the packing corner give the office its recent history.

const P := preload("res://src/house/furniture/office_parts.gd")


static func board(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(4.90, 1.82, -4.952)
	P.block(root, k, Vector3(1.12, 0.64, 0.016), Kit.HERE, &"cork")
	for x: float in [-0.57, 0.57]:
		k.box(Vector3(0.022, 0.684, 0.025), Vector3(x, 0, 0), P.m(k, &"oak"))
	for y: float in [-0.331, 0.331]:
		k.box(Vector3(1.16, 0.022, 0.025), Vector3(0, y, 0), P.m(k, &"oak"))
	for i in 6:
		var note := Kit.put(-0.43 + (i % 3) * 0.185, 0.17 - (i / 3) * 0.29, 0.010, 0, 0, -5.0 + i * 2.3)
		var c: Color = [Color("e6ce79"), Color("becfc0"), Color("e5b696")][i % 3]
		k.sheet(2, 5, func(u: float, v: float) -> Vector3:
			return Vector3((u - 0.5) * 0.14, (0.5 - v) * 0.18, 0.009 * v * v), note, P.m(k, &"paper", c), Vector2(0.14, 0.18), 0.0004)
		for j in 5:
			k.box(Vector3(0.065 + 0.012 * ((i + j) % 4), 0.0015, 0.0004), note * Kit.put(-0.006, 0.046 - j * 0.019, 0.003 + j * 0.0007), P.m(k, &"paper", Color("62665c")), 0.0)
		k.sphere(0.0035, note * Vector3(0, 0.077, 0.003), P.m(k, &"plastic", P.RUST), 8)
	# These are pinned prints, not loose props. Coloured paper geometry depicts coast and mountains.
	for i in 2:
		var f := Kit.put(0.33, 0.16 - i * 0.30, 0.012, 0, 0, 4.0 - i * 9.0)
		k.box(Vector3(0.23, 0.21, 0.0008), f, P.m(k, &"paper", P.CREAM), 0.0002)
		k.box(Vector3(0.204, 0.155, 0.0006), f * Kit.put(0, 0.012, 0.001), P.m(k, &"paper", Color("95b7c0")), 0.0)
		k.extrude([Vector2(-0.102, -0.065), Vector2(0.102, -0.065), Vector2(0.102, -0.01), Vector2(0.06, 0.025), Vector2(0.02, 0.005), Vector2(-0.03, 0.065), Vector2(-0.075, 0.01), Vector2(-0.102, 0.018)], 0.0003, f * Kit.put(0, 0.012, 0.0015), P.m(k, &"paper", Color("657f72") if i == 0 else Color("a29276")), 0.0)
		k.sphere(0.0035, f * Vector3(0, 0.098, 0.002), P.m(k, &"plastic", P.GREEN), 8)
	k.build(root, "CorkboardAndPinnedPrints")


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
	k.lathe([[0, 0], [0.107, 0], [0.110, 0.009], [0, 0.009]], Kit.HERE, P.m(k, &"black_metal"), 0.001, 28)
	for y: float in [0.016, 0.080, 0.15, 0.22, 0.285]:
		var ring: Array = []
		var radius := 0.108 + y * 0.065
		for i in 33:
			ring.append(Vector3(cos(TAU * i / 32.0) * radius, y, sin(TAU * i / 32.0) * radius))
		k.tube(ring, 0.002, Kit.HERE, P.m(k, &"black_metal"), false, 0, 5)
	for i in 28:
		var a := TAU * i / 28.0
		k.rod(Vector3(cos(a) * 0.108, 0.009, sin(a) * 0.108), Vector3(cos(a) * 0.127, 0.285, sin(a) * 0.127), 0.0014, P.m(k, &"black_metal"), 1)
	k.build(root, "WireWastebasket")
	Kit.solid(root, Vector3(0.216, 0.009, 0.216), k.frame * Kit.put(0, 0.0045, 0), &"metal", Mats.color(&"black_metal"))
	# Four thin boxes retain a hollow inside instead of making paper float on an invisible lid.
	for side: float in [-1.0, 1.0]:
		Kit.solid(root, Vector3(0.009, 0.285, 0.24), k.frame * Kit.put(side * 0.123, 0.1425, 0), &"metal", Mats.color(&"black_metal"))
		Kit.solid(root, Vector3(0.24, 0.285, 0.009), k.frame * Kit.put(0, 0.1425, side * 0.123), &"metal", Mats.color(&"black_metal"))


static func boxes(root: Node3D) -> void:
	_box(root, Kit.put(5.98, 0, -1.65), Vector3(0.58, 0.40, 0.55), true)
	_box(root, Kit.put(5.16, 0, -1.44), Vector3(0.48, 0.34, 0.48), false)


static func _box(root: Node3D, f: Transform3D, s: Vector3, opened: bool) -> void:
	var k := Kit.new()
	k.frame = f
	P.block(root, k, Vector3(s.x, 0.008, s.z), Kit.put(0, 0.004, 0), &"cardboard")
	for side: float in [-1.0, 1.0]:
		P.block(root, k, Vector3(0.008, s.y, s.z), Kit.put(side * (s.x * 0.5 - 0.004), s.y * 0.5, 0), &"cardboard")
		P.block(root, k, Vector3(s.x - 0.016, s.y, 0.008), Kit.put(0, s.y * 0.5, side * (s.z * 0.5 - 0.004)), &"cardboard")
	if opened:
		# Flaps fold out and down; the 56 x 53 cm interior remains entirely empty for a cat.
		for side: float in [-1.0, 1.0]:
			P.block(root, k, Vector3(0.15, 0.006, s.z - 0.012), Kit.put(side * (s.x * 0.5 + 0.053), s.y - 0.052, 0, 0, 0, -side * 35.0), &"cardboard")
			P.block(root, k, Vector3(s.x - 0.012, 0.006, 0.15), Kit.put(0, s.y - 0.052, side * (s.z * 0.5 + 0.053), 0, side * 35.0), &"cardboard")
	else:
		P.block(root, k, Vector3(s.x, 0.008, s.z), Kit.put(0, s.y + 0.004, 0), &"cardboard")
		k.box(Vector3(0.054, 0.0005, s.z), Vector3(0, s.y + 0.0083, 0), P.m(k, &"plastic", Color("b69b72")), 0.0)
	for i in 4:
		k.box(Vector3(0.065 + (i % 2) * 0.022, 0.003, 0.0005), Vector3(-0.04, 0.16 + i * 0.018, s.z * 0.5 + 0.0004), P.m(k, &"cardboard", Color("5d503f")), 0.0)
	k.build(root, "OpenMovingBox" if opened else "SealedMovingBox")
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

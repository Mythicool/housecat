class_name UtilityStorage
extends RefCounted
## Joinery, stored laundry and service equipment. Only fixed objects are meshed here.

const P := preload("res://src/house/furniture/utility_parts.gd")


static func worktop(root: Node3D) -> void:
	var k := Kit.new()
	k.slab(Vector3(1.28, 0.04, 0.57), 0.012, Vector3(-0.31, 0.88, -4.695), P.mat(k, &"oak"), 0.004)
	Kit.solid(root, Vector3(1.28, 0.04, 0.57), Vector3(-0.31, 0.88, -4.695), &"wood", Mats.color(&"oak"))
	# Wall cleats carry the board while leaving the appliance service gap open.
	for x: float in [-0.89, 0.28]:
		k.box(Vector3(0.038, 0.023, 0.51), Vector3(x, 0.8485, -4.715), P.mat(k, &"oak"))
	for i in 7:
		k.box(Vector3(0.015 + i * 0.003, 0.0003, 0.0007), Kit.put(-0.20 + i * 0.049, 0.9002, -4.49 - (i % 2) * 0.04, 11.0), P.mat(k, &"oak", Color(0.65, 0.66, 0.61)), 0)
	k.build(root, "OiledWorktop")


static func shelf(root: Node3D) -> void:
	var k := Kit.new()
	P.box(k, root, Vector3(1.26, 0.026, 0.26), Kit.put(-0.31, P.SHELF - 0.013, -4.85), &"painted_wood", Color(0.79, 0.83, 0.76))
	for x: float in [-0.80, 0.19]:
		k.box(Vector3(0.022, 0.20, 0.014), Vector3(x, 1.45, -4.973), P.mat(k, &"black_metal"))
		k.rod(Vector3(x, 1.35, -4.965), Vector3(x, 1.549, -4.735), 0.007, P.mat(k, &"black_metal"))
		k.box(Vector3(0.022, 0.011, 0.23), Vector3(x, 1.545, -4.85), P.mat(k, &"black_metal"))
		for y: float in [1.37, 1.52]:
			k.sphere(Vector3(0.004, 0.004, 0.002), Vector3(x, y, -4.963), P.mat(k, &"brushed_metal"), 8)
	k.build(root, "ShelfAndBrackets")


static func basket(root: Node3D) -> void:
	var b := Sled.of(root, Kit.put(-0.56, P.TOP, -4.695), "laundry basket")          # it slides off the counter, too
	b.add_to_group("warm_basket")
	b.set_meta("scratch", true)
	b.set_meta("warm", true)
	b.half = Vector2(0.245, 0.19)
	b.deck = 0.053
	b.rim = 0.225
	b.ways = [PI * 0.5, -PI * 0.5] as Array[float]
	b.words = "Curl up on the warm towels"
	b.hollow(Vector2(0.255, 0.20), 0.225)
	var k := Kit.new()
	# Low, sloping weave leaves a 46 x 35 cm opening for a curled-up cat.
	KitchenParts.loft(k, Vector2(0.49, 0.38), 0.060, [[-0.025, 0], [0, 0.012], [0.020, 0.225], [0.013, 0.232], [0.004, 0.226], [-0.012, 0.025], [-0.035, 0.018]], Kit.HERE, P.mat(k, &"wicker"), 0.002, 6, true)
	for i in 13:
		var y := 0.025 + i * 0.0155
		var path: Array[Vector3] = []
		for q: Vector2 in Kit.round_rect(0.49 + y * 0.16, 0.38 + y * 0.16, 0.063, 5):
			path.append(Vector3(q.x, y + 0.0015 * sin(q.x * 80), q.y))
		path.append(path[0])
		k.tube(path, 0.0025, Kit.HERE, P.mat(k, &"wicker", Color(1.12, 1.05, 0.89)), false, 0, 6)
	var outline := Kit.round_rect(0.50, 0.39, 0.063, 7)
	for i in outline.size():
		var q: Vector2 = outline[i]
		k.rod(Vector3(q.x * 0.90, 0.020, q.y * 0.90), Vector3(q.x * 1.06, 0.229, q.y * 1.06), 0.0025, P.mat(k, &"wicker", Color(0.87, 0.90, 0.93)))
	for sign_: float in [-1.0, 1.0]:
		k.tube([Vector3(sign_ * 0.265, 0.19, -0.064), Vector3(sign_ * 0.265, 0.255, -0.050), Vector3(sign_ * 0.265, 0.260, 0.045), Vector3(sign_ * 0.265, 0.19, 0.064)], 0.005, Kit.HERE, P.mat(k, &"wicker"), true, 0, 8)
	# A shallow soft nest, not a basket filled to the rim, keeps the inside usable.
	k.pillow(Vector3(0.43, 0.035, 0.31), Vector3(0, 0.0355, 0), P.mat(k, &"terry", Color(0.85, 0.79, 0.66)), 0.002)
	UtilityCloth.towel(k, Kit.put(-0.10, 0.058, -0.035, -12), Vector2(0.19, 0.24), Color(0.72, 0.78, 0.73))
	UtilityCloth.towel(k, Kit.put(0.07, 0.057, 0.02, 8), Vector2(0.18, 0.23), Color(0.91, 0.87, 0.77))
	k.build(b, "WovenLaundryBasket")
	b.solid(Vector3(0.46, 0.053, 0.35), Kit.put(0, 0.0265, 0), &"fabric", Mats.color(&"terry"))
	for sign_: float in [-1.0, 1.0]:
		b.solid(Vector3(0.018, 0.195, 0.40), Kit.put(sign_ * 0.250, 0.1275, 0), &"wood", Mats.color(&"wicker"))
		b.solid(Vector3(0.49, 0.195, 0.018), Kit.put(0, 0.1275, sign_ * 0.195), &"wood", Mats.color(&"wicker"))


static func ironing_board(root: Node3D) -> void:
	var k := Kit.new()
	# Lay the board's long axis upright with its padded face looking east.
	var f := Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(-1.455, 0.67, -3.13))
	k.frame = f
	var shape: Array[Vector2] = [Vector2(-0.15, -0.56), Vector2(0.15, -0.56), Vector2(0.16, 0.28), Vector2(0.12, 0.48), Vector2(0.04, 0.56), Vector2(-0.04, 0.56), Vector2(-0.12, 0.48), Vector2(-0.16, 0.28)]
	# extrude uses xy; this extra turn puts the outline in the board's xz plane.
	k.extrude(shape, 0.026, Kit.put(0, 0.02, 0, 0, -90), P.mat(k, &"cotton", Color(0.63, 0.72, 0.70)), 0.007)
	for i in 9:
		k.rod(Vector3(-0.15, 0.035, -0.47 + i * 0.10), Vector3(0.15, 0.035, -0.47 + i * 0.10), 0.0013, P.mat(k, &"cotton", Color(0.86, 0.86, 0.77)))
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.12, -0.030, -0.48), Vector3(s * 0.10, -0.035, 0.24), Vector3(s * 0.12, -0.03, 0.42)], 0.010, Kit.HERE, P.mat(k, &"brushed_metal"), false)
		k.cylinder(0.015, 0.036, Vector3(s * 0.12, -0.046, -0.47), P.mat(k, &"rubber", P.DARK))
	k.rod(Vector3(-0.13, -0.03, 0.25), Vector3(0.13, -0.03, 0.25), 0.010, P.mat(k, &"brushed_metal"))
	k.build(root, "FoldedIroningBoard")
	Kit.solid(root, Vector3(0.052, 1.12, 0.32), Vector3(-1.435, 0.67, -3.13), &"fabric", Mats.color(&"cotton", P.BLUE))


static func sack(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(-1.30, 0, -4.815)
	# The side gussets bulge below a pinched, twice-folded paper mouth.
	var bag := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var w := sin(PI * clampf(v * 0.90 + 0.05, 0, 1)) * 0.25 + 0.73
		var pinch := lerpf(1.0, 0.25, pow(v, 6))
		return Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.55) * 0.145 * w, 0.012 + v * 0.435, signf(sin(a)) * pow(absf(sin(a)), 0.55) * 0.12 * w * pinch)
	k.sheet(32, 18, bag, Kit.HERE, P.mat(k, &"paper", Color(0.66, 0.48, 0.29)), Vector2(0.80, 0.44), 0.001)
	k.box(Vector3(0.235, 0.025, 0.024), Kit.put(0, 0.455, 0, 0, 0, -3), P.mat(k, &"paper", Color(0.59, 0.40, 0.24)), 0.004)
	k.box(Vector3(0.185, 0.20, 0.004), Vector3(0, 0.25, 0.113), P.mat(k, &"paper", Color(0.30, 0.42, 0.34)), 0.005)
	# Embossed cat-face emblem reads without requiring a printed image.
	k.sphere(Vector3(0.034, 0.029, 0.002), Vector3(0, 0.27, 0.117), P.mat(k, &"paper", Color(0.84, 0.77, 0.56)), 16)
	for s: float in [-1.0, 1.0]:
		k.extrude([Vector2(-0.013, 0), Vector2(0.013, 0), Vector2(0, 0.026)], 0.002, Vector3(s * 0.024, 0.287, 0.118), P.mat(k, &"paper", Color(0.84, 0.77, 0.56)), 0.0005)
	for i in 4:
		k.box(Vector3(0.12 - i * 0.015, 0.003, 0.002), Vector3(0, 0.19 - i * 0.011, 0.117), P.mat(k, &"paper", Color(0.78, 0.75, 0.60)), 0)
	k.build(root, "GussetedCatFoodSack")
	Kit.solid(root, Vector3(0.28, 0.43, 0.23), Kit.put(-1.30, 0.215, -4.815), &"paper", Mats.color(&"paper", Color(0.66, 0.48, 0.29)))


static func boiler(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(-1.28, 1.24, -4.82)
	k.slab(Vector3(0.38, 0.30, 0.60), 0.04, f * Kit.put(0, 0.36, 0, 0, 90), P.mat(k, &"gloss", P.WHITE), 0.012)
	Kit.solid(root, Vector3(0.38, 0.60, 0.30), f * Kit.put(0, 0.36, 0), &"metal", Mats.color(&"gloss", P.WHITE))
	k.box(Vector3(0.30, 0.07, 0.007), f * Kit.put(0, 0.13, 0.152), P.mat(k, &"plastic", P.DARK))
	k.lathe([[0, 0], [0.023, 0], [0.023, 0.006], [0, 0.006]], f * Kit.put(-0.06, 0.13, 0.158) * P.OUT, P.mat(k, &"gloss", P.WHITE), 0.001, 24)
	k.rod(Vector3(-1.34, 1.37, -4.652), Vector3(-1.332, 1.382, -4.652), 0.001, P.mat(k, &"plastic", P.DARK))
	for i in 9:
		k.box(Vector3(0.002, 0.016, 0.002), Vector3(-1.27 + i * 0.014, 1.37, -4.665), P.mat(k, &"plastic", P.DARK), 0)
	for x: float in [-1.46, -1.16]:
		k.tube([Vector3(x, 0.14, -4.96), Vector3(x, 1.10, -4.96), Vector3(x, 1.19, -4.945), Vector3(x, 1.30, -4.945)], 0.009, Kit.HERE, P.mat(k, &"copper"), true)
		for y: float in [0.22, 0.75, 1.12]:
			k.box(Vector3(0.031, 0.012, 0.020), Vector3(x, y, -4.973), P.mat(k, &"plastic", P.WHITE))
		k.cylinder(0.014, 0.022, Vector3(x, 0.42, -4.96), P.mat(k, &"brass"))
		k.rod(Vector3(x - 0.023, 0.44, -4.937), Vector3(x + 0.023, 0.44, -4.937), 0.004, P.mat(k, &"plastic", Color(0.50, 0.22, 0.17)))
	k.build(root, "BoilerAndServicePipes")

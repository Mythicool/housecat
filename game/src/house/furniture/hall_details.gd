class_name HallDetails
extends RefCounted
## The low view needs woven edges, wet grit and visible hardware more than extra polygons high up.

const P := preload("res://src/house/furniture/hall_parts.gd")


static func rugs(root: Node3D) -> void:
	# The runner. The cat can surf on it, see RugSurf: it needs points every few centimetres, so that it folds, and a back.
	var k := Kit.new()
	var rust := Color("7a5143")
	var dark := Color("333f3b")
	var long := 4.58
	var strip := func(x0: float, x1: float, z0: float, z1: float, y: float, color: Color, thick: float) -> void:
		k.sheet(maxi(roundi((x1 - x0) / 0.14), 1), maxi(roundi((z1 - z0) / 0.024), 1), func(u: float, v: float) -> Vector3: return Vector3(lerpf(x0, x1, u), y - 0.004 * pow(absf(lerpf(z0, z1, v)) / long * 2.0, 60.0), lerpf(z0, z1, v)), Kit.HERE,
			P.m(k, &"carpet", color), Vector2(x1 - x0, z1 - z0), thick)
	for side: float in [-1.0, 1.0]:
		var cut: Array = [[0.2855, 0.2985, dark], [0.2985, 0.310, rust], [0.310, 0.346, P.CREAM], [0.346, 0.370, rust]]
		for c: Array in cut: strip.call(minf(side * c[0], side * c[1]), maxf(side * c[0], side * c[1]), -long * 0.5, long * 0.5, 0.0095, c[2], 0.008)
		strip.call(-0.310, 0.310, side * 2.23 - 0.024, side * 2.23 + 0.024, 0.0101, P.CREAM, 0.0)
		for i in 44:
			var x := -0.344 + i * 0.016
			k.tube([Vector3(x, 0.006, side * 2.286), Vector3(x + 0.003, 0.004, side * 2.315), Vector3(x + sin(i * 1.8) * 0.006, 0.002, side * (2.333 + 0.004 * sin(i)))], 0.0014, Kit.HERE, P.m(k, &"cotton", P.CREAM), false, 0, 5)
	strip.call(-0.2855, 0.2855, -long * 0.5, long * 0.5, 0.0095, rust, 0.008)
	for motif in 13:
		var z := -1.98 + motif * 0.33
		var corner: Array = [Vector3(0, 0.010, z - 0.105), Vector3(0.115, 0.010, z), Vector3(0, 0.010, z + 0.105), Vector3(-0.115, 0.010, z)]
		var pts := []
		for i in 16: pts.append((corner[i / 4] as Vector3).lerp(corner[(i / 4 + 1) % 4], (i % 4) / 4.0))
		pts.append(corner[0])
		k.tube(pts, 0.004, Kit.HERE, P.m(k, &"carpet", P.CREAM.darkened(0.13)), false, 0, 5)
		k.box(Vector3(0.035, 0.001, 0.035), Kit.put(0, 0.010, z, 45), P.m(k, &"carpet", Color("35463f")), 0.0002)
	RugSurf.lay(root, Kit.put(1.42, 0, 1.69), k, Vector2(0.37, long * 0.5), "WornRunner", Mats.color("carpet", rust))
	k = Kit.new()
	k.frame = Kit.put(1.40, 0, 4.595)
	k.slab(Vector3(0.92, 0.011, 0.53), 0.023, Vector3(0, 0.0055, 0), P.m(k, &"rubber", Color("302f2b")), 0.002)
	k.slab(Vector3(0.87, 0.004, 0.48), 0.016, Vector3(0, 0.013, 0), P.m(k, &"sisal", Color("9c8761")), 0.001)
	for i in 17:
		k.box(Vector3(0.002, 0.001, 0.39), Vector3(-0.39 + i * 0.048, 0.0155, 0), P.m(k, &"sisal", Color("6e634d")), 0.0002)
	# Snow gathers at the door-facing edge; tiny flattened lumps read as melting crumbs.
	for i in 23:
		var x := -0.35 + fmod(i * 0.137, 0.70)
		var z := 0.045 + fmod(i * 0.061, 0.17)
		var r := 0.003 + 0.002 * (i % 4)
		k.sphere(Vector3(r, 0.002 + (i % 3) * 0.001, r * 0.8), Vector3(x, 0.017, z), P.m(k, &"snow"), 8)
	for i in 12:
		k.sphere(Vector3(0.002, 0.001, 0.003), Vector3(-0.30 + fmod(i * 0.113, 0.6), 0.016, fmod(i * 0.041, 0.20)), P.m(k, &"rubber", Color("37332d")), 6)
	k.build(root, "SnowyDoorMat")
	Kit.solid(root, Vector3(0.92, 0.015, 0.53), Kit.put(1.40, 0.0075, 4.595), &"carpet", Mats.color("sisal"))


static func walls(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.CHEST
	for i in 3:
		_picture(k, Kit.put(-0.43 + i * 0.43, 1.40 + (0.006 if i == 1 else 0), 0.012), i)
	k.build(root, "ThreeWinterPrints")
	# Shallow boxes follow each frame instead of filling the air between the pictures.
	for i in 3:
		P.solid(root, P.CHEST, Vector3(-0.60 + i * 0.43, 1.18, 0.006), Vector3(-0.26 + i * 0.43, 1.626, 0.035), &"wood", Mats.color("walnut"))
	k = Kit.new()
	var f := Kit.put(2.325, 0, 3.72, -90)
	k.frame = f
	k.slab(Vector3(0.35, 0.018, 0.19), 0.009, Kit.put(0, 1.46, 0.009, 0, 90), P.m(k, &"oak"))
	for i in 4:
		var x := -0.12 + i * 0.08
		k.tube([Vector3(x, 1.43, 0.019), Vector3(x, 1.405, 0.042), Vector3(x, 1.425, 0.048)], 0.0025, Kit.HERE, P.m(k, &"brass"), true, 2, 6)
		k.box(Vector3(0.044, 0.018, 0.001), Vector3(x, 1.485, 0.019), P.m(k, &"paper", P.CREAM), 0.0002)
	for x: float in [-0.15, 0.15]:
		k.sphere(0.003, Vector3(x, 1.52, 0.020), P.m(k, &"brass"), 8)
	k.build(root, "KeyBoard")
	P.solid(root, f, Vector3(-0.175, 1.365, 0), Vector3(0.175, 1.555, 0.019), &"wood", Mats.color("oak"))


static func _picture(k: Kit, f: Transform3D, index: int) -> void:
	for x: float in [-0.16, 0.16]:
		k.box(Vector3(0.020, 0.44, 0.025), f * Vector3(x, 0, 0.0125), P.m(k, &"walnut"))
	for y: float in [-0.21, 0.21]:
		k.box(Vector3(0.30, 0.020, 0.025), f * Vector3(0, y, 0.0125), P.m(k, &"walnut"))
	k.box(Vector3(0.30, 0.40, 0.008), f * Vector3(0, 0, 0.009), P.m(k, &"paper", P.CREAM))
	k.box(Vector3(0.234, 0.306, 0.001), f * Vector3(0, 0, 0.014), P.m(k, &"paper", Color("a7b7b0")), 0.0002)
	# Geometric cut-paper landscapes are permanently mounted art, with no external image files.
	for hill in 3:
		var y := -0.075 + hill * 0.048
		k.extrude([Vector2(-0.115, -0.151), Vector2(0.115, -0.151), Vector2(0.115, y), Vector2(0.05 - index * 0.03, y + 0.07), Vector2(-0.035, y + 0.035), Vector2(-0.115, y + 0.06)], 0.0008, f * Kit.put(0, 0, 0.015 + hill * 0.001), P.m(k, &"paper", [Color("8a998a"), Color("677c70"), Color("445d52")][hill]), 0.0)
	for tree in 3:
		var x := -0.08 + tree * 0.072
		var y := -0.04 + tree * 0.023
		k.extrude([Vector2(x - 0.018, y - 0.065), Vector2(x + 0.018, y - 0.065), Vector2(x, y + 0.015)], 0.0008, f * Kit.put(0, 0, 0.019), P.m(k, &"paper", Color("344a3f")), 0.0)


static func umbrella_stand(root: Node3D) -> void:
	var f := Kit.put(2.18, 0, 3.22)
	var k := Kit.new()
	k.frame = f
	var cream := Color("c3c5af")
	k.lathe([[0, 0], [0.105, 0], [0.116, 0.015], [0.12, 0.40], [0.124, 0.415], [0.116, 0.418], [0.111, 0.40], [0.102, 0.025], [0, 0.025]], Kit.HERE, P.m(k, &"glazed_ceramic", cream), 0.002, 32)
	for i in 12:
		var a := TAU * i / 12.0
		k.rod(Vector3(cos(a) * 0.118, 0.04, sin(a) * 0.118), Vector3(cos(a) * 0.121, 0.38, sin(a) * 0.121), 0.0015, P.m(k, &"glazed_ceramic", cream.darkened(0.13)), 0)
	k.build(root, "UmbrellaCrock")
	# Four hollow walls preserve the opening instead of placing an invisible lid over the stand.
	for side: float in [-1.0, 1.0]:
		P.solid(root, f, Vector3(side * 0.112 - 0.008, 0.025, -0.107), Vector3(side * 0.112 + 0.008, 0.418, 0.107), &"ceramic", Mats.color("glazed_ceramic", cream))
		P.solid(root, f, Vector3(-0.104, 0.025, side * 0.112 - 0.008), Vector3(0.104, 0.418, side * 0.112 + 0.008), &"ceramic", Mats.color("glazed_ceramic", cream))
	Kit.solid(root, Vector3(0.205, 0.025, 0.205), f * Kit.put(0, 0.0125, 0), &"ceramic", Mats.color("glazed_ceramic", cream))

class_name HallStorage
extends RefCounted
## Open-legged furniture leaves crawl space and individual boards for climbing.

const P := preload("res://src/house/furniture/hall_parts.gd")


static func console(root: Node3D) -> void:
	var f := P.CONSOLE
	var k := Kit.new()
	k.frame = f
	var oak := Mats.color("oak")
	for x: float in [-0.49, 0.49]:
		for z: float in [0.035, 0.255]:
			k.tube([Vector3(x, 0.008, z), Vector3(x * 0.98, 0.64, z), Vector3(x * 0.98, 0.766, z)], [0.013, 0.018, 0.019], Kit.HERE, P.m(k, &"oak"), false, 1, 8)
			P.solid(root, f, Vector3(x - 0.017, 0, z - 0.017), Vector3(x + 0.017, 0.758, z + 0.017), &"wood", oak)
	for x: float in [-0.49, 0.49]:
		k.box(Vector3(0.022, 0.12, 0.232), Vector3(x, 0.696, 0.145), P.m(k, &"oak"))
		P.solid(root, f, Vector3(x - 0.011, 0.636, 0.029), Vector3(x + 0.011, 0.756, 0.261), &"wood", oak)
	k.box(Vector3(0.96, 0.12, 0.012), Vector3(0, 0.696, 0.020), P.m(k, &"oak"))
	P.solid(root, f, Vector3(-0.48, 0.636, 0.014), Vector3(0.48, 0.756, 0.026), &"wood", oak)
	k.slab(Vector3(1.14, 0.032, 0.29), 0.018, Vector3(0, P.TOP - 0.016, 0.145), P.m(k, &"oak"), 0.004)
	P.solid(root, f, Vector3(-0.57, P.TOP - 0.032, 0), Vector3(0.57, P.TOP, 0.29), &"wood", oak)
	k.slab(Vector3(0.96, 0.018, 0.234), 0.009, Vector3(0, P.SHELF - 0.009, 0.145), P.m(k, &"oak"))
	P.solid(root, f, Vector3(-0.48, P.SHELF - 0.018, 0.028), Vector3(0.48, P.SHELF, 0.262), &"wood", oak)
	# Pale scratches sit on the leading edge, where bags have rubbed the varnish away.
	for i in 7:
		var x := -0.40 + i * 0.12
		k.rod(Vector3(x, 0.775, 0.2902), Vector3(x + 0.017, 0.774, 0.2902), 0.0006, P.m(k, &"birch"), 0)
	k.build(root, "ConsoleOak")
	_drawer(root, f)
	_mirror(root, f)


static func _drawer(root: Node3D, f: Transform3D) -> void:
	# A short stop keeps the open drawer outside the front door's entire swing.
	var drawer := Leaf.slide(root, "ConsoleDrawer", f, Vector3.BACK, 0.10, 2.4)
	drawer.handle = Vector3(0, 0.699, 0.309)
	drawer.latch = 0.08
	var k := Kit.new()
	var birch := Mats.color("birch")
	var boards: Array[Array] = [
		[Vector3(-0.45, 0.645, 0.039), Vector3(0.45, 0.655, 0.271)],
		[Vector3(-0.45, 0.655, 0.039), Vector3(-0.44, 0.740, 0.271)],
		[Vector3(0.44, 0.655, 0.039), Vector3(0.45, 0.740, 0.271)],
		[Vector3(-0.44, 0.655, 0.039), Vector3(0.44, 0.740, 0.049)]]
	for ends: Array in boards:
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		P.board(k, a, b, P.m(k, &"birch"), 0.001)
		drawer.solid(b - a, (a + b) * 0.5, &"wood", birch)
	k.box(Vector3(0.934, 0.112, 0.016), Vector3(0, 0.698, 0.279), P.m(k, &"oak"))
	drawer.solid(Vector3(0.934, 0.112, 0.016), Vector3(0, 0.698, 0.279), &"wood", Mats.color("oak"))
	for x: float in [-0.042, 0.042]:
		k.rod(Vector3(x, 0.699, 0.287), Vector3(x, 0.699, 0.307), 0.004, P.m(k, &"brass"))
	k.rod(Vector3(-0.042, 0.699, 0.307), Vector3(0.042, 0.699, 0.307), 0.004, P.m(k, &"brass"))
	k.build(drawer, "DrawerJoinery")


static func _mirror(root: Node3D, f: Transform3D) -> void:
	var k := Kit.new()
	k.frame = f
	# The metal-backed disk uses the house's reflective material and keeps a thick rolled rim.
	var out := Kit.put(0, 1.47, 0.018, 0, 90)
	k.cylinder(0.309, 0.014, out, P.m(k, &"walnut"), 0.002)
	k.cylinder(0.285, 0.0015, Kit.put(0, 1.47, 0.033, 0, 90), P.m(k, &"chrome", Color("cad2cf")), 0.0003)
	P.ring(k, 0.297, 1.47, 0.035, P.m(k, &"brass"), 0.010)
	P.ring(k, 0.285, 1.47, 0.036, P.m(k, &"brass"), 0.002)
	k.build(root, "RoundMirror")
	# Thin mounted objects also have honest contact boxes if the cat reaches their rims.
	P.solid(root, f, Vector3(-0.309, 1.161, 0.018), Vector3(0.309, 1.779, 0.045), &"glass", Color("919a91"))


static func chest(root: Node3D) -> void:
	var f := P.CHEST
	var k := Kit.new()
	k.frame = f
	var oak := Mats.color("oak")
	for x: float in [-0.25, 0.25]:
		for z: float in [0.055, 0.225]:
			k.box(Vector3(0.055, 0.11, 0.055), Vector3(x, 0.055, z), P.m(k, &"oak"), 0.007)
			P.solid(root, f, Vector3(x - 0.0275, 0, z - 0.0275), Vector3(x + 0.0275, 0.11, z + 0.0275), &"wood", oak)
	var panels: Array[Array] = [
		[Vector3(-0.31, 0.105, 0.010), Vector3(0.31, 0.123, 0.270)],
		[Vector3(-0.33, 0.105, 0.010), Vector3(-0.31, 0.500, 0.270)],
		[Vector3(0.31, 0.105, 0.010), Vector3(0.33, 0.500, 0.270)],
		[Vector3(-0.31, 0.123, 0.010), Vector3(0.31, 0.500, 0.027)],
		[Vector3(-0.31, 0.123, 0.253), Vector3(0.31, 0.500, 0.270)]]
	for ends: Array in panels:
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		P.board(k, a, b, P.m(k, &"oak"))
		P.solid(root, f, a, b, &"wood", oak)
	for i in 3:
		var x := -0.20 + i * 0.20
		k.box(Vector3(0.002, 0.30, 0.0015), Vector3(x, 0.31, 0.271), P.m(k, &"walnut"), 0.0002)
	for x: float in [-0.29, 0.29]:
		k.box(Vector3(0.048, 0.36, 0.009), Vector3(x, 0.30, 0.275), P.m(k, &"walnut"))
		for y: float in [0.15, 0.45]:
			k.sphere(0.004, Vector3(x, y, 0.281), P.m(k, &"brass"), 8)
	k.box(Vector3(0.045, 0.065, 0.006), Vector3(0, 0.455, 0.277), P.m(k, &"brass"))
	k.box(Vector3(0.004, 0.013, 0.001), Vector3(0, 0.454, 0.281), P.m(k, &"black_metal"))
	k.build(root, "ChestBody")
	var lid := Leaf.hinge(root, "ChestLid", f * Kit.put(0, 0.502, 0.010), Vector3.RIGHT, -88.0, 4.0)
	lid.falls = 0.3
	lid.handle = Vector3(0, 0.013, 0.274)
	k = Kit.new()
	k.slab(Vector3(0.68, 0.026, 0.28), 0.010, Vector3(0, 0.013, 0.14), P.m(k, &"oak"), 0.004)
	for x: float in [-0.22, 0.22]:
		k.box(Vector3(0.045, 0.003, 0.055), Vector3(x, 0.0275, 0.028), P.m(k, &"brass"))
	k.build(lid, "ChestLidOak")
	lid.solid(Vector3(0.68, 0.026, 0.28), Vector3(0, 0.013, 0.14), &"wood", oak)

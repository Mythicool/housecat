class_name OfficeDesk
extends RefCounted
## Oak has separate planks and a rubbed front edge; the hollow pedestal opens towards the sitter.

const P := preload("res://src/house/furniture/office_parts.gd")


static func build(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.DESK)
	for i in 5:
		k.slab(Vector3(1.60, 0.033, 0.1492), 0.008, Vector3(0, 0.7435, -0.30 + i * 0.15), P.m(k, &"oak", Color(0.94 + i * 0.012, 0.94, 0.93)), 0.003)
	Kit.solid(root, Vector3(1.60, 0.033, 0.75), k.frame * Kit.put(0, 0.7435, 0), &"wood", Mats.color(&"oak"))
	# A light apron stiffens the table without filling its knee space.
	P.block(root, k, Vector3(1.46, 0.072, 0.026), Kit.put(0, 0.687, -0.31), &"oak")
	for z: float in [-0.30, 0.30]:
		k.tube([Vector3(0.71, 0.727, z), Vector3(0.735, 0.012, z + signf(z) * 0.012)], [0.026, 0.018], Kit.HERE, P.m(k, &"oak"), false, 1, 8)
		Kit.solid(root, Vector3(0.053, 0.727, 0.051), k.frame * Kit.put(0.722, 0.3635, z), &"wood", Mats.color(&"oak"))
		k.cylinder(0.021, 0.006, Vector3(0.735, 0.006, z + signf(z) * 0.012), P.m(k, &"rubber", P.INK))
	for x: float in [-0.755, -0.345]:
		P.block(root, k, Vector3(0.018, 0.63, 0.60), Kit.put(x, 0.405, -0.015), &"oak")
		for z: float in [-0.265, 0.235]:
			P.block(root, k, Vector3(0.035, 0.09, 0.035), Kit.put(x, 0.045, z), &"oak")
	P.block(root, k, Vector3(0.392, 0.018, 0.60), Kit.put(-0.55, 0.099, -0.015), &"birch")
	P.block(root, k, Vector3(0.392, 0.61, 0.012), Kit.put(-0.55, 0.414, -0.309), &"birch")
	for y: float in [0.315, 0.521]:
		for x: float in [-0.740, -0.360]:
			k.box(Vector3(0.008, 0.018, 0.49), Vector3(x, y, -0.02), P.m(k, &"brushed_metal"))
	for i in 3:
		_drawer(root, k.frame, i)
	# Local scuffs follow the front edge where the sitter's sleeves have polished it.
	for i in 13:
		k.box(Vector3(0.010 + 0.003 * (i % 4), 0.0007, 0.0012), Vector3(-0.09 + i * 0.025, 0.744 + 0.003 * sin(i), 0.3747), P.m(k, &"oak", Color(1.12, 1.05, 0.94)), 0.0)
	# The hook is fixed; its headset is registered as a hanging loose thing.
	k.tube([Vector3(0.80, 0.67, 0.15), Vector3(0.84, 0.67, 0.15), Vector3(0.855, 0.68, 0.15)], 0.004, Kit.HERE, P.m(k, &"brass"), true, 2, 8)
	k.build(root, "OakDesk")


static func _drawer(root: Node3D, f: Transform3D, i: int) -> void:
	var low := 0.113 + i * 0.202
	var l := Leaf.slide(root, "DeskDrawer%d" % i, f * Kit.put(-0.55, low, 0.293), Vector3.BACK, 0.38, 2.4)
	var k := Kit.new()
	k.box(Vector3(0.398, 0.194, 0.020), Vector3(0, 0.097, 0.010), P.m(k, &"oak"))
	P.pull(k, Vector3(0, 0.112, 0.021))
	k.box(Vector3(0.354, 0.010, 0.536), Vector3(0, 0.023, -0.275), P.m(k, &"birch"), 0.001)
	l.solid(Vector3(0.398, 0.194, 0.020), Vector3(0, 0.097, 0.010), &"wood", Mats.color(&"oak"))
	l.solid(Vector3(0.354, 0.010, 0.536), Vector3(0, 0.023, -0.275), &"wood", Mats.color(&"birch"))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.010, 0.14, 0.536), Vector3(s * 0.172, 0.098, -0.275), P.m(k, &"birch"), 0.001)
		l.solid(Vector3(0.010, 0.14, 0.536), Vector3(s * 0.172, 0.098, -0.275), &"wood", Mats.color(&"birch"))
	k.box(Vector3(0.344, 0.14, 0.012), Vector3(0, 0.098, -0.537), P.m(k, &"birch"))
	l.solid(Vector3(0.344, 0.14, 0.012), Vector3(0, 0.098, -0.537), &"wood", Mats.color(&"birch"))
	k.build(l, "Drawer")
	l.handle = Vector3(0, 0.112, 0.046)
	l.add_to_group("desk_drawer")


## Called on the main thread after the room enters the tree, as add_lamp needs global positions.
static func lamp(root: Node3D) -> void:
	var n := P.node(root, "DeskLamp", Kit.put(5.52, P.TOP, -4.78))
	var k := Kit.new()
	k.lathe([[0, 0], [0.067, 0], [0.070, 0.009], [0.061, 0.018], [0.020, 0.024], [0, 0.024]], Kit.HERE, P.m(k, &"black_metal", P.GREEN), 0.002, 36)
	for z: float in [-0.010, 0.010]:
		k.tube([Vector3(0, 0.022, z), Vector3(0.045, 0.24, z), Vector3(-0.085, 0.40, z)], 0.004, Kit.HERE, P.m(k, &"brass"), false, 2, 8)
	for q: Vector3 in [Vector3.ZERO, Vector3(0.045, 0.24, 0), Vector3(-0.085, 0.40, 0)]:
		k.sphere(0.012, q + Vector3(0, 0.022, 0), P.m(k, &"black_metal"), 12)
	k.lathe([[0.071, 0.0], [0.068, 0.012], [0.030, 0.065], [0.013, 0.074], [0.011, 0.071], [0.027, 0.062], [0.065, 0.010], [0.068, 0]], Vector3(-0.085, 0.365, 0), P.m(k, &"black_metal", P.GREEN), 0.001, 32)
	k.sphere(Vector3(0.023, 0.028, 0.023), Vector3(-0.085, 0.39, 0), P.m(k, &"porcelain", Color(1.0, 0.91, 0.71)), 16)
	k.tube([Vector3(0.03, 0.012, -0.01), Vector3(0.06, 0.004, -0.04), Vector3(0.08, 0.004, -0.12), Vector3(0.09, -0.22, -0.15), Vector3(0.12, -0.64, -0.13), Vector3(-0.65, -0.687, -0.02)], 0.002, Kit.HERE, P.m(k, &"rubber", P.INK), true, 1, 6)
	k.build(n, "Anglepoise")
	Kit.solid(n, Vector3(0.14, 0.024, 0.14), Kit.put(0, 0.012, 0), &"metal", Mats.color(&"black_metal", P.GREEN))
	if World.light != null:
		World.light.add_lamp(&"desk", n, Color(1.0, 0.86, 0.65), 0.32, 3.2, Vector3(-0.085, 0.355, 0))

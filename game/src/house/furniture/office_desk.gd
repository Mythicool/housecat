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
	k.box(Vector3(0.030, 0.064, 0.61), Vector3(0.705, 0.695, 0), P.m(k, &"oak"), 0.002)
	k.box(Vector3(0.43, 0.010, 0.61), Vector3(-0.55, 0.723, -0.015), P.m(k, &"oak", Color("ba997d")), 0.002)
	for z: float in [-0.30, 0.30]:
		var foot := Vector3(0.735, 0, z + signf(z) * 0.012)
		k.tube([Vector3(0.71, 0.727, z), foot + Vector3.UP * 0.012], [0.026, 0.018], Kit.HERE, P.m(k, &"oak"), false, 1, 12)
		Kit.solid(root, Vector3(0.053, 0.727, 0.051), k.frame * Kit.put(0.722, 0.3635, z), &"wood", Mats.color(&"oak"))
		k.cylinder(0.021, 0.007, foot, P.m(k, &"rubber", P.INK))
		k.lathe([[0, 0.006], [0.021, 0.006], [0.020, 0.042], [0.017, 0.043]], foot, P.m(k, &"brass"), 0.001, 16)
		k.box(Vector3(0.080, 0.007, 0.080), Vector3(0.71, 0.7235, z), P.m(k, &"brushed_metal"), 0.0015)
		for x: float in [0.680, 0.740]:
			k.cylinder(0.005, 0.003, Vector3(x, 0.718, z + signf(z) * 0.029), P.m(k, &"brass"), 0.0006)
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
	# The bracket meets the existing headset hook without moving the hanging prop.
	k.box(Vector3(0.080, 0.006, 0.036), Vector3(0.761, 0.724, 0.150), P.m(k, &"brass"), 0.001)
	k.box(Vector3(0.006, 0.057, 0.024), Vector3(0.798, 0.696, 0.150), P.m(k, &"brass"), 0.002)
	for x: float in [0.735, 0.775]:
		k.cylinder(0.004, 0.003, Vector3(x, 0.719, 0.150), P.m(k, &"brushed_metal"), 0.0006)
	k.tube([Vector3(0.80, 0.67, 0.15), Vector3(0.84, 0.67, 0.15), Vector3(0.855, 0.68, 0.15)], 0.004, Kit.HERE, P.m(k, &"brass"), true, 2, 8)
	# The three floor leads from OfficeDetails._cables enter the rear plank here.
	for i in 3:
		var at := Vector3(0.060 + i * 0.071, P.TOP, -0.345)
		k.lathe([[0.013, -0.033], [0.015, 0.0], [0.015, 0.002], [0.010, 0.003], [0.009, 0.0]], at, P.m(k, &"brushed_metal"), 0.0005, 18)
		k.cylinder(0.010, 0.0015, at, P.m(k, &"rubber", P.INK), 0.0)
		k.cylinder(0.008, 0.012, at - Vector3.UP * 0.044, P.m(k, &"rubber", P.INK), 0.001)
	# The strip's wall lead ends at (3.40, 0.28, -4.95), beside the bookcase.
	k.frame = Kit.put(3.40, 0.28, -5.0)
	k.box(Vector3(0.078, 0.116, 0.009), Vector3(0, 0, 0.0045), P.m(k, &"rubber", P.CREAM), 0.003)
	for y: float in [-0.046, 0.046]:
		k.cylinder(0.003, 0.0015, Kit.put(0, y, 0.0085, 0, 90), P.m(k, &"brushed_metal"), 0.0005)
	k.box(Vector3(0.037, 0.040, 0.046), Vector3(0, 0.003, 0.031), P.m(k, &"rubber", Color("dad6c7")), 0.005)
	k.cylinder(0.006, 0.022, Vector3(0, -0.032, 0.049), P.m(k, &"rubber", P.CREAM), 0.0008)
	k.build(root, "OakDesk")


static func _drawer(root: Node3D, f: Transform3D, i: int) -> void:
	var low := 0.113 + i * 0.202
	var l := Leaf.slide(root, "DeskDrawer%d" % i, f * Kit.put(-0.55, low, 0.293), Vector3.BACK, 0.38, 2.4)
	var k := Kit.new()
	k.box(Vector3(0.398, 0.194, 0.020), Vector3(0, 0.097, 0.010), P.m(k, &"oak"))
	# Applied moulding and escutcheons move with the front, even when pawed open.
	var outline := [Vector3(-0.185, 0.014, 0.020), Vector3(0.185, 0.014, 0.020), Vector3(0.185, 0.180, 0.020), Vector3(-0.185, 0.180, 0.020)]
	k.trim([[0.0, -0.001], [0.0, 0.002], [-0.003, 0.004], [-0.007, 0.004], [-0.010, -0.001]], outline, Vector3.BACK, P.m(k, &"oak", Color("d9c7ac")), true, 0.0007)
	for x: float in [-0.020, 0.020]:
		k.cylinder(0.011, 0.0025, Kit.put(x, 0.112, 0.020, 0, 90), P.m(k, &"brass", Color("c3af8d")), 0.0006)
	P.pull(k, Vector3(0, 0.112, 0.022))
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


## Two flat links and a tension spring between the pivot pins. The winding sits
## in front of the linkage. Its ends reach the same axles as the arms.
static func _linkage(k: Kit, a: Vector3, b: Vector3) -> void:
	var along := (b - a).normalized()
	var across := along.cross(Vector3.BACK)
	var basis := Basis(across, along, Vector3.BACK)
	for side: float in [-1.0, 1.0]:
		var center := a.lerp(b, 0.5) + across * side * 0.011
		k.box(Vector3(0.006, a.distance_to(b), 0.012), Transform3D(basis, center), P.m(k, &"black_metal", Color("a0b4aa")), 0.0015)
	var start := a + Vector3.BACK * 0.014
	var end := b + Vector3.BACK * 0.014
	var wire := [start, start.lerp(end, 0.15)]
	for i in 73:
		var t := i / 72.0
		var angle := t * TAU * 12.0
		wire.append(start.lerp(end, 0.17 + 0.34 * t) + 0.0045 * (across * cos(angle) + Vector3.BACK * sin(angle)))
	wire.append(start.lerp(end, 0.53))
	wire.append(end)
	k.tube(wire, 0.0009, Kit.HERE, P.m(k, &"brass", Color("b09b85")), false, 0, 5)


static func _pivot(k: Kit, at: Vector3) -> void:
	var axis := Transform3D(KitchenParts.OUT.basis, at)
	k.cylinder(0.0165, 0.016, axis * Kit.put(0, -0.008, 0), P.m(k, &"black_metal"), 0.001)
	for side: float in [-1.0, 1.0]:
		var cap := axis * Kit.put(0, side * 0.0075, 0, 0, 90.0 * (1.0 - side))
		k.lathe([[0,0], [0.014,0], [0.014,0.003], [0.010,0.005], [0.008,0.005], [0.008,0.008], [0,0.008]],
			cap, P.m(k, &"black_metal", Color("b1c2b4")), 0.0006, 16)
		k.cylinder(0.0055, 0.0024, cap * Kit.put(0, 0.0078, 0), P.m(k, &"brass", Color("d9c8ab")), 0.0004)
		k.box(Vector3(0.008, 0.0005, 0.0012), cap * Kit.put(0, 0.0101, 0, 35), P.m(k, &"black_metal"), 0.0)


## Called on the main thread after the room enters the tree, as add_lamp needs global positions.
static func lamp(root: Node3D) -> void:
	var n := P.node(root, "DeskLamp", Kit.put(5.52, P.TOP, -4.78))
	var k := Kit.new()
	k.lathe([[0, 0], [0.067, 0], [0.070, 0.009], [0.061, 0.018], [0.020, 0.024], [0, 0.024]], Kit.HERE, P.m(k, &"black_metal", P.GREEN), 0.002, 36)
	var brass := Color("cab597")
	k.lathe([[0.066,0.003], [0.070,0.003], [0.070,0.006], [0.067,0.006]], Kit.HERE, P.m(k, &"brass", brass), 0.0005, 32)
	k.cylinder(0.010, 0.005, Vector3(-0.029, 0.019, 0.030), P.m(k, &"brass", brass), 0.0007)
	k.tube([Vector3(-0.029, 0.023, 0.030), Vector3(-0.034, 0.034, 0.030)], [0.002, 0.0035], Kit.HERE, P.m(k, &"black_metal"), false, 2, 8)
	var pivots := [Vector3(0, 0.039, 0), Vector3(0.068, 0.239, 0), Vector3(-0.042, 0.468, 0)]
	_linkage(k, pivots[0], pivots[1])
	_linkage(k, pivots[1], pivots[2])
	for q: Vector3 in pivots: _pivot(k, q)
	k.cylinder(0.011, 0.018, Vector3(0, 0.022, 0), P.m(k, &"brass", brass), 0.001)
	k.lathe([[0.011, 0.435], [0.015,0.437], [0.015,0.443], [0.009,0.445], [0.009,0.453], [0.005,0.453]], Vector3(-0.085, 0, 0), P.m(k, &"brass", brass), 0.001, 20)
	k.tube([Vector3(-0.085, 0.449, 0), Vector3(-0.081, 0.464, 0), Vector3(-0.065, 0.468, 0), pivots[2]], 0.006, Kit.HERE, P.m(k, &"black_metal"), true, 0, 10)
	var shade := Vector3(-0.085, 0.365, 0)
	k.lathe([[0.066, 0.0], [0.071, 0.0], [0.072, 0.002], [0.070, 0.005]], shade, P.m(k, &"brass", brass), 0.0007, 32)
	k.lathe([[0.071, 0.002], [0.069, 0.011], [0.043, 0.042], [0.032, 0.064], [0.024, 0.072], [0.012, 0.073]],
		shade, P.m(k, &"black_metal", P.GREEN), 0.0015, 36)
	k.lathe([[0.012, 0.071], [0.025, 0.068], [0.030, 0.062], [0.040, 0.040], [0.065, 0.010], [0.068, 0.000]],
		shade, P.m(k, &"porcelain", P.CREAM), 0.001, 36)
	k.sphere(Vector3(0.023, 0.028, 0.023), Vector3(-0.085, 0.39, 0), P.m(k, &"porcelain", Color(1.0, 0.91, 0.71)), 16)
	k.tube([Vector3(0.03, 0.012, -0.01), Vector3(0.06, 0.004, -0.04), Vector3(0.068, 0.0022, -0.075),
		Vector3(0.052, 0.0022, -0.12), Vector3(0.026, 0.0022, -0.14), Vector3(-0.05, 0.0022, -0.15),
		Vector3(-0.37, 0.0022, -0.15), Vector3(-0.401, 0.005, -0.146), Vector3(-0.417, 0.009, -0.136),
		Vector3(-0.418, 0.0, -0.13)], 0.002, Kit.HERE, P.m(k, &"rubber", P.INK), false, 0, 7)
	k.build(n, "Anglepoise")
	Kit.solid(n, Vector3(0.14, 0.024, 0.14), Kit.put(0, 0.012, 0), &"metal", Mats.color(&"black_metal", P.GREEN))
	if World.light != null:
		World.light.add_lamp(&"desk", n, Color(1.0, 0.86, 0.65), 0.32, 3.2, Vector3(-0.085, 0.355, 0))

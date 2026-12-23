class_name BathBasin
extends RefCounted
## A small painted cabinet with an open underside and a basin sunk through its top.

const P := preload("res://src/house/furniture/bath_parts.gd")


static func build(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.BASIN
	for x: float in [-0.324, 0.324]:
		for z: float in [0.055, 0.403]:
			P.board(k, root, Vector3(0.036, 0.18, 0.036), Vector3(x, 0.09, z), &"painted_wood", P.SAGE)
		P.board(k, root, Vector3(0.018, 0.64, 0.43), Vector3(x + signf(x) * 0.012, 0.49, 0.225), &"painted_wood", P.SAGE)
	P.board(k, root, Vector3(0.65, 0.02, 0.43), Vector3(0, 0.18, 0.225), &"birch")
	P.board(k, root, Vector3(0.65, 0.60, 0.012), Vector3(0, 0.49, 0.016), &"birch")
	P.board(k, root, Vector3(0.65, 0.018, 0.36), Vector3(0, 0.395, 0.208), &"birch")
	# Four strips leave the actual basin hole open, including to a paw from below.
	for x: float in [-0.305, 0.305]:
		P.board(k, root, Vector3(0.11, 0.032, 0.48), Vector3(x, 0.824, 0.24), &"marble")
	for z: float in [0.044, 0.455]:
		P.board(k, root, Vector3(0.50, 0.032, 0.05 if z > 0.4 else 0.088), Vector3(0, 0.824, z), &"marble")
	P.loft(k, Vector2(0.49, 0.335), 0.13, [[-0.065, 0.665], [-0.015, 0.72], [0.009, 0.835], [0, 0.854], [-0.018, 0.854], [-0.030, 0.82], [-0.055, 0.715], [-0.13, 0.693]], Vector3(0, 0, 0.255), P.m(k, &"porcelain"), true)
	P.solid(root, Vector3(0.28, 0.024, 0.16), P.BASIN * Kit.put(0, 0.681, 0.255), &"porcelain")
	for x: float in [-0.223, 0.223]:
		P.solid(root, Vector3(0.035, 0.115, 0.18), P.BASIN * Kit.put(x, 0.786, 0.255), &"porcelain")
	for z: float in [0.108, 0.402]:
		P.solid(root, Vector3(0.28, 0.115, 0.025), P.BASIN * Kit.put(0, 0.786, z), &"porcelain")
	k.cylinder(0.020, 0.002, Vector3(0, 0.694, 0.255), P.m(k, &"chrome"))
	for i in 5:
		var a := i * TAU / 5.0
		k.cylinder(0.0018, 0.0005, Vector3(cos(a) * 0.011, 0.696, 0.255 + sin(a) * 0.011), P.m(k, &"black_metal"), 0)
	# Waste trap and supply valves explain what is inside the little cupboard.
	k.tube([Vector3(0, 0.67, 0.255), Vector3(0, 0.53, 0.255), Vector3(0.04, 0.48, 0.255), Vector3(0.10, 0.51, 0.255), Vector3(0.10, 0.57, 0.255), Vector3(0.10, 0.57, 0.02)], 0.018, Kit.HERE, P.m(k, &"chrome"))
	for x: float in [-0.10, 0.10]:
		k.rod(Vector3(x, 0.48, 0.035), Vector3(x, 0.79, 0.035), 0.007, P.m(k, &"copper"))
		k.sphere(0.014, Vector3(x, 0.54, 0.045), P.m(k, &"brass"))
	k.build(root, "BasinCabinet")
	for side: float in [-1.0, 1.0]:
		_door(root, side)
	_tap(root)
	_mirror(root)


static func _door(root: Node3D, side: float) -> void:
	var door := Leaf.hinge(root, "BasinDoorLeft" if side < 0 else "BasinDoorRight", P.BASIN * Kit.put(side * 0.337, 0.198, 0.445), Vector3.UP, side * 104, 1.1)
	var k := Kit.new()
	var x := -side * 0.166
	k.box(Vector3(0.326, 0.598, 0.016), Vector3(x, 0.299, 0), P.m(k, &"painted_wood", P.SAGE), 0.002)
	# Applied rails leave a shallow recessed panel and a real seam between the doors.
	for y: float in [0.024, 0.574]:
		k.box(Vector3(0.326, 0.043, 0.009), Vector3(x, y, 0.011), P.m(k, &"painted_wood", P.SAGE))
	for dx: float in [-0.14, 0.14]:
		k.box(Vector3(0.043, 0.51, 0.009), Vector3(x + dx, 0.299, 0.011), P.m(k, &"painted_wood", P.SAGE))
	var handle := Vector3(-side * 0.284, 0.49, 0.036)
	k.rod(handle - Vector3(0, 0, 0.02), handle, 0.006, P.m(k, &"brass"))
	k.sphere(Vector3(0.012, 0.012, 0.009), handle, P.m(k, &"brass"))
	for y: float in [0.10, 0.49]:
		k.cylinder(0.006, 0.032, Vector3(0, y, 0.003), P.m(k, &"brass"))
	k.build(door, "Panel")
	door.solid(Vector3(0.326, 0.598, 0.024), Vector3(x, 0.299, 0.004), &"wood", Mats.color("painted_wood", P.SAGE))
	door.handle = handle
	door.latch = 0.22


static func _tap(root: Node3D) -> void:
	var tap := Node3D.new()
	tap.name = "BasinTap"
	tap.transform = P.BASIN * Kit.put(0, P.COUNTER, 0.049)
	root.add_child(tap)
	tap.add_to_group("tap")
	var k := Kit.new()
	k.lathe([[0, 0], [0.026, 0], [0.026, 0.005], [0.014, 0.014], [0.014, 0.12], [0, 0.13]], Vector3.ZERO, P.m(k, &"brass"))
	k.tube([Vector3(0, 0.10, 0), Vector3(0, 0.20, 0.018), Vector3(0, 0.225, 0.085), Vector3(0, 0.205, 0.15), Vector3(0, 0.165, 0.16)], 0.010, Kit.HERE, P.m(k, &"brass"))
	k.rod(Vector3(-0.045, 0.13, 0), Vector3(0.045, 0.13, 0), 0.005, P.m(k, &"brass"), 2)
	k.cylinder(0.008, 0.002, Vector3(0, 0.163, 0.16), P.m(k, &"black_metal"), 0)
	k.build(tap, "BrassMixer")
	P.solid(tap, Vector3(0.034, 0.15, 0.032), Kit.put(0, 0.075, 0), &"brass")


static func _mirror(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.BASIN
	P.board(k, root, Vector3(0.61, 0.76, 0.022), Vector3(0, 1.57, 0.026), &"oak")
	# Smooth metal participates in the house reflection pass without a new shader.
	k.box(Vector3(0.562, 0.712, 0.004), Vector3(0, 1.57, 0.040), Mats.plain(Color(0.92, 0.94, 0.94), 0.015, 1.0), 0.001)
	for x: float in [-0.294, 0.294]:
		k.box(Vector3(0.022, 0.76, 0.025), Vector3(x, 1.57, 0.045), P.m(k, &"brass"))
	for y: float in [1.202, 1.938]:
		k.box(Vector3(0.57, 0.022, 0.025), Vector3(0, y, 0.045), P.m(k, &"brass"))
	k.build(root, "Mirror")
	var lamp := Node3D.new()
	lamp.name = "MirrorLamp"
	lamp.transform = P.BASIN * Kit.put(0, 2.055, 0.12)
	root.add_child(lamp)
	k = Kit.new()
	k.rod(Vector3(0, 0, -0.09), Vector3(0, 0, 0), 0.014, P.m(k, &"brass"))
	k.rod(Vector3(-0.22, 0, 0), Vector3(0.22, 0, 0), 0.016, P.m(k, &"brass"))
	for x: float in [-0.23, 0.23]:
		k.sphere(0.053, Vector3(x, 0, 0), P.m(k, &"porcelain"), 24)
	k.build(lamp, "OpalGlobes")
	if World.light != null:
		World.light.add_lamp(&"bath_mirror", lamp, Color(1.0, 0.87, 0.70), 0.55, 3.8, Vector3(0, -0.015, 0.06))

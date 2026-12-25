class_name BathBasin
extends RefCounted
## A small painted cabinet with an open underside and a basin sunk through its top.

const P := preload("res://src/house/furniture/bath_parts.gd")


static func build(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.BASIN
	for x: float in [-0.324, 0.324]:
		for z: float in [0.055, 0.403]:
			k.lathe([[0.016, 0.0], [0.017, 0.009], [0.014, 0.015], [0.013, 0.025],
					[0.017, 0.092], [0.012, 0.104], [0.015, 0.110], [0.018, 0.114],
					[0.018, 0.122], [0.014, 0.126], [0.014, 0.136], [0.017, 0.140]],
					Vector3(x, 0, z), P.m(k, &"painted_wood", P.SAGE), 0.001, 12)
			k.box(Vector3(0.036, 0.042, 0.036), Vector3(x, 0.160, z), P.m(k, &"painted_wood", P.SAGE), 0.002)
			P.solid(root, Vector3(0.036, 0.18, 0.036), P.BASIN * Kit.put(x, 0.09, z), &"painted_wood", P.SAGE)
		P.board(k, root, Vector3(0.018, 0.64, 0.43), Vector3(x + signf(x) * 0.012, 0.49, 0.225), &"painted_wood", P.SAGE)
	k.trim([[0, 0.152], [0.013, 0.152], [0.018, 0.157], [0.018, 0.162], [0.014, 0.166],
			[0.014, 0.184], [0.021, 0.188], [0.021, 0.192], [0, 0.192]],
			[Vector3(-0.345, 0, 0.424), Vector3(0.345, 0, 0.424)], Vector3.UP, P.m(k, &"painted_wood", P.SAGE))
	P.board(k, root, Vector3(0.65, 0.02, 0.43), Vector3(0, 0.18, 0.225), &"birch")
	P.board(k, root, Vector3(0.65, 0.60, 0.012), Vector3(0, 0.49, 0.016), &"birch")
	P.board(k, root, Vector3(0.65, 0.018, 0.36), Vector3(0, 0.395, 0.208), &"birch")
	_counter(k)
	# Four collision strips leave the basin hole open, including to a paw from below.
	for x: float in [-0.305, 0.305]:
		P.solid(root, Vector3(0.11, 0.032, 0.48), P.BASIN * Kit.put(x, 0.824, 0.24), &"marble")
	for z: float in [0.044, 0.455]:
		P.solid(root, Vector3(0.50, 0.032, 0.05 if z > 0.4 else 0.088), P.BASIN * Kit.put(0, 0.824, z), &"marble")
	P.loft(k, Vector2(0.49, 0.335), 0.13, [[-0.115, 0.665], [-0.064, 0.675], [-0.034, 0.697],
			[-0.016, 0.730], [-0.004, 0.790], [0, 0.832], [0.008, 0.840], [0.012, 0.844],
			[0.011, 0.850], [0.004, 0.855], [-0.010, 0.856], [-0.018, 0.853], [-0.023, 0.846],
			[-0.027, 0.822], [-0.039, 0.761], [-0.052, 0.732], [-0.071, 0.710],
			[-0.098, 0.697], [-0.128, 0.693]], Vector3(0, 0, 0.255), P.m(k, &"porcelain"), true)
	# Close the underside too. The open cabinet gives the cat a clear view up.
	k.slab(Vector3(0.278, 0.008, 0.120), 0.022, Vector3(0, 0.666, 0.255), P.m(k, &"porcelain"), 0.003)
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
	k.lathe([[0.018, 0.633], [0.026, 0.636], [0.026, 0.647], [0.033, 0.655],
			[0.042, 0.658], [0.042, 0.664]], Vector3(0, 0, 0.255), P.m(k, &"chrome"), 0.0008, 18)
	k.tube([Vector3(0, 0.67, 0.255), Vector3(0, 0.53, 0.255), Vector3(0.04, 0.48, 0.255), Vector3(0.10, 0.51, 0.255), Vector3(0.10, 0.57, 0.255), Vector3(0.10, 0.57, 0.02)], 0.018, Kit.HERE, P.m(k, &"chrome"))
	for x: float in [-0.10, 0.10]:
		k.rod(Vector3(x, 0.48, 0.035), Vector3(x, 0.79, 0.035), 0.007, P.m(k, &"copper"))
		k.sphere(0.014, Vector3(x, 0.54, 0.045), P.m(k, &"brass"))
	k.build(root, "BasinCabinet")
	for side: float in [-1.0, 1.0]:
		_door(root, side)
	_tap(root)
	_mirror(root)


## A single bullnose marble slab with a rounded cutout. Both loops have
## corresponding corners. Their inner edge disappears under the china lip.
static func _counter(k: Kit) -> void:
	var marble := P.m(k, &"marble")
	var outside := Kit.round_rect(0.714, 0.474, 0.028, 10)
	var hole := Kit.round_rect(0.470, 0.316, 0.120, 10)
	var rim := []
	for p: Vector2 in outside: rim.append(Vector3(p.x, 0, p.y + 0.24))
	rim.reverse()
	k.trim([[0.0, 0.808], [0.002, 0.810], [0.002, 0.814], [-0.001, 0.817],
			[-0.001, 0.821], [0.002, 0.825], [0.003, 0.831], [0.002, 0.837], [0.0, 0.840]],
			rim, Vector3.UP, marble, true)
	for top: bool in [false, true]:
		var slab := func(u: float, v: float) -> Vector3:
			var i := roundi((u if top else 1.0 - u) * outside.size()) % outside.size()
			var p: Vector2 = outside[i] if v < 0.5 else hole[i]
			return Vector3(p.x, 0.840 if top else 0.808, p.y + (0.24 if v < 0.5 else 0.255))
		k.sheet(outside.size(), 1, slab, Kit.HERE, marble, Vector2(2.2, 0.095))
	# The low upstand meets the tiles behind the taps.
	k.trim([[0.0, 0.834], [0.019, 0.834], [0.019, 0.847], [0.014, 0.852],
			[0.014, 0.907], [0.018, 0.910], [0.018, 0.918], [0.012, 0.922], [0.0, 0.922]],
			[Vector3(-0.34, 0, -0.014), Vector3(0.34, 0, -0.014)], Vector3.UP, marble)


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
	var bead := [Vector3(x + 0.118, 0.045, 0), Vector3(x + 0.118, 0.553, 0),
			Vector3(x - 0.118, 0.553, 0), Vector3(x - 0.118, 0.045, 0)]
	k.trim([[0.004, 0.013], [0, 0.017], [-0.004, 0.017], [-0.010, 0.011],
			[-0.014, 0.011], [-0.015, 0.007]], bead, Vector3.BACK, P.m(k, &"painted_wood", P.SAGE.lightened(0.05)), true)
	var handle := Vector3(-side * 0.284, 0.49, 0.036)
	k.lathe([[0.017, 0.013], [0.017, 0.018], [0.014, 0.020], [0.008, 0.021],
			[0.005, 0.025], [0.006, 0.029], [0.014, 0.032], [0.015, 0.037],
			[0.012, 0.043], [0, 0.046]], Kit.put(handle.x, handle.y, 0, 0, 90), P.m(k, &"brass"), 0.0008, 16)
	for y: float in [0.10, 0.49]:
		k.lathe([[0, -0.005], [0.006, -0.002], [0.006, 0.012], [0.004, 0.014],
				[0.006, 0.016], [0.006, 0.032], [0, 0.035]], Vector3(0, y, 0.003), P.m(k, &"brass"), 0.0, 10)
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
	var metal := P.m(k, &"brass")
	k.lathe([[0.026, 0], [0.026, 0.006], [0.020, 0.009], [0.014, 0.018],
			[0.013, 0.052], [0.018, 0.063], [0.018, 0.078], [0.013, 0.086],
			[0.013, 0.114], [0.016, 0.117], [0.016, 0.122], [0.009, 0.125]], Vector3.ZERO, metal, 0.001, 18)
	for x: float in [-0.092, 0.092]:
		k.lathe([[0.023, 0], [0.023, 0.006], [0.013, 0.012], [0.010, 0.022], [0.010, 0.054],
				[0.015, 0.061], [0.015, 0.080], [0.010, 0.085], [0.007, 0.088],
				[0.007, 0.099], [0.012, 0.104], [0.012, 0.113], [0, 0.116]], Vector3(x, 0, 0), metal, 0.001, 14)
		for d: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var hub := Vector3(x, 0.107, 0)
			k.tube([hub - d * 0.029, hub - d * 0.016, hub + d * 0.016, hub + d * 0.029],
					[0.006, 0.004, 0.004, 0.006], Kit.HERE, metal, false, 2, 8)
	k.rod(Vector3(-0.092, 0.071, 0), Vector3(0.092, 0.071, 0), 0.009, metal)
	k.tube([Vector3(0, 0.118, 0), Vector3(0, 0.176, 0.004), Vector3(0, 0.216, 0.030),
			Vector3(0, 0.230, 0.080), Vector3(0, 0.219, 0.130), Vector3(0, 0.198, 0.155),
			Vector3(0, 0.180, 0.16)], 0.010, Kit.HERE, metal, true, 0, 14)
	# RunningTap starts its stream at this exact outlet.
	k.lathe([[0.008, 0.162], [0.014, 0.162], [0.014, 0.166], [0.012, 0.168],
			[0.012, 0.179], [0.009, 0.185]], Vector3(0, 0, 0.16), metal, 0.0006, 14)
	k.cylinder(0.009, 0.002, Vector3(0, 0.163, 0.16), P.m(k, &"black_metal"), 0)
	k.build(tap, "BrassMixer")
	P.solid(tap, Vector3(0.034, 0.15, 0.032), Kit.put(0, 0.075, 0), &"brass")


static func _mirror(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.BASIN
	P.board(k, root, Vector3(0.61, 0.76, 0.022), Vector3(0, 1.57, 0.026), &"oak")
	# Smooth metal participates in the house reflection pass without a new shader.
	k.box(Vector3(0.562, 0.712, 0.004), Vector3(0, 1.57, 0.040), Mats.plain(Color(0.92, 0.94, 0.94), 0.015, 1.0), 0.001)
	var frame := [Vector3(0.281, 1.214, 0), Vector3(0.281, 1.926, 0),
			Vector3(-0.281, 1.926, 0), Vector3(-0.281, 1.214, 0)]
	k.trim([[0.024, 0.034], [0.024, 0.053], [0.021, 0.057], [0.017, 0.057], [0.015, 0.052],
			[0.008, 0.048], [0.005, 0.052], [0.001, 0.052], [-0.002, 0.047], [-0.002, 0.041]],
			frame, Vector3.BACK, P.m(k, &"brass"), true)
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

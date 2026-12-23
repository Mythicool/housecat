class_name OfficeTech
extends RefCounted
## Screens remain separate from their bezels so interaction can replace their material later.

const P := preload("res://src/house/furniture/office_parts.gd")


static func build(root: Node3D) -> void:
	var k := Kit.new()
	# The arm clamps behind the monitor, leaving usable desk space underneath.
	k.box(Vector3(0.060, 0.020, 0.068), Vector3(5.15, 0.770, -4.88), P.m(k, &"black_metal"))
	k.rod(Vector3(5.15, 0.78, -4.88), Vector3(5.15, 1.25, -4.88), 0.013, P.m(k, &"black_metal"))
	k.tube([Vector3(5.15, 1.19, -4.88), Vector3(5.27, 1.19, -4.82), Vector3(5.04, 1.17, -4.76)], 0.017, Kit.HERE, P.m(k, &"black_metal"), false, 2, 10)
	for q: Vector3 in [Vector3(5.15, 1.19, -4.88), Vector3(5.27, 1.19, -4.82)]:
		k.cylinder(0.023, 0.024, q - Vector3(0, 0.012, 0), P.m(k, &"brushed_metal"))
	P.block(root, k, Vector3(0.58, 0.35, 0.026), Kit.put(5.04, 1.175, -4.748), &"plastic", P.INK, 0.005)
	for i in 22:
		k.box(Vector3(0.002, 0.024, 0.001), Vector3(4.84 + i * 0.018, 1.317, -4.7615), P.m(k, &"rubber", Color("111315")), 0.0)
	k.sphere(0.0018, Vector3(5.28, 1.014, -4.733), P.m(k, &"plastic", Color("8da58b")), 8)
	k.build(root, "MonitorArmAndBezel")
	var screen := Kit.new()
	screen.box(Vector3(0.551, 0.307, 0.001), Vector3(0, 0, 0), P.m(screen, &"plastic", Color("273d45")), 0.0)
	screen.box(Vector3(0.51, 0.263, 0.0003), Vector3(0, 0, 0.0007), P.m(screen, &"plastic", Color("b5beb4")), 0.0)
	screen.box(Vector3(0.115, 0.263, 0.0003), Vector3(-0.197, 0, 0.001), P.m(screen, &"plastic", Color("40535a")), 0.0)
	for i in 12:
		screen.box(Vector3(0.13 + 0.017 * (i % 6), 0.0022, 0.0003), Vector3(0.025, 0.099 - i * 0.016, 0.0014), P.m(screen, &"plastic", Color("637878")), 0.0)
	var face := screen.build(root, "DeskScreen", Kit.put(5.04, 1.175, -4.7342), false)
	face.add_to_group("desk_screen")
	_keyboard(root)
	_laptop(root)
	_mouse_camera(root)


static func _keyboard(root: Node3D) -> void:
	var n := P.node(root, "Keyboard", Kit.put(5.01, P.TOP, -4.325), &"keyboard")
	var k := Kit.new()
	P.board(n, k, Vector3(0.348, 0.014, 0.132), Kit.put(0, 0.007, 0), &"plastic", P.INK)
	for x: float in [-0.14, 0.14]:
		k.box(Vector3(0.023, 0.002, 0.008), Vector3(x, 0.001, 0.045), P.m(k, &"rubber", P.INK))
	k.build(n, "Case")
	k = Kit.new()
	for row in 5:
		for col in 16:
			var x := (col - 7.5) * 0.0205
			var z := (row - 2.0) * 0.023
			var worn := 0.88 if (row == 2 and col in [3, 4, 5, 6]) else 1.0
			k.slab(Vector3(0.018, 0.008, 0.019), 0.002, Vector3(x, 0.018, z), P.m(k, &"plastic", P.CREAM * Color(worn, worn, worn)), 0.001)
			# Tiny engraved bars read as legends at cat height without eighty text nodes.
			k.box(Vector3(0.005 if col < 14 else 0.009, 0.0003, 0.001), Vector3(x - 0.003, 0.0221, z - 0.004), P.m(k, &"plastic", P.INK), 0.0)
	k.build(n, "EightyKeys", Kit.HERE, false)
	n.set_meta("key_count", 80)
	Kit.solid(n, Vector3(0.328, 0.008, 0.111), Kit.put(0, 0.018, 0), &"plastic", Mats.color(&"plastic", P.CREAM))
	k = Kit.new()
	k.tube([Vector3(0.12, 0.008, -0.066), Vector3(0.16, 0.004, -0.12), Vector3(0.12, 0.004, -0.23), Vector3(0.10, -0.10, -0.57), Vector3(0.12, -0.65, -0.55), Vector3(-0.069, -0.687, -0.475)], 0.002, Kit.HERE, P.m(k, &"rubber", P.INK), true, 1, 6)
	k.build(n, "KeyboardCable", Kit.HERE, false)


static func _laptop(root: Node3D) -> void:
	var f := Kit.put(4.34, P.TOP, -4.555)
	var k := Kit.new()
	k.frame = f
	P.board(root, k, Vector3(0.310, 0.018, 0.220), Kit.put(0, 0.009, 0), &"brushed_metal")
	k.box(Vector3(0.086, 0.0005, 0.046), Vector3(0, 0.0184, 0.071), P.m(k, &"plastic", Color("92999b")), 0.002)
	for row in 4:
		for col in 13:
			k.box(Vector3(0.018, 0.0018, 0.017), Vector3((col - 6) * 0.021, 0.019, -0.065 + row * 0.021), P.m(k, &"plastic", P.INK), 0.001)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			k.box(Vector3(0.0008, 0.003, 0.010), Vector3(side * 0.155, 0.010, -0.060 + i * 0.025), P.m(k, &"plastic", P.INK), 0.0002)
	k.build(root, "LaptopBase")
	var lid := Leaf.hinge(root, "LaptopLid", f * Kit.put(0, 0.021, -0.105), Vector3.RIGHT, -110.0, 0.65)
	k = Kit.new()
	k.slab(Vector3(0.31, 0.006, 0.212), 0.008, Vector3(0, 0.003, 0.106), P.m(k, &"brushed_metal"), 0.001)
	# The inside is the downward face while shut; it faces the sitter when opened.
	k.box(Vector3(0.286, 0.0007, 0.184), Vector3(0, -0.0004, 0.107), P.m(k, &"plastic", P.INK), 0.001)
	k.box(Vector3(0.273, 0.0003, 0.168), Vector3(0, -0.0009, 0.107), P.m(k, &"plastic", Color("7f9697")), 0.0)
	k.sphere(0.0015, Vector3(0, -0.001, 0.203), P.m(k, &"plastic", P.INK), 8)
	k.build(lid, "Lid")
	lid.solid(Vector3(0.31, 0.006, 0.212), Vector3(0, 0.003, 0.106), &"metal", Mats.color(&"brushed_metal"))
	lid.handle = Vector3(0, 0.003, 0.212)
	lid.add_to_group("laptop")
	lid.place(1.0)


static func _mouse_camera(root: Node3D) -> void:
	var k := Kit.new()
	k.sphere(Vector3(0.030, 0.019, 0.052), Vector3(5.32, P.TOP + 0.019, -4.33), P.m(k, &"plastic", P.INK), 24)
	k.box(Vector3(0.0009, 0.001, 0.045), Vector3(5.32, P.TOP + 0.038, -4.35), P.m(k, &"rubber", Color("090b0d")), 0.0)
	k.sphere(Vector3(0.003, 0.003, 0.009), Vector3(5.32, P.TOP + 0.039, -4.35), P.m(k, &"rubber", P.INK), 10)
	k.tube([Vector3(5.32, 0.777, -4.38), Vector3(5.36, 0.764, -4.46), Vector3(5.28, 0.764, -4.59), Vector3(5.35, 0.764, -4.76), Vector3(5.35, 0.20, -4.95), Vector3(5.26, 0.08, -4.91), Vector3(4.72, 0.028, -4.68)], 0.002, Kit.HERE, P.m(k, &"rubber", P.INK), true, 1, 6)
	P.block(root, k, Vector3(0.060, 0.027, 0.025), Kit.put(5.04, 1.371, -4.739), &"plastic", P.INK)
	k.box(Vector3(0.020, 0.012, 0.040), Vector3(5.04, 1.352, -4.748), P.m(k, &"rubber", P.INK))
	k.cylinder(0.008, 0.004, Kit.put(5.04, 1.371, -4.724, 0, 90), P.m(k, &"glass"))
	k.tube([Vector3(5.065, 1.371, -4.75), Vector3(5.09, 1.32, -4.78), Vector3(5.10, 1.17, -4.80), Vector3(5.15, 0.79, -4.90)], 0.0018, Kit.HERE, P.m(k, &"rubber", P.INK), true, 1, 6)
	k.build(root, "MouseAndWebcam")
	Kit.solid(root, Vector3(0.06, 0.038, 0.104), Kit.put(5.32, P.TOP + 0.019, -4.33), &"plastic", Mats.color(&"plastic", P.INK))

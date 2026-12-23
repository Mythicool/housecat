class_name OfficeStorage
extends RefCounted
## Narrow western storage leaves the route from the door to the desk open.

const P := preload("res://src/house/furniture/office_parts.gd")


static func bookshelf(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.SHELF
	for x: float in [-0.59, 0.59]:
		P.block(root, k, Vector3(0.020, 1.82, 0.32), Kit.put(x, 0.99, 0.16), &"oak")
		for z: float in [0.045, 0.275]:
			P.block(root, k, Vector3(0.026, 0.08, 0.026), Kit.put(x, 0.04, z), &"oak")
	P.block(root, k, Vector3(1.16, 1.80, 0.008), Kit.put(0, 0.99, 0.009), &"birch")
	for y: float in P.BOARDS:
		P.board(root, k, Vector3(1.20, 0.024, 0.32), Kit.put(0, y - 0.012, 0.16))
		# Cam locks and shelf pegs catch the light inside the otherwise dark bays.
		for side: float in [-1.0, 1.0]:
			for z: float in [0.065, 0.265]:
				k.sphere(0.003, Vector3(side * 0.576, y - 0.032, z), P.m(k, &"brass"), 8)
	# Small kick rail, not a solid plinth: the cat can inspect the gap beneath.
	k.box(Vector3(1.16, 0.028, 0.012), Vector3(0, 0.055, 0.28), P.m(k, &"oak"))
	k.build(root, "OakBookshelf")
	root.set_meta("scratch", true)


static func printer(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(P.CABINET.x, 0, P.CABINET.z, 90)
	k.frame = f
	for x: float in [-0.28, 0.28]:
		for z: float in [-0.19, 0.19]:
			P.block(root, k, Vector3(0.035, 0.09, 0.035), Kit.put(x, 0.045, z), &"oak")
	P.board(root, k, Vector3(0.66, 0.025, 0.50), Kit.put(0, P.CAB_TOP - 0.0125, 0), &"painted_wood", P.GREEN)
	P.board(root, k, Vector3(0.61, 0.018, 0.46), Kit.put(0, 0.108, 0), &"birch")
	P.board(root, k, Vector3(0.61, 0.018, 0.45), Kit.put(0, 0.335, 0), &"birch")
	for x: float in [-0.314, 0.314]:
		P.block(root, k, Vector3(0.018, 0.44, 0.46), Kit.put(x, 0.327, 0), &"painted_wood", P.GREEN)
	P.block(root, k, Vector3(0.61, 0.44, 0.009), Kit.put(0, 0.327, -0.225), &"birch")
	# An open cubby exposes the paper supply and gives a broad intermediate landing.
	k.build(root, "PrinterCabinet")
	k = Kit.new()
	k.frame = f * Kit.put(0.015, P.CAB_TOP, 0)
	P.board(root, k, Vector3(0.435, 0.17, 0.345), Kit.put(0, 0.097, 0), &"plastic", Color("dadbd5"))
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.125, 0.125]:
			P.block(root, k, Vector3(0.022, 0.012, 0.022), Kit.put(x, 0.006, z), &"rubber", P.INK)
	P.board(root, k, Vector3(0.44, 0.020, 0.35), Kit.put(0, 0.193, 0), &"plastic", P.INK)
	P.board(root, k, Vector3(0.428, 0.011, 0.337), Kit.put(0, 0.2095, -0.001), &"plastic", Color("e5e5dc"))
	k.box(Vector3(0.31, 0.023, 0.004), Vector3(0, 0.095, 0.1735), P.m(k, &"plastic", P.INK), 0.002)
	P.board(root, k, Vector3(0.29, 0.008, 0.15), Kit.put(0, 0.064, 0.245), &"plastic", P.INK)
	for i in 3:
		k.box(Vector3(0.008, 0.001, 0.008), Vector3(0.14 + i * 0.019, 0.216, 0.13), P.m(k, &"plastic", P.GREEN), 0.001)
	for i in 18:
		k.box(Vector3(0.001, 0.032, 0.002), Vector3(0.218, 0.067, -0.12 + i * 0.010), P.m(k, &"plastic", P.INK), 0.0)
	k.box(Vector3(0.022, 0.006, 0.004), Vector3(0, 0.21, 0.170), P.m(k, &"brushed_metal"))
	k.build(root, "Printer")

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
	# Narrow joints between the boards of the backing, behind the climbable spaces.
	for i in 7:
		k.box(Vector3(0.002, 1.78, 0.001), Vector3((i - 3) * 0.145, 0.99, 0.0132), P.m(k, &"birch", Color("83674e")), 0.0)
	for y: float in P.BOARDS:
		P.board(root, k, Vector3(1.20, 0.024, 0.32), Kit.put(0, y - 0.012, 0.16))
		# Solid lipping covers the exposed cut edge. It stops short of the top contact plane.
		k.box(Vector3(1.17, 0.019, 0.006), Vector3(0, y - 0.012, 0.321), P.m(k, &"oak", Color("e6d5bb")), 0.002)
		for side: float in [-1.0, 1.0]:
			for z: float in [0.065, 0.265]:
				if y <= P.BOARDS[0]: continue
				k.cylinder(0.0042, 0.014, Kit.put(side * 0.581, y - 0.028, z, 0, 0, 90.0 * side), P.m(k, &"brass"), 0.0005)
				for hole in 3:
					k.cylinder(0.0024, 0.001, Kit.put(side * 0.5802, y - 0.060 - hole * 0.032, z, 0, 0, 90.0 * side), P.m(k, &"oak", Color("543827")), 0.0)
	_postcard(k)
	_mail_pocket(k)
	for i in 3:
		var y := P.BOARDS[i + 1] - 0.012
		var plate := Kit.put(-0.36 + i * 0.042, y, 0.324)
		k.box(Vector3(0.090, 0.016, 0.002), plate, P.m(k, &"brass", Color("dbc6aa")), 0.0007)
		k.box(Vector3(0.066, 0.010, 0.0008), plate * Kit.put(0, 0, 0.001), P.m(k, &"paper", P.CREAM), 0.0002)
		for x: float in [-0.039, 0.039]:
			k.cylinder(0.002, 0.001, plate * Kit.put(x, 0, 0.001, 0, 90), P.m(k, &"brass"), 0.0004)
		var shelf := k.frame
		k.frame = shelf * plate * Kit.put(0, 0, 0.0016, 0, 90)
		OfficeTech.stamp(k, Vector3.ZERO, ["FILES", "BOOKS", "POST"][i], P.INK, 0.0014, &"paper")
		k.frame = shelf
	# Small kick rail, not a solid plinth: the cat can inspect the gap beneath.
	k.box(Vector3(1.16, 0.028, 0.012), Vector3(0, 0.055, 0.28), P.m(k, &"oak"))
	k.build(root, "OakBookshelf")
	root.set_meta("scratch", true)


## A shallow wall pocket above the stack of loose sheets. The label sits 38 mm
## from the backing, leaving the front of the shelf and both landing routes free.
static func _mail_pocket(k: Kit) -> void:
	var rack := Kit.put(-0.155, 1.246, 0.013)
	k.box(Vector3(0.335, 0.219, 0.003), rack * Kit.put(0, 0.108, 0.0015), P.m(k, &"paper", Color("364942")), 0.001)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.004, 0.120, 0.033), rack * Kit.put(0.165 * side, 0.060, 0.016), P.m(k, &"paper", P.GREEN), 0.001)
		k.cylinder(0.005, 0.003, rack * Kit.put(0.155 * side, 0.204, 0.003, 0, 90), P.m(k, &"brass"), 0.0007)
	k.box(Vector3(0.33, 0.003, 0.034), rack * Kit.put(0, 0, 0.017), P.m(k, &"paper", P.GREEN), 0.0008)
	# Overlapping envelopes and manila folders, each a little lower than the one behind.
	for i in 3:
		var c: Color = [Color("dcb978"), Color("ede3ce"), Color("a9bdbe")][i]
		var letter := rack * Kit.put([-0.021, 0.026, -0.017][i], 0.109 - i * 0.011, 0.007 + 0.006 * i, 0, 0, [3, -5, 2][i])
		k.box(Vector3(0.240, 0.190 - i * 0.015, 0.004), letter, P.m(k, &"paper", c), 0.0007)
		k.box(Vector3(0.057, 0.015, 0.002), letter * Kit.put(-0.075 + i * 0.070, 0.100 - i * 0.0075, 0.0), P.m(k, &"paper", c), 0.0006)
		for j in 3:
			k.box(Vector3(0.057 + j * 0.009, 0.0013, 0.0006), letter * Kit.put(-0.066, 0.072 - i * 0.0075 - j * 0.007, 0.0022), P.m(k, &"paper", Color("6e7974")), 0.0)
	var front := [[-0.167, 0], [0.167, 0], [0.167, 0.13], [0.107, 0.13], [0.086, 0.105], [-0.086, 0.105], [-0.107, 0.13], [-0.167, 0.13]]
	k.extrude(front, 0.004, rack * Kit.put(0, 0, 0.032), P.m(k, &"paper", P.GREEN), 0.0014)
	for x: float in [-0.150, 0.150]:
		k.cylinder(0.004, 0.002, rack * Kit.put(x, 0.110, 0.034, 0, 90), P.m(k, &"brass"), 0.0005)
	k.box(Vector3(0.101, 0.041, 0.003), rack * Kit.put(0, 0.055, 0.035), P.m(k, &"brass", Color("dbc6aa")), 0.001)
	k.box(Vector3(0.090, 0.030, 0.001), rack * Kit.put(0, 0.055, 0.037), P.m(k, &"paper", P.CREAM), 0.0002)
	var shelf := k.frame
	k.frame = shelf * rack * Kit.put(0, 0.055, 0.0378, 0, 90)
	OfficeTech.stamp(k, Vector3.ZERO, "INBOX", P.INK, 0.003, &"paper")
	k.frame = shelf


## A winter postcard pinned above the notebook. The snow globe and ivy occupy the top.
static func _postcard(k: Kit) -> void:
	var card := Kit.put(0.12, 1.702, 0.015, 0, 0, -4)
	k.box(Vector3(0.192, 0.133, 0.001), card, P.m(k, &"paper", P.CREAM), 0.0003)
	k.box(Vector3(0.176, 0.110, 0.0004), card * Kit.put(0, 0.004, 0.0007), P.m(k, &"paper", Color("8ba6af")), 0.0)
	k.cylinder(0.014, 0.0004, card * Kit.put(0.047, 0.027, 0.001, 0, 90), P.m(k, &"paper", Color("ffd095")), 0.0)
	k.extrude([[-0.088,-0.05], [0.088,-0.05], [0.088,0.011], [0.062,0.002], [0.044,-0.003], [0.014,0.021], [-0.004,0.011],
		[-0.03,0.038], [-0.055,0.016], [-0.067,0.022], [-0.088,0.009]], 0.0003, card * Kit.put(0, 0, 0.0016), P.m(k, &"paper", Color("566a73")), 0.0)
	k.extrude([[-0.088,-0.051], [0.088,-0.051], [0.088,-0.013], [0.033,-0.018], [-0.014,-0.009], [-0.088,-0.002]],
		0.0003, card * Kit.put(0, 0, 0.002), P.m(k, &"paper", Color("e7e9e0")), 0.0)
	for tree: Vector2 in [Vector2(-0.071,0.033), Vector2(-0.056,0.046), Vector2(-0.039,0.028), Vector2(0.067,0.036)]:
		var r := tree.y * 0.25
		k.extrude([[-r,0], [0,tree.y], [r,0]], 0.0003, card * Kit.put(tree.x, -0.021, 0.0024), P.m(k, &"paper", Color("2e4b43")), 0.0)
	k.box(Vector3(0.035, 0.019, 0.0004), card * Kit.put(0.011, -0.019, 0.0025), P.m(k, &"paper", P.RUST), 0.0)
	k.extrude([[-0.022,0], [0,0.014], [0.022,0]], 0.0003, card * Kit.put(0.011, -0.010, 0.00295), P.m(k, &"paper", P.INK), 0.0)
	for x: float in [0.002, 0.019]:
		k.box(Vector3(0.006, 0.007, 0.0003), card * Kit.put(x, -0.018, 0.0029), P.m(k, &"paper", Color("ffdc92")), 0.0)
	k.cylinder(0.005, 0.005, card * Kit.put(-0.006, 0.058, 0.0, 0, 90), P.m(k, &"brass"), 0.0008)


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
	# The glass, in a frame. The lid stands open against the wall: somebody wanted to copy something, and then there was a cat. See src/goat/office/copier.gd
	var white := P.m(k, &"plastic", Color("e5e5dc"))
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.024, 0.011, 0.337), Vector3(side * 0.202, 0.2095, -0.001), white, 0.002)
		k.box(Vector3(0.380, 0.011, 0.020 if side < 0.0 else 0.037), Vector3(0, 0.2095, -0.1595 if side < 0.0 else 0.149), white, 0.002)
	k.box(Vector3(0.380, 0.0012, 0.280), Vector3(0, 0.2036, -0.010), P.m(k, &"plastic", Color("0d1012")), 0.0)
	Kit.solid(root, Vector3(0.428, 0.011, 0.337), k.frame * Kit.put(0, 0.2095, -0.001), &"glass", Mats.color(&"plastic", Color("9aa09c")))
	var lid := Kit.put(0, 0.216, -0.166, 0, -83)
	k.slab(Vector3(0.428, 0.016, 0.318), 0.010, lid * Kit.put(0, 0.008, 0.159), white, 0.003)
	k.box(Vector3(0.372, 0.004, 0.268), lid * Kit.put(0, -0.002, 0.159), P.m(k, &"plastic", Color("f4f4f0")), 0.002)
	Kit.solid(root, Vector3(0.428, 0.016, 0.318), k.frame * lid * Kit.put(0, 0.008, 0.159), &"plastic", Mats.color(&"plastic", Color("e5e5dc")))
	for side: float in [-1.0, 1.0]: k.cylinder(0.008, 0.05, Kit.put(side * 0.14 - 0.025, 0.216, -0.168, 0, 0, -90), P.m(k, &"plastic", P.INK))
	k.box(Vector3(0.31, 0.023, 0.004), Vector3(0, 0.095, 0.1735), P.m(k, &"plastic", P.INK), 0.002)
	P.board(root, k, Vector3(0.29, 0.008, 0.15), Kit.put(0, 0.064, 0.245), &"plastic", P.INK)
	for i in 3:
		k.box(Vector3(0.008, 0.001, 0.008), Vector3(0.14 + i * 0.019, 0.216, 0.152), P.m(k, &"plastic", P.GREEN), 0.001)
	for i in 18:
		k.box(Vector3(0.001, 0.032, 0.002), Vector3(0.218, 0.067, -0.12 + i * 0.010), P.m(k, &"plastic", P.INK), 0.0)
	k.box(Vector3(0.022, 0.006, 0.004), Vector3(0, 0.21, 0.170), P.m(k, &"brushed_metal"))
	k.build(root, "Printer")

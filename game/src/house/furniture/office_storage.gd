class_name OfficeStorage
extends RefCounted
## Narrow western storage leaves the route from the door to the desk open.

const P := preload("res://src/house/furniture/office_parts.gd")


static func bookshelf(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.SHELF
	var shade := Kit.new()
	shade.frame = k.frame
	for x: float in [-0.59, 0.59]:
		P.block(root, k, Vector3(0.020, 1.82, 0.32), Kit.put(x, 0.99, 0.16), &"oak")
		# Stile wraps the raw end of every shelf. Pegs sit in the face of the join.
		k.box(Vector3(0.020, 1.820, 0.006), Vector3(x, 0.989, 0.321), P.m(k, &"oak", Color("e9d1ae")), 0.0015)
		k.box(Vector3(0.002, 1.82, 0.32), Vector3(signf(x) * 0.6002, 0.99, 0.16), P.m(k, &"oak"), 0.0006)
		for y: float in [0.088, 0.808, 1.528, 1.888]:
			k.lathe([[0.0043, 0], [0.004, 0.0007], [0, 0.0007]], Kit.put(x, y, 0.3238, 0, 90), P.m(k, &"oak", Color("8b6546")), 0, 10)
		if Kit.keep: shade.box(Vector3(0.020, 1.82, 0.324), Vector3(x, 0.99, 0.162), &"oak", 0)
		for z: float in [0.045, 0.275]:
			P.block(root, k, Vector3(0.026, 0.08, 0.026), Kit.put(x, 0.04, z), &"oak")
			k.box(Vector3(0.031, 0.010, 0.031), Vector3(x, 0.071, z), P.m(k, &"oak", Color("bc946b")), 0.001)
			if Kit.keep: shade.box(Vector3(0.026, 0.08, 0.026), Vector3(x, 0.04, z), &"oak", 0)
	P.block(root, k, Vector3(1.16, 1.80, 0.008), Kit.put(0, 0.99, 0.009), &"birch")
	# Narrow joints between the boards of the backing, behind the climbable spaces.
	for i in 7:
		k.box(Vector3(0.002, 1.78, 0.001), Vector3((i - 3) * 0.145, 0.99, 0.0132), P.m(k, &"birch", Color("83674e")), 0.0)
	for y: float in P.BOARDS:
		P.board(root, k, Vector3(1.20, 0.024, 0.32), Kit.put(0, y - 0.012, 0.16))
		# Solid lipping covers the exposed cut edge. It stops short of the top contact plane.
		var edge := [Vector3(-0.580, y, 0.320), Vector3(0.580, y, 0.320)]
		k.trim([[0.023, -0.003], [0.023, 0.001], [0.0215, 0.003], [0.019, 0.003], [0.018, 0.001],
			[0.016, 0.0036], [0.005, 0.0036], [0.002, 0.0022], [0.001, 0], [0.001, -0.003]],
			edge, Vector3.BACK, P.m(k, &"oak", Color("ead2b5")), false, 0)
		if Kit.keep: shade.box(Vector3(1.20, 0.024, 0.323), Vector3(0, y - 0.012, 0.1615), &"oak", 0)
		for side: float in [-1.0, 1.0]:
			for z: float in [0.065, 0.265]:
				if y <= P.BOARDS[0]: continue
				k.lathe([[0.006, 0], [0.006, 0.002], [0.004, 0.003], [0.004, 0.014], [0.0034, 0.015], [0, 0.015]],
					Kit.put(side * 0.581, y - 0.028, z, 0, 0, 90.0 * side), P.m(k, &"brass"), 0, 8)
				for hole in 3:
					k.lathe([[0.0024, 0], [0, 0]], Kit.put(side * 0.5796, y - 0.060 - hole * 0.032, z, 0, 0, 90.0 * side), P.m(k, &"oak", Color("543827")), 0, 8)
	_postcard(k)
	_field_sample(k)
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
	var node := k.build(root, "OakBookshelf")
	if Kit.keep:
		shade.box(Vector3(1.16, 1.80, 0.008), Vector3(0, 0.99, 0.009), &"oak", 0)
		shade.box(Vector3(1.16, 0.028, 0.012), Vector3(0, 0.055, 0.28), &"oak", 0)
		shade.box(Vector3(0.334, 0.127, 0.034), Vector3(-0.155, 1.31, 0.030), &"oak", 0)
		shade.box(Vector3(0.260, 0.072, 0.019), Vector3(-0.155, 1.406, 0.025), &"oak", 0)
		node.set_meta(&"kit", shade)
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
		var base := k.frame
		k.frame = base * letter * Kit.put(-0.075 + i * 0.070, 0.101 - i * 0.0075, 0.0014, 0, 90)
		OfficeTech.stamp(k, Vector3.ZERO, ["HOME", "BILLS", "POST"][i], P.INK, 0.0016, &"paper")
		k.frame = base * letter * Kit.put(0, 0.072 - i * 0.0075, 0.0024, 0, 90)
		for j in 3:
			var a := Vector3(-0.099, 0, j * 0.006)
			var b := a + Vector3.RIGHT * (0.042 + 0.022 * sin(j * 1.8 + i))
			var down := Vector3.BACK * 0.0014
			k.quad(a, b, b + down, a + down, P.m(k, &"paper", Color("6e7974")))
		k.frame = base
	var front := [[-0.167, 0], [0.167, 0], [0.167, 0.13], [0.107, 0.13], [0.086, 0.105], [-0.086, 0.105], [-0.107, 0.13], [-0.167, 0.13]]
	k.extrude(front, 0.004, rack * Kit.put(0, 0, 0.032), P.m(k, &"paper", P.GREEN), 0.0014)
	# Folded binding follows the thumb cutout. Roll it over both exposed corners.
	var hem: Array[Vector3] = []
	for j in range(7, 1, -1):
		hem.append(rack * Vector3(front[j][0], front[j][1], 0.032))
	k.trim([[0.006, 0], [0.006, 0.0026], [0.002, 0.003], [-0.0004, 0.002], [-0.0004, -0.002], [0.001, -0.0026]],
		hem, Vector3.BACK, P.m(k, &"paper", Color("718278")), false, 0)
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


## A specimen from the walk in the postcard, pinned above the field notebook.
## Both faces of a folded leaflet are drawn with quads to keep the sprig light.
static func _field_sample(k: Kit) -> void:
	var shelf := k.frame
	var card := shelf * Kit.put(0.367, 1.721, 0.014, 0, 0, 3)
	k.frame = card
	k.box(Vector3(0.195, 0.250, 0.002), Kit.HERE, P.m(k, &"paper", P.GREEN), 0.0004)
	k.box(Vector3(0.183, 0.238, 0.0006), Vector3(0, 0, 0.0013), P.m(k, &"paper", Color("ede2c8")), 0.0)
	k.cylinder(0.0045, 0.005, Kit.put(0.013, 0.11, 0.001, 0, 90), P.m(k, &"brass"), 0.0007)
	k.box(Vector3(0.152, 0.0013, 0.0004), Vector3(0, -0.079, 0.0018), P.m(k, &"paper", P.GREEN), 0.0)
	k.frame = card * Kit.put(0, -0.098, 0.002, 0, 90)
	OfficeTech.stamp(k, Vector3(-0.044, 0, 0), "ROWAN", P.GREEN, 0.0032, &"paper")
	OfficeTech.stamp(k, Vector3(0.048, 0, 0), "NOV 04", P.RUST, 0.0023, &"paper")
	var stem := card * Kit.put(0.012, -0.067, 0.0028, 0, 0, 17)
	k.frame = stem
	k.tube([Vector3.ZERO, Vector3(0, 0.124, 0)], [0.0017, 0.00075], Kit.HERE, P.m(k, &"paper", Color("86552d")), false, 1, 5)
	for i in 11:
		var pair := i >> 1
		var side := -1.0 if i % 2 == 0 else 1.0
		var angle := side * (69.0 - pair * 5.0 + sin(i * 2.0) * 6.0) if i < 10 else -4.0
		var length := 0.041 + 0.006 * sin(i * 1.4)
		var base := 0.029 + pair * 0.019 + 0.002 * side
		k.frame = stem * Kit.put(0, base, 0.00085, 0, 0, angle)
		var tip := Vector3(0, length, 0)
		var tint: Color = [Color("566438"), Color("8a843e"), Color("576e4c"), Color("b6813c")][i % 4]
		var a := Vector3(0.007, length * 0.31, -0.0012)
		var b := Vector3(0.006, length * 0.69, -0.0012)
		k.quad(Vector3.ZERO, tip, b, a, P.m(k, &"paper", tint))
		a.x *= -1.1
		b.x *= -0.85
		k.quad(Vector3.ZERO, a, b, tip, P.m(k, &"paper", tint.lightened(0.16)))
	# Flattened berries and the two linen mounting strips.
	k.frame = card
	k.tube([Vector3(0.005, -0.044, 0.0028), Vector3(0.039, -0.019, 0.003), Vector3(0.054, 0.015, 0.003)],
		[0.0013, 0.001, 0.0006], Kit.HERE, P.m(k, &"paper", P.RUST), false, 1, 5)
	for i in 9:
		var offset := Vector2.from_angle(i * 2.4) * (0.0068 * sqrt(float(i)))
		var at := Vector3(0.054 + offset.x, 0.015 + offset.y, 0.004 + (i % 2) * 0.0007)
		var c := Color("bd4d31") if i % 3 != 0 else Color("913f2e")
		# Fine fruit stalks fan out from the last joint beneath the pressed berries.
		k.tube([Vector3(0.048, 0.0014, 0.003), at - Vector3.BACK * 0.001], [0.00075, 0.0004],
			Kit.HERE, P.m(k, &"paper", Color("86552d")), false, 0, 4)
		k.sphere(Vector3(0.0061, 0.0061, 0.0025), at, P.m(k, &"paper", c), 8)
	for strip: Transform3D in [Kit.put(0.008, -0.055, 0.0047, 0, 0, 12), Kit.put(-0.021, 0.045, 0.0043, 0, 0, 21)]:
		k.box(Vector3(0.023, 0.007, 0.0005), strip, P.m(k, &"paper", Color("d7bc8a")), 0.0)
	k.frame = shelf


static func printer(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(P.CABINET.x, 0, P.CABINET.z, 90)
	k.frame = f
	for x: float in [-0.28, 0.28]:
		for z: float in [-0.19, 0.19]:
			P.block(root, k, Vector3(0.035, 0.09, 0.035), Kit.put(x, 0.045, z), &"oak")
			# The 90 mm feet meet the 99 mm underside at square oak shoulders.
			k.box(Vector3(0.043, 0.014, 0.043), Vector3(x, 0.0925, z), P.m(k, &"oak", Color("c39d78")), 0.0015)
			k.box(Vector3(0.040, 0.003, 0.040), Vector3(x, 0.0845, z), P.m(k, &"brass", Color("c8bf9c")), 0.0006)
	P.board(root, k, Vector3(0.66, 0.025, 0.50), Kit.put(0, P.CAB_TOP - 0.0125, 0), &"painted_wood", P.GREEN)
	P.board(root, k, Vector3(0.61, 0.018, 0.46), Kit.put(0, 0.108, 0), &"birch")
	P.board(root, k, Vector3(0.61, 0.018, 0.45), Kit.put(0, 0.335, 0), &"birch")
	for x: float in [-0.314, 0.314]:
		P.block(root, k, Vector3(0.018, 0.44, 0.46), Kit.put(x, 0.327, 0), &"painted_wood", P.GREEN)
	P.block(root, k, Vector3(0.61, 0.44, 0.009), Kit.put(0, 0.327, -0.225), &"birch")
	_cabinet_trim(k)
	# An open cubby exposes the paper supply and gives a broad intermediate landing.
	for i in 2:
		var rail := Kit.put(0, 0.108 + i * 0.227, 0.23 - i * 0.005)
		k.box(Vector3(0.602, 0.014, 0.004), rail, P.m(k, &"painted_wood", P.GREEN), 0.001)
		var tab := rail * Kit.put(0.09 - i * 0.17, 0, 0.0024)
		k.box(Vector3(0.097, 0.015, 0.0018), tab, P.m(k, &"brass", Color("cebca1")), 0.0005)
		k.box(Vector3(0.072, 0.011, 0.001), tab * Kit.put(0, 0, 0.001), P.m(k, &"painted_wood", P.CREAM), 0.0004)
		for side: float in [-1.0, 1.0]:
			k.lathe([[0.002, 0], [0.002, 0.0007], [0, 0.0012]], tab * Kit.put(side * 0.042, 0, 0.0008, 0, 90), P.m(k, &"brass"), 0, 8)
		k.frame = f * tab * Kit.put(0, 0, 0.0018, 0, 90)
		OfficeTech.stamp(k, Vector3.ZERO, "INK" if i == 0 else "PAPER", P.INK, 0.0016, &"painted_wood")
		k.frame = f
	var cabinet := k.build(root, "PrinterCabinet")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = f
		shade.box(Vector3(0.66, 0.025, 0.50), Vector3(0, P.CAB_TOP - 0.0125, 0), &"oak", 0)
		shade.box(Vector3(0.61, 0.018, 0.46), Vector3(0, 0.108, 0), &"oak", 0)
		shade.box(Vector3(0.61, 0.018, 0.45), Vector3(0, 0.335, 0), &"oak", 0)
		shade.box(Vector3(0.61, 0.44, 0.009), Vector3(0, 0.327, -0.225), &"oak", 0)
		for side: float in [-1.0, 1.0]:
			shade.box(Vector3(0.018, 0.44, 0.46), Vector3(side * 0.314, 0.327, 0), &"oak", 0)
			for z: float in [-0.19, 0.19]:
				shade.box(Vector3(0.035, 0.099, 0.035), Vector3(side * 0.28, 0.0495, z), &"oak", 0)
		cabinet.set_meta(&"kit", shade)
	k = Kit.new()
	k.frame = f * Kit.put(0.015, P.CAB_TOP, 0)
	Kit.solid(root, Vector3(0.435, 0.17, 0.345), k.frame * Kit.put(0, 0.097, 0), Mats.surf(&"plastic"), Mats.color(&"plastic", Color("dadbd5")))
	_housing(k)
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
	k.slab(Vector3(0.428, 0.016, 0.318), 0.010, lid * Kit.put(0, 0.008, 0.159), P.m(k, &"plastic", Color("e5e5dc")), 0.003)
	k.extrude(Kit.round_rect(0.379, 0.275, 0.006, 2), 0.002, lid * Kit.put(0, -0.0007, 0.159, 0, -90), P.m(k, &"rubber", Color("646860")), 0.0008)
	k.extrude(Kit.round_rect(0.372, 0.268, 0.005, 2), 0.004, lid * Kit.put(0, -0.002, 0.159, 0, -90), P.m(k, &"plastic", Color("f4f4f0")), 0.0018)
	Kit.solid(root, Vector3(0.428, 0.016, 0.318), k.frame * lid * Kit.put(0, 0.008, 0.159), &"plastic", Mats.color(&"plastic", Color("e5e5dc")))
	_scanner(k, lid)
	_ink(k)
	P.board(root, k, Vector3(0.29, 0.008, 0.15), Kit.put(0, 0.064, 0.245), &"plastic", P.INK)
	_paper_path(k)
	k.extrude(Kit.round_rect(0.022, 0.006, 0.002, 2), 0.005, Vector3(0, 0.21, 0.1695), P.m(k, &"brushed_metal"), 0.0008)
	var machine := k.build(root, "Printer")
	if Kit.keep:
		var shell := Kit.new()
		shell.frame = k.frame
		shell.box(Vector3(0.435, 0.17, 0.345), Vector3(0, 0.097, 0), &"plastic", 0)
		shell.box(Vector3(0.44, 0.028, 0.35), Vector3(0, 0.197, 0), &"plastic", 0)
		shell.box(Vector3(0.428, 0.016, 0.318), lid * Kit.put(0, 0.008, 0.159), &"plastic", 0)
		shell.box(Vector3(0.29, 0.008, 0.15), Vector3(0, 0.064, 0.245), &"plastic", 0)
		machine.set_meta(&"kit", shell)


static func _cabinet_trim(k: Kit) -> void:
	var edge := [Vector3(-0.316, 0.545, 0.250), Vector3(0.316, 0.545, 0.250)]
	k.trim([[0.007, -0.016], [0.007, -0.010], [0.005, -0.007], [0.004, -0.004], [0, -0.003], [-0.002, -0.004]],
		edge, Vector3.BACK, P.m(k, &"painted_wood", P.GREEN.lightened(0.09)), false, 0)
	for s: float in [-1.0, 1.0]:
		var x := 0.314 * s
		var face := [Vector3(x, 0.107, 0.230), Vector3(x, 0.546, 0.230)]
		k.trim([[0.009, -0.003], [0.009, 0], [0.007, 0.002], [0.005, 0.002], [0.003, 0.003],
			[-0.006, 0.003], [-0.009, 0], [-0.009, -0.003]], face, Vector3.BACK, P.m(k, &"painted_wood", Color("60736a")), false, 0)
		for y: float in [0.135, 0.335, 0.514]:
			k.lathe([[0.004, -0.001], [0.004, 0.0005], [0.003, 0.001], [0, 0.001]],
				Kit.put(x, y, 0.233, 0, 90), P.m(k, &"brass", Color("c1ac89")), 0, 10)
			k.box(Vector3(0.005, 0.0009, 0.0004), Kit.put(x, y, 0.234, 0, 0, y * s * 330), P.m(k, &"painted_wood", P.INK), 0)
		for z: float in [-0.175, 0.185]:
			k.lathe([[0.006, 0], [0.006, 0.002], [0.004, 0.003], [0.004, 0.015], [0, 0.015]],
				Kit.put(0.306 * s, 0.322, z, 0, 0, s * 90), P.m(k, &"brass"), 0, 8)
			for i in 4:
				k.lathe([[0.0025, 0], [0, 0]], Kit.put(0.3046 * s, 0.290 - i * 0.032, z, 0, 0, s * 90),
					P.m(k, &"painted_wood", P.INK), 0, 8)


## A removable ink cover, recessed paper path and lower cassette share the original
## collision envelope. Only the middle moulding returns into the mouth of the printer.
static func _housing(k: Kit) -> void:
	var rim := Kit.round_rect(0.435, 0.345, 0.014, 4)
	k.extrude(rim, 0.064, Kit.put(0, 0.150, 0, 0, -90), P.m(k, &"plastic", Color("e5e4db")), 0.003)
	k.extrude(rim, 0.049, Kit.put(0, 0.0365, 0, 0, -90), P.m(k, &"plastic", Color("d4d5cd")), 0.002)
	# Split the straight edge between the two front corner arcs (five points each).
	var throat := rim.slice(0, 15)
	throat.append_array([[-0.161, -0.1725], [-0.157, -0.1715], [-0.155, -0.168],
		[-0.151, -0.144], [-0.151, -0.120], [0.151, -0.120], [0.151, -0.144],
		[0.155, -0.168], [0.157, -0.1715], [0.161, -0.1725]])
	throat.append_array(rim.slice(15))
	k.extrude(throat, 0.057, Kit.put(0, 0.0895, 0, 0, -90), P.m(k, &"plastic", Color("bfc6bf")), 0.0012)
	var frame := k.frame
	for side: float in [-1.0, 1.0]:
		# Recessed vent with shaded lips. The break in the vanes leaves a web between banks.
		k.frame = frame * Kit.put(0.2175 * side, 0.0895, -0.036, 90 * side)
		k.extrude(Kit.round_rect(0.191, 0.040, 0.005, 2), 0.0015, Vector3.ZERO, P.m(k, &"plastic", Color("97a19b")), 0.0006)
		for j in 18:
			var x := 0.010 * (j - 8.5) + (-0.002 if j < 9 else 0.002)
			var p := Vector3(x - 0.003, 0.014, 0.0009)
			var down := Vector3.DOWN * 0.028
			var edge := p + Vector3.RIGHT * 0.0055
			var vane := edge + Vector3(0.002, 0, 0.0015)
			k.quad(p, edge, edge + down, p + down, P.m(k, &"plastic", P.INK))
			k.quad(edge, vane, vane + down, edge + down, P.m(k, &"plastic", Color("71807a")))
			k.quad(vane, p + Vector3.RIGHT * 0.009, p + Vector3.RIGHT * 0.009 + down,
				vane + down, P.m(k, &"plastic", Color("cad0c7")))
	k.frame = frame

	# Paper drawer. A rolled edge stands proud of its finger recess.
	k.extrude(Kit.round_rect(0.375, 0.036, 0.005, 2), 0.002, Vector3(0, 0.037, 0.173), P.m(k, &"plastic", Color("737e78")), 0)
	k.extrude(Kit.round_rect(0.372, 0.033, 0.004, 2), 0.003, Vector3(0, 0.037, 0.174), P.m(k, &"plastic", Color("e0e0d9")), 0.001)
	k.extrude([[-0.064, 0], [-0.055, -0.012], [0.055, -0.012], [0.064, 0]], 0.001,
		Kit.put(0, 0.052, 0.1754), P.m(k, &"plastic", P.INK), 0)
	k.trim([[0.001, 0], [0.006, 0], [0.006, 0.003], [0.004, 0.004], [0, 0.004]],
		[Vector3(-0.058, 0.040, 0.175), Vector3(0.058, 0.040, 0.175)], Vector3.UP, P.m(k, &"plastic", Color("9da8a3")), false, 0)
	k.frame = frame * Kit.put(-0.166, 0.037, 0.1757, 0, 90)
	OfficeTech.stamp(k, Vector3.ZERO, "A4", P.INK, 0.0021)
	k.frame = frame
	k.box(Vector3(0.006, 0.025, 0.001), Vector3(0.163, 0.037, 0.1755), P.m(k, &"plastic", P.INK), 0)
	k.box(Vector3(0.004, 0.005, 0.001), Vector3(0.163, 0.039, 0.176), P.m(k, &"plastic", Color("e79f56")), 0)
	for j in 3:
		k.box(Vector3(0.004, 0.0008, 0.0003), Vector3(0.170, 0.027 + j * 0.010, 0.1755), P.m(k, &"plastic", P.GREEN), 0)


## The moving sheet crosses the nip at y = 86 to 87 mm. Leave its full 210 mm span
## between the two banks. The loose print rests lower down, on the flat tray at 68 mm.
static func _paper_path(k: Kit) -> void:
	var dark := Color("303b3b")
	k.box(Vector3(0.302, 0.058, 0.004), Vector3(0, 0.0895, 0.120), P.m(k, &"rubber", Color("111515")), 0)
	# Two separate facings curl from the paper path onto the outer shell.
	var span := [Vector3(-0.154, 0, 0), Vector3(0.154, 0, 0)]
	k.trim([[0.120, 0.060], [0.170, 0.060], [0.170, 0.066], [0.178, 0.068],
		[0.177, 0.069], [0.154, 0.074], [0.120, 0.074]], span, Vector3.UP, P.m(k, &"plastic", Color("5e6f6c")), false, 0)
	k.trim([[0.120, 0.104], [0.148, 0.104], [0.165, 0.108], [0.173, 0.113], [0.174, 0.117],
		[0.173, 0.118], [0.120, 0.119]], span, Vector3.UP, P.m(k, &"plastic", dark), false, 0)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.010, 0.049, 0.046), Vector3(side * 0.150, 0.089, 0.146), P.m(k, &"plastic", dark), 0)
		k.box(Vector3(0.007, 0.023, 0.006), Vector3(side * 0.142, 0.091, 0.158), P.m(k, &"plastic", Color("829087")), 0)

	var shaft := Kit.put(-0.146, 0.098, 0.158, 0, 0, -90)
	k.lathe([[0.0021, 0], [0.0021, 0.292]], shaft, P.m(k, &"brushed_metal", Color("b5bab5")), 0, 10)
	for i in 4:
		var x: float = [-0.094, -0.032, 0.032, 0.094][i]
		var wheel := shaft * Kit.put(0, x + 0.146, 0)
		k.lathe([[0.002, -0.012], [0.007, -0.012], [0.0085, -0.0105], [0.0085, 0.0105],
			[0.007, 0.012], [0.002, 0.012]], wheel, P.m(k, &"rubber", Color("6f736c")), 0, 12)
		for s: float in [-1.0, 1.0]:
			k.lathe([[0.0087, s * 0.006 - 0.001], [0.0087, s * 0.006 + 0.001]], wheel, P.m(k, &"rubber", P.INK), 0, 12)
			k.box(Vector3(0.004, 0.013, 0.009), Vector3(x + s * 0.015, 0.101, 0.158), P.m(k, &"plastic", Color("75847d")), 0)
		# Smaller traction rollers emerge only halfway through the return plate.
		k.lathe([[0, -0.013], [0.008, -0.013], [0.008, 0.013], [0, 0.013]],
			Kit.put(x, 0.074, 0.155, 0, 0, -90), P.m(k, &"rubber", dark), 0, 10)
	for j in 9:
		var x := (j - 4) * 0.031
		if j % 2 == 0:
			k.trim([[0.125, 0.073], [0.174, 0.069], [0.161, 0.075], [0.125, 0.078]],
				[Vector3(x - 0.002, 0, 0), Vector3(x + 0.002, 0, 0)], Vector3.UP, P.m(k, &"plastic", Color("83928b")), false, 0)
		else:
			k.box(Vector3(0.020, 0.004, 0.005), Vector3(x, 0.113, 0.171), P.m(k, &"plastic", Color("61736c")), 0)

	# Adjustable paper stops. Moulded thumb pads sit on narrow rails with a travel slot.
	for side: float in [-1.0, 1.0]:
		var x := side * 0.118
		k.box(Vector3(0.016, 0.0005, 0.115), Vector3(x, 0.068, 0.242), P.m(k, &"plastic", Color("101718")), 0)
		k.extrude(Kit.round_rect(0.008, 0.106, 0.003, 2), 0.005, Kit.put(x, 0.070, 0.240, 0, -90), P.m(k, &"plastic", Color("616d6a")), 0.001)
		k.extrude([[-0.030, 0], [0.030, 0], [0.023, 0.008], [0.020, 0.012], [-0.010, 0.012], [-0.017, 0.010]],
			0.013, Kit.put(x - side * 0.003, 0.071, 0.225, 90), P.m(k, &"plastic", Color("48665f")), 0.001)
		for j in 5:
			k.box(Vector3(0.011, 0.0012, 0.0016), Vector3(x - side * 0.003, 0.083, 0.209 + j * 0.005), P.m(k, &"plastic", Color("87a095")), 0)
		for j in 7:
			var p := Vector3(x * 1.1, 0.06835, 0.247 + j * 0.007)
			var d := Vector3.RIGHT * side * (0.008 if j % 3 == 0 else 0.004)
			var w := Vector3.BACK * 0.001 * side
			k.quad(p, p + d, p + d + w, p + w, P.m(k, &"plastic", Color("a1aaa2")))
		for rib: float in [0.038, 0.107, 0.138]:
			k.trim([[0.170, 0.061], [0.170, 0.054], [0.196, 0.054], [0.283, 0.058], [0.293, 0.061]],
				[Vector3(rib * side - 0.0014, 0, 0), Vector3(rib * side + 0.0014, 0, 0)], Vector3.UP, P.m(k, &"plastic", Color("414b49")), false, 0)


## The same four inks appear on the folded sheet emblem and behind the level windows.
static func _ink(k: Kit) -> void:
	var frame := k.frame
	var inks := [Color("369da5"), Color("b65173"), Color("edc35d"), P.INK]
	var levels := [0.012, 0.017, 0.007, 0.021]
	k.extrude([[-0.014, -0.012], [0.009, -0.012], [0.014, 0.012], [-0.009, 0.012]],
		0.0018, Vector3(-0.178, 0.150, 0.1726), P.m(k, &"plastic", P.GREEN), 0.0006)
	for i in 4:
		var a := Vector3(-0.1848 + i * 0.005, 0.157, 0.1736)
		var b := a + Vector3.RIGHT * 0.004
		var d := Vector3(-0.003, -0.014, 0)
		k.quad(a, b, b + d, a + d, P.m(k, &"plastic", inks[i]))
	k.frame = frame * Kit.put(-0.117, 0.150, 0.1727, 0, 90)
	OfficeTech.stamp(k, Vector3.ZERO, "INK / 04", P.GREEN, 0.00235)
	k.frame = frame
	k.extrude(Kit.round_rect(0.079, 0.050, 0.006, 3), 0.003, Vector3(0.153, 0.150, 0.173), P.m(k, &"plastic", Color("6b7975")), 0.001)
	k.extrude(Kit.round_rect(0.076, 0.047, 0.005, 3), 0.002, Vector3(0.153, 0.150, 0.1742), P.m(k, &"plastic", P.INK), 0.0007)
	k.frame = frame * Kit.put(0.153, 0.167, 0.1754, 0, 90)
	OfficeTech.stamp(k, Vector3.ZERO, "C   Y K", P.CREAM, 0.002)
	# A five-column M keeps the magenta mark legible at this size.
	var mark := P.m(k, &"plastic", P.CREAM)
	for stroke: Vector3 in [Vector3(-2, 0, 5), Vector3(-1, 1, 1), Vector3(0, 2, 1), Vector3(1, 1, 1), Vector3(2, 0, 5)]:
		var p := Vector3(-0.008 + (stroke.x - 0.5) * 0.0017, 0, (stroke.y - 2.5) * 0.002)
		var width := Vector3.RIGHT * 0.0017
		var height := Vector3.BACK * 0.002 * stroke.z
		k.quad(p, p + width, p + width + height, p + height, mark)
	k.frame = frame
	for i in 4:
		var x := 0.129 + i * 0.016
		var level: float = levels[i]
		var ink: Color = inks[i]
		var top := 0.132 + level
		k.extrude(Kit.round_rect(0.011, 0.029, 0.002, 2), 0.0012, Vector3(x, 0.145, 0.1754), P.m(k, &"plastic", Color("bdc6bf")), 0.0004)
		var a := Vector3(x - 0.0045, top, 0.1761)
		var b := a + Vector3.RIGHT * 0.009
		var end := Vector3.DOWN * level
		k.quad(a, b, b + end, a + end, P.m(k, &"plastic", ink))
		# A narrow bead along the fluid surface catches light inside the clear cover.
		k.quad(a + Vector3.UP * 0.0008, b + Vector3.UP * 0.0008, b, a, P.m(k, &"plastic", ink.lightened(0.26)))
		for j in 5:
			var line := Vector3(x + 0.0057, 0.155 - j * 0.005, 0.1763)
			var left := Vector3.LEFT * (0.003 if j % 2 == 0 else 0.0016)
			var up := Vector3.UP * 0.0007
			k.quad(line, line + left, line + left + up, line + up, P.m(k, &"plastic", Color("7c8984")))
		k.quad(Vector3(x - 0.0054, 0.159, 0.1766), Vector3(x + 0.0054, 0.159, 0.1766),
			Vector3(x + 0.0054, 0.131, 0.1766), Vector3(x - 0.0054, 0.131, 0.1766), P.m(k, &"glass"))


static func _scanner(k: Kit, lid: Transform3D) -> void:
	# The outer knuckles are seated on the scanner. The middle knuckle and its
	# short steel leaf turn with the lid. Leave the pressure pad uninterrupted.
	for side: float in [-1.0, 1.0]:
		var x := side * 0.14
		var hinge := Kit.put(x - 0.027, 0.216, -0.166, 0, 0, -90)
		k.lathe([[0, -0.001], [0.005, -0.001], [0.005, 0.055], [0, 0.055]], hinge, P.m(k, &"brushed_metal"), 0, 10)
		for j in 3:
			k.lathe([[0.005, 0], [0.007, 0], [0.008, 0.001], [0.008, 0.016], [0.007, 0.017], [0.005, 0.017]],
				hinge * Kit.put(0, 0.0185 * j, 0), P.m(k, &"plastic", P.INK if j == 1 else Color("89938e")), 0, 10)
		k.box(Vector3(0.055, 0.009, 0.016), Vector3(x, 0.208, -0.166), P.m(k, &"plastic", Color("59645f")), 0)
		k.extrude([[-0.008, 0], [0.008, 0], [0.008, 0.009], [0.006, 0.013], [-0.006, 0.013], [-0.008, 0.009]],
			0.002, lid * Kit.put(x, -0.0006, 0.005, 0, 90), P.m(k, &"brushed_metal", Color("b9beba")), 0.0005)
		k.lathe([[0.0026, 0], [0.0021, 0.0008], [0, 0.0008]], lid * Kit.put(x, -0.0016, 0.013, 0, 180), P.m(k, &"brushed_metal"), 0, 8)
		k.box(Vector3(0.003, 0.0004, 0.0006), lid * Kit.put(x, -0.0024, 0.013, 18 * side), P.m(k, &"plastic", P.INK), 0)
		for z: float in [0.034, 0.284]:
			k.lathe([[0.006, 0], [0.0057, 0.0026], [0.0045, 0.0036], [0, 0.0036]],
				lid * Kit.put(side * 0.200, 0.0002, z, 0, 180), P.m(k, &"rubber", Color("565b58")), 0, 10)
	# A single reflective face at the cat's contact height. Copier moves a 1.2 mm
	# luminous bar along X at 214.5 mm. All rails sit beneath that sweep.
	k.quad(Vector3(-0.190, 0.2155, -0.1495), Vector3(0.190, 0.2155, -0.1495),
		Vector3(0.190, 0.2155, 0.1305), Vector3(-0.190, 0.2155, 0.1305), P.m(k, &"glass"))
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.003, 0.009, 0.280), Vector3(0.1885 * side, 0.2085, -0.010), P.m(k, &"rubber", Color("41514d")), 0)
		var z := -0.010 + 0.135 * side
		k.box(Vector3(0.375, 0.005, 0.009), Vector3(0, 0.206, z), P.m(k, &"plastic", Color("323c3c")), 0)
		k.lathe([[0.0018, 0], [0.0018, 0.376]], Kit.put(-0.188, 0.210, z, 0, 0, -90), P.m(k, &"brushed_metal", Color("758885")), 0, 8)
	var lip := [Vector3(-0.189, 0.215, 0.129), Vector3(0.189, 0.215, 0.129),
		Vector3(0.189, 0.215, -0.148), Vector3(-0.189, 0.215, -0.148)]
	k.trim([[0.003, -0.002], [0.002, 0.0004], [0, 0.0006], [-0.0015, 0.0002], [-0.0015, -0.003]],
		lip, Vector3.UP, P.m(k, &"rubber", Color("586961")), true, 0)
	# Calibration strip in the home position. Keep the central scan bed dark.
	k.box(Vector3(0.012, 0.002, 0.260), Vector3(-0.181, 0.206, -0.010), P.m(k, &"plastic", Color("52625e")), 0)
	for j in 12:
		var z := -0.138 + j * 0.003
		k.quad(Vector3(-0.186, 0.2073, z), Vector3(-0.179, 0.2073, z), Vector3(-0.179, 0.2073, z + 0.0015),
			Vector3(-0.186, 0.2073, z + 0.0015), P.m(k, &"plastic", P.INK))
	# The ruler starts at the near-left corner of the bed.
	for i in 27:
		var tip := Vector3(-0.1925, 0.21525, 0.129 - 0.010 * i)
		var start := tip + Vector3.LEFT * (0.009 if i % 5 == 0 else 0.005)
		var width := Vector3.BACK * 0.00085
		k.quad(start, tip, tip + width, start + width, P.m(k, &"plastic", P.GREEN))
		if i % 5 == 0:
			OfficeTech.stamp(k, Vector3(-0.207, 0.21525, tip.z), str(i), P.GREEN, 0.001)
	for i in 3:
		var x: float = [-0.184, 0.026, 0.113][i]
		k.extrude([[-0.004, 0], [0.004, 0], [0, 0.005]], 0.0002, Kit.put(x, 0.2152, 0.138, 0, -90), P.m(k, &"plastic", P.INK), 0)
		if i > 0: OfficeTech.stamp(k, Vector3(x - 0.011, 0.2153, 0.136), "A5" if i == 1 else "A4", P.INK, 0.0011)
	_controls(k)


static func _controls(k: Kit) -> void:
	# Bezel surrounds a pale LCD with a tiny dog-eared sheet and copy count.
	k.extrude(Kit.round_rect(0.106, 0.023, 0.004, 2), 0.0018, Kit.put(-0.116, 0.2156, 0.151, 0, -90), P.m(k, &"plastic", P.INK), 0.0007)
	k.box(Vector3(0.094, 0.0006, 0.016), Vector3(-0.116, 0.2164, 0.151), P.m(k, &"plastic", Color("aec6a9")), 0)
	OfficeTech.stamp(k, Vector3(-0.110, 0.2169, 0.151), "1  A4  1:1", P.INK, 0.00178)
	var page := Vector3(-0.160, 0.2169, 0.145)
	var a := Vector3.RIGHT * 0.009
	var b := Vector3.BACK * 0.012
	k.quad(page, page + a, page + a + b, page + b, P.m(k, &"plastic", P.INK))
	page += Vector3(0.0013, 0.0001, 0.0013)
	a.x -= 0.0026
	b.z -= 0.0026
	k.quad(page, page + a, page + a + b, page + b, P.m(k, &"plastic", Color("aec6a9")))
	k.quad(page + Vector3(0.003, 0.0001, 0), page + Vector3(0.007, 0.0001, 0),
		page + Vector3(0.007, 0.0001, 0.004), page + Vector3(0.006, 0.0001, 0.004), P.m(k, &"plastic", P.INK))
	k.quad(Vector3(-0.163, 0.2173, 0.143), Vector3(-0.069, 0.2173, 0.143),
		Vector3(-0.069, 0.2173, 0.159), Vector3(-0.163, 0.2173, 0.159), P.m(k, &"glass"))

	# Soft domes seat into moulded collars. Paw centres and the copy count stay put.
	k.extrude(Kit.round_rect(0.058, 0.023, 0.005, 3), 0.0016, Kit.put(0.159, 0.2154, 0.152, 0, -90), P.m(k, &"plastic", P.INK), 0.0005)
	for i in 3:
		var cap: Color = [Color("50695f"), Color("497d69"), Color("399875")][i]
		var x := 0.14 + i * 0.019
		var at := Vector3(x, 0.2157, 0.152)
		k.lathe([[0.0088, 0], [0.0084, 0.0009], [0.0078, 0.0012], [0.0072, 0.0007], [0.0072, 0]],
			at, P.m(k, &"plastic", Color("87958c")), 0, 16)
		k.lathe([[0.0071, 0], [0.007, 0.0014], [0.0062, 0.002], [0.0047, 0.0023], [0, 0.0023]],
			at, P.m(k, &"rubber", cap), 0, 16)
		for dot in i + 1:
			var p := at + Vector3((dot - i * 0.5) * 0.0025 - 0.00075, 0.00243, -0.002)
			a = Vector3.RIGHT * 0.0015
			b = Vector3.BACK * 0.004
			k.quad(p, p + a, p + a + b, p + b, P.m(k, &"plastic", P.CREAM))
	OfficeTech.stamp(k, Vector3(0.095, 0.21525, 0.152), "COPY", P.INK, 0.0023)

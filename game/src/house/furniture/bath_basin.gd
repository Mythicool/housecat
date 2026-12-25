class_name BathBasin
extends RefCounted
## A small painted cabinet with an open underside and a basin sunk through its top.

const P := preload("res://src/house/furniture/bath_parts.gd")


static func build(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.BASIN
	var shade: Kit = Kit.new() if Kit.keep else null
	if shade: shade.frame = P.BASIN
	for x: float in [-0.324, 0.324]:
		for z: float in [0.055, 0.403]:
			k.lathe([[0.016, 0.0], [0.017, 0.009], [0.014, 0.015], [0.013, 0.025],
					[0.017, 0.092], [0.012, 0.104], [0.015, 0.110], [0.018, 0.114],
					[0.018, 0.122], [0.014, 0.126], [0.014, 0.136], [0.017, 0.140]],
					Vector3(x, 0, z), P.m(k, &"painted_wood", P.SAGE), 0.001, 12)
			k.box(Vector3(0.036, 0.042, 0.036), Vector3(x, 0.160, z), P.m(k, &"painted_wood", P.SAGE), 0.002)
			k.lathe([[0.0165, 0], [0.0175, 0.002], [0.0175, 0.01], [0.0155, 0.013], [0.014, 0.013]],
					Vector3(x, 0, z), P.m(k, &"brass"), 0.0, 12)
			if shade: shade.box(Vector3(0.031, 0.18, 0.031), Vector3(x, 0.09, z), Mats.of(&"oak"), 0.0)
			P.solid(root, Vector3(0.036, 0.18, 0.036), P.BASIN * Kit.put(x, 0.09, z), &"painted_wood", P.SAGE)
		P.board(k, root, Vector3(0.018, 0.64, 0.43), Vector3(x + signf(x) * 0.012, 0.49, 0.225), &"painted_wood", P.SAGE)
	k.trim([[0, 0.152], [0.013, 0.152], [0.018, 0.157], [0.018, 0.162], [0.014, 0.166],
			[0.014, 0.184], [0.021, 0.188], [0.021, 0.192], [0, 0.192]],
			[Vector3(-0.345, 0, 0.424), Vector3(0.345, 0, 0.424)], Vector3.UP, P.m(k, &"painted_wood", P.SAGE))
	P.board(k, root, Vector3(0.65, 0.02, 0.43), Vector3(0, 0.18, 0.225), &"birch")
	P.board(k, root, Vector3(0.65, 0.60, 0.012), Vector3(0, 0.49, 0.016), &"birch")
	P.board(k, root, Vector3(0.65, 0.018, 0.36), Vector3(0, 0.395, 0.208), &"birch")
	# Face the leading end grain and pin the shelf to its two side panels.
	k.box(Vector3(0.656, 0.02, 0.005), Vector3(0, 0.18, 0.4405), P.m(k, &"painted_wood", P.SAGE), 0.001)
	k.box(Vector3(0.69, 0.012, 0.03), Vector3(0, 0.803, 0.424), P.m(k, &"painted_wood", P.SAGE), 0.001)
	k.box(Vector3(0.65, 0.018, 0.006), Vector3(0, 0.395, 0.39), P.m(k, &"birch", Color("dcc5a8")), 0.001)
	for side: float in [-1, 1]:
		for z: float in [0.067, 0.34]:
			k.lathe([[0.003, 0.303], [0.004, 0.305], [0.004, 0.33]], Kit.put(0, 0.382, z, 0, 0, -side * 90), P.m(k, &"brass"), 0.0, 8)
		for y: float in [0.298, 0.688]: _fixed_hinge(k, side, y)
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
			[-0.098, 0.697], [-0.113, 0.6937], [-0.124, 0.693], [-0.128, 0.693]],
			Vector3(0, 0, 0.255), P.m(k, &"porcelain"), true)
	# Close the underside too. The open cabinet gives the cat a clear view up.
	k.slab(Vector3(0.278, 0.008, 0.120), 0.022, Vector3(0, 0.666, 0.255), P.m(k, &"porcelain"), 0.003)
	P.solid(root, Vector3(0.28, 0.024, 0.16), P.BASIN * Kit.put(0, 0.681, 0.255), &"porcelain")
	for x: float in [-0.223, 0.223]:
		P.solid(root, Vector3(0.035, 0.115, 0.18), P.BASIN * Kit.put(x, 0.786, 0.255), &"porcelain")
	for z: float in [0.108, 0.402]:
		P.solid(root, Vector3(0.28, 0.115, 0.025), P.BASIN * Kit.put(0, 0.786, z), &"porcelain")
	_drain(k)
	_plumbing(k, shade)
	var cabinet := k.build(root, "BasinCabinet")
	if shade:
		# Keep the footwell, cupboard opening and basin hollow in the shadow.
		var wood := Mats.of(&"oak")
		for x: float in [-0.336, 0.336]:
			shade.box(Vector3(0.018, 0.64, 0.43), Vector3(x, 0.49, 0.225), wood, 0.0)
		shade.box(Vector3(0.65, 0.037, 0.433), Vector3(0, 0.172, 0.226), wood, 0.0)
		shade.box(Vector3(0.65, 0.6, 0.012), Vector3(0, 0.49, 0.016), wood, 0.0)
		shade.box(Vector3(0.65, 0.018, 0.365), Vector3(0, 0.395, 0.21), wood, 0.0)
		_counter(shade, true)
		KitchenParts.loft(shade, Vector2(0.49, 0.335), 0.13, [[-0.115, 0.665], [-0.04, 0.699], [0, 0.831],
				[0.01, 0.852], [-0.018, 0.852], [-0.043, 0.752], [-0.089, 0.699], [-0.117, 0.693]],
				Vector3(0, 0, 0.255), wood, 0.0, 3, true)
		shade.box(Vector3(0.266, 0.012, 0.108), Vector3(0, 0.668, 0.255), wood, 0.0)
		cabinet.set_meta(&"kit", shade)
	for side: float in [-1.0, 1.0]:
		_door(root, side)
	_tap(root)
	_mirror(root)


static func _drain(k: Kit) -> void:
	var at := Kit.put(0, 0.693, 0.255)
	var chrome := P.m(k, &"chrome")
	k.lathe([[0.025, -0.0005], [0.024, 0.001], [0.021, 0.002], [0.019, 0.002], [0.018, 0.0007],
			[0.016, 0.0007], [0.016, 0.0014], [0.005, 0.002], [0, 0.002]], at, chrome, 0.0, 28)
	for i in 8:
		var hole := at * Kit.put(0, 0, 0, i * 45) * Kit.put(0, 0.00195, 0.011, 0, 3.1)
		k.lathe([[0.0032, 0], [0, 0]], hole, P.m(k, &"black_metal", Color("383735")), 0.0, 10)
	k.lathe([[0.0046, 0.0019], [0.004, 0.003], [0, 0.003]], at, P.m(k, &"chrome"), 0.0, 12)
	k.box(Vector3(0.006, 0.0004, 0.0009), at * Kit.put(0, 0.0031, 0, 32), P.m(k, &"black_metal"), 0.0)


static func _plumbing(k: Kit, shade: Kit) -> void:
	# Offset the return behind the row of oil bottles. The bent pipe stops in
	# a wall escutcheon and both supply lines reach the mixer tails.
	var path := [Vector3(0, 0.66, 0.255)]
	for i in 11:
		var a := i * PI / 10.0
		path.append(Vector3(0.075 * (1 - cos(a)), 0.555 - 0.075 * sin(a), 0.255))
	for i in range(1, 6):
		var a := i * PI / 10.0
		path.append(Vector3(0.15, 0.555 + 0.034 * sin(a), 0.221 + 0.034 * cos(a)))
	path.append(Vector3(0.15, 0.589, 0.019))
	var chrome := P.m(k, &"chrome")
	k.tube(path, 0.018, Kit.HERE, chrome, false, 0, 16)
	k.lathe([[0.0175, 0.633], [0.026, 0.636], [0.026, 0.647], [0.033, 0.655],
			[0.042, 0.658], [0.042, 0.664]], Vector3(0, 0, 0.255), chrome, 0.0008, 18)
	k.lathe([[0.035, 0.019], [0.035, 0.025], [0.031, 0.029], [0.021, 0.032], [0.017, 0.043]],
			Kit.put(0.15, 0.589, 0, 0, 90), chrome, 0.0, 18)
	for nut: Transform3D in [Kit.put(0, 0.58, 0.255), Kit.put(0.15, 0.589, 0.186, 0, 90)]:
		k.lathe([[0.017, -0.012], [0.022, -0.012], [0.024, -0.009], [0.024, 0.008], [0.022, 0.01], [0.017, 0.01]],
				nut, chrome, 0.0, 8)
		k.lathe([[0.017, 0.01], [0.0195, 0.01], [0.0195, 0.012], [0.017, 0.012]], nut, P.m(k, &"black_metal"), 0.0, 12)
	for s: float in [-1, 1]:
		var line := [Vector3(s * 0.185, 0.531, 0.02), Vector3(s * 0.185, 0.531, 0.044), Vector3(s * 0.185, 0.661, 0.044),
				Vector3(s * 0.18, 0.682, 0.044), Vector3(s * 0.098, 0.74, 0.049), Vector3(s * 0.092, 0.759, 0.049), Vector3(s * 0.092, 0.81, 0.049)]
		k.tube(line, 0.007, Kit.HERE, P.m(k, &"copper"), false, 0, 10)
		k.lathe([[0.017, 0.021], [0.017, 0.027], [0.011, 0.031], [0.011, 0.055], [0.006, 0.06], [0.006, 0.07], [0, 0.07]],
				Kit.put(s * 0.185, 0.531, 0, 0, 90), P.m(k, &"brass"), 0.0, 12)
		k.box(Vector3(0.034, 0.009, 0.007), Kit.put(s * 0.185, 0.531, 0.067, 0, 0, s * 21), P.m(k, &"brass"), 0.0015)
		for end: Transform3D in [Kit.put(s * 0.185, 0.548, 0.044), Kit.put(s * 0.092, 0.8, 0.049)]:
			k.lathe([[0.007, -0.008], [0.012, -0.006], [0.012, 0.007], [0.007, 0.009]], end, P.m(k, &"brass"), 0.0, 6)
		if shade: shade.tube(line, 0.007, Kit.HERE, Mats.of(&"oak"), false, 0, 4)
	if shade:
		shade.tube(path, 0.018, Kit.HERE, Mats.of(&"oak"), false, 0, 6)
		shade.box(Vector3(0.055, 0.027, 0.055), Vector3(0, 0.649, 0.255), Mats.of(&"oak"), 0.0)


## A single bullnose marble slab with a rounded cutout. Both loops have
## corresponding corners. Their inner edge disappears under the china lip.
static func _counter(k: Kit, shadow := false) -> void:
	var marble := P.m(k, &"marble")
	var steps := 3 if shadow else 10
	var outside := Kit.round_rect(0.714, 0.474, 0.028, steps)
	var hole := Kit.round_rect(0.470, 0.316, 0.120, steps)
	var rim := []
	for p: Vector2 in outside: rim.append(Vector3(p.x, 0, p.y + 0.24))
	rim.reverse()
	var profile := [[0.0, 0.808], [0.002, 0.810], [0.002, 0.814], [-0.001, 0.817],
			[-0.001, 0.821], [0.002, 0.825], [0.003, 0.831], [0.002, 0.837], [0.0, 0.840]]
	k.trim([[0.0, 0.808], [0.0, 0.84]] if shadow else profile, rim, Vector3.UP, marble, true)
	for top: bool in [false, true]:
		var slab := func(u: float, v: float) -> Vector3:
			var i := roundi((u if top else 1.0 - u) * outside.size()) % outside.size()
			var p: Vector2 = outside[i] if v < 0.5 else hole[i]
			return Vector3(p.x, 0.840 if top else 0.808, p.y + (0.24 if v < 0.5 else 0.255))
		k.sheet(outside.size(), 1, slab, Kit.HERE, marble, Vector2(2.2, 0.095))
	if shadow:
		k.box(Vector3(0.68, 0.084, 0.018), Vector3(0, 0.88, -0.005), marble, 0)
		return
	# The low upstand meets the tiles behind the taps.
	k.trim([[0.0, 0.834], [0.019, 0.834], [0.019, 0.847], [0.014, 0.852],
			[0.014, 0.907], [0.018, 0.910], [0.018, 0.918], [0.012, 0.922], [0.0, 0.922]],
			[Vector3(-0.34, 0, -0.014), Vector3(0.34, 0, -0.014)], Vector3.UP, marble)


static func _screw(k: Kit, at: Transform3D) -> void:
	k.lathe([[0.0024, -0.0004], [0.0024, 0.0003], [0.0018, 0.0008], [0, 0.0008]], at, P.m(k, &"brass"), 0.0, 8)
	k.box(Vector3(0.0035, 0.0002, 0.00065), at * Kit.put(0, 0.00085, 0), P.m(k, &"brass", Color("443323")), 0.0)


## The two outside knuckles and return strap remain on the carcass. Only
## the central knuckle swings with the door, about the actual Leaf pivot.
static func _fixed_hinge(k: Kit, side: float, y: float) -> void:
	var at := Kit.put(side * 0.337, y, 0.445)
	k.box(Vector3(0.0025, 0.043, 0.034), at * Kit.put(side * 0.009, 0, -0.024), P.m(k, &"brass"), 0.0006)
	for sign_y: float in [-1, 1]:
		var end := at * Kit.put(0, 0, 0, 0, 0, 90 - sign_y * 90)
		k.lathe([[0.004, 0.0104], [0.006, 0.0104], [0.006, 0.021], [0.004, 0.023],
				[0.005, 0.025], [0.004, 0.027], [0, 0.028]], end, P.m(k, &"brass"), 0.0, 12)
		k.box(Vector3(0.006, 0.009, 0.009), at * Kit.put(side * 0.007, sign_y * 0.016, -0.0075), P.m(k, &"brass"), 0.0006)
		_screw(k, at * Kit.put(side * 0.0102, sign_y * 0.012, -0.029, 0, 0, -side * 90) * Kit.put(0, 0, 0, sign_y * 27))
	k.lathe([[0, -0.019], [0.004, -0.019], [0.004, 0.019], [0, 0.019]], at, P.m(k, &"brass", Color("867461")), 0.0, 8)


static func _swing_hinge(k: Kit, side: float, y: float) -> void:
	var at := Kit.put(0, y, 0)
	k.lathe([[0.004, -0.010], [0.006, -0.010], [0.006, 0.010], [0.004, 0.010]], at, P.m(k, &"brass"), 0.0, 12)
	k.box(Vector3(0.006, 0.017, 0.014), at * Kit.put(-side * 0.005, 0, 0.009), P.m(k, &"brass"), 0.0006)
	k.extrude(Kit.round_rect(0.032, 0.017, 0.005, 3), 0.0024, at * Kit.put(-side * 0.019, 0, 0.0164), P.m(k, &"brass"), 0.0005)
	for i in 2: _screw(k, at * Kit.put(-side * (0.013 + 0.014 * i), 0, 0.0175, 0, 90) * Kit.put(0, 0, 0, 27 + i * 44))


static func _door(root: Node3D, side: float) -> void:
	var door := Leaf.hinge(root, "BasinDoorLeft" if side < 0 else "BasinDoorRight", P.BASIN * Kit.put(side * 0.337, 0.198, 0.445), Vector3.UP, side * 104, 1.1)
	var k := Kit.new()
	var x := -side * 0.166
	var mid := x - side * 0.0025
	k.box(Vector3(0.331, 0.598, 0.016), Vector3(mid, 0.299, 0), P.m(k, &"painted_wood", P.SAGE), 0.002)
	# Applied rails leave a shallow recessed panel and a real seam between the doors.
	for y: float in [0.024, 0.574]:
		k.box(Vector3(0.331, 0.043, 0.009), Vector3(mid, y, 0.011), P.m(k, &"painted_wood", P.SAGE))
	for dx: float in [-0.14, 0.14]:
		var lip := 0.005 if dx * side < 0 else 0.0
		k.box(Vector3(0.043 + lip, 0.51, 0.009), Vector3(x + dx - side * lip * 0.5, 0.299, 0.011), P.m(k, &"painted_wood", P.SAGE))
	var bead := [Vector3(x + 0.118, 0.045, 0), Vector3(x + 0.118, 0.553, 0),
			Vector3(x - 0.118, 0.553, 0), Vector3(x - 0.118, 0.045, 0)]
	k.trim([[0.004, 0.013], [0, 0.017], [-0.004, 0.017], [-0.010, 0.011],
			[-0.014, 0.011], [-0.015, 0.007]], bead, Vector3.BACK, P.m(k, &"painted_wood", P.SAGE.lightened(0.05)), true)
	var handle := Vector3(-side * 0.284, 0.49, 0.036)
	k.lathe([[0.018, 0.007], [0.018, 0.017], [0.017, 0.018], [0.016, 0.018], [0.014, 0.020], [0.008, 0.021],
			[0.005, 0.025], [0.006, 0.029], [0.014, 0.032], [0.015, 0.037],
			[0.012, 0.043], [0.008, 0.045], [0.007, 0.044], [0, 0.046]], Kit.put(handle.x, handle.y, 0, 0, 90), P.m(k, &"brass"), 0.00045, 20)
	var bolt := Kit.put(handle.x, handle.y, -0.008, 0, -90)
	k.lathe([[0.009, -0.001], [0.009, 0.001], [0.005, 0.002], [0, 0.002]], bolt, P.m(k, &"brass"), 0, 10)
	_screw(k, bolt * Kit.put(0, 0.002, 0, 26))
	for y: float in [0.10, 0.49]: _swing_hinge(k, side, y)
	var panel := k.build(door, "Panel")
	if Kit.keep:
		var shade := Kit.new()
		shade.box(Vector3(0.331, 0.598, 0.021), Vector3(mid, 0.299, 0.0025), Mats.of(&"oak"), 0.0)
		shade.box(Vector3(0.029, 0.029, 0.033), Vector3(handle.x, handle.y, 0.0295), Mats.of(&"oak"), 0.0)
		panel.set_meta(&"kit", shade)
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
	var spout := [Vector3(0, 0.118, 0), Vector3(0, 0.176, 0.004), Vector3(0, 0.216, 0.030),
			Vector3(0, 0.230, 0.080), Vector3(0, 0.219, 0.130), Vector3(0, 0.205, 0.151),
			Vector3(0, 0.193, 0.158), Vector3(0, 0.18, 0.16)]
	k.tube(spout, 0.01, Kit.HERE, metal, true, 0, 16)
	# RunningTap starts its stream at this exact outlet.
	k.lathe([[0.008, 0.162], [0.014, 0.162], [0.014, 0.166], [0.012, 0.168],
			[0.012, 0.181], [0.010, 0.186]], Vector3(0, 0, 0.16), metal, 0.0006, 14)
	k.cylinder(0.009, 0.002, Vector3(0, 0.163, 0.16), P.m(k, &"black_metal"), 0)
	# A faceted end band, a fine screen inside the nozzle and two china indices.
	k.lathe([[0.012, 0.171], [0.0134, 0.172], [0.0134, 0.176], [0.012, 0.177]], Vector3(0, 0, 0.16), P.m(k, &"brass"), 0.0, 10)
	for i in 5:
		var d := (i - 2) * 0.003
		var length := 2.0 * sqrt(0.008 * 0.008 - d * d)
		k.box(Vector3(length, 0.0004, 0.0004), Vector3(0, 0.1629, 0.16 + d), P.m(k, &"brass"), 0)
		k.box(Vector3(0.0004, 0.0004, length), Vector3(d, 0.1628, 0.16), P.m(k, &"brass"), 0)
	for s: float in [-1, 1]:
		k.lathe([[0.008, 0.062], [0.012, 0.064], [0.012, 0.074], [0.01, 0.076], [0.01, 0.082]],
				Kit.put(0, 0.071, 0, 0, 0, -90 * s), P.m(k, &"brass"), 0.0, 8)
		var index := Kit.put(0.092 * s, 0.115, 0)
		k.lathe([[0.012, -0.003], [0.0135, -0.002], [0.0135, 0.001], [0.0115, 0.0025], [0.01, 0.002]],
				index, P.m(k, &"brass"), 0.0, 18)
		k.lathe([[0.011, 0.001], [0.01, 0.003], [0, 0.003]], index, P.m(k, &"porcelain"), 0.0, 18)
		if s < 0:
			var red := P.m(k, &"porcelain", Color("95332b"))
			for x: float in [-0.0028, 0.0028]:
				k.box(Vector3(0.0014, 0.0003, 0.01), index * Kit.put(x, 0.0031, 0), red, 0)
			k.box(Vector3(0.005, 0.0003, 0.0014), index * Kit.put(0, 0.0031, 0), red, 0)
		else:
			var arc := []
			for j in 11:
				var a := (0.22 + 1.56 * j / 10) * PI
				arc.append(Vector3(0.0044 * cos(a), 0.003, 0.0044 * sin(a)))
			k.tube(arc, 0.0008, index, P.m(k, &"porcelain", Color("285171")), false, 0, 5)
	var mixer := k.build(tap, "BrassMixer")
	if Kit.keep:
		var shade := Kit.new()
		for x: float in [-0.092, 0.0, 0.092]:
			shade.lathe([[0.023, 0], [0.012, 0.016], [0.012, 0.116], [0, 0.116]], Vector3(x, 0, 0), metal, 0.0, 8)
			if x != 0.0:
				shade.box(Vector3(0.063, 0.01, 0.01), Vector3(x, 0.107, 0), metal, 0.0)
				shade.box(Vector3(0.01, 0.01, 0.063), Vector3(x, 0.107, 0), metal, 0.0)
		shade.tube(spout, 0.01, Kit.HERE, metal, false, 0, 6)
		shade.box(Vector3(0.182, 0.018, 0.018), Vector3(0, 0.071, 0), metal, 0.0)
		shade.box(Vector3(0.025, 0.022, 0.025), Vector3(0, 0.173, 0.16), metal, 0.0)
		mixer.set_meta(&"kit", shade)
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
	# The cleats bridge the wall trim behind the mirror. A fine dark fillet
	# seats the glass against the brass without altering the reflection pass.
	var wood := P.m(k, &"oak")
	for y: float in [1.282, 1.86]:
		k.box(Vector3(0.512, 0.042, 0.047), Vector3(0, y, -0.0075), wood, 0.002)
	k.trim([[0, 0.044], [0, 0.048], [-0.002, 0.049], [-0.0045, 0.045], [-0.0045, 0.041]],
			frame, Vector3.BACK, P.m(k, &"brass", Color("85674a")), true, 0)
	for x: float in [-0.300, 0.300]:
		for y: float in [1.195, 1.945]: _screw(k, Kit.put(x, y, 0.057, 0, 90) * Kit.put(0, 0, 0, 43))
	var mirror := k.build(root, "Mirror")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = P.BASIN
		shade.box(Vector3(0.61, 0.76, 0.037), Vector3(0, 1.57, 0.0335), wood, 0.0)
		mirror.set_meta(&"kit", shade)
	var lamp := Node3D.new()
	lamp.name = "MirrorLamp"
	lamp.transform = P.BASIN * Kit.put(0, 2.055, 0.12)
	root.add_child(lamp)
	k = Kit.new()
	var brass := P.m(k, &"brass")
	k.lathe([[0.064, -0.152], [0.064, -0.147], [0.061, -0.143], [0.056, -0.143], [0.055, -0.139],
			[0.047, -0.135], [0.032, -0.131], [0.024, -0.123], [0.022, -0.114], [0.017, -0.111],
			[0.014, -0.105], [0.014, -0.029], [0.021, -0.021], [0.021, 0.002], [0.018, 0.013],
			[0.012, 0.02], [0.008, 0.022], [0, 0.022]], Kit.put(0, 0, 0, 0, 90), brass, 0.0, 24)
	k.rod(Vector3(-0.22, 0, 0), Vector3(0.22, 0, 0), 0.016, brass)
	var opal := Fixtures.glow_mat(Color(1.0, 0.92, 0.81))
	for s: float in [-1, 1]:
		# The flared cups meet the glass just beyond the globe's pole.
		k.lathe([[0.015, 0.148], [0.019, 0.149], [0.019, 0.153], [0.017, 0.155], [0.017, 0.161],
				[0.02, 0.165], [0.026, 0.171], [0.03, 0.18], [0.03, 0.183], [0.032, 0.184],
				[0.032, 0.188], [0.03, 0.19], [0.026, 0.19]], Kit.put(0, 0, 0, 0, 0, -90 * s), brass, 0.0, 22)
		k.sphere(0.053, Vector3(s * 0.23, 0, 0), opal, 24)
	k.build(lamp, "OpalGlobes", Kit.HERE, false)
	# A single point lights both globes. Keep the sun shadow on the shade
	# layer so the crossbar doesn't project a dark band across the wall.
	var shade := Kit.new()
	shade.box(Vector3(0.39, 0.032, 0.032), Vector3.ZERO, brass, 0.0)
	shade.box(Vector3(0.028, 0.028, 0.15), Vector3(0, 0, -0.075), brass, 0.0)
	for x: float in [-0.23, 0.23]:
		shade.lathe([[0, -0.053], [0.04, -0.034], [0.053, 0], [0.04, 0.034], [0, 0.053]], Vector3(x, 0, 0), brass, 0.0, 10)
	var proxy := shade.build(lamp, "GlobeShadow", Kit.HERE, false)
	proxy.mesh.surface_set_material(0, null)
	proxy.layers = LivingShade.LAYER
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if World.light != null:
		World.light.add_lamp(&"bath_mirror", lamp, Color(1.0, 0.87, 0.70), 0.55, 3.8, Vector3(0, -0.015, 0.06))
		var bulb := World.light.lamps[&"bath_mirror"].light as OmniLight3D
		bulb.shadow_caster_mask &= ~LivingShade.LAYER

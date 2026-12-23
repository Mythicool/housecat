class_name LivingMedia
extends RefCounted
## Media furniture, including the backs seen from the cat's height. Front is -z; at is the floor centre.
## Example: var screen := LivingMedia.television(root, Kit.put(2, 0, 1)); var deck := LivingMedia.records(root, Kit.put(4, 0, 1))


static func television(root: Node3D, at: Transform3D) -> Node3D:
	var k := LivingKit.start("TelevisionCabinet")
	k.frame = at
	var wood := Mats.of("walnut")
	var black := Mats.of("plastic", Color(0.035, 0.036, 0.040))
	var white := Mats.of("plastic", Color(0.87, 0.87, 0.83))
	var rubber := Mats.of("rubber", Color(0.025, 0.025, 0.028))
	var metal := Mats.of("brushed_metal")
	var brass := Mats.of("brass")
	var gi := Mats.color("walnut")
	_board(k, root, Vector3(1.70, 0.019, 0.42), Kit.put(0, 0.4905, 0), wood, gi, 0.008)
	_board(k, root, Vector3(1.662, 0.019, 0.42), Kit.put(0, 0.1845, 0), wood, gi)
	for x: float in [-0.8405, -0.29, 0.29, 0.8405]:
		_board(k, root, Vector3(0.019, 0.287, 0.42), Kit.put(x, 0.3375, 0), wood, gi)
	for x: float in [-0.56525, 0.56525]:
		k.box(Vector3(0.5315, 0.287, 0.019), Vector3(x, 0.3375, 0.2005), wood)
		k.box(Vector3(0.5315, 0.019, 0.365), Vector3(x, 0.335, 0.005), wood)
		_tv_door(root, at, x < 0, wood, brass, gi)
	_board(k, root, Vector3(0.561, 0.019, 0.38), Kit.put(0, 0.335, 0.005), wood, gi)
	_legs(k, [-0.78, 0.0, 0.78], 0.16, wood)
	# Devices sit on the boards, with the router's antennas clear of the top.
	k.box(Vector3(0.27, 0.055, 0.24), Vector3(-0.065, 0.2215, -0.035), black)
	k.box(Vector3(0.165, 0.002, 0.0015), Vector3(-0.080, 0.232, -0.1558), rubber, 0.0)
	_glow(root, at * Kit.put(0.048, 0.226, -0.157), Vector3(0.009, 0.002, 0.001), Color(0.65, 0.82, 1), 0.25, "ConsoleLight")
	k.slab(Vector3(0.17, 0.027, 0.105), 0.009, Vector3(-0.11, 0.358, -0.035), white)
	for x: float in [-0.177, -0.043]:
		k.tube([Vector3(x, 0.364, 0.009), Vector3(x, 0.380, 0.022), Vector3(x, 0.446, 0.025)], 0.003, Kit.HERE, white)
	var green := Fixtures.glow_mat(Color(0.25, 1.0, 0.35))
	for i in 5:
		_glow_mat(root, at * Kit.put(-0.150 + i * 0.015, 0.357, -0.088), Vector3(0.002, 0.002, 0.001), green, 0.25, "RouterLight")
	k.box(Vector3(0.115, 0.032, 0.13), Vector3(0.105, 0.3605, -0.030), black)
	k.box(Vector3(0.025, 0.007, 0.001), Vector3(0.105, 0.360, -0.0958), rubber)
	# The panel has a recessed face; the QuadMesh is the replaceable picture surface.
	k.box(Vector3(1.24, 0.715, 0.028), Vector3(0, 0.9225, -0.041), black, 0.002)
	k.box(Vector3(0.80, 0.36, 0.035), Vector3(0, 0.815, -0.0095), black, 0.003)
	for i in 34:
		k.box(Vector3(0.012, 0.0025, 0.001), Vector3(-0.35 + i * 0.021, 0.970, 0.0085), rubber, 0.0)
	for i in 4:
		k.box(Vector3(0.021, 0.012, 0.009), Vector3(-0.19 + i * 0.105, 0.690, 0.0125), metal, 0.001)
		k.box(Vector3(0.015, 0.007, 0.016), Vector3(-0.19 + i * 0.105, 0.690, 0.024), black, 0.001)
	k.slab(Vector3(0.34, 0.010, 0.21), 0.018, Vector3(0, 0.505, -0.025), black, 0.001)
	k.box(Vector3(0.052, 0.073, 0.018), Vector3(0, 0.5465, -0.015), black)
	var screen := MeshInstance3D.new()
	screen.name = "TvScreen"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.226, 0.690)
	screen.mesh = quad
	screen.material_override = Mats.plain(Color(0.010, 0.010, 0.012), 0.20)
	screen.transform = at * Kit.put(0, 0.928, -0.0555, 180)
	screen.add_to_group("tv_screen")
	root.add_child(screen)
	_glow(root, at * Kit.put(0.53, 0.570, -0.0558), Vector3(0.003, 0.002, 0.001), Color(1, 0.025, 0.01), 0.3, "Standby")
	Kit.solid(root, Vector3(1.24, 0.715, 0.05), at * Kit.put(0, 0.9225, -0.030), &"plastic", Color(0.05, 0.05, 0.05))
	for s: float in [-1.0, 1.0]:
		var speaker_at := Kit.put(s * 0.755, 0.500, -0.02, s * 8.0)
		k.frame = at * speaker_at
		_speaker(k, wood, black, rubber, metal)
		Kit.solid(root, Vector3(0.155, 0.265, 0.185), at * speaker_at * Kit.put(0, 0.1405, 0), &"wood", gi)
	k.frame = at
	k.quiet = true
	_tv_wires(k, black, white, rubber, metal)
	k.place(root)
	return screen


static func _tv_door(root: Node3D, at: Transform3D, left: bool, wood: Material, brass: Material, gi: Color) -> void:
	var sign_x := 1.0 if left else -1.0
	var title := "TvDoorLeft" if left else "TvDoorRight"
	var door := Leaf.hinge(root, title, at * Kit.put(-sign_x * 0.829, 0.199, -0.204), Vector3.UP, sign_x * 100.0, 2.0)
	door.sound = &"cupboard"
	var k := Kit.new()
	var centre := sign_x * 0.263
	k.box(Vector3(0.526, 0.278, 0.006), Vector3(centre, 0.139, 0), wood, 0.001)
	for y: float in [0.009, 0.269]:
		k.extrude([[-0.263, -0.009], [0.263, -0.009], [0.263, 0.009], [-0.263, 0.009]],
			0.012, Vector3(centre, y, -0.009), wood, 0.001)
	for x: float in [0.009, 0.517]:
		k.extrude([[-0.009, -0.121], [0.009, -0.121], [0.009, 0.121], [-0.009, 0.121]],
			0.012, Vector3(sign_x * x, 0.139, -0.009), wood, 0.001, true)
	for i in 30:
		k.extrude([[-0.005, -0.120], [0.005, -0.120], [0.005, 0.120], [-0.005, 0.120]], 0.012,
			Vector3(sign_x * (0.031 + i * 0.016), 0.139, -0.009), wood, 0.0008, true)
	door.handle = Vector3(sign_x * 0.491, 0.145, -0.026)
	k.rod(Vector3(sign_x * 0.491, 0.145, -0.015), door.handle, 0.003, brass)
	k.sphere(0.007, door.handle, brass, 12)
	k.build(door, "Looks")
	door.solid(Vector3(0.526, 0.278, 0.018), Vector3(centre, 0.139, -0.006), &"wood", gi)


static func _speaker(k: Kit, wood: Material, black: Material, rubber: Material, metal: Material) -> void:
	for x: float in [-0.052, 0.052]:
		for z: float in [-0.063, 0.063]:
			k.cylinder(0.009, 0.008, Vector3(x, 0.004, z), rubber)
	k.box(Vector3(0.155, 0.265, 0.185), Vector3(0, 0.1405, 0), wood, 0.003)
	k.box(Vector3(0.141, 0.250, 0.005), Vector3(0, 0.1405, -0.094), black, 0.001)
	var front := Kit.put(0, 0.102, -0.098, 0, -90)
	k.lathe([[0.044, 0], [0.055, 0], [0.058, 0.003], [0.054, 0.006], [0.044, 0.004]], front, rubber, 0.0, 32)
	k.lathe([[0, -0.004], [0.020, -0.004], [0.045, 0.003]], front, black, 0.0, 32)
	k.lathe([[0.018, -0.003], [0.017, 0.002], [0.010, 0.008], [0, 0.010]], front, rubber, 0.0, 24)
	var tweeter := Kit.put(0, 0.213, -0.098, 0, -90)
	k.lathe([[0.014, 0], [0.021, 0], [0.021, 0.002], [0.014, 0.003]], tweeter, metal, 0.0, 24)
	k.lathe([[0.014, 0], [0.012, 0.006], [0.006, 0.011], [0, 0.012]], tweeter, black, 0.0, 24)
	# Rear terminals and a flared bass port make the back a finished surface.
	k.lathe([[0.013, 0], [0.020, 0], [0.020, 0.003], [0.013, 0.004], [0.011, -0.015]],
		Kit.put(0, 0.195, 0.093, 0, 90), rubber, 0.0, 20)
	for x: float in [-0.023, 0.023]:
		k.box(Vector3(0.012, 0.013, 0.009), Vector3(x, 0.060, 0.096), black, 0.001)
		k.cylinder(0.003, 0.007, Kit.put(x, 0.060, 0.103, 0, 90), metal)


static func _tv_wires(k: Kit, black: Material, white: Material, rubber: Material, metal: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 74031
	k.slab(Vector3(0.38, 0.045, 0.055), 0.010, Vector3(0.16, 0.0225, 0.345), white, 0.002)
	for i in 5:
		var x := -0.003 + i * 0.068
		k.cylinder(0.021, 0.0015, Vector3(x, 0.0455, 0.345), rubber, 0.0)
		k.cylinder(0.0185, 0.001, Vector3(x, 0.0465, 0.345), white, 0.0)
		for dx: float in [-0.006, 0.006]:
			k.cylinder(0.002, 0.001, Vector3(x + dx, 0.0475, 0.345), black, 0.0)
		if i < 4:
			k.box(Vector3(0.030, 0.026, 0.031), Vector3(x, 0.060, 0.345), black, 0.003)
	k.tint = Color(0.8, 0.03, 0.02)
	k.box(Vector3(0.019, 0.004, 0.026), Vector3(0.319, 0.047, 0.345), white, 0.001)
	k.tint = Color.WHITE
	k.box(Vector3(0.075, 0.080, 0.008), Vector3(0.35, 0.29, 0.401), white)
	k.box(Vector3(0.027, 0.033, 0.026), Vector3(0.35, 0.29, 0.385), white)
	k.tube([Vector3(0.35, 0.276, 0.379), Vector3(0.358, 0.20, 0.379), Vector3(0.38, 0.08, 0.374),
		Vector3(0.40, 0.010, 0.369), Vector3(0.43, 0.0036, 0.315), Vector3(0.39, 0.0036, 0.281),
		Vector3(0.34, 0.010, 0.30), Vector3(0.35, 0.023, 0.345)], 0.0036, Kit.HERE, white, true, 1, 6)
	for x: float in [-0.62, 0.60]:
		k.box(Vector3(0.095, 0.034, 0.056), Kit.put(x, 0.017, 0.311, x * 36), black, 0.004)
	# Start points belong to the four TV plugs, console, router, box and speakers.
	var starts: Array[Vector3] = [Vector3(-0.19, 0.690, 0.032), Vector3(-0.085, 0.690, 0.032),
		Vector3(0.02, 0.690, 0.032), Vector3(0.125, 0.690, 0.032), Vector3(-0.12, 0.218, 0.088),
		Vector3(-0.05, 0.218, 0.088), Vector3(-0.14, 0.358, 0.020), Vector3(-0.08, 0.358, 0.020),
		Vector3(0.105, 0.36, 0.038), Vector3(-0.767, 0.56, 0.078), Vector3(0.767, 0.56, 0.078)]
	for i in starts.size():
		var r := rng.randf_range(0.0022, 0.0036)
		var start := starts[i]
		var drop_x := clampf(start.x + rng.randf_range(-0.09, 0.09), -0.79, 0.79)
		var lane := 0.235 + i * 0.005
		var end := Vector3(-0.003 + (i % 4) * 0.068, 0.073, 0.345)
		if i >= 4: end = Vector3(rng.randf_range(-0.65, 0.66), r, rng.randf_range(0.25, 0.30))
		if i == 4: end = Vector3(-0.62, 0.017, 0.28)
		if i == 8: end = Vector3(0.60, 0.017, 0.28)
		var floor_y := r + 0.001
		if i == 5: end = Vector3(-0.407, 0.004, 0.30)
		var points: Array = [start, Vector3(start.x, start.y + 0.008, 0.18),
			Vector3(drop_x, maxf(start.y - 0.075, 0.14), lane), Vector3(drop_x + 0.025, 0.075, lane),
			Vector3(drop_x + 0.05, floor_y + 0.008, lane), Vector3(drop_x + 0.09, floor_y + 0.002, lane + 0.018),
			Vector3(end.x + 0.09, floor_y + (i % 3) * 0.006, 0.300), Vector3(end.x - 0.06, floor_y + 0.001, 0.250), end]
		if i < 4: points.insert(points.size() - 1, Vector3(end.x, 0.09, 0.308))
		# Leads from above must clear the rear edge of the cabinet's top.
		if start.y > 0.5:
			points[1] = Vector3(start.x, maxf(0.535, start.y - 0.10), 0.23)
			points[2] = Vector3(drop_x, 0.45, lane)
		k.tint = Color(0.48, 0.49, 0.50) if i in [5, 8] else Color.WHITE
		var cable_mat := white if i in [5, 8] else rubber
		if i == 7:
			k.tint = Color(0.08, 0.23, 0.68)
			cable_mat = white
		k.tube(points, r, Kit.HERE, cable_mat, true, 1, 5)
		k.tint = Color.WHITE
		if i >= 4 and i != 5:
			k.box(Vector3(0.011, 0.008, 0.022), end + Vector3(0, 0.004, 0), black, 0.001)
			k.box(Vector3(0.008, 0.005, 0.006), end + Vector3(0, 0.004, -0.012), metal, 0.0)
	# Four loose turns form an extension of the console lead, held at one point.
	for turn in 4:
		var coil: Array = []
		for j in 11:
			var a := TAU * j / 10.0
			coil.append(Vector3(-0.47 + 0.063 * cos(a), 0.004 + (turn + j / 10.0) * 0.005, 0.30 + 0.045 * sin(a)))
		k.tube(coil, 0.0022, Kit.HERE, rubber, true, 1, 5)
	k.tube([Vector3(-0.407, 0.024, 0.30), Vector3(-0.395, 0.020, 0.31), Vector3(-0.37, 0.007, 0.32),
		Vector3(-0.34, 0.003, 0.31), Vector3(-0.31, 0.003, 0.29), Vector3(-0.29, 0.004, 0.29)],
		0.0022, Kit.HERE, rubber, true, 1, 5)
	k.box(Vector3(0.012, 0.008, 0.022), Vector3(-0.29, 0.005, 0.29), black, 0.001)
	k.box(Vector3(0.007, 0.028, 0.012), Vector3(-0.407, 0.014, 0.30), black, 0.0005)
	k.box(Vector3(0.025, 0.001, 0.004), Kit.put(-0.393, 0.027, 0.30, 15), black, 0.0)


static func records(root: Node3D, at: Transform3D) -> Dictionary:
	var k := LivingKit.start("RecordCabinet")
	k.frame = at
	var wood := Mats.of("oak", Color(0.93, 0.86, 0.78))
	var walnut := Mats.of("walnut")
	var black := Mats.of("plastic", Color(0.025, 0.026, 0.030))
	var rubber := Mats.of("rubber", Color(0.022, 0.022, 0.024))
	var metal := Mats.of("brushed_metal")
	var brass := Mats.of("brass")
	var paper := Mats.of("paper")
	var gi := Mats.color("oak", Color(0.93, 0.86, 0.78))
	_board(k, root, Vector3(1.05, 0.018, 0.40), Kit.put(0, 0.691, 0), wood, gi, 0.006)
	_board(k, root, Vector3(1.014, 0.018, 0.40), Kit.put(0, 0.184, 0), wood, gi)
	_board(k, root, Vector3(1.014, 0.018, 0.375), Kit.put(0, 0.536, -0.0035), wood, gi)
	for x: float in [-0.516, 0.516]:
		_board(k, root, Vector3(0.018, 0.489, 0.40), Kit.put(x, 0.4375, 0), wood, gi)
	k.box(Vector3(1.014, 0.489, 0.018), Vector3(0, 0.4375, 0.191), wood)
	_board(k, root, Vector3(0.018, 0.334, 0.375), Kit.put(0, 0.36, -0.0035), wood, gi)
	_board(k, root, Vector3(0.018, 0.137, 0.375), Kit.put(0.03, 0.6135, -0.0035), wood, gi)
	_legs(k, [-0.455, 0.455], 0.15, wood)
	_sleeves(k, paper)
	Kit.solid(root, Vector3(0.336, 0.315, 0.315), at * Kit.put(-0.330, 0.3505, -0.020), &"paper", Color(0.25, 0.23, 0.21))
	Kit.solid(root, Vector3(0.2016, 0.315, 0.315), at * Kit.put(0.1158, 0.3505, -0.020), &"paper", Color(0.30, 0.27, 0.23))
	for i in 7:
		var lean := 2.0 + i * 10.0 / 6.0
		var xf := Kit.put(0.222 + i * 0.014 + sin(deg_to_rad(lean)) * 0.1575,
			0.193 + cos(deg_to_rad(lean)) * 0.1575, -0.02, 0, 0, -lean)
		Kit.solid(root, Vector3(0.0032, 0.315, 0.315), at * xf, &"paper", Color(0.30, 0.27, 0.23))
	_amplifier(k, root, at, black, rubber, metal)
	_record_drawer(root, at, wood, brass, gi)
	var player := at * Kit.put(-0.23, 0.70, 0)
	k.frame = player
	for x: float in [-0.177, 0.177]:
		for z: float in [-0.131, 0.131]:
			k.cylinder(0.016, 0.012, Vector3(x, 0.006, z), rubber)
	k.slab(Vector3(0.445, 0.058, 0.355), 0.006, Vector3(0, 0.041, 0), walnut, 0.002)
	k.box(Vector3(0.429, 0.003, 0.339), Vector3(0, 0.0715, 0), black, 0.0008)
	Kit.solid(root, Vector3(0.445, 0.058, 0.355), player * Kit.put(0, 0.041, 0), &"wood", Mats.color("walnut"))
	var platter := _platter(root, player, metal, rubber, paper)
	var arm := _tonearm(k, root, player, black, metal)
	var lid := _lid(k, root, player, black)
	k.cylinder(0.008, 0.003, Vector3(-0.183, 0.0745, -0.139), metal)
	k.box(Vector3(0.022, 0.002, 0.009), Vector3(-0.142, 0.074, -0.142), rubber, 0.0005)
	k.box(Vector3(0.006, 0.004, 0.008), Vector3(-0.148, 0.077, -0.142), metal, 0.0005)
	k.frame = at
	# A narrow wall gap: these leads fall straight down, without crossing the back board.
	for i in 2:
		var x := -0.10 + i * 0.045
		var z := 0.203 + i * 0.004
		var start := Vector3(x, 0.742, 0.178)
		k.box(Vector3(0.010, 0.009, 0.008), start, black, 0.001)
		k.tube([start, Vector3(x, 0.723, z), Vector3(x + 0.012, 0.665, z), Vector3(x + 0.015, 0.40, z),
			Vector3(x - 0.02, 0.12, z), Vector3(x - 0.04, 0.005, z), Vector3(x - 0.12, 0.003, z),
			Vector3(x - 0.17, 0.003, z - 0.015)], 0.0022, Kit.HERE, rubber, true, 1, 5)
		k.box(Vector3(0.012, 0.007, 0.019), Vector3(x - 0.17, 0.004, z - 0.015), black, 0.001)
	k.place(root)
	return {"platter": platter, "arm": arm, "lid": lid}


static func _sleeves(k: Kit, paper: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 180054
	var palette: Array[Color] = [Color("29282c"), Color("444346"), Color("d4c7ab"), Color("67645b"),
		Color("343c40"), Color("8a3530"), Color("b79a49"), Color("356461"), Color("25272c"), Color("bdb39a")]
	for bay in 2:
		var count := 105 if bay == 0 else 70
		var colour := palette[0]
		for i in count:
			if i % 5 == 0: colour = palette[rng.randi_range(0, palette.size() - 1)]
			k.tint = colour * rng.randf_range(0.90, 1.04)
			var x := -0.4964 + i * 0.0032 if bay == 0 else 0.0166 + i * 0.0032
			var lean := 0.0
			if bay == 1 and i >= 63:
				lean = 2.0 + (i - 63) * 10.0 / 6.0
				x = 0.222 + (i - 63) * 0.014 + sin(deg_to_rad(lean)) * 0.1575
			var out := rng.randf_range(0.005, 0.015) if rng.randf() < 0.12 else 0.0
			var y := 0.193 + 0.1575 * cos(deg_to_rad(lean)) + absf(sin(deg_to_rad(lean))) * 0.0016
			k.box(Vector3(0.0032, 0.315, 0.315), Kit.put(x, y, -0.020 - out, 0, 0, -lean), paper, 0.0)
	k.tint = Color.WHITE


static func _amplifier(k: Kit, root: Node3D, at: Transform3D, black: Material, rubber: Material, metal: Material) -> void:
	k.box(Vector3(0.42, 0.115, 0.30), Vector3(-0.238, 0.6025, -0.020), black, 0.002)
	k.box(Vector3(0.420, 0.109, 0.004), Vector3(-0.238, 0.6025, -0.172), metal, 0.001)
	for i in 23:
		k.box(Vector3(0.004, 0.001, 0.070), Vector3(-0.41 + i * 0.015, 0.6608, 0.035), rubber, 0.0)
		k.box(Vector3(0.006, 0.034, 0.001), Vector3(-0.41 + i * 0.015, 0.625, 0.1308), rubber, 0.0)
	k.cylinder(0.024, 0.019, Kit.put(-0.085, 0.607, -0.1835, 0, -90), metal)
	k.box(Vector3(0.0015, 0.009, 0.001), Vector3(-0.085, 0.620, -0.194), rubber, 0.0)
	for i in 3:
		k.cylinder(0.008, 0.012, Kit.put(-0.41 + i * 0.037, 0.580, -0.180, 0, -90), metal)
	for i in 4:
		k.cylinder(0.004, 0.002, Kit.put(-0.272 + i * 0.026, 0.577, -0.175, 0, -90), rubber)
		k.rod(Vector3(-0.272 + i * 0.026, 0.577, -0.177), Vector3(-0.272 + i * 0.026, 0.580, -0.187), 0.0017, metal)
	k.box(Vector3(0.137, 0.039, 0.002), Vector3(-0.333, 0.623, -0.175), rubber, 0.001)
	_glow(root, at * Kit.put(-0.333, 0.623, -0.1765), Vector3(0.126, 0.029, 0.001),
		Color(1.0, 0.72, 0.38), 0.0, "AmplifierDial")      # dark until somebody plays a record (instance value `on`)
	for i in 11:
		k.box(Vector3(0.001, 0.004 + (i % 5) * 0.001, 0.001), Vector3(-0.385 + i * 0.010, 0.627, -0.1775), black, 0.0)
	k.rod(Vector3(-0.35, 0.611, -0.178), Vector3(-0.343, 0.629, -0.178), 0.0007, black)
	Kit.solid(root, Vector3(0.42, 0.115, 0.30), at * Kit.put(-0.238, 0.6025, -0.02), &"metal", Color(0.25, 0.25, 0.25))


static func _record_drawer(root: Node3D, at: Transform3D, wood: Material, brass: Material, gi: Color) -> void:
	var drawer := Leaf.slide(root, "RecordDrawer", at * Kit.put(0.272, 0.548, -0.006), Vector3.FORWARD, 0.26, 1.5)
	var k := Kit.new()
	var parts: Array = [[Vector3(0.459, 0.129, 0.018), Vector3(0, 0.0645, -0.187)],
		[Vector3(0.429, 0.008, 0.32), Vector3(0, 0.004, -0.013)],
		[Vector3(0.009, 0.092, 0.32), Vector3(-0.210, 0.054, -0.013)],
		[Vector3(0.009, 0.092, 0.32), Vector3(0.210, 0.054, -0.013)]]
	for part: Array in parts:
		k.box(part[0], part[1], wood, 0.001)
		drawer.solid(part[0], part[1], &"wood", gi)
	k.box(Vector3(0.411, 0.082, 0.009), Vector3(0, 0.049, 0.143), wood, 0.001)
	drawer.handle = Vector3(0, 0.069, -0.209)
	k.rod(Vector3(0, 0.069, -0.196), drawer.handle, 0.003, brass)
	k.sphere(0.007, drawer.handle, brass, 12)
	k.build(drawer, "Looks")


static func _platter(root: Node3D, player: Transform3D, metal: Material, rubber: Material, paper: Material) -> Node3D:
	var platter := Node3D.new()
	platter.name = "Platter"
	platter.transform = player * Kit.put(-0.042, 0.074, -0.003)
	root.add_child(platter)
	var k := LivingKit.start("Disc")
	k.lathe([[0, 0], [0.148, 0], [0.150, 0.002], [0.150, 0.014], [0.148, 0.016], [0, 0.016]], Kit.HERE, metal, 0.0, 64)
	# Individual dark dots catch the low view, without a texture or another material.
	for row in 2:
		for i in 96:
			var a := TAU * (i + row * 0.5) / 96.0
			k.box(Vector3(0.0018, 0.0018, 0.0006), Kit.put(0.150 * sin(a), 0.005 + row * 0.005,
				0.150 * cos(a), rad_to_deg(a)), rubber, 0.0)
	k.cylinder(0.149, 0.002, Vector3(0, 0.017, 0), rubber, 0.0003)
	var vinyl := Mats.plain(Color(0.016, 0.016, 0.018), 0.28)
	k.lathe([[0.003, 0.018], [0.1495, 0.018], [0.1495, 0.0195], [0.003, 0.0195]], Kit.HERE, vinyl, 0.0, 96)
	for r: float in [0.078, 0.106, 0.133]:
		k.lathe([[r, 0.0196], [r + 0.0008, 0.0196]], Kit.HERE, rubber, 0.0, 96)
	k.tint = Color(0.55, 0.22, 0.15)
	k.cylinder(0.05, 0.0004, Vector3(0, 0.0198, 0), paper, 0.0)
	k.tint = Color(0.85, 0.73, 0.51)
	k.lathe([[0.034, 0.0201], [0.037, 0.0201]], Kit.HERE, paper, 0.0, 48)
	k.tint = Color.WHITE
	k.cylinder(0.003, 0.013, Vector3(0, 0.0235, 0), metal, 0.0005)
	k.place(platter)
	return platter


static func _tonearm(k: Kit, root: Node3D, player: Transform3D, black: Material, metal: Material) -> Node3D:
	var arm := Node3D.new()
	arm.name = "Tonearm"
	arm.transform = player * Kit.put(0.155, 0.090, 0.111)
	root.add_child(arm)
	k.cylinder(0.020, 0.012, Vector3(0.155, 0.079, 0.111), metal)
	k.cylinder(0.009, 0.024, Vector3(0.155, 0.091, 0.111), black)
	var a := LivingKit.start("Arm")
	a.tube([Vector3(0, 0.018, 0.046), Vector3(0, 0.018, 0), Vector3(0.002, 0.018, -0.065),
		Vector3(0.016, 0.014, -0.115), Vector3(0.016, 0.010, -0.165), Vector3(0.003, 0.010, -0.209)],
		0.003, Kit.HERE, metal, true, 1, 10)
	a.cylinder(0.014, 0.024, Kit.put(0, 0.018, 0.037, 0, 90), metal)
	a.box(Vector3(0.014, 0.005, 0.028), Kit.put(0.001, 0.009, -0.218, -8), black, 0.001)
	a.box(Vector3(0.008, 0.008, 0.012), Vector3(0, 0.003, -0.224), black, 0.001)
	a.tube([Vector3(0.007, 0.011, -0.214), Vector3(0.024, 0.014, -0.220), Vector3(0.027, 0.020, -0.226)],
		0.0012, Kit.HERE, metal, true, 1, 6)
	a.place(arm)
	k.cylinder(0.006, 0.025, Vector3(0.17, 0.0855, -0.038), black)
	k.box(Vector3(0.014, 0.004, 0.009), Vector3(0.17, 0.099, -0.038), black, 0.001)
	k.rod(Vector3(0.18, 0.080, 0.09), Vector3(0.19, 0.102, 0.07), 0.0015, metal)
	return arm


static func _lid(k: Kit, root: Node3D, player: Transform3D, black: Material) -> Leaf:
	var lid := Leaf.hinge(root, "DustCover", player * Kit.put(0, 0.074, 0.175), Vector3.RIGHT, 62.0, 0.8)
	lid.sound = &"plastic_lid"
	lid.handle = Vector3(0, 0.05, -0.35)
	var glass := Mats.of("glass")
	var l := Kit.new()
	l.box(Vector3(0.44, 0.003, 0.35), Vector3(0, 0.0735, -0.175), glass, 0.0005)
	for x: float in [-0.2185, 0.2185]:
		l.box(Vector3(0.003, 0.072, 0.35), Vector3(x, 0.036, -0.175), glass, 0.0005)
	for z: float in [-0.3485, -0.0015]:
		l.box(Vector3(0.434, 0.072, 0.003), Vector3(0, 0.036, z), glass, 0.0005)
	for x: float in [-0.145, 0.145]:
		k.box(Vector3(0.029, 0.016, 0.010), Vector3(x, 0.070, 0.177), black, 0.001)
		l.box(Vector3(0.027, 0.012, 0.012), Vector3(x, 0.004, -0.002), black, 0.001)
	l.build(lid, "Looks")
	lid.solid(Vector3(0.44, 0.003, 0.35), Vector3(0, 0.0735, -0.175), &"glass")
	lid.place(1.0)
	return lid


static func _legs(k: Kit, xs: Array, z: float, wood: Material) -> void:
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(x + signf(x) * 0.018, 0.0015, s * (z + 0.018)), Vector3(x, 0.180, s * z)],
				[0.010, 0.016], Kit.HERE, wood, false, 1, 12)


static func _board(k: Kit, root: Node3D, size: Vector3, pose: Transform3D, mat: Material, gi: Color, radius := 0.0) -> void:
	if radius > 0.0: k.slab(size, radius, pose, mat, 0.001)
	else: k.box(size, pose, mat, 0.001)
	Kit.solid(root, size, k.frame * pose, &"wood", gi)


static func _glow(root: Node3D, pose: Transform3D, size: Vector3, color: Color, on: float, title: String) -> void:
	_glow_mat(root, pose, size, Fixtures.glow_mat(color), on, title)


static func _glow_mat(root: Node3D, pose: Transform3D, size: Vector3, mat: Material, on: float, title: String) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.transform = pose
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	node.set_instance_shader_parameter(&"on", on)

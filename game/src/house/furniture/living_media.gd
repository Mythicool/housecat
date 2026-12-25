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
	_legs(k, [-0.78, 0.0, 0.78], 0.16, wood, metal)
	_edging(k, 0.85, 0.21, 0.4905, 0.335, 0.019, wood)
	_nosing(k, 0.279, 0.185, 0.335, wood)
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
	# Parting lines, vents and the little plated rims of the console's USB ports.
	k.quiet = true
	_mark(k, Vector3(-0.065, 0.224, -0.1553), Vector2(0.263, 0.0014), rubber)
	_mark(k, Vector3(-0.110, 0.351, -0.0878), Vector2(0.150, 0.001), metal)
	for x: float in [-0.163, -0.141]:
		_mark(k, Vector3(x, 0.210, -0.1554), Vector2(0.016, 0.007), metal)
		_mark(k, Vector3(x, 0.210, -0.1558), Vector2(0.014, 0.005), rubber)
	for i in 12:
		k.box(Vector3(0.003, 0.0006, 0.032), Vector3(-0.170 + 0.011 * i, 0.3716, -0.026), metal, 0.0)
		_mark(k, Vector3(0.012 + i * 0.0036, 0.211, -0.1554), Vector2(0.0016, 0.012), rubber)
	k.quiet = false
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
	k.tint = Color(0.54, 0.47, 0.41)
	k.box(Vector3(0.526, 0.278, 0.006), Vector3(centre, 0.139, 0), wood, 0.001)
	k.tint = Color.WHITE
	for y: float in [0.009, 0.269]:
		k.extrude([[-0.263, -0.009], [0.263, -0.009], [0.263, 0.009], [-0.263, 0.009]],
			0.012, Vector3(centre, y, -0.009), wood, 0.001)
	for x: float in [0.009, 0.517]:
		k.extrude([[-0.009, -0.121], [0.009, -0.121], [0.009, 0.121], [-0.009, 0.121]],
			0.012, Vector3(sign_x * x, 0.139, -0.009), wood, 0.001, true)
	# Round reeds let a narrow highlight travel down each door. The latch stile
	# takes the pull's through-bolt instead of leaving it between two reeds.
	for i in 28:
		var x := sign_x * (0.031 + i * 0.016)
		k.tint = Color(1.07, 1.04, 1.02) * (0.97 + 0.055 * sin(i * 4.3))
		k.tint.a = 1.0
		k.trim([[0.006, 0.0028], [0.006, 0.009], [0.0048, 0.0128], [0.0024, 0.0146],
			[-0.0024, 0.0146], [-0.0048, 0.0128], [-0.006, 0.009], [-0.006, 0.0028]],
			[Vector3(x, 0.018, 0), Vector3(x, 0.260, 0)], Vector3.FORWARD, wood, false, 0.0)
	k.tint = Color.WHITE
	k.box(Vector3(0.033, 0.242, 0.012), Vector3(sign_x * 0.491, 0.139, -0.009), wood, 0.0016)
	for y: float in [0.041, 0.237]:
		k.lathe([[0, -0.018], [0.00185, -0.017], [0.00185, -0.006], [0.0016, -0.0055],
			[0.00185, -0.005], [0.00185, 0.005], [0.0016, 0.0055], [0.00185, 0.006],
			[0.00185, 0.017], [0, 0.018]], Vector3(0, y, 0), brass, 0, 8)
	door.handle = Vector3(sign_x * 0.491, 0.145, -0.026)
	_pull(k, door.handle, 0.011, brass)
	k.build(door, "Looks")
	door.solid(Vector3(0.526, 0.278, 0.018), Vector3(centre, 0.139, -0.006), &"wood", gi)


static func _speaker(k: LivingKit, wood: Material, black: Material, rubber: Material, metal: Material) -> void:
	for x: float in [-0.052, 0.052]:
		for z: float in [-0.063, 0.063]:
			k.cylinder(0.009, 0.008, Vector3(x, 0, z), rubber)
	k.box(Vector3(0.155, 0.265, 0.185), Vector3(0, 0.1405, 0), wood, 0.003)
	k.box(Vector3(0.141, 0.250, 0.005), Vector3(0, 0.1405, -0.094), black, 0.001)
	k.quiet = true
	var front := Kit.put(0, 0.102, -0.098, 0, -90)
	# A rolled suspension seats the paper cone inside the mounting flange.
	k.tint = Color(0.44, 0.41, 0.38)
	k.lathe([[0.063, -0.0016], [0.063, 0.001], [0.062, 0.002], [0.054, 0.002]], front, metal, 0, 36)
	k.tint = Color.WHITE
	k.lathe([[0.055, 0.001], [0.054, 0.005], [0.052, 0.007], [0.049, 0.007],
		[0.047, 0.005], [0.046, 0.003]], front, rubber, 0.0, 36)
	k.tint = Color(1.6, 1.55, 1.48)
	k.lathe([[0.047, 0.0035], [0.026, 0.0002], [0.017, 0.0]], front, black, 0.0, 36)
	k.tint = Color.WHITE
	k.lathe([[0.018, -0.001], [0.017, 0.002], [0.010, 0.008], [0, 0.010]], front, rubber, 0.0, 24)
	for i in 6:
		var a := i * TAU / 6.0
		_screw(k, Vector3(0.0584 * cos(a), 0.102 + 0.0584 * sin(a), -0.100), metal, rubber)
	var tweeter := Kit.put(0, 0.213, -0.098, 0, -90)
	k.lathe([[0.026, -0.0016], [0.026, 0.001], [0.024, 0.002], [0.017, 0.002],
		[0.014, 0.0005]], tweeter, metal, 0, 24)
	k.lathe([[0.0145, 0], [0.012, 0.006], [0.006, 0.011], [0, 0.012]], tweeter, black, 0.0, 24)
	k.quiet = false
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
	_legs(k, [-0.455, 0.455], 0.15, wood, metal)
	_edging(k, 0.525, 0.20, 0.691, 0.536, 0.018, wood)
	_nosing(k, 0.506, 0.191, 0.536, wood)
	_sleeves(k, paper)
	Kit.solid(root, Vector3(0.336, 0.315, 0.315), at * Kit.put(-0.330, 0.3505, -0.020), &"paper", Color(0.25, 0.23, 0.21))
	Kit.solid(root, Vector3(0.2016, 0.315, 0.315), at * Kit.put(0.1158, 0.3505, -0.020), &"paper", Color(0.30, 0.27, 0.23))
	for i in 7:
		var lean := 2.0 + i * 10.0 / 6.0
		var xf := Kit.put(0.222 + i * 0.014 + sin(deg_to_rad(lean)) * 0.1575,
			0.193 + cos(deg_to_rad(lean)) * 0.1575, -0.02, 0, 0, -lean)
		Kit.solid(root, Vector3(0.0032, 0.315, 0.315), at * xf, &"paper", Color(0.30, 0.27, 0.23))
	_amplifier(k, root, at, black, rubber, metal, paper)
	_record_drawer(root, at, wood, brass, gi)
	var player := at * Kit.put(-0.23, 0.70, 0)
	k.frame = player
	for x: float in [-0.177, 0.177]:
		for z: float in [-0.131, 0.131]:
			k.cylinder(0.016, 0.012, Vector3(x, 0, z), rubber)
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


static func _sleeves(k: LivingKit, paper: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 180054
	var print_rng := RandomNumberGenerator.new()
	print_rng.seed = 68317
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
			if not k.known: out += print_rng.randf_range(-0.0025, 0.0045)
			var y := 0.193 + 0.1575 * cos(deg_to_rad(lean)) + absf(sin(deg_to_rad(lean))) * 0.0016
			var pose := Kit.put(x, y, -0.020 - out, 0, 0, -lean)
			k.box(Vector3(0.0032, 0.315, 0.315), pose, paper, 0.0)
			if k.known: continue
			# Short groups of type break up the spines. Some jackets carry a
			# publisher's band at one end, even when the lettering has worn off.
			k.quiet = true
			if bay == 0 and i == count - 1: _jacket(k, pose, paper)
			var angle := deg_to_rad(lean)
			k.tint = Color(0.81, 0.71, 0.56) if colour.g < 0.56 else Color(0.22, 0.19, 0.17)
			if print_rng.randf() < 0.36:
				var cursor := print_rng.randf_range(-0.035, 0.114)
				var width := print_rng.randf_range(0.00075, 0.00145)
				for j in print_rng.randi_range(3, 6):
					var height := print_rng.randf_range(0.002, 0.009)
					var centre := pose * Vector3(0, cursor - height * 0.5, -0.1578)
					_mark(k, centre, Vector2(width, height), paper, angle)
					cursor -= height + print_rng.randf_range(0.0013, 0.0045)
			if print_rng.randf() < 0.16:
				var end := -1.0 if print_rng.randf() < 0.64 else 1.0
				var band := end * print_rng.randf_range(0.128, 0.147)
				if print_rng.randf() < 0.48: k.tint = Color(0.76, 0.36, 0.21)
				var size := print_rng.randf_range(0.004, 0.014)
				_mark(k, pose * Vector3(0, band, -0.1578), Vector2(0.003, size), paper, angle)
				if print_rng.randf() < 0.4:
					_mark(k, pose * Vector3(0, band - end * (size * 0.5 + 0.002), -0.1578), Vector2(0.003, 0.001), paper, angle)
			k.quiet = false
	k.tint = Color.WHITE


## Only the end jacket faces the empty space. Print a mountain sunset on
## that sheet using the same paper surface as the spines.
static func _jacket(k: LivingKit, pose: Transform3D, paper: Material) -> void:
	var cabinet := k.frame
	k.frame = cabinet * pose * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.RIGHT * 0.0016)
	k.tint = Color("f1bb62")
	k.lathe([[0.081, 0], [0, 0]], Kit.put(0.028, 0.040, -0.0002, 0, -90), paper, 0, 40)
	k.tint = Color("ad4838")
	for i in 4:
		_mark(k, Vector3(0.028, 0.046 - i * 0.016, -0.00035), Vector2(0.162, 0.002 + i * 0.002), paper)
	var ridges := [
		[0.029, 0.013, 0.036, 0.003, -0.005, -0.028, 0.004, 0.024, 0.008],
		[0.011, -0.010, -0.032, -0.044, -0.025, -0.038, -0.020, 0.003, -0.011],
		[-0.018, -0.039, -0.048, -0.066, -0.078, -0.062, -0.044, -0.032, -0.029],
	]
	for row in ridges.size():
		k.tint = [Color("c8734e"), Color("645466"), Color("253d43")][row]
		var z := -0.0005 - row * 0.00015
		for j in 8:
			var a := (j - 4) * 0.033
			var b := a + 0.033
			k.quad(Vector3(a, -0.12, z), Vector3(b, -0.12, z),
				Vector3(b, ridges[row][j + 1], z), Vector3(a, ridges[row][j], z), paper)
	k.tint = Color("f2d9a5")
	_mark(k, Vector3(0, -0.130, -0.0002), Vector2(0.264, 0.002), paper)
	for i in 4:
		_mark(k, Vector3(-0.127 + i * 0.015, 0.095 + i * 0.005, -0.0002), Vector2(0.008, 0.015 + 0.010 * i), paper)
	k.frame = cabinet


static func _amplifier(k: LivingKit, root: Node3D, at: Transform3D, black: Material, rubber: Material, metal: Material, paper: Material) -> void:
	k.box(Vector3(0.42, 0.115, 0.30), Vector3(-0.238, 0.6025, -0.020), black, 0.002)
	k.box(Vector3(0.420, 0.109, 0.004), Vector3(-0.238, 0.6025, -0.172), metal, 0.001)
	k.quiet = true
	for i in 23:
		k.box(Vector3(0.004, 0.001, 0.070), Vector3(-0.41 + i * 0.015, 0.6608, 0.035), rubber, 0.0)
		k.box(Vector3(0.006, 0.034, 0.001), Vector3(-0.41 + i * 0.015, 0.625, 0.1308), rubber, 0.0)
	# Turned volume control, seated against the faceplate on a black collar.
	var knob := Kit.put(-0.085, 0.607, -0.174, 0, -90)
	k.lathe([[0.025, -0.0005], [0.025, 0.002], [0.021, 0.0025], [0.021, 0.010]], knob, rubber, 0, 28)
	k.lathe([[0.020, 0.006], [0.024, 0.007], [0.024, 0.026], [0.022, 0.0285],
		[0.019, 0.0285], [0.018, 0.0275], [0, 0.0275]], knob, metal, 0, 32)
	_mark(k, Vector3(-0.085, 0.621, -0.202), Vector2(0.0015, 0.007), rubber)
	for i in 21:
		var a := deg_to_rad(-135.0 + 13.5 * i)
		var centre := Vector3(-0.085, 0.607, -0.17435) + Vector3(sin(a), cos(a), 0) * 0.031
		_mark(k, centre, Vector2(0.001, 0.005 if i % 5 == 0 else 0.0025), black, a)
	for x: float in [-0.439, -0.037]:
		for y: float in [0.557, 0.648]:
			_screw(k, Vector3(x, y, -0.174), metal, black)
	for i in 3:
		var x := -0.41 + i * 0.037
		var a := (i - 1) * 0.66
		k.cylinder(0.0088, 0.007, Kit.put(x, 0.580, -0.174, 0, -90), rubber, 0)
		k.cylinder(0.008, 0.012, Kit.put(x, 0.580, -0.180, 0, -90), metal, 0.0008)
		_mark(k, Vector3(x + sin(a) * 0.004, 0.580 + cos(a) * 0.004, -0.1923), Vector2(0.001, 0.005), black, a)
		_mark(k, Vector3(x, 0.593, -0.1743), Vector2(0.001, 0.003), black)
	for i in 4:
		k.cylinder(0.004, 0.003, Kit.put(-0.272 + i * 0.026, 0.577, -0.174, 0, -90), rubber, 0.0005)
		k.rod(Vector3(-0.272 + i * 0.026, 0.577, -0.177), Vector3(-0.272 + i * 0.026, 0.580, -0.187), 0.0017, metal)
	# The original switchable dial sits beside two ivory moving-coil meters.
	k.box(Vector3(0.137, 0.039, 0.002), Vector3(-0.333, 0.623, -0.175), rubber, 0.001)
	_glow(root, at * Kit.put(-0.333, 0.623, -0.1765), Vector3(0.126, 0.029, 0.001),
		Color(1.0, 0.72, 0.38), 0.0, "AmplifierDial")      # dark until somebody plays a record (instance value `on`)
	k.tint = Color(0.18, 0.14, 0.11)
	_mark(k, Vector3(-0.333, 0.622, -0.1774), Vector2(0.118, 0.0008), paper)
	for i in 31:
		_mark(k, Vector3(-0.390 + i * 0.0038, 0.627, -0.1774), Vector2(0.0008, 0.009 if i % 5 == 0 else 0.004), paper)
	k.tint = Color(0.95, 0.26, 0.09)
	_mark(k, Vector3(-0.348, 0.623, -0.178), Vector2(0.0016, 0.022), paper)
	k.tint = Color.WHITE
	for x: float in [-0.219, -0.156]:
		k.box(Vector3(0.058, 0.038, 0.003), Vector3(x, 0.623, -0.1755), black, 0.001)
		k.tint = Color(0.97, 0.84, 0.62)
		_mark(k, Vector3(x, 0.623, -0.1773), Vector2(0.051, 0.031), paper)
		for i in 15:
			var a := deg_to_rad(-49.0 + i * 7.0)
			var centre := Vector3(x, 0.607, -0.1777) + Vector3(sin(a), cos(a), 0) * 0.026
			k.tint = Color(0.74, 0.16, 0.12) if i < 3 else Color(0.15, 0.12, 0.10)
			_mark(k, centre, Vector2(0.0008, 0.004 if i % 2 == 0 else 0.002), paper, a)
		k.tint = Color.WHITE
		_mark(k, Vector3(x + 0.0095, 0.616, -0.1781), Vector2(0.0008, 0.026), black, 0.83)
		_mark(k, Vector3(x, 0.610, -0.1783), Vector2(0.011, 0.005), black)
	k.quiet = false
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
	# Back the drawer front against the ends of both runners. The mitred bead
	# follows the face when the cat pulls the drawer clear of the cabinet.
	k.box(Vector3(0.429, 0.100, 0.005), Vector3(0, 0.050, -0.1755), wood, 0.0006)
	var rim := [Vector3(-0.212, 0.111, -0.196), Vector3(0.212, 0.111, -0.196),
		Vector3(0.212, 0.018, -0.196), Vector3(-0.212, 0.018, -0.196)]
	k.tint = Color(0.80, 0.72, 0.65)
	k.trim([[0.005, -0.0005], [0.003, 0.001], [0, 0.0025], [-0.002, 0.0025],
		[-0.005, 0.0003], [-0.005, -0.0005]], rim, Vector3.FORWARD, wood, true, 0.0004)
	k.tint = Color.WHITE
	drawer.handle = Vector3(0, 0.069, -0.209)
	_pull(k, drawer.handle, 0.013, brass)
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


## Shared details of the two cabinets. A turned pull on a shallow brass rosette.
static func _pull(k: Kit, handle: Vector3, neck: float, brass: Material) -> void:
	var face := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), handle)
	k.lathe([[0.0095, -neck - 0.0004], [0.0095, -neck + 0.001], [0.0085, -neck + 0.002],
		[0.005, -neck + 0.002], [0.0035, -neck + 0.0035], [0.0035, -0.004],
		[0.0088, -0.0015], [0.0095, 0.0], [0.0095, 0.004], [0.0085, 0.0055],
		[0.0055, 0.0065], [0, 0.0065]], face, brass, 0.0, 16)


## Lipping let into the exposed ends of the boards. The darker root of the bead
## catches a short shadow even in the open bay between the doors.
static func _nosing(k: Kit, half_width: float, depth: float, y: float, wood: Material) -> void:
	var path := [Vector3(half_width, y, -depth), Vector3(-half_width, y, -depth)]
	k.tint = Color(1.10, 1.05, 0.99)
	k.trim([[-0.001, -0.008], [0.001, -0.006], [0.001, -0.003], [0.0003, -0.002],
		[0.0003, -0.0006], [0.0018, 0.0005], [0.0018, 0.005], [-0.001, 0.008]],
		path, Vector3.UP, wood, false, 0.0003)
	k.tint = Color(0.49, 0.42, 0.38)
	k.box(Vector3(half_width * 2.0, 0.0014, 0.0005), Vector3(0, y - 0.0013, -depth - 0.0003), wood, 0.0)
	k.tint = Color.WHITE


static func _edging(k: Kit, half_width: float, depth: float, top: float, shelf: float, thickness: float, wood: Material) -> void:
	_nosing(k, half_width - 0.008, depth, top, wood)
	_nosing(k, half_width - thickness, depth, 0.175 + thickness * 0.5, wood)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(thickness, thickness, depth * 2.0),
			Vector3(s * (half_width - thickness * 0.5), 0.175 + thickness * 0.5, 0), wood, 0.001)
		k.tint = Color(0.66, 0.57, 0.49)
		for z: float in [-0.137, 0.137]:
			k.lathe([[0.0046, 0], [0.0041, 0.0005], [0, 0.0005]],
				Kit.put(s * half_width, shelf, z, 0, 0, -s * 90.0), wood, 0, 10)
		k.tint = Color.WHITE


static func _legs(k: Kit, xs: Array, z: float, wood: Material, metal: Material) -> void:
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			var foot := Vector3(x + signf(x) * 0.018, 0, s * (z + 0.018))
			var head := Vector3(x, 0.175, s * z)
			# Each leg shoulders into its own mounting block. Keep the crawlspace open.
			k.extrude([[-0.025, -0.009], [0.025, -0.009], [0.025, 0.0], [-0.025, 0.0]], 0.050, head, wood, 0.0015)
			k.tube([foot.lerp(head, 0.06), foot.lerp(head, 0.82), foot.lerp(head, 0.89),
				foot.lerp(head, 0.91), head], [0.010, 0.016, 0.017, 0.015, 0.015], Kit.HERE, wood, false, 0, 10)
			k.tint = Color(0.84, 0.62, 0.38)
			k.lathe([[0, 0], [0.0105, 0], [0.0115, 0.002], [0.012, 0.015], [0.0115, 0.016],
				[0, 0.016]], foot.lerp(head, 0.044) * Vector3(1, 0, 1), metal, 0, 10)
			k.tint = Color.WHITE


## Flat printed scales share their material's existing mesh and need no shadow.
static func _mark(k: LivingKit, p: Vector3, size: Vector2, mat: Material, angle := 0.0) -> void:
	if k.known: return k.only(mat)
	var h := Vector3(cos(angle), -sin(angle), 0) * size.x * 0.5
	var v := Vector3(sin(angle), cos(angle), 0) * size.y * 0.5
	k.quad(p - h - v, p + h - v, p + h + v, p - h + v, mat)


static func _screw(k: LivingKit, p: Vector3, metal: Material, dark: Material) -> void:
	k.lathe([[0.0026, -0.0002], [0.0021, 0.0008], [0, 0.0008]],
		Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), p), metal, 0, 8)
	_mark(k, p + Vector3.FORWARD * 0.001, Vector2(0.0034, 0.0006), dark, 12.0 * p.x + 6.0 * p.y)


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

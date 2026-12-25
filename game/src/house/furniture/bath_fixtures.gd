class_name BathFixtures
extends RefCounted
## Hollow sanitary ware: the cat can get into the tub and see beneath its belly.

const P := preload("res://src/house/furniture/bath_parts.gd")


static func tub(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.TUB)
	_bath_shell(k)
	P.solid(root, Vector3(0.40, 0.065, 1.20), k.frame * Kit.put(0, 0.1775, 0), &"porcelain")
	# Split the sloping walls into bands so the open bowl does not become a solid box.
	for band in 4:
		var y := 0.25 + band * 0.10
		var x := 0.24 + band * 0.019
		var z := 0.67 + band * 0.029
		for s: float in [-1.0, 1.0]:
			P.solid(root, Vector3(0.045, 0.10, 1.14), k.frame * Kit.put(s * x, y, 0), &"porcelain")
			P.solid(root, Vector3(0.40, 0.10, 0.055), k.frame * Kit.put(0, y, s * z), &"porcelain")
	for s: float in [-1.0, 1.0]:
		P.solid(root, Vector3(0.044, 0.025, 1.12), k.frame * Kit.put(s * 0.303, 0.6275, 0), &"porcelain")
		P.solid(root, Vector3(0.38, 0.025, 0.05), k.frame * Kit.put(0, 0.6275, s * 0.767), &"porcelain")
		for z: float in [-0.54, 0.54]:
			var foot := Vector3(s * 0.22, 0, z)
			_claw(k, foot, s)
			P.solid(root, Vector3(0.065, 0.17, 0.09), k.frame * Kit.put(foot.x, 0.085, z), &"brass")
	# Drain, overflow and a tether chain are permanent fittings, not loose props.
	k.lathe([[0, 0.136], [0.021, 0.136], [0.021, 0.207], [0.030, 0.209], [0.029, 0.211], [0, 0.211]], Vector3(0, 0, -0.48), P.m(k, &"chrome"), 0.0006, 20)
	for i in 7:
		var a := TAU * i / 7.0
		k.cylinder(0.002, 0.0008, Vector3(cos(a) * 0.016, 0.211, -0.48 + sin(a) * 0.016), P.m(k, &"black_metal"), 0)
	k.lathe([[0.031, -0.008], [0.032, 0.004], [0.026, 0.010], [0.014, 0.012], [0.0, 0.012]], Kit.put(0, 0.53, -0.732, 0, 80), P.m(k, &"chrome"), 0.001, 20)
	k.tube([Vector3(0, 0.53, -0.721), Vector3(0.018, 0.34, -0.652), Vector3(0.035, 0.217, -0.573), Vector3(0.025, 0.213, -0.494), Vector3(0, 0.213, -0.48)], 0.0018, Kit.HERE, P.m(k, &"brass"), true, 1, 6)
	_taps(k)
	_shower(k, root)
	k.build(root, "ClawfootBath")


## Each ring has its own width, height, length and lengthwise offset. The
## walls bow out towards the rim and both skins close around the drain.
static func _bath_shell(k: Kit) -> void:
	var shoulder := Vector4(0.309, 0.597, 0.773, 0)
	var outside: Array[Vector4] = [
		Vector4(0.003, 0.140, 0.014, -0.48), Vector4(0.115, 0.140, 0.530, 0),
		Vector4(0.167, 0.141, 0.588, 0), Vector4(0.202, 0.147, 0.625, 0),
		Vector4(0.226, 0.159, 0.650, 0), Vector4(0.248, 0.182, 0.673, 0),
		Vector4(0.261, 0.214, 0.692, 0), Vector4(0.271, 0.257, 0.710, 0),
		Vector4(0.282, 0.328, 0.730, 0), Vector4(0.294, 0.433, 0.750, 0),
		Vector4(0.303, 0.536, 0.766, 0), shoulder
	]
	var enamel: Array[Vector4] = [
		shoulder, Vector4(0.312, 0.600, 0.776, 0), Vector4(0.323, 0.600, 0.787, 0),
		Vector4(0.331, 0.604, 0.796, 0), Vector4(0.336, 0.611, 0.802, 0),
		Vector4(0.337, 0.620, 0.803, 0), Vector4(0.335, 0.628, 0.801, 0),
		Vector4(0.330, 0.635, 0.795, 0), Vector4(0.322, 0.639, 0.788, 0),
		Vector4(0.314, 0.640, 0.780, 0), Vector4(0.301, 0.640, 0.763, 0),
		Vector4(0.293, 0.638, 0.755, 0), Vector4(0.286, 0.632, 0.749, 0),
		Vector4(0.282, 0.621, 0.745, 0), Vector4(0.278, 0.593, 0.741, 0),
		Vector4(0.273, 0.530, 0.732, 0), Vector4(0.261, 0.420, 0.710, 0),
		Vector4(0.246, 0.325, 0.683, 0), Vector4(0.232, 0.271, 0.660, 0),
		Vector4(0.216, 0.239, 0.639, 0), Vector4(0.195, 0.221, 0.620, 0),
		Vector4(0.165, 0.212, 0.590, 0), Vector4(0.125, 0.210, 0.552, 0),
		# Keep the shrinking rings in proportion so the floor does not fold
		# back on itself as it converges on the off-centre waste.
		Vector4(0.012, 0.210, 0.054, -0.444), Vector4(0.003, 0.208, 0.014, -0.48)
	]
	_bath_skin(k, outside, Color("687e72"))
	_bath_skin(k, enamel, Color.WHITE)


static func _bath_skin(k: Kit, rings: Array[Vector4], color: Color) -> void:
	var shape := func(u: float, v: float) -> Vector3:
		var r := rings[roundi(v * (rings.size() - 1))]
		var a := Vector2.from_angle(TAU * u)
		# Broader sides than an ellipse, with continuous tangents at the ends.
		return Vector3(r.x * a.x * (1.0 + 0.47 * a.y * a.y), r.y, r.w + r.z * a.y * (1.0 + 0.23 * a.x * a.x))
	k.sheet(72, rings.size() - 1, shape, Kit.HERE, P.m(k, &"porcelain", color), Vector2(3.8, 0.9))


## A brass ball in the grip of three toes, with a fluted knee casting
## following the curve of the enamel. Local +z points out and slightly aft.
static func _claw(k: Kit, foot: Vector3, side: float) -> void:
	var out := Vector3(side, 0, signf(foot.z) * 0.40).normalized()
	var f := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), foot)
	# A flattened contact patch below the turned bronze ball. Two narrow
	# rebates break its reflection just above the floor and around its belly.
	k.lathe([[0.020, 0.0], [0.024, 0.001], [0.027, 0.004], [0.027, 0.006],
			[0.025, 0.007], [0.030, 0.010], [0.034, 0.015], [0.036, 0.020],
			[0.036, 0.022], [0.034, 0.023], [0.034, 0.025], [0.037, 0.026],
			[0.037, 0.029], [0.035, 0.037], [0.031, 0.044], [0.025, 0.050],
			[0.016, 0.054], [0, 0.056]], f, P.m(k, &"brass", Color("c8b398")), 0.0005, 24)
	var metal := P.m(k, &"brass")
	for i in range(-1, 2):
		var toe := f * Kit.put(0, 0, 0, i * 57.0)
		k.tube([Vector3(0, 0.059, 0.004), Vector3(0, 0.053, 0.021), Vector3(0, 0.040, 0.033),
				Vector3(0, 0.025, 0.038), Vector3(0, 0.014, 0.034)],
				[0.011, 0.010, 0.007, 0.005, 0.002], toe, metal, true, 1, 8)
	# One continuous casting from the ankle to the tub. The grooves are
	# shallow relief in the metal, tapering away at the top of the shell.
	var rings: Array[Vector4] = [
		Vector4(0.014, 0.046, 0.014, 0), Vector4(0.022, 0.052, 0.021, 0),
		Vector4(0.022, 0.060, 0.019, -0.003), Vector4(0.017, 0.067, 0.017, -0.007),
		Vector4(0.017, 0.070, 0.017, -0.008), Vector4(0.019, 0.072, 0.019, -0.009),
		Vector4(0.019, 0.076, 0.019, -0.010), Vector4(0.015, 0.080, 0.015, -0.011),
		Vector4(0.014, 0.092, 0.014, -0.012), Vector4(0.016, 0.106, 0.016, -0.009),
		Vector4(0.022, 0.123, 0.020, -0.006), Vector4(0.032, 0.144, 0.023, -0.003),
		Vector4(0.040, 0.163, 0.026, -0.003), Vector4(0.043, 0.181, 0.026, -0.005),
		Vector4(0.042, 0.192, 0.024, -0.007), Vector4(0.037, 0.201, 0.022, -0.008),
		Vector4(0.031, 0.206, 0.019, -0.011), Vector4(0.025, 0.208, 0.016, -0.021),
		Vector4(0.021, 0.208, 0.012, -0.035)
	]
	var relief := func(u: float, v: float) -> Vector3:
		var r := rings[roundi(v * (rings.size() - 1))]
		var a := Vector2.from_angle(TAU * u)
		var fan := smoothstep(0.100, 0.161, r.y) * (1.0 - smoothstep(0.190, 0.208, r.y))
		var flute := 0.5 + 0.5 * cos(5.0 * PI * a.x)
		return Vector3(r.x * a.x, r.y - 0.017 * a.x * a.x * smoothstep(0.14, 0.2, r.y),
				r.w + a.y * r.z + maxf(a.y, 0.0) * fan * flute * 0.006)
	k.sheet(48, rings.size() - 1, relief, f, metal, Vector2(0.21, 0.18))


static func _taps(k: Kit) -> void:
	# Stand on the rolled rim, then sweep the bridge forward so there is
	# still room for the shampoo bottle centred on the back ledge.
	for x: float in [-0.097, 0.097]:
		var brass := P.m(k, &"brass")
		k.lathe([[0.024, 0.633], [0.025, 0.645], [0.023, 0.648], [0.014, 0.651],
				[0.011, 0.665], [0.011, 0.684], [0.016, 0.690], [0.016, 0.713],
				[0.011, 0.718], [0.011, 0.724], [0.008, 0.726], [0.008, 0.738],
				[0.013, 0.742], [0.013, 0.749], [0, 0.750]], Vector3(x, 0, -0.750), brass, 0.001, 16)
		k.rod(Vector3(x, 0.702, -0.750), Vector3(x, 0.702, -0.673), 0.0105, brass, 2)
		for d: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var hub := Vector3(x, 0.743, -0.750)
			k.tube([hub - d * 0.034, hub - d * 0.021, hub + d * 0.021, hub + d * 0.034],
					[0.006, 0.004, 0.004, 0.006], Kit.HERE, brass, false, 2, 8)
		k.sphere(Vector3(0.010, 0.004, 0.010), Vector3(x, 0.750, -0.750), P.m(k, &"porcelain"), 12)
	var metal := P.m(k, &"brass")
	k.rod(Vector3(-0.097, 0.702, -0.673), Vector3(0.097, 0.702, -0.673), 0.012, metal, 2)
	k.tube([Vector3(0, 0.702, -0.673), Vector3(0, 0.775, -0.650), Vector3(0, 0.800, -0.595),
			Vector3(0, 0.790, -0.535), Vector3(0, 0.751, -0.510)], 0.012, Kit.HERE, metal, true, 0, 14)
	k.lathe([[0.012, 0.735], [0.017, 0.735], [0.017, 0.741], [0.014, 0.744],
			[0.014, 0.757], [0.010, 0.761]], Vector3(0, 0, -0.510), metal, 0.001, 16)
	k.cylinder(0.013, 0.003, Vector3(0, 0.736, -0.510), P.m(k, &"black_metal"), 0)


static func _shower(k: Kit, root: Node3D) -> void:
	k.tube([Vector3(-0.097, 0.702, -0.673), Vector3(-0.213, 0.702, -0.655),
			Vector3(-0.265, 0.702, -0.600), Vector3(-0.265, 0.712, -0.57)], 0.010, Kit.HERE, P.m(k, &"brass"), true, 2, 10)
	k.tube([Vector3(-0.265, 0.70, -0.57), Vector3(-0.265, 1.96, -0.57), Vector3(-0.24, 2.09, -0.57), Vector3(-0.12, 2.13, -0.57), Vector3(0.02, 2.08, -0.57)], 0.011, Kit.HERE, P.m(k, &"brass"))
	for y: float in [1.05, 1.83]:
		k.lathe([[0.029, 0.0], [0.029, 0.014], [0.023, 0.018], [0.011, 0.024],
				[0.008, 0.030], [0.008, 0.135]], Kit.put(-0.40, y, -0.57, 0, 0, -90), P.m(k, &"brass"), 0.001, 14)
	k.lathe([[0, -0.055], [0.088, -0.055], [0.089, -0.058], [0.096, -0.058], [0.099, -0.054],
			[0.099, -0.047], [0.093, -0.043], [0.086, -0.043], [0.068, -0.028],
			[0.037, -0.015], [0.020, -0.012], [0.016, 0.005], [0, 0.006]], Vector3(0.02, 2.08, -0.57), P.m(k, &"brass"), 0.001, 32)
	for i in 24:
		var a := i * 2.39996
		var r := 0.082 * sqrt((i + 0.5) / 24.0)
		k.cylinder(0.002, 0.002, Vector3(0.02 + cos(a) * r, 2.024, -0.57 + sin(a) * r), P.m(k, &"black_metal"), 0)
	P.ring(k, 0.65, 1.58, 0.27, 1.98, Vector3.ZERO, P.m(k, &"brass"), 0.008)
	for z: float in [-0.52, 0.52]:
		k.rod(Vector3(0, 1.98, z), Vector3(0, 2.59, z), 0.005, P.m(k, &"brass"))
	# The curtain itself is src/goat/roll/shower.gd: it moves.
	for i in 9:
		k.lathe([[0.014, 0], [0.017, 0], [0.017, 0.003], [0.014, 0.003], [0.014, 0]], Kit.put(-0.317, 1.98, -0.32 + i * 0.07, 0, 0, 90), P.m(k, &"brass"), 0.0005, 16)
	P.solid(root, Vector3(0.022, 1.25, 0.022), k.frame * Kit.put(-0.265, 1.325, -0.57), &"brass")


static func toilet(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.TOILET
	k.lathe([[0.138, 0], [0.144, 0.005], [0.145, 0.017], [0.142, 0.023], [0.130, 0.028],
			[0.128, 0.035], [0.125, 0.040], [0.114, 0.049], [0.105, 0.067], [0.096, 0.107],
			[0.091, 0.156], [0.093, 0.193], [0.099, 0.219], [0.113, 0.242], [0.126, 0.265]],
			Vector3(0, 0, 0.34), P.m(k, &"porcelain"), 0.002, 40)
	P.loft(k, Vector2(0.36, 0.43), 0.175, [[-0.144, 0.215], [-0.112, 0.219], [-0.086, 0.228],
			[-0.068, 0.248], [-0.041, 0.270],
			[-0.024, 0.292], [-0.012, 0.318], [-0.006, 0.346], [-0.005, 0.380], [0, 0.388],
			[0, 0.401], [-0.006, 0.408], [-0.025, 0.408], [-0.045, 0.39], [-0.065, 0.31],
			[-0.11, 0.25]], Vector3(0, 0, 0.36), P.m(k, &"porcelain"), true)
	P.loft(k, Vector2(0.37, 0.44), 0.18, [[-0.004, 0.411], [0, 0.415], [0, 0.427],
			[-0.004, 0.433], [-0.012, 0.435], [-0.033, 0.435], [-0.040, 0.431], [-0.043, 0.418],
			[-0.041, 0.412], [-0.004, 0.411]], Vector3(0, 0, 0.36), P.m(k, &"gloss"))
	P.board(k, root, Vector3(0.37, 0.36, 0.15), Vector3(0, 0.62, 0.085), &"porcelain", Color.WHITE, 0.022)
	P.board(k, root, Vector3(0.39, 0.025, 0.17), Vector3(0, 0.8125, 0.085), &"porcelain", Color.WHITE, 0.009)
	k.cylinder(0.013, 0.006, Kit.put(-0.150, 0.72, 0.159, 0, 90), P.m(k, &"brass"))
	P.solid(root, Vector3(0.23, 0.28, 0.27), P.TOILET * Kit.put(0, 0.14, 0.34), &"porcelain")
	P.solid(root, Vector3(0.27, 0.025, 0.30), P.TOILET * Kit.put(0, 0.2475, 0.36), &"porcelain")
	for x: float in [-0.158, 0.158]:
		P.solid(root, Vector3(0.035, 0.15, 0.27), P.TOILET * Kit.put(x, 0.35, 0.36), &"porcelain")
	for z: float in [0.163, 0.56]:
		P.solid(root, Vector3(0.24, 0.025, 0.04), P.TOILET * Kit.put(0, 0.4225, z), &"porcelain")
	k.build(root, "Toilet")
	_works(root)
	var lid := Leaf.hinge(root, "ToiletLid", P.TOILET * Kit.put(0, 0.442, 0.18), Vector3.RIGHT, -86, 0.8)
	k = Kit.new()
	k.slab(Vector3(0.365, 0.022, 0.44), 0.17, Vector3(0, 0.011, 0.205), P.m(k, &"gloss"), 0.004)
	for x: float in [-0.10, 0.10]:
		k.box(Vector3(0.022, 0.010, 0.045), Vector3(x, -0.005, 0.29), P.m(k, &"rubber"))
	k.build(lid, "Lid")
	lid.solid(Vector3(0.34, 0.022, 0.40), Vector3(0, 0.011, 0.205), &"plastic", Mats.color("gloss"))
	lid.handle = Vector3(0, 0.015, 0.415)
	lid.falls = 1.6
	lid.place(1.0)
	_paper_holder(root)


## What moves: the lever and the water. Whoever wants to play with them finds the node in the group "toilet_works" (src/goat/roll/toilet.gd).
const LEVER := Vector3(-0.150, 0.72, 0.166)
const WATER := Vector3(0, 0.276, 0.36)

static func _works(root: Node3D) -> void:
	var works := Node3D.new()
	works.name = "ToiletWorks"
	works.transform = P.TOILET
	root.add_child(works)
	works.add_to_group(&"toilet_works")
	var lever := Node3D.new()
	lever.name = "Lever"
	lever.position = LEVER
	works.add_child(lever)
	var k := Kit.new()
	k.rod(Vector3(0, 0, -0.006), Vector3(0, 0, 0.010), 0.007, P.m(k, &"brass"), 2)
	k.tube([Vector3(0.004, 0, 0.010), Vector3(-0.030, 0.001, 0.013), Vector3(-0.078, -0.006, 0.016)], [0.0065, 0.0055, 0.0075], Kit.HERE, P.m(k, &"brass"), true, 2, 12)
	k.build(lever, "Arm")
	var water := MeshInstance3D.new()
	water.name = "Water"
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.20, 0.26)
	sheet.subdivide_width = 30
	sheet.subdivide_depth = 38
	water.mesh = sheet
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/flush_water.gdshader")
	water.material_override = m
	water.position = WATER
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.visibility_range_end = 7.0
	works.add_child(water)


static func _paper_holder(root: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "PaperHolder"
	holder.transform = Kit.put(2.82, 0.66, -3.16, -90)
	root.add_child(holder)
	holder.add_to_group("paper_holder")
	var k := Kit.new()
	for x: float in [-0.085, 0.085]:
		k.sphere(Vector3(0.026, 0.026, 0.006), Vector3(x, 0, 0), P.m(k, &"brass"))
		k.rod(Vector3(x, 0, 0), Vector3(x, 0, 0.075), 0.008, P.m(k, &"brass"))
	k.rod(Vector3(-0.085, 0, 0.075), Vector3(0.085, 0, 0.075), 0.006, P.m(k, &"brass"))
	k.build(holder, "EmptySpindle")

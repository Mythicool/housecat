class_name KitchenSmall
extends RefCounted
## Close-view kitchen objects, in metres; underside centred, front towards -z.

const P := preload("res://src/house/furniture/kitchen_parts.gd")


static func coffee_machine(k: Kit, tint := Color(0.94, 0.94, 0.92)) -> void:
	for x: float in [-0.104, 0.104]:
		for z: float in [-0.114, 0.114]:
			k.cylinder(0.014, 0.012, Vector3(x, 0, z), P.m(k, &"rubber", Color(0.025, 0.025, 0.025)))
	k.slab(Vector3(0.27, 0.018, 0.28), 0.018, Vector3(0, 0.021, 0.02), P.m(k, &"brushed_metal", tint))
	# The upright terminates at the underside of the control housing.
	k.slab(Vector3(0.264, 0.226, 0.104), 0.022, Vector3(0, 0.143, 0.098), P.m(k, &"brushed_metal", tint))
	k.slab(Vector3(0.27, 0.052, 0.25), 0.023, Vector3(0, 0.282, 0.025), P.m(k, &"brushed_metal", tint))
	for side: float in [-1.0, 1.0]:
		for j in 7:
			var a := Vector3(side * 0.13225, 0.2325, 0.074 + j * 0.008)
			var b := a + Vector3.FORWARD * side * 0.003
			k.quad(a, b, b + Vector3.DOWN * 0.039, a + Vector3.DOWN * 0.039, P.m(k, &"black_metal"))
	_coffee_trays(k, tint)
	_coffee_group(k)
	_coffee_wand(k)
	# Face the instrument panel towards the viewer for the printing.
	var machine := k.frame
	k.frame = machine * Kit.put(0, 0.282, -0.100, 180)
	_coffee_gauge(k)
	_coffee_switches(k)
	k.frame = machine


static func _coffee_trays(k: Kit, tint: Color) -> void:
	# The grate rests on a pair of rails above a recessed sump.
	k.slab(Vector3(0.232, 0.016, 0.16), 0.012, Vector3(0, 0.036, -0.052), P.m(k, &"plastic", Color("242422")))
	P.loft(k, Vector2(0.232, 0.16), 0.012, [[-0.0008, 0], [0, 0.001], [0, 0.0075], [-0.0015, 0.009], [-0.005, 0.009], [-0.006, 0]],
		Vector3(0, 0.041, -0.052), P.m(k, &"brushed_metal", tint), 0.0, 4)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.006, 0.0045, 0.144), Vector3(side * 0.100, 0.046, -0.052), P.m(k, &"black_metal"), 0.0)
	for i in 9:
		k.box(Vector3(0.216, 0.0015, 0.009), Vector3(0, 0.049, -0.118 + i * 0.016), P.m(k, &"brushed_metal", tint), 0.0005)
	# Cup warmer and bent guard rail.
	k.slab(Vector3(0.206, 0.002, 0.167), 0.010, Vector3(0, 0.309, 0.03), P.m(k, &"brushed_metal", tint), 0.0006)
	for j in 11:
		for side: float in [-1.0, 1.0]:
			var a := Vector3(side * 0.049 - 0.039, 0.31025, -0.033 + j * 0.0125)
			var b := a + Vector3.RIGHT * 0.078
			k.quad(a, b, b + Vector3.BACK * 0.003, a + Vector3.BACK * 0.003, P.m(k, &"black_metal"))
	for x: float in [-0.112, 0.112]:
		for z: float in [-0.065, 0.124]:
			k.lathe([[0.006, 0], [0.006, 0.002], [0.003, 0.004], [0.003, 0.019]], Vector3(x, 0.308, z), P.m(k, &"chrome"), 0.0, 10)
	k.tube([Vector3(-0.112, 0.327, -0.065), Vector3(-0.112, 0.327, 0.119), Vector3(-0.110, 0.327, 0.122),
		Vector3(-0.107, 0.327, 0.124), Vector3(0.107, 0.327, 0.124), Vector3(0.110, 0.327, 0.122),
		Vector3(0.112, 0.327, 0.119), Vector3(0.112, 0.327, -0.065)], 0.003, Kit.HERE, P.m(k, &"chrome"), false, 1, 8)


static func _coffee_group(k: Kit) -> void:
	# Measure down from the underside of the head casting.
	var group := Kit.put(-0.025, 0.256, -0.058, 0, 180)
	k.lathe([[0.036, -0.001], [0.040, 0.003], [0.040, 0.010], [0.038, 0.012], [0.036, 0.026], [0.032, 0.028]],
		group, P.m(k, &"chrome"), 0.0, 28)
	k.lathe([[0.034, 0.026], [0.034, 0.031]], group, P.m(k, &"rubber", Color("222320")), 0.0, 24)
	k.lathe([[0.033, 0.030], [0.037, 0.031], [0.037, 0.038], [0.035, 0.041], [0.029, 0.045], [0.018, 0.048], [0, 0.048]],
		group, P.m(k, &"chrome"), 0.0, 28)
	k.tube([Vector3(-0.013, 0.060, 0), Vector3(-0.013, 0.054, 0), Vector3(-0.008, 0.051, 0), Vector3(0, 0.050, 0),
		Vector3(0.008, 0.051, 0), Vector3(0.013, 0.054, 0), Vector3(0.013, 0.060, 0)], 0.0035, group, P.m(k, &"chrome"), false, 0, 8)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.008, 0.006, 0.018), group * Kit.put(side * 0.036, 0.033, 0), P.m(k, &"brushed_metal"), 0.001)
		var outlet := group * Kit.put(side * 0.013, 0.058, 0)
		k.lathe([[0.0032, 0], [0.0045, 0.0008], [0.0045, 0.006], [0.0036, 0.008], [0.0026, 0.008], [0.0026, 0.005]], outlet, P.m(k, &"chrome"), 0.0, 12)
		k.lathe([[0.0027, 0.005], [0, 0.005]], outlet, P.m(k, &"black_metal"), 0.0, 12)
	# The ferrule and tapered grip share a single axis through the portafilter.
	var grip := Kit.put(-0.025, 0.221, -0.086, 0, -101)
	k.lathe([[0.007, 0], [0.007, 0.014], [0.0105, 0.016], [0.011, 0.019], [0.011, 0.023], [0.009, 0.024]], grip, P.m(k, &"chrome"), 0.0, 16)
	k.lathe([[0.009, 0.021], [0.0105, 0.024], [0.010, 0.033], [0.0115, 0.052], [0.013, 0.063], [0.012, 0.068],
		[0.009, 0.070], [0, 0.071]], grip, P.m(k, &"plastic", Color("28231f")), 0.0, 18)
	k.lathe([[0.005, 0.070], [0.005, 0.071], [0.004, 0.0717], [0, 0.0717]], grip, P.m(k, &"brushed_metal"), 0.0, 12)


static func _coffee_wand(k: Kit) -> void:
	var pivot := Kit.put(0.093, 0.256, -0.051, 0, 180)
	k.lathe([[0.013, -0.001], [0.013, 0.002], [0.010, 0.007], [0.008, 0.008]], pivot, P.m(k, &"chrome"), 0.0, 16)
	k.sphere(0.009, Vector3(0.093, 0.246, -0.051), P.m(k, &"brushed_metal"), 12)
	# Swing forward of the milk carton, then down over the edge of the grate.
	var elbow := Vector3(0.106, 0.115, -0.120)
	var tip := Vector3(0.098, 0.100, -0.122)
	k.tube([Vector3(0.093, 0.246, -0.051), Vector3(0.105, 0.230, -0.080), Vector3(0.108, 0.217, -0.106),
		Vector3(0.108, 0.206, -0.116), Vector3(0.108, 0.194, -0.119), Vector3(0.108, 0.134, -0.119), elbow, tip],
		0.003, Kit.HERE, P.m(k, &"chrome"), false, 0, 10)
	k.lathe([[0.003, 0], [0.006, 0.002], [0.006, 0.005], [0.005, 0.007], [0.005, 0.033], [0.006, 0.035],
		[0.006, 0.038], [0.003, 0.040]], Vector3(0.108, 0.148, -0.119), P.m(k, &"rubber", Color("292625")), 0.0, 12)
	var axis := (tip - elbow).normalized()
	var right := axis.cross(Vector3.BACK).normalized()
	var nozzle := Transform3D(Basis(right, axis, right.cross(axis)), tip)
	k.lathe([[0.0028, -0.003], [0.0055, -0.002], [0.0055, 0.003], [0.004, 0.009], [0.0015, 0.009], [0.0015, 0.006]],
		nozzle, P.m(k, &"chrome"), 0.0, 12)
	k.lathe([[0.0016, 0.006], [0, 0.006]], nozzle, P.m(k, &"black_metal"), 0.0, 10)


## Printed strokes on the control face. The outline coordinates are in millimetres.
static func _coffee_ink(k: Kit, c: Vector3, path: Array, ink: Material, width := 0.00075) -> void:
	var a := c + Vector3(path[0], path[1], 0) * 0.001
	for i in range(2, path.size(), 2):
		var b := c + Vector3(path[i], path[i + 1], 0) * 0.001
		var cap := (b - a).normalized() * width * 0.5
		var edge := Vector3(-cap.y, cap.x, 0)
		k.quad(a - cap + edge, b + cap + edge, b + cap - edge, a - cap - edge, ink)
		a = b


static func _coffee_gauge(k: Kit) -> void:
	var mount := Kit.put(0.064, 0.001, 0) * P.OUT
	k.lathe([[0.022, -0.0004], [0.022, 0.001], [0.020, 0.001]], mount, P.m(k, &"rubber", Color("30322f")), 0.0, 36)
	k.lathe([[0.021, 0], [0.021, 0.004], [0.020, 0.006], [0.019, 0.0065], [0.018, 0.006], [0.0175, 0.0037]],
		mount, P.m(k, &"chrome"), 0.0, 36)
	k.lathe([[0.018, 0.004], [0, 0.004]], mount, P.m(k, &"porcelain", Color("fff3de")), 0.0, 36)
	var face := Vector3(0.064, 0.001, 0.0042)
	# Thirty half-bar intervals. A short sage sector marks the brew range.
	for j in 31:
		var angle := deg_to_rad(-126.0 + j * 8.4)
		var ray := Vector3(sin(angle), cos(angle), 0)
		var edge := Vector3(ray.y, -ray.x, 0) * (0.00041 if j % 10 == 0 else 0.00024)
		var start := face + ray * (0.0125 if j % 2 == 0 else 0.0136)
		var end := face + ray * 0.0149
		k.quad(end - edge, end + edge, start + edge, start - edge, P.m(k, &"black_metal"))
		if j >= 16 and j < 20:
			var next := ray.rotated(Vector3.FORWARD, deg_to_rad(8.4))
			k.quad(face + ray * 0.0168, face + next * 0.0168, face + next * 0.0153, face + ray * 0.0153, P.m(k, &"plastic", Color("63846e")))
	var ink := P.m(k, &"black_metal")
	for j in 4:
		var a := deg_to_rad(-111.0 if j == 0 else -126.0 + j * 84.0)
		var c := face + Vector3(sin(a), cos(a), 0) * 0.0095
		if j >= 2:
			_coffee_ink(k, c, [-1.9, 0.7, -1.2, 1.3, -1.2, -1.3], ink, 0.00045)
			c.x += 0.0013
		if j % 2 == 0:
			_coffee_ink(k, c, [-0.8, 1.3, 0.8, 1.3, 0.8, -1.3, -0.8, -1.3, -0.8, 1.3], ink, 0.00045)
		else:
			_coffee_ink(k, c, [0.8, 1.3, -0.8, 1.3, -0.8, 0, 0.8, 0, 0.8, -1.3, -0.8, -1.3], ink, 0.00045)
	# Rest the pointer at zero, held above the printing by the centre spindle.
	_coffee_ink(k, face + Vector3.BACK * 0.0005, [2.4, 1.75, -10.1, -7.34], P.m(k, &"plastic", Color("aa4133")), 0.0011)
	k.lathe([[0.0019, 0.004], [0.0019, 0.0053], [0.0014, 0.0057], [0, 0.0057]], mount, P.m(k, &"black_metal"), 0.0, 12)


static func _coffee_switches(k: Kit) -> void:
	for x: float in [-0.006, -0.040]:
		var button := Kit.put(x, 0, 0) * P.OUT
		k.lathe([[0.0105, -0.0004], [0.0105, 0.001], [0.0095, 0.0024], [0.0075, 0.0024], [0.007, 0.0015]],
			button, P.m(k, &"chrome"), 0.0, 20)
		k.lathe([[0.0073, 0.001], [0.0073, 0.003], [0.006, 0.0043], [0, 0.0045]], button, P.m(k, &"plastic", Color("303431")), 0.0, 20)
	var toggle := Kit.put(-0.087, -0.004, 0) * P.OUT
	k.lathe([[0.009, -0.0005], [0.009, 0.0018], [0.007, 0.003], [0, 0.003]], toggle, P.m(k, &"brushed_metal"), 0.0, 6)
	k.tube([Vector3(-0.087, -0.004, 0.001), Vector3(-0.087, 0.005, 0.015)], 0.0025, Kit.HERE, P.m(k, &"chrome"), false, 1, 8)
	k.tube([Vector3(-0.087, 0.002, 0.0103), Vector3(-0.087, 0.005, 0.015)], [0.0038, 0.0033], Kit.HERE, P.m(k, &"plastic", Color("342f2b")), false, 1, 10)
	var ink := P.m(k, &"black_metal")
	var cup := Vector3(-0.006, 0.017, 0.00025)
	_coffee_ink(k, cup, [-4, 2.6, 3, 2.6, 2.2, -1.1, 1, -2, -2, -2, -3.2, -1.1, -4, 2.6], ink)
	_coffee_ink(k, cup, [3, 1.8, 5, 1.8, 5, 0, 2.5, -0.6], ink)
	_coffee_ink(k, cup, [-5, -3.5, 4.5, -3.5], ink)
	for j in 3:
		_coffee_ink(k, Vector3(-0.043 + j * 0.003, 0.017, 0.00025), [0.4, 3, -0.6, 1, 0.6, -1, -0.4, -3], ink)
	_coffee_ink(k, Vector3(-0.087, 0.017, 0.00025), [0, -2.3, 0, 2.3], ink)
	k.lathe([[0.0025, 0], [0.0016, 0]], Kit.put(-0.087, -0.018, 0.00025) * P.OUT, ink, 0.0, 12)


static func kettle(k: Kit, tint := Color(0.68, 0.16, 0.1)) -> void:
	var centre := Kit.put(0.020, 0, 0)
	# A flat steel sole sits directly on the grate. The rolled rim captures
	# the lower edge of the enamel just above the contact surface.
	k.lathe([[0, 0], [0.065, 0], [0.070, 0.0007], [0.076, 0.003], [0.0795, 0.006], [0.080, 0.010]],
		centre, P.m(k, &"brushed_metal"), 0.0, 40)
	k.lathe([[0.0798, 0.0085], [0.081, 0.009], [0.0815, 0.010], [0.0815, 0.011], [0.0806, 0.012], [0.078, 0.012]],
		centre, P.m(k, &"chrome"), 0.0, 40)
	var shell := [[0.079, 0.011], [0.080, 0.016], [0.0818, 0.021], [0.0828, 0.0225],
		[0.083, 0.0235], [0.0826, 0.025], [0.084, 0.033], [0.0848, 0.043]]
	for j in 7:
		var y := 0.050 + j * 0.008
		shell.append([_kettle_radius(y), y])
	shell.append_array([[0.071, 0.108], [0.065, 0.117], [0.057, 0.125], [0.049, 0.131],
		[0.043, 0.134], [0.040, 0.136], [0.039, 0.139]])
	k.lathe(shell, centre, P.m(k, &"gloss", tint), 0.0, 40)
	# Neck, shadow line and folded lid edge.
	k.lathe([[0.040, 0.1358], [0.041, 0.137], [0.041, 0.139], [0.039, 0.1398]], centre, P.m(k, &"chrome"), 0.0, 36)
	k.lathe([[0.0395, 0.139], [0.0395, 0.142]], centre, P.m(k, &"black_metal"), 0.0, 36)
	k.lathe([[0.039, 0.141], [0.0416, 0.141], [0.042, 0.1424], [0.041, 0.1435], [0.039, 0.1435]], centre, P.m(k, &"chrome"), 0.0, 36)
	k.lathe([[0.040, 0.143], [0.038, 0.146], [0.034, 0.149], [0.028, 0.1513], [0.018, 0.153], [0, 0.1535]],
		centre, P.m(k, &"gloss", tint), 0.0, 36)
	k.lathe([[0.011, 0.153], [0.011, 0.1545], [0.007, 0.1555], [0.0055, 0.157], [0.0055, 0.160]], centre, P.m(k, &"chrome"), 0.0, 20)
	k.lathe([[0.005, 0.158], [0.009, 0.159], [0.0135, 0.162], [0.0145, 0.165], [0.014, 0.168],
		[0.011, 0.171], [0.006, 0.172], [0, 0.172]], centre, P.m(k, &"plastic", Color("27211d")), 0.0, 24)
	_kettle_whistle(k, tint)
	_kettle_handle(k)


## Shared meridian through the belly, where the spout is swaged into the shell.
static func _kettle_radius(y: float) -> float:
	return 0.085 - 4.0 * (y - 0.050) * (y - 0.050)


static func _kettle_whistle(k: Kit, tint: Color) -> void:
	# The first four rings follow the body around the entire oval opening.
	# Each later ring gives the centre, radius and angle of the rising neck.
	var flange := [Vector2(0.026, -0.001), Vector2(0.025, 0.0006), Vector2(0.023, 0.0018), Vector2(0.021, 0.0012)]
	var neck := [Vector4(-0.071, 0.077, 0.0175, 62), Vector4(-0.079, 0.084, 0.0145, 47),
		Vector4(-0.0845, 0.0915, 0.012, 37), Vector4(-0.088, 0.097, 0.0117, 35)]
	var spout := func(u: float, v: float) -> Vector3:
		var ring := roundi(v * 7)
		var d := Vector2.from_angle(TAU * u)
		if ring < 4:
			var edge: Vector2 = flange[ring]
			var y := 0.073 + d.x * edge.x
			var z := d.y * edge.x
			var r := _kettle_radius(y)
			return Vector3(0.020 - sqrt(r * r - z * z) - edge.y, y, z)
		var row: Vector4 = neck[ring - 4]
		var arc := Vector2.from_angle(deg_to_rad(row.w)) * row.z * d.x
		return Vector3(row.x + arc.x, row.y + arc.y, row.z * d.y)
	k.sheet(24, 7, spout, Kit.HERE, P.m(k, &"gloss", tint), Vector2(0.115, 0.043))
	var mouth := Kit.put(-0.088, 0.097, 0, 0, 0, 35)
	k.lathe([[0.0112, -0.001], [0.0126, -0.0005], [0.013, 0.002], [0.011, 0.003]], mouth, P.m(k, &"chrome"), 0.0, 24)
	k.lathe([[0.0118, 0.0024], [0.0118, 0.0042]], mouth, P.m(k, &"black_metal"), 0.0, 24)
	k.lathe([[0.0115, 0.0038], [0.0135, 0.0046], [0.0135, 0.0067], [0.0125, 0.008], [0.0075, 0.0084],
		[0.0065, 0.0098], [0.0027, 0.0098], [0.0022, 0.0081]], mouth, P.m(k, &"brushed_metal"), 0.0, 24)
	k.lathe([[0.0025, 0.0081], [0, 0.0081]], mouth, P.m(k, &"black_metal"), 0.0, 12)
	# A thumb lever attached to the whistle cap by a transverse hinge.
	k.cylinder(0.003, 0.015, mouth * Kit.put(0.013, 0.002, -0.0075, 0, 90), P.m(k, &"chrome"), 0.0004)
	k.box(Vector3(0.015, 0.003, 0.008), mouth * Kit.put(0.017, 0.0055, 0), P.m(k, &"brushed_metal"), 0.0005)
	k.box(Vector3(0.010, 0.005, 0.012), mouth * Kit.put(0.025, 0.006, 0), P.m(k, &"plastic", Color("27211d")), 0.001)


static func _kettle_handle(k: Kit) -> void:
	# A crowned steel band runs between the two shoulder rivets.
	var strap := func(u: float, v: float) -> Vector3:
		var crown := 0.003 * u * (1.0 - u)
		return Vector3(0.020 + (u - 0.5) * 0.014, 0.116 + (0.102 + crown) * sin(PI * v), (0.0725 + crown) * cos(PI * v))
	k.sheet(3, 28, strap, Kit.HERE, P.m(k, &"brushed_metal"), Vector2(0.014, 0.28), 0.002)
	var grip := []
	var radius := []
	for i in 13:
		var a := 0.58 * (i - 6) / 6.0
		grip.append(Vector3(0.020, 0.116 + 0.103 * cos(a), 0.074 * sin(a)))
		radius.append(0.009 + 0.002 * cos(PI * a / 1.16))
	k.tube(grip, radius, Kit.HERE, P.m(k, &"plastic", Color("27211d")), false, 0, 12)
	for side: float in [-1.0, 1.0]:
		var seat := Kit.put(0.020, 0.1015, side * 0.072, 0, side * 60)
		k.lathe([[0.013, 0], [0.013, 0.004], [0.012, 0.0055], [0.009, 0.0065], [0.008, 0.009], [0, 0.009]],
			seat, P.m(k, &"chrome"), 0.0, 16)
		k.extrude([[-0.010, -0.011], [0.010, -0.011], [0.008, 0.004], [0.005, 0.008], [-0.005, 0.008], [-0.008, 0.004]],
			0.0035, Kit.put(0.020, 0.116, side * 0.0765), P.m(k, &"brushed_metal"), 0.0006)
		var pivot := Kit.put(0.020, 0.116, side * 0.071, 0, side * 90)
		k.lathe([[0, 0], [0.004, 0], [0.004, 0.007], [0.006, 0.0075], [0.006, 0.0085], [0.004, 0.0096], [0, 0.0096]],
			pivot, P.m(k, &"chrome"), 0.0, 14)
		k.box(Vector3(0.006, 0.0012, 0.0004), Kit.put(0.020, 0.116, side * 0.0806, 0, 0, side * 24), P.m(k, &"black_metal"), 0.0)
		# Seat each ferrule perpendicular to the arch where the moulded grip ends.
		var axis := Vector3(0, -0.103 * sin(0.58), side * 0.074 * cos(0.58)).normalized()
		var cuff := Transform3D(Basis(Vector3.RIGHT, axis, Vector3.RIGHT.cross(axis)), grip[0 if side < 0 else -1])
		k.lathe([[0.0088, -0.001], [0.010, -0.0005], [0.010, 0.003], [0.009, 0.0038], [0, 0.0038]],
			cuff, P.m(k, &"chrome"), 0.0, 16)


static func toaster(k: Kit, tint := Color(0.83, 0.79, 0.65)) -> void:
	# Bend the enamel shell around a real cavity rather than capping the slots.
	# The bottom of the well is below the depressed slices even at their low corner.
	var section := []
	var cut := false
	for q: Vector2 in Kit.round_rect(0.158, 0.144, 0.045, 8):
		if q.y > 0.048 and absf(q.x) < 0.050:
			if not cut:
				section.append(Vector2(0.0512, -0.036))
				section.append(Vector2(-0.0512, -0.036))
				cut = true
		else: section.append(q)
	k.extrude(section, 0.274, Kit.put(0, 0.093, 0, 90), P.m(k, &"gloss", tint), 0.0015)
	for x: float in [-0.141, 0.141]:
		k.extrude(Kit.round_rect(0.16, 0.146, 0.044, 7), 0.008, Kit.put(x, 0.093, 0, 90), P.m(k, &"brushed_metal"), 0.002)
	_toaster_base(k)
	_toaster_deck(k)
	_toaster_gate(k)
	_toaster_dial(k)
	_toaster_badge(k)


static func _toaster_base(k: Kit) -> void:
	var shell := P.m(k, &"plastic", Color(0.060, 0.055, 0.050))
	k.extrude(Kit.round_rect(0.294, 0.167, 0.018, 4), 0.019, Kit.put(0, 0.0195, 0) * P.FLAT, shell, 0.0017)
	for x: float in [-0.119, 0.119]:
		for z: float in [-0.057, 0.057]:
			k.lathe([[0.010,0], [0.011,0.0014], [0.011,0.005], [0.009,0.006],
				[0.009,0.008], [0.012,0.009], [0.012,0.0103]], Vector3(x, 0, z),
				P.m(k, &"rubber", Color(0.11, 0.10, 0.09)), 0.0, 10)
	# A shallow recess, the folded lip of the crumb tray and two end stops.
	k.box(Vector3(0.230, 0.012, 0.001), Vector3(0, 0.0195, -0.08325), P.m(k, &"black_metal"), 0.0)
	k.box(Vector3(0.226, 0.0098, 0.001), Vector3(0, 0.0195, -0.0835),
		P.m(k, &"plastic", Color(0.16, 0.15, 0.135)), 0.0)
	k.extrude(Kit.round_rect(0.079, 0.004, 0.0015, 2), 0.0014, Vector3(0, 0.023, -0.0843), P.m(k, &"brushed_metal"), 0.0005)
	for s: float in [-1, 1]:
		k.lathe([[0.002,-0.0002], [0.0018,0.0003], [0,0.0003]],
			Kit.put(s * 0.105, 0.0195, -0.084) * P.FLAT, P.m(k, &"brushed_metal"), 0.0, 8)
		for i in 4:
			var x := s * (0.052 + i * 0.011)
			k.quad(Vector3(x + 0.004, 0.0196, -0.08414), Vector3(x - 0.004, 0.0196, -0.08414),
				Vector3(x - 0.004, 0.0184, -0.08414), Vector3(x + 0.004, 0.0184, -0.08414), P.dark(k))
	# The fixed cord gland enters here at x = -2.31 in the north run.
	k.lathe([[0.0091,-0.001], [0.0091,0.0001], [0.0085,0.0008], [0.0076,0.0008], [0.0076,-0.0006]],
		Kit.put(-0.020, 0.0195, 0.0835) * P.OUT, P.m(k, &"plastic", Color(0.18, 0.16, 0.14)), 0.0, 12)


## A stamped bridge, folded outer edges and a real throat for each slice.
static func _toaster_deck(k: Kit) -> void:
	var metal := P.m(k, &"brushed_metal", Color(0.89, 0.90, 0.90))
	k.box(Vector3(0.228, 0.004, 0.041), Vector3(0, 0.162, 0), metal, 0.0)
	for s: float in [-1, 1]:
		k.box(Vector3(0.023, 0.004, 0.091), Vector3(s * 0.1255, 0.162, 0), metal, 0.0)
		k.extrude([[0.0455,0.160], [0.052,0.159], [0.053,0.1612], [0.052,0.1626], [0.047,0.164], [0.0455,0.164]],
			0.274, Kit.put(0, 0, 0, 90 * s), metal, 0.00035)
	for z: float in [-0.033, 0.033]:
		var at := Vector3(0, 0, z)
		var rim := [[-0.0006,0.162], [0,0.1645], [-0.001,0.166], [-0.0035,0.166], [-0.005,0.1638], [-0.005,0.160]]
		P.loft(k, Vector2(0.235, 0.032), 0.007, rim, at, P.m(k, &"brushed_metal"), 0.0, 3)
		P.loft(k, Vector2(0.235, 0.032), 0.007, [[-0.005,0.160], [-0.005,0.060]],
			at, P.m(k, &"black_metal"), 0.0, 3, true)
		# The inner edge of each guide sits 9.05 mm from the bread centre.
		# Leave the strip beneath it clear for the moving toaster's hot elements.
		for side: float in [-1, 1]:
			var guide := Kit.put(0, 0, z + side * 0.0096)
			var wire := P.m(k, &"brushed_metal", Color(0.76, 0.72, 0.68))
			k.tube([Vector3(-0.107,0.060,0), Vector3(-0.107,0.155,0), Vector3(-0.105,0.159,0),
				Vector3(0.105,0.159,0), Vector3(0.107,0.155,0), Vector3(0.107,0.060,0)],
				0.00055, guide, wire, false, 0, 6)
			k.tube([Vector3(-0.107,0.131,0), Vector3(0.107,0.131,0)], 0.00055, guide, wire, false, 0, 5)
			k.box(Vector3(0.008, 0.0025, 0.022), Vector3(0.047 * side, 0.061, z), wire, 0.0)


## The moving tab belongs to Toaster. This rolled surround and the dark gate
## stay on the housing, outside the grip's full 52 mm travel.
static func _toaster_gate(k: Kit) -> void:
	k.extrude(Kit.round_rect(0.014, 0.095, 0.005, 4), 0.0012, Kit.put(-0.14547, 0.092, 0.032, -90),
		P.m(k, &"brushed_metal", Color(0.71, 0.68, 0.64)), 0.0004)
	k.extrude(Kit.round_rect(0.0086, 0.071, 0.003, 2), 0.00055, Kit.put(-0.14615, 0.092, 0.032, -90),
		P.m(k, &"black_metal"), 0.0002)
	for sign_y: float in [-1, 1]:
		var y := 0.092 + sign_y * 0.044
		var at := Kit.put(-0.14607, y, 0.032, 0, 0, 90)
		k.lathe([[0.0021,-0.0001], [0.0019,0.0005], [0,0.0005]], at, P.m(k, &"brushed_metal"), 0.0, 8)
		k.box(Vector3(0.00022, 0.0029, 0.00052), Kit.put(-0.14657, y, 0.032, 0, 25 * sign_y), P.dark(k), 0.0)


## Seven little loaves from pale to dark on the fixed dial. The pointer belongs
## to the raised black selector and retains its twenty-degree setting.
static func _toaster_dial(k: Kit) -> void:
	var at := Kit.put(-0.145, 0.061, -0.022, 0, 0, 90)
	k.lathe([[0.028,-0.0003], [0.0275,0.0007], [0.017,0.0007]],
		at, P.m(k, &"plastic", Color(0.90, 0.86, 0.76)), 0.0, 36)
	k.lathe([[0.018,0.0005], [0.018,0.0038], [0.017,0.005], [0.015,0.0053], [0,0.0053]],
		at, P.m(k, &"plastic", Color(0.085, 0.078, 0.068)), 0.0, 36)
	var mark := Kit.put(-0.1503, 0.061, -0.022, 0, -20)
	k.box(Vector3(0.0004, 0.011, 0.0018), mark * Kit.put(0, 0.0095, 0), P.m(k, &"plastic", P.CREAM), 0.0)
	for i in 13:
		var p := Kit.put(-0.1458, 0.061, -0.022, 0, i * 20.0 - 120.0)
		var ink := P.m(k, &"plastic", Color(0.19, 0.16, 0.14))
		k.quad(p * Vector3(0,0.021,-0.00045), p * Vector3(0,0.021,0.00045),
			p * Vector3(0,0.0189,0.00045), p * Vector3(0,0.0189,-0.00045), ink)
		if i % 2 == 1: continue
		var hue := Color(0.83, 0.59, 0.30).lerp(Color(0.25, 0.095, 0.04), float(i) / 12.0)
		var toast := P.m(k, &"plastic", hue)
		k.quad(p * Vector3(0,0.0244,-0.0021), p * Vector3(0,0.0244,0.0021),
			p * Vector3(0,0.022,0.0019), p * Vector3(0,0.022,-0.0019), toast)
		k.quad(p * Vector3(0,0.02525,-0.00256), p * Vector3(0,0.02525,0.00256),
			p * Vector3(0,0.0244,0.00242), p * Vector3(0,0.0244,-0.00242), toast)
		k.quad(p * Vector3(0,0.02595,-0.00172), p * Vector3(0,0.02595,0.00172),
			p * Vector3(0,0.02525,0.00256), p * Vector3(0,0.02525,-0.00256), toast)
		k.quad(p * Vector3(0,0.02615,-0.0007), p * Vector3(0,0.02615,0.0007),
			p * Vector3(0,0.02595,0.00172), p * Vector3(0,0.02595,-0.00172), toast)


## A small fired-enamel sunrise badge with two pressed wings.
static func _toaster_badge(k: Kit) -> void:
	var face := Kit.put(0, 0.094, -0.079, 180)
	var oval := face * P.OUT * Transform3D(Basis.from_scale(Vector3(1.60, 1, 1)), Vector3.ZERO)
	k.lathe([[0.017,-0.0002], [0.017,0.0009], [0.016,0.0017], [0.0147,0.0017], [0.0147,0.001]],
		oval, P.m(k, &"brushed_metal"), 0.0, 32)
	k.lathe([[0.015,0.00125], [0,0.00125]], oval, P.m(k, &"plastic", Color(0.13, 0.27, 0.23)), 0.0, 32)
	var cream := P.m(k, &"gloss", P.CREAM)
	var sun := [Vector2(0.007,0), Vector2(0.0065,0.0027), Vector2(0.005,0.005),
		Vector2(0.0027,0.0065), Vector2(0.001,0.007)]
	for i in 4:
		var a: Vector2 = sun[i]
		var b: Vector2 = sun[i + 1]
		k.quad(face * Vector3(-b.x,b.y - 0.002,0.0014), face * Vector3(b.x,b.y - 0.002,0.0014),
			face * Vector3(a.x,a.y - 0.002,0.0014), face * Vector3(-a.x,a.y - 0.002,0.0014), cream)
	for i in range(-3, 4):
		var ray := face * Kit.put(0, -0.002, 0.0014, 0, 0, 24 * i)
		k.quad(ray * Vector3(-0.0007,0.012,0), ray * Vector3(0.0007,0.012,0),
			ray * Vector3(0.00045,0.0087,0), ray * Vector3(-0.00045,0.0087,0), cream)
	for i in 2:
		var y := -0.0048 - i * 0.0027
		var w := 0.015 - i * 0.005
		k.quad(face * Vector3(-w,y,0.0014), face * Vector3(w,y,0.0014),
			face * Vector3(w,y - 0.0011,0.0014), face * Vector3(-w,y - 0.0011,0.0014), cream)
	for s: float in [-1, 1]:
		for i in range(-1, 2):
			var len := 0.068 if i == 0 else 0.048
			k.box(Vector3(len, 0.0014, 0.0009), face * Kit.put(s * (0.026 + len * 0.5), i * 0.0045, 0.0003),
				P.m(k, &"brushed_metal"), 0.0)


static func knife_block(k: Kit, tint := Color.WHITE) -> void:
	var lean := Kit.put(0, 0.014, -0.037, 0, 20)
	k.slab(Vector3(0.11, 0.014, 0.17), 0.009, Vector3(0, 0.007, 0), P.m(k, &"walnut", tint))
	# The bottom of the sloping stock is sawn level against the plinth.
	var side := [[-0.0525, 0.0186], [-0.0525, 0.127], [-0.051, 0.13], [-0.048, 0.131],
			[0.048, 0.131], [0.051, 0.13], [0.0525, 0.127], [0.0525, 0.014], [0.051, 0.005], [0.041, -0.0155]]
	k.extrude(side, 0.106, lean * Kit.put(0, 0, 0, 90), P.m(k, &"walnut", tint), 0.0036)
	_knife_stamp(k, lean * Kit.put(0, 0.046, -0.0525))
	for i in 5:
		var slot := lean * Kit.put((i - 2) * 0.019, 0.131, float(i % 2) * 0.02 - 0.012)
		var width := 0.032 - absf(i - 2) * 0.007
		k.box(Vector3(width + 0.004, 0.0008, 0.0045), slot, P.m(k, &"black_metal"), 0.0003)
		var pose := slot * Kit.put(0, 0, 0, 0, 0, float(i - 2) * 0.8)
		var edge := width * 0.5
		var blade := [[-edge, -0.001], [edge, -0.001], [edge, 0.0035], [0.007, 0.0045], [0.005, 0.008], [-0.005, 0.008], [-edge, 0.006]]
		k.extrude(blade, 0.002, pose, P.m(k, &"brushed_metal"), 0.00045)
		_knife_grip(k, pose, 0.068 + float(i % 3) * 0.01)


static func _knife_grip(k: Kit, pose: Transform3D, h: float) -> void:
	# A forged bolster, then two pinned scales around the exposed steel tang.
	P.loft(k, Vector2(0.016, 0.013), 0.0035, [[-0.0056, 0.0053], [-0.004, 0.0048], [-0.001, 0.007], [0, 0.009], [0, 0.0127], [-0.0007, 0.0134]], pose, P.m(k, &"chrome"), 0.0, 3, true)
	var grip := pose * Kit.put(0, 0.013, 0)
	var profile := [[-0.0076, 0], [0.0076, 0], [0.0078, 0.003], [0.006, 0.01], [0.006, 0.017],
			[0.0073, h * 0.5], [0.0069, h - 0.013], [0.0084, h - 0.005], [0.0082, h - 0.002],
			[0.006, h], [-0.0035, h - 0.001], [-0.0063, h - 0.003], [-0.0075, h - 0.007], [-0.008, h * 0.5]]
	k.extrude(profile, 0.0023, grip, P.m(k, &"brushed_metal"), 0.0003)
	for s: float in [-1, 1]:
		k.extrude(profile, 0.0058, grip * Kit.put(0, 0, s * 0.0039), P.m(k, &"plastic", Color(0.032, 0.027, 0.024)), 0.00165)
	for y: float in [0.012, h - 0.011]:
		k.lathe([[0, -0.0071], [0.0018, -0.0071], [0.0022, -0.0067], [0.0022, 0.0067], [0.0018, 0.0071], [0, 0.0071]], grip * Kit.put(0, y, 0, 0, 90), P.m(k, &"brushed_metal", Color(1, 0.84, 0.59)), 0.0, 12)


static func _knife_stamp(k: Kit, at: Transform3D) -> void:
	# A small ear of wheat burned into the walnut.
	var mark := P.m(k, &"walnut", Color(0.23, 0.16, 0.1))
	k.lathe([[0.0145, 0], [0.0142, 0.00025], [0.0134, 0.00025], [0.0132, 0]], at * Kit.put(0, 0, 0, 0, -90), mark, 0.0, 32)
	k.quad(at * Vector3(-0.0005, -0.01, -0.0002), at * Vector3(0.0005, -0.01, -0.0002), at * Vector3(0.0003, 0.007, -0.0002), at * Vector3(-0.0003, 0.007, -0.0002), mark)
	for i in 7:
		var base := Vector3(0, floorf(i * 0.5) * 0.004 - 0.006, -0.00026)
		var tip := Vector3(0.0057 if i % 2 == 0 else -0.0057, 0.0045, 0)
		if i == 6: tip = Vector3(0, 0.005, 0)
		var across := Vector3(-tip.y, tip.x, 0).normalized() * 0.0016
		var mid := base + tip * 0.52
		k.quad(at * base, at * (mid - across), at * (base + tip), at * (mid + across), mark)


static func crock(k: Kit, tint := Color(0.72, 0.77, 0.66)) -> void:
	k.lathe([[0, 0], [0.048, 0], [0.048, 0.004], [0.061, 0.008], [0.065, 0.135], [0.064, 0.148], [0.061, 0.15], [0.058, 0.146], [0.062, 0.135], [0.058, 0.012], [0, 0.01]], Kit.HERE, P.m(k, &"glazed_ceramic", tint), 0.001)
	k.lathe([[0.061, 0.14], [0.065, 0.144], [0.064, 0.15], [0.06, 0.15]], Kit.HERE, P.m(k, &"glazed_ceramic", tint), 0.0007)
	for i in 2:
		var pose := Kit.put(-0.018 + i * 0.028, 0.065, 0, -18 + i * 51, -5 + i * 12, 5 - i * 12)
		k.tube([Vector3(0, 0, 0), Vector3(0, 0.202 - i * 0.02, 0)], [0.005, 0.004], pose, P.m(k, &"birch"), false, 1, 8)
		k.sphere(Vector3(0.017, 0.031, 0.004), pose * Kit.put(0, 0.229 - i * 0.02, 0), P.m(k, &"birch"))
		k.sphere(Vector3(0.012, 0.024, 0.0008), pose * Kit.put(0, 0.23 - i * 0.02, -0.0038), P.m(k, &"birch", Color(0.76, 0.68, 0.53)))
	var spatula := Kit.put(-0.017, 0.062, 0.012, 24, 7, 6)
	k.tube([Vector3.ZERO, Vector3(0, 0.205, 0)], 0.0045, spatula, P.m(k, &"oak"), false, 1, 8)
	k.extrude([[-0.008, 0.196], [-0.019, 0.24], [-0.018, 0.281], [0.018, 0.281], [0.019, 0.24], [0.008, 0.196]], 0.004, spatula, P.m(k, &"oak"), 0.001)
	var whisk := Kit.put(0.023, 0.066, -0.01, -25, -7, -4)
	k.cylinder(0.007, 0.174, whisk, P.m(k, &"brushed_metal"))
	k.cylinder(0.008, 0.007, whisk * Kit.put(0, 0.17, 0), P.m(k, &"chrome"))
	for i in 6:
		var wire := [Vector3(0, 0.174, 0), Vector3(0.019, 0.216, 0), Vector3(0.021, 0.258, 0), Vector3(0, 0.283, 0), Vector3(-0.021, 0.258, 0), Vector3(-0.019, 0.216, 0), Vector3(0, 0.174, 0)]
		k.tube(wire, 0.0008, whisk * Kit.put(0, 0, 0, i * 30), P.m(k, &"chrome"), true, 0, 6)


static func paper_roll(k: Kit, tint := Color(0.98, 0.97, 0.92)) -> void:
	# Weighted foot with a non-slip underside. The inner step carries the roll.
	k.lathe([[0, 0], [0.059, 0], [0.061, 0.0012], [0.061, 0.003]], Kit.HERE, P.m(k, &"rubber", Color(0.04, 0.04, 0.04)), 0.0, 36)
	k.lathe([[0.059, 0.0018], [0.064, 0.0025], [0.065, 0.004], [0.065, 0.007], [0.063, 0.009], [0.054, 0.009], [0.052, 0.012], [0.012, 0.012], [0.01, 0.016], [0, 0.016]], Kit.HERE, P.m(k, &"brushed_metal"), 0.0, 40)
	k.lathe([[0.005, 0.015], [0.005, 0.289], [0.007, 0.29], [0.007, 0.292], [0.005, 0.294], [0.005, 0.297]], Kit.HERE, P.m(k, &"chrome"), 0.0, 16)
	k.sphere(0.009, Vector3(0, 0.301, 0), P.m(k, &"chrome"), 16)
	k.lathe([[0.0202, 0.012], [0.0202, 0.2865], [0.0185, 0.2865], [0.0185, 0.012]], Kit.HERE, P.m(k, &"paper", Color(0.48, 0.35, 0.21)), 0.0002, 28)
	k.lathe([[0.02, 0.012], [0.06, 0.012], [0.061, 0.0127]], Kit.HERE, P.m(k, &"paper", tint), 0.0, 48)
	k.lathe([[0.061, 0.2853], [0.0606, 0.286], [0.02, 0.286]], Kit.HERE, P.m(k, &"paper", tint), 0.0, 48)
	for r: float in [0.025, 0.032, 0.038, 0.042, 0.049, 0.055, 0.058]:
		k.lathe([[r + 0.00045, 0.28612], [r, 0.28612]], Kit.HERE, P.m(k, &"paper", tint * Color(0.81, 0.79, 0.74)), 0.0, 40)
	# Shallow diamond embossing continues onto the loose end. Both edges meet the rolled rims.
	var winding := func(u: float, v: float) -> Vector3:
		return _paper_point(u * TAU, v)
	k.sheet(48, 32, winding, Kit.HERE, P.m(k, &"paper", tint), Vector2(0.383, 0.273))
	var tear := func(v: float) -> float:
		return 0.009 * cos(v * PI * 32) + 0.022 * sin(v * 17) - 0.052 * v
	var crease := func(u: float, v: float) -> Vector3:
		# Taper the contact shadow beneath the dropped top corner of the loose sheet.
		var width := minf(0.035, 0.001 + (1.0 - v))
		return _paper_point(PI * 0.25 + float(tear.call(v)) + (u - 0.5) * width, minf(v, 0.985), 0.00023)
	k.sheet(1, 32, crease, Kit.HERE, P.m(k, &"paper", tint * Color(0.82, 0.81, 0.78)), Vector2(0.002, 0.273))
	var loose := func(u: float, v: float) -> Vector3:
		var curl := u * u
		var a := u * PI * 0.25 + curl * float(tear.call(v))
		var lift := u * 0.0007 + curl * (0.002 + 0.00055 * cos(v * 9))
		var p := _paper_point(a, v, lift)
		p.y -= curl * (0.0005 + 0.0015 * v * v)
		return p
	k.sheet(6, 32, loose, Kit.HERE, P.m(k, &"paper", tint), Vector2(0.048, 0.273), 0.00048)


static func _paper_point(a: float, v: float, lift := 0.0) -> Vector3:
	var r := 0.061 + lift + 0.00052 * cos(12 * a) * sin(16 * PI * v)
	return Vector3(r * sin(a), 0.0127 + v * 0.2726, -r * cos(a))


static func dish_rack(k: Kit, tint := Color.WHITE) -> void:
	var tray := P.m(k, &"plastic", Color(0.12, 0.13, 0.13))
	var lip := [[-0.003, 0.0105], [-0.001, 0.011], [0, 0.013], [0, 0.021], [-0.001, 0.022], [-0.003, 0.022], [-0.004, 0.021], [-0.005, 0.0165], [-0.008, 0.0155]]
	P.loft(k, Vector2(0.42, 0.32), 0.02, lip, Kit.HERE, tray, 0.0, 4, true)
	k.slab(Vector3(0.415, 0.002, 0.315), 0.017, Vector3(0, 0.0115, 0), tray, 0.0005)
	for i in 13:
		k.box(Vector3(0.004, 0.002, 0.25), Vector3(0.03 * (i - 6), 0.0163, 0), tray, 0.0007)
	for x: float in [-0.187, 0.187]:
		for z: float in [-0.137, 0.137]:
			k.cylinder(0.009, 0.011, Vector3(x, 0, z), P.m(k, &"rubber", Color(0.025, 0.025, 0.025)))
	_rack_wires(k)
	for i in 5:
		var lean: float = [79.0, 82.0, 80.5, 77.0, 81.0][i]
		_rack_plate(k, -0.142 + i * 0.0545, lean, tint, i)
	_rack_bowl(k, tint)
	_rack_cutlery(k)


static func _rack_wires(k: Kit) -> void:
	var steel := P.m(k, &"chrome")
	# Continuous rolled hoops, held off the drain tray by the corner stanchions.
	for y: float in [0.0285, 0.07]:
		var path := [Vector3(0.198, y, 0)]
		for p: Vector2 in Kit.round_rect(0.396, 0.296, 0.016, 3):
			path.append(Vector3(p.x, y, p.y))
		path.append(path[0])
		k.tube(path, 0.0021, Kit.HERE, steel, false, 0, 8)
	for x: float in [-0.1933, 0.1933]:
		for z: float in [-0.1433, 0.1433]:
			k.tube([Vector3(x, 0.015, z), Vector3(x, 0.07, z)], 0.002, Kit.HERE, P.m(k, &"chrome"), false, 0, 8)
			k.lathe([[0.0045, 0.015], [0.004, 0.022], [0.002, 0.022]], Vector3(x, 0, z), P.m(k, &"plastic", Color(0.12, 0.13, 0.13)), 0.0, 10)
	# Bearers under plate rims, the inverted bowl and the cutlery pot.
	for z: float in [-0.111, -0.085, 0.015, 0.105]:
		k.tube([Vector3(-0.198, 0.0285, z), Vector3(0.198, 0.0285, z)], 0.002, Kit.HERE, P.m(k, &"chrome"), false, 0, 8)
	for x: float in [-0.182, -0.125, -0.071, -0.016, 0.039, 0.095, 0.126, 0.155, 0.184]:
		_rack_crosswire(k, x)


static func _rack_crosswire(k: Kit, x: float) -> void:
	var path := [Vector3(0, 0.07, -0.148), Vector3(0, 0.037, -0.148), Vector3(0, 0.03, -0.146), Vector3(0, 0.0255, -0.137),
			Vector3(0, 0.0255, 0.137), Vector3(0, 0.03, 0.146), Vector3(0, 0.037, 0.148), Vector3(0, 0.07, 0.148)]
	k.tube(path, 0.0016, Vector3(x, 0, 0), P.m(k, &"chrome"), false, 0, 6)


static func _rack_plate(k: Kit, x: float, lean: float, tint: Color, i: int) -> void:
	# Set the lowest point of the lip on the central wire. The back stop touches
	# the raised foot ring, so plates with different tilts all sit in their slots.
	var a := deg_to_rad(lean)
	var y := 0.0305 + 0.115 * sin(a) - 0.018 * cos(a)
	var z := 0.012 + 0.006 * (i % 2)
	var stop := x + ((0.095 - y) * cos(a) + 0.0018) / sin(a)
	_rack_crosswire(k, stop)
	var bow := [Vector3(0, 0.0255, -0.065), Vector3(0, 0.082, -0.065), Vector3(0, 0.091, -0.061), Vector3(0, 0.095, -0.052),
			Vector3(0, 0.095, 0.052), Vector3(0, 0.091, 0.061), Vector3(0, 0.082, 0.065), Vector3(0, 0.0255, 0.065)]
	k.tube(bow, 0.0018, Vector3(stop, 0, z), P.m(k, &"chrome"), false, 0, 7)
	var plate := Kit.put(x, y, z, 0, 0, lean)
	var glaze := tint * (Color("8f9c86") if i % 3 != 1 else Color("bf8d64"))
	k.lathe([[0, 0.003], [0.048, 0.003], [0.051, 0], [0.056, 0], [0.058, 0.003], [0.077, 0.005], [0.088, 0.008], [0.11, 0.0148]], plate, P.m(k, &"porcelain", tint), 0.0, 44)
	k.lathe([[0.11, 0.0148], [0.114, 0.016], [0.115, 0.018], [0.114, 0.02], [0.112, 0.0205], [0.109, 0.0196]], plate, P.m(k, &"porcelain", glaze), 0.0, 44)
	k.lathe([[0.109, 0.0196], [0.085, 0.011], [0.075, 0.009], [0.055, 0.008], [0, 0.008]], plate, P.m(k, &"porcelain", tint), 0.0, 44)


static func _rack_bowl(k: Kit, tint: Color) -> void:
	var bowl := Kit.put(0.144, 0.0795, 0.065, 0, 180)
	k.lathe([[0, 0.001], [0.018, 0.001], [0.019, -0.004], [0.023, -0.004], [0.025, 0.001], [0.033, 0.008], [0.042, 0.019], [0.047, 0.032], [0.0495, 0.044]], bowl, P.m(k, &"porcelain", tint), 0.0, 32)
	k.lathe([[0.0495, 0.044], [0.05, 0.048], [0.049, 0.049], [0.047, 0.049], [0.046, 0.048], [0.0455, 0.044]], bowl, P.m(k, &"porcelain", tint * Color("8f9c86")), 0.0, 32)
	k.lathe([[0.0455, 0.044], [0.043, 0.033], [0.039, 0.021], [0.03, 0.011], [0.02, 0.006], [0, 0.006]], bowl, P.m(k, &"porcelain", tint), 0.0, 32)


static func _rack_cutlery(k: Kit) -> void:
	# Rolled lip and low crimped foot, seated on the two front bearers.
	var pot := Kit.put(0.151, 0.0305, -0.098)
	var profile := [[0, 0.001], [0.02, 0.001], [0.021, 0], [0.023, 0], [0.024, 0.002],
			[0.0235, 0.004], [0.024, 0.058], [0.025, 0.059], [0.025, 0.061], [0.024, 0.062],
			[0.0225, 0.062], [0.022, 0.061], [0.022, 0.003], [0, 0.003]]
	k.lathe(profile, pot, P.m(k, &"brushed_metal"), 0.0, 28)
	# Staggered drainage slots.
	for row in 2:
		for i in 14:
			var at := pot * Kit.put(0, 0.015 + row * 0.023, 0, (i + row * 0.5) * 360.0 / 14.0)
			var z := -0.0238 - row * 0.0002
			k.quad(at * Vector3(-0.0017, -0.007, z), at * Vector3(0.0017, -0.007, z), at * Vector3(0.0017, 0.007, z), at * Vector3(-0.0017, 0.007, z), P.m(k, &"rubber", Color(0.04, 0.045, 0.045)))
	var fork_shape := [[-0.0024, 0], [0.0024, 0], [0.0018, 0.064], [0.006, 0.075], [0.006, 0.092],
			[0.0047, 0.092], [0.0044, 0.079], [0.0024, 0.079], [0.0024, 0.092], [0.0012, 0.092],
			[0.001, 0.079], [-0.001, 0.079], [-0.0012, 0.092], [-0.0024, 0.092], [-0.0024, 0.079],
			[-0.0044, 0.079], [-0.0047, 0.092], [-0.006, 0.092], [-0.006, 0.075], [-0.0018, 0.064]]
	for i in 3:
		var fork := pot * Kit.put(0.011 * (i - 1), 0.003, -0.005, 15 - 12 * i, -4 - i, 4 - 4 * i)
		k.extrude(fork_shape, 0.0012, fork, P.m(k, &"chrome"), 0.0002)
	var scoop := func(u: float, v: float) -> Vector3:
		var t := (v - 0.5) * 2.0
		var width := sqrt(1.0 - 0.99 * t * t)
		var edge := u * 2.0 - 1.0
		return Vector3(0.007 * edge * width, 0.084 + t * 0.012, 0.0035 * width * width * (1.0 - edge * edge))
	for s: float in [-1, 1]:
		var spoon := pot * Kit.put(s * 0.006, 0.003, 0.006, s * 13, 4, -s * 6)
		k.tube([Vector3.ZERO, Vector3(0, 0.053, 0), Vector3(0, 0.074, 0)], [0.0022, 0.0013, 0.0017], spoon, P.m(k, &"chrome"), false, 1, 6)
		k.sheet(5, 10, scoop, spoon, P.m(k, &"chrome"), Vector2(0.014, 0.024), 0.0006)


static func soap(k: Kit, tint := Color(0.53, 0.25, 0.055)) -> void:
	k.lathe([[0, 0], [0.03, 0], [0.0375, 0.007], [0.0375, 0.119], [0.031, 0.138], [0.013, 0.15], [0.013, 0.164], [0.011, 0.164], [0.011, 0.149], [0.029, 0.136], [0.0355, 0.118], [0.0355, 0.008], [0, 0.004]], Kit.HERE, P.m(k, &"glass", tint), 0.001, 40)
	# Honey-coloured soap with a raised meniscus. The dip tube runs up
	# inside the bottle and the chrome plunger seats inside the pump.
	k.lathe([[0, 0.0045], [0.035, 0.008], [0.035, 0.088], [0.034, 0.088], [0.032, 0.086], [0, 0.086]], Kit.HERE, P.m(k, &"gloss", tint), 0.00045, 32)
	k.cylinder(0.0021, 0.066, Vector3(0, 0.085, 0), P.m(k, &"plastic", Color(0.88, 0.84, 0.72)), 0.0)
	k.lathe([[0.012, 0.149], [0.015, 0.149], [0.015, 0.165], [0.011, 0.167], [0.008, 0.167], [0.008, 0.171], [0, 0.171]], Kit.HERE, P.dark(k), 0.00055, 24)
	for i in 28:
		var a := TAU * i / 28.0
		k.box(Vector3(0.0012, 0.0125, 0.001), Kit.put(0.015 * sin(a), 0.157, 0.015 * cos(a), rad_to_deg(a)), P.dark(k), 0.0)
	k.cylinder(0.004, 0.014, Vector3(0, 0.170, 0), P.m(k, &"chrome"), 0.0005)
	# The pump projects forward over the basin, clear of the sill behind the stem.
	k.slab(Vector3(0.023, 0.01, 0.052), 0.008, Vector3(0, 0.187, -0.019), P.dark(k), 0.002)
	k.box(Vector3(0.014, 0.009, 0.01), Vector3(0, 0.182, -0.038), P.dark(k), 0.002)
	k.cylinder(0.002, 0.002, Vector3(0, 0.176, -0.038), P.m(k, &"black_metal"), 0.0002)
	k.cylinder(0.009, 0.0035, Vector3(0, 0.1915, -0.004), P.dark(k))
	# Wrap the print to the bottle too. Flat ink strips hovered over the edges.
	_soap_band(k, 0.0378, 0.077, 0.062, 1.55, Color(0.97, 0.915, 0.79))
	var ink := Color(0.095, 0.24, 0.20)
	for h: float in [0.0495, 0.1045]: _soap_band(k, 0.0380, h, 0.0011, 1.39, ink)
	_soap_band(k, 0.0380, 0.066, 0.0012, 0.62, ink)
	_soap_band(k, 0.0380, 0.061, 0.0008, 0.42, ink)
	# Sprig with two leaves and a tiny orange fruit.
	for s: float in [-1, 1]:
		var leaf := func(u: float, v: float) -> Vector3:
			var a := s * u * 0.395 + (v - 0.5) * 0.12 * sin(PI * u)
			var y := 0.073 + u * (0.012 + s * 0.004) - s * (v - 0.5) * 0.010 * sin(PI * u)
			return Vector3(sin(a) * 0.0381, y, -cos(a) * 0.0381)
		k.sheet(8, 1, leaf, Kit.HERE, P.m(k, &"paper", ink), Vector2(0.018, 0.009), 0.00006)
	k.sphere(Vector3(0.005, 0.005, 0.0006), Vector3(-0.003, 0.089, -0.038), P.m(k, &"paper", Color(0.86, 0.42, 0.115)), 12)


static func _soap_band(k: Kit, radius: float, centre: float, height: float, angle: float, colour: Color) -> void:
	var arc := func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * angle
		return Vector3(sin(a) * radius, centre + height * (0.5 - v), -cos(a) * radius)
	k.sheet(20, 1, arc, Kit.HERE, P.m(k, &"paper", colour), Vector2(radius * angle, height), 0.00008)


## The handle rests against the lip of the cup. Share this pose with the caster.
static func brush_pose() -> Transform3D:
	return Kit.put(0.019, 0.025, 0.003, -12, -6, -4)


static func brush_cup(k: Kit, tint := Color(0.73, 0.59, 0.42)) -> void:
	k.lathe([[0, 0], [0.028, 0], [0.029, 0.004], [0.038, 0.009], [0.04, 0.093], [0.039, 0.105], [0.036, 0.105], [0.037, 0.093], [0.035, 0.012], [0, 0.009]], Kit.HERE, P.m(k, &"glazed_ceramic", tint), 0.001, 32)
	var trim := Color(0.18, 0.31, 0.30)
	k.lathe([[0.039, 0.098], [0.0404, 0.101], [0.0395, 0.106], [0.036, 0.106], [0.0355, 0.102]], Kit.HERE, P.m(k, &"glazed_ceramic", trim), 0.0006, 32)
	for h: float in [0.087, 0.091]:
		k.lathe([[0.039, h], [0.04035, h], [0.04035, h + 0.0016], [0.039, h + 0.0016]], Kit.HERE, P.m(k, &"glazed_ceramic", trim), 0.0, 32)
	# A turned handle rests on the cup floor. Its metal band wraps around the head.
	var brush := brush_pose()
	k.lathe([[0, -0.0158], [0.005, -0.015], [0.0085, -0.009], [0.009, 0.055], [0.006, 0.118], [0.0054, 0.148], [0.007, 0.163], [0.007, 0.172], [0, 0.172]], brush, P.m(k, &"birch"), 0.0007, 14)
	var head := brush * Kit.put(0, 0.188, 0, 0, -90)
	k.lathe([[0, -0.012], [0.015, -0.012], [0.022, -0.009], [0.023, 0.005], [0.021, 0.007], [0, 0.007]], head, P.m(k, &"birch"), 0.0012, 24)
	k.lathe([[0.022, -0.003], [0.0236, -0.003], [0.0236, 0.002], [0.022, 0.002]], head, P.m(k, &"brushed_metal"), 0.00045, 24)
	# Separate fibre bundles fan out from their sockets. Shorter outer tufts
	# break the outline without hundreds of individual strand meshes.
	for ring in 4:
		var count := maxi(1, 6 * ring)
		for j in count:
			var a := TAU * j / count + ring * 0.32
			var spoke := Vector3(cos(a), 0, sin(a)) * ring
			var start := spoke * 0.0058 + Vector3.UP * 0.0065
			var tip := spoke * 0.0073 + Vector3.UP * (0.028 - 0.0007 * ring + 0.001 * sin(j * 9.0 + ring))
			var straw := Color(0.80, 0.68, 0.43).lerp(Color(0.49, 0.33, 0.16), 0.42 + 0.38 * cos(13.7 * j + ring))
			# Each tuft splits near its tip, with small variations in length.
			for strand in 5:
				var angle := a + strand * TAU / 5.0 + 0.71 * j
				var delta := Vector3(cos(angle), 0, sin(angle))
				var end := tip + delta * 0.00185 + Vector3.UP * 0.0011 * sin(13 * j + 5 * strand)
				var fibre := straw.lightened(0.16 + 0.11 * cos(angle * 2.0))
				k.tube([start + delta * 0.00095, end, end + Vector3.UP * 0.00035], [0.00098, 0.00112, 0.000025], head, P.m(k, &"paper", fibre), false, 0, 4)


static func trash_body(k: Kit, tint := Color(0.72, 0.76, 0.69)) -> void:
	k.lathe([[0, 0], [0.134, 0], [0.145, 0.012], [0.145, 0.033], [0.139, 0.039], [0, 0.039]], Kit.HERE, P.m(k, &"plastic", Color(0.025, 0.025, 0.025)))
	k.lathe([[0.138, 0.028], [0.143, 0.047], [0.143, 0.583], [0.145, 0.595], [0.145, 0.60], [0.142, 0.60], [0.142, 0.595], [0.142, 0.047], [0.137, 0.029]], Kit.HERE, P.m(k, &"gloss", tint), 0.001)
	k.lathe([[0, 0.035], [0.141, 0.035], [0.141, 0.036], [0, 0.036]], Kit.HERE, P.m(k, &"plastic", Color(0.025, 0.025, 0.025)), 0.0003)
	k.lathe([[0.142, 0.588], [0.145, 0.589], [0.145, 0.594], [0.141, 0.594]], Kit.HERE, P.m(k, &"brushed_metal"), 0.0005)
	k.lathe([[0.14, 0.595], [0.142, 0.597], [0.142, 0.599], [0.139, 0.599]], Kit.HERE, P.m(k, &"plastic", Color(0.025, 0.025, 0.025)), 0.0004)
	# The narrow pedal stays inside the nominal circular footprint.
	k.slab(Vector3(0.07, 0.008, 0.031), 0.008, Vector3(0, 0.024, -0.128), P.m(k, &"brushed_metal"), 0.001)
	for x: float in [-0.024, -0.012, 0, 0.012, 0.024]:
		k.box(Vector3(0.001, 0.0005, 0.019), Vector3(x, 0.0283, -0.128), P.m(k, &"black_metal"), 0.0001)
	k.box(Vector3(0.056, 0.019, 0.018), Vector3(0, 0.59, 0.132), P.m(k, &"plastic", Color(0.025, 0.025, 0.025)), 0.004)
	k.tube([Vector3(-0.03, 0.595, 0.139), Vector3(0.03, 0.595, 0.139)], 0.005, Kit.HERE, P.m(k, &"chrome"), false, 1, 8)
	k.box(Vector3(0.001, 0.518, 0.0004), Vector3(0, 0.315, 0.1431), P.m(k, &"black_metal"), 0.0001)


static func trash_lid(k: Kit, tint := Color(0.72, 0.76, 0.69)) -> void:
	# Mount at (0, 0.60, 0.145) on trash_body; local x is the hinge axis.
	k.lathe([[0, 0.018], [0.05, 0.018], [0.106, 0.012], [0.141, 0.005], [0.145, 0], [0.145, -0.006], [0.144, -0.006], [0.144, -0.0005], [0.14, 0.004], [0.106, 0.011], [0.05, 0.017], [0, 0.017]], Vector3(0, 0.002, -0.145), P.m(k, &"gloss", tint), 0.0007, 64)
	k.lathe([[0.143, -0.005], [0.144, -0.005], [0.144, -0.003], [0.143, -0.003]], Vector3(0, 0, -0.145), P.m(k, &"plastic", Color(0.03, 0.03, 0.03)), 0.0002)
	k.box(Vector3(0.052, 0.004, 0.006), Vector3(0, 0, -0.284), P.m(k, &"chrome"), 0.001)
	for x: float in [-0.023, 0.023]:
		k.box(Vector3(0.01, 0.007, 0.014), Vector3(x, 0, -0.01), P.m(k, &"brushed_metal"), 0.001)
		k.cylinder(0.002, 0.001, Kit.put(x, -0.004, -0.013, 0, 180), P.m(k, &"chrome"), 0.0002)
		k.tube([Vector3(x - 0.005, 0, -0.006), Vector3(x + 0.005, 0, -0.006)], 0.004, Kit.HERE, P.m(k, &"chrome"), false, 1, 8)
	k.lathe([[0.135, -0.002], [0.136, -0.002], [0.136, 0], [0.135, 0]], Vector3(0, 0, -0.145), P.m(k, &"gloss", tint), 0.0002)


static func mill(k: Kit, tint := Color(0.7, 0.47, 0.25)) -> void:
	k.lathe([[0, 0], [0.026, 0], [0.0275, 0.005], [0.027, 0.013], [0.022, 0.021], [0.022, 0.033], [0.025, 0.042], [0.024, 0.062], [0.015, 0.091], [0.014, 0.113], [0.02, 0.133], [0.023, 0.141], [0.021, 0.147], [0, 0.147]], Kit.HERE, P.m(k, &"birch", tint), 0.001)
	k.lathe([[0, 0.148], [0.02, 0.148], [0.027, 0.158], [0.0275, 0.171], [0.024, 0.183], [0.014, 0.191], [0, 0.192]], Kit.HERE, P.m(k, &"birch", tint), 0.001)
	k.cylinder(0.006, 0.007, Vector3(0, 0.193, 0), P.m(k, &"brushed_metal"))
	k.cylinder(0.009, 0.001, Vector3(0, 0.192, 0), P.m(k, &"chrome"), 0.0002)
	for y: float in [0.018, 0.032, 0.041, 0.136, 0.144]:
		var r: float = 0.0225 if y < 0.04 else (0.024 if y < 0.05 else 0.021)
		k.lathe([[r, y], [r + 0.0006, y + 0.0008], [r, y + 0.0016]], Kit.HERE, P.m(k, &"birch", tint), 0.0002)
	k.box(Vector3(0.006, 0.0003, 0.0008), Vector3(0, 0.2, 0), P.m(k, &"black_metal"), 0.0001)
	k.cylinder(0.013, 0.001, Vector3(0, 0.0002, 0), P.m(k, &"brushed_metal"), 0.0002)


static func oil_bottle(k: Kit, tint := Color(0.29, 0.43, 0.15)) -> void:
	k.lathe([[0, 0], [0.027, 0], [0.0325, 0.006], [0.0325, 0.175], [0.028, 0.192], [0.012, 0.208], [0.011, 0.25], [0.0125, 0.253], [0.0125, 0.259], [0.009, 0.259], [0.009, 0.209], [0.026, 0.191], [0.0305, 0.174], [0.0305, 0.008], [0, 0.005]], Kit.HERE, P.m(k, &"glass", tint), 0.0007, 40)
	k.lathe([[0, 0.006], [0.0298, 0.008], [0.0298, 0.165], [0.0285, 0.166], [0, 0.1655]], Kit.HERE, P.m(k, &"gloss", Color(0.45, 0.42, 0.08)), 0.0003, 40)
	k.cylinder(0.0093, 0.026, Vector3(0, 0.244, 0), P.m(k, &"paper", Color(0.52, 0.36, 0.19)), 0.0006)
	var label := func(u: float, v: float) -> Vector3:
		var a: float = (u - 0.5) * 2.6
		return Vector3(sin(a) * 0.0328, 0.151 - v * 0.085, -cos(a) * 0.0328)
	k.sheet(20, 2, label, Kit.HERE, P.m(k, &"paper"), Vector2(0.085, 0.085), 0.00015)
	for y: float in [0.082, 0.087, 0.092, 0.129, 0.139]:
		k.box(Vector3(0.023, 0.0011, 0.0003), Vector3(0, y, -0.0331), P.m(k, &"paper", Color(0.23, 0.28, 0.1)), 0.0001)
	k.sphere(Vector3(0.006, 0.009, 0.0005), Kit.put(0, 0.113, -0.0331, 0, 0, 22), P.m(k, &"paper", Color(0.23, 0.28, 0.1)), 16)
	k.lathe([[0.01, 0.252], [0.0128, 0.254], [0.0128, 0.257], [0.01, 0.258]], Kit.HERE, P.m(k, &"glass", tint), 0.0003)


static func boards(k: Kit, tint := Color.WHITE) -> void:
	var large := Kit.put(0, 0.00113, -0.027, 0, 7)
	# Two long-grain staves. A half-round notch in each leaves a true hanging hole.
	var edge := [[0, 0], [0.133, 0], [0.142, 0.002], [0.148, 0.008], [0.15, 0.017],
			[0.15, 0.297], [0.148, 0.308], [0.142, 0.318], [0.132, 0.325], [0.119, 0.33],
			[0.056, 0.347], [0.044, 0.352], [0.036, 0.358], [0.031, 0.368], [0.03, 0.378],
			[0.03, 0.394], [0.029, 0.403], [0.025, 0.411], [0.018, 0.417], [0.009, 0.42], [0, 0.42]]
	for s: float in [-1, 1]:
		var half := []
		for p: Array in edge:
			half.append(Vector2(s * p[0], p[1]))
		for i in 17:
			var a := PI * i / 16.0
			half.append(Vector2(s * sin(a) * 0.01, 0.396 + cos(a) * 0.01))
		var oak := tint if s < 0 else tint * Color(0.95, 0.92, 0.87)
		k.extrude(half, 0.021, large, P.m(k, &"oak", oak), 0.00125, true)
	# Rest the front board on its bottom edge, leaning against the paddle at the top.
	var small := large * Kit.put(0.031, 0.13875, -0.022, 0, 1)
	var wood := P.m(k, &"walnut")
	k.extrude(Kit.round_rect(0.225, 0.284, 0.028), 0.015, small * Kit.put(0, 0, 0.0015), wood, 0.0025, true)
	# Raised perimeter and cutting face leave a continuous, rounded juice channel.
	var rim := [[0, 0.0035], [-0.0005, 0.0065], [-0.002, 0.0083], [-0.004, 0.009],
			[-0.008, 0.009], [-0.0095, 0.0084], [-0.011, 0.006], [-0.012, 0.0055]]
	P.loft(k, Vector2(0.225, 0.284), 0.028, rim, small * Kit.put(0, 0, 0, 0, -90), wood, 0.0, 6)
	k.extrude(Kit.round_rect(0.196, 0.255, 0.015), 0.006, small * Kit.put(0, 0, -0.006), wood, 0.0025, true)
	# Light, tapered blade scores where the board gets used the most.
	for i in 18:
		var centre := Vector3(0.038 * sin(i * 5.2), 0.063 * cos(i * 1.82), -0.00922)
		var cut := Vector3(0.026 + 0.016 * cos(i * 3.7), 0.033 * sin(i * 2.45), 0)
		var nick := Vector3(-cut.y, cut.x, 0).normalized() * (0.00018 + 0.00005 * (i % 4))
		var shade := Color(1.46, 1.36, 1.22) if i % 3 != 0 else Color(0.58, 0.54, 0.48)
		k.quad(small * (centre - cut), small * (centre - nick), small * (centre + cut), small * (centre + nick), P.m(k, &"walnut", shade))


static func radio(k: Kit, tint := Color.WHITE) -> void:
	# Edge of the walnut cabinet, inset brass surround and bakelite fascia.
	k.extrude(Kit.round_rect(0.27, 0.139, 0.017), 0.098, Vector3(0, 0.0825, 0), P.m(k, &"walnut", tint), 0.004)
	k.extrude(Kit.round_rect(0.251, 0.117, 0.012), 0.003, Vector3(0, 0.082, -0.049), P.brass(k), 0.0007)
	k.extrude(Kit.round_rect(0.245, 0.111, 0.010), 0.002, Vector3(0, 0.082, -0.0505), P.m(k, &"plastic", Color("25443e")), 0.00065)
	_radio_grille(k)
	_radio_dial(k)
	for side: float in [-1.0, 1.0]:
		var x := 0.067 + 0.025 * side
		# Turn the two controls towards the listener (-Z). A dark milled
		# rim surrounds the ivory inset and its offset indicator.
		var knob := Kit.put(x, 0.043, -0.051, 0, -90)
		k.lathe([[0.009, 0], [0.012, 0.0004], [0.012, 0.002], [0.009, 0.002]], knob, P.brass(k), 0.0, 24)
		k.lathe([[0.01, 0.0015], [0.01, 0.011], [0.009, 0.012], [0, 0.012]], knob, P.dark(k), 0.0, 24)
		for i in 20:
			var a := TAU * i / 20.0
			k.box(Vector3(0.00135, 0.0068, 0.00065), knob * Kit.put(0.01 * sin(a), 0.0065, 0.01 * cos(a), rad_to_deg(a)), P.m(k, &"plastic", Color("4d4338")), 0.0)
		k.lathe([[0.008, 0.0118], [0.008, 0.0125], [0.007, 0.0135], [0, 0.0135]], knob, P.enamel(k), 0.0, 24)
		var index := Kit.put(x, 0.043, -0.0646, 0, 0, -14.0 + 27.0 * side)
		k.box(Vector3(0.0011, 0.0054, 0.0003), index * Kit.put(0, 0.004, 0), P.dark(k), 0.0)
		for i in 9:
			var angle := deg_to_rad(-105.0 + i * 26.25)
			k.box(Vector3(0.00065, 0.0014, 0.0002), Kit.put(x - 0.0133 * sin(angle), 0.043 + 0.0133 * cos(angle), -0.0516, 0, 0, rad_to_deg(angle)), P.brass(k), 0.0)
		k.box(Vector3(0.022, 0.013, 0.061), Vector3(0.105 * side, 0.0065, 0), P.m(k, &"rubber", Color("302923")), 0.0025)
		k.box(Vector3(0.018, 0.004, 0.022), Vector3(0.076 * side, 0.153, 0), P.brass(k), 0.001)
		k.cylinder(0.0023, 0.0024, Vector3(0.076 * side, 0.155, 0), P.brass(k), 0.0004)
		k.box(Vector3(0.0035, 0.0004, 0.0006), Kit.put(0.076 * side, 0.1574, 0, 34 * side), P.dark(k), 0.0)
	var handle := func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(-0.08, 0.08, u), 0.154 + 0.015 * pow(maxf(0.0, sin(PI * clampf((u - 0.06) / 0.88, 0.0, 1.0))), 1.2), (v - 0.5) * 0.016)
	k.sheet(24, 1, handle, Kit.HERE, P.m(k, &"leather", Color("99522c")), Vector2(0.16, 0.016), 0.002)
	for z: float in [0.14, 0.86]:
		for i in range(2, 22):
			var a: Vector3 = handle.call(i / 24.0, z) + Vector3.UP * 0.00012
			var b: Vector3 = handle.call((i + 1) / 24.0, z) + Vector3.UP * 0.00012
			var p := a.lerp(b, 0.16)
			var q := a.lerp(b, 0.84)
			var half := Vector3.BACK * 0.0003
			k.quad(p - half, q - half, q + half, p + half, P.m(k, &"cotton", Color("e2c59a")))
	# Telescoping sections rest on a saddle on the far end.
	k.sphere(0.005, Vector3(-0.108, 0.155, 0.032), P.m(k, &"chrome"), 12)
	k.box(Vector3(0.009, 0.005, 0.006), Vector3(0.097, 0.154, 0.032), P.dark(k), 0.001)
	k.lathe([[0.0026, 0], [0.0026, 0.078], [0.0021, 0.078], [0.0021, 0.148], [0.0016, 0.148], [0.0016, 0.211]], Kit.put(-0.108, 0.157, 0.032, 0, 0, -90), P.m(k, &"chrome"), 0.0, 10)
	k.sphere(0.0028, Vector3(0.104, 0.157, 0.032), P.m(k, &"chrome"), 10)


static func _radio_grille(k: Kit) -> void:
	var centre := Vector3(-0.0465, 0.082, -0.0515)
	k.extrude(Kit.round_rect(0.139, 0.099, 0.007), 0.002, centre, P.brass(k), 0.0005)
	k.extrude(Kit.round_rect(0.135, 0.095, 0.005), 0.001, centre + Vector3.FORWARD * 0.001, P.m(k, &"cotton", Color("66412c")), 0.00025)
	# Intersecting threads on a recessed cloth face. Each thread costs
	# just a pair of triangles, while the wider brass guards have depth.
	for i in 56:
		var x := -0.1125 + i * 0.0024
		var z := -0.05306
		k.quad(Vector3(x - 0.00047, 0.037, z), Vector3(x + 0.00047, 0.037, z), Vector3(x + 0.00047, 0.127, z), Vector3(x - 0.00047, 0.127, z), P.m(k, &"cotton", Color("bf985d")))
	for i in 38:
		var y := 0.0376 + i * 0.0024
		var z := -0.05316
		k.quad(Vector3(-0.113, y - 0.00042, z), Vector3(0.020, y - 0.00042, z), Vector3(0.020, y + 0.00042, z), Vector3(-0.113, y + 0.00042, z), P.m(k, &"cotton", Color("edce94")))
	for i in 5:
		var y := 0.050 + 0.016 * i
		k.tube([Vector3(-0.115, y, -0.054), Vector3(0.022, y, -0.054)], 0.00125, Kit.HERE, P.brass(k), false, 0, 7)
	for x: float in [-0.114, 0.021]:
		k.box(Vector3(0.0038, 0.087, 0.004), Vector3(x, 0.082, -0.0535), P.brass(k), 0.0007)


static func _radio_dial(k: Kit) -> void:
	var dial := Kit.put(0.067, 0.094, -0.0513, 0, -90)
	k.lathe([[0.030, 0], [0.034, 0], [0.035, 0.003], [0.034, 0.005], [0.031, 0.005], [0.030, 0.003]], dial, P.brass(k), 0.0003, 44)
	k.lathe([[0.031, 0.002], [0.031, 0.0035], [0.0, 0.0035]], dial, P.m(k, &"plastic", Color("efdbab")), 0.0, 44)
	var centre := Vector3(0.067, 0.094, -0.05493)
	for i in 21:
		var angle := -110.0 + i * 11.0
		var ray := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(angle))
		var major := i % 4 == 0
		var size := Vector3(0.00084, 0.005, 0.00012) if major else Vector3(0.00052, 0.0026, 0.00012)
		var point := centre + ray * (0.029 - size.y * 0.5)
		k.box(size, Kit.put(point.x, point.y, point.z, 0, 0, angle), P.dark(k), 0.0)
		if major:
			_radio_word(k, str(88 + i), centre + ray * 0.0176, 0.0035)
	_radio_word(k, "FM", centre + Vector3.DOWN * 0.014, 0.0045)
	var pointer := Kit.put(centre.x, centre.y, -0.0555, 0, 0, 43)
	k.box(Vector3(0.00105, 0.034, 0.0005), pointer * Kit.put(0, 0.010, 0), P.m(k, &"plastic", Color("ad230e")), 0.0)
	k.lathe([[0.0045, 0.004], [0.0045, 0.005], [0.0035, 0.006], [0, 0.006]], dial, P.brass(k), 0.0, 20)
	k.lathe([[0.002, 0.006], [0.0018, 0.0064], [0, 0.0064]], dial, P.dark(k), 0.0, 16)


# Each dial stroke is a flat ribbon in the plane of the instrument face.
static func _radio_word(k: Kit, word: String, centre: Vector3, height: float) -> void:
	var ink := P.dark(k)
	for i in word.length():
		var x := 0.5 * (word.length() - 1) - i + 0.35
		for stroke: String in KitchenPrints.GLYPHS[word[i]].split("|"):
			var prev := Vector3.ZERO
			for pair: String in stroke.split(" "):
				var xy := pair.split_floats(",")
				var point := centre + Vector3(x - xy[0], 0.5 - xy[1], 0) * height
				if prev != Vector3.ZERO:
					var side := Vector3.BACK.cross(point - prev).normalized() * (0.066 * height)
					k.quad(prev - side, point - side, point + side, prev + side, ink)
				prev = point


## Slotted fasteners stand out from the underside. Each shank starts inside
## the wood or metal and the slot follows the rotation of its own head.
static func _seat_screw(k: Kit, at: Transform3D) -> void:
	k.lathe([[0, -0.0017], [0.0046, -0.0017], [0.0054, -0.0008], [0.0054, 0.0024]], at, P.brass(k), 0.0, 10)
	k.box(Vector3(0.007, 0.00025, 0.001), at * Kit.put(0, -0.00175, 0), P.m(k, &"brass", Color("4f4031")), 0.0)


static func stool(k: Kit, tint := Color.WHITE) -> void:
	var oak := P.m(k, &"oak", tint)
	# Project straight grain over both faces of the scooped seat. The rolled
	# edge alone keeps its circumferential grain.
	var first := 0
	if k._bufs.has(oak):
		var previous: Kit.Buf = k._bufs[oak]
		first = previous.v.size()
	k.lathe([[0, 0.685], [0.157, 0.685], [0.164, 0.687], [0.168, 0.69], [0.17, 0.694], [0.17, 0.712],
			[0.168, 0.717], [0.164, 0.72], [0.155, 0.72], [0.144, 0.719], [0.10, 0.714], [0, 0.711]], Kit.HERE, oak, 0.0, 56)
	var buf: Kit.Buf = k._bufs[oak]
	var inv := k.frame.affine_inverse()
	for j in range(first, buf.v.size()):
		var n := buf.n[j]
		var up := n.dot(k.frame.basis.y)
		if absf(up) < 0.72: continue
		var v := inv * buf.v[j]
		buf.uv[j] = Vector2(v.x, -v.z * signf(up))
		var t := k.frame.basis.x.slide(n).normalized()
		buf.t[j] = Vector4(t.x, t.y, t.z, 1.0)
	# A flat rolled mounting ring and sockets under the seat.
	k.lathe([[0.113, 0.6855], [0.113, 0.682], [0.115, 0.681], [0.157, 0.681], [0.159, 0.683], [0.159, 0.686]], Kit.HERE, P.m(k, &"black_metal"), 0.0, 48)
	for i in 4:
		var leg := Kit.put(0, 0, 0, 45 + 90 * i)
		k.tube([Vector3(0, 0.011, 0.252), Vector3(0, 0.15, 0.198), Vector3(0, 0.199, 0.184),
				Vector3(0, 0.24, 0.177), Vector3(0, 0.292, 0.1735), Vector3(0, 0.683, 0.1485)],
				0.009, leg, P.m(k, &"black_metal"), false, 0, 10)
		k.lathe([[0, 0], [0.012, 0], [0.013, 0.002], [0.013, 0.006], [0.0115, 0.008],
				[0.0115, 0.016], [0.006, 0.016]], leg * Kit.put(0, 0, 0.252), P.m(k, &"rubber", Color("292828")), 0.0, 12)
		k.lathe([[0.008, 0.666], [0.011, 0.667], [0.011, 0.676], [0.014, 0.68], [0.014, 0.683]],
				leg * Kit.put(0, 0, 0.1485), P.m(k, &"black_metal"), 0.0, 12)
		_seat_screw(k, leg * Kit.put(0, 0.681, 0.125, 21 + i * 37))
		# Swaged ferrules at the two hoops follow the splay of the upright.
		for joint: Vector2 in [Vector2(0.177, 0.24), Vector2(0.151, 0.65)]:
			var socket := leg * Kit.put(0, joint.y, joint.x, 0, -6.5 if joint.y < 0.4 else -3.6)
			k.lathe([[0.008, -0.013], [0.011, -0.012], [0.012, -0.009], [0.012, 0.009],
					[0.011, 0.012], [0.008, 0.013]], socket, P.m(k, &"black_metal"), 0.0, 10)
			_seat_screw(k, socket * Kit.put(0, 0, 0.0118, 0, -90) * Kit.put(0, 0, 0, 17 + i * 28))
	for spec: Vector3 in [Vector3(0.177, 0.24, 0.0075), Vector3(0.151, 0.65, 0.006)]:
		var rim := []
		for i in 9:
			var a := TAU * i / 8.0
			rim.append(Vector2(spec.x + cos(a) * spec.z, spec.y + sin(a) * spec.z))
		k.lathe(rim, Kit.HERE, P.m(k, &"black_metal"), 0.0, 48)


static func chair(k: Kit, wood := &"birch", tint := Color.WHITE) -> void:
	var seat: Array = [[-0.18, -0.225], [0.18, -0.225], [0.215, -0.18], [0.207, 0.116], [0.17, 0.184], [0.1, 0.212], [-0.1, 0.212], [-0.17, 0.184], [-0.207, 0.116], [-0.215, -0.18]]
	var outline := Kit._soften(Kit._points2(seat), 0.018, true)
	k.extrude(outline, 0.036, Kit.put(0, 0.432, 0, 0, 90), P.m(k, wood, tint), 0.008)
	var nosing := []
	for p: Vector2 in outline: nosing.append(Vector3(p.x, 0.426, p.y))
	nosing.append(nosing[0])
	k.tube(nosing, 0.0015, Kit.HERE, P.m(k, wood, tint.darkened(0.14)), false, 0, 6)
	for x: float in [-1, 1]:
		# A pair of shaped oak bearers give the splayed legs a full-depth socket.
		var bearer := [[-0.171, 0.415], [0.171, 0.415], [0.171, 0.399], [0.165, 0.393], [0.118, 0.393],
				[0.101, 0.395], [0.074, 0.402], [0.054, 0.403], [-0.054, 0.403], [-0.074, 0.402],
				[-0.101, 0.395], [-0.118, 0.393], [-0.165, 0.393], [-0.171, 0.399]]
		k.extrude(bearer, 0.050, Kit.put(x * 0.144, 0, 0, -90), P.m(k, wood, tint.darkened(0.05)), 0.0018)
		for z: float in [-1, 1]:
			_chair_leg(k, wood, tint, x, z)
			var pin := Kit.put(x * 0.169, 0.404, z * 0.14, 0, 0, -90 * x)
			k.lathe([[0.0048, -0.002], [0.0048, 0], [0.004, 0.0007], [0, 0.0007]], pin, P.m(k, wood, tint.darkened(0.29)), 0.0, 10)
		var beam := []
		for z: float in [-0.176, -0.152, -0.132, -0.126, -0.122, -0.116, -0.04, 0.0, 0.04, 0.116, 0.122, 0.126, 0.132, 0.152, 0.176]:
			beam.append(Vector3(x * 0.174, 0.18, z))
		k.tube(beam, [0.010, 0.010, 0.009, 0.012, 0.012, 0.008, 0.010, 0.014, 0.010, 0.008, 0.012, 0.012, 0.009, 0.01, 0.01],
				Kit.HERE, P.m(k, wood, tint), false, 0, 10)
	var crosspiece := []
	for x: float in [-0.174, -0.152, -0.149, -0.143, -0.138, -0.08, 0.0, 0.08, 0.138, 0.143, 0.149, 0.152, 0.174]:
		crosspiece.append(Vector3(x, 0.18, 0))
	k.tube(crosspiece, [0.009, 0.009, 0.012, 0.012, 0.008, 0.009, 0.011, 0.009, 0.008, 0.012, 0.012, 0.009, 0.009],
			Kit.HERE, P.m(k, wood, tint), false, 0, 10)
	var back := Kit.put(0, 0.442, 0.121, 0, 12)
	for x: float in [-0.185, 0.185]:
		var post := []
		for y: float in [0.0, 0.03, 0.04, 0.05, 0.18, 0.32, 0.343, 0.35, 0.354, 0.358, 0.366, 0.38, 0.424, 0.429, 0.434, 0.437, 0.438]:
			post.append(Vector3(x * (1.0 - 0.094 * y), y, 0))
		k.tube(post, [0.018, 0.017, 0.021, 0.015, 0.012, 0.016, 0.014, 0.017, 0.019, 0.019, 0.014, 0.018, 0.018, 0.017, 0.014, 0.010, 0.006],
				back, P.m(k, wood, tint), false, 1, 14)
		k.cylinder(0.005, 0.037, back * Kit.put(x * 0.96, 0.406, -0.0185, 0, 90), P.m(k, wood, tint.darkened(0.27)), 0.0006)
	for i in 6:
		var x: float = (i - 2.5) * 0.049
		# Seat the tenon halfway through the curved crest rail.
		var top_z := 0.009 - 0.013 * (1.0 - pow(x * 0.88 / 0.195, 2.0))
		var spindle := []
		for y: float in [0.002, 0.044, 0.053, 0.062, 0.103, 0.14, 0.155, 0.17, 0.26, 0.34, 0.348, 0.355, 0.405]:
			spindle.append(Vector3(x * (1.0 - 0.30 * y), y, top_z * y / 0.405))
		k.tube(spindle, [0.008, 0.007, 0.010, 0.006, 0.011, 0.010, 0.007, 0.005, 0.005, 0.007, 0.010, 0.007, 0.007], back, P.m(k, wood, tint), false, 0, 8)
	# Stop the crest and bead inside the posts, beneath the transverse pins.
	var rail := func(u: float, v: float) -> Vector3:
		var x: float = (u - 0.5) * 0.352
		var arch := 1.0 - pow(x / 0.195, 2.0)
		return Vector3(x, 0.386 + v * 0.037 + (0.008 + v * 0.004) * arch, -0.013 * arch)
	k.sheet(24, 3, rail, back, P.m(k, wood, tint), Vector2(0.352, 0.035), 0.018)
	var bead := []
	for i in 21: bead.append(rail.call(i / 20.0, 0.96) + Vector3(0, 0, 0.016))
	k.tube(bead, 0.0038, back, P.m(k, wood, tint), false, 0, 7)


static func _chair_leg(k: Kit, wood: StringName, tint: Color, x: float, z: float) -> void:
	# Short coves and beads either side of the pinned stretcher.
	var leg := []
	for y: float in [0.005, 0.01, 0.017, 0.03, 0.048, 0.059, 0.063, 0.068, 0.072, 0.077, 0.138, 0.145, 0.151, 0.155, 0.16,
			0.2, 0.205, 0.21, 0.215, 0.221, 0.235, 0.274, 0.316, 0.36, 0.368, 0.375, 0.378, 0.384, 0.389, 0.393, 0.406]:
		leg.append(Vector3(x * (0.197 - 0.13 * y), y, z * (0.205 - 0.16 * y)))
	k.tube(leg, [0.011, 0.013, 0.0145, 0.015, 0.012, 0.010, 0.011, 0.0145, 0.0145, 0.011, 0.013, 0.014, 0.018, 0.018, 0.016,
			0.016, 0.018, 0.019, 0.018, 0.014, 0.012, 0.015, 0.017, 0.014, 0.014, 0.019, 0.021, 0.021, 0.018, 0.017, 0.020],
			Kit.HERE, P.m(k, wood, tint), false, 0, 12)
	k.lathe([[0, 0], [0.010, 0], [0.012, 0.001], [0.012, 0.0075], [0.009, 0.008], [0, 0.008]],
			Vector3(x * 0.196, 0, z * 0.204), P.m(k, wood, tint.darkened(0.51)), 0.0, 10)
	var pin := Kit.put(x * 0.1896, 0.18, z * 0.176, 0, 0, -90 * x)
	k.lathe([[0.0045, -0.003], [0.0045, 0], [0.0038, 0.0011], [0, 0.0011]], pin, P.m(k, wood, tint.darkened(0.3)), 0.0, 10)


static func table(k: Kit, tint := Color.WHITE) -> void:
	_table_top(k, tint)
	# A recessed apron, a proud bead and a turned mounting plate.
	k.lathe([[0.372, 0.714], [0.372, 0.672], [0.376, 0.668], [0.393, 0.668], [0.396, 0.671], [0.396, 0.675],
			[0.392, 0.679], [0.392, 0.705], [0.399, 0.71], [0.399, 0.714]], Kit.HERE, P.m(k, &"painted_wood"), 0.0, 64)
	k.lathe([[0.079, 0.696], [0.093, 0.692], [0.161, 0.692], [0.163, 0.694], [0.165, 0.692], [0.172, 0.692],
			[0.18, 0.7], [0.18, 0.714]], Kit.HERE, P.m(k, &"oak", tint.darkened(0.12)), 0.0, 40)
	for i in 4:
		var brace := Kit.put(0, 0, 0, i * 90 + 45)
		k.box(Vector3(0.055, 0.021, 0.203), brace * Kit.put(0, 0.7035, 0.276), P.m(k, &"oak", tint), 0.002)
		# Washers and slotted heads sit on both ends of each batten.
		for z: float in [0.205, 0.343]:
			var screw := brace * Kit.put(0, 0.693, z, 37 * i + 550 * z)
			k.lathe([[0.003, -0.001], [0.009, -0.001], [0.01, -0.0005], [0.01, 0.0006]], screw, P.m(k, &"brass", Color("988164")), 0.0, 14)
			_seat_screw(k, screw * Kit.put(0, -0.001, 0))
		var bolt := Kit.put(0, 0, 0, i * 90) * Kit.put(0, 0.692, 0.124)
		k.lathe([[0.004, -0.002], [0.012, -0.002], [0.013, -0.001], [0.013, 0.0004]], bolt, P.brass(k), 0.0, 16)
		k.lathe([[0, -0.008], [0.007, -0.008], [0.009, -0.007], [0.009, -0.001]], bolt, P.m(k, &"brass", Color("bfac88")), 0.0, 6)
	# Cove and bead profiles are cut directly into the spindle.
	var post := [[0, 0.123], [0.079, 0.123], [0.086, 0.126], [0.089, 0.132], [0.089, 0.137], [0.086, 0.139],
			[0.088, 0.144], [0.088, 0.19], [0.084, 0.194], [0.084, 0.197], [0.078, 0.202], [0.073, 0.204],
			[0.073, 0.207], [0.076, 0.21], [0.075, 0.215], [0.071, 0.218], [0.062, 0.219], [0.058, 0.224],
			[0.05, 0.245], [0.042, 0.284], [0.04, 0.359], [0.04, 0.407], [0.043, 0.438], [0.05, 0.469],
			[0.058, 0.473], [0.058, 0.478], [0.055, 0.482], [0.064, 0.488], [0.071, 0.499], [0.074, 0.514],
			[0.073, 0.528], [0.069, 0.539], [0.06, 0.551], [0.052, 0.556], [0.052, 0.561], [0.059, 0.564],
			[0.06, 0.57], [0.057, 0.574], [0.05, 0.577], [0.048, 0.594], [0.048, 0.654], [0.05, 0.666],
			[0.058, 0.677], [0.073, 0.686], [0.082, 0.689], [0.084, 0.692], [0.084, 0.699], [0, 0.703]]
	k.lathe(post, Kit.HERE, P.m(k, &"painted_wood"), 0.0, 40)
	for i in 3: _table_foot(k, Kit.put(0, 0, 0, 30 + i * 120))


## Six joined boards follow the circular cut of the rim. Run each board's
## grain in a straight line all the way from one sawn end to the other.
static func _table_top(k: Kit, tint: Color) -> void:
	var stains := [0.026, 0.0, 0.032, 0.008, 0.048, 0.016]
	var board := 0
	for i in 42:
		if i in [10, 16, 21, 26, 32]: board += 1
		var l := Vector2.from_angle(PI * (i + 0.5) / 43.0) * 0.453
		var r := Vector2.from_angle(PI * (i + 1.5) / 43.0) * 0.453
		var oak := P.m(k, &"oak", tint.darkened(stains[board]))
		var uv := Vector2(-l.y + board * 0.37, -l.x + board * 0.21)
		k.quad(Vector3(l.x, 0.745, -l.y), Vector3(l.x, 0.745, l.y), Vector3(r.x, 0.745, r.y), Vector3(r.x, 0.745, -r.y), oak, uv)
		k.quad(Vector3(l.x, 0.713, l.y), Vector3(l.x, 0.713, -l.y), Vector3(r.x, 0.713, -r.y), Vector3(r.x, 0.713, r.y), oak, uv)
	k.lathe([[0.453, 0.713], [0.457, 0.714], [0.459, 0.716], [0.46, 0.72], [0.46, 0.736], [0.459, 0.741],
			[0.457, 0.744], [0.453, 0.745]], Kit.put(0, 0, 0, 180.0 / 86.0), P.m(k, &"oak", tint), 0.0, 86)


static func _table_foot(k: Kit, at: Transform3D) -> void:
	# A scroll-sawn foot with a round socket for the screw-in brass leveller.
	var curve := [[0.045, 0.188], [0.093, 0.188], [0.119, 0.176], [0.144, 0.16], [0.17, 0.139],
			[0.208, 0.101], [0.23, 0.083], [0.251, 0.071], [0.274, 0.063], [0.297, 0.058], [0.33, 0.058],
			[0.345, 0.054], [0.354, 0.047], [0.359, 0.036], [0.357, 0.025], [0.35, 0.018], [0.31, 0.018],
			[0.289, 0.023], [0.271, 0.025], [0.246, 0.027], [0.225, 0.032], [0.201, 0.042], [0.17, 0.062],
			[0.143, 0.085], [0.124, 0.099], [0.107, 0.11], [0.084, 0.123], [0.066, 0.130], [0.045, 0.132]]
	k.extrude(curve, 0.056, at * Kit.put(0, 0, 0, -90), P.m(k, &"painted_wood"), 0.007)
	for side: float in [-1, 1]:
		var bead := []
		for p: Vector2 in [Vector2(0.094, 0.168), Vector2(0.118, 0.155), Vector2(0.141, 0.139), Vector2(0.169, 0.114),
				Vector2(0.197, 0.087), Vector2(0.22, 0.069), Vector2(0.242, 0.056), Vector2(0.267, 0.047), Vector2(0.3, 0.04)]:
			bead.append(Vector3(side * 0.028, p.y, p.x))
		k.tube(bead, [0.001, 0.003, 0.003, 0.003, 0.003, 0.003, 0.003, 0.0025, 0.0004], at, P.m(k, &"painted_wood"), false, 0, 7)
	var shoe := at * Kit.put(0, 0, 0.334)
	k.lathe([[0, 0], [0.014, 0], [0.015, 0.002], [0.015, 0.005], [0.013, 0.007], [0.006, 0.007],
			[0.006, 0.014], [0.014, 0.014], [0.016, 0.016], [0.016, 0.019]], shoe, P.brass(k), 0.0, 18)
	k.lathe([[0.006, 0.009], [0.009, 0.009], [0.009, 0.013], [0.006, 0.013]], shoe, P.m(k, &"brass", Color("b89c75")), 0.0, 6)


const SIZE := {
	&"coffee_machine": Vector3(0.27, 0.33, 0.32),
	&"kettle": Vector3(0.21, 0.23, 0.21),
	&"toaster": Vector3(0.30, 0.19, 0.17),
	&"knife_block": Vector3(0.11, 0.24, 0.17),
	&"crock": Vector3(0.13, 0.36, 0.13),
	&"paper_roll": Vector3(0.13, 0.31, 0.13),
	&"dish_rack": Vector3(0.42, 0.26, 0.32),
	&"soap": Vector3(0.075, 0.20, 0.075),
	&"brush_cup": Vector3(0.08, 0.24, 0.08),
	&"trash_body": Vector3(0.29, 0.60, 0.29),
	&"trash_lid": Vector3(0.29, 0.026, 0.29),
	&"mill": Vector3(0.055, 0.20, 0.055),
	&"oil_bottle": Vector3(0.065, 0.27, 0.065),
	&"boards": Vector3(0.30, 0.42, 0.09),
	&"radio": Vector3(0.27, 0.17, 0.10),
	&"stool": Vector3(0.38, 0.72, 0.38),
	&"chair": Vector3(0.43, 0.88, 0.46),
	&"table": Vector3(0.92, 0.745, 0.92),
}

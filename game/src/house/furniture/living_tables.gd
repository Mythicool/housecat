class_name LivingTables
extends RefCounted
## Coffee table, side table, plant stand and lamps of the living room. `at` is the floor below the middle of a piece.

const COFFEE := Vector3(1.16, 0.415, 0.62)
const SIDE_H := 0.52
const SHADE := Color(0.95, 0.89, 0.77)


## Splayed legs with a turned shoulder at the apron and a small spun ferrule at the floor.
## Run the wood grain along the leg. Tube follows the axis, unlike a lathe's circular UVs.
static func _leg(k: LivingKit, foot: Vector3, top: Vector3, wood: Material, radius: float) -> void:
	var axis := (top - foot).normalized()
	var small := radius * 0.56
	var start := foot + axis * 0.002
	var collar := top - axis * 0.065
	k.tube([start + axis * 0.025, collar - axis * 0.025, collar - axis * 0.010, collar, collar + axis * 0.004, top + axis * 0.004],
		[small, radius * 0.90, radius * 0.97, radius * 0.85, radius, radius], Kit.HERE, wood, false, 0, 16)
	k.tube([start, start + axis * 0.003, start + axis * 0.025, start + axis * 0.027],
		[small * 0.86, small, small * 1.09, small * 1.02], Kit.HERE, "brass", false, 1, 16)
	k.quiet = true
	k.tube([collar - axis * 0.0018, collar + axis * 0.002], radius * 0.94, Kit.HERE, "brass", false, 1, 16)
	k.quiet = false


## Four oak boards, pegged breadboard ends and a slatted shelf where a cat can lie.
static func coffee(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("CoffeeTable")
	k.frame = at
	var oak := Mats.of("oak", Color(0.90, 0.84, 0.76))
	var s := COFFEE
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var end := 0.068
	# A dark tongue sits inside the tiny gaps between the boards, so sunlight cannot leak through.
	k.tint = Color(0.49, 0.40, 0.34)
	k.box(Vector3(s.x - 0.054, 0.021, s.z - 0.018), Vector3(0, s.y - 0.015, 0), oak)
	for i in 4:
		k.tint = Color.WHITE * rng.randf_range(0.90, 1.05)
		k.tint.a = 1.0
		k.box(Vector3(s.x - 2.0 * end - 0.0004, 0.030, s.z / 4.0 - 0.0005), Vector3(0, s.y - 0.015 + rng.randf_range(-0.0003, 0.0003), (i - 1.5) * s.z / 4.0), oak, 0.0022)
	k.tint = Color.WHITE
	for side: float in [-1.0, 1.0]:
		var x := side * (s.x * 0.5 - end * 0.5)
		var z := side * (s.z * 0.5 - 0.055)
		k.slab(Vector3(end, 0.030, s.z), 0.012, Vector3(x, s.y - 0.015, 0), oak, 0.003)
		k.box(Vector3(s.x - 0.172, 0.050, 0.024), Vector3(0, s.y - 0.055, z), oak)
		k.box(Vector3(0.024, 0.050, s.z - 0.136), Vector3(x - side * 0.041, s.y - 0.055, 0), oak)
		k.quiet = true
		k.tint = Color(0.58, 0.48, 0.40)
		for i in 4:
			k.cylinder(0.006, 0.0025, Vector3(x - side * 0.007, s.y - 0.002, (i - 1.5) * s.z / 4.0), oak, 0.0004)
		# Apron bead and flush plugs over the rail pins.
		k.box(Vector3(s.x - 0.183, 0.003, 0.003), Vector3(0, s.y - 0.069, z + side * 0.012), oak, 0.001)
		for sx: float in [-1.0, 1.0]:
			var pin := Vector3(sx * 0.457, s.y - 0.050, z + side * 0.012)
			k.rod(pin - Vector3.BACK * 0.0008, pin + Vector3.BACK * 0.0008, 0.0055, oak)
		k.tint = Color.WHITE
		k.quiet = false
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var top := Vector3(c.x * (s.x * 0.5 - 0.075), s.y - 0.030, c.y * (s.z * 0.5 - 0.055))
		_leg(k, Vector3(top.x + c.x * 0.035, 0.0, top.z + c.y * 0.018), top, oak, 0.027)
	# Slats sit on the inner shoulders of the rails, pegged through from above.
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(1.035, 0.020, 0.030), Vector3(0, 0.143, side * 0.256), oak, 0.003)
		k.box(Vector3(1.035, 0.011, 0.010), Vector3(0, 0.1585, side * 0.270), oak, 0.002)
	for i in 13:
		var x := (i - 6) * 0.0745
		k.tint = Color.WHITE.lerp(Color(0.83, 0.82, 0.80), rng.randf())
		k.box(Vector3(0.046, 0.011, s.z - 0.090), Vector3(x, 0.1585, 0), oak, 0.002)
		k.quiet = true
		k.tint = Color(0.59, 0.49, 0.41)
		for z: float in [-0.252, 0.252]:
			k.cylinder(0.0038, 0.0025, Vector3(x, 0.162, z), oak, 0.0004)
		k.quiet = false
	k.tint = Color.WHITE
	k.place(root)
	var gi := Mats.color("oak", Color(0.90, 0.84, 0.76))
	Kit.solid(root, Vector3(s.x, 0.030, s.z), at * Kit.put(0, s.y - 0.015, 0), &"wood", gi)
	Kit.solid(root, Vector3(0.95, 0.014, s.z - 0.09), at * Kit.put(0, 0.157, 0), &"wood")
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		Kit.solid(root, Vector3(0.040, s.y - 0.03, 0.040), at * Kit.put(c.x * (s.x * 0.5 - 0.058), (s.y - 0.03) * 0.5, c.y * (s.z * 0.5 - 0.046)), &"wood")


## A small round walnut table on three legs.
static func side(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("SideTable")
	k.frame = at
	var y := SIDE_H
	var walnut := Mats.of("walnut")
	# A straight-grained inset sits in the turned tray. The book and cocoa rest 3 mm below the lip.
	k.extrude(Kit.round_rect(0.412, 0.412, 0.2059, 16), 0.021, Kit.put(0, y - 0.0135, 0, 0, -90), walnut, 0.0008)
	k.lathe([[0.200, y - 0.0238], [0.205, y - 0.024], [0.219, y - 0.015], [0.222, y - 0.012], [0.222, y - 0.005], [0.219, y - 0.002], [0.216, y], [0.211, y], [0.206, y - 0.0025], [0.204, y - 0.0025], [0.204, y - 0.010]], Kit.HERE, walnut, 0.001, 64)
	k.quiet = true
	k.lathe([[0.221, y - 0.010], [0.2225, y - 0.010], [0.2225, y - 0.007], [0.221, y - 0.007]], Kit.HERE, "brass", 0.0004, 64)
	k.lathe([[0.193, y - 0.004], [0.193, y - 0.0026], [0.191, y - 0.0026], [0.191, y - 0.004]], Kit.HERE, "brass", 0.0003, 64)
	k.quiet = false
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var radial := Vector3(cos(a), 0, sin(a))
		_leg(k, radial * 0.195, radial * 0.125 + Vector3.UP * (y - 0.022), walnut, 0.021)
	k.lathe([[0.0, y - 0.050], [0.146, y - 0.050], [0.153, y - 0.045], [0.153, y - 0.041], [0.150, y - 0.039], [0.150, y - 0.030], [0.158, y - 0.022]], Kit.HERE, walnut, 0.001, 48)
	k.place(root)
	Kit.solid(root, Vector3(0.38, 0.026, 0.38), at * Kit.put(0, y - 0.014, 0), &"wood", Mats.color("walnut"))


## Three legs of birch that carry a plant pot. Returns the height of the ring.
static func stand(root: Node3D, at: Transform3D, h := 0.46, r := 0.125) -> float:
	var k := LivingKit.start("PlantStand")
	k.frame = at
	var wood := Mats.of("birch", Color(0.92, 0.84, 0.74))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.box(Vector3(0.022, h + 0.09, 0.030), Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * (r + 0.012), (h + 0.09) * 0.5, sin(a) * (r + 0.012))), wood, 0.004)
	for a: float in [45.0, -45.0]: k.box(Vector3(r * 2.0 + 0.004, 0.026, 0.020), Kit.put(0, h - 0.013 - (0.0 if a > 0.0 else 0.0262), 0, a), wood, 0.002)
	k.place(root)
	return h


# =====================================================================  lamps
## Brass, with a linen shade 1.6 m high. Id for the light module: floor_lamp.
static func floor_lamp(root: Node3D, at: Transform3D) -> void:
	var n := Node3D.new()
	n.name = "FloorLamp"
	n.transform = at
	root.add_child(n)
	var k := Kit.new()
	var brass := Mats.of("brass", Color(0.92, 0.88, 0.80))
	var cord := Mats.of("cotton", Color(0.30, 0.22, 0.16))
	_floor_base(k, brass, cord)
	k.tube([Vector3.UP * 0.041, Vector3.UP * 1.40], 0.0098, Kit.HERE, brass, false, 0, 16)
	for y: float in [0.50, 0.98]:
		k.lathe([[0.0096, -0.013], [0.0125, -0.011], [0.0125, -0.009], [0.011, -0.008],
			[0.0135, -0.006], [0.0135, 0.006], [0.011, 0.008], [0.0125, 0.009],
			[0.0125, 0.011], [0.0096, 0.013]], Vector3.UP * y, brass, 0, 16)
	_socket(k, brass, 1.420, 0.024, 1.467)
	_shade(k, [[0.225, 1.335], [0.175, 1.605]], brass, 1.420, 0.024)
	k.sphere(0.029, Vector3(0, 1.490, 0), Fixtures.glow_mat(Color(1.0, 0.90, 0.76)), 20)
	# The pull hangs from the switch housing. A fine wire joins the beads.
	k.tube([Vector3(0.019, 1.411, 0.004), Vector3(0.044, 1.411, 0.009),
		Vector3(0.050, 1.406, 0.010), Vector3(0.050, 1.400, 0.010)],
		[0.005, 0.004, 0.0035, 0.0035], Kit.HERE, brass, false, 0, 8)
	k.lathe([[0, -0.003], [0.0045, -0.003], [0.0045, 0.001], [0.003, 0.002]],
		Vector3(0.050, 1.400, 0.010), brass, 0, 10)
	k.rod(Vector3(0.050, 1.400, 0.010), Vector3(0.050, 1.235, 0.010), 0.00065, brass, 0)
	for i in 26: k.sphere(0.0019, Vector3(0.050, 1.400 - i * 0.0062, 0.010), brass, 6)
	k.lathe([[0, -0.009], [0.004, -0.008], [0.006, -0.005], [0.006, -0.002],
		[0.003, 0.006], [0.0037, 0.008], [0.0037, 0.010], [0, 0.010]],
		Vector3(0.050, 1.232, 0.010), brass, 0, 12)
	k.tube([Vector3(0, 0.010, 0.12), Vector3(0.02, 0.004, 0.18), Vector3(0.10, 0.0032, 0.26), Vector3(0.05, 0.0032, 0.40), Vector3(-0.12, 0.0032, 0.52)], 0.0030, Kit.HERE, cord, true, 1, 6)
	k.build(n, "Body")
	Kit.solid(root, Vector3(0.20, 0.022, 0.20), at * Kit.put(0, 0.011, 0), &"metal")
	Kit.solid(root, Vector3(0.024, 1.40, 0.024), at * Kit.put(0, 0.70, 0), &"metal")
	World.light.add_lamp(&"floor_lamp", n, Color(1.0, 0.86, 0.68), 0.80, 6.0, Vector3(0, 1.49, 0))
	LivingShade.soften(&"floor_lamp", 57.0, 125.0)


## A spun cover folds over the dark weight. A turned shoe takes the upright.
static func _floor_base(k: Kit, brass: Material, cord: Material) -> void:
	k.tint = Color(0.44, 0.38, 0.34)
	k.lathe([[0, 0], [0.129, 0], [0.133, 0.001], [0.133, 0.005]], Kit.HERE, brass, 0, 48)
	k.tint = Color.WHITE
	k.lathe([[0.131, 0.003], [0.136, 0.003], [0.138, 0.005], [0.138, 0.009],
		[0.136, 0.010], [0.132, 0.010], [0.130, 0.012], [0.130, 0.014],
		[0.127, 0.016], [0.122, 0.017], [0.105, 0.018], [0.103, 0.018],
		[0.101, 0.017], [0.099, 0.017], [0.097, 0.019], [0.093, 0.0195],
		[0.048, 0.022], [0.040, 0.023], [0.033, 0.027], [0.028, 0.029]], Kit.HERE, brass, 0, 48)
	k.lathe([[0.034, 0.026], [0.034, 0.029], [0.032, 0.031], [0.024, 0.032],
		[0.020, 0.035], [0.016, 0.040], [0.014, 0.046], [0.014, 0.052],
		[0.015, 0.054], [0.015, 0.056], [0.013, 0.058], [0.0094, 0.058]], Kit.HERE, brass, 0, 24)
	# Strain relief where the fabric cord comes through the rolled edge.
	k.lathe([[0.0056, 0], [0.0062, 0.004], [0.0062, 0.007], [0.0051, 0.008],
		[0.0046, 0.013], [0.0025, 0.014]], Kit.put(0.0027, 0.0084, 0.133, 11, 95), cord, 0, 12)


## Glazed clay with a linen shade, for a cabinet. Id: table_lamp. `at` is the place it stands on.
static func table_lamp(root: Node3D, at: Transform3D) -> void:
	var n := Node3D.new()
	n.name = "TableLamp"
	n.transform = at
	root.add_child(n)
	var k := Kit.new()
	var clay := Mats.of("glazed_ceramic", Color(0.36, 0.47, 0.46))
	var brass := Mats.of("brass")
	# The foot is turned back under the pot. Long smooth shoulders keep the
	# reflection of the window continuous across the celadon glaze.
	k.tint = Color(0.66, 0.70, 0.65)
	k.lathe([[0, 0.003], [0.042, 0.003], [0.044, 0], [0.050, 0], [0.052, 0.002],
		[0.052, 0.006], [0.050, 0.008]], Kit.HERE, clay, 0, 40)
	k.tint = Color.WHITE
	k.lathe([[0.048, 0.007], [0.053, 0.008], [0.058, 0.013], [0.064, 0.022],
		[0.071, 0.036], [0.077, 0.053], [0.082, 0.073], [0.085, 0.093],
		[0.086, 0.110], [0.0855, 0.125], [0.0835, 0.142], [0.0795, 0.159],
		[0.073, 0.174], [0.0635, 0.189], [0.051, 0.203], [0.037, 0.214],
		[0.027, 0.222], [0.021, 0.230], [0.018, 0.238], [0.0175, 0.246],
		[0.0182, 0.250], [0.021, 0.252], [0.022, 0.254], [0.022, 0.257],
		[0.020, 0.259], [0, 0.259]], Kit.HERE, clay, 0, 48)
	# A pair of narrow slip lines below the shoulder.
	k.tint = Color(0.62, 0.73, 0.76)
	k.lathe([[0.0794, 0.160], [0.0785, 0.162]], Kit.HERE, clay, 0, 48)
	k.lathe([[0.0776, 0.164], [0.0772, 0.165]], Kit.HERE, clay, 0, 48)
	# A deeper wash of teal over the shoulder keeps the glaze visible directly
	# under the bulb. Fade it out again where the neck turns away from the light.
	var pot: Kit.Buf = k._bufs[clay]
	for i in pot.v.size():
		var y := pot.v[i].y
		if y <= 0.145 or y >= 0.252: continue
		var wash := smoothstep(0.145, 0.210, y) * (1.0 - smoothstep(0.228, 0.252, y))
		pot.c[i] *= Color.WHITE.lerp(Color(0.27, 0.36, 0.39), wash)
	k.tint = Color.WHITE
	k.lathe([[0.018, 0.258], [0.018, 0.261], [0.016, 0.263], [0.010, 0.264],
		[0.008, 0.267], [0.008, 0.270], [0.005, 0.270]], Kit.HERE, brass, 0, 20)
	k.rod(Vector3(0, 0.266, 0), Vector3(0, 0.315, 0), 0.0055, brass, 0)
	_socket(k, brass, 0.316, 0.015, 0.339)
	_shade(k, [[0.150, 0.262], [0.105, 0.462]], brass, 0.316, 0.015)
	k.sphere(0.026, Vector3(0, 0.362, 0), Fixtures.glow_mat(Color(1.0, 0.90, 0.76)), 20)
	k.build(n, "Body")
	Kit.solid(root, Vector3(0.12, 0.24, 0.12), at * Kit.put(0, 0.12, 0), &"ceramic")
	World.light.add_lamp(&"table_lamp", n, Color(1.0, 0.86, 0.68), 0.55, 4.5, Vector3(0, 0.365, 0))
	LivingShade.soften(&"table_lamp", 47.0, 124.0)


## The retaining ring supports the spokes. A darker neck meets the bulb.
static func _socket(k: Kit, brass: Material, y: float, r: float, neck: float) -> void:
	k.lathe([[0.35 * r, -r], [0.55 * r, -r], [0.77 * r, -0.90 * r],
		[0.94 * r, -0.64 * r], [0.94 * r, -0.24 * r], [r, -0.18 * r],
		[r, 0.16 * r], [0.88 * r, 0.22 * r], [0.88 * r, 0.72 * r],
		[0.78 * r, 0.82 * r], [0.78 * r, 0.94 * r], [0, 0.94 * r]],
		Vector3.UP * y, brass, 0, 20)
	k.tint = Color(0.58, 0.50, 0.42)
	k.lathe([[0.72 * r, 0.91 * r], [0.72 * r, 1.05 * r], [0.65 * r, 1.10 * r],
		[0.65 * r, neck - y - 0.003], [0.70 * r, neck - y - 0.002],
		[0.70 * r, neck - y], [0, neck - y]], Vector3.UP * y, brass, 0, 16)
	k.tint = Color.WHITE


## outer: lower and upper edge of the cloth [radius, height]
static func _shade(k: Kit, outer: Array, brass: Material, hub_y: float, hub_r: float, cloth: ShaderMaterial = null) -> void:
	if cloth == null: cloth = Fixtures.shade_mat(SHADE) as ShaderMaterial
	cloth.set_shader_parameter("linen_bounds", Vector2(outer[0][1], outer[1][1]))
	k.lathe(outer, Kit.HERE, cloth, 0.0, 48)
	k.lathe([[outer[1][0] - 0.001, outer[1][1]], [outer[0][0] - 0.001, outer[0][1]]], Kit.HERE, cloth, 0.0, 48)
	var tape := Mats.of("cotton", Color(0.90, 0.84, 0.72))
	for e: Array in outer:
		var r := float(e[0])
		k.lathe([[r - 0.0035, -0.003], [r - 0.0025, -0.004], [r + 0.001, -0.004],
			[r + 0.0022, -0.003], [r + 0.0022, 0.003], [r + 0.001, 0.004],
			[r - 0.0025, 0.004], [r - 0.0035, 0.003], [r - 0.0035, -0.003]],
			Vector3.UP * float(e[1]), tape, 0, 48)
		k.tint = Color(0.65, 0.58, 0.48)
		k.lathe([[r + 0.0025, -0.0007], [r + 0.0025, 0.0007]], Vector3.UP * float(e[1]), tape, 0, 48)
		k.tint = Color.WHITE
	# Six stays between the hoops. The cover overlaps along the first stay.
	# Their angle around +X matches the shadow in the linen material.
	for i in 6:
		var a := PI / 6.0 + i * TAU / 6.0
		var radial := Vector3(cos(a), 0, sin(a))
		var low := radial * (float(outer[0][0]) - 0.0024) + Vector3.UP * float(outer[0][1])
		var high := radial * (float(outer[1][0]) - 0.0024) + Vector3.UP * float(outer[1][1])
		k.rod(low, high, 0.0011, brass, 0)
		if i % 2 == 0:
			var hub := radial * (hub_r - 0.001) + Vector3.UP * hub_y
			k.tube([hub, hub + radial * 0.013, low - radial * 0.014, low], 0.0015, Kit.HERE, brass, false, 0, 6)
		if i == 0:
			var edge := radial.cross(Vector3.UP) * 0.0025
			var start := low + radial * 0.003
			var end := high + radial * 0.003
			k.quad(start - edge, start + edge, end + edge, end - edge, tape)

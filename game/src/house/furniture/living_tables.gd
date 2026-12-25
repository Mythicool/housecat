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
	k.lathe([[0.0, 0.0], [0.135, 0.0], [0.138, 0.006], [0.132, 0.014], [0.040, 0.021], [0.014, 0.034], [0.0105, 0.050]], Kit.HERE, brass, 0.002, 56)
	k.rod(Vector3(0, 0.04, 0), Vector3(0, 1.40, 0), 0.0098, brass, 0)
	for y: float in [0.50, 0.98]: k.lathe([[0.0098, y - 0.012], [0.0135, y - 0.010], [0.0135, y + 0.010], [0.0098, y + 0.012]], Kit.HERE, brass, 0.001)
	k.lathe([[0.0098, 1.395], [0.024, 1.400], [0.024, 1.445], [0.018, 1.450], [0.0, 1.450]], Kit.HERE, brass, 0.0015)
	_shade(k, [[0.225, 1.335], [0.175, 1.605]])
	for i in 3:                                       # the wires that carry the shade
		var a := TAU * i / 3.0
		k.rod(Vector3(cos(a) * 0.014, 1.447, sin(a) * 0.014), Vector3(cos(a) * 0.196, 1.488, sin(a) * 0.196), 0.0014, brass, 0)
	k.sphere(0.029, Vector3(0, 1.490, 0), Fixtures.glow_mat(Color(1.0, 0.90, 0.76)), 14)
	# pull chain with a small ball: a cat cannot leave it alone
	for i in 26: k.sphere(0.0019, Vector3(0.050, 1.400 - i * 0.0062, 0.010), brass, 6)
	k.sphere(Vector3(0.0058, 0.0085, 0.0058), Vector3(0.050, 1.232, 0.010), brass, 10)
	k.tube([Vector3(0, 0.010, 0.12), Vector3(0.02, 0.004, 0.18), Vector3(0.10, 0.0032, 0.26), Vector3(0.05, 0.0032, 0.40), Vector3(-0.12, 0.0032, 0.52)], 0.0030, Kit.HERE, Mats.of("cotton", Color(0.30, 0.22, 0.16)), true, 1, 6)
	k.build(n, "Body")
	Kit.solid(root, Vector3(0.20, 0.022, 0.20), at * Kit.put(0, 0.011, 0), &"metal")
	Kit.solid(root, Vector3(0.024, 1.40, 0.024), at * Kit.put(0, 0.70, 0), &"metal")
	World.light.add_lamp(&"floor_lamp", n, Color(1.0, 0.86, 0.68), 0.80, 6.0, Vector3(0, 1.49, 0))
	LivingShade.soften(&"floor_lamp", 57.0, 125.0)


## Glazed clay with a linen shade, for a cabinet. Id: table_lamp. `at` is the place it stands on.
static func table_lamp(root: Node3D, at: Transform3D) -> void:
	var n := Node3D.new()
	n.name = "TableLamp"
	n.transform = at
	root.add_child(n)
	var k := Kit.new()
	var clay := Mats.of("glazed_ceramic", Color(0.36, 0.47, 0.46))
	k.lathe([[0.0, 0.0], [0.050, 0.0], [0.052, 0.006], [0.074, 0.050], [0.086, 0.105], [0.080, 0.160], [0.050, 0.205], [0.021, 0.228], [0.017, 0.250], [0.022, 0.258], [0.0, 0.260]], Kit.HERE, clay, 0.003, 48)
	k.rod(Vector3(0, 0.255, 0), Vector3(0, 0.325, 0), 0.0055, "brass")
	k.cylinder(0.015, 0.038, Vector3(0, 0.300, 0), "brass")
	_shade(k, [[0.150, 0.262], [0.105, 0.462]])
	k.sphere(0.026, Vector3(0, 0.362, 0), Fixtures.glow_mat(Color(1.0, 0.90, 0.76)), 12)
	k.build(n, "Body")
	Kit.solid(root, Vector3(0.12, 0.24, 0.12), at * Kit.put(0, 0.12, 0), &"ceramic")
	World.light.add_lamp(&"table_lamp", n, Color(1.0, 0.86, 0.68), 0.55, 4.5, Vector3(0, 0.365, 0))
	LivingShade.soften(&"table_lamp", 47.0, 124.0)


## outer: lower and upper edge of the cloth [radius, height]
static func _shade(k: Kit, outer: Array) -> void:
	var cloth := Fixtures.shade_mat(SHADE)
	k.lathe(outer, Kit.HERE, cloth, 0.0, 48)
	k.lathe([[outer[1][0] - 0.001, outer[1][1]], [outer[0][0] - 0.001, outer[0][1]]], Kit.HERE, cloth, 0.0, 48)
	var tape := Mats.of("cotton", Color(0.90, 0.84, 0.72))
	for e: Array in outer: k.lathe([[e[0] - 0.0035, e[1] - 0.004], [e[0] + 0.0022, e[1] - 0.004], [e[0] + 0.0022, e[1] + 0.004], [e[0] - 0.0035, e[1] + 0.004], [e[0] - 0.0035, e[1] - 0.004]], Kit.HERE, tape, 0.001, 48)

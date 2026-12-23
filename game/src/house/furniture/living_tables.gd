class_name LivingTables
extends RefCounted
## Coffee table, side table, plant stand and lamps of the living room. `at` is the floor below the middle of a piece.

const COFFEE := Vector3(1.16, 0.415, 0.62)
const SIDE_H := 0.52
const SHADE := Color(0.95, 0.89, 0.77)


## Oak, three planks wide, with a lower shelf of slats where a cat can lie.
static func coffee(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("CoffeeTable")
	k.frame = at
	var oak := Mats.of("oak", Color(0.90, 0.84, 0.76))
	var s := COFFEE
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 4:
		k.tint = Color.WHITE * rng.randf_range(0.90, 1.05)
		k.tint.a = 1.0
		k.box(Vector3(s.x, 0.030, s.z / 4.0 - 0.0012), Vector3(rng.randf_range(-0.0006, 0.0006), s.y - 0.015 + rng.randf_range(-0.0004, 0.0004), (i - 1.5) * s.z / 4.0), oak, 0.0035)
	k.tint = Color.WHITE
	for z: float in [-1.0, 1.0]: k.box(Vector3(s.x - 0.20, 0.050, 0.020), Vector3(0, s.y - 0.055, z * (s.z * 0.5 - 0.055)), oak)
	for x: float in [-1.0, 1.0]: k.box(Vector3(0.020, 0.050, s.z - 0.17), Vector3(x * (s.x * 0.5 - 0.085), s.y - 0.055, 0), oak)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var top := Vector3(c.x * (s.x * 0.5 - 0.075), s.y - 0.030, c.y * (s.z * 0.5 - 0.055))
		k.tube([top, Vector3(top.x + c.x * 0.035, 0.0, top.z + c.y * 0.018)], [0.024, 0.0145], Kit.HERE, oak, false, 1, 20)
	# lower shelf: two rails and nine slats with gaps
	for z: float in [-1.0, 1.0]: k.rod(Vector3(-s.x * 0.5 + 0.055, 0.145, z * (s.z * 0.5 - 0.043)), Vector3(s.x * 0.5 - 0.055, 0.145, z * (s.z * 0.5 - 0.043)), 0.009, oak)
	for i in 13: k.box(Vector3(0.046, 0.011, s.z - 0.090), Vector3((i - 6) * 0.0745, 0.1585, 0), oak, 0.002)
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
	k.lathe([[0.0, y - 0.024], [0.205, y - 0.024], [0.222, y - 0.012], [0.222, y - 0.004], [0.216, y], [0.206, y - 0.0025], [0.0, y - 0.003]], Kit.HERE, "walnut", 0.0015, 56)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		k.tube([Vector3(cos(a) * 0.125, y - 0.022, sin(a) * 0.125), Vector3(cos(a) * 0.195, 0.0, sin(a) * 0.195)], [0.0165, 0.0095], Kit.HERE, "walnut", false, 1, 16)
	k.lathe([[0.0, y - 0.050], [0.14, y - 0.050], [0.15, y - 0.045], [0.15, y - 0.022]], Kit.HERE, "walnut", 0.002, 40)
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

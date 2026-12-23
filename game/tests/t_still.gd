extends Bench
## A corner with furniture made of Kit parts: sofa, blanket, cushions, rug, table, lamp, books, mug, plant, basket. It shows how the tools are used, and whether cloth, wood, clay and glass
## look right in the light of the house.   tools/gd.sh 90 -- --auto=t_still --mods=core,gen,house   --hours=10,21
func go() -> void:
	furnish(World.house)
	World.light.refresh()
	for h in World.arg("hours", "10,21").split(","): await shoot(self, float(h))
	expect(true, "sheets are in " + dir)


static func shoot(t: Bench, hour: float, width := 960) -> void:
	World.clock.set_time(hour)
	await World.light.settle()
	await t.sheet("still_%s" % str(hour).replace(".", "_"), [[Vector3(-3.3, 0.55, 0.9), Vector3(-5.0, 0.38, 3.2), 55.0], [Vector3(-3.7, 0.30, 2.6), Vector3(-4.4, 0.32, 3.6), 45.0],
		[Vector3(-5.0, 0.42, 2.15), Vector3(-6.3, 0.42, 2.65), 45.0], [Vector3(-3.4, 0.35, 3.1), Vector3(-4.0, 0.50, 4.1), 42.0]], 2, width, 45)


static func furnish(root: Node3D) -> void:
	sofa(root, Kit.put(-4.9, 0, 3.75))
	rug(root, Kit.put(-4.5, 0, 2.0, 4))
	table(root, Kit.put(-3.45, 0, 4.0))
	basket(root, Kit.put(-3.35, 0, 2.95))
	night_stand(root, Kit.put(-6.3, 0, 2.6, -90))


## The example at the top of kit.gd, word for word.
static func night_stand(root: Node3D, at: Transform3D) -> void:
	var k := Kit.new()
	k.frame = at                                                                       # everything is built around this place
	k.slab(Vector3(0.46, 0.024, 0.38), 0.02, Vector3(0, 0.50, 0), "oak")               # top with round corners
	k.box(Vector3(0.40, 0.16, 0.32), Vector3(0, 0.41, 0), "oak")                       # body
	k.box(Vector3(0.36, 0.12, 0.016), Vector3(0, 0.41, -0.163), "oak")                 # front of the drawer
	k.sphere(0.012, Vector3(0, 0.41, -0.182), "brass")
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:  # legs, thinner at the foot
		k.tube([Vector3(c.x * 0.17, 0.34, c.y * 0.13), Vector3(c.x * 0.20, 0, c.y * 0.15)], [0.016, 0.010], Kit.HERE, "oak")
	k.build(root, "NightStand")                                                        # one mesh, one surface per material
	Kit.solid(root, Vector3(0.46, 0.18, 0.38), at * Kit.put(0, 0.42, 0), &"wood", Mats.color("oak"))
	var lamp := Node3D.new()
	lamp.transform = at * Kit.put(0.08, 0.512, 0.06)
	root.add_child(lamp)
	var l := Kit.new()
	l.lathe([[0, 0], [0.05, 0], [0.052, 0.008], [0.012, 0.02], [0.009, 0.17], [0, 0.17]], Kit.HERE, "brass")   # profile [radius, height], from the bottom to the top
	for shade: Array in [[[0.10, 0.15], [0.065, 0.29]], [[0.064, 0.29], [0.099, 0.15]]]: l.lathe(shade, Kit.HERE, Fixtures.shade_mat(Color(0.95, 0.89, 0.77)))   # outside, inside
	l.build(lamp, "Lamp")
	World.light.add_lamp(&"night_stand", lamp, Color(1.0, 0.88, 0.72), 0.45, 4.0, Vector3(0, 0.21, 0))         # colour, 1 = a 60 watt bulb, reach, place of the bulb
	World.light.switch(&"night_stand", true)


## Moss green velvet, 1.9 m wide. It looks towards -z.
static func sofa(root: Node3D, at: Transform3D) -> void:
	var k := Kit.new()
	k.frame = at
	var velvet := Mats.of("velvet", Color(0.62, 0.68, 0.36))
	var w := 1.9
	k.box(Vector3(w - 0.3, 0.20, 0.74), Vector3(0, 0.22, 0.02), velvet, 0.02)
	for s: float in [-1.0, 1.0]:
		# rolled arm: an outline that is pushed from the front to the back
		var arm := []
		for i in 13:
			var a := PI * (1.12 - 1.24 * i / 12.0)
			arm.append(Vector2(0.105 * cos(a), 0.50 + 0.095 * sin(a)))
		k.extrude([[0.085, 0.12]] + [[0.085, 0.42]] + _back(arm) + [[-0.085, 0.42], [-0.085, 0.12]], 0.82, Vector3(s * (w * 0.5 - 0.10), 0, 0.02), velvet, 0.012)
		k.pillow(Vector3(w * 0.5 - 0.11, 0.17, 0.66), Kit.put(s * (w * 0.25 - 0.05), 0.395, -0.05), velvet, 0.005, 0.10)
		k.pillow(Vector3(w * 0.5 - 0.12, 0.20, 0.50), Kit.put(s * (w * 0.25 - 0.05), 0.68, 0.27, 0, 78), velvet, 0.005, 0.09)
		for z: float in [-0.32, 0.36]: k.lathe([[0.0, 0.0], [0.016, 0.0], [0.019, 0.01], [0.028, 0.12], [0.0, 0.12]], Vector3(s * (w * 0.5 - 0.12), 0, z), "walnut")
	k.slab(Vector3(w - 0.06, 0.16, 0.76), 0.07, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-80.0)), Vector3(0, 0.55, 0.42)), velvet, 0.05)
	# loose cushions
	k.pillow(Vector3(0.44, 0.17, 0.44), Kit.put(-0.52, 0.66, 0.10, 12, 68, 4), Mats.of("linen", Color(0.93, 0.86, 0.72)), 0.004)
	k.pillow(Vector3(0.40, 0.16, 0.40), Kit.put(0.50, 0.65, 0.08, -18, 66, -3), Mats.of("corduroy", Color(0.80, 0.47, 0.27)), 0.0)
	# a knitted blanket over the right arm
	var fold := FastNoiseLite.new()
	fold.frequency = 2.2
	var cloth := func(u: float, v: float) -> Vector3:
		var s := (v - 0.45) * 0.95                              # way over the arm, 0 on top
		var a := clampf(s / 0.125, -PI * 0.5, PI * 0.5)
		var x := 0.125 * sin(a)
		var y := 0.50 + 0.125 * cos(a) - maxf(absf(s) - 0.125 * PI * 0.5, 0.0)
		var hang := clampf((absf(s) - 0.12) * 4.0, 0.0, 1.0)
		var wave := hang * 0.022 * sin(u * 17.0 + 2.0 * fold.get_noise_2d(u * 2.0, s))
		return Vector3(w * 0.5 - 0.10 + x + signf(s) * (0.012 + wave), y, 0.18 - u * 0.44 + 0.03 * fold.get_noise_2d(s * 2.0, u))
	k.sheet(46, 40, cloth, Kit.HERE, Mats.of("knit", Color(1.0, 0.98, 0.93), 2.4), Vector2(0.44, 0.95), 0.012)
	k.build(root, "Sofa")
	var gi := Mats.color("velvet", Color(0.62, 0.68, 0.36))
	Kit.solid(root, Vector3(w - 0.3, 0.34, 0.74), at * Vector3(0, 0.30, 0.0), &"fabric", gi)
	Kit.solid(root, Vector3(w, 0.60, 0.18), at * Vector3(0, 0.55, 0.42), &"fabric", gi)
	for s: float in [-1.0, 1.0]: Kit.solid(root, Vector3(0.20, 0.48, 0.82), at * Vector3(s * (w * 0.5 - 0.1), 0.36, 0.02), &"fabric", gi)


static func _back(list: Array) -> Array:
	var r := list.duplicate()
	r.reverse()
	return r


static func rug(root: Node3D, at: Transform3D) -> void:
	var k := Kit.new()
	k.frame = at
	var wool := Mats.of("carpet", Color(0.97, 0.95, 0.90))
	k.slab(Vector3(2.3, 0.016, 1.5), 0.02, Vector3(0, 0.008, 0), wool, 0.006)
	k.build(root, "Rug")
	Kit.solid(root, Vector3(2.3, 0.016, 1.5), at * Kit.put(0, 0.008, 0), &"carpet", Mats.color("carpet", Color(0.97, 0.95, 0.90)))


static func table(root: Node3D, at: Transform3D) -> void:
	var k := Kit.new()
	k.frame = at
	k.lathe([[0.0, 0.50], [0.235, 0.50], [0.25, 0.508], [0.25, 0.518], [0.243, 0.525], [0.0, 0.525]], Kit.HERE, "walnut")
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		k.tube([Vector3(cos(a) * 0.14, 0.50, sin(a) * 0.14), Vector3(cos(a) * 0.21, 0.0, sin(a) * 0.21)], [0.016, 0.010], Kit.HERE, "walnut")
	# books: one material, many colours
	var y := 0.525
	for b: Array in [[Color(0.45, 0.16, 0.13), 0.031, 8.0], [Color(0.14, 0.24, 0.30), 0.022, -6.0], [Color(0.78, 0.66, 0.42), 0.027, 15.0]]:
		k.tint = b[0]
		for s: float in [-1.0, 1.0]: k.box(Vector3(0.152, 0.003, 0.215), Kit.put(-0.09, y + b[1] * 0.5 + s * (b[1] * 0.5 - 0.0015), 0.03, b[2]), "linen", 0.001)
		k.box(Vector3(0.004, b[1], 0.215), Kit.put(-0.09, y + b[1] * 0.5, 0.03, b[2]) * Kit.put(-0.076, 0, 0), "linen", 0.0015)
		k.tint = Color.WHITE
		k.box(Vector3(0.145, b[1] - 0.007, 0.206), Kit.put(-0.088, y + b[1] * 0.5, 0.03, b[2]), "paper", 0.0005)
		y += b[1]
	# mug with coffee
	var mug := Mats.of("glazed_ceramic", Color(0.62, 0.74, 0.78))
	k.frame = at * Kit.put(0.10, 0.525, -0.13, 200)
	k.lathe([[0.0, 0.0], [0.034, 0.0], [0.040, 0.006], [0.041, 0.088], [0.0385, 0.091], [0.036, 0.088], [0.035, 0.010], [0.0, 0.008]], Kit.HERE, mug)
	k.tube([Vector3(0.038, 0.074, 0), Vector3(0.062, 0.076, 0), Vector3(0.070, 0.050, 0), Vector3(0.060, 0.026, 0), Vector3(0.038, 0.020, 0)], 0.0052, Kit.HERE, mug, true, 0)
	k.lathe([[0.0, 0.070], [0.0355, 0.070]], Kit.HERE, Mats.plain(Color(0.16, 0.08, 0.04), 0.08))
	# a glass of water
	k.frame = at * Kit.put(-0.04, 0.525, -0.17)
	k.lathe([[0.0, 0.0], [0.030, 0.0], [0.034, 0.11], [0.0325, 0.11], [0.029, 0.008], [0.0, 0.008]], Kit.HERE, "glass", 0.0008, 32)
	k.build(root, "Table")
	Kit.solid(root, Vector3(0.44, 0.03, 0.44), at * Vector3(0, 0.51, 0), &"wood", Mats.color("walnut"))
	# the lamp is an own node, because its shade shines
	var n := Node3D.new()
	n.name = "TableLamp"
	n.transform = at * Kit.put(0.10, 0.525, 0.10)
	root.add_child(n)
	k = Kit.new()
	k.lathe([[0.0, 0.0], [0.062, 0.0], [0.064, 0.008], [0.050, 0.014], [0.014, 0.022], [0.011, 0.040], [0.030, 0.075], [0.052, 0.120], [0.050, 0.160], [0.026, 0.205], [0.011, 0.230], [0.010, 0.262], [0.0, 0.262]], Kit.HERE, Mats.of("glazed_ceramic", Color(0.30, 0.42, 0.40)), 0.002)
	k.rod(Vector3(0, 0.26, 0), Vector3(0, 0.40, 0), 0.0045, "brass")
	var shade := Fixtures.shade_mat(Color(0.95, 0.89, 0.77))
	k.lathe([[0.150, 0.275], [0.105, 0.465]], Kit.HERE, shade, 0.0, 48)
	k.lathe([[0.104, 0.465], [0.149, 0.275]], Kit.HERE, shade, 0.0, 48)
	k.sphere(0.026, Vector3(0, 0.35, 0), Fixtures.glow_mat(Color(1.0, 0.90, 0.76)), 12)
	k.build(n, "Body")
	World.light.add_lamp(&"still", n, Color(1.0, 0.88, 0.72), 0.55, 4.5, Vector3(0, 0.36, 0))
	World.light.switch(&"still", true)


## A wicker basket with a plant in it.
static func basket(root: Node3D, at: Transform3D) -> void:
	var k := Kit.new()
	k.frame = at
	k.lathe([[0.0, 0.0], [0.13, 0.0], [0.155, 0.05], [0.170, 0.16], [0.160, 0.25], [0.150, 0.25], [0.158, 0.16], [0.143, 0.05], [0.0, 0.02]], Kit.HERE, "wicker", 0.002, 48)
	for y: float in [0.25]: k.tube(_ring(0.156, y, 24), 0.009, Kit.HERE, "wicker", false, 0, 8)
	k.lathe([[0.0, 0.03], [0.095, 0.03], [0.125, 0.26], [0.134, 0.26], [0.136, 0.285], [0.122, 0.285], [0.118, 0.24], [0.0, 0.24]], Kit.HERE, "terracotta", 0.002, 40)
	k.lathe([[0.0, 0.262], [0.05, 0.264], [0.12, 0.255]], Kit.HERE, "soil")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 17:
		var yaw := i * 137.5 + rng.randf_range(-12, 12)
		var tall := rng.randf_range(0.22, 0.50)
		var lean := lerpf(0.75, 0.15, i / 16.0)
		var top := Vector3(0, 0.26 + tall, -tall * lean)
		k.frame = at * Kit.put(0, 0, 0, yaw)
		k.tube([Vector3(0, 0.25, -0.01), Vector3(0, 0.26 + tall * 0.6, -tall * lean * 0.35), top], [0.0030, 0.0022, 0.0016], Kit.HERE, Mats.plain(Color(0.33, 0.45, 0.18), 0.5), true, 0, 5)
		var size := rng.randf_range(0.10, 0.17)
		var droop := rng.randf_range(0.4, 0.9)
		var leaf := func(u: float, v: float) -> Vector3:
			var s := (u - 0.5) * 2.0
			var wide := size * 0.42 * pow(sin(PI * pow(1.0 - v, 0.72)), 0.8)
			return top + Vector3(s * wide, -absf(s) * wide * 0.25 * -1.0 + (1.0 - v) * size * 0.25 - droop * size * pow(1.0 - v, 2.0), -(1.0 - v) * size)
		k.sheet(6, 10, leaf, Kit.HERE, "leaf", Vector2(size * 0.8, size))
	k.build(root, "Basket")
	Kit.solid(root, Vector3(0.28, 0.28, 0.28), at * Vector3(0, 0.14, 0), &"wood", Mats.color("wicker"))


static func _ring(r: float, y: float, n: int) -> Array:
	var p := []
	for i in n + 1: p.append(Vector3(r * cos(TAU * i / n), y, r * sin(TAU * i / n)))
	return p

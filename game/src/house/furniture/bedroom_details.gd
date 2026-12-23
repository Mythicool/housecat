class_name BedroomDetails
extends RefCounted
## Mismatched bedside tables, the chair nobody sits on, and useful small climbing places.

const P := preload("res://src/house/furniture/bedroom_parts.gd")


static func bedsides(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.LEFT)
	P.shelf(root, k, Vector3(0.44, 0.028, 0.42), Kit.put(0, P.LEFT_TOP - 0.014, 0), &"oak")
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.16, 0.16]:
			P.leg(root, k, x, z, 0.532)
	P.shelf(root, k, Vector3(0.38, 0.018, 0.34), Kit.put(0, 0.175, 0), &"oak")
	P.block(root, k, Vector3(0.38, 0.14, 0.33), Kit.put(0, 0.46, 0), &"oak")
	k.box(Vector3(0.366, 0.124, 0.016), Vector3(0, 0.46, 0.174), P.m(k, &"oak"))
	P.pull(k, Vector3(0, 0.46, 0.184))
	k.build(root, "OakBedside")
	k = Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.RIGHT)
	P.shelf(root, k, Vector3(0.46, 0.026, 0.43), Kit.put(0, P.RIGHT_TOP - 0.013, 0), &"painted_wood", P.PAINT)
	P.shelf(root, k, Vector3(0.39, 0.020, 0.36), Kit.put(0, 0.235, 0), &"painted_wood", P.PAINT)
	for x: float in [-0.185, 0.185]:
		for z: float in [-0.165, 0.165]:
			P.leg(root, k, x, z, 0.489, &"birch")
	for z: float in [-0.185, 0.185]:
		P.block(root, k, Vector3(0.37, 0.046, 0.018), Kit.put(0, 0.46, z), &"painted_wood", P.PAINT)
	# Worn paint along the shelf edge lets the birch show through.
	for i: int in 5:
		k.box(Vector3(0.012 + i * 0.003, 0.002, 0.001), Vector3(-0.16 + i * 0.019, 0.505, 0.2155), P.m(k, &"birch"), 0.0003)
	k.build(root, "PaintedBedside")
	P.lamp(root, Kit.put(3.36, P.LEFT_TOP, -0.62), &"bed_left", true)
	P.lamp(root, Kit.put(6.05, P.RIGHT_TOP, -0.59), &"bed_right", false)


static func chair(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(5.94, 0, 4.03, -12)
	k.frame = f
	P.shelf(root, k, Vector3(0.46, 0.032, 0.45), Kit.put(0, 0.441, 0), &"walnut")
	for x: float in [-0.185, 0.185]:
		for z: float in [-0.17, 0.17]:
			P.leg(root, k, x, z, 0.425, &"walnut")
		P.block(root, k, Vector3(0.028, 0.51, 0.028), Kit.put(x, 0.685, 0.184), &"walnut")
		k.rod(Vector3(x, 0.18, -0.17), Vector3(x, 0.18, 0.17), 0.011, P.m(k, &"walnut"))
	for y: float in [0.69, 0.88]:
		P.block(root, k, Vector3(0.39, 0.060, 0.025), Kit.put(0, y, 0.184), &"walnut")
	# Jeans and a wool cardigan are continuous draped fabric, not floating flattened boxes.
	for i: int in 2:
		k.pillow(Vector3(0.36 - i * 0.025, 0.048, 0.33), Kit.put(0.014 * i, 0.481 + i * 0.040, -0.025, i * 11.0 - 7), P.m(k, &"cotton", P.BLUE if i == 0 else P.CREAM), 0.001, 0.018, 0.7)
	for leg: int in 2:
		k.sheet(16, 24, func(u: float, v: float) -> Vector3:
			return Vector3(-0.11 + leg * 0.19 + (u - 0.5) * 0.16, 0.484 - v * 0.31 + 0.008 * sin(u * TAU * 2.0), -0.233 - 0.026 * sin(v * PI) + 0.012 * sin(u * TAU * 2.0 + v * 4.0)), Kit.HERE, P.m(k, &"cotton", P.BLUE), Vector2(0.16, 0.32), 0.007)
	k.sheet(22, 32, func(u: float, v: float) -> Vector3:
		var s := v * 0.83 - 0.40
		var a := clampf(s / 0.065, 0.0, 1.0) * PI
		var hang := maxf(-s, s - 0.065)
		return Vector3((u - 0.5) * 0.39, 0.919 + 0.022 * sin(a) - hang, 0.184 - 0.025 * cos(a) + 0.012 * sin(u * TAU * 3.0) * smoothstep(0, 0.2, hang)), Kit.HERE, P.m(k, &"knit", P.WOOL), Vector2(0.40, 0.83), 0.008)
	k.build(root, "ChairAndAbandonedClothes")
	Kit.solid(root, Vector3(0.36, 0.12, 0.33), f * Kit.put(0, 0.50, -0.02), &"fabric", Mats.color(&"cotton", P.CREAM))
	root.set_meta("scratch", true)


static func rug(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(4.63, 0, 2.85)
	k.frame = f
	# Concentric braided cords keep a round outline and a little irregularity at paw height.
	k.cylinder(0.78, 0.009, Kit.HERE, P.m(k, &"sisal", P.CREAM), 0.001)
	for i: int in 24:
		var ring: Array[Vector3] = []
		var radius := 0.032 + i * 0.0318
		for j: int in 97:
			var a := j / 96.0 * TAU
			ring.append(Vector3(cos(a) * radius, 0.009 + 0.0012 * sin(a * 12.0 + i), sin(a) * radius))
		k.tube(ring, 0.004, Kit.HERE, P.m(k, &"sisal", P.CREAM if i % 7 > 1 else P.WOOL), false, 0, 5)
	k.build(root, "RoundBraidedRug")
	# Strips closely follow the circle, with no invisible square corners to trip on.
	for strip: int in 25:
		var x := (strip - 12) * 0.0624
		var edge := minf(absf(x) + 0.0312, 0.7799)
		var depth := 2.0 * sqrt(0.78 * 0.78 - edge * edge)
		var solid := Kit.solid(root, Vector3(0.0624, 0.012, depth), f * Kit.put(x, 0.006, 0), &"carpet", Mats.color(&"sisal", P.CREAM))
		solid.set_meta("scratch", true)


static func basket(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(6.08, 0, 3.15)
	k.frame = f
	k.lathe([[0, 0.012], [0.15, 0.012], [0.20, 0.43], [0.205, 0.445], [0.192, 0.445], [0.185, 0.43], [0.138, 0.023], [0, 0.023]], Kit.HERE, P.m(k, &"wicker"), 0.003, 40)
	Kit.solid(root, Vector3(0.28, 0.022, 0.28), f * Kit.put(0, 0.011, 0), &"wood", Mats.color(&"wicker"))
	# Short wall boxes form an open ring; the cat can actually get inside.
	for i: int in 16:
		var a := i * TAU / 16.0
		Kit.solid(root, Vector3(0.076, 0.42, 0.025), f * Kit.put(sin(a) * 0.18, 0.23, cos(a) * 0.18, rad_to_deg(a)), &"wood", Mats.color(&"wicker"))
	for side: float in [-1.0, 1.0]:
		k.tube([Vector3(side * 0.19, 0.37, -0.04), Vector3(side * 0.225, 0.42, -0.04), Vector3(side * 0.225, 0.42, 0.04), Vector3(side * 0.19, 0.37, 0.04)], 0.009, Kit.HERE, P.m(k, &"wicker"), true, 0, 8)
	# The liner folds over the rim but stops short of the floor, preserving the basket's silhouette.
	k.sheet(48, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var radius := 0.202 + 0.007 * sin(a * 13.0) + 0.006 * sin(v * PI)
		return Vector3(cos(a) * radius, 0.45 - v * 0.12 + 0.008 * sin(a * 5.0), sin(a) * radius), Kit.HERE, P.m(k, &"linen", P.CREAM), Vector2(1.28, 0.12), 0.002)
	k.build(root, "OpenLaundryBasket")
	root.set_meta("scratch", true)


static func walls(root: Node3D) -> void:
	var k := Kit.new()
	# The shelf is beyond the radiator, below neither window nor curtain rod.
	k.frame = Kit.put(6.47, 0, 3.71, -90)
	P.shelf(root, k, Vector3(0.78, 0.028, 0.25), Kit.put(0, P.SHELF_TOP - 0.014, 0), &"oak")
	for x: float in [-0.26, 0.26]:
		k.tube([Vector3(x, 1.274, -0.10), Vector3(x, 1.08, -0.10), Vector3(x, 1.274, 0.10)], 0.007, Kit.HERE, P.m(k, &"brass"), false, 1, 6)
	k.build(root, "SmallShelfAndBrackets")
	k = Kit.new()
	for f: Transform3D in [Kit.put(4.60, 2.31, 4.82), Kit.put(6.42, 2.31, 2.10, 90)]:
		k.frame = f
		var half := 0.99 if f.origin.x > 6.0 else 0.90
		k.rod(Vector3(-half, 0, 0), Vector3(half, 0, 0), 0.011, P.m(k, &"brass"))
		for side: float in [-1.0, 1.0]:
			k.sphere(0.025, Vector3(side * (half + 0.022), 0, 0), P.m(k, &"brass"), 14)
			k.rod(Vector3(side * (half - 0.08), 0, 0), Vector3(side * (half - 0.08), -0.045, 0.14 if f.origin.x < 6.0 else -0.14), 0.007, P.m(k, &"brass"))
			for i: int in 5:
				var ring: Array[Vector3] = []
				for j: int in 17:
					var a := TAU * j / 16.0
					ring.append(Vector3(side * (half - 0.13 - i * 0.026), sin(a) * 0.018 - 0.005, cos(a) * 0.018))
				k.tube(ring, 0.002, Kit.HERE, P.m(k, &"brass"), false, 0, 5)
	k.build(root, "WindowCurtainRods")
	_art(root)


static func _art(root: Node3D) -> void:
	var k := Kit.new()
	for i: int in 2:
		k.frame = Kit.put(4.25 + i * 0.78, 1.65 + i * 0.035, -0.956)
		k.box(Vector3(0.47, 0.55, 0.026), Kit.HERE, P.m(k, &"oak"), 0.004)
		k.box(Vector3(0.418, 0.498, 0.003), Vector3(0, 0, 0.015), P.m(k, &"paper", P.CREAM), 0.001)
		# Fixed woodcut landscapes: muted layers of hills, with a brass coloured moon.
		k.box(Vector3(0.35, 0.425, 0.001), Vector3(0, 0, 0.017), P.m(k, &"paper", Color(0.64, 0.72, 0.72)), 0.0)
		for layer: int in 3:
			var points: Array[Vector2] = [Vector2(-0.175, -0.212), Vector2(0.175, -0.212)]
			for j: int in 13:
				var x := 0.175 - j / 12.0 * 0.35
				points.append(Vector2(x, -0.04 - layer * 0.055 + 0.045 * sin(x * 13.0 + i + layer)))
			k.extrude(points, 0.0008, Kit.put(0, 0, 0.019 + layer * 0.001), P.m(k, &"paper", P.BLUE.lerp(Color(0.26, 0.34, 0.29), layer / 3.0)), 0.0)
		k.sphere(Vector3(0.026, 0.026, 0.0008), Vector3(0.085 - i * 0.14, 0.11, 0.019), P.m(k, &"paper", Color(0.84, 0.70, 0.43)), 16)
		Kit.solid(root, Vector3(0.47, 0.55, 0.029), k.frame, &"wood", Mats.color(&"oak"))
	k.build(root, "FixedWoodcutPictures")

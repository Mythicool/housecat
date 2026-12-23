class_name HallCoats
extends RefCounted
## Garments hang from real hooks; broad folds carry their weight down from the shoulders.

const P := preload("res://src/house/furniture/hall_parts.gd")


static func build(root: Node3D) -> void:
	var f := P.COATS
	var k := Kit.new()
	k.frame = f
	k.box(Vector3(1.16, 0.19, 0.025), Vector3(0, 1.735, 0.0125), P.m(k, &"oak"))
	for x: float in [-0.48, -0.24, 0, 0.24, 0.48]:
		k.tube([Vector3(x, 1.75, 0.026), Vector3(x, 1.72, 0.065), Vector3(x, 1.74, 0.095), Vector3(x, 1.79, 0.091)], 0.006, Kit.HERE, P.m(k, &"brass"), true, 2, 8)
		k.sphere(0.009, Vector3(x, 1.79, 0.091), P.m(k, &"brass"), 10)
		k.cylinder(0.004, 0.002, Kit.put(x, 1.775, 0.026, 0, 90), P.m(k, &"black_metal"), 0.0003)
	k.slab(Vector3(1.20, 0.025, 0.24), 0.012, Vector3(0, 1.9275, 0.12), P.m(k, &"oak"))
	for x: float in [-0.48, 0.48]:
		k.rod(Vector3(x, 1.80, 0.025), Vector3(x, 1.91, 0.19), 0.009, P.m(k, &"black_metal"))
	k.build(root, "PegRailAndShelf")
	P.solid(root, f, Vector3(-0.58, 1.64, 0), Vector3(0.58, 1.83, 0.025), &"wood", Mats.color("oak"))
	P.solid(root, f, Vector3(-0.60, 1.915, 0), Vector3(0.60, 1.94, 0.24), &"wood", Mats.color("oak"))
	_coat(root, f * Kit.put(-0.34, 0, 0), true)
	_coat(root, f * Kit.put(0.20, 0.025, -0.008), false)
	_scarf(root, f)
	_bag(root, f)


static func _coat(root: Node3D, f: Transform3D, winter: bool) -> void:
	var k := Kit.new()
	k.frame = f
	var color := P.OLIVE if winter else Color("b89857")
	var mat := P.m(k, &"cotton", color)
	var length := 0.91 if winter else 1.08
	var shoulder := 1.68
	var drape := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var width := lerpf(0.17, 0.155 if winter else 0.19, v)
		width *= lerpf(0.74, 1.0, minf(v * 9.0, 1.0))
		var fold := (0.006 + 0.008 * v) * sin(a * 7.0 + v * 0.8)
		return Vector3(cos(a) * (width + fold), shoulder - v * length - 0.025 * absf(cos(a)) + 0.009 * v * sin(a * 3.0), 0.145 + sin(a) * (0.053 + fold))
	k.sheet(40, 22, drape, Kit.HERE, mat, Vector2(0.8, length), 0.004)
	for side: float in [-1.0, 1.0]:
		k.tube([Vector3(side * 0.12, 1.655, 0.14), Vector3(side * 0.195, 1.51, 0.13), Vector3(side * 0.205, 1.24, 0.17), Vector3(side * 0.18, 1.11, 0.19)], [0.050, 0.057, 0.044, 0.038], Kit.HERE, P.m(k, &"cotton", color), true, 0, 12)
		k.tube([Vector3(side * 0.17, 1.12, 0.19), Vector3(side * 0.18, 1.10, 0.19)], 0.039, Kit.HERE, P.m(k, &"knit", color.darkened(0.22)), false, 0, 12)
		# Folded lapels and patch pockets sit proud of the torso rather than being painted on.
		k.sheet(6, 7, func(u: float, v: float) -> Vector3:
			return Vector3(side * (0.018 + u * 0.058 + v * 0.020), 1.67 - v * 0.22, 0.20 + 0.018 * sin(u * PI)), Kit.HERE, P.m(k, &"cotton", color.lightened(0.08)), Vector2(0.07, 0.22), 0.003)
		k.sheet(8, 8, func(u: float, v: float) -> Vector3:
			return Vector3(side * 0.087 + (u - 0.5) * 0.075, 1.14 - v * 0.12, 0.194 + 0.007 * sin(u * PI) * sin(v * PI)), Kit.HERE, P.m(k, &"cotton", color.darkened(0.04)), Vector2(0.075, 0.12), 0.002)
		k.rod(Vector3(side * 0.087 - 0.037, 1.14, 0.197), Vector3(side * 0.087 + 0.037, 1.14, 0.197), 0.0012, P.m(k, &"cotton", color.lightened(0.2)), 0)
	for i in 6:
		var y := 1.48 - i * 0.114
		k.sphere(Vector3(0.006, 0.006, 0.0025), Vector3(0.015, y, 0.205), P.m(k, &"plastic", Color("34352d")), 8)
	if winter:
		# Quilting is restrained: horizontal seams compress the cloth without ballooning it.
		for row in 6:
			var points: Array = []
			for i in 15:
				var u := 0.5 + i / 28.0
				var q: Vector3 = drape.call(u, 0.24 + row * 0.115)
				points.append(q + Vector3(0, 0, 0.002))
			k.tube(points, 0.0008, Kit.HERE, P.m(k, &"cotton", color.darkened(0.23)), false, 0, 5)
	k.tube([Vector3(-0.11, 1.65, 0.14), Vector3(0, 1.72, 0.14), Vector3(0.11, 1.65, 0.14)], 0.007, Kit.HERE, P.m(k, &"oak"), false, 1, 6)
	k.tube([Vector3(0, 1.72, 0.14), Vector3(0, 1.79, 0.14), Vector3(0.022, 1.80, 0.12), Vector3(0.02, 1.77, 0.10)], 0.0025, Kit.HERE, P.m(k, &"brass"), true, 0, 6)
	k.build(root, "WinterCoat" if winter else "RainCoat")
	P.solid(root, f, Vector3(-0.17, shoulder - length - 0.025, 0.083), Vector3(0.17, 1.65, 0.211), &"fabric", Mats.color("cotton", color))


static func _scarf(root: Node3D, f: Transform3D) -> void:
	var scarf := Node3D.new()
	scarf.name = "LongScarf"
	scarf.transform = f
	scarf.add_to_group("climbable")
	scarf.set_meta("scratch", true)
	root.add_child(scarf)
	var k := Kit.new()
	for tail in 2:
		var length := 1.42 if tail == 0 else 1.15
		var z := 0.357 + tail * 0.015
		k.sheet(14, 44, func(u: float, v: float) -> Vector3:
			return Vector3(-0.10 + (u - 0.5) * 0.125 + 0.012 * sin(v * 5.0 + tail), 1.78 - v * length + 0.007 * sin(u * 6.0) * v, lerpf(0.09, z, minf(v * 7.0, 1.0)) + 0.012 * sin(u * TAU * 2.0 + v) + 0.014 * sin(v * 8.0)), Kit.HERE, P.m(k, &"knit", P.RUST), Vector2(0.125, length), 0.003)
		for i in 12:
			var x := -0.156 + i * 0.0102 + 0.012 * sin(5.0 + tail)
			k.tube([Vector3(x, 1.78 - length, z + 0.014 * sin(8.0)), Vector3(x + 0.004, 1.745 - length, z + 0.01), Vector3(x + 0.006, 1.735 - length, z + 0.015)], 0.0012, Kit.HERE, P.m(k, &"knit", P.RUST), false, 0, 5)
	k.build(scarf, "KnittedFolds")
	# The tails fall in front of the shoe rack instead of passing through its top slats.
	P.solid(scarf, Kit.HERE, Vector3(-0.17, 0.31, 0.332), Vector3(-0.025, 1.59, 0.402), &"fabric", Mats.color("knit", P.RUST)).add_to_group("climbable")


static func _bag(root: Node3D, f: Transform3D) -> void:
	var k := Kit.new()
	k.frame = f * Kit.put(0.47, 0, 0)
	var c := Color("774a32")
	k.pillow(Vector3(0.21, 0.245, 0.105), Vector3(0, 1.18, 0.30), P.m(k, &"leather", c), 0.002, 0.0, 0.65)
	k.tube([Vector3(-0.075, 1.29, 0.30), Vector3(-0.06, 1.63, 0.24), Vector3(0, 1.78, 0.09), Vector3(0.07, 1.61, 0.24), Vector3(0.075, 1.29, 0.30)], 0.008, Kit.HERE, P.m(k, &"leather", c.darkened(0.15)), true, 0, 6)
	k.box(Vector3(0.021, 0.028, 0.008), Vector3(0, 1.235, 0.355), P.m(k, &"brass"))
	k.build(root, "LeatherSatchel")
	P.solid(root, f, Vector3(0.36, 1.0575, 0.2475), Vector3(0.58, 1.3025, 0.3525), &"fabric", Mats.color("leather", c))

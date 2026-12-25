class_name BathFixtures
extends RefCounted
## Hollow sanitary ware: the cat can get into the tub and see beneath its belly.

const P := preload("res://src/house/furniture/bath_parts.gd")


static func tub(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.TUB)
	P.loft(k, Vector2(0.64, 1.58), 0.27, [[-0.10, 0.14], [-0.04, 0.20], [0.0, 0.52], [0.008, 0.61], [0.010, 0.63], [-0.012, 0.64], [-0.035, 0.62], [-0.040, 0.54], [-0.085, 0.25], [-0.13, 0.21], [-0.23, 0.205]], Vector3.ZERO, P.m(k, &"porcelain"), true)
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
			k.sphere(Vector3(0.045, 0.024, 0.060), foot + Vector3(s * 0.015, 0.025, 0), P.m(k, &"brass"), 18)
			k.tube([foot + Vector3(0, 0.035, 0), foot + Vector3(-s * 0.022, 0.07, 0), foot + Vector3(0, 0.13, 0), foot + Vector3(-s * 0.025, 0.18, 0)], [0.021, 0.017, 0.024, 0.030], Kit.HERE, P.m(k, &"brass"))
			P.solid(root, Vector3(0.065, 0.17, 0.09), k.frame * Kit.put(foot.x, 0.085, z), &"brass")
	# Drain, overflow and a tether chain are permanent fittings, not loose props.
	k.cylinder(0.027, 0.002, Vector3(0, 0.208, -0.48), P.m(k, &"chrome"))
	for i in 7:
		var a := TAU * i / 7.0
		k.cylinder(0.002, 0.0008, Vector3(cos(a) * 0.016, 0.210, -0.48 + sin(a) * 0.016), P.m(k, &"black_metal"), 0)
	k.sphere(Vector3(0.025, 0.026, 0.004), Vector3(0, 0.53, -0.742), P.m(k, &"chrome"), 18)
	k.tube([Vector3(0, 0.53, -0.735), Vector3(0.025, 0.35, -0.64), Vector3(0.03, 0.215, -0.51)], 0.0018, Kit.HERE, P.m(k, &"brass"), true, 1, 6)
	_taps(k)
	_shower(k, root)
	k.build(root, "ClawfootBath")


static func _taps(k: Kit) -> void:
	for x: float in [-0.085, 0.085]:
		k.lathe([[0, 0], [0.025, 0], [0.025, 0.008], [0.012, 0.022], [0.012, 0.09], [0, 0.095]], Vector3(x, 0.64, -0.68), P.m(k, &"brass"))
		for d: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			k.rod(Vector3(x, 0.738, -0.68) - d * 0.029, Vector3(x, 0.738, -0.68) + d * 0.029, 0.004, P.m(k, &"brass"), 2)
		k.sphere(Vector3(0.009, 0.004, 0.009), Vector3(x, 0.743, -0.68), P.m(k, &"porcelain"), 12)
	k.rod(Vector3(-0.085, 0.70, -0.68), Vector3(0.085, 0.70, -0.68), 0.012, P.m(k, &"brass"))
	k.tube([Vector3(0, 0.70, -0.68), Vector3(0, 0.79, -0.65), Vector3(0, 0.80, -0.55), Vector3(0, 0.75, -0.51)], 0.012, Kit.HERE, P.m(k, &"brass"))


static func _shower(k: Kit, root: Node3D) -> void:
	k.tube([Vector3(-0.265, 0.70, -0.57), Vector3(-0.265, 1.96, -0.57), Vector3(-0.24, 2.09, -0.57), Vector3(-0.12, 2.13, -0.57), Vector3(0.02, 2.08, -0.57)], 0.011, Kit.HERE, P.m(k, &"brass"))
	for y: float in [1.05, 1.83]:
		k.rod(Vector3(-0.265, y, -0.57), Vector3(-0.385, y, -0.57), 0.010, P.m(k, &"brass"))
	k.lathe([[0, 0], [0.045, -0.014], [0.095, -0.045], [0.098, -0.052], [0, -0.052]], Vector3(0.02, 2.08, -0.57), P.m(k, &"brass"))
	for i in 24:
		var a := i * 2.39996
		var r := 0.082 * sqrt((i + 0.5) / 24.0)
		k.cylinder(0.002, 0.001, Vector3(0.02 + cos(a) * r, 2.026, -0.57 + sin(a) * r), P.m(k, &"black_metal"), 0)
	P.ring(k, 0.65, 1.58, 0.27, 1.98, Vector3.ZERO, P.m(k, &"brass"), 0.008)
	for z: float in [-0.52, 0.52]:
		k.rod(Vector3(0, 1.98, z), Vector3(0, 2.59, z), 0.005, P.m(k, &"brass"))
	# The curtain is gathered against the west wall, leaving the bowl visible at cat height.
	for i in 9:
		k.lathe([[0.014, 0], [0.017, 0], [0.017, 0.003], [0.014, 0.003], [0.014, 0]], Kit.put(-0.317, 1.98, -0.32 + i * 0.07, 0, 0, 90), P.m(k, &"brass"), 0.0005, 16)
	k.sheet(48, 24, func(u: float, v: float) -> Vector3:
		return Vector3(-0.283 + 0.023 * sin(u * TAU * 8.0), 1.945 - v * 1.44 + 0.007 * sin(u * 29.0) * v, -0.35 + u * 0.63), Kit.HERE, P.m(k, &"curtain", P.CREAM), Vector2(0.95, 1.44), 0.0015)
	P.solid(root, Vector3(0.022, 1.25, 0.022), k.frame * Kit.put(-0.265, 1.325, -0.57), &"brass")


static func toilet(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.TOILET
	k.lathe([[0, 0], [0.13, 0], [0.145, 0.025], [0.11, 0.07], [0.09, 0.20], [0.12, 0.27], [0, 0.28]], Vector3(0, 0, 0.34), P.m(k, &"porcelain"))
	P.loft(k, Vector2(0.36, 0.43), 0.175, [[-0.08, 0.24], [-0.025, 0.30], [0, 0.385], [0, 0.40], [-0.025, 0.408], [-0.045, 0.39], [-0.065, 0.31], [-0.11, 0.25]], Vector3(0, 0, 0.36), P.m(k, &"porcelain"), true)
	P.loft(k, Vector2(0.37, 0.44), 0.18, [[0, 0.411], [0, 0.430], [-0.035, 0.435], [-0.041, 0.412], [0, 0.411]], Vector3(0, 0, 0.36), P.m(k, &"gloss"))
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

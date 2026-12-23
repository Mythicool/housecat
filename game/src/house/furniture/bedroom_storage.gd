class_name BedroomStorage
extends RefCounted
## The wardrobe faces east; the chest faces north, wholly left of the south window.

const P := preload("res://src/house/furniture/bedroom_parts.gd")


static func wardrobe(root: Node3D) -> void:
	var f := Kit.put(2.48, 0, 3.40, 90)
	var k := Kit.new()
	k.frame = f
	for x: float in [0.016, 1.684]:
		P.block(root, k, Vector3(0.032, 2.01, 0.60), Kit.put(x, 1.135, 0.30), &"painted_wood", P.PAINT)
	P.block(root, k, Vector3(1.636, 1.98, 0.012), Kit.put(0.85, 1.13, 0.006), &"birch")
	for y: float in [0.14, 0.41, 1.87, 2.13]:
		P.shelf(root, k, Vector3(1.70 if y > 2.0 else 1.636, 0.028, 0.60 if y > 2.0 else 0.56), Kit.put(0.85, y, 0.30), &"painted_wood", P.PAINT)
	for x: float in [0.07, 1.63]:
		for z: float in [0.07, 0.53]:
			P.leg(root, k, x, z, 0.13, &"birch")
	# Separate shelves and feet leave a real dark recess at floor level.
	P.block(root, k, Vector3(1.70, 0.040, 0.65), Kit.put(0.85, 2.17, 0.30), &"painted_wood", P.PAINT)
	k.rod(Vector3(0.045, 1.72, 0.30), Vector3(1.655, 1.72, 0.30), 0.013, P.m(k, &"brass"), 1)
	for x: float in [0.04, 1.66]:
		k.box(Vector3(0.018, 0.065, 0.045), Vector3(x, 1.72, 0.30), P.m(k, &"brass"))
	_clothes(k)
	k.build(root, "WardrobeCarcassClothes")
	for i: int in 2:
		var left := i == 0
		var hx := 0.027 if left else 1.673
		var sign_x := 1.0 if left else -1.0
		var door := Leaf.hinge(root, "WardrobeLeft" if left else "WardrobeRight", f * Kit.put(hx, 0.167, 0.625), Vector3.UP, -100.0 if left else 100.0, 10.0)
		k = Kit.new()
		var cx := sign_x * 0.4065
		k.box(Vector3(0.813, 1.94, 0.024), Vector3(cx, 0.97, -0.012), P.m(k, &"painted_wood", P.PAINT), 0.003)
		# Raised edging and a recessed centre read clearly in grazing window light.
		for x: float in [cx - 0.364, cx + 0.364]:
			k.box(Vector3(0.060, 1.88, 0.012), Vector3(x, 0.97, 0.003), P.m(k, &"painted_wood", P.PAINT))
		for y: float in [0.065, 0.97, 1.875]:
			k.box(Vector3(0.73, 0.060, 0.012), Vector3(cx, y, 0.003), P.m(k, &"painted_wood", P.PAINT))
		var handle_x := sign_x * 0.739
		KitchenParts.bar(k, Vector3(handle_x, 0.90, 0.010), Vector3(handle_x, 1.04, 0.010), 0.028, 0.0045, P.m(k, &"brass"))
		for y: float in [0.20, 1.72]:
			k.cylinder(0.0065, 0.06, Vector3(0, y, -0.002), P.m(k, &"brass"))
		k.build(door, "PanelAndHandle")
		door.solid(Vector3(0.813, 1.94, 0.036), Vector3(cx, 0.97, -0.006), &"wood", Mats.color(&"painted_wood", P.PAINT))
		door.handle = Vector3(handle_x, 0.97, 0.038)
		door.latch = 0.16
		# A small gap offers a glimpse of the shirts without blocking the dressing aisle.
		if left:
			door.place(0.19)
	_hatboxes(root, f)


static func _clothes(k: Kit) -> void:
	var colors: Array[Color] = [Color(0.83, 0.81, 0.73), P.BLUE, Color(0.36, 0.40, 0.32), Color(0.65, 0.40, 0.33), Color(0.29, 0.31, 0.35), P.CREAM, Color(0.52, 0.49, 0.43)]
	for i: int in 7:
		var x := 0.23 + i * 0.20
		var length := 0.83 + 0.08 * sin(i * 2.1)
		# Hangers span the cabinet depth; their hooks actually meet the rail.
		k.tube([Vector3(x, 1.665, 0.30), Vector3(x, 1.73, 0.29), Vector3(x, 1.745, 0.31), Vector3(x, 1.72, 0.323)], 0.0026, Kit.HERE, P.m(k, &"brass"), true, 0, 6)
		k.tube([Vector3(x, 1.665, 0.30), Vector3(x, 1.54, 0.105), Vector3(x, 1.54, 0.495), Vector3(x, 1.665, 0.30)], 0.006, Kit.HERE, P.m(k, &"birch"), false, 1, 6)
		var mat := P.m(k, &"linen", colors[i])
		for side: float in [-1.0, 1.0]:
			k.sheet(18, 22, func(u: float, v: float) -> Vector3:
				var breadth := lerpf(0.37, 0.42, smoothstep(0.0, 0.25, v))
				var z := 0.30 + (u - 0.5) * breadth
				var folds := sin(u * TAU * 3.0 + 0.5 * i) * (0.007 + v * 0.008)
				return Vector3(x + side * (0.022 + folds), 1.56 - v * length - 0.018 * cos(u * TAU), z), Kit.HERE, mat, Vector2(0.42, length), 0.002)
	# Folded knits on the upper shelf leave enough room for a cat beside them.
	for i: int in 3:
		k.pillow(Vector3(0.39, 0.045, 0.39), Vector3(1.28, 1.909 + i * 0.040, 0.30), P.m(k, &"knit", colors[i]), 0.001, 0.018, 0.7)


static func _hatboxes(root: Node3D, f: Transform3D) -> void:
	var k := Kit.new()
	k.frame = f
	for i: int in 2:
		var x := 0.34 + i * 0.82
		var radius := 0.23 - i * 0.025
		var bottom := 2.19
		var height := 0.21 + i * 0.045
		var tint := P.CREAM if i == 0 else P.BLUE
		k.cylinder(radius, height, Vector3(x, bottom, 0.30), P.m(k, &"linen", tint), 0.003)
		k.cylinder(radius + 0.009, 0.024, Vector3(x, bottom + height, 0.30), P.m(k, &"linen", tint * Color(0.91, 0.91, 0.91)), 0.003)
		# Layered boxes approximate the circular landing without blocking the surrounding top.
		for strip: int in 5:
			var px := (strip - 2) * radius * 0.36
			var depth := 2.0 * sqrt(radius * radius - pow(absf(px) + radius * 0.18, 2.0))
			Kit.solid(root, Vector3(radius * 0.36, height + 0.024, depth), f * Kit.put(x + px, bottom + (height + 0.024) * 0.5, 0.30), &"fabric", Mats.color(&"linen", tint))
		k.box(Vector3(0.07, 0.028, 0.003), Vector3(x, bottom + height * 0.5, 0.30 + radius), P.m(k, &"brass"), 0.001)
	k.build(root, "HatBoxes")


static func dresser(root: Node3D) -> void:
	var f := Transform3D(Basis.IDENTITY, P.DRESSER)
	var k := Kit.new()
	k.frame = f
	for x: float in [-0.496, 0.496]:
		P.block(root, k, Vector3(0.028, 0.76, 0.46), Kit.put(x, 0.53, 0), &"walnut")
	P.block(root, k, Vector3(0.964, 0.76, 0.012), Kit.put(0, 0.53, 0.224), &"birch")
	for y: float in [0.164, 0.905]:
		P.block(root, k, Vector3(0.964, 0.028, 0.44), Kit.put(0, y, 0), &"walnut")
	P.shelf(root, k, Vector3(1.05, 0.036, 0.50), Kit.put(0, P.DRESSER_TOP - 0.018, 0), &"walnut")
	for x: float in [-0.445, 0.445]:
		for z: float in [-0.18, 0.18]:
			P.leg(root, k, x, z, 0.15, &"walnut")
	for row: int in 3:
		P.block(root, k, Vector3(0.962, 0.012, 0.028), Kit.put(0, 0.348 + row * 0.183, -0.208), &"walnut")
	k.build(root, "ChestCarcass")
	for i: int in 4:
		_drawer(root, f, i)
	_mirror(root)


static func _drawer(root: Node3D, f: Transform3D, index: int) -> void:
	var y := 0.18 + index * 0.183
	var drawer := Leaf.slide(root, "BedroomDrawer%d" % index, f * Kit.put(0, y, 0), Vector3.FORWARD, 0.34, 4.5)
	var k := Kit.new()
	var gi := Mats.color(&"birch")
	k.box(Vector3(0.944, 0.014, 0.395), Vector3(0, 0.007, -0.005), P.m(k, &"birch"))
	drawer.solid(Vector3(0.944, 0.014, 0.395), Vector3(0, 0.007, -0.005), &"wood", gi)
	for x: float in [-0.465, 0.465]:
		k.box(Vector3(0.014, 0.14, 0.40), Vector3(x, 0.084, 0), P.m(k, &"birch"))
		drawer.solid(Vector3(0.014, 0.14, 0.40), Vector3(x, 0.084, 0), &"wood", gi)
	k.box(Vector3(0.93, 0.14, 0.014), Vector3(0, 0.084, 0.193), P.m(k, &"birch"))
	drawer.solid(Vector3(0.93, 0.14, 0.014), Vector3(0, 0.084, 0.193), &"wood", gi)
	k.box(Vector3(0.968, 0.174, 0.025), Vector3(0, 0.087, -0.231), P.m(k, &"walnut"), 0.004)
	drawer.solid(Vector3(0.968, 0.174, 0.025), Vector3(0, 0.087, -0.231), &"wood", Mats.color(&"walnut"))
	# The handle frame faces the room, away from the south wall.
	k.frame = Kit.put(0, 0, -0.245, 180)
	for x: float in [-0.26, 0.26]:
		P.pull(k, Vector3(x, 0.092, 0))
	k.build(drawer, "DrawerBoxFrontPulls")
	drawer.handle = Vector3(-0.26, 0.092, -0.270)
	if index == 2:
		drawer.place(0.16)


static func _mirror(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(3.13, 1.39, 4.925)
	k.frame = f
	# Recessed reflective metal uses the house material's room reflection probes.
	k.box(Vector3(0.67, 0.72, 0.028), Kit.HERE, P.m(k, &"walnut"), 0.008)
	k.box(Vector3(0.585, 0.635, 0.003), Vector3(0, 0, -0.016), Mats.plain(Color(0.86, 0.89, 0.88), 0.035, 1.0), 0.001)
	Kit.solid(root, Vector3(0.67, 0.72, 0.032), f, &"glass", Color(0.73, 0.76, 0.75))
	k.build(root, "WalnutMirror")

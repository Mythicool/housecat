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


# The shadow passes keep the open box of each drawer and the space under
# the chest. Small mouldings and fittings belong to the visible mesh.
static func _shadow(f := Kit.HERE) -> Kit:
	if not Kit.keep: return null
	var shade := Kit.new()
	shade.frame = f
	return shade


static func _finish(k: Kit, shade: Kit, root: Node3D, title: String) -> void:
	var part := k.build(root, title)
	if shade: part.set_meta(&"kit", shade)


static func _frame(at: Transform3D, x: float, y: float) -> Array:
	return [at * Vector3(-x, -y, 0), at * Vector3(x, -y, 0), at * Vector3(x, y, 0), at * Vector3(-x, y, 0)]


static func dresser(root: Node3D) -> void:
	var f := Transform3D(Basis.IDENTITY, P.DRESSER)
	var k := Kit.new()
	k.frame = f
	var shade := _shadow(f)
	for x: float in [-0.496, 0.496]:
		P.block(root, k, Vector3(0.028, 0.76, 0.46), Kit.put(x, 0.53, 0), &"walnut")
		var end := Kit.put(signf(x) * 0.510, 0.526, 0, signf(x) * 90)
		k.trim([[0.008, -0.001], [0.008, 0.003], [0.006, 0.005], [0.004, 0.005],
				[0, 0.002], [-0.004, 0.002], [-0.008, -0.001]], _frame(end, 0.194, 0.339),
				end.basis.z, P.m(k, &"walnut", Color("d5bba5")), true, 0.0)
		if shade: shade.box(Vector3(0.028, 0.76, 0.46), Vector3(x, 0.53, 0), Mats.of(&"walnut"), 0.0)
	P.block(root, k, Vector3(0.964, 0.76, 0.012), Kit.put(0, 0.53, 0.224), &"birch")
	if shade: shade.box(Vector3(0.964, 0.76, 0.012), Vector3(0, 0.53, 0.224), Mats.of(&"birch"), 0.0)
	for y: float in [0.164, 0.905]:
		P.block(root, k, Vector3(0.964, 0.028, 0.44), Kit.put(0, y, 0), &"walnut")
		if shade: shade.box(Vector3(0.964, 0.028, 0.44), Vector3(0, y, 0), Mats.of(&"walnut"), 0.0)
	P.shelf(root, k, Vector3(1.05, 0.036, 0.50), Kit.put(0, P.DRESSER_TOP - 0.018, 0), &"walnut")
	if shade: shade.box(Vector3(1.05, 0.036, 0.50), Vector3(0, P.DRESSER_TOP - 0.018, 0), Mats.of(&"walnut"), 0.0)
	# A stepped plinth over the four turned shoulders. The bottom stays
	# flush with the case so the clearance for the cat stays the same.
	k.trim([[-0.011, 0], [0.005, 0.001], [0.008, 0.004], [0.008, 0.012],
			[0.005, 0.015], [0.003, 0.016], [0.004, 0.020], [0, 0.025], [-0.011, 0.025]],
			[Vector3(-0.508, 0.151, 0.223), Vector3(0.508, 0.151, 0.223),
			Vector3(0.508, 0.151, -0.227), Vector3(-0.508, 0.151, -0.227)],
			Vector3.UP, P.m(k, &"walnut", Color("ddc3ac")), true, 0.0)
	for x: float in [-0.445, 0.445]:
		for z: float in [-0.18, 0.18]:
			_foot(root, k, shade, x, z)
	for row: int in 3:
		var y := 0.348 + row * 0.183
		P.block(root, k, Vector3(0.962, 0.012, 0.028), Kit.put(0, y, -0.208), &"walnut")
		if shade: shade.box(Vector3(0.962, 0.012, 0.028), Vector3(0, y, -0.208), Mats.of(&"walnut"), 0.0)
		for x: float in [-0.466, 0.466]:
			# The runner touches the underside of the next drawer.
			var at := Kit.put(x, y + 0.006, 0.012, 90)
			k.extrude(Kit.round_rect(0.412, 0.018, 0.0), 0.032, at, P.m(k, &"birch", Color("d2b08b")), 0.001)
			if shade: shade.box(Vector3(0.412, 0.018, 0.032), at, Mats.of(&"birch"), 0.0)
	_finish(k, shade, root, "ChestCarcass")
	for i: int in 4:
		_drawer(root, f, i)
	_mirror(root)


static func _foot(root: Node3D, k: Kit, shade: Kit, x: float, z: float) -> void:
	var path := []
	for y: float in [0, 0.007, 0.010, 0.014, 0.021, 0.079, 0.089, 0.099, 0.110, 0.118, 0.125, 0.130, 0.134]:
		path.append(Vector3(x, y, z))
	k.tube(path, [0.017, 0.017, 0.019, 0.019, 0.014, 0.020, 0.016, 0.018, 0.024, 0.023, 0.018, 0.020, 0.020],
			Kit.HERE, P.m(k, &"walnut"), false, 0, 12)
	k.extrude(Kit.round_rect(0.049, 0.020, 0.0), 0.049, Vector3(x, 0.142, z),
			P.m(k, &"walnut", Color("d9bca1")), 0.002)
	if shade:
		shade.tube([path[0], path[5], Vector3(x, 0.151, z)], [0.017, 0.019, 0.023],
				Kit.HERE, Mats.of(&"walnut"), false, 0, 8)
	Kit.solid(root, Vector3(0.044, 0.15, 0.044), k.frame * Kit.put(x, 0.075, z), &"wood", Mats.color(&"walnut"))


static func _drawer(root: Node3D, f: Transform3D, index: int) -> void:
	var y := 0.18 + index * 0.183
	var drawer := Leaf.slide(root, "BedroomDrawer%d" % index, f * Kit.put(0, y, 0), Vector3.FORWARD, 0.34, 4.5)
	var k := Kit.new()
	var shade := _shadow()
	k._parts = 13 * index   # a different section of the grain on each drawer
	var gi := Mats.color(&"birch")
	# Seat the floor and both sides in the back of the face. The handle
	# and all exposed joinery travel with the original five contact boxes.
	var floor_at := Kit.put(0, 0.007, -0.012, 0, -90)
	k.extrude(Kit.round_rect(0.944, 0.424, 0.0), 0.014, floor_at, P.m(k, &"birch"), 0.001)
	if shade: shade.box(Vector3(0.944, 0.014, 0.424), floor_at.origin, Mats.of(&"birch"), 0.0)
	drawer.solid(Vector3(0.944, 0.014, 0.395), Vector3(0, 0.007, -0.005), &"wood", gi)
	for x: float in [-0.465, 0.465]:
		k.extrude(Kit.round_rect(0.424, 0.140, 0.0), 0.014, Kit.put(x, 0.084, -0.012, 90),
				P.m(k, &"birch"), 0.001)
		if shade: shade.box(Vector3(0.014, 0.14, 0.424), Vector3(x, 0.084, -0.012), Mats.of(&"birch"), 0.0)
		# Only the flush end grain of the pins shows on the outer face.
		var up := Vector3.UP * signf(x)
		for j in 4:
			var pin := Vector3(signf(x) * 0.4723, 0.033 + j * 0.034, -0.223)
			var tail := pin + Vector3.BACK * 0.014
			k.quad(pin - up * 0.005, tail - up * 0.008, tail + up * 0.008, pin + up * 0.005,
					P.m(k, &"walnut", Color("f9dcbc")), k._offset())
		drawer.solid(Vector3(0.014, 0.14, 0.40), Vector3(x, 0.084, 0), &"wood", gi)
	k.extrude(Kit.round_rect(0.916, 0.14, 0.0), 0.014, Vector3(0, 0.084, 0.193), P.m(k, &"birch"), 0.001)
	if shade: shade.box(Vector3(0.916, 0.14, 0.014), Vector3(0, 0.084, 0.193), Mats.of(&"birch"), 0.0)
	drawer.solid(Vector3(0.93, 0.14, 0.014), Vector3(0, 0.084, 0.193), &"wood", gi)
	# A narrow reveal each side clears the carcass. Rebate the back of
	# the front to clear the horizontal dividers as the drawer closes.
	k.extrude(Kit.round_rect(0.960, 0.174, 0.003, 2), 0.0195, Vector3(0, 0.087, -0.23375), P.m(k, &"walnut"), 0.0025)
	if shade: shade.box(Vector3(0.960, 0.174, 0.0195), Vector3(0, 0.087, -0.23375), Mats.of(&"walnut"), 0.0)
	drawer.solid(Vector3(0.968, 0.174, 0.025), Vector3(0, 0.087, -0.231), &"wood", Mats.color(&"walnut"))
	# The handle frame faces the room, away from the south wall.
	k.frame = Kit.put(0, 0, -0.2435, 180)
	var centre := Kit.put(0, 0.087, 0)
	k.trim([[0.005, -0.001], [0.004, 0.002], [0.003, 0.003], [0.001, 0.0035],
			[-0.002, 0.0015], [-0.004, -0.001]], _frame(centre, 0.464, 0.071),
			Vector3.BACK, P.m(k, &"walnut", Color("ddc4a8")), true, 0.0)
	k.trim([[0.0009, 0.0003], [-0.0009, 0.0003]], _frame(centre, 0.455, 0.062),
			Vector3.BACK, P.m(k, &"birch", Color("96785c")), true, 0.0)
	if shade: shade.frame = k.frame
	for x: float in [-0.26, 0.26]:
		_bail(k, shade, x)
	_finish(k, shade, drawer, "DrawerBoxFrontPulls")
	drawer.handle = Vector3(-0.26, 0.092, -0.270)
	if index == 2:
		drawer.place(0.16)


static func _bail(k: Kit, shade: Kit, x: float) -> void:
	# Twin rosettes take the load above the bowed hand grip.
	for side: float in [-1.0, 1.0]:
		var at := Kit.put(x + side * 0.052, 0.105, -0.001, 0, 90)
		k.lathe([[0.012, 0], [0.013, 0.003], [0.011, 0.005], [0.006, 0.005],
				[0.0036, 0.012]], at, P.m(k, &"brass", Color("d2ac8a")), 0.0, 18)
	var half := [Vector3(-0.052, 0.105, 0.008), Vector3(-0.052, 0.105, 0.013),
			Vector3(-0.051, 0.104, 0.017), Vector3(-0.0485, 0.102, 0.0205),
			Vector3(-0.044, 0.099, 0.023), Vector3(-0.036, 0.0955, 0.025),
			Vector3(-0.022, 0.093, 0.026), Vector3(0, 0.092, 0.026)]
	var radii := [0.0038, 0.004, 0.00385, 0.0036, 0.00345, 0.00375, 0.00435, 0.0048]
	for j in range(half.size() - 2, -1, -1):
		half.append(half[j] * Vector3(-1, 1, 1))
		radii.append(radii[j])
	k.tube(half, radii, Kit.put(x, 0, 0), P.m(k, &"brass"), false, 0, 9)
	if shade:
		shade.tube([Vector3(-0.052, 0.105, 0), half[4], half[7], half[-5], Vector3(0.052, 0.105, 0)],
				0.004, Kit.put(x, 0, 0), Mats.of(&"brass"), false, 0, 5)


static func _mirror(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(3.13, 1.39, 4.925)
	k.frame = f
	# The cove is mitred at each corner so the timber follows the frame.
	# Its inside lip overlaps the edge of the silvered plate.
	k.box(Vector3(0.667, 0.717, 0.026), Vector3(0, 0, 0.001), P.m(k, &"walnut"), 0.002)
	var front := Kit.put(0, 0, 0, 180)
	k.trim([[0.044, 0.007], [0.044, 0.016], [0.042, 0.020], [0.039, 0.021], [0.035, 0.018],
			[0.032, 0.017], [0.030, 0.014], [0.019, 0.014], [0.011, 0.017], [0.008, 0.022],
			[0.004, 0.023], [0.001, 0.021], [0.0, 0.019], [0, 0.014]], _frame(front, 0.291, 0.316),
			Vector3.FORWARD, P.m(k, &"walnut"), true, 0.0)
	k.trim([[0.002, 0.016], [0.001, 0.018], [-0.001, 0.018], [-0.002, 0.016]],
			_frame(front, 0.323, 0.348), Vector3.FORWARD, P.m(k, &"walnut", Color("af8e74")), true, 0.0)
	k.tint = Color.WHITE
	k.box(Vector3(0.585, 0.635, 0.0055), Vector3(0, 0, -0.01475), Mats.plain(Color(0.86, 0.89, 0.88), 0.035, 1.0), 0.001)
	Kit.solid(root, Vector3(0.67, 0.72, 0.032), f, &"glass", Color(0.73, 0.76, 0.75))
	var shade := _shadow(f)
	if shade: shade.box(Vector3(0.67, 0.72, 0.032), Kit.HERE, Mats.of(&"walnut"), 0.0)
	_finish(k, shade, root, "WalnutMirror")

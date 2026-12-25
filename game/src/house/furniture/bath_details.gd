class_name BathDetails
extends RefCounted
## Wall finishes and the things that make the small room warm at paw height.

const P := preload("res://src/house/furniture/bath_parts.gd")


static func walls(root: Node3D) -> void:
	var k := Kit.new()
	k.shift = false
	# Inside faces of the 12 cm partitions are 6 cm inside the room lines.
	for x: float in [0.466, 2.834]:
		P.board(k, root, Vector3(0.012, 1.12, 2.47), Vector3(x, 0.64, -3.705), &"subway_tile")
		P.board(k, root, Vector3(0.024, 0.028, 2.47), Vector3(x, 1.214, -3.705), &"porcelain")
		P.board(k, root, Vector3(0.024, 0.08, 2.47), Vector3(x, 0.04, -3.705), &"porcelain")
	# North trim stays below the actual 1.20 m sill in Plan, as well as the brief's sill.
	P.board(k, root, Vector3(2.35, 1.09, 0.012), Vector3(1.65, 0.625, -4.988), &"subway_tile")
	P.board(k, root, Vector3(2.35, 0.024, 0.024), Vector3(1.65, 1.182, -4.981), &"porcelain")
	P.board(k, root, Vector3(2.35, 0.08, 0.024), Vector3(1.65, 0.04, -4.981), &"porcelain")
	# Stop outside the door casing, not merely outside its clear opening.
	for span: Vector2 in [Vector2(0.478, 1.20), Vector2(2.25, 2.822)]:
		var width := span.y - span.x
		var x := (span.x + span.y) * 0.5
		P.board(k, root, Vector3(width, 1.12, 0.012), Vector3(x, 0.64, -2.466), &"subway_tile")
		P.board(k, root, Vector3(width, 0.028, 0.024), Vector3(x, 1.214, -2.475), &"porcelain")
		P.board(k, root, Vector3(width, 0.08, 0.024), Vector3(x, 0.04, -2.475), &"porcelain")
	# A few discoloured caulk seams sit where water collects, rather than random dirt.
	for z: float in [-4.68, -4.08, -3.48]:
		k.box(Vector3(0.0015, 0.002, 0.19), Vector3(0.480, 0.083, z), P.m(k, &"rubber", Color(0.63, 0.64, 0.57)), 0)
	k.build(root, "TileWainscot")


static func towels(root: Node3D) -> void:
	var rail := Node3D.new()
	rail.name = "TowelRail"
	rail.transform = Kit.put(0.48, 0, -2.79, 90)
	root.add_child(rail)
	var k := Kit.new()
	var brass := P.m(k, &"brass")
	for side: float in [-1, 1]:
		var x := 0.275 * side
		# Bed the rosettes against the tile. The standoff ends inside the
		# turned socket at the end of the rail.
		k.lathe([[0.024, -0.009], [0.026, -0.007], [0.026, -0.003], [0.024, -0.001], [0.021, 0],
				[0.019, 0.003], [0.014, 0.006], [0.012, 0.011], [0.009, 0.014], [0.008, 0.018],
				[0.008, 0.061], [0.011, 0.065], [0.011, 0.069], [0.009, 0.072], [0.009, 0.083]],
				Kit.put(x, 1.15, 0, 0, 90), brass, 0.0, 18)
		k.lathe([[0.008, -0.017], [0.011, -0.016], [0.011, -0.013], [0.014, -0.011],
				[0.015, -0.007], [0.015, 0.008], [0.012, 0.012], [0.009, 0.013], [0.008, 0.016],
				[0.011, 0.02], [0.01, 0.024], [0.005, 0.028], [0, 0.029]],
				Kit.put(x, 1.15, 0.085, 0, 0, -side * 90), brass, 0.0, 16)
	k.rod(Vector3(-0.275, 1.15, 0.085), Vector3(0.275, 1.15, 0.085), 0.009, brass)
	P.solid(rail, Vector3(0.55, 0.018, 0.018), Kit.put(0, 1.15, 0.085), &"brass")
	var holder := k.build(rail, "Rail")
	if Kit.keep:
		var shadow := Kit.new()
		shadow.box(Vector3(0.6, 0.017, 0.017), Vector3(0, 1.15, 0.085), brass, 0.0)
		for x: float in [-0.275, 0.275]:
			shadow.box(Vector3(0.017, 0.017, 0.094), Vector3(x, 1.15, 0.038), brass, 0.0)
		holder.set_meta(&"kit", shadow)
	for i in 2:
		var towel := Node3D.new()
		towel.name = "FoldedTowel%d" % i
		towel.position = Vector3(-0.135 + i * 0.27, 1.16, 0.085)
		rail.add_child(towel)
		towel.set_meta("scratch", true)
		_towel(towel, i, 0.46 if i == 0 else 0.38, P.CREAM if i == 0 else P.SAGE)


## The first and last rows are the hems. Rows 12–18 wrap the 18 mm rail.
## Blend the folds in below the bend so neither side cuts through the brass.
static func _towel(parent: Node3D, i: int, drop: float, color: Color) -> void:
	var k := Kit.new()
	var phase := 0.32 + i * 1.81
	var fall := func(u: float, v: float) -> Vector3:
		var row := v * 30.0
		var x := (u - 0.5) * 0.225
		if row >= 12.0 and row <= 18.0:
			var a := (row - 12.0) * PI / 6.0
			return Vector3(x, -0.01 + 0.0123 * sin(a), -0.0123 * cos(a))
		var front := row > 18.0
		var side := 1.0 if front else -1.0
		var t := (row - 18.0) / 12.0 if front else (12.0 - row) / 12.0
		var gather := smoothstep(0.0, 0.63, t)
		var wave := sin(u * TAU * 3.6 + phase + t * (0.79 - u)) + 0.26 * sin(u * 47.0 + phase)
		x += t * (0.003 * sin(u * 8.0 + phase) + 0.003 * side * sin(phase))
		var y := -0.01 - (drop * (1.0 if front else 0.68) - 0.01) * t
		y += t * (0.004 * sin(u * 18.0 + phase) + 0.008 * (u - 0.5) * cos(phase))
		return Vector3(x, y, side * (0.0123 + t * 0.004) + gather * (0.011 * wave + 0.002 * sin(t * 6.0 + u)))
	var terry := P.m(k, &"terry", color)
	k.sheet(32, 30, fall, Kit.HERE, terry, Vector2(0.245, drop * 1.7), 0.0028)
	# Interpolate the actual cloth vertices to keep the woven bands flush
	# through every fold. Wide binding at the cut end and a paired stripe.
	var stripe := Color("819980") if i == 0 else Color("e5d7bc")
	for end: int in [0, 30]:
		var step := 1 if end == 0 else -1
		for band: Vector2 in [Vector2(0, 0.008), Vector2(0.021, 0.024), Vector2(0.026, 0.033)]:
			var length := drop * (0.68 if end == 0 else 1.0) - 0.01
			var hem := func(u: float, v: float) -> Vector3:
				var inset := lerpf(band.x, band.y, v if end == 0 else 1.0 - v) * 12.0 / length
				var row := floori(inset)
				var a: Vector3 = fall.call(u, (end + step * row) / 30.0)
				var b: Vector3 = fall.call(u, (end + step * (row + 1)) / 30.0)
				return a.lerp(b, inset - row) + Vector3(0, 0, -step * 0.00065)
			k.sheet(32, 1, hem, Kit.HERE, P.m(k, &"cotton", color.darkened(0.10) if band.x == 0 else stripe), Vector2(0.225, band.y - band.x))
	var folded := k.build(parent, "TerryFolds")
	if Kit.keep:
		var shadow := Kit.new()
		shadow.sheet(10, 5, fall, Kit.HERE, terry, Vector2(0.225, drop * 1.7), 0.0028)
		folded.set_meta(&"kit", shadow)


static func shelf(root: Node3D) -> void:
	var k := Kit.new()
	var oak := P.m(k, &"oak")
	var size := Vector3(0.66, 0.025, 0.18)
	var centre := Vector3(2.45, P.SHELF_TOP - 0.0125, -4.88)
	P.board(k, root, size, centre, &"oak", Color.WHITE, 0.004)
	# A small bullnose on the front edge. Nothing projects above the bottles' landing.
	k.tube([Vector3(2.124, 1.368, -4.791), Vector3(2.776, 1.368, -4.791)], 0.0027,
			Kit.HERE, P.m(k, &"oak", Color("e8cfaf")), false, 1, 9)
	var shade: Kit = Kit.new() if Kit.keep else null
	if shade: shade.box(size, centre, oak, 0)
	for x: float in [2.23, 2.67]:
		# The sill ends at x = 2.21. Leave 4 mm to the first backplate.
		var wall := Vector3(x, 1.279, -4.995)
		var foot := Vector3(x, 1.356, -4.903)
		var brass := P.m(k, &"brass")
		k.extrude(Kit.round_rect(0.032, 0.156, 0.011, 4), 0.010, wall, brass, 0.0015)
		k.slab(Vector3(0.032, 0.010, 0.19), 0.009, foot, brass, 0.0015)
		# The curved web is open behind. Both ends bury into the flanges.
		var brace := [[0, 0], [0.012, 0.007], [0.037, 0.049], [0.064, 0.077],
				[0.098, 0.101], [0.137, 0.117], [0.158, 0.125], [0.161, 0.137],
				[0.117, 0.137], [0.093, 0.118], [0.052, 0.088], [0.022, 0.06], [0, 0.053]]
		var base := Kit.put(x, 1.218, -4.992, -90)
		k.extrude(brace, 0.013, base, brass, 0.0017)
		# Slotted screws face the room and the underside of the board.
		for screw: Transform3D in [Kit.put(x, 1.212, -4.991, 0, 90) * Kit.put(0, 0, 0, 18),
				Kit.put(x, 1.311, -4.991, 0, 90) * Kit.put(0, 0, 0, -47), Kit.put(x, 1.352, -4.821, 24, 180)]:
			k.lathe([[0.004, 0], [0.004, 0.0015], [0.0032, 0.0027], [0, 0.0027]],
					screw, P.m(k, &"brass"), 0, 12)
			k.box(Vector3(0.0058, 0.0003, 0.0008), screw * Kit.put(0, 0.0027, 0), P.m(k, &"black_metal"), 0)
		if shade:
			shade.box(Vector3(0.032, 0.156, 0.01), wall, oak, 0)
			shade.box(Vector3(0.032, 0.010, 0.19), foot, oak, 0)
			shade.extrude([[0, 0], [0.06, 0.075], [0.16, 0.125], [0.16, 0.137],
					[0.117, 0.137], [0.052, 0.088], [0, 0.053]], 0.013, base, oak, 0)
	var shelf_mesh := k.build(root, "BottleShelf")
	if shade: shelf_mesh.set_meta(&"kit", shade)


static func basket(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BASKET)
	var wicker := P.m(k, &"wicker", Color(1.32, 1.35, 1.32))
	var size := Vector2(0.40, 0.38)
	# Parallel inside and outside walls. The rounded floor tucks under the
	# weave without the corners of a square board poking through the foot.
	KitchenParts.loft(k, size, 0.09, [[-0.029, 0.003], [-0.019, 0.003], [-0.018, 0.014],
			[-0.001, 0.515], [-0.001, 0.532], [-0.005, 0.536], [-0.014, 0.534],
			[-0.014, 0.521], [-0.030, 0.016]], Kit.HERE, wicker, 0, 8)
	k.slab(Vector3(0.36, 0.02, 0.34), 0.07, Vector3(0, 0.01, 0), wicker, 0.002)
	P.solid(root, Vector3(0.35, 0.02, 0.33), k.frame * Kit.put(0, 0.01, 0), &"wicker")
	for x: float in [-0.19, 0.19]:
		P.solid(root, Vector3(0.02, 0.51, 0.30), k.frame * Kit.put(x, 0.275, 0), &"wicker")
	for z: float in [-0.18, 0.18]:
		P.solid(root, Vector3(0.35, 0.51, 0.02), k.frame * Kit.put(0, 0.275, z), &"wicker")
	# Cane uprights and pairs of binding reeds run around the heel and shoulder.
	var reed := Color("c19368")
	for q: Vector2 in Kit.round_rect(0.40, 0.38, 0.09, 3):
		var n := (q - q.clamp(Vector2(-0.11, -0.10), Vector2(0.11, 0.10))).normalized()
		var a := q - n * 0.019
		var b := q - n * 0.002
		k.tube([Vector3(a.x, 0.011, a.y), Vector3(b.x, 0.523, b.y)], 0.0032, Kit.HERE,
				P.m(k, &"birch", reed), false, 0, 7)
	for h: float in [0.011, 0.021, 0.448, 0.456]:
		var inset := 0.017 - h * 0.033
		P.ring(k, 0.40 - 2 * inset, 0.38 - 2 * inset, 0.09 - inset, h, Vector3.ZERO,
				P.m(k, &"birch", reed), 0.005 if h < 0.10 else 0.004)
	_liner(k)
	# Each pin lies on the actual lid axis. The fixed strap curls over the
	# basket and the moving leaf of the hinge wraps onto the lid.
	for z: float in [-0.084, 0.084]:
		k.lathe([[0, -0.019], [0.004, -0.019], [0.005, -0.017], [0.005, 0.017],
				[0.004, 0.019], [0, 0.019]], Kit.put(0.20, 0.548, z, 0, 90), P.m(k, &"brass"), 0, 12)
		k.extrude([[0, -0.003], [0.009, -0.006], [0.011, -0.039], [0.014, -0.039],
				[0.014, -0.005], [0.010, -0.002], [0, 0.002]], 0.024,
				Kit.put(0.20, 0.548, z), P.m(k, &"brass"), 0.0007)
		k.cylinder(0.003, 0.019, Kit.put(0.196, 0.516, z, 0, 0, -90), P.m(k, &"brass"), 0.0006)
	var basket_mesh := k.build(root, "LaundryBasket")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = k.frame
		KitchenParts.loft(shade, size, 0.09, [[-0.018, 0], [0, 0.482], [0.01, 0.49], [0.01, 0.54],
				[-0.018, 0.545], [-0.029, 0.02]], Kit.HERE, wicker, 0, 4, true)
		basket_mesh.set_meta(&"kit", shade)
	_basket_lid(root)


## Keep the flat stretches evenly sampled as well as the four corners.
## The same stations describe the lining, its turned edge and the stripe.
static func _liner(k: Kit) -> void:
	k.slab(Vector3(0.345, 0.003, 0.325), 0.062, Vector3(0, 0.021, 0), P.m(k, &"linen", P.CREAM), 0.001)
	var rim := PackedVector2Array()
	var outline := Kit.round_rect(0.4, 0.38, 0.09, 7)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var count := 14 if a.distance_to(b) > 0.1 else 1
		for j in count:
			rim.append(a.lerp(b, float(j) / count))
	var n := rim.size()
	var folds := func(u: float, v: float) -> Vector3:
		var i := roundi(u * n) % n
		var q := rim[i]
		var out := (q - q.clamp(Vector2(-0.11, -0.10), Vector2(0.11, 0.10))).normalized()
		var a := TAU * i / n
		var pleat := sin(18 * a + sin(8 * a)) + 0.44 * sin(29 * a)
		var hem := 0.481 + 0.007 * sin(5 * a) + 0.004 * sin(11 * a + 0.75)
		var depth := 0.012 + 0.003 * pleat
		var crown := 0.548 - 0.006 * smoothstep(0.11, 0.18, q.x)
		var path := [Vector2(-0.031, 0.021), Vector2(-0.032 + 0.004 * pleat, 0.21),
				Vector2(-0.024 + 0.003 * pleat, 0.46), Vector2(-0.018, 0.528),
				Vector2(-0.013, crown - 0.003), Vector2(-0.008, crown), Vector2(0.001, crown),
				Vector2(0.008, crown - 0.005), Vector2(0.010 + pleat * 0.0015, 0.525),
				Vector2(depth, hem + 0.016), Vector2(depth, hem + 0.010), Vector2(depth, hem + 0.005),
				Vector2(depth + 0.001, hem + 0.002), Vector2(depth - 0.001, hem)]
		var p: Vector2 = path[roundi(v)]
		q += out * p.x
		return Vector3(q.x, p.y, -q.y)
	for section: Vector2i in [Vector2i(0, 9), Vector2i(9, 10), Vector2i(10, 11), Vector2i(11, 13)]:
		var fabric := func(u: float, v: float) -> Vector3:
			return folds.call(u, lerpf(section.x, section.y, v))
		var dye := P.CREAM
		if section.x == 9: dye = P.SAGE
		if section.x == 11: dye = P.CREAM.darkened(0.12)
		var height := 0.55 if section.x == 0 else 0.006
		k.sheet(n, section.y - section.x, fabric, Kit.HERE, P.m(k, &"linen", dye), Vector2(1.39, height), 0.0015)


static func _basket_lid(root: Node3D) -> void:
	# Hinge on the aisle side: the raised lid then clears the towels on the west wall.
	var lid := Leaf.hinge(root, "BasketLid", Kit.put(P.BASKET.x + 0.20, 0.548, P.BASKET.z), Vector3.BACK, -100, 0.65)
	var k := Kit.new()
	var wicker := P.m(k, &"wicker", Color(1.32, 1.35, 1.32))
	var centre := Vector3(-0.2055, 0.0115, 0)
	k.slab(Vector3(0.401, 0.023, 0.392), 0.085, centre, wicker, 0.004)
	P.ring(k, 0.395, 0.386, 0.082, 0.016, Vector3(centre.x, 0, 0),
			P.m(k, &"birch", Color("c19368")), 0.004)
	P.ring(k, 0.319, 0.310, 0.044, 0.022, Vector3(centre.x, 0, 0),
			P.m(k, &"birch", Color("e3bd88")), 0.0037)
	P.ring(k, 0.331, 0.322, 0.050, 0.022, Vector3(centre.x, 0, 0),
			P.m(k, &"birch", Color("bd8f64")), 0.0028)
	for z: float in [-0.084, 0.084]:
		k.extrude([[-0.037, 0.022], [-0.006, 0.022], [-0.005, 0.001], [-0.001, 0.001],
				[-0.003, 0.023], [-0.006, 0.025], [-0.037, 0.025]], 0.014,
				Kit.put(0, 0, z), P.m(k, &"brass"), 0.0006)
		k.cylinder(0.003, 0.002, Vector3(-0.029, 0.024, z), P.m(k, &"brass"), 0.0005)
	# A broad leather loop with riveted ends. Leave a real handhold underneath.
	var loop := [[-0.056, 0.022], [-0.036, 0.022], [-0.022, 0.043], [-0.015, 0.046],
			[0.015, 0.046], [0.022, 0.043], [0.036, 0.022], [0.056, 0.022], [0.056, 0.026],
			[0.039, 0.026], [0.024, 0.047], [0.016, 0.05], [-0.016, 0.05], [-0.024, 0.047],
			[-0.039, 0.026], [-0.056, 0.026]]
	k.extrude(loop, 0.021, Kit.put(-0.20, 0, 0), P.m(k, &"leather", Color("f3cca6")), 0.0008)
	for x: float in [-0.247, -0.153]:
		k.lathe([[0.004, 0], [0.004, 0.001], [0.003, 0.002], [0, 0.0023]],
				Vector3(x, 0.0255, 0), P.m(k, &"brass"), 0, 10)
	var lid_mesh := k.build(lid, "WovenLid")
	if Kit.keep:
		var shade := Kit.new()
		shade.extrude(Kit.round_rect(0.401, 0.392, 0.085, 3), 0.023,
				Kit.put(centre.x, centre.y, 0, 0, -90), wicker, 0)
		shade.extrude(loop, 0.021, Kit.put(-0.20, 0, 0), wicker, 0)
		lid_mesh.set_meta(&"kit", shade)
	lid.solid(Vector3(0.39, 0.023, 0.37), Vector3(-0.20, 0.0115, 0), &"wood", Mats.color("wicker"))
	lid.handle = Vector3(-0.20, 0.048, 0)
	lid.falls = 2.0


## Splayed oak legs with a turned collar at each stretcher. The horizontal
## rings leave a flat contact patch at the floor despite the lean.
static func _stool(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.STOOL)
	k.slab(Vector3(0.30, 0.032, 0.30), 0.035, Vector3(0, 0.304, 0), P.m(k, &"oak"), 0.006)
	P.solid(root, Vector3(0.30, 0.032, 0.30), k.frame * Kit.put(0, 0.304, 0), &"oak")
	# A dark bead on the edge, with two glue lines in the three-board top.
	P.ring(k, 0.299, 0.299, 0.0345, 0.299, Vector3.ZERO, P.m(k, &"oak", Color("bf9771")), 0.0014)
	for z: float in [-0.052, 0.048]:
		k.box(Vector3(0.287, 0.0003, 0.00075), Vector3(0, 0.32, z), P.m(k, &"oak", Color("c6a482")), 0)
	var shade: Kit = Kit.new() if Kit.keep else null
	if shade:
		shade.frame = k.frame
		shade.extrude(Kit.round_rect(0.30, 0.30, 0.035, 3), 0.032, Kit.put(0, 0.304, 0, 0, -90), Mats.of(&"oak"), 0)
	var profile: Array[Vector2] = [
		Vector2(0.012, 0.003), Vector2(0.014, 0.006), Vector2(0.014, 0.009),
		Vector2(0.011, 0.018), Vector2(0.011, 0.027), Vector2(0.013, 0.064),
		Vector2(0.012, 0.075), Vector2(0.016, 0.081), Vector2(0.016, 0.085),
		Vector2(0.014, 0.088), Vector2(0.016, 0.094), Vector2(0.016, 0.107),
		Vector2(0.014, 0.112), Vector2(0.016, 0.115), Vector2(0.016, 0.119),
		Vector2(0.012, 0.125), Vector2(0.012, 0.140), Vector2(0.015, 0.193),
		Vector2(0.017, 0.218), Vector2(0.015, 0.229), Vector2(0.013, 0.235),
		Vector2(0.018, 0.241), Vector2(0.018, 0.246), Vector2(0.015, 0.250),
		Vector2(0.015, 0.254), Vector2(0.018, 0.258), Vector2(0.018, 0.290)
	]
	for x: float in [-0.115, 0.115]:
		for z: float in [-0.115, 0.115]:
			var leg := func(u: float, v: float) -> Vector3:
				var p := profile[roundi(u * (profile.size() - 1))]
				var centre := Vector2(x, z) * lerpf(1.25, 1.0, p.y / 0.288)
				var q := centre + Vector2.from_angle(-TAU * v) * p.x
				return Vector3(q.x, p.y, q.y)
			k.sheet(profile.size() - 1, 14, leg, Kit.HERE, P.m(k, &"oak"), Vector2(0.29, 0.095))
			P.solid(root, Vector3(0.032, 0.288, 0.032), k.frame * Kit.put(x * 1.12, 0.144, z * 1.12), &"oak")
			# Rubber glides meet the tiles on a level sole. Contrasting end
			# grain marks the pegs that pin both aprons to each leg.
			k.lathe([[0.011, 0], [0.0135, 0.001], [0.0135, 0.004], [0.012, 0.0045]],
					Vector3(x * 1.247, 0, z * 1.247), P.m(k, &"rubber", Color("655d51")), 0, 14)
			for side: Vector3 in [Vector3(signf(x), 0, 0), Vector3(0, 0, signf(z))]:
				var peg := Vector3(x * 1.015, 0.271, z * 1.015)
				k.tube([peg + side * 0.015, peg + side * 0.0185], 0.0036, Kit.HERE,
						P.m(k, &"birch", Color("d6ab7c")), false, 1, 10)
			if shade:
				var post := func(u: float, v: float) -> Vector3:
					var centre := Vector2(x, z) * lerpf(1.25, 1.0, u)
					var q := centre + Vector2.from_angle(-TAU * v) * lerpf(0.013, 0.017, u)
					return Vector3(q.x, 0.289 * u, q.y)
				shade.sheet(1, 8, post, Kit.HERE, Mats.of(&"oak"))
			# A flush wedged tenon above each leg, visible around the folded towel.
			k.cylinder(0.009, 0.001, Vector3(x, 0.3193, z), P.m(k, &"oak", Color("b99e81")), 0.0002)
			k.box(Vector3(0.017, 0.0006, 0.002), Kit.put(x, 0.3203, z, 32 * signf(x * z) + x * 27), P.m(k, &"birch"), 0.0)
		k.lathe([[0.008, -0.134], [0.008, -0.110], [0.011, -0.104], [0.011, -0.099],
				[0.007, -0.093], [0.009, 0.0], [0.007, 0.093], [0.011, 0.099],
				[0.011, 0.104], [0.008, 0.110], [0.008, 0.134]],
				Kit.put(x * 1.163, 0.10, 0, 0, 90), P.m(k, &"oak"), 0.001, 10)
		# Shallow scallops leave the centre of the seat clear beneath.
		var apron := [[-0.116, 0.289], [-0.116, 0.257], [-0.085, 0.257], [-0.075, 0.264],
				[-0.058, 0.269], [0.0, 0.273], [0.058, 0.269], [0.075, 0.264],
				[0.085, 0.257], [0.116, 0.257], [0.116, 0.289]]
		k.extrude(apron, 0.015, Kit.put(x, 0, 0, 90), P.m(k, &"oak"), 0.0015)
		k.extrude(apron, 0.015, Kit.put(0, 0, x), P.m(k, &"oak"), 0.0015)
		if shade:
			var wood := Mats.of(&"oak")
			shade.tube([Vector3(x * 1.163, 0.1, -0.134), Vector3(x * 1.163, 0.1, 0.134)], 0.009, Kit.HERE, wood, false, 0, 6)
			shade.extrude(apron, 0.015, Kit.put(x, 0, 0, 90), wood, 0)
			shade.extrude(apron, 0.015, Kit.put(0, 0, x), wood, 0)
	var seat := k.build(root, "SmallStool")
	if shade: seat.set_meta(&"kit", shade)


static func floor_things(root: Node3D) -> void:
	_mat(root)
	_stool(root)
	var k := Kit.new()
	k.frame = Kit.put(2.54, 0, -2.83)
	var shade: Kit = Kit.new() if Kit.keep else null
	if shade: shade.frame = k.frame
	# Two shells meet at a fine rolled seam. Preserve the original sole,
	# foot contacts and the narrow gap under the scales.
	var enamel := Color(0.83, 0.85, 0.81)
	var sole := Vector3(0.30, 0.035, 0.28)
	var centre := Vector3(0, 0.0265, 0)
	P.solid(root, sole, k.frame * Kit.put(0, centre.y, 0), &"gloss", enamel)
	k.slab(Vector3(0.295, 0.010, 0.275), 0.024, Vector3(0, 0.014, 0), P.m(k, &"gloss", enamel.darkened(0.2)), 0.002)
	k.slab(Vector3(0.298, 0.003, 0.278), 0.025, Vector3(0, 0.019, 0), P.m(k, &"brushed_metal"), 0.0007)
	k.slab(Vector3(0.30, 0.024, 0.28), 0.026, Vector3(0, 0.032, 0), P.m(k, &"gloss", enamel), 0.005)
	if shade:
		shade.extrude(Kit.round_rect(0.30, 0.28, 0.025, 3), sole.y, Kit.put(0, centre.y, 0, 0, -90), Mats.of(&"gloss"), 0)
	for x: float in [-0.11, 0.11]:
		for z: float in [-0.10, 0.10]:
			var rubber := P.m(k, &"rubber")
			var foot := Vector3(0.024, 0.009, 0.024)
			P.solid(root, foot, k.frame * Kit.put(x, 0.0045, z), &"rubber")
			k.lathe([[0.010, 0], [0.012, 0.001], [0.012, 0.006], [0.011, 0.007], [0.012, 0.010]],
					Vector3(x, 0, z), rubber, 0, 14)
			if shade: shade.box(foot, Vector3(x, 0.0045, z), rubber, 0)
	for x: float in [-0.075, 0.075]:
		var pad := Vector3(0.105, 0.003, 0.17)
		var at := Vector3(x, 0.0455, 0.03)
		k.slab(pad, 0.012, at, P.m(k, &"rubber", P.SAGE), 0.001)
		if shade: shade.box(pad, at, Mats.of(&"rubber"), 0)
		for i in 24:
			var z := 0.03 + (i - 11.5) * 0.0066
			var w := 0.044 - maxf(absf(z - 0.03) - 0.060, 0.0) * 0.4
			k.tube([Vector3(x - w, 0.0466, z), Vector3(x + w, 0.0466, z)], 0.0015,
					Kit.HERE, P.m(k, &"rubber", P.SAGE.lightened(0.04)), false, 1, 7)
	_scale_face(k)
	var scales := k.build(root, "MechanicalScales")
	if shade: scales.set_meta(&"kit", shade)


## Printed marks share one surface and sit behind the copper needle. The
## unloaded scale rests at zero at the left end of the graduated arc.
static func _scale_face(k: Kit) -> void:
	var centre := Vector3(0, 0, -0.093)
	KitchenParts.loft(k, Vector2(0.117, 0.058), 0.011, [[0, 0.0435], [0, 0.047], [-0.001, 0.048],
			[-0.0028, 0.048], [-0.0035, 0.047], [-0.0035, 0.044]],
			centre, P.m(k, &"brushed_metal"), 0, 5)
	k.slab(Vector3(0.111, 0.002, 0.052), 0.008, centre + Vector3.UP * 0.0445,
			P.m(k, &"gloss", Color("fff8dc")), 0.0004)
	var ink := P.m(k, &"black_metal")
	var pivot := centre + Vector3(0, 0.0457, 0.019)
	var previous := Vector3.ZERO
	for i in 61:
		var a := deg_to_rad(64.0 * (i / 30.0 - 1.0))
		var d := Vector3(sin(a), 0, -cos(a))
		var edge := pivot + d * 0.035
		if i > 0: _stroke(k, previous, edge, 0.00035, ink)
		previous = edge
		var major := i % 10 == 0
		var h := 0.005 if major else (0.003 if i % 5 == 0 else 0.0017)
		_stroke(k, edge - d * h, edge, 0.0008 if major else 0.00045, ink)
		if major: _numerals(k, pivot + d * 0.041, str(i * 2), ink)
	k.extrude([[-0.0014, -0.003], [0.0014, -0.003], [0.0009, 0.018], [0, 0.035], [-0.0009, 0.018]],
			0.0007, Kit.put(0, 0.0465, pivot.z, 64, -90), P.m(k, &"copper"), 0)
	k.lathe([[0.003, 0], [0.003, 0.0015], [0.0023, 0.002], [0, 0.002]], pivot,
			P.m(k, &"brushed_metal"), 0, 12)


static func _stroke(k: Kit, a: Vector3, b: Vector3, width: float, ink: Material) -> void:
	var side := (b - a).cross(Vector3.UP).normalized() * (width * 0.5)
	k.quad(a - side, b - side, b + side, a + side, ink)


static func _numerals(k: Kit, centre: Vector3, digits: String, ink: Material) -> void:
	# Single stroke figures on a 3 x 5 grid, ordered left to right.
	const LINES := {"0": [1, 3, 9, 13, 11, 5, 1], "1": [3, 1, 13],
			"2": [3, 1, 5, 8, 12, 14], "4": [2, 6, 8, 14],
			"6": [2, 3, 9, 13, 11, 8, 6], "8": [6, 3, 1, 5, 8, 6, 9, 13, 11, 8]}
	for i in digits.length():
		var origin := centre + Vector3((i - 0.5 * (digits.length() - 1)) * 0.0037, 0, 0)
		var last := Vector3.ZERO
		for point: int in LINES[digits.substr(i, 1)]:
			var p := origin + Vector3(point % 3 - 1, 0, floori(point / 3.0) - 2) * 0.00115
			if last != Vector3.ZERO: _stroke(k, last, p, 0.00048, ink)
			last = p


static func _mat(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.MAT)
	var size := Vector3(0.58, 0.014, 0.64)
	var centre := Vector3(0, 0.007, 0)
	k.slab(size, 0.022, centre, P.m(k, &"terry", P.CREAM), 0.005)
	P.solid(root, size, k.frame * Kit.put(0, 0.007, 0), &"terry", P.CREAM)
	# Full, low ribs sink into the backing on all four edges. The crests wander
	# slightly across the mat and flatten where feet have pressed the pile.
	for row in 22:
		var rib := func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 0.538
			var z := (row + v - 11.0) * 0.024
			var wave := sin(13.0 * u + 11.0 * z) + 0.6 * sin(34.0 * u - 8.0 * z)
			z += 0.0018 * wave
			x += 0.002 * sin(47.0 * z + 1.6 * u)
			var wear := smoothstep(0.035, 0.17, Vector2(absf(x) - 0.085, z - 0.025).length())
			var edge := smoothstep(0.0, 0.047, minf(u, 1.0 - u))
			var high := 0.005 + 0.002 * wear + 0.0007 * wave + 0.0006 * sin(37.0 * u + 1.1 * row)
			var pile := pow(maxf(0, sin(PI * v)), 0.55)
			return Vector3(x, 0.0128 + high * edge * pile, z)
		var cream := P.CREAM.darkened(0.025 * (sin(row * 4.7) + 1.0))
		k.sheet(40, 6, rib, Kit.HERE, P.m(k, &"terry", cream), Vector2(0.538, 0.03))
	# Paired sage stripes share the palette and spacing of the hanging towels.
	for s: float in [-1, 1]:
		for band: Vector2 in [Vector2(0.272, 0.282), Vector2(0.287, 0.290)]:
			var stripe := func(u: float, v: float) -> Vector3:
				var z := s * (lerpf(band.x, band.y, v if s > 0 else 1.0 - v) + 0.0009 * sin(12 * u + s))
				var crest := minf(sin(PI * v), 1.0) * smoothstep(0.0, 0.03, minf(u, 1.0 - u))
				return Vector3((u - 0.5) * 0.552, 0.0138 + 0.0018 * crest, z)
			k.sheet(34, 4, stripe, Kit.HERE, P.m(k, &"cotton", P.SAGE), Vector2(0.552, band.y - band.x))
	P.ring(k, 0.571, 0.631, 0.018, 0.012, Vector3.ZERO, P.m(k, &"cotton", P.CREAM.darkened(0.12)), 0.004)
	var mat_mesh := k.build(root, "LoopPileBathMat")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = k.frame
		shade.extrude(Kit.round_rect(0.58, 0.64, 0.022, 3), 0.017, Kit.put(0, 0.0085, 0, 0, -90), Mats.of(&"terry"), 0)
		mat_mesh.set_meta(&"kit", shade)

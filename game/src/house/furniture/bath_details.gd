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
	P.board(k, root, Vector3(0.66, 0.025, 0.18), Vector3(2.45, P.SHELF_TOP - 0.0125, -4.88), &"oak")
	for x: float in [2.20, 2.68]:
		k.tube([Vector3(x, 1.17, -4.973), Vector3(x, 1.30, -4.85), Vector3(x, 1.36, -4.82)], 0.008, Kit.HERE, P.m(k, &"brass"), false)
		k.box(Vector3(0.026, 0.19, 0.008), Vector3(x, 1.26, -4.976), P.m(k, &"brass"))
		for y: float in [1.19, 1.33]:
			k.sphere(0.003, Vector3(x, y, -4.97), P.m(k, &"black_metal"), 8)
	k.build(root, "BottleShelf")


static func basket(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BASKET)
	P.loft(k, Vector2(0.40, 0.38), 0.09, [[-0.025, 0.015], [-0.018, 0], [0, 0.52], [0, 0.54], [-0.012, 0.54], [-0.014, 0.025], [-0.035, 0.020]], Vector3.ZERO, P.m(k, &"wicker"), true)
	P.ring(k, 0.406, 0.386, 0.09, 0.53, Vector3.ZERO, P.m(k, &"wicker"), 0.009)
	P.board(k, root, Vector3(0.35, 0.02, 0.33), Vector3(0, 0.01, 0), &"wicker")
	for x: float in [-0.19, 0.19]:
		P.solid(root, Vector3(0.02, 0.51, 0.30), k.frame * Kit.put(x, 0.275, 0), &"wicker")
	for z: float in [-0.18, 0.18]:
		P.solid(root, Vector3(0.35, 0.51, 0.02), k.frame * Kit.put(0, 0.275, z), &"wicker")
	# A cloth liner curls over the rim; it belongs to the basket rather than the props list.
	P.loft(k, Vector2(0.385, 0.365), 0.08, [[-0.004, 0.46], [0.004, 0.525], [0.016, 0.536], [0.021, 0.50]], Vector3.ZERO, P.m(k, &"linen", P.CREAM))
	k.build(root, "LaundryBasket")
	# Hinge on the aisle side: the raised lid then clears the towels on the west wall.
	var lid := Leaf.hinge(root, "BasketLid", Kit.put(P.BASKET.x + 0.20, 0.548, P.BASKET.z), Vector3.BACK, -100, 0.65)
	k = Kit.new()
	k.slab(Vector3(0.412, 0.023, 0.392), 0.085, Vector3(-0.20, 0.0115, 0), P.m(k, &"wicker"), 0.004)
	k.tube([Vector3(-0.235, 0.022, 0), Vector3(-0.224, 0.048, 0), Vector3(-0.176, 0.048, 0), Vector3(-0.165, 0.022, 0)], 0.007, Kit.HERE, P.m(k, &"leather", Color(0.43, 0.27, 0.16)))
	k.build(lid, "WovenLid")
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
	var profile: Array[Vector2] = [
		Vector2(0.012, 0.0), Vector2(0.014, 0.004), Vector2(0.014, 0.009),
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
			# A flush wedged tenon above each leg, visible around the folded towel.
			k.cylinder(0.009, 0.001, Vector3(x, 0.3193, z), P.m(k, &"oak", Color("b99e81")), 0.0002)
			k.box(Vector3(0.017, 0.0006, 0.002), Kit.put(x, 0.3203, z, 32), P.m(k, &"birch"), 0.0)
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
	k.build(root, "SmallStool")


static func floor_things(root: Node3D) -> void:
	_mat(root)
	_stool(root)
	var k := Kit.new()
	P.board(k, root, Vector3(0.30, 0.035, 0.28), Vector3(2.54, 0.0265, -2.83), &"gloss", Color(0.83, 0.85, 0.81), 0.012)
	for x: float in [2.43, 2.65]:
		for z: float in [-2.93, -2.73]:
			P.board(k, root, Vector3(0.024, 0.009, 0.024), Vector3(x, 0.0045, z), &"rubber")
	for x: float in [2.465, 2.615]:
		k.slab(Vector3(0.105, 0.003, 0.17), 0.012, Vector3(x, 0.0455, -2.80), P.m(k, &"rubber", P.SAGE))
	k.box(Vector3(0.095, 0.003, 0.038), Vector3(2.54, 0.046, -2.925), P.m(k, &"porcelain"))
	for i in 11:
		k.box(Vector3(0.001, 0.0005, 0.007 if i % 5 else 0.013), Vector3(2.5 + i * 0.008, 0.0477, -2.925), P.m(k, &"black_metal"), 0)
	k.rod(Vector3(2.54, 0.048, -2.936), Vector3(2.558, 0.048, -2.918), 0.001, P.m(k, &"copper"))
	k.build(root, "MechanicalScales")


static func _mat(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.MAT)
	P.board(k, root, Vector3(0.58, 0.014, 0.64), Vector3(0, 0.007, 0), &"terry", P.CREAM, 0.006)
	# Low loops catch grazing light at cat height; 768 tufts merge into one mesh.
	for row in 32:
		for col in 24:
			var x := -0.275 + col * 0.024
			var z := -0.303 + row * 0.0195
			var h := 0.008 + 0.002 * sin(col * 2.1 + row * 1.7)
			k.tube([Vector3(x - 0.003, 0.014, z), Vector3(x, 0.014 + h, z + 0.002), Vector3(x + 0.003, 0.014, z + 0.003)], 0.0014, Kit.HERE, P.m(k, &"terry", P.CREAM), false, 0, 4)
	P.ring(k, 0.572, 0.632, 0.02, 0.014, Vector3.ZERO, P.m(k, &"cotton", P.CREAM.darkened(0.12)), 0.003)
	k.build(root, "LoopPileBathMat")

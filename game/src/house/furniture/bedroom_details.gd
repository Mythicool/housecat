class_name BedroomDetails
extends RefCounted
## Mismatched bedside tables, the chair nobody sits on, and useful small climbing places.

const P := preload("res://src/house/furniture/bedroom_parts.gd")


static func bedsides(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.LEFT)
	var shade := _table_shadow(k.frame)
	P.shelf(root, k, Vector3(0.44, 0.028, 0.42), Kit.put(0, P.LEFT_TOP - 0.014, 0), &"oak")
	k.slab(Vector3(0.421, 0.008, 0.401), 0.008, Vector3(0, 0.530, 0), P.m(k, &"oak", Color("c9ad94")), 0.002)
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.16, 0.16]:
			_bedpost(root, k, shade, x, z, true)
		_table_bead(k, Kit.put(signf(x) * 0.190, 0.460, 0, signf(x) * 90), 0.126, 0.057)
	P.shelf(root, k, Vector3(0.38, 0.018, 0.34), Kit.put(0, 0.175, 0), &"oak")
	P.block(root, k, Vector3(0.38, 0.14, 0.33), Kit.put(0, 0.46, 0), &"oak")
	# Inset face fits between the stiles with a fine reveal on all sides.
	k.extrude(Kit.round_rect(0.309, 0.120, 0.004, 2), 0.018, Vector3(0, 0.46, 0.173), P.m(k, &"oak", Color("ebd2b9")), 0.0025)
	_table_bead(k, Kit.put(0, 0.46, 0.182), 0.142, 0.048)
	_drop_ring(k)
	var oak := k.build(root, "OakBedside")
	if shade:
		var wood := Mats.of(&"oak")
		shade.box(Vector3(0.44, 0.028, 0.42), Vector3(0, 0.546, 0), wood, 0.0)
		shade.box(Vector3(0.38, 0.018, 0.34), Vector3(0, 0.175, 0), wood, 0.0)
		shade.box(Vector3(0.38, 0.142, 0.347), Vector3(0, 0.461, 0.0085), wood, 0.0)
		oak.set_meta(&"kit", shade)
	k = Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.RIGHT)
	shade = _table_shadow(k.frame)
	P.shelf(root, k, Vector3(0.46, 0.026, 0.43), Kit.put(0, P.RIGHT_TOP - 0.013, 0), &"painted_wood", P.PAINT)
	P.shelf(root, k, Vector3(0.39, 0.020, 0.36), Kit.put(0, 0.235, 0), &"painted_wood", P.PAINT)
	for x: float in [-0.185, 0.185]:
		for z: float in [-0.165, 0.165]:
			_bedpost(root, k, shade, x, z, false)
		k.extrude(Kit.round_rect(0.294, 0.045, 0.0), 0.017, Kit.put(x, 0.461, 0, 90),
				P.m(k, &"painted_wood", P.PAINT), 0.0015)
	k.slab(Vector3(0.433, 0.009, 0.406), 0.007, Vector3(0, 0.486, 0),
			P.m(k, &"painted_wood", P.PAINT.darkened(0.12)), 0.002)
	for z: float in [-0.185, 0.185]:
		P.block(root, k, Vector3(0.37, 0.046, 0.018), Kit.put(0, 0.46, z), &"painted_wood", P.PAINT)
	k.trim([[0, 0], [0.002, 0], [0.003, 0.002], [0.003, 0.004], [0, 0.006]],
			[Vector3(-0.184, 0.440, 0.193), Vector3(0.184, 0.440, 0.193)],
			Vector3.UP, P.m(k, &"painted_wood", P.PAINT.lightened(0.15)), false, 0.0)
	for x: float in [-0.172, 0.172]:
		for y: float in [0.450, 0.472]:
			k.lathe([[0.0035, 0], [0.0035, 0.001], [0, 0.0015]], Kit.put(x, y, 0.1935, 0, 90),
					P.m(k, &"birch", Color("d8c5aa")), 0.0, 8)
	# Uneven slivers of the birch show through the old painted edge.
	for i in 6:
		var x: float = [-0.199, -0.166, -0.140, -0.137, 0.064, 0.198][i]
		var y := 0.505 + 0.004 * sin(3.9 * i)
		var w := 0.011 + 0.010 * cos(i * 2.7)
		k.extrude([[0, 0], [-w * 0.12, -0.0012], [w * 0.36, -0.002], [w, -0.001], [w * 0.6, 0]],
				0.0006, Vector3(x, y, 0.215), P.m(k, &"birch", Color("d4b392")), 0.0001)
	var painted := k.build(root, "PaintedBedside")
	if shade:
		var wood := Mats.of(&"painted_wood")
		shade.box(Vector3(0.46, 0.026, 0.43), Vector3(0, 0.502, 0), wood, 0.0)
		shade.box(Vector3(0.39, 0.020, 0.36), Vector3(0, 0.235, 0), wood, 0.0)
		for z: float in [-0.185, 0.185]:
			shade.box(Vector3(0.37, 0.052, 0.018), Vector3(0, 0.463, z), wood, 0.0)
		for x: float in [-0.185, 0.185]:
			shade.box(Vector3(0.017, 0.052, 0.294), Vector3(x, 0.463, 0), wood, 0.0)
		painted.set_meta(&"kit", shade)
	P.lamp(root, Kit.put(3.36, P.LEFT_TOP, -0.62), &"bed_left", true)
	P.lamp(root, Kit.put(6.05, P.RIGHT_TOP, -0.59), &"bed_right", false)


static func _table_shadow(f: Transform3D) -> Kit:
	if not Kit.keep: return null
	var shade := Kit.new()
	shade.frame = f
	return shade


# A turned older oak stand and a simple tapered birch one. Retain the
# original contact boxes and keep the open space under both shelves.
static func _bedpost(root: Node3D, k: Kit, shade: Kit, x: float, z: float, oak: bool) -> void:
	var wood := &"oak" if oak else &"birch"
	var h := 0.532 if oak else 0.489
	var at := Kit.put(x, 0, z)
	var shelf := 0.175 if oak else 0.235
	var shoulder := 0.389 if oak else 0.436
	var profile := [[0.017, 0.0], [0.017, 0.007], [0.020, 0.012], [0.020, 0.017],
			[0.014, 0.026], [0.017, 0.148], [0.021, 0.155], [0.018, 0.161],
			[0.018, 0.189], [0.021, 0.195], [0.016, 0.202], [0.014, 0.218],
			[0.019, 0.329], [0.015, 0.347], [0.022, 0.363], [0.022, 0.372],
			[0.017, 0.382], [0.019, 0.392]] if oak else [
			[0.014, 0.0], [0.014, 0.009], [0.016, 0.012], [0.019, 0.215],
			[0.017, 0.224], [0.017, 0.246], [0.019, 0.252], [0.021, 0.439]]
	var path := []
	var radii := []
	for p: Array in profile:
		path.append(Vector3(0, p[1], 0))
		radii.append(p[0])
	k.tube(path, radii, at, P.m(k, wood), false, 0, 10)
	var square := &"oak" if oak else &"painted_wood"
	var finish := Color.WHITE if oak else P.PAINT
	k.extrude(Kit.round_rect(0.044, 0.034, 0.0), 0.044, Vector3(x, shelf, z), P.m(k, square, finish), 0.0015)
	k.extrude(Kit.round_rect(0.044, h - shoulder, 0.0), 0.044, Vector3(x, (h + shoulder) * 0.5, z), P.m(k, square, finish), 0.002, true)
	if z > 0:
		k.lathe([[0.004, 0], [0.004, 0.001], [0, 0.0015]], Kit.put(x, shelf, z + 0.0215, 0, 90),
				P.m(k, wood, Color("c4a280")), 0.0, 8)
	if shade:
		shade.tube([Vector3.ZERO, Vector3.UP * shelf, Vector3.UP * shoulder],
				[0.016, 0.018, 0.020], at, Mats.of(wood), false, 0, 7)
		shade.box(Vector3(0.044, h - shoulder, 0.044), Vector3(x, (h + shoulder) * 0.5, z), Mats.of(wood), 0.0)
	Kit.solid(root, Vector3(0.044, h, 0.044), k.frame * Kit.put(x, h * 0.5, z), &"wood", Mats.color(wood))


static func _table_bead(k: Kit, at: Transform3D, w: float, h: float) -> void:
	var path := [at * Vector3(-w, -h, 0), at * Vector3(w, -h, 0),
			at * Vector3(w, h, 0), at * Vector3(-w, h, 0)]
	k.trim([[0.004, -0.001], [0.003, 0.0015], [0.001, 0.003], [-0.001, 0.003],
			[-0.004, -0.001]], path, at.basis.z, P.m(k, &"oak", Color("dbc3a3")), true, 0.0)


static func _drop_ring(k: Kit) -> void:
	# The ring hangs from a horizontal pivot through the rosette.
	k.lathe([[0.015, 0], [0.016, 0.002], [0.015, 0.004], [0.011, 0.004], [0.008, 0.006],
			[0.006, 0.011], [0.005, 0.015], [0, 0.017]], Kit.put(0, 0.480, 0.181, 0, 90),
			P.m(k, &"brass", Color("dcb690")), 0.0, 18)
	var loop := []
	for i in 25:
		var angle := i * TAU / 24.0
		loop.append(Vector3(0.025 * sin(angle), 0.025 * (cos(angle) - 1.0), 0))
	k.tube(loop, 0.0032, Kit.put(0, 0.480, 0.193, 0, 5), P.m(k, &"brass"), false, 0, 7)


static func chair(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(5.94, 0, 4.03, -12)
	k.frame = f
	var shade := _table_shadow(f)
	var walnut := Mats.of(&"walnut")
	P.shelf(root, k, Vector3(0.46, 0.032, 0.45), Kit.put(0, 0.441, 0), &"walnut")
	if shade: shade.box(Vector3(0.46, 0.032, 0.45), Vector3(0, 0.441, 0), walnut, 0.0)
	for x: float in [-0.185, 0.185]:
		for z: float in [-0.17, 0.17]:
			var foot := Kit.put(x, 0, z)
			k.lathe([[0.016, 0], [0.017, 0.007], [0.017, 0.012], [0.015, 0.016],
					[0.020, 0.159], [0.021, 0.168], [0.021, 0.193], [0.019, 0.198],
					[0.024, 0.374], [0.022, 0.380], [0.024, 0.386], [0.024, 0.426]],
					foot, P.m(k, &"walnut"), 0, 10)
			if shade: shade.tube([Vector3.ZERO, Vector3.UP * 0.425], [0.016, 0.024], foot, walnut, false, 0, 7)
			Kit.solid(root, Vector3(0.044, 0.425, 0.044), f * Kit.put(x, 0.2125, z), &"wood", Mats.color(&"walnut"))
		P.block(root, k, Vector3(0.028, 0.51, 0.028), Kit.put(x, 0.685, 0.184), &"walnut")
		k.rod(Vector3(x, 0.18, -0.17), Vector3(x, 0.18, 0.17), 0.011, P.m(k, &"walnut"))
		k.extrude(Kit.round_rect(0.312, 0.034, 0.0), 0.017, Kit.put(x, 0.409, 0, 90), P.m(k, &"walnut"), 0.002)
		if shade:
			shade.box(Vector3(0.028, 0.51, 0.028), Vector3(x, 0.685, 0.184), walnut, 0.0)
			shade.box(Vector3(0.021, 0.021, 0.34), Vector3(x, 0.18, 0), walnut, 0.0)
			shade.box(Vector3(0.017, 0.034, 0.312), Vector3(x, 0.409, 0), walnut, 0.0)
	for z: float in [-0.17, 0.17]:
		k.extrude(Kit.round_rect(0.34, 0.034, 0.0), 0.017, Vector3(0, 0.409, z), P.m(k, &"walnut"), 0.002)
		if shade: shade.box(Vector3(0.34, 0.034, 0.017), Vector3(0, 0.409, z), walnut, 0.0)
	for y: float in [0.69, 0.88]:
		P.block(root, k, Vector3(0.39, 0.060, 0.025), Kit.put(0, y, 0.184), &"walnut")
		if shade: shade.box(Vector3(0.39, 0.060, 0.025), Vector3(0, y, 0.184), walnut, 0.0)
	for side: float in [-1.0, 1.0]:
		_jeans(k, shade, side)
	_folded_shirt(k, shade)
	_cardigan(k, shade)
	var chair_mesh := k.build(root, "ChairAndAbandonedClothes")
	if shade: chair_mesh.set_meta(&"kit", shade)
	Kit.solid(root, Vector3(0.36, 0.12, 0.33), f * Kit.put(0, 0.50, -0.02), &"fabric", Mats.color(&"cotton", P.CREAM))
	root.set_meta("scratch", true)


static func _jeans(k: Kit, shade: Kit, side: float) -> void:
	# The same folded leg crosses the seat, wraps its front corner, then
	# hangs freely. Each row gives the height, depth and bend angle.
	var bend := [Vector3(0.475, 0.125, 0), Vector3(0.475, 0.085, 0),
			Vector3(0.475, 0.006, 0), Vector3(0.475, -0.074, 0), Vector3(0.475, -0.160, 0),
			Vector3(0.476, -0.206, 0), Vector3(0.475, -0.224, 12), Vector3(0.471, -0.237, 34),
			Vector3(0.463, -0.247, 58), Vector3(0.451, -0.252, 78), Vector3(0.435, -0.254, 90),
			Vector3(0.408, -0.255, 90), Vector3(0.373, -0.257, 90), Vector3(0.335, -0.259, 90),
			Vector3(0.299, -0.260, 90), Vector3(0.254, -0.257, 90), Vector3(0.210, -0.251, 90),
			Vector3(0.187, -0.248, 90), Vector3(0.178, -0.247, 90)]
	var leg := func(u: float, v: float) -> Vector3:
		var row: Vector3 = bend[roundi(v * 18.0)]
		var n := Vector3(0, cos(deg_to_rad(row.z)), -sin(deg_to_rad(row.z)))
		var a := TAU * u
		var drop := smoothstep(0.32, 0.95, v)
		var flare := 0.093 - 0.019 * drop + 0.002 * cos(v * 12.0 + side)
		var mid := side * (0.088 + drop * 0.012) - 0.010 * drop + side * sin(6.0 * v) * 0.004
		var x := -sin(a)
		var crease := 0.008 * sin(7.7 * x + 4.3 * v + side) + 0.003 * cos(14.2 * x - 5.0 * v)
		var lift := (0.018 - 0.006 * drop) * cos(a) + (0.16 + 0.84 * drop) * crease
		var y := row.x + drop * (0.011 * side + 0.008 * x + 0.003 * sin(a * 3.0 + side))
		return Vector3(mid + x * flare, y, row.y + drop * side * 0.005) + n * lift
	k.sheet(28, 18, leg, Kit.HERE, P.m(k, &"cotton", P.BLUE), Vector2(0.38, 0.67))
	if shade: shade.sheet(8, 9, leg, Kit.HERE, Mats.of(&"cotton"))
	# Rolled selvedge and gold topstitching follow the sampled denim exactly.
	for seam: int in [6, 22]:
		var line := []
		for j in range(3, 19): line.append(leg.call(seam / 28.0, j / 18.0))
		k.tube(line, 0.002, Kit.HERE, P.m(k, &"cotton", P.BLUE.darkened(0.26)), false, 0, 5)
		var thread := []
		for p: Vector3 in line: thread.append(p + Vector3.FORWARD * 0.0018)
		k.tube(thread, 0.00065, Kit.HERE, P.m(k, &"cotton", Color("bf9563")), false, 0, 4)
	var cuff := func(u: float, v: float) -> Vector3:
		var bottom: Vector3 = leg.call(u, 1.0)
		var top: Vector3 = leg.call(u, 16.0 / 18.0)
		var out := Vector3(-sin(TAU * u), 0, -cos(TAU * u))
		var a := v * PI
		return bottom.lerp(top, absf(2.0 * v - 1.0)) + 0.003 * (out * cos(a) - Vector3.UP * sin(a))
	k.sheet(28, 4, cuff, Kit.HERE, P.m(k, &"cotton", P.BLUE.lightened(0.23)), Vector2(0.34, 0.072))
	var rim := []
	for j in 29: rim.append(cuff.call(j / 28.0, 0.0))
	k.tube(rim, 0.0017, Kit.HERE, P.m(k, &"cotton", P.BLUE.lightened(0.12)), false, 0, 4)
	# A dark fold inside the opening stops daylight passing straight through the trousers.
	var inner := func(u: float, v: float) -> Vector3:
		var p: Vector3 = cuff.call(u, 1.0)
		var q: Vector3 = cuff.call(fposmod(0.5 - u, 1.0), 1.0)
		return p.lerp(q, 0.49 * v) + Vector3.UP * (0.033 * v)
	k.sheet(28, 1, inner, Kit.HERE, P.m(k, &"cotton", P.BLUE.darkened(0.58)), Vector2(0.34, 0.04))


static func _folded_shirt(k: Kit, shade: Kit) -> void:
	# The waistband sits behind the fold, joining the two open ends of the jeans.
	k.extrude(Kit.round_rect(0.374, 0.049, 0.016, 3), 0.041, Kit.put(0, 0.477, 0.106, 0, -90),
			P.m(k, &"cotton", P.BLUE.darkened(0.09)), 0.009)
	var fold := Kit.put(0.012, 0.490, -0.036, 4)
	k.extrude(Kit.round_rect(0.331, 0.295, 0.028, 4), 0.027, fold * Kit.put(0, 0.012, 0, -2, -90),
			P.m(k, &"cotton", P.CREAM.darkened(0.09)), 0.011)
	# Concentrate the cloth rows at the rolled edges. The flatter underside
	# carries the second fold all the way out to the corners of the first.
	var chest := func(u: float, v: float) -> Vector3:
		var x := sin((u - 0.5) * PI)
		var a := v * TAU
		var z := -signf(cos(a)) * pow(absf(cos(a)), 0.70)
		var soft := pow(maxf(0.0, 1.0 - pow(x, 8)), 0.32)
		var wave := 0.002 * sin(7.0 * x + 2.1 * z) + 0.001 * sin(9.1 * z - 3.7 * x)
		var y := 0.034 + wave + 0.015 * signf(sin(a)) * pow(absf(sin(a)), 0.57) * soft
		return Vector3(x * (0.164 - 0.012 * pow(z, 8)), y, z * (0.137 + 0.011 * soft))
	var surface := k._grid(20, 18, chest, k.frame * fold, P.m(k, &"cotton", P.CREAM),
			k._offset(), Vector2(0.33, 0.62), false)
	if shade: shade.box(Vector3(0.334, 0.051, 0.30), fold * Kit.put(0, 0.025, 0), Mats.of(&"cotton"), 0.0)
	# Ribbed neck and short button band follow the surface of the chest.
	var top := func(x: float, z: float) -> Vector3:
		var v := acos(-signf(z) * pow(absf(z), 1.0 / 0.70)) / TAU
		var p := _on_cloth(surface[0], 20, 18, asin(x) / PI + 0.5, v)
		return p + Vector3.UP * 0.0009
	var neck := func(u: float, v: float) -> Vector3:
		var x := sin(TAU * u) * (0.42 - v * 0.075)
		var z := 0.47 - cos(TAU * u) * (0.38 - v * 0.08)
		var p: Vector3 = top.call(x, z)
		return p + Vector3.UP * (0.006 * sin(PI * v))
	k.sheet(28, 4, neck, fold, P.m(k, &"knit", P.CREAM.darkened(0.07)), Vector2(0.40, 0.021))
	var facing := func(u: float, v: float) -> Vector3:
		var x := sin(TAU * u) * 0.345 * (1.0 - 0.999 * v)
		var z := 0.47 - cos(TAU * u) * 0.30 * (1.0 - 0.999 * v)
		return top.call(x, z)
	k.sheet(28, 4, facing, fold, P.m(k, &"cotton", P.CREAM.darkened(0.26)), Vector2(0.34, 0.052))
	var band := func(u: float, v: float) -> Vector3:
		return top.call(0.15 * (0.5 - u), 0.12 - v * 0.72)
	k.sheet(2, 9, band, fold, P.m(k, &"cotton", P.CREAM.darkened(0.10)), Vector2(0.024, 0.108), 0.002)
	for j in 3:
		var button: Vector3 = band.call(0.5, 0.20 + j * 0.32)
		k.lathe([[0.006, -0.001], [0.006, 0.002], [0.004, 0.003], [0, 0.002]], fold * Transform3D(Basis.IDENTITY, button),
				P.m(k, &"walnut", Color("ccaa7c")), 0, 10)


# Interpolate the same two triangles that Kit emits for each cloth cell.
# Trim and fasteners can then follow even the low points of a crease.
static func _on_cloth(points: PackedVector3Array, cols: int, rows: int, u: float, v: float) -> Vector3:
	var x := clampf(u, 0, 1) * cols
	var y := clampf(v, 0, 1) * rows
	var col := mini(cols - 1, floori(x))
	var row := mini(rows - 1, floori(y))
	var base := row * (cols + 1) + col
	x -= col
	y -= row
	var corner := points[base + 1] if x > y else points[base + cols + 1]
	return points[base] * (1.0 - maxf(x, y)) + points[base + cols + 2] * minf(x, y) + corner * absf(x - y)


static func _cardigan(k: Kit, shade: Kit) -> void:
	var cloth := PackedVector3Array()
	var drape := func(u: float, v: float) -> Vector3:
		var across := 2.0 * u - 1.0
		var fall := maxf(0.0, absf(v - 0.50) - 0.125) / 0.375
		var a := smoothstep(0.375, 0.625, v) * PI
		var x := across * (0.186 - 0.023 * fall) + 0.011 * sin(v * 7.2)
		var lift := 0.029 * smoothstep(0.126, 0.162, absf(x))
		var fold := 0.008 * sin(4.0 * PI * across + 3.1 * v) + 0.004 * cos(18.0 * across + 4.2 * v)
		var y := 0.895 + 0.022 * sin(a) + lift * (1.0 - fall)
		y -= fall * (0.365 + 0.030 * across + 0.017 * sin(3.5 * across)) * (1.0 if v < 0.5 else 0.86)
		var z := 0.184 - (0.032 + (fold + 0.005) * sqrt(fall)) * cos(a)
		var p := Vector3(x, y, z)
		cloth.append(p)
		return p
	k.sheet(26, 32, drape, Kit.HERE, P.m(k, &"knit", P.WOOL), Vector2(0.39, 0.81), 0.005)
	var on := func(u: float, v: float) -> Vector3:
		return _on_cloth(cloth, 26, 32, u, v)
	if shade: shade.sheet(12, 16, on, Kit.HERE, Mats.of(&"knit"))
	# The front folds meet below a soft V. A dark triangle of lining shows between them.
	var facing := func(u: float, v: float) -> Vector3:
		var width := 0.167 * smoothstep(0.0, 1.0, v) + 0.010
		var p: Vector3 = on.call(0.5 + (u - 0.5) * 2.0 * width, 0.225 + 0.195 * v)
		return p + Vector3.FORWARD * 0.0014
	k.sheet(12, 9, facing, Kit.HERE, P.m(k, &"knit", P.WOOL.darkened(0.47)), Vector2(0.14, 0.15))
	for side: float in [-1.0, 1.0]:
		var band := func(u: float, v: float) -> Vector3:
			var turn := smoothstep(0.536, 1.0, v)
			var x := 0.5 + side * (0.025 + 0.167 * turn) + (u - 0.5) * 0.052
			var p: Vector3 = on.call(x, 0.420 * v)
			return p + Vector3.FORWARD * (0.002 + (0.004 + 0.003 * turn) * sin(PI * u))
		k.sheet(4, 20, band, Kit.HERE, P.m(k, &"knit", P.WOOL.lightened(0.049)), Vector2(0.021, 0.38), 0.004)
		_wool_arm(k, shade, side)
	for j in 4:
		var p: Vector3 = on.call(0.493, 0.0625 + 0.055 * j)
		var button := Kit.put(p.x, p.y, p.z - 0.004, 0, -90)
		k.lathe([[0.008, 0], [0.010, 0.002], [0.010, 0.004], [0.008, 0.006], [0, 0.005]],
				button, P.m(k, &"walnut", Color("bf946e")), 0.0, 12)
		for dx: float in [-0.0014, 0.0014]:
			k.tube([Vector3(dx, 0.005, -0.002), Vector3(dx, 0.006, 0.002)], 0.00075, button,
					P.m(k, &"cotton", P.CREAM), false, 0, 4)
	for v: float in [0, 1]:
		var hem := []
		for j in 27: hem.append(on.call(j / 26.0, v))
		k.tube(hem, 0.005, Kit.HERE, P.m(k, &"knit", P.WOOL.darkened(0.15)), false, 0, 6)


static func _wool_arm(k: Kit, shade: Kit, side: float) -> void:
	# One sleeve bunches on the folded shirt, the other falls beside the seat.
	var wrist := Vector3(0.089, 0.569, 0.033) if side > 0 else Vector3(-0.274, 0.389, 0.051)
	var up := Vector3(0.85, 0.18, 0.46).normalized() if side > 0 else Vector3(-0.05, 1.0, 0.18).normalized()
	var elbow := Vector3(0.201, 0.668, 0.109) if side > 0 else Vector3(-0.256, 0.615, 0.102)
	var bend := Vector3(0.189, 0.634, 0.091) if side > 0 else Vector3(-0.262, 0.557, 0.089)
	var arm := [Vector3(side * 0.124, 0.897, 0.175), Vector3(side * 0.154, 0.879, 0.158),
			Vector3(side * 0.181, 0.845, 0.137), Vector3(side * 0.195, 0.794, 0.124),
			elbow.lerp(Vector3(side * 0.195, 0.794, 0.124), 0.36), elbow, bend,
			wrist + up * 0.082, wrist + up * 0.069, wrist + up * 0.055, wrist + up * 0.032]
	k.tube(arm, [0.019, 0.045, 0.051, 0.049, 0.046, 0.049, 0.046, 0.043, 0.046, 0.043, 0.035],
			Kit.HERE, P.m(k, &"knit", P.WOOL), false, 0, 14)
	if shade:
		shade.tube([arm[0], arm[2], arm[4], arm[6], wrist], [0.030, 0.051, 0.048, 0.044, 0.037],
				Kit.HERE, Mats.of(&"knit"), false, 0, 7)
	var cuff := Transform3D(Basis(Quaternion(Vector3.UP, up)), wrist)
	k.lathe([[0, 0.082], [0.022, 0.052], [0.032, 0.009]], cuff, P.m(k, &"knit", P.WOOL.darkened(0.56)), 0.0, 16)
	k.lathe([[0.032, 0.009], [0.032, 0.001], [0.035, -0.001], [0.039, 0.003],
			[0.039, 0.032], [0.041, 0.048], [0.039, 0.051], [0.034, 0.051]],
			cuff, P.m(k, &"knit", P.WOOL.darkened(0.14)), 0.0, 16)


const MAT_RADII := [0.023, 0.065, 0.079, 0.110, 0.124, 0.174, 0.193, 0.214,
	0.296, 0.340, 0.387, 0.435, 0.482, 0.530, 0.554, 0.569, 0.59, 0.617,
	0.670, 0.686, 0.705, 0.730, 0.746, 0.773]
const CENTRE_WAVE := [0.037, 0.062, 0.077, 0.074, 0.062]
const RIM_WAVE := [0.018, 0.035, 0.027, 0.015]


# The colour changes share the same edge samples. Rounded ridges between
# rows give the stitches height without leaving bare backing between cords.
static func _medallion(edge: int, angle: float) -> float:
	var petal := 0.5 - 0.5 * cos(12.0 * angle)
	var wave := 0.5 - 0.5 * cos(24.0 * angle)
	var radius: float = MAT_RADII[edge]
	if edge >= 3 and edge <= 7:
		radius += CENTRE_WAVE[edge - 3] * petal
	if edge >= 16 and edge <= 19:
		radius += RIM_WAVE[edge - 16] * wave
	return radius


static func rug(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(4.63, 0, 2.85)
	k.frame = f
	var clay := Color("c68661")
	var ink := Color("608388")
	var sand := Color("e6c395")
	var ivory := P.CREAM
	var yarn := [clay, sand, ivory, ink, clay, sand, ink, ivory, Color("eed9b6"),
		ivory, Color("f4e6ca"), ivory, Color("ecdab9"), sand, ink, ivory, clay, ivory,
		sand, ink, ivory, clay, sand]
	k.lathe([[0.0, 0.001], [0.772, 0.001], [0.780, 0.005], [0.780, 0.009],
		[0.775, 0.012], [0.770, 0.0085], [0.021, 0.0085], [0.021, 0.012], [0.0, 0.012]],
		Kit.HERE, P.m(k, &"sisal", ink), 0.0, 144)
	for i in yarn.size():
		var surface := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := lerpf(_medallion(i, a), _medallion(i + 1, a), v)
			var height := 0.0091 + (0.0024 + 0.00045 * sin(36 * a + i)) * sin(PI * v)
			return Vector3(r * cos(a), height, -r * sin(a))
		var length := TAU * _medallion(i + 1, PI / 48)
		k.sheet(144, 2, surface, Kit.HERE, P.m(k, &"sisal", yarn[i]), Vector2(length, 0.034))
	# Small overcast stitches cross the binding on the outside of the rug.
	var thread := P.m(k, &"linen", Color("e5ccb0"))
	for i in 168:
		var a := TAU * i / 168.0
		var at := Kit.put(0, 0, 0, rad_to_deg(a))
		k.tube([Vector3(0.766, 0.009, -0.002), Vector3(0.773, 0.012, -0.001),
			Vector3(0.777, 0.0115, 0), Vector3(0.78, 0.009, 0.001), Vector3(0.780, 0.003, 0.002)],
			0.00115, at, thread, false, 0, 4)
	var mat := k.build(root, "RoundBraidedRug")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = f
		shade.cylinder(0.78, 0.011, Kit.HERE, Mats.of(&"sisal"), 0.0)
		mat.set_meta(&"kit", shade)
	# Strips closely follow the circle, with no invisible square corners to trip on.
	for strip: int in 25:
		var x := (strip - 12) * 0.0624
		var edge := minf(absf(x) + 0.0312, 0.7799)
		var depth := 2.0 * sqrt(0.78 * 0.78 - edge * edge)
		var solid := Kit.solid(root, Vector3(0.0624, 0.012, depth), f * Kit.put(x, 0.006, 0), &"carpet", Mats.color(&"sisal", P.CREAM))
		solid.set_meta("scratch", true)


const LINER_RADII := [0.132, 0.135, 0.160, 0.173, 0.178, 0.183, 0.19, 0.203, 0.210, 0.212, 0.209, 0.207, 0.206, 0.207, 0.207, 0.206]
const LINER_HEIGHTS := [0.023, 0.046, 0.258, 0.385, 0.429, 0.445, 0.453, 0.454, 0.450, 0.443, 0.404, 0.376, 0.37, 0.364, 0.36, 0.352]


# Radii trace one continuous fold up the inside, over the lip, then out.
# Keep the fabric outside the cane even at the troughs of the gathers.
static func _liner(a: float, row: int) -> Vector3:
	var flute := cos(16.0 * a + 0.27 * sin(a * 5.0))
	var edge := sin(5.0 * a + 1.0) * 0.005 + 0.003 * cos(9.0 * a)
	var r: float = LINER_RADII[row] + flute * (0.003 if row < 6 else 0.0017 if row < 10 else 0.0042)
	var y: float = LINER_HEIGHTS[row] + (edge if row >= 10 else edge * 0.22)
	return Vector3(cos(a) * r, y, -sin(a) * r)


static func _laundry_strap(k: Kit, side: float) -> void:
	# Dark leather loops fastened through the body below the edge of the liner.
	var strap := func(u: float, v: float) -> Vector3:
		var a := PI * v
		var offset := (u - 0.5) * 0.019
		return Vector3(side * (0.191 + 0.052 * sin(a)),
			0.319 + (0.107 + offset) * sin(a), side * (0.054 + offset) * cos(a))
	k.sheet(2, 24, strap, Kit.HERE, P.m(k, &"leather", Color("854d35")), Vector2(0.019, 0.267), 0.004)
	var twine := P.m(k, &"linen", Color("dbb688"))
	for u: float in [0.09, 0.91]:
		var stitch := []
		for i in 25: stitch.append(strap.call(u, i / 24.0))
		k.tube(stitch, 0.0009, Kit.HERE, twine, false, 0, 5)
	for sign_: float in [-1, 1]:
		var f := Kit.put(0.191 * side, 0.313, sign_ * 0.054, 90.0 * side)
		k.slab(Vector3(0.024, 0.010, 0.057), 0.011, f * Kit.put(0, 0, -0.003, 0, 90), P.m(k, &"leather", Color("854d35")), 0.0015)
		k.cylinder(0.005, 0.003, f * Kit.put(0, -0.010, 0.002, 0, 90), P.m(k, &"brass"), 0.0008)


static func basket(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(6.08, 0, 3.15)
	k.frame = f
	var profile := [[0, 0.001], [0.147, 0.001], [0.15, 0.012], [0.20, 0.43], [0.205, 0.445],
		[0.192, 0.445], [0.185, 0.43], [0.138, 0.023], [0, 0.023]]
	k.lathe(profile, Kit.HERE, P.m(k, &"wicker"), 0.003, 48)
	Kit.solid(root, Vector3(0.28, 0.022, 0.28), f * Kit.put(0, 0.011, 0), &"wood", Mats.color(&"wicker"))
	# Short wall boxes form an open ring; the cat can actually get inside.
	for i: int in 16:
		var a := i * TAU / 16.0
		Kit.solid(root, Vector3(0.076, 0.42, 0.025), f * Kit.put(sin(a) * 0.18, 0.23, cos(a) * 0.18, rad_to_deg(a)), &"wood", Mats.color(&"wicker"))
	for y: float in [0.012, 0.023, 0.272, 0.28]:
		var r := 0.15 + 0.12 * (y - 0.012)
		k.lathe([[r, y - 0.004], [r + 0.004, y - 0.002], [r + 0.004, y + 0.002], [r, y + 0.004]],
			Kit.HERE, P.m(k, &"birch", Color("aa7046")), 0.001, 48)
	for band: Array in [[0, 11, P.CREAM], [11, 12, P.BLUE], [12, 13, P.CREAM], [13, 14, P.BLUE], [14, 15, P.CREAM]]:
		var rows: int = band[1] - band[0]
		k.sheet(96, rows, func(u: float, v: float) -> Vector3:
			return _liner(TAU * u, band[0] + roundi(v * rows)),
			Kit.HERE, P.m(k, &"linen", band[2]), Vector2(1.28, maxf(0.005, 0.039 * rows)), 0.0)
	var hem := []
	for i in 97: hem.append(_liner(TAU * i / 96.0, 15))
	k.tube(hem, 0.0024, Kit.HERE, P.m(k, &"linen", P.CREAM), false, 0, 6)
	k.cylinder(0.136, 0.003, Vector3(0, 0.022, 0), P.m(k, &"linen", P.CREAM), 0.001)
	for side: float in [-1, 1]: _laundry_strap(k, side)
	var mesh := k.build(root, "OpenLaundryBasket")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = f
		shade.lathe([[0, 0.0], [0.15, 0.0], [0.212, 0.447], [0.18, 0.447], [0.135, 0.023], [0, 0.023]],
			Kit.HERE, Mats.of(&"wicker"), 0.0, 20)
		mesh.set_meta(&"kit", shade)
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
		var at := Kit.put(4.25 + i * 0.78, 1.65 + i * 0.035, -0.956)
		Kit.solid(root, Vector3(0.47, 0.55, 0.029), at, &"wood", Mats.color(&"oak"))
		# The hanger is recessed in the plaster. Start the moulding at the wall face.
		k.frame = at.translated_local(Vector3(0, 0, 0.016))
		var frame := _ring(0.211, 0.251)
		k.trim([[0.024, 0], [0.024, 0.020], [0.021, 0.024], [0.016, 0.024],
			[0.014, 0.021], [0.006, 0.018], [0.004, 0.020], [0.001, 0.020], [0, 0.018], [0, 0.010]],
			frame, Vector3.BACK, P.m(k, &"oak", Color("bc9575")), true, 0.0009)
		k.trim([[0.041, 0.013], [0.004, 0.013], [0, 0.009], [0, 0.003]], _ring(0.174, 0.211),
			Vector3.BACK, P.m(k, &"paper", P.CREAM), true, 0)
		# Offset the second plate within the print coordinates so the lake stays level
		# across the wall, even though the right frame hangs 35 mm higher.
		k.frame = k.frame.translated_local(Vector3(-0.175, -0.212 - 0.035 * i, 0))
		_lake(k, i)
	k.build(root, "FixedWoodcutPictures")


static func _ring(x: float, y: float) -> Array:
	return [Vector3(-x, -y, 0), Vector3(x, -y, 0), Vector3(x, y, 0), Vector3(-x, y, 0)]


## Flat ink shapes, in millimetres from the lower left of the first print. A whole pair
## shares one paper surface. Layering single faces avoids thick sides and hidden backs.
static func _cut(k: Kit, layer: int, ink: Color, xy: Array) -> void:
	var uv := PackedVector2Array()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedVector4Array()
	for j in range(0, xy.size(), 2):
		var p := Vector2(xy[j], xy[j + 1]) * 0.001
		uv.append(Vector2(p.x, -p.y))
		points.append(Vector3(p.x, p.y, 0.004 + layer * 0.00032))
		normals.append(Vector3.BACK)
		tangents.append(Vector4(1, 0, 0, 1))
	var indices := Geometry2D.triangulate_polygon(uv)
	var triangles := PackedVector3Array()
	# The V flip reverses the winding. Keep the front of every ink shape facing the bed.
	for j in range(0, indices.size(), 3):
		var a := indices[j]
		var b := indices[j + 1]
		var c := indices[j + 2]
		var front := (uv[b] - uv[a]).cross(uv[c] - uv[a]) > 0.0
		triangles.append(Vector3(a, b, c) if front else Vector3(a, c, b))
	k.raw(P.m(k, &"paper", ink), k.frame, points, normals, tangents, uv, triangles)


## Broken silhouettes of spruce boughs. Each tree is a single cut with a few snow flecks.
static func _spruce(k: Kit, x: float, base: float, h: float, layer: int, ink: Color) -> void:
	var outline := [x, base + h]
	var right := []
	for tier in range(1, 7):
		var y := base + h * (1.0 - tier * 0.138)
		var w := h * (0.024 + 0.025 * tier)
		var l := w * (1.0 + 0.12 * sin(x + tier * 2.1))
		var r := w * (1.0 + 0.14 * cos(x + tier * 3.3))
		outline.append_array([x - l, y, x - l * 0.43, y + h * 0.034])
		right.push_front([x + r * 0.36, y + h * 0.025, x + r, y - h * 0.015])
		if h > 140 and tier % 2 == 0:
			_cut(k, layer + 1, Color("d6dcd1"), [x - l, y, x - l * 0.50, y + h * 0.08, x - l * 0.59, y + h * 0.038])
	outline.append_array([x - 3, base + h * 0.18, x - 4, base, x + 4, base, x + 3, base + h * 0.18])
	for part: Array in right: outline.append_array(part)
	_cut(k, layer, ink, outline)


static func _lake(k: Kit, panel: int) -> void:
	var lo := panel * 35
	var hi := lo + 424
	var snow := Color("ede8d6")
	var fir := Color("203e42")
	var ochre := Color("e99c53")
	_cut(k, 0, Color("8aa6ae"), [0, lo, 350, lo, 350, hi, 0, hi])
	_cut(k, 1, Color("bfd0c8"), [0, 159, 350, 159, 350, 340, 200, 330, 128, 337, 0, 332])
	_cut(k, 2, Color("edd3b2"), [0, 159, 350, 159, 350, 280, 252, 291, 214, 281, 140, 287, 0, 272])
	if panel == 0:
		# The high shore. Snow breaks over the ridge, and a pair of birds crosses the pass.
		_cut(k, 3, snow, [0, 355, 46, 359, 61, 368, 102, 368, 124, 360, 201, 355])
		_cut(k, 4, Color("748a97"), [0, 159, 350, 159, 350, 222, 288, 249, 238, 238, 166, 302, 145, 294, 120, 310, 40, 251, 0, 239])
		_cut(k, 5, snow, [46, 255, 120, 310, 145, 294, 166, 302, 222, 252, 168, 280, 160, 269, 122, 296, 115, 276, 104, 283])
		_cut(k, 6, Color("43646a"), [0, 159, 350, 159, 350, 182, 240, 202, 169, 201, 102, 229, 0, 254])
		_cut(k, 4, fir, [229, 332, 244, 327, 252, 318, 262, 324, 279, 324, 265, 321, 251, 312, 241, 324])
		_cut(k, 4, fir, [289, 351, 303, 346, 319, 351, 304, 342])
	else:
		# The lower shore. A single disk of winter light and its broken reflection.
		var sun := []
		for j in 32:
			var a := j * TAU / 32.0
			sun.append_array([136 + 46 * cos(a), 303 + 46 * sin(a)])
		_cut(k, 3, ochre, sun)
		_cut(k, 4, snow, [0, 278, 202, 280, 163, 286, 116, 286, 88, 295, 52, 288, 0, 289])
		_cut(k, 5, Color("748a97"), [0, 159, 350, 159, 350, 282, 315, 266, 294, 270, 212, 224, 140, 211, 57, 228, 0, 222])
		_cut(k, 6, Color("43646a"), [0, 159, 350, 159, 350, 237, 321, 240, 222, 196, 149, 185, 117, 195, 0, 182])
		_cut(k, 12, fir, [350, 390, 310, 399, 284, 420, 291, 402, 247, 416, 214, 415, 248, 410, 271, 394, 246, 394, 293, 381, 305, 387, 350, 374])
		_cut(k, 12, fir, [350, 338, 322, 360, 310, 376, 313, 359, 285, 374, 268, 372, 293, 359, 274, 354, 315, 349, 350, 326])
	_cut(k, 7, Color("537f88"), [0, lo, 350, lo, 350, 165, 0, 165])
	_cut(k, 8, Color("9abdb8"), [0, 139, 91, 134, 162, 141, 315, 138, 350, 141, 350, 164, 0, 164])
	for n in 6:
		var x := 54 + (n * 91 + panel * 44) % 238
		var y := 155 - n * 13
		_cut(k, 9, snow, [x - 34, y, x + 4, y + 2, x + 39, y - 1, x - 14, y - 2])
	if panel == 0:
		_cut(k, 10, Color("426067"), [0, 0, 350, 0, 350, 43, 220, 70, 182, 66, 144, 94, 0, 127])
		_spruce(k, 135, 59, 171, 11, Color("325557"))
		_spruce(k, 62, 37, 318, 12, fir)
		_spruce(k, 188, 50, 79, 12, fir)
		_cut(k, 14, snow, [0, 0, 350, 0, 350, 26, 307, 38, 268, 35, 190, 60, 108, 51, 0, 72])
	else:
		for n in 7:
			var x := 136 + 10 * sin(n * 2.4)
			var y := 161 - n * 14
			var w := 42 - 4 * n
			_cut(k, 10, ochre, [x - w, y, x + 9, y + 3, x + w, y, x + 2, y - 4])
		_cut(k, 11, Color("426067"), [40, lo, 350, lo, 350, 155, 305, 128, 269, 108, 238, 111, 207, 77, 164, 68])
		_spruce(k, 235, 81, 108, 12, Color("325557"))
		_spruce(k, 299, 70, 222, 12, fir)
		_cut(k, 14, snow, [100, lo, 350, lo, 350, 99, 309, 84, 232, 81, 169, 50])

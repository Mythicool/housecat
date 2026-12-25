class_name BedroomBed
extends RefCounted
## A low oak bed: separate rails and legs preserve the 20 cm crawl space.

const P := preload("res://src/house/furniture/bedroom_parts.gd")


# Preserve the opening under the rails and every gap through the headboard
# in the room's shadow mesh. Small pegs and edge mouldings can share their
# board's silhouette.
static func _shadow(f: Transform3D) -> Kit:
	if not Kit.keep: return null
	var shade := Kit.new()
	shade.frame = f
	return shade


static func _finish(root: Node3D, k: Kit, shade: Kit, title: String) -> void:
	var part := k.build(root, title)
	if shade: part.set_meta(&"kit", shade)


static func _board(root: Node3D, k: Kit, shade: Kit, size: Vector3, at: Transform3D, tint := Color.WHITE, bevel := 0.003) -> void:
	P.block(root, k, size, at, &"oak", tint, bevel)
	if shade: shade.box(size, at, Mats.of(&"oak"), 0.0)


static func build(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BED)
	var shade := _shadow(k.frame)
	for x: float in [-0.82, 0.82]:
		_board(root, k, shade, Vector3(0.055, 0.105, 2.05), Kit.put(x, 0.2525, 0))
		for z: float in [-0.965, 0.965]:
			_post(root, k, shade, x, z)
	for z: float in [-1.045, 1.045]:
		_board(root, k, shade, Vector3(1.695, 0.105, 0.055), Kit.put(0, 0.2525, z))
	# Close-set boards on cleats. The single deck collider and its support
	# stay exactly level with the underside of the mattress.
	for j in 14:
		var at := Kit.put(0, 0.29, 2.02 * ((j + 0.5) / 14.0 - 0.5), 0, -90)
		k.extrude(Kit.round_rect(1.58, 2.02 / 14.0 - 0.002, 0.0), 0.020, at,
				P.m(k, &"birch", Color.WHITE.darkened(0.045 * (j % 3))), 0.0015)
	Kit.solid(root, Vector3(1.58, 0.020, 2.02), k.frame * Kit.put(0, 0.29, 0), Mats.surf(&"birch"), Mats.color(&"birch"))
	_board(root, k, shade, Vector3(0.045, 0.20, 0.045), Kit.put(0, 0.10, 0))
	# A square shoulder seats the bearer on the centre post.
	k.box(Vector3(0.060, 0.080, 2.042), Vector3(0, 0.24, 0), P.m(k, &"oak"), 0.003)
	k.box(Vector3(0.066, 0.016, 0.058), Vector3(0, 0.208, 0), P.m(k, &"oak", Color("ccb298")), 0.002)
	if shade:
		shade.box(Vector3(1.58, 0.020, 2.02), Vector3(0, 0.29, 0), Mats.of(&"birch"), 0.0)
		shade.box(Vector3(0.060, 0.080, 2.042), Vector3(0, 0.24, 0), Mats.of(&"oak"), 0.0)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.033, 0.025, 2.04), Vector3(side * 0.78, 0.2675, 0), P.m(k, &"birch"))
	for x: float in [-0.82, 0.82]:
		_board(root, k, shade, Vector3(0.065, 1.06, 0.055), Kit.put(x, 0.53, -1.055), Color.WHITE, 0.006)
	for y: float in [0.37, 1.015]:
		_board(root, k, shade, Vector3(1.64, 0.065, 0.045), Kit.put(0, y, -1.055))
	for i: int in 11:
		var x := (i - 5) * 0.14
		_board(root, k, shade, Vector3(0.107, 0.59, 0.022), Kit.put(x, 0.69, -1.055), Color(0.94, 0.95, 0.97), 0.004)
		for offset: float in [-0.043, 0.043]:
			k.trim([[0.004, -0.001], [0.002, 0.0015], [0.0, 0.002], [-0.004, -0.001]],
					[Vector3(x + offset, 0.401, -1.044), Vector3(x + offset, 0.984, -1.044)],
					Vector3.BACK, P.m(k, &"oak", Color("ddc5ab")), false, 0.0)
		if absi(i - 5) <= 1:
			_inlay(k, x, 0.857 - 0.040 * absi(i - 5))
	_joinery(k)
	_finish(root, k, shade, "OakFrame")
	_bedding(root)
	_boxes(root)


static func _post(root: Node3D, k: Kit, shade: Kit, x: float, z: float) -> void:
	# Slightly tapered square feet meet the underside of the rail. A narrow
	# step above the floor breaks the edge of the end grain.
	k.extrude([[-0.027, 0.010], [0.027, 0.010], [0.033, 0.158], [0.030, 0.170],
			[-0.030, 0.170], [-0.033, 0.158]], 0.062, Vector3(x, 0, z), P.m(k, &"oak"), 0.003, true)
	k.box(Vector3(0.056, 0.013, 0.064), Vector3(x, 0.0065, z), P.m(k, &"oak", Color("b49a7f")), 0.002)
	k.box(Vector3(0.070, 0.036, 0.070), Vector3(x, 0.184, z), P.m(k, &"oak"), 0.003)
	k.box(Vector3(0.068, 0.006, 0.066), Vector3(x, 0.166, z), P.m(k, &"oak", Color("ae9072")), 0.0015)
	var bolt := Kit.put(signf(x) * 0.847, 0.258, z, 0, 0, -signf(x) * 90)
	k.lathe([[0.010, 0], [0.010, 0.002], [0.007, 0.003], [0.006, 0.005], [0, 0.006]],
			bolt, P.m(k, &"brass", Color("c0ab89")), 0.0, 12)
	k.box(Vector3(0.009, 0.001, 0.0013), bolt * Kit.put(0, 0.0058, 0, x * z * 47),
			P.m(k, &"oak", Color("61432a")), 0.0)
	Kit.solid(root, Vector3(0.07, 0.30, 0.07), k.frame * Kit.put(x, 0.15, z), Mats.surf(&"oak"), Mats.color(&"oak"))
	if shade: shade.box(Vector3(0.062, 0.20, 0.062), Vector3(x, 0.10, z), Mats.of(&"oak"), 0.0)


static func _inlay(k: Kit, x: float, y: float) -> void:
	# Three lozenges let into the middle splats, each cut from opposing pieces of veneer.
	var at := Kit.put(x, y, -1.044)
	k.extrude([[0, 0.052], [0.021, 0], [0, -0.052], [-0.021, 0]], 0.001,
			at, P.m(k, &"oak", Color("856047")), 0.0002)
	for side: float in [-1.0, 1.0]:
		var sliver := [[0, 0.042], [0.016 * side, 0], [0, -0.042]]
		k.extrude(sliver, 0.001, at * Kit.put(0, 0, 0.0008),
				P.m(k, &"birch", Color("e6bc82") if side > 0 else Color("b38456")), 0.0001)


## An eased cap, a bevel under the top rail and pegged through-tenons at the foot.
static func _joinery(k: Kit) -> void:
	var heartwood := Color(0.74, 0.65, 0.55)
	k.slab(Vector3(1.724, 0.019, 0.084), 0.014, Vector3(0, 1.055, -1.055), P.m(k, &"oak"), 0.005)
	k.box(Vector3(1.588, 0.013, 0.010), Vector3(0, 0.986, -1.030), P.m(k, &"oak", heartwood), 0.003)
	k.trim([[0.001, -0.001], [0.003, 0.002], [0.003, 0.006], [0, 0.009], [-0.004, 0.009], [-0.011, -0.001]],
			[Vector3(-0.788, 1.041, -1.033), Vector3(0.788, 1.041, -1.033)], Vector3.BACK,
			P.m(k, &"oak", Color("dac1a1")), false, 0.0)
	# One mitred bead continues around both front corners.
	k.trim([[-0.002, -0.005], [0.002, -0.005], [0.005, -0.003], [0.005, 0.003],
			[0.002, 0.005], [-0.002, 0.005]], [Vector3(-0.8475, 0.218, -1.03),
			Vector3(-0.8475, 0.218, 1.0725), Vector3(0.8475, 0.218, 1.0725),
			Vector3(0.8475, 0.218, -1.03)], Vector3.UP, P.m(k, &"oak", heartwood), false, 0.0)
	for side: float in [-1.0, 1.0]:
		var x := 0.809 * side
		k.box(Vector3(0.039, 0.055, 0.008), Vector3(x, 0.258, 1.072), P.m(k, &"oak", heartwood), 0.0025)
		for y: float in [0.245, 0.271, 1.014]:
			var z := -1.027 if y > 1.0 else 1.076
			k.cylinder(0.006, 0.004, Kit.put(x, y, z - 0.003, 0, 90), P.m(k, &"oak", Color(0.54, 0.43, 0.36)), 0.0007)
	# The worn patch is deepest where the cat catches the edge of the rail.
	for j in 5:
		var at := Kit.put(-0.8475, 0.236 + j * 0.0043, 0.794 + 0.007 * sin(j * 2.7), -90, 0, 7 + j)
		var w := 0.030 + 0.014 * cos(j * 1.93)
		k.extrude([[-w, -0.0005], [-0.010, 0.0002], [0, -0.0003], [w, 0.0013], [0.008, -0.001]],
				0.0006, at, P.m(k, &"birch", Color("d9b488")), 0.0001)


static func _bedding(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BED)
	var shade := _shadow(k.frame)
	_mattress(k)
	Kit.solid(root, Vector3(1.60, 0.21, 2.05), k.frame * Kit.put(0, 0.405, 0), &"fabric", Mats.color(&"cotton", P.CREAM)).set_meta("bounce", 1.0)
	if shade: shade.box(Vector3(1.60, 0.21, 2.05), Vector3(0, 0.405, 0), Mats.of(&"cotton"), 0.0)
	for i: int in 2:
		var at := Kit.put(-0.39 + i * 0.78, 0.575, -0.69 + 0.025 * i, -5.0 + i * 8.0)
		_pillowcase(k, shade, at, i == 0)
		Kit.solid(root, Vector3(0.60, 0.10, 0.36), k.frame * at, &"fabric", Mats.color(&"cotton", P.CREAM)).set_meta("bounce", 1.0)
	_finish(root, k, shade, "MattressSheetPillows")
	var blanket := Node3D.new()
	blanket.name = "Duvet"
	blanket.position = P.BED
	blanket.add_to_group("blanket")
	blanket.set_meta("scratch", true)
	root.add_child(blanket)
	k = Kit.new()
	_quilt(k)
	shade = _shadow(Kit.HERE)
	if shade:
		# Keep the side falls and the uneven edge at the foot in the static
		# shadow. The full cloth and its moving cat stay on the blanket node.
		shade.sheet(24, 18, duvet_point, Kit.HERE, Mats.of(&"linen"), Vector2(2.02, 1.69), 0.024)
	_finish(blanket, k, shade, "ThickFoldedCloth")
	# Thin patches follow the steep side falls; tall boxes would create invisible shelves above the cloth.
	Kit.solid(blanket, Vector3(1.54, 0.065, 1.38), Kit.put(0, 0.55, 0.26), &"fabric", Mats.color(&"linen", P.BLUE)).set_meta("bounce", 1.0)
	for side: float in [-1.0, 1.0]:
		for strip: int in 4:
			for row: int in 8:
				var x := side * (0.7975 + strip * 0.055)
				var z := -0.33 + row * 0.195
				var p := duvet_point((x / 1.98) + 0.5, (z + 0.43) / 1.62)
				Kit.solid(blanket, Vector3(0.055, 0.035, 0.195), Transform3D(Basis.IDENTITY, p - Vector3(0, 0.0175, 0)), &"fabric", Mats.color(&"linen", P.BLUE))
	for i: int in 8:
		var p := duvet_point((i + 0.5) / 8.0, 0.965)
		Kit.solid(blanket, Vector3(0.2475, 0.04, 0.112), Transform3D(Basis.IDENTITY, p - Vector3(0, 0.02, 0)), &"fabric", Mats.color(&"linen", P.BLUE))
	_folded_wool(root)


static func _mattress(k: Kit) -> void:
	# The ticking sits flat on the deck. Its upper edge tucks behind the
	# elastic, leaving only one cloth surface under the pillows.
	var outline := Kit.round_rect(1.60, 2.05, 0.046, 6)
	k.extrude(outline, 0.166, Kit.put(0, 0.383, 0, 0, -90), P.m(k, &"cotton", P.CREAM), 0.012)
	var band := []
	for p: Vector2 in outline: band.append(Vector3(p.x, 0.318, -p.y))
	k.trim([[-0.002, -0.008], [0.002, -0.006], [0.003, -0.003], [0.003, 0.001],
			[0.001, 0.003], [-0.001, 0.005]], band, Vector3.UP, P.m(k, &"cotton", Color("d7cbb6")), true, 0.0)
	var face := func(u: float, v: float) -> Vector3:
		var x := sin((u - 0.5) * PI)
		var z := sin((v - 0.5) * PI)
		var corner := pow(x * z, 12)
		var crease := sin(x * 23.0 + z * 6.0) * cos(z * 16.0 - x * 2.0)
		var edge := maxf(absf(x), absf(z))
		var y := 0.510 + 0.003 * crease - 0.006 * pow(edge, 8)
		return Vector3(x * (0.773 - corner * 0.011), y, z * (0.996 - corner * 0.011))
	var linen := P.m(k, &"linen", Color("dfddd0"))
	var grid := k._grid(28, 32, face, k.frame, linen, k._offset(), Vector2(1.60, 2.05), false)
	var top: PackedVector3Array = grid[0]
	var rim := []
	for i in 28: rim.append(top[32 * 29 + i])
	for j in 32: rim.append(top[(32 - j) * 29 + 28])
	for i in 28: rim.append(top[28 - i])
	for j in 32: rim.append(top[j * 29])
	k.trim([[0.022, -0.057], [0.029, -0.054], [0.030, -0.049], [0.030, -0.024],
			[0.028, -0.014], [0.024, -0.007], [0.017, -0.003], [0.009, -0.001], [0, 0]],
			rim, Vector3.UP, linen, true, 0.0)
	k.trim([[0.028, -0.052], [0.031, -0.051], [0.032, -0.049], [0.031, -0.047], [0.029, -0.047]],
			rim, Vector3.UP, P.m(k, &"linen", Color("c1b6a5")), true, 0.0)


## The left pillow has lost loft in the middle and gathers on one side. Both share the same
## footprint and resting height as their solid cushions. The two halves meet at the piping.
static func _pillowcase(k: Kit, shade: Kit, at: Transform3D, slept_on: bool) -> void:
	var fabric := func(u: float, v: float, side: float) -> Vector3:
		var a := sin((u - 0.5) * PI)
		var b := sin((v - 0.5) * PI)
		var corner := pow(a * b, 8)
		var x := a * 0.335 * (0.964 + 0.036 * b * b - 0.039 * corner)
		var z := b * 0.215 * (0.955 + 0.045 * a * a - 0.059 * corner)
		var loft := sqrt(maxf(0.0, (1.0 - pow(a, 6)) * (1.0 - pow(b, 6))))
		var h := 0.062 + 0.003 * cos(6.0 * a + 4.0 * b)
		if slept_on and side > 0.0:
			var dx := (a + 0.12 - b * 0.15) * 2.6
			h -= 0.037 * exp(-dx * dx - 2.4 * b * b)
			h += 0.005 * sin(15.0 * a - 5.0 * b) * b * b
		var flutter := 0.004 * sin(10.0 * a + 6.0 * b) + 0.005 * a * b
		var gathers := pow(b, 6) * sin(17.0 * a + 2.2 * b) + pow(a, 6) * cos(10.0 * b - 2.5 * a)
		var edge := flutter - 0.018 * (1.0 - loft) - 0.012 * corner
		var y := edge + loft * (h + 0.009 * gathers) if side > 0 else maxf(-0.072, edge - loft * 0.090)
		return Vector3(x, y, z)
	for s: float in [-1.0, 1.0]:
		var surface := func(u: float, v: float) -> Vector3:
			return fabric.call(u if s > 0 else 1.0 - u, v, s)
		k.sheet(28, 18, surface, at, P.m(k, &"cotton", P.CREAM), Vector2(0.67, 0.43))
		if shade: shade.sheet(10, 6, surface, at, Mats.of(&"cotton"))
	var edge := []
	for i in 28: edge.append(fabric.call(i / 28.0, 0, 1))
	for i in 18: edge.append(fabric.call(1, i / 18.0, 1))
	for i in 28: edge.append(fabric.call(1.0 - i / 28.0, 1, 1))
	for i in 18: edge.append(fabric.call(0, 1.0 - i / 18.0, 1))
	edge.append(edge[0])
	k.tube(edge, 0.0023, at, P.m(k, &"cotton", Color(0.72, 0.73, 0.69)), false, 0, 5)
	# Parallel rows of blue cotton turn over the envelope end. Use the
	# actual fabric rows, including their gathers, to keep the thread seated.
	for j: int in [5, 6]:
		var u := (j if slept_on else 28 - j) / 28.0
		var seam := []
		for i in 19: seam.append(fabric.call(u, i / 18.0, 1))
		for i in 18: seam.append(fabric.call(u, 1.0 - (i + 1) / 18.0, -1))
		k.tube(seam, 0.002 if j == 5 else 0.001, at,
				P.m(k, &"cotton", P.BLUE.lightened(0.27 if j == 5 else 0.12)), false, 0, 5)


## The undercloth tapers to a rolled binding. Its centreline sits halfway between the
## two layers, using the same normals as the visible face even on the steep side falls.
static func _quilt(k: Kit) -> void:
	var binding := 0.018
	var size := Vector2(2.02, 1.69)
	var blue := P.m(k, &"linen", P.BLUE)
	var grid := k._grid(64, 48, duvet_point, Kit.HERE, blue, k._offset(), size, false)
	var points: PackedVector3Array = grid[0]
	var normals: PackedVector3Array = grid[1]
	var underside := func(u: float, v: float) -> Vector3:
		var i := 64 - roundi(u * 64.0)
		var j := roundi(v * 48.0)
		var edge := mini(mini(i, 64 - i), mini(j, 48 - j))
		var index := j * 65 + i
		var thickness := lerpf(binding, 0.045, smoothstep(0.0, 3.0, float(edge)))
		return points[index] - normals[index] * thickness
	k.sheet(64, 48, underside, Kit.HERE, blue, size)
	var middle := func(index: int) -> Vector3: return points[index] - normals[index] * (0.5 * binding)
	var hem := []
	for i in 64: hem.append(middle.call(i))
	for j in 48: hem.append(middle.call(j * 65 + 64))
	for i in 64: hem.append(middle.call(48 * 65 + 64 - i))
	for j in 48: hem.append(middle.call((48 - j) * 65))
	hem.append(hem[0])
	k.tube(hem, 0.010, Kit.HERE, P.m(k, &"linen", P.BLUE * Color(0.87, 0.90, 0.91)), false, 0, 8)
	for row in range(8, 48, 8):
		var seam := []
		for i in 65:
			var index := row * 65 + i
			seam.append(points[index] + normals[index] * 0.0004)
		k.tube(seam, 0.0012, Kit.HERE, P.m(k, &"linen", P.BLUE * Color(0.80, 0.82, 0.82)), false, 0, 4)
	# The long seams run in the same channels as the loft. At each crossing
	# the doubled thread catches the light. The blanket shader lifts the
	# stitching and piping along with both layers of the cloth.
	for col in range(8, 64, 8):
		var channel := func(u: float, v: float) -> Vector3:
			var index := roundi(v * 48.0) * 65 + col
			var across := (points[index + 1] - points[index - 1]).normalized()
			return points[index] + across * (0.0024 * (u - 0.5)) + normals[index] * 0.0005
		k.sheet(1, 48, channel, Kit.HERE, P.m(k, &"linen", P.BLUE.darkened(0.16)), Vector2(0.0024, 1.69))
		for row in range(8, 48, 8):
			var index := row * 65 + col
			var tie := points[index] + normals[index] * 0.0014
			var along := (points[index + 65] - points[index - 65]).normalized()
			var across := (points[index + 1] - points[index - 1]).normalized()
			for side: float in [-1.0, 1.0]:
				var d := along * 0.004 + across * side * 0.004
				k.tube([tie - d, tie, tie + d], [0.0007, 0.0013, 0.0007], Kit.HERE,
						P.m(k, &"linen", P.BLUE.lightened(0.25)), false, 0, 4)
	var welt := []
	for j in range(1, 47): welt.append(points[j * 65 + 63])
	for i in range(63, 1, -1): welt.append(points[47 * 65 + i])
	for j in range(47, 0, -1): welt.append(points[j * 65 + 1])
	k.tube(welt, 0.0021, Kit.HERE, P.m(k, &"linen", P.BLUE.lightened(0.13)), false, 0, 5)
	# Follow the actual grid normals over the two falls. A vertical offset
	# here would let the edge of the cuff disappear through the outer cloth.
	var cuff := func(u: float, v: float) -> Vector3:
		var reach := 0.099 + 0.037 * exp(-pow((u - 0.32) * 5.2, 2.0)) + 0.007 * sin(13.0 * u)
		var y := v * reach * 48.0
		var index := floori(y) * 65 + roundi(u * 64.0)
		var p := points[index].lerp(points[index + 65], y - floorf(y))
		var n := normals[index].lerp(normals[index + 65], y - floorf(y)).normalized()
		return p + n * (0.0055 + (0.022 + 0.006 * sin(u * 33.0)) * sin(v * PI))
	k.sheet(64, 8, cuff, Kit.HERE, P.m(k, &"cotton", P.CREAM), Vector2(2.02, 0.19), 0.006)
	for row: float in [0.875, 1.0]:
		var cord := []
		for i in 65: cord.append(cuff.call(i / 64.0, row))
		k.tube(cord, 0.0024, Kit.HERE, P.m(k, &"cotton", P.BLUE if row < 1.0 else P.CREAM), false, 0, 5)


static func duvet_point(u: float, v: float) -> Vector3:
	var x := (u - 0.5) * 1.98
	var z := lerpf(-0.43, 1.19, v)
	# Eight columns of filling, six rows. The sewn channels sit on actual mesh lines.
	var side := clampf((absf(x) - 0.75) / 0.24, 0.0, 1.0)
	var foot := clampf((z - 0.984) / 0.206, 0.0, 1.0)
	var loft := absf(sin(u * PI * 8.0) * sin(v * PI * 6.0)) * 0.016
	var rumple := 0.007 * sin(z * 14.0 + x * 5.0) + 0.004 * sin(x * 24.0 - z * 7.0)
	# One shallow hollow fans into two creases on the open side of the bed.
	var trace := x + 0.31 - z * 0.32
	var reach := exp(-pow((z - 0.025) * 2.7, 2.0))
	rumple += reach * (0.028 * exp(-pow((trace - 0.23) / 0.073, 2.0)) - 0.018 * exp(-pow(trace / 0.19, 2.0)))
	rumple += 0.026 * exp(-pow((trace + 0.28 + z * 0.52) / 0.089, 2.0)) * reach
	# The cloth bends over the mattress before hanging nearly vertically. Most of the
	# free length goes down, with just enough clearance for the thickness and a few pleats.
	var edge := maxf(side, foot)
	var side_drop := side * side * (1.70 - 0.70 * side)
	var foot_drop := foot * foot * (1.70 - 0.70 * foot)
	var y := maxf(0.557, 0.574 + rumple * (1.0 - edge) + loft * (1.0 - edge))
	var pleat := exp(-pow((x + 0.35 - foot * 0.06) / 0.14, 2.0))
	var tuck := exp(-pow((x - 0.45) / 0.22, 2.0))
	y -= side_drop * (0.252 + 0.008 * z + 0.005 * x)
	y -= foot_drop * (0.204 + 0.011 * x - 0.017 * pleat + 0.009 * tuck) * (1.0 - 0.73 * side_drop)
	var gather := exp(-pow((z - 0.42 - x * 0.18) / 0.145, 2.0))
	var dx := side * side * (0.109 - 0.018 * gather - 0.006 * sin(z * 8.0 + x))
	var dz := foot * foot * (0.081 - 0.018 * pleat + 0.006 * tuck)
	return Vector3(x - signf(x) * dx, y, z - dz)


static func _wool_point(u: float, v: float, layer: int) -> Vector3:
	var x := (u - 0.5) * 0.85 + 0.02 + (layer - 1) * 0.008 - 0.017 * v
	var z := 0.59 + v * 0.36 + x * 0.042 + 0.006 * sin(x * 16.0 + v * 3.0)
	var p := duvet_point(x / 1.98 + 0.5, (z + 0.43) / 1.62)
	p.y += 0.014 + layer * 0.015 + 0.004 * sin(v * PI) + 0.004 * sin(15.0 * u - v)
	return p


static func _folded_wool(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BED)
	for layer: int in 3:
		k.sheet(32, 14, func(u: float, v: float) -> Vector3:
			return _wool_point(u, v, layer), Kit.HERE, P.m(k, &"knit", P.WOOL), Vector2(0.85, 0.36), 0.012)
	# The natural fold connects alternating ends, instead of three detached sheets.
	for layer in 2:
		var edge := 1.0 if layer == 0 else 0.0
		var fold := []
		for i in 33:
			fold.append(_wool_point(i / 32.0, edge, layer).lerp(_wool_point(i / 32.0, edge, layer + 1), 0.5) - Vector3.UP * 0.006)
		k.tube(fold, 0.013, Kit.HERE, P.m(k, &"knit", P.WOOL), false, 1, 8)
	for row: float in [11.0 / 14.0, 12.0 / 14.0]:
		var stripe := []
		for i in 33: stripe.append(_wool_point(i / 32.0, row, 2))
		k.tube(stripe, 0.003, Kit.HERE, P.m(k, &"knit", Color(0.84, 0.61, 0.43)), false, 0, 5)
	# Slanted stitches between the two stripes repeat the rhythm of the inlay.
	for i in 32:
		var a := _wool_point(i / 32.0, (11.0 if i % 2 == 0 else 12.0) / 14.0, 2)
		var b := _wool_point((i + 1) / 32.0, (12.0 if i % 2 == 0 else 11.0) / 14.0, 2)
		var middle := a.lerp(b, 0.5)
		if i % 2 == 1:
			middle = _wool_point(i / 32.0, 11.0 / 14.0, 2).lerp(_wool_point((i + 1) / 32.0, 12.0 / 14.0, 2), 0.5)
		k.tube([a, middle, b], 0.0019, Kit.HERE, P.m(k, &"knit", Color("b5724e")), false, 0, 4)
		_fringe(k, i)
	var shade := _shadow(k.frame)
	if shade:
		shade.sheet(12, 6, func(u: float, v: float) -> Vector3:
			return _wool_point(u, v, 2), Kit.HERE, Mats.of(&"knit"), Vector2(0.85, 0.36), 0.042)
	_finish(root, k, shade, "FoldedWool")
	Kit.solid(root, Vector3(0.84, 0.043, 0.35), k.frame * Kit.put(0.02, 0.599, 0.77), &"fabric", Mats.color(&"knit", P.WOOL))


static func _fringe(k: Kit, i: int) -> void:
	# The gathered ends of two warp threads join in a knot and then part
	# again, lying across the top of the quilt at slightly different lengths.
	var a := _wool_point(i / 32.0, 1.0, 2)
	var b := _wool_point((i + 1) / 32.0, 1.0, 2)
	var knot := a.lerp(b, 0.5) + Vector3(0.004 * sin(i), -0.014, 0.025)
	var tint := P.WOOL.lightened(0.035 + 0.028 * cos(3.7 * i))
	k.sphere(Vector3(0.0052, 0.0056, 0.0055), knot, P.m(k, &"knit", tint), 6)
	for side: float in [-1.0, 1.0]:
		var strand := a.lerp(b, 0.5 + side * 0.22) - Vector3.UP * 0.005
		var tip_x := knot.x + 0.010 * sin(2.7 * i) + 0.004 * side
		var tip_z := knot.z + 0.041 + 0.011 * cos(1.72 * i + side)
		var tip := duvet_point(0.5 + tip_x / 1.98, (tip_z + 0.43) / 1.62) + Vector3.UP * 0.002
		var path := [strand, strand + Vector3(0, -0.002, 0.014), knot,
				knot.lerp(tip, 0.56) + Vector3(0.003 * side, -0.004, -0.004), tip]
		k.tube(path, [0.0032, 0.0029, 0.0030, 0.0026, 0.0013], Kit.HERE,
				P.m(k, &"knit", tint.darkened(0.035 * (side + 1.0))), false, 0, 5)


static func _boxes(root: Node3D) -> void:
	var k := Kit.new()
	var shade := _shadow(Kit.HERE)
	for i: int in 2:
		var at := Kit.put(4.23 + i * 0.81, 0, 0.69 + i * 0.04)
		k.frame = at
		P.block(root, k, Vector3(0.55, 0.16, 0.48), Kit.put(0, 0.08, 0), &"cardboard", Color(0.77, 0.74, 0.66))
		P.block(root, k, Vector3(0.566, 0.018, 0.496), Kit.put(0, 0.169, 0), &"linen", Color(0.71, 0.69, 0.60))
		var rim := [Vector3(-0.275, 0.16, 0.24), Vector3(0.275, 0.16, 0.24),
				Vector3(0.275, 0.16, -0.24), Vector3(-0.275, 0.16, -0.24)]
		k.trim([[-0.001, -0.015], [0.005, -0.015], [0.008, -0.012], [0.008, 0.003]],
				rim, Vector3.UP, P.m(k, &"linen", Color("a29c85") if i == 0 else Color("798480")), true, 0.0)
		for side: float in [-1.0, 1.0]:
			var corner := [Vector3(side * 0.254, 0.009, 0.240), Vector3(side * 0.275, 0.009, 0.240),
					Vector3(side * 0.275, 0.009, 0.219)]
			if side < 0: corner.reverse()
			k.trim([[0.001, 0], [0.001, 0.011], [-0.001, 0.017]], corner,
					Vector3.UP, P.m(k, &"cardboard", Color("a58869")), false, 0.0)
		_box_pull(k, i)
		if shade:
			shade.frame = at
			shade.box(Vector3(0.55, 0.16, 0.48), Vector3(0, 0.08, 0), Mats.of(&"cardboard"), 0.0)
			shade.box(Vector3(0.566, 0.033, 0.496), Vector3(0, 0.1615, 0), Mats.of(&"linen"), 0.0)
	_finish(root, k, shade, "UnderbedBoxes")


static func _box_pull(k: Kit, i: int) -> void:
	# An index card in a leather lip, clear of the strap when it hangs down.
	var hide := Color("78513c") if i == 0 else Color("604637")
	var card := Kit.put(0, 0.114, 0.241, 0, 0, 0.9 if i == 0 else -1.1)
	k.extrude(Kit.round_rect(0.117, 0.040, 0.005, 2), 0.004, card, P.m(k, &"leather", hide), 0.001)
	k.extrude(Kit.round_rect(0.104, 0.029, 0.002, 2), 0.0015, card * Kit.put(0, 0.001, 0.002),
			P.m(k, &"paper", P.CREAM), 0.0004)
	# A hand-cut diamond or a pair of diamonds identify the two boxes.
	for j in i + 1:
		k.extrude([[-0.005, 0], [0, 0.008], [0.005, 0], [0, -0.008]], 0.0006,
				card * Kit.put((j - 0.5 * i) * 0.012, 0.001, 0.0028),
				P.m(k, &"paper", P.WOOL if i == 0 else P.BLUE), 0.0)
	for side: float in [-1.0, 1.0]:
		var tab := Kit.put(side * 0.061, 0.075, 0.242)
		k.extrude(Kit.round_rect(0.025, 0.032, 0.006, 3), 0.005, tab, P.m(k, &"leather", hide), 0.001)
		k.lathe([[0.004, 0], [0.004, 0.002], [0, 0.003]], tab * Kit.put(0, 0.005, 0.003, 0, 90),
				P.m(k, &"leather", Color("b18c64")), 0.0, 10)
	var strap := func(u: float, v: float) -> Vector3:
		var arch := pow(maxf(0.0, sin(PI * u)), 0.74)
		return Vector3((u - 0.5) * 0.122, 0.076 - 0.029 * arch - 0.014 * v,
				0.244 + 0.018 * arch + 0.0025 * sin(PI * v))
	k.sheet(20, 4, strap, Kit.HERE, P.m(k, &"leather", hide.lightened(0.05)), Vector2(0.14, 0.015), 0.003)
	for row: float in [0.25, 0.75]:
		var seam := []
		for j in 21: seam.append(strap.call(j / 20.0, row))
		k.tube(seam, 0.00055, Kit.HERE, P.m(k, &"linen", Color("bc9765")), false, 0, 4)

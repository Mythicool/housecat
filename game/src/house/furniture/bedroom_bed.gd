class_name BedroomBed
extends RefCounted
## A low oak bed: separate rails and legs preserve the 20 cm crawl space.

const P := preload("res://src/house/furniture/bedroom_parts.gd")


static func build(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BED)
	for x: float in [-0.82, 0.82]:
		P.block(root, k, Vector3(0.055, 0.105, 2.05), Kit.put(x, 0.2525, 0), &"oak")
		for z: float in [-0.965, 0.965]:
			P.block(root, k, Vector3(0.07, 0.30, 0.07), Kit.put(x, 0.15, z), &"oak", Color.WHITE, 0.006)
	for z: float in [-1.045, 1.045]:
		P.block(root, k, Vector3(1.695, 0.105, 0.055), Kit.put(0, 0.2525, z), &"oak")
	P.block(root, k, Vector3(1.58, 0.020, 2.02), Kit.put(0, 0.29, 0), &"birch")
	P.block(root, k, Vector3(0.045, 0.20, 0.045), Kit.put(0, 0.10, 0), &"oak")
	# The centre post meets the mattress deck through a bearer. Its underside stays at 20 cm.
	k.box(Vector3(0.060, 0.080, 2.042), Vector3(0, 0.24, 0), P.m(k, &"oak"), 0.003)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.033, 0.025, 2.04), Vector3(side * 0.78, 0.2675, 0), P.m(k, &"birch"))
	# A framed, slatted headboard gives the north wall real shadow lines.
	for x: float in [-0.82, 0.82]:
		P.block(root, k, Vector3(0.065, 1.06, 0.055), Kit.put(x, 0.53, -1.055), &"oak", Color.WHITE, 0.006)
	for y: float in [0.37, 1.015]:
		P.block(root, k, Vector3(1.64, 0.065, 0.045), Kit.put(0, y, -1.055), &"oak")
	for i: int in 11:
		P.block(root, k, Vector3(0.107, 0.59, 0.022), Kit.put(-0.70 + i * 0.14, 0.69, -1.055), &"oak", Color(0.94, 0.95, 0.97), 0.004)
	_joinery(k)
	for x: float in [-0.82, 0.82]:
		for z: float in [-0.99, 0.99]:
			k.sphere(Vector3(0.0018, 0.0045, 0.0045), Vector3(x + signf(x) * 0.028, 0.258, z), P.m(k, &"brass"), 8)
	# Small pale abrasions live on exposed corners rather than arbitrary dirt everywhere.
	for i: int in 7:
		k.rod(Vector3(-0.848, 0.22 + i * 0.004, 0.78), Vector3(-0.848, 0.225 + i * 0.004, 0.83 + i * 0.008), 0.0007, P.m(k, &"birch"), 1)
	k.build(root, "OakFrame")
	_bedding(root)
	_boxes(root)


## An eased cap, a bevel under the top rail and pegged through-tenons at the foot.
static func _joinery(k: Kit) -> void:
	var heartwood := Color(0.74, 0.65, 0.55)
	k.slab(Vector3(1.724, 0.019, 0.084), 0.014, Vector3(0, 1.055, -1.055), P.m(k, &"oak"), 0.005)
	k.box(Vector3(1.588, 0.013, 0.010), Vector3(0, 0.986, -1.030), P.m(k, &"oak", heartwood), 0.003)
	# Run a bead along the foot rail and return it down each side.
	k.box(Vector3(1.683, 0.009, 0.009), Vector3(0, 0.218, 1.073), P.m(k, &"oak", heartwood), 0.003)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.009, 0.009, 2.043), Vector3(side * 0.848, 0.218, 0), P.m(k, &"oak", heartwood), 0.003)
		var x := 0.809 * side
		k.box(Vector3(0.039, 0.055, 0.008), Vector3(x, 0.258, 1.072), P.m(k, &"oak", heartwood), 0.0025)
		for y: float in [0.245, 0.271, 1.014]:
			var z := -1.027 if y > 1.0 else 1.076
			k.cylinder(0.006, 0.004, Kit.put(x, y, z - 0.003, 0, 90), P.m(k, &"oak", Color(0.54, 0.43, 0.36)), 0.0007)


static func _bedding(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BED)
	k.pillow(Vector3(1.60, 0.21, 2.05), Vector3(0, 0.405, 0), P.m(k, &"cotton", P.CREAM), 0.002, 0.15)
	Kit.solid(root, Vector3(1.60, 0.21, 2.05), k.frame * Kit.put(0, 0.405, 0), &"fabric", Mats.color(&"cotton", P.CREAM)).set_meta("bounce", 1.0)
	# A fitted sheet wraps the mattress, leaving a visible piped mattress band below.
	k.pillow(Vector3(1.607, 0.056, 2.055), Vector3(0, 0.487, 0), P.m(k, &"linen", Color(0.88, 0.87, 0.81)), 0.0015, 0.025, 0.6)
	for i: int in 2:
		var at := Kit.put(-0.39 + i * 0.78, 0.575, -0.69 + 0.025 * i, -5.0 + i * 8.0)
		_pillowcase(k, at, i == 0)
		Kit.solid(root, Vector3(0.60, 0.10, 0.36), k.frame * at, &"fabric", Mats.color(&"cotton", P.CREAM)).set_meta("bounce", 1.0)
	k.build(root, "MattressSheetPillows")
	var blanket := Node3D.new()
	blanket.name = "Duvet"
	blanket.position = P.BED
	blanket.add_to_group("blanket")
	blanket.set_meta("scratch", true)
	root.add_child(blanket)
	k = Kit.new()
	_quilt(k)
	k.build(blanket, "ThickFoldedCloth")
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


## The left pillow has lost loft in the middle and gathers on one side. Both share the same
## footprint and resting height as their solid cushions. The two halves meet at the piping.
static func _pillowcase(k: Kit, at: Transform3D, slept_on: bool) -> void:
	var fabric := func(u: float, v: float, side: float) -> Vector3:
		var a := u * 2.0 - 1.0
		var b := v * 2.0 - 1.0
		var x := a * 0.335 * (0.95 + 0.05 * b * b)
		var z := b * 0.215 * (0.94 + 0.06 * a * a)
		var loft := sqrt(maxf(0.0, (1.0 - pow(absf(a), 3.0)) * (1.0 - pow(absf(b), 3.0))))
		var h := 0.062 + 0.003 * cos(6.0 * a + 4.0 * b)
		if slept_on and side > 0.0:
			var dx := (a + 0.12 - b * 0.15) * 2.6
			h -= 0.037 * exp(-dx * dx - 2.4 * b * b)
			h += 0.006 * sin(23.0 * a - 6.0 * b) * b * b
		var flutter := 0.004 * sin(10.0 * a + 6.0 * b) + 0.005 * a * b
		return Vector3(x, flutter + side * loft * h, z)
	for s: float in [-1.0, 1.0]:
		k.sheet(28, 18, func(u: float, v: float) -> Vector3: return fabric.call(u if s > 0 else 1.0 - u, v, s),
			at, P.m(k, &"cotton", P.CREAM), Vector2(0.67, 0.43))
	var edge := []
	for i in 28: edge.append(fabric.call(i / 28.0, 0, 1))
	for i in 18: edge.append(fabric.call(1, i / 18.0, 1))
	for i in 28: edge.append(fabric.call(1.0 - i / 28.0, 1, 1))
	for i in 18: edge.append(fabric.call(0, 1.0 - i / 18.0, 1))
	edge.append(edge[0])
	k.tube(edge, 0.0023, at, P.m(k, &"cotton", Color(0.72, 0.73, 0.69)), false, 0, 5)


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
	# The top sheet turns back farther on the side where Robin slept.
	var cuff := func(u: float, v: float) -> Vector3:
		var reach := 0.099 + 0.037 * exp(-pow((u - 0.32) * 5.2, 2.0)) + 0.007 * sin(13.0 * u)
		var p := duvet_point(u, v * reach)
		p.y += 0.008 + (0.022 + 0.006 * sin(u * 33.0)) * sin(v * PI)
		return p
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
	for i in 32:
		var p := _wool_point((i + 0.5) / 32.0, 1.0, 2) - Vector3.UP * 0.005
		var d := Vector3(0.008 * sin(i * 2.3), -0.034 - 0.005 * cos(i), 0.044 + 0.007 * sin(i * 1.4))
		k.tube([p, p + Vector3(0, 0, 0.016), p + d * 0.65 + Vector3.BACK * 0.011, p + d], [0.0035, 0.003, 0.0027, 0.0018], Kit.HERE, P.m(k, &"knit", P.WOOL), false, 1, 5)
	k.build(root, "FoldedWool")
	Kit.solid(root, Vector3(0.84, 0.043, 0.35), k.frame * Kit.put(0.02, 0.599, 0.77), &"fabric", Mats.color(&"knit", P.WOOL))


static func _boxes(root: Node3D) -> void:
	var k := Kit.new()
	for i: int in 2:
		var at := Kit.put(4.23 + i * 0.81, 0, 0.69 + i * 0.04)
		k.frame = at
		P.block(root, k, Vector3(0.55, 0.16, 0.48), Kit.put(0, 0.08, 0), &"cardboard", Color(0.77, 0.74, 0.66))
		P.block(root, k, Vector3(0.566, 0.018, 0.496), Kit.put(0, 0.169, 0), &"linen", Color(0.71, 0.69, 0.60))
		k.box(Vector3(0.10, 0.026, 0.001), Vector3(0, 0.10, 0.241), P.m(k, &"paper", P.CREAM), 0.0005)
		k.tube([Vector3(-0.032, 0.105, 0.244), Vector3(0, 0.085, 0.255), Vector3(0.032, 0.105, 0.244)], 0.004, Kit.HERE, P.m(k, &"leather", Color(0.32, 0.24, 0.17)), true, 0, 6)
	k.build(root, "UnderbedBoxes")

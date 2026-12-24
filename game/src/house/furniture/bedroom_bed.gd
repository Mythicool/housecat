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
	# A framed, slatted headboard gives the north wall real shadow lines.
	for x: float in [-0.82, 0.82]:
		P.block(root, k, Vector3(0.065, 1.06, 0.055), Kit.put(x, 0.53, -1.055), &"oak", Color.WHITE, 0.006)
	for y: float in [0.37, 1.015]:
		P.block(root, k, Vector3(1.64, 0.065, 0.045), Kit.put(0, y, -1.055), &"oak")
	for i: int in 11:
		P.block(root, k, Vector3(0.107, 0.59, 0.022), Kit.put(-0.70 + i * 0.14, 0.69, -1.055), &"oak", Color(0.94, 0.95, 0.97), 0.004)
	for x: float in [-0.82, 0.82]:
		for z: float in [-0.99, 0.99]:
			k.sphere(Vector3(0.0018, 0.0045, 0.0045), Vector3(x + signf(x) * 0.028, 0.258, z), P.m(k, &"brass"), 8)
	# Small pale abrasions live on exposed corners rather than arbitrary dirt everywhere.
	for i: int in 7:
		k.rod(Vector3(-0.848, 0.22 + i * 0.004, 0.78), Vector3(-0.848, 0.225 + i * 0.004, 0.83 + i * 0.008), 0.0007, P.m(k, &"birch"), 1)
	k.build(root, "OakFrame")
	_bedding(root)
	_boxes(root)


static func _bedding(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BED)
	k.pillow(Vector3(1.60, 0.21, 2.05), Vector3(0, 0.405, 0), P.m(k, &"cotton", P.CREAM), 0.002, 0.15)
	Kit.solid(root, Vector3(1.60, 0.21, 2.05), k.frame * Kit.put(0, 0.405, 0), &"fabric", Mats.color(&"cotton", P.CREAM)).set_meta("bounce", 1.0)
	# A fitted sheet wraps the mattress, leaving a visible piped mattress band below.
	k.pillow(Vector3(1.607, 0.056, 2.055), Vector3(0, 0.487, 0), P.m(k, &"linen", Color(0.88, 0.87, 0.81)), 0.0015, 0.025, 0.6)
	for i: int in 2:
		var at := Kit.put(-0.39 + i * 0.78, 0.575, -0.69 + 0.025 * i, -5.0 + i * 8.0)
		k.pillow(Vector3(0.67, 0.13, 0.43), at, P.m(k, &"cotton", P.CREAM), 0.0017, 0, 0.9)
		Kit.solid(root, Vector3(0.60, 0.10, 0.36), k.frame * at, &"fabric", Mats.color(&"cotton", P.CREAM)).set_meta("bounce", 1.0)
	k.build(root, "MattressSheetPillows")
	var blanket := Node3D.new()
	blanket.name = "Duvet"
	blanket.position = P.BED
	blanket.add_to_group("blanket")
	blanket.set_meta("scratch", true)
	root.add_child(blanket)
	k = Kit.new()
	k.sheet(64, 48, duvet_point, Kit.HERE, P.m(k, &"linen", P.BLUE), Vector2(2.02, 1.69), 0.045)
	# A turned-back opening, sewn channels and a continuous hem follow the same surface.
	k.sheet(48, 8, func(u: float, v: float) -> Vector3:
		var p := duvet_point(u, v * 0.10)
		p.y += 0.014 + 0.020 * sin(v * PI)
		return p, Kit.HERE, P.m(k, &"cotton", P.CREAM), Vector2(2.02, 0.18), 0.006)
	for edge: float in [0.0, 1.0]:
		var hem: Array[Vector3] = []
		for i: int in 65:
			hem.append(duvet_point(i / 64.0, edge))
		k.tube(hem, 0.0025, Kit.HERE, P.m(k, &"linen", P.BLUE * Color(0.86, 0.86, 0.86)), false, 0, 5)
	for row: float in [0.24, 0.48, 0.72, 0.94]:
		var seam: Array[Vector3] = []
		for i: int in 49:
			seam.append(duvet_point(i / 48.0, row) + Vector3(0, 0.001, 0))
		k.tube(seam, 0.0009, Kit.HERE, P.m(k, &"linen", P.BLUE * Color(0.92, 0.92, 0.92)), false, 0, 4)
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


static func duvet_point(u: float, v: float) -> Vector3:
	var x := (u - 0.5) * 1.98
	var z := lerpf(-0.43, 1.19, v)
	var side := smoothstep(0.77, 0.99, absf(x))
	var foot := smoothstep(1.01, 1.19, z)
	var ridge := 0.019 * sin(z * 19.0 + x * 5.0) + 0.011 * sin(x * 25.0 - z * 8.0)
	var rumple := 0.035 * exp(-pow((x - 0.31 - z * 0.18) / 0.16, 2.0)) * sin(v * PI)
	var y := 0.572 + ridge * (0.35 + 0.65 * side) + rumple - 0.25 * side - 0.18 * foot * (1.0 - side)
	return Vector3(x + side * 0.008 * sin(z * 22.0), y, z + side * 0.012 * sin(z * 16.0))


static func _folded_wool(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis.IDENTITY, P.BED)
	for layer: int in 3:
		k.sheet(32, 14, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 0.85 + 0.02
			var z := 0.59 + v * 0.36
			var p := duvet_point(x / 1.98 + 0.5, (z + 0.43) / 1.62)
			p.y += 0.014 + layer * 0.015 + sin(v * PI) * 0.003
			return p, Kit.HERE, P.m(k, &"knit", P.WOOL), Vector2(0.85, 0.36), 0.012)
	for i: int in 29:
		var x := -0.39 + i * 0.029
		var p := duvet_point(x / 1.98 + 0.5, 1.38 / 1.62) + Vector3(0, 0.043, 0)
		k.tube([p, p + Vector3(0.002, -0.01, 0.025), p + Vector3(0.004, -0.02, 0.045)], 0.0018, Kit.HERE, P.m(k, &"knit", P.WOOL), true, 0, 5)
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

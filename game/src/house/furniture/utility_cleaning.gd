class_name UtilityCleaning
extends RefCounted
## East-wall stations leave the central aisle and both door sweeps empty.

const P := preload("res://src/house/furniture/utility_parts.gd")


static func litter(root: Node3D) -> void:
	root.add_to_group("litter")
	root.position = Vector3(0.115, 0, -3.62)
	var k := Kit.new()
	var f := Kit.HERE
	k.frame = f
	KitchenParts.loft(k, Vector2(0.35, 0.45), 0.042, [[-0.020, 0], [-0.006, 0.010], [0, 0.090], [-0.003, 0.105], [-0.013, 0.105], [-0.016, 0.087], [-0.028, 0.017], [-0.040, 0.012]], Kit.HERE, P.mat(k, &"plastic", Color(0.43, 0.51, 0.47)), 0.002, 7, true)
	# A depressed middle and kicked-up corners make this a used granular bed, not a flat beige slab.
	var sand := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.284
		var z := (v - 0.5) * 0.382
		return Vector3(x, _height(x, z), z)
	k.sheet(32, 42, sand, Kit.HERE, P.mat(k, &"plaster", Color(0.66, 0.63, 0.57)), Vector2(0.284, 0.382), 0.002)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3506
	for i in 550:
		var x := rng.randf_range(-0.139, 0.139)
		var z := rng.randf_range(-0.187, 0.187)
		var r := rng.randf_range(0.0011, 0.0022)
		k.sphere(Vector3(r, r * 0.65, r * 0.81), Kit.put(x, _height(x, z) + r * 0.3, z, rng.randf() * 360), P.mat(k, &"plaster", Color(0.56, 0.54, 0.50).lerp(Color(0.86, 0.83, 0.76), rng.randf())), 6)
	k.build(root, "TrayAndGrains")
	# 48 contacts follow the height field, so paws do not hover above the central hollow.
	for iz in 8:
		for ix in 6:
			var x := (ix + 0.5) * 0.284 / 6.0 - 0.142
			var z := (iz + 0.5) * 0.382 / 8.0 - 0.191
			var h := _height(x, z)
			Kit.solid(root, Vector3(0.284 / 6, h, 0.382 / 8), f * Kit.put(x, h * 0.5, z), &"stone", Mats.color(&"plaster", Color(0.66, 0.63, 0.57)))
	for s: float in [-1.0, 1.0]:
		Kit.solid(root, Vector3(0.012, 0.092, 0.43), f * Kit.put(s * 0.166, 0.052, 0), &"plastic", Mats.color(&"plastic", P.BLUE))
		Kit.solid(root, Vector3(0.32, 0.092, 0.012), f * Kit.put(0, 0.052, s * 0.216), &"plastic", Mats.color(&"plastic", P.BLUE))
	_scoop(root)


static func _height(x: float, z: float) -> float:
	return 0.033 + 0.017 * pow(absf(z) / 0.191, 3) + 0.006 * pow(absf(x) / 0.142, 2) + 0.0018 * sin(x * 112 + sin(z * 51)) * cos(z * 94)


static func _scoop(root: Node3D) -> void:
	var k := Kit.new()
	# The scoop hangs edge-on against the wall, clear of the litter opening.
	k.frame = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(0.205, 0.43, 0))
	for i in 7:
		k.box(Vector3(0.006, 0.106, 0.007), Vector3(-0.039 + i * 0.013, -0.052, 0.008), P.mat(k, &"plastic", Color(0.70, 0.67, 0.51)))
	for x: float in [-0.045, 0.045]:
		k.box(Vector3(0.007, 0.11, 0.024), Vector3(x, -0.052, 0), P.mat(k, &"plastic", Color(0.70, 0.67, 0.51)))
	k.box(Vector3(0.096, 0.008, 0.022), Vector3(0, -0.108, 0), P.mat(k, &"plastic", Color(0.70, 0.67, 0.51)))
	k.rod(Vector3(0, 0, 0), Vector3(0, 0.17, 0), 0.008, P.mat(k, &"plastic", Color(0.70, 0.67, 0.51)))
	k.tube([Vector3(0, 0.16, -0.004), Vector3(0, 0.185, -0.014), Vector3(0, 0.19, -0.006)], 0.003, Kit.HERE, P.mat(k, &"chrome"))
	k.build(root, "SlottedScoop")


static func dock(root: Node3D) -> void:
	root.add_to_group("vacuum_dock")
	root.position = Vector3(0.185, 0, -2.885)
	var k := Kit.new()
	k.frame = Kit.put(0, 0, 0, -90)
	# Local front is +z: rotate it west, toward the empty docking approach.
	k.slab(Vector3(0.30, 0.016, 0.29), 0.025, Vector3(0, 0.008, 0), P.mat(k, &"plastic", P.DARK), 0.003)
	P.box(k, root, Vector3(0.28, 0.20, 0.052), Kit.put(0, 0.115, -0.110), &"plastic", P.DARK)
	Kit.solid(root, Vector3(0.29, 0.016, 0.30), Vector3(0, 0.008, 0), &"plastic", Mats.color(&"plastic", P.DARK))
	for x: float in [-0.067, 0.067]:
		k.box(Vector3(0.024, 0.003, 0.027), Vector3(x, 0.018, 0.03), P.mat(k, &"brass"), 0.001)
	k.box(Vector3(0.13, 0.047, 0.004), Vector3(0, 0.15, -0.081), P.mat(k, &"glass"))
	for i in 9:
		k.box(Vector3(0.0015, 0.036, 0.001), Vector3(-0.11 + i * 0.027, 0.066, -0.082), P.mat(k, &"black_metal"), 0)
	k.tube([Vector3(0.12, 0.06, -0.11), Vector3(0.14, 0.05, -0.12), Vector3(0.14, 0.19, -0.13), Vector3(0.14, 0.22, -0.13)], 0.0025, Kit.HERE, P.mat(k, &"rubber", P.DARK))
	k.build(root, "EmptyChargingDock")


static func tools(root: Node3D) -> void:
	var k := Kit.new()
	# Hooks face west; handles remain inside the slim bucket envelope.
	for z: float in [-3.32, -3.22, -3.12]:
		k.box(Vector3(0.012, 0.075, 0.035), Vector3(0.330, 1.56, z), P.mat(k, &"oak"))
		k.tube([Vector3(0.322, 1.57, z), Vector3(0.291, 1.57, z), Vector3(0.285, 1.59, z)], 0.0035, Kit.HERE, P.mat(k, &"chrome"))
	# Broom hangs by a leather loop so its bristles keep their shape.
	k.rod(Vector3(0.25, 0.35, -3.32), Vector3(0.28, 1.53, -3.32), 0.010, P.mat(k, &"birch"))
	k.tube([Vector3(0.28, 1.51, -3.32), Vector3(0.285, 1.61, -3.32), Vector3(0.29, 1.54, -3.32)], 0.002, Kit.HERE, P.mat(k, &"leather", Color(0.40, 0.25, 0.16)))
	k.box(Vector3(0.052, 0.035, 0.22), Vector3(0.25, 0.36, -3.25), P.mat(k, &"birch"), 0.006)
	for i in 30:
		var z := -3.355 + i * 0.0071
		k.rod(Vector3(0.25, 0.345, z), Vector3(0.225 + 0.009 * sin(i * 5), 0.27 + 0.008 * sin(i * 3), z), 0.0026, P.mat(k, &"sisal", Color(0.75, 0.67, 0.45)))
	# Bucket is hollow: visible rolled lip, inner wall and bottom, not an opaque cylinder cap.
	var bucket := Kit.put(0.18, 0, -3.245)
	k.lathe([[0, 0], [0.095, 0], [0.10, 0.012], [0.123, 0.23], [0.120, 0.241], [0.113, 0.241], [0.112, 0.225], [0.092, 0.018], [0, 0.018]], bucket, P.mat(k, &"plastic", P.BLUE), 0.002, 40)
	var arc: Array[Vector3] = []
	for i in 17:
		var a := PI * i / 16.0
		arc.append(Vector3(0.18 + cos(a) * 0.12, 0.18 + sin(a) * 0.10, -3.245))
	k.tube(arc, 0.003, Kit.HERE, P.mat(k, &"brushed_metal"), false, 1, 8)
	k.rod(Vector3(0.16, 0.12, -3.23), Vector3(0.28, 1.56, -3.22), 0.009, P.mat(k, &"brushed_metal"))
	k.cylinder(0.012, 0.13, Vector3(0.28, 1.43, -3.22), P.mat(k, &"plastic", P.BLUE))
	for i in 28:
		var a := i * 2.39996
		var radius := 0.045 * sqrt(i / 28.0)
		k.tube([Vector3(0.16, 0.15, -3.23), Vector3(0.16 + cos(a) * radius, 0.09, -3.23 + sin(a) * radius), Vector3(0.16 + cos(a) * radius * 1.4, 0.026, -3.23 + sin(a) * radius * 1.4)], 0.0032, Kit.HERE, P.mat(k, &"cotton", Color(0.72, 0.71, 0.60)), true, 2, 6)
	# The dustpan hangs above the bucket; its turned-up sides are separate thin parts.
	var pan := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(0.316, 1.13, -3.23))
	k.slab(Vector3(0.22, 0.007, 0.18), 0.013, pan * Kit.put(0, -0.09, 0, 0, 80), P.mat(k, &"plastic", Color(0.59, 0.35, 0.25)))
	for x: float in [-0.10, 0.10]:
		k.box(Vector3(0.007, 0.17, 0.025), pan * Kit.put(x, -0.09, 0), P.mat(k, &"plastic", Color(0.59, 0.35, 0.25)))
	k.tube([pan * Vector3(0, 0, 0), pan * Vector3(0, 0.30, 0), Vector3(0.316, 1.49, -3.12), Vector3(0.316, 1.55, -3.12)], 0.008, Kit.HERE, P.mat(k, &"plastic", Color(0.59, 0.35, 0.25)))
	k.tube([Vector3(0.316, 1.54, -3.12), Vector3(0.29, 1.60, -3.12), Vector3(0.316, 1.55, -3.12)], 0.002, Kit.HERE, P.mat(k, &"leather"))
	k.build(root, "HangingCleaningTools")
	# Piecewise contacts leave the bucket hollow, with no invisible wall across the aisle.
	Kit.solid(root, Vector3(0.20, 0.018, 0.20), Vector3(0.18, 0.009, -3.245), &"plastic", Mats.color(&"plastic", P.BLUE))
	for i in 12:
		var a := TAU * i / 12.0
		Kit.solid(root, Vector3(0.059, 0.22, 0.009), Kit.put(0.18 + sin(a) * 0.113, 0.13, -3.245 + cos(a) * 0.113, rad_to_deg(a)), &"plastic", Mats.color(&"plastic", P.BLUE))
	Kit.solid(root, Vector3(0.055, 0.075, 0.22), Vector3(0.25, 0.33, -3.25), &"wood", Mats.color(&"birch"))

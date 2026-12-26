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
	# The snap-on rail rolls inward over the lip. Its two catches sit in
	# the recess below the bead, within the original tray outline.
	var size := Vector2(0.35, 0.45)
	var sage := Color(0.43, 0.51, 0.47)
	KitchenParts.loft(k, size, 0.042, [[-0.023, 0], [-0.016, 0], [-0.014, 0.004], [-0.009, 0.009],
			[-0.008, 0.013], [-0.004, 0.069], [-0.005, 0.071], [-0.004, 0.073], [-0.004, 0.091],
			[-0.014, 0.097], [-0.016, 0.087], [-0.028, 0.017], [-0.040, 0.012]],
			Kit.HERE, P.mat(k, &"plastic", sage), 0, 7, true)
	KitchenParts.loft(k, size, 0.042, [[-0.005, 0.083], [-0.001, 0.083], [0, 0.086], [0, 0.1],
			[-0.002, 0.104], [-0.005, 0.105], [-0.012, 0.105], [-0.016, 0.102], [-0.0175, 0.097],
			[-0.0175, 0.09], [-0.015, 0.087]], Kit.HERE, P.mat(k, &"plastic", Color("c3cbbd")), 0, 7)
	for z: float in [-0.128, 0.128]:
		k.extrude(Kit.round_rect(0.048, 0.023, 0.005, 3), 0.0036, Kit.put(-0.173, 0.078, z, -90),
				P.mat(k, &"plastic", Color("435b54")), 0.0005)
		for h: float in [0.071, 0.075, 0.079]:
			k.box(Vector3(0.0007, 0.0015, 0.033), Vector3(-0.17465, h, z), P.mat(k, &"plastic", sage), 0)
	# Carry the bed all the way under the side walls. Keep the original
	# sampled height field across the full paw-contact area.
	var sand := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.312
		var z := (v - 0.5) * 0.412
		var d := Vector2(maxf(absf(x) - 0.133, 0), maxf(absf(z) - 0.183, 0))
		if d.length() > 0.023:
			d = d.normalized() * 0.023
			x = signf(x) * (0.133 + d.x)
			z = signf(z) * (0.183 + d.y)
		return Vector3(x, _height(clampf(x, -0.142, 0.142), clampf(z, -0.191, 0.191)), z)
	k.sheet(36, 46, sand, Kit.HERE, P.mat(k, &"plaster", Color(0.66, 0.63, 0.57)), Vector2(0.312, 0.412))
	_grains(k)
	var tray := k.build(root, "TrayAndGrains")
	if Kit.keep:
		var shade := Kit.new()
		KitchenParts.loft(shade, size, 0.042, [[-0.016, 0], [0, 0.104], [-0.015, 0.104], [-0.024, 0.043]],
				Kit.HERE, Mats.of(&"plastic"), 0, 3, true)
		tray.set_meta(&"kit", shade)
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


## Irregular chips have two shoulders and a crest. Their buried undersides
## need no triangles. Eight shared vertices per chip keep the whole bed
## and all its grains in a single plaster surface.
static func _grains(k: Kit) -> void:
	var chip := PackedVector3Array([Vector3(1, -0.54, 0), Vector3(0.58, -0.54, -0.71),
			Vector3(-0.65, -0.54, -0.58), Vector3(-1.06, -0.54, 0.06), Vector3(-0.54, -0.54, 0.76),
			Vector3(0.63, -0.54, 0.64), Vector3(0.43, 0.64, -0.09), Vector3(-0.39, 0.72, 0.08)])
	var tris := PackedVector3Array([Vector3(0, 6, 1), Vector3(1, 6, 7), Vector3(1, 7, 2), Vector3(2, 7, 3),
			Vector3(3, 7, 4), Vector3(4, 7, 6), Vector3(4, 6, 5), Vector3(5, 6, 0)])
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var tangents := PackedVector4Array()
	for p in chip:
		normals.append(Vector3(p.x, p.y + 0.92, p.z).normalized())
		uv.append(Vector2(p.x, p.z) * 0.002)
	tangents.resize(chip.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 3506
	var plaster := Mats.of(&"plaster")
	for i in 1560:
		var x := rng.randf_range(-0.149, 0.149)
		var z := rng.randf_range(-0.198, 0.198)
		var r := rng.randf_range(0.00145, 0.00285)
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		var h := _height(clampf(x, -0.142, 0.142), clampf(z, -0.191, 0.191))
		tangents.fill(Vector4(b.x.x, 0, b.x.z, 1))
		k.tint = Color(0.50, 0.48, 0.44).lerp(Color(0.89, 0.84, 0.77), rng.randf())
		k.raw(plaster, Transform3D(b.scaled(Vector3.ONE * r), Vector3(x, h, z)), chip, normals, tangents, uv, tris)


static func _scoop(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(0.205, 0.43, 0))
	var shade: Kit = Kit.new() if Kit.keep else null
	if shade: shade.frame = k.frame
	var straw := Color("c5b686")
	# Ribs fan into the scraping edge and run back into one moulded shoulder.
	# The shadow keeps each of the open slots between them.
	for i in range(-3, 4):
		var rib := func(u: float, v: float) -> Vector3:
			return Vector3(i * (0.0106 + 0.002 * v) + (u - 0.5) * 0.006, -0.006 - 0.098 * v,
					-0.003 + 0.017 * v * v + 0.00025 * i * i)
		k.sheet(1, 6, rib, Kit.HERE, P.mat(k, &"plastic", straw), Vector2(0.006, 0.1), 0.0032)
		if shade: shade.sheet(1, 2, rib, Kit.HERE, Mats.of(&"plastic"))
	for s: float in [-1, 1]:
		var side := func(u: float, v: float) -> Vector3:
			var depth := 0.023 - v * 0.014
			return Vector3(s * (0.037 + 0.007 * v), -0.003 - 0.102 * v,
					-0.006 + 0.017 * v * v + (u if s > 0 else 1.0 - u) * depth)
		k.sheet(2, 7, side, Kit.HERE, P.mat(k, &"plastic", straw), Vector2(0.02, 0.10), 0.0036)
		if shade: shade.sheet(1, 2, side, Kit.HERE, Mats.of(&"plastic"))
	k.extrude(Kit.round_rect(0.083, 0.017, 0.006, 4), 0.021, Vector3(0, -0.003, 0.002), P.mat(k, &"plastic", straw), 0.001)
	k.box(Vector3(0.096, 0.007, 0.011), Kit.put(0, -0.104, 0.015, 0, -12), P.mat(k, &"plastic", straw), 0.001)
	k.lathe([[0.008, 0.002], [0.012, 0.005], [0.012, 0.008], [0.009, 0.017], [0.007, 0.045], [0.008, 0.061],
			[0.01, 0.066], [0.01, 0.149], [0.012, 0.158], [0.011, 0.165], [0.008, 0.169], [0, 0.169]],
			Vector3.ZERO, P.mat(k, &"plastic", straw), 0, 16)
	k.lathe([[0.009, 0.065], [0.0106, 0.069], [0.011, 0.145], [0.0107, 0.151], [0.009, 0.153]],
			Vector3.ZERO, P.mat(k, &"rubber", P.BLUE), 0, 16)
	for i in 4:
		k.box(Vector3(0.012, 0.0017, 0.0023), Vector3(0, 0.078 + i * 0.005, 0.010), P.mat(k, &"rubber", P.BLUE), 0.0004)
	# The small bail bears on the crown of the hook. The rosette seats on the wall.
	k.tube([Vector3(-0.007, 0.161, 0), Vector3(-0.01, 0.18, 0), Vector3(-0.007, 0.189, 0),
			Vector3(0, 0.192, 0), Vector3(0.007, 0.189, 0), Vector3(0.01, 0.18, 0), Vector3(0.007, 0.161, 0)],
			0.0028, Kit.HERE, P.mat(k, &"plastic", straw), true, 0, 7)
	k.lathe([[0.018, -0.020], [0.018, -0.017], [0.013, -0.015], [0.006, -0.012], [0, -0.011]],
			Kit.put(0, 0.1865, 0) * P.OUT, P.mat(k, &"chrome"), 0, 16)
	k.tube([Vector3(0, 0.1865, -0.014), Vector3(0, 0.1865, 0), Vector3(0, 0.189, 0.008),
			Vector3(0, 0.197, 0.011)], 0.003, Kit.HERE, P.mat(k, &"chrome"), true, 2, 8)
	var scoop := k.build(root, "SlottedScoop")
	if shade:
		var plastic := Mats.of(&"plastic")
		shade.box(Vector3(0.083, 0.017, 0.021), Vector3(0, -0.003, 0.002), plastic, 0)
		shade.box(Vector3(0.096, 0.007, 0.011), Vector3(0, -0.104, 0.015), plastic, 0)
		shade.box(Vector3(0.020, 0.169, 0.018), Vector3(0, 0.084, 0), plastic, 0)
		shade.box(Vector3(0.028, 0.028, 0.006), Vector3(0, 0.186, -0.017), plastic, 0)
		scoop.set_meta(&"kit", shade)


static func dock(root: Node3D) -> void:
	root.add_to_group("vacuum_dock")
	root.position = Vector3(0.185, 0, -2.885)
	var k := Kit.new()
	k.frame = Kit.put(0, 0, 0, -90)
	# Leave the approach and the two contact centres under the robot clear.
	var graphite := Color("42484a")
	k.slab(Vector3(0.30, 0.016, 0.29), 0.025, Vector3(0, 0.008, 0), P.mat(k, &"plastic", P.DARK), 0.003)
	# A shallow approach bevel rolls off the front of the mat. Keep its tip
	# inside the station footprint and its top below the two tyre seats.
	k.extrude([[0.140, 0.0003], [0.1645, 0.0003], [0.1645, 0.0028],
			[0.146, 0.0145], [0.143, 0.0158], [0.140, 0.0158]], 0.266,
			Kit.put(0, 0, 0, -90), P.mat(k, &"rubber", graphite), 0.0006)
	for i in 2:
		var p := Vector3(0, 0.0162, 0.091 + i * 0.011)
		k.quad(p + Vector3(-0.011, 0, 0.004), p - Vector3.BACK * 0.004,
				p + Vector3(0.011, 0, 0.004), p - Vector3.BACK * 0.0005,
				P.mat(k, &"plastic", Color("8da6a2")))
	k.extrude(Kit.round_rect(0.28, 0.20, 0.019), 0.052, Vector3(0, 0.115, -0.110),
			P.mat(k, &"plastic", graphite), 0.003)
	Kit.solid(root, Vector3(0.28, 0.20, 0.052), k.frame * Kit.put(0, 0.115, -0.110), &"plastic", Mats.color(&"plastic", P.DARK))
	Kit.solid(root, Vector3(0.29, 0.016, 0.30), Vector3(0, 0.008, 0), &"plastic", Mats.color(&"plastic", P.DARK))
	for s: float in [-1, 1]:
		var contact := s * 0.067
		k.slab(Vector3(0.034, 0.002, 0.039), 0.005, Vector3(contact, 0.0165, 0.03), P.mat(k, &"rubber", graphite), 0.0004)
		k.box(Vector3(0.024, 0.003, 0.027), Vector3(contact, 0.018, 0.03), P.mat(k, &"brass"), 0.001)
		# The robot shoes touch only the flat centre of each contact.
		for end: float in [-1.0, 1.0]:
			k.lathe([[0.00145, 0], [0.00105, 0.00025], [0, 0.00025]],
					Vector3(contact, 0.01949, 0.03 + 0.011 * end), P.mat(k, &"brass", Color("bfa771")), 0, 8)
		for i in 9:
			k.box(Vector3(0.025, 0.001, 0.004), Vector3(s * 0.115, 0.0161, -0.043 + i * 0.020), P.mat(k, &"rubber", graphite), 0)
		# Raised guide on the outer edge of each track, clear of the wheel.
		k.extrude([[0.058, 0.0158], [0.135, 0.0158], [0.123, 0.0184],
				[0.064, 0.0184]], 0.004, Kit.put(s * 0.135, 0, 0, -90), P.mat(k, &"rubber", graphite), 0.0004)
	# A smoked receiver window with two directional eyes and a smaller centre diode.
	k.extrude(Kit.round_rect(0.273, 0.103, 0.016), 0.006, Vector3(0, 0.160, -0.083),
			P.mat(k, &"plastic", P.DARK), 0.0015)
	k.extrude(Kit.round_rect(0.267, 0.097, 0.014), 0.004, Vector3(0, 0.160, -0.079),
			P.mat(k, &"plastic", Color("d7d9ce")), 0.001)
	k.extrude(Kit.round_rect(0.190, 0.059, 0.024), 0.006, Vector3(0, 0.157, -0.075),
			P.mat(k, &"gloss", Color("11191c")), 0.001)
	KitchenParts.loft(k, Vector2(0.19, 0.059), 0.024, [[0, 0.001], [0, 0.005], [-0.001, 0.007],
			[-0.003, 0.008], [-0.004, 0.008], [-0.004, 0.003]],
			Kit.put(0, 0.157, -0.075) * P.OUT, P.mat(k, &"plastic", Color("232a2d")), 0, 5)
	for x: float in [-0.061, 0, 0.061]:
		var r := 0.008 if x == 0 else 0.014
		var sensor := Kit.put(x, 0.157, -0.072) * P.OUT
		k.lathe([[r, -0.0005], [r, 0.001], [r * 0.86, 0.002], [r * 0.75, 0.001],
				[r * 0.64, 0.0002], [0, 0.0002]], sensor, P.mat(k, &"black_metal", Color("eeeeef")), 0, 18)
		k.sphere(Vector3(r * 0.75, r * 0.75, 0.0022), Vector3(x, 0.157, -0.0715),
				P.mat(k, &"gloss", Color("29383c") if x != 0 else Color("3a2823")), 12)
	k.extrude(Kit.round_rect(0.185, 0.054, 0.022), 0.0015, Vector3(0, 0.157, -0.068),
			P.mat(k, &"glass"), 0.0005)
	# The lightning mark identifies the base independently of the vacuum's
	# own live status ring. Small louvers vent the lower enclosure.
	k.extrude([Vector2(-0.001, 0.013), Vector2(0.005, 0.013), Vector2(0, 0.002),
			Vector2(0.006, 0.002), Vector2(-0.004, -0.013), Vector2(-0.001, -0.002),
			Vector2(-0.007, -0.002)], 0.0006, Vector3(0.112, 0.157, -0.077), P.mat(k, &"gloss", graphite), 0)
	for i in 21:
		k.extrude(Kit.round_rect(0.0045, 0.032, 0.002, 2), 0.001, Vector3((i - 10) * 0.011, 0.063, -0.084),
				P.mat(k, &"rubber", P.DARK), 0)
	# Strain relief and a right-angle low-voltage connector sit above the skirting.
	# The light grey lead can be seen against the dark sidewall even with
	# the robot parked. Both ends disappear inside the moulded boots.
	var rubber := P.mat(k, &"rubber", Color("c0beb4"))
	k.tube([Vector3(0.140, 0.071, -0.115), Vector3(0.146, 0.077, -0.115), Vector3(0.148, 0.131, -0.119),
			Vector3(0.145, 0.167, -0.126), Vector3(0.134, 0.176, -0.142)], 0.0027, Kit.HERE, rubber, true, 1, 9)
	k.tint = Color("636262")
	k.tube([Vector3(0.14, 0.071, -0.115), Vector3(0.146, 0.077, -0.115), Vector3(0.1464, 0.084, -0.1154)],
			[0.005, 0.004, 0.0033], Kit.HERE, rubber, true, 1, 9)
	k.box(Vector3(0.01, 0.013, 0.014), Vector3(0.139, 0.071, -0.115), rubber, 0.002)
	k.box(Vector3(0.024, 0.025, 0.018), Vector3(0.13, 0.176, -0.146), rubber, 0.002)
	var dock_mesh := k.build(root, "EmptyChargingDock")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = k.frame
		shade.box(Vector3(0.30, 0.016, 0.29), Vector3(0, 0.008, 0), rubber, 0)
		shade.box(Vector3(0.28, 0.20, 0.052), Vector3(0, 0.115, -0.11), rubber, 0)
		shade.box(Vector3(0.27, 0.1, 0.009), Vector3(0, 0.16, -0.080), rubber, 0)
		dock_mesh.set_meta(&"kit", shade)


static func tools(root: Node3D) -> void:
	var k := Kit.new()
	var shade: Kit = Kit.new() if Kit.keep else null
	_hooks(k, shade)
	_broom(k, shade)
	_bucket(k, shade)
	_mop(k, shade)
	_pan(k, shade)
	var tools_mesh := k.build(root, "HangingCleaningTools")
	if shade: tools_mesh.set_meta(&"kit", shade)
	# Piecewise contacts leave the bucket hollow, with no invisible wall across the aisle.
	Kit.solid(root, Vector3(0.20, 0.018, 0.20), Vector3(0.18, 0.009, -3.245), &"plastic", Mats.color(&"plastic", P.BLUE))
	for i in 12:
		var a := TAU * i / 12.0
		Kit.solid(root, Vector3(0.059, 0.22, 0.009), Kit.put(0.18 + sin(a) * 0.113, 0.13, -3.245 + cos(a) * 0.113, rad_to_deg(a)), &"plastic", Mats.color(&"plastic", P.BLUE))
	Kit.solid(root, Vector3(0.055, 0.075, 0.22), Vector3(0.25, 0.33, -3.25), &"wood", Mats.color(&"birch"))


static func _hooks(k: Kit, shade: Kit) -> void:
	var rail := Kit.put(0.33, 1.56, -3.23, -90)
	k.extrude(Kit.round_rect(0.272, 0.079, 0.011), 0.014, rail, P.mat(k, &"oak"), 0.002)
	if shade: shade.box(Vector3(0.272, 0.079, 0.017), rail, Mats.of(&"oak"), 0)
	for i in 3:
		var z := -3.32 + i * 0.10
		var at := Kit.put(0.323, 1.57, z, -90)
		k.cylinder(0.017, 0.004, at * Kit.put(0, 0, -0.017) * P.OUT, P.mat(k, &"rubber", P.DARK), 0)
		k.extrude(Kit.round_rect(0.026, 0.056, 0.010, 4), 0.004, at * Kit.put(0, -0.008, 0.001),
				P.mat(k, &"brushed_metal"), 0.0007)
		for y: float in [-0.028, 0.012]:
			k.lathe([[0.003, 0.002], [0.003, 0.0036], [0.002, 0.004], [0, 0.004]],
					at * Kit.put(0, y, 0) * P.OUT, P.mat(k, &"chrome"), 0, 10)
			k.box(Vector3(0.004, 0.0007, 0.0004), at * Kit.put(0, y, 0.004, 0, 0, i * 41 + 11), P.mat(k, &"rubber", P.DARK), 0)
		k.tube([Vector3(0.322, 1.57, z), Vector3(0.300, 1.57, z),
				Vector3(0.290, 1.573, z), Vector3(0.285, 1.59, z)], 0.0035, Kit.HERE, P.mat(k, &"chrome"), true, 2, 10)
		# Each strap goes over the level portion of its own hook. Both ends
		# are fastened to the sides of the handle with the same through-pin.
		var h: float = [1.512, 1.545, 1.518][i]
		var x: float = [0.280, 0.279, 0.312][i]
		var loop := [Vector3(x, h, z - 0.009), Vector3(0.299, 1.557, z - 0.010), Vector3(0.300, 1.571, z - 0.007),
				Vector3(0.300, 1.576, z), Vector3(0.300, 1.571, z + 0.007), Vector3(0.299, 1.557, z + 0.010), Vector3(x, h, z + 0.009)]
		k.tube(loop, 0.0027, Kit.HERE, P.mat(k, &"leather", Color("734934")), true, 0, 7)
		k.cylinder(0.0034, 0.025, Kit.put(x, h, z - 0.0125) * P.OUT, P.mat(k, &"brass"), 0.0006)
		if shade:
			shade.box(Vector3(0.038, 0.007, 0.007), Vector3(0.304, 1.57, z), Mats.of(&"oak"), 0)
			shade.tube(loop, 0.0027, Kit.HERE, Mats.of(&"oak"), false, 0, 4)


## Both the collar and the shaft use the same leaning axis.
static func _shaft(foot: Vector3, head: Vector3) -> Transform3D:
	var up := (head - foot).normalized()
	var right := up.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(right, up, right.cross(up)), foot)


static func _broom(k: Kit, shade: Kit) -> void:
	var base := Vector3(0.25, 0.36, -3.25)
	var top := Vector3(0.28, 1.53, -3.32)
	var shaft := _shaft(base, top)
	k.rod(base, top, 0.010, P.mat(k, &"birch"))
	k.slab(Vector3(0.052, 0.035, 0.22), 0.018, base, P.mat(k, &"birch"), 0.003)
	k.slab(Vector3(0.048, 0.007, 0.213), 0.015, base + Vector3.DOWN * 0.018, P.mat(k, &"oak"), 0.001)
	k.lathe([[0.022, 0.014], [0.022, 0.02], [0.018, 0.022], [0.014, 0.033],
			[0.013, 0.056], [0.014, 0.058], [0.014, 0.062], [0.01, 0.063]],
			shaft, P.mat(k, &"brushed_metal"), 0, 16)
	for s: float in [-1.0, 1.0]:
		k.cylinder(0.0036, 0.002, Kit.put(0.25, 0.3765, -3.25 + s * 0.077), P.mat(k, &"brass"), 0.0004)
		k.box(Vector3(0.005, 0.0003, 0.0008), Kit.put(0.25, 0.3786, -3.25 + s * 0.077, s * 35), P.mat(k, &"rubber", P.DARK), 0)
	# Staggered tufts fan towards the worn edge. A few longer fibres break
	# up the silhouette without the expense of individual hair geometry.
	for row in 3:
		for i in 27:
			var t := i / 26.0 - 0.5
			var z := -3.25 + t * 0.191 + 0.002 * (row % 2)
			var root := Vector3(0.25 + (row - 1) * 0.012, 0.341, z)
			var fall := Vector3(-0.012 + (row - 1) * 0.006 + 0.0015 * sin(i * 7.7),
					-0.068 + 0.0028 * sin(i * 3.4 + row) + t * t * 0.008, 0.018 * t + 0.001 * cos(i * 3.45))
			var straw := Color("dcbd84").lerp(Color("fff1bd"), 0.5 + 0.5 * sin(i * 13.8 + row))
			k.tube([root, root + fall * 0.67, root + fall], [0.003, 0.0048, 0.0044],
					Kit.HERE, P.mat(k, &"sisal", straw), false, 1, 5)
			if row == 0:
				k.tube([root, root + fall + Vector3(-0.006, -0.002, 0.003 * sin(i * 2.0))], 0.00085,
						Kit.HERE, P.mat(k, &"sisal", Color("ffedcb")), false, 0, 4)
	if shade:
		var wood := Mats.of(&"birch")
		shade.tube([base, top], 0.01, Kit.HERE, wood, false, 0, 6)
		shade.box(Vector3(0.052, 0.039, 0.22), base, wood, 0)
		shade.box(Vector3(0.041, 0.071, 0.21), Kit.put(0.244, 0.306, -3.25, 0, 0, -10), wood, 0)


static func _bucket(k: Kit, shade: Kit) -> void:
	var bucket := Kit.put(0.18, 0, -3.245)
	var blue := P.mat(k, &"plastic", P.BLUE)
	k.lathe([[0, 0.005], [0.088, 0.005], [0.09, 0], [0.096, 0], [0.1, 0.006], [0.1, 0.012],
			[0.104, 0.016], [0.104, 0.021], [0.102, 0.025], [0.117, 0.190], [0.119, 0.208],
			[0.122, 0.21], [0.122, 0.216], [0.119, 0.219], [0.12, 0.233], [0.116, 0.238],
			[0.112, 0.225], [0.094, 0.026], [0.089, 0.018], [0, 0.018]], bucket, blue, 0, 40)
	k.lathe([[0.119, 0.226], [0.124, 0.226], [0.126, 0.229], [0.126, 0.237], [0.123, 0.241],
			[0.114, 0.241], [0.1115, 0.238], [0.1115, 0.226], [0.114, 0.222]],
			bucket, P.mat(k, &"plastic", Color("9eafa6")), 0, 40)
	# The bail folds down on the aisle side, clear of both the bristles
	# and the mop. Its grip occupies the straight middle of the wire.
	for s: float in [-1, 1]:
		var axis := bucket * Kit.put(0, 0.19, 0, 0, 90 * s)
		k.lathe([[0.017, 0.110], [0.019, 0.118], [0.016, 0.122], [0, 0.122]],
				axis, P.mat(k, &"plastic", P.BLUE), 0, 16)
		k.lathe([[0.007, 0.121], [0.007, 0.127], [0.005, 0.13], [0, 0.13]],
				axis, P.mat(k, &"brushed_metal"), 0, 14)
	var wire := []
	for i in 17:
		if i > 6 and i < 10: continue
		var angle := i * PI / 16.0
		var drop := 1.0 if i == 6 or i == 10 else sin(angle)
		wire.append(Vector3(-0.127 * drop, 0.19 - 0.10 * drop, 0.124 * cos(angle)))
	k.tube(wire, 0.0028, bucket, P.mat(k, &"brushed_metal"), false, 0, 8)
	k.lathe([[0.002, -0.043], [0.008, -0.043], [0.010, -0.041], [0.010, -0.036],
			[0.008, -0.034], [0.009, -0.026], [0.009, 0.026], [0.008, 0.034],
			[0.010, 0.036], [0.010, 0.041], [0.008, 0.043], [0.002, 0.043]],
			bucket * Kit.put(-0.127, 0.09, 0) * P.OUT, P.mat(k, &"plastic", Color("c5cbb7")), 0, 14)
	if shade:
		shade.lathe([[0, 0], [0.10, 0], [0.125, 0.241], [0.112, 0.241], [0.094, 0.018], [0, 0.018]],
				bucket, blue, 0, 20)
		shade.tube(wire, 0.003, bucket, blue, false, 0, 4)
		shade.box(Vector3(0.018, 0.018, 0.086), bucket * Kit.put(-0.127, 0.09, 0), blue, 0)


static func _mop(k: Kit, shade: Kit) -> void:
	var base := Vector3(0.16, 0.12, -3.23)
	var top := Vector3(0.28, 1.56, -3.22)
	var foot := _shaft(base, top)
	var grip := Transform3D(foot.basis, top)
	k.rod(base, top - foot.basis.y * 0.005, 0.009, P.mat(k, &"brushed_metal"))
	k.lathe([[0.008, -0.135], [0.012, -0.133], [0.013, -0.126], [0.011, -0.121], [0.011, -0.04],
			[0.013, -0.034], [0.013, -0.005], [0.010, 0.001], [0, 0.001]],
			grip, P.mat(k, &"plastic", P.BLUE), 0, 16)
	for i in 5:
		var y := -0.112 + i * 0.011
		k.lathe([[0.010, y], [0.012, y + 0.0015], [0.012, y + 0.004], [0.010, y + 0.0055]],
				grip, P.mat(k, &"rubber", Color("4a6464")), 0, 16)
	k.lathe([[0, -0.003], [0.027, -0.003], [0.027, 0.009], [0.023, 0.014], [0.015, 0.02],
			[0.012, 0.042], [0.008, 0.044]], foot, P.mat(k, &"plastic", P.BLUE), 0, 20)
	for i in 28:
		var a := i * 2.39996
		var axis := Vector3(cos(a), 0, sin(a))
		var radius := 0.045 * sqrt((i + 1) / 28.0)
		var strand := [base + axis * radius * 0.4, Vector3(0.16, 0.084, -3.23) + axis * radius,
				Vector3(0.16, 0.032, -3.23) + axis * radius * 1.25,
				Vector3(0.16, 0.022, -3.23) + axis * radius * 1.42 + Vector3(sin(a), 0, -cos(a)) * 0.008]
		k.tube(strand, [0.0046, 0.0055, 0.005, 0.004], Kit.HERE,
				P.mat(k, &"cotton", Color("d5ccaf") if i % 3 != 0 else Color("c1b595")), false, 1, 6)
	if shade:
		var metal := Mats.of(&"brushed_metal")
		shade.tube([base, top], 0.009, Kit.HERE, metal, false, 0, 6)
		shade.lathe([[0, 0.02], [0.062, 0.02], [0.023, 0.129], [0, 0.136]],
				Vector3(0.16, 0, -3.23), metal, 0, 10)


static func _pan(k: Kit, shade: Kit) -> void:
	var pan := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(0.316, 1.13, -3.23))
	var clay := Color(0.59, 0.35, 0.25)
	var blade := func(u: float, v: float) -> Vector3:
		var side := 2.0 * u - 1.0
		return Vector3(side * (0.088 + v * 0.018), -0.004 - 0.17 * v,
				-0.007 + 0.016 * v * v + 0.003 * side * side)
	k.sheet(12, 8, blade, pan, P.mat(k, &"plastic", clay), Vector2(0.20, 0.17), 0.0035)
	for s: float in [-1, 1]:
		var wing := func(u: float, v: float) -> Vector3:
			var p: Vector3 = blade.call(0.5 + s * 0.5, v)
			var h := 0.028 - 0.022 * v * v
			p.z += (u if s > 0 else 1.0 - u) * h - 0.003
			return p
		k.sheet(1, 8, wing, pan, P.mat(k, &"plastic", clay), Vector2(0.024, 0.17), 0.004)
		if shade: shade.sheet(1, 3, wing, pan, Mats.of(&"plastic"))
		for u: float in [0.167, 0.333]:
			var rib := []
			for i in 7:
				var p: Vector3 = blade.call(0.5 + u * s, i / 8.0)
				rib.append(p)
			k.tube(rib, 0.0018, pan, P.mat(k, &"plastic", clay), false, 1, 6)
	k.box(Vector3(0.185, 0.014, 0.032), pan * Kit.put(0, -0.005, 0.005), P.mat(k, &"plastic", clay), 0.0025)
	k.box(Vector3(0.22, 0.012, 0.008), pan * Kit.put(0, -0.174, 0.01), P.mat(k, &"rubber", Color("49433c")), 0.001)
	# A flared socket joins the angled handle to the back of the blade.
	k.lathe([[0.013, -0.002], [0.021, 0.003], [0.021, 0.007], [0.013, 0.022],
			[0.011, 0.049], [0.012, 0.054], [0.008, 0.058]], pan * Kit.put(0, 0, 0.003),
			P.mat(k, &"plastic", clay), 0, 16)
	var handle := [Vector3(0, 0.046, 0.003), Vector3(0, 0.103, 0.003), Vector3(0.012, 0.141, 0.003),
			Vector3(0.095, 0.246, 0.004), Vector3(0.11, 0.28, 0.004), Vector3(0.11, 0.393, 0.004)]
	k.tube(handle, 0.008, pan, P.mat(k, &"plastic", clay), true, 0, 12)
	k.lathe([[0.0075, 0.303], [0.011, 0.307], [0.011, 0.313], [0.010, 0.317],
			[0.010, 0.381], [0.011, 0.388], [0.011, 0.397], [0.008, 0.4], [0, 0.4]],
			pan * Kit.put(0.11, 0, 0.004), P.mat(k, &"rubber", Color("754534")), 0, 14)
	if shade:
		var plastic := Mats.of(&"plastic")
		shade.sheet(2, 3, blade, pan, plastic, Vector2.ONE, 0.0035)
		shade.box(Vector3(0.185, 0.014, 0.032), pan * Kit.put(0, -0.005, 0.005), plastic, 0)
		shade.tube(handle, 0.008, pan, plastic, false, 0, 5)
		shade.tube([Vector3(0, 0, 0.003), Vector3(0, 0.052, 0.003)], [0.023, 0.009], pan, plastic, false, 0, 6)

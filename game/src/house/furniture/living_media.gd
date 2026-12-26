class_name LivingMedia
extends RefCounted
## Media furniture, including the backs seen from the cat's height. Front is -z; at is the floor centre.
## Example: var screen := LivingMedia.television(root, Kit.put(2, 0, 1)); var deck := LivingMedia.records(root, Kit.put(4, 0, 1))


static func television(root: Node3D, at: Transform3D) -> Node3D:
	var k := LivingKit.start("TelevisionCabinet")
	k.frame = at
	var wood := Mats.of("walnut")
	var black := Mats.of("plastic", Color(0.035, 0.036, 0.040))
	var white := Mats.of("plastic", Color(0.87, 0.87, 0.83))
	var rubber := Mats.of("rubber", Color(0.025, 0.025, 0.028))
	var metal := Mats.of("brushed_metal")
	var brass := Mats.of("brass")
	var gi := Mats.color("walnut")
	# Register all surface slots in the same order on a cached build.
	for material: Material in [wood, black, white, rubber, metal]: k.only(material)
	if not k.known: _tv_shadow(k)
	k.quiet = true
	_board(k, root, Vector3(1.70, 0.019, 0.42), Kit.put(0, 0.4905, 0), wood, gi, 0.008)
	_board(k, root, Vector3(1.662, 0.019, 0.42), Kit.put(0, 0.1845, 0), wood, gi)
	for x: float in [-0.8405, -0.29, 0.29, 0.8405]:
		_board(k, root, Vector3(0.019, 0.287, 0.42), Kit.put(x, 0.3375, 0), wood, gi)
	for x: float in [-0.56525, 0.56525]:
		# Seat the panel and shelf ends in shallow rebates beyond the eased edges.
		k.box(Vector3(0.5345, 0.290, 0.019), Vector3(x, 0.3375, 0.1995), wood, 0.001)
		k.box(Vector3(0.5335, 0.019, 0.365), Vector3(x, 0.335, 0.005), wood, 0.0013)
		_tv_door(root, at, x < 0, wood, brass, gi)
	_board(k, root, Vector3(0.561, 0.019, 0.38), Kit.put(0, 0.335, 0.005), wood, gi)
	_legs(k, [-0.78, 0.0, 0.78], 0.16, wood, metal)
	_edging(k, 0.85, 0.21, 0.4905, 0.335, 0.019, wood)
	_nosing(k, 0.279, 0.185, 0.335, wood)
	# Devices sit on the boards, with the router's antennas clear of the top.
	k.box(Vector3(0.27, 0.055, 0.24), Vector3(-0.065, 0.2215, -0.035), black)
	k.box(Vector3(0.165, 0.002, 0.0015), Vector3(-0.080, 0.232, -0.1558), rubber, 0.0)
	k.box(Vector3(0.013, 0.005, 0.002), Vector3(0.048, 0.226, -0.1558), rubber, 0.0)
	_glow(root, at * Kit.put(0.048, 0.226, -0.157), Vector3(0.009, 0.002, 0.001), Color(0.65, 0.82, 1), 0.25, "ConsoleLight")
	k.slab(Vector3(0.17, 0.027, 0.105), 0.009, Vector3(-0.11, 0.358, -0.035), white)
	for x: float in [-0.177, -0.043]:
		k.tube([Vector3(x, 0.367, 0.014), Vector3(x, 0.373, 0.019), Vector3(x, 0.380, 0.022)],
			[0.006, 0.005, 0.0038], Kit.HERE, white, false, 1, 8)
		k.tube([Vector3(x, 0.364, 0.009), Vector3(x, 0.380, 0.022), Vector3(x, 0.446, 0.025)], 0.003, Kit.HERE, white)
	var green := Fixtures.glow_mat(Color(0.25, 1.0, 0.35))
	for i in 5:
		_glow_mat(root, at * Kit.put(-0.150 + i * 0.015, 0.357, -0.088), Vector3(0.002, 0.002, 0.001), green, 0.25, "RouterLight")
	k.box(Vector3(0.115, 0.032, 0.13), Vector3(0.105, 0.3605, -0.030), black)
	k.box(Vector3(0.025, 0.007, 0.001), Vector3(0.105, 0.360, -0.0958), rubber)
	# Parting lines, vents and the little plated rims of the console's USB ports.
	_mark(k, Vector3(-0.065, 0.224, -0.1553), Vector2(0.263, 0.0014), rubber)
	_mark(k, Vector3(-0.110, 0.351, -0.0878), Vector2(0.150, 0.001), metal)
	for x: float in [-0.163, -0.141]:
		_mark(k, Vector3(x, 0.210, -0.1554), Vector2(0.016, 0.007), metal)
		_mark(k, Vector3(x, 0.210, -0.1558), Vector2(0.014, 0.005), rubber)
	for i in 12:
		var x := -0.170 + 0.011 * i
		k.quad(Vector3(x - 0.0015, 0.37168, -0.042), Vector3(x + 0.0015, 0.37168, -0.042),
			Vector3(x + 0.0015, 0.37168, -0.010), Vector3(x - 0.0015, 0.37168, -0.010), rubber)
		_mark(k, Vector3(0.012 + i * 0.0036, 0.211, -0.1554), Vector2(0.0016, 0.012), rubber)
	# Insets for the indicator lenses and two contact tongues in the USB sockets.
	for i in 5:
		_mark(k, Vector3(-0.150 + i * 0.015, 0.357, -0.0878), Vector2(0.004, 0.0036), rubber)
	for x: float in [-0.163, -0.141]:
		_mark(k, Vector3(x, 0.209, -0.1561), Vector2(0.010, 0.0016), metal)
	k.tint = Color("696660")
	_mark(k, Vector3(-0.08, 0.231, -0.15665), Vector2(0.165, 0.00048), metal)
	_mark(k, Vector3(0.105, 0.351, -0.0952), Vector2(0.106, 0.0008), metal)
	for i in 5:
		_mark(k, Vector3(0.142 + i * 0.0028, 0.360, -0.0952), Vector2(0.001, 0.007), metal)
	k.tint = Color.WHITE
	_mark(k, Vector3(0.012, 0.234, -0.1553), Vector2(0.007, 0.0008), metal)
	k.quad(Vector3(0.0124, 0.239, -0.1553), Vector3(0.0116, 0.239, -0.1553),
		Vector3(0.0087, 0.2357, -0.1553), Vector3(0.0153, 0.2357, -0.1553), metal)
	if not k.known: _panel(k, black, rubber, metal)
	var screen := MeshInstance3D.new()
	screen.name = "TvScreen"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.226, 0.690)
	screen.mesh = quad
	screen.material_override = Mats.plain(Color(0.010, 0.010, 0.012), 0.20)
	screen.transform = at * Kit.put(0, 0.928, -0.0555, 180)
	screen.add_to_group("tv_screen")
	root.add_child(screen)
	_glow(root, at * Kit.put(0.53, 0.570, -0.0558), Vector3(0.003, 0.002, 0.001), Color(1, 0.025, 0.01), 0.3, "Standby")
	Kit.solid(root, Vector3(1.24, 0.715, 0.05), at * Kit.put(0, 0.9225, -0.030), &"plastic", Color(0.05, 0.05, 0.05))
	for s: float in [-1.0, 1.0]:
		var speaker_at := Kit.put(s * 0.755, 0.500, -0.02, s * 8.0)
		k.frame = at * speaker_at
		if not k.known: _speaker(k, wood, black, rubber, metal, white)
		Kit.solid(root, Vector3(0.155, 0.265, 0.185), at * speaker_at * Kit.put(0, 0.1405, 0), &"wood", gi)
	k.frame = at
	if not k.known: _tv_wires(k, black, white, rubber, metal)
	k.place(root)
	return screen


static func _tv_door(root: Node3D, at: Transform3D, left: bool, wood: Material, brass: Material, gi: Color) -> void:
	var sign_x := 1.0 if left else -1.0
	var title := "TvDoorLeft" if left else "TvDoorRight"
	var door := Leaf.hinge(root, title, at * Kit.put(-sign_x * 0.829, 0.199, -0.204), Vector3.UP, sign_x * 100.0, 2.0)
	door.sound = &"cupboard"
	var k := Kit.new()
	var centre := sign_x * 0.263
	k.tint = Color(0.54, 0.47, 0.41)
	k.box(Vector3(0.526, 0.278, 0.006), Vector3(centre, 0.139, 0), wood, 0.001)
	k.tint = Color.WHITE
	for y: float in [0.009, 0.269]:
		k.extrude([[-0.263, -0.009], [0.263, -0.009], [0.263, 0.009], [-0.263, 0.009]],
			0.012, Vector3(centre, y, -0.009), wood, 0.001)
	for x: float in [0.009, 0.517]:
		k.extrude([[-0.009, -0.121], [0.009, -0.121], [0.009, 0.121], [-0.009, 0.121]],
			0.012, Vector3(sign_x * x, 0.139, -0.009), wood, 0.001, true)
	# Round reeds let a narrow highlight travel down each door. The latch stile
	# takes the pull's through-bolt instead of leaving it between two reeds.
	for i in 28:
		var x := sign_x * (0.031 + i * 0.016)
		k.tint = Color(1.07, 1.04, 1.02) * (0.97 + 0.055 * sin(i * 4.3))
		k.tint.a = 1.0
		k.trim([[0.006, 0.0028], [0.006, 0.009], [0.0048, 0.0128], [0.0024, 0.0146],
			[-0.0024, 0.0146], [-0.0048, 0.0128], [-0.006, 0.009], [-0.006, 0.0028]],
			[Vector3(x, 0.018, 0), Vector3(x, 0.260, 0)], Vector3.FORWARD, wood, false, 0.0)
	k.tint = Color.WHITE
	k.box(Vector3(0.033, 0.242, 0.012), Vector3(sign_x * 0.491, 0.139, -0.009), wood, 0.0016)
	for y: float in [0.041, 0.237]:
		k.lathe([[0, -0.018], [0.00185, -0.017], [0.00185, -0.006], [0.0016, -0.0055],
			[0.00185, -0.005], [0.00185, 0.005], [0.0016, 0.0055], [0.00185, 0.006],
			[0.00185, 0.017], [0, 0.018]], Vector3(0, y, 0), brass, 0, 8)
	door.handle = Vector3(sign_x * 0.491, 0.145, -0.026)
	_pull(k, door.handle, 0.011, brass)
	var node := k.build(door, "Looks")
	if Kit.keep:
		var shade := Kit.new()
		shade.box(Vector3(0.526, 0.278, 0.018), Vector3(centre, 0.139, -0.006), wood, 0)
		node.set_meta(&"kit", shade)
	door.solid(Vector3(0.526, 0.278, 0.018), Vector3(centre, 0.139, -0.006), &"wood", gi)


# The replaceable screen begins at x = ±613 mm. Leave a narrow reveal all
# round, with the inset for the standby diode below the lower edge.
static func _panel(k: LivingKit, black: Material, rubber: Material, metal: Material) -> void:
	k.box(Vector3(1.24, 0.715, 0.028), Vector3(0, 0.9225, -0.041), black, 0.002)
	k.box(Vector3(0.80, 0.36, 0.035), Vector3(0, 0.815, -0.0095), black, 0.003)
	var ring := [Vector3(-0.6135, 1.2735, -0.055), Vector3(0.6135, 1.2735, -0.055),
		Vector3(0.6135, 0.5825, -0.055), Vector3(-0.6135, 0.5825, -0.055)]
	k.trim([[0.0065, -0.0025], [0.0065, 0], [0.005, 0.0018], [0.001, 0.0018], [0, 0.0008], [0, -0.0002]],
		ring, Vector3.FORWARD, black, true, 0)
	k.tint = Color("726d67")
	k.trim([[0.0053, 0.0017], [0.0047, 0.0021], [0.004, 0.0019]], ring, Vector3.FORWARD, metal, true, 0)
	_mark(k, Vector3(0, 0.576, -0.0552), Vector2(1.232, 0.0007), metal)
	k.tint = Color.WHITE
	k.lathe([[0.004, 0], [0.0036, 0.0009], [0.0025, 0.0009], [0.0022, 0.0002]],
		Kit.put(0.53, 0.570, -0.055, 0, -90), rubber, 0, 14)
	_badge(k, Vector3(0, 0.571, -0.0553), metal)
	# A two-piece plinth and saddle clamp carry the panel down to the console.
	k.slab(Vector3(0.34, 0.007, 0.174), 0.018, Vector3(0, 0.5035, -0.007), rubber, 0.001)
	k.tint = Color("827e7a")
	k.slab(Vector3(0.339, 0.003, 0.173), 0.018, Vector3(0, 0.5085, -0.007), metal, 0.0006)
	k.tint = Color.WHITE
	k.slab(Vector3(0.090, 0.005, 0.044), 0.007, Vector3(0, 0.512, -0.013), black, 0.001)
	k.box(Vector3(0.052, 0.073, 0.018), Vector3(0, 0.5465, -0.015), black, 0.002)
	k.box(Vector3(0.102, 0.062, 0.020), Vector3(0, 0.602, -0.018), black, 0.003)
	k.tube([Vector3(-0.057, 0.577, -0.016), Vector3(0.057, 0.577, -0.016)], 0.011, Kit.HERE, rubber, false, 1, 10)
	var at := k.frame
	k.frame = at * Kit.put(0, 0, 0, 180)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.742, 0.926]:
			_screw(k, Vector3(s * 0.149, y, -0.0081), metal, rubber)
		for j in 24:
			for y: float in [0.654, 0.967]:
				_mark(k, Vector3(s * (0.185 + j * 0.008), y, -0.0083), Vector2(0.003, 0.013), rubber)
	k.tint = Color("585352")
	_mark(k, Vector3(0.0325, 0.69, -0.0082), Vector2(0.413, 0.037), metal)
	k.tint = Color.WHITE
	k.frame = at
	for i in 4:
		var x := -0.19 + i * 0.105
		_plug(k, Vector3(x, 0.690, 0.008), black, metal)
		if i == 1: continue
		# Adjacent unoccupied sockets with an inset tongue.
		k.box(Vector3(0.017, 0.008, 0.001), Vector3(x + 0.035, 0.69, 0.0087), metal, 0)
		k.box(Vector3(0.015, 0.006, 0.001), Vector3(x + 0.035, 0.69, 0.009), rubber, 0)
		k.box(Vector3(0.011, 0.0015, 0.001), Vector3(x + 0.035, 0.689, 0.0094), black, 0)


static func _badge(k: LivingKit, p: Vector3, metal: Material) -> void:
	for i in range(-2, 3):
		_mark(k, p + Vector3.RIGHT * (i * 0.0035), Vector2(0.0016, 0.005 - 0.0014 * absi(i)), metal, 0.18)


# All plugs face toward the wall. The cable centre is 24 mm behind the case.
static func _plug(k: LivingKit, p: Vector3, black: Material, metal: Material) -> void:
	k.box(Vector3(0.020, 0.011, 0.003), p + Vector3.BACK * 0.001, metal, 0)
	k.extrude(Kit.round_rect(0.016, 0.009, 0.002, 2), 0.014, p + Vector3.BACK * 0.009, black, 0)
	k.lathe([[0.0042, 0.015], [0.0042, 0.018], [0.0034, 0.019], [0.0034, 0.025], [0, 0.025]],
		Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p), black, 0, 7)


static func _tv_shadow(k: LivingKit) -> void:
	k.ghost = true
	for y: float in [0.4905, 0.1845]:
		k.box(Vector3(1.70, 0.019, 0.42), Vector3(0, y, 0), &"walnut", 0)
	for x: float in [-0.8405, -0.29, 0.29, 0.8405]:
		k.box(Vector3(0.019, 0.287, 0.42), Vector3(x, 0.3375, 0), &"walnut", 0)
	for x: float in [-0.56525, 0.56525]:
		k.box(Vector3(0.5345, 0.290, 0.019), Vector3(x, 0.3375, 0.1995), &"walnut", 0)
		k.box(Vector3(0.5335, 0.019, 0.365), Vector3(x, 0.335, 0.005), &"walnut", 0)
	k.box(Vector3(0.561, 0.019, 0.38), Vector3(0, 0.335, 0.005), &"walnut", 0)
	for x: float in [-0.78, 0.0, 0.78]:
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(x + signf(x) * 0.018, 0, s * 0.178), Vector3(x, 0.175, s * 0.16)],
				[0.011, 0.016], Kit.HERE, &"walnut", false, 0, 5)
	k.box(Vector3(1.24, 0.715, 0.028), Vector3(0, 0.9225, -0.041), &"walnut", 0)
	k.box(Vector3(0.80, 0.36, 0.035), Vector3(0, 0.815, -0.0095), &"walnut", 0)
	k.box(Vector3(0.34, 0.010, 0.174), Vector3(0, 0.505, -0.007), &"walnut", 0)
	k.box(Vector3(0.052, 0.073, 0.018), Vector3(0, 0.5465, -0.015), &"walnut", 0)
	k.box(Vector3(0.27, 0.055, 0.24), Vector3(-0.065, 0.2215, -0.035), &"walnut", 0)
	k.box(Vector3(0.17, 0.027, 0.105), Vector3(-0.11, 0.358, -0.035), &"walnut", 0)
	k.box(Vector3(0.115, 0.032, 0.13), Vector3(0.105, 0.3605, -0.030), &"walnut", 0)
	k.box(Vector3(0.38, 0.045, 0.055), Vector3(0.16, 0.0225, 0.345), &"walnut", 0)
	k.ghost = false


# A flat baffle with a real central cut-out. The inner edge lies under the
# driver flange. Each side shares a continuous texture across the whole panel.
static func _baffle(k: LivingKit, low: float, high: float, y: float, radius: float, z: float, mat: Material) -> void:
	var forward := z < 0.0
	var corners := [Vector2(-0.071, low), Vector2(0.071, low), Vector2(0.071, high), Vector2(-0.071, high)]
	var centre := Vector2(0, y)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var grain := k.frame.basis.x
	var normal := Vector3.FORWARD if forward else Vector3.BACK
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		for j in 8:
			var p := a.lerp(b, j / 8.0)
			for point: Vector2 in [p, centre + (p - centre).normalized() * radius]:
				v.append(Vector3(point.x, point.y, z))
				n.append(normal)
				t.append(Vector4(grain.x, grain.y, grain.z, 1.0))
				uv.append(Vector2(point.x, point.y * normal.z))
			var index := v.size() - 2
			var next := (index + 2) % 64
			if forward:
				tri.append(Vector3(index, next, index + 1))
				tri.append(Vector3(next, next + 1, index + 1))
			else:
				tri.append(Vector3(index, index + 1, next))
				tri.append(Vector3(next, index + 1, next + 1))
	k.raw(mat, k.frame, v, n, t, uv, tri)


static func _speaker(k: LivingKit, wood: Material, black: Material, rubber: Material, metal: Material, white: Material) -> void:
	k.ghost = true
	k.box(Vector3(0.155, 0.265, 0.185), Vector3(0, 0.1405, 0), wood, 0)
	k.ghost = false
	for x: float in [-0.052, 0.052]:
		for z: float in [-0.063, 0.063]:
			k.lathe([[0.008, 0], [0.009, 0.001], [0.009, 0.008]], Vector3(x, 0, z), rubber, 0, 9)
	var outer := [Vector3(-0.0775, 0.273, 0), Vector3(0.0775, 0.273, 0),
		Vector3(0.0775, 0.008, 0), Vector3(-0.0775, 0.008, 0)]
	k.trim([[-0.008, -0.0905], [-0.007, -0.0925], [-0.002, -0.0925], [0, -0.0905],
		[0, 0.0905], [-0.002, 0.0925], [-0.008, 0.0925], [-0.008, -0.0905]],
		outer, Vector3.FORWARD, wood, true, 0)
	k.trim([[-0.0055, 0.092], [-0.0055, 0.095], [-0.0065, 0.0965], [-0.008, 0.0965]],
		outer, Vector3.FORWARD, black, true, 0)
	_baffle(k, 0.015, 0.174, 0.102, 0.052, -0.09645, black)
	_baffle(k, 0.174, 0.266, 0.213, 0.019, -0.09645, black)
	_baffle(k, 0.015, 0.266, 0.195, 0.016, 0.091, wood)
	_badge(k, Vector3(0, 0.026, -0.0967), metal)
	var front := Kit.put(0, 0.102, -0.098, 0, -90)
	k.tint = Color("797570")
	k.lathe([[0.063, -0.0016], [0.063, 0.001], [0.062, 0.002], [0.054, 0.002]], front, metal, 0, 40)
	k.tint = Color.WHITE
	k.lathe([[0.055, 0.001], [0.054, 0.005], [0.052, 0.007], [0.049, 0.007],
		[0.047, 0.005], [0.046, 0.003]], front, rubber, 0.0, 40)
	# Corrugated cone, rolled dust cap and recessed tweeter.
	k.tint = Color("5b5650")
	k.lathe([[0.0465, 0.0037], [0.043, 0.002], [0.042, 0.0022], [0.040, 0.0002],
		[0.039, 0.0004], [0.037, -0.0016], [0.017, -0.016]], front, white, 0, 40)
	k.tint = Color.WHITE
	k.lathe([[0.0185, -0.015], [0.017, -0.012], [0.014, -0.0085], [0.009, -0.0055],
		[0.003, -0.004], [0, -0.004]], front, black, 0, 24)
	for i in 6:
		var a := i * TAU / 6.0
		_screw(k, Vector3(0.0584 * cos(a), 0.102 + 0.0584 * sin(a), -0.100), metal, rubber)
	var tweeter := Kit.put(0, 0.213, -0.098, 0, -90)
	k.tint = Color("b6a792")
	k.lathe([[0.026, -0.0016], [0.026, 0.001], [0.024, 0.002], [0.019, 0.002],
		[0.017, 0], [0.012, -0.005]], tweeter, metal, 0, 28)
	k.tint = Color.WHITE
	k.lathe([[0.013, -0.0045], [0.0115, 0.001], [0.008, 0.005], [0.003, 0.008], [0, 0.008]], tweeter, black, 0, 24)
	for i in 3:
		var a := PI * 0.5 + i * TAU / 3.0
		_screw(k, Vector3(0.0215 * cos(a), 0.213 + 0.0215 * sin(a), -0.100), metal, rubber)
	k.lathe([[0.020, -0.0022], [0.020, 0.002], [0.018, 0.003], [0.015, 0.003],
		[0.012, 0], [0.012, -0.052], [0, -0.052]], Kit.put(0, 0.195, 0.093, 0, 90), rubber, 0, 24)
	k.box(Vector3(0.093, 0.042, 0.004), Vector3(0, 0.060, 0.0929), black, 0.001)
	var at := k.frame
	k.frame = at * Kit.put(0, 0, 0, 180)
	for s: float in [-1.0, 1.0]:
		_mark(k, Vector3(s * 0.037, 0.060, -0.0952), Vector2(0.005, 0.001), white)
		_screw(k, Vector3(s * 0.039, 0.073, -0.095), metal, rubber)
	_mark(k, Vector3(-0.037, 0.060, -0.0952), Vector2(0.001, 0.005), white)
	k.frame = at
	# Both posts take a real conductor. They merge at the strain relief.
	for s: float in [-1.0, 1.0]:
		var x := 0.023 * s
		var post := Kit.put(x, 0.060, 0.0945, 0, 90)
		k.lathe([[0.0085, 0], [0.0085, 0.002], [0.006, 0.003], [0.006, 0.005]], post, metal, 0, 14)
		k.tint = Color("c63728") if s > 0 else Color("434446")
		k.lathe([[0.006, 0.004], [0.007, 0.005], [0.007, 0.012], [0.006, 0.013], [0.003, 0.013]],
			post, white, 0, 12)
		k.tint = Color.WHITE
		k.lathe([[0.0035, 0.012], [0.0035, 0.016], [0.001, 0.016]], post, metal, 0, 10)
		k.tube([Vector3(x, 0.060, 0.109), Vector3(x, 0.060, 0.119),
			Vector3(x * 0.75, 0.057, 0.131), Vector3(s * 0.002, 0.049, 0.150)], 0.0016, Kit.HERE, rubber, false, 0, 6)
	k.tube([Vector3(0, 0.050, 0.147), Vector3(0, 0.047, 0.158)], [0.005, 0.0037], Kit.HERE, black, false, 1, 8)


# Ease each bend on the inside of the route. Unlike a long free spline this
# keeps the floor runs level, and the leads clear of the rear shelf edges.
static func _lead(k: LivingKit, through: Array, radius: float, mat: Material) -> void:
	var points: Array[Vector3] = [through[0]]
	for i in range(1, through.size() - 1):
		var p: Vector3 = through[i]
		var a: Vector3 = through[i - 1] - p
		var b: Vector3 = through[i + 1] - p
		var cut := minf(0.062, minf(a.length(), b.length()) * 0.455)
		var u := a.normalized() * cut
		var v := b.normalized() * cut
		var steps := clampi(ceili((-a).angle_to(b) * 3.8), 2, 7)
		for j in steps + 1:
			var f := float(j) / steps
			points.append(p + u * ((1.0 - f) * (1.0 - f)) + v * (f * f))
	points.append(through[-1])
	k.tube(points, radius, Kit.HERE, mat, false, 0, 6)


static func _tv_wires(k: LivingKit, black: Material, white: Material, rubber: Material, metal: Material) -> void:
	_strip(k, black, white, rubber, metal)
	# Terminate at the devices instead of leaving cables loose on the floor.
	# In each pair the first socket supplies power, the second carries signal.
	for p: Vector3 in [Vector3(-0.12, 0.218, 0.085), Vector3(-0.05, 0.218, 0.085),
			Vector3(-0.14, 0.358, 0.0175), Vector3(-0.08, 0.358, 0.0175),
			Vector3(0.130, 0.360, 0.035), Vector3(0.080, 0.360, 0.035)]:
		_plug(k, p, black, metal)
	for s: float in [-1.0, 1.0]:
		var speaker := Kit.put(s * 0.755, 0.500, -0.02, s * 8.0)
		_plug(k, Vector3(s * 0.265, 0.690, 0.008), black, metal)
		_lead(k, [speaker * Vector3(0, 0.047, 0.157), speaker * Vector3(0, 0.042, 0.170),
			Vector3(s * 0.705, 0.512, 0.176), Vector3(s * 0.615, 0.503, 0.175),
			Vector3(s * 0.489, 0.503, 0.157), Vector3(s * 0.375, 0.565, 0.134),
			Vector3(s * 0.265, 0.690, 0.078), Vector3(s * 0.265, 0.690, 0.032)], 0.003, rubber)
	# Three signal leads wrap the back of the cabinet above their own shelf.
	k.tint = Color("42658a")
	_lead(k, [Vector3(-0.085, 0.69, 0.032), Vector3(-0.085, 0.69, 0.089),
		Vector3(-0.087, 0.613, 0.216), Vector3(-0.08, 0.525, 0.243), Vector3(-0.069, 0.398, 0.24),
		Vector3(-0.078, 0.359, 0.18), Vector3(-0.08, 0.358, 0.0415)], 0.0026, white)
	k.tint = Color.WHITE
	_lead(k, [Vector3(0.020, 0.69, 0.032), Vector3(0.020, 0.69, 0.095), Vector3(0.011, 0.627, 0.198),
		Vector3(-0.012, 0.529, 0.255), Vector3(-0.038, 0.275, 0.264), Vector3(-0.050, 0.218, 0.20),
		Vector3(-0.050, 0.218, 0.109)], 0.003, black)
	_lead(k, [Vector3(0.125, 0.69, 0.032), Vector3(0.125, 0.69, 0.10), Vector3(0.119, 0.63, 0.195),
		Vector3(0.102, 0.531, 0.233), Vector3(0.095, 0.383, 0.227), Vector3(0.082, 0.360, 0.137),
		Vector3(0.080, 0.360, 0.059)], 0.0028, black)
	# Power strip, left to right: television, console adapter, router, receiver adapter.
	_lead(k, [Vector3(-0.190, 0.69, 0.032), Vector3(-0.190, 0.69, 0.106), Vector3(-0.201, 0.618, 0.205),
		Vector3(-0.213, 0.507, 0.244), Vector3(-0.198, 0.228, 0.290), Vector3(-0.132, 0.113, 0.312),
		Vector3(-0.003, 0.10, 0.345), Vector3(-0.003, 0.083, 0.345)], 0.003, rubber)
	k.tint = Color("9e9c96")
	_lead(k, [Vector3(-0.14, 0.358, 0.0415), Vector3(-0.14, 0.358, 0.178),
		Vector3(-0.132, 0.350, 0.242), Vector3(-0.07, 0.238, 0.274), Vector3(0.024, 0.130, 0.307),
		Vector3(0.133, 0.115, 0.345), Vector3(0.133, 0.083, 0.345)], 0.0023, white)
	k.tint = Color.WHITE
	var left := Kit.put(-0.62, 0.017, 0.311, -22.32)
	var right := Kit.put(0.60, 0.017, 0.311, 21.6)
	for adapter: Transform3D in [left, right]:
		k.box(Vector3(0.095, 0.034, 0.056), adapter, black, 0.004)
		k.box(Vector3(0.0953, 0.0014, 0.0563), adapter * Kit.put(0, 0.002, 0), rubber, 0)
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(0.046 * s, 0, 0), Vector3(0.057 * s, 0, 0)], [0.006, 0.0038], adapter, black, false, 1, 8)
		for i in 9:
			k.box(Vector3(0.002, 0.0005, 0.029), adapter * Kit.put(-0.024 + i * 0.006, 0.017, 0), rubber, 0)
	_lead(k, [Vector3(-0.12, 0.218, 0.109), Vector3(-0.12, 0.218, 0.192), Vector3(-0.133, 0.211, 0.236),
		Vector3(-0.169, 0.081, 0.241), Vector3(-0.232, 0.009, 0.241), Vector3(-0.325, 0.003, 0.235),
		Vector3(-0.659, 0.003, 0.219), Vector3(-0.729, 0.005, 0.236),
		left * Vector3(-0.081, 0, 0), left * Vector3(-0.056, 0, 0)], 0.0028, rubber)
	_lead(k, [Vector3(0.130, 0.36, 0.059), Vector3(0.13, 0.36, 0.165), Vector3(0.152, 0.350, 0.253),
		Vector3(0.175, 0.121, 0.264), Vector3(0.203, 0.014, 0.256), Vector3(0.254, 0.003, 0.233),
		Vector3(0.626, 0.003, 0.222), Vector3(0.712, 0.005, 0.244),
		right * Vector3(0.081, 0, 0), right * Vector3(0.056, 0, 0)], 0.0028, rubber)
	_lead(k, [right * Vector3(-0.056, 0, 0), right * Vector3(-0.080, 0, 0), Vector3(0.465, 0.004, 0.335),
		Vector3(0.415, 0.003, 0.373), Vector3(0.322, 0.004, 0.381), Vector3(0.290, 0.039, 0.382),
		Vector3(0.25, 0.10, 0.37), Vector3(0.222, 0.111, 0.357), Vector3(0.201, 0.108, 0.345),
		Vector3(0.201, 0.083, 0.345)], 0.003, black)
	# One continuous lead, bundled into three turns before the second plug.
	var coil: Array[Vector3] = [left * Vector3(0.056, 0, 0), left * Vector3(0.071, 0, 0), Vector3(-0.519, 0.005, 0.357)]
	for j in 61:
		var a := TAU * j / 20.0
		coil.append(Vector3(-0.47 + 0.061 * sin(a), 0.003 + 0.006 * j / 20.0, 0.302 + 0.045 * cos(a)))
	coil.append(Vector3(-0.424, 0.019, 0.346))
	coil.append(Vector3(-0.382, 0.009, 0.335))
	coil.append(Vector3(-0.329, 0.003, 0.315))
	k.tube(coil, 0.0028, Kit.HERE, black, false, 0, 6)
	_lead(k, [coil[-1], Vector3(-0.252, 0.003, 0.28), Vector3(-0.033, 0.003, 0.276),
		Vector3(0.047, 0.016, 0.279), Vector3(0.065, 0.072, 0.288), Vector3(0.065, 0.106, 0.313),
		Vector3(0.065, 0.10, 0.345), Vector3(0.065, 0.083, 0.345)], 0.0028, black)
	k.tint = Color("aa957c")
	k.box(Vector3(0.007, 0.020, 0.012), Vector3(-0.531, 0.010, 0.302), white, 0.001)
	k.tint = Color.WHITE


static func _strip(k: LivingKit, black: Material, white: Material, rubber: Material, metal: Material) -> void:
	k.slab(Vector3(0.38, 0.045, 0.055), 0.010, Vector3(0.16, 0.0225, 0.345), white, 0.002)
	k.tint = Color("aa9f97")
	k.slab(Vector3(0.3806, 0.0016, 0.0556), 0.010, Vector3(0.16, 0.014, 0.345), white, 0)
	k.tint = Color.WHITE
	for i in 5:
		var x := -0.003 + i * 0.068
		var outlet := Kit.put(x, 0.045, 0.345)
		k.tint = Color("877f78")
		k.lathe([[0.021, -0.0003], [0.021, 0.0008], [0.0195, 0.0013], [0, 0.0013]], outlet, white, 0, 20)
		k.tint = Color.WHITE
		k.lathe([[0.018, 0.001], [0.0175, 0.0022], [0, 0.0022]], outlet, white, 0, 20)
		if i == 4:
			_socket(k, outlet * Kit.put(0, 0.0022, 0), black)
			continue
		k.slab(Vector3(0.030, 0.026, 0.031), 0.005, Vector3(x, 0.060, 0.345), black, 0.001)
		for j in 3:
			k.box(Vector3(0.018, 0.001, 0.0016), Vector3(x, 0.056 + j * 0.004, 0.3295), rubber, 0)
		k.lathe([[0.0065, 0.027], [0.0065, 0.030], [0.004, 0.033], [0.004, 0.039], [0, 0.039]],
			outlet, black, 0, 9)
	k.slab(Vector3(0.026, 0.003, 0.035), 0.004, Vector3(0.319, 0.0455, 0.345), rubber, 0.0004)
	var rocker := Kit.put(0.319, 0.048, 0.345, 0, 7)
	k.tint = Color("c33820")
	k.box(Vector3(0.021, 0.006, 0.030), rocker, white, 0.001)
	k.tint = Color.WHITE
	k.box(Vector3(0.0015, 0.0005, 0.006), rocker * Kit.put(0, 0.003, -0.007), white, 0)
	k.lathe([[0.003, 0.00325], [0.002, 0.00325]], rocker * Kit.put(0, 0, 0.007), white, 0, 10)
	# Seat the outlet cover against the plaster. The upper receptacle is free.
	k.box(Vector3(0.075, 0.116, 0.013), Vector3(0.35, 0.308, 0.4035), white, 0.003)
	for y: float in [0.290, 0.326]:
		var face := Kit.put(0.35, y, 0.397, 0, -90)
		k.lathe([[0.018, -0.0002], [0.018, 0.0014], [0.016, 0.0022], [0, 0.0022]], face, white, 0, 18)
		if y > 0.30: _socket(k, face * Kit.put(0, 0.0022, 0), rubber)
	_screw(k, Vector3(0.35, 0.358, 0.397), metal, rubber)
	k.box(Vector3(0.027, 0.033, 0.026), Vector3(0.35, 0.29, 0.385), white, 0.003)
	k.tube([Vector3(0.35, 0.276, 0.379), Vector3(0.35, 0.258, 0.379)],
		[0.007, 0.0045], Kit.HERE, white, false, 1, 8)
	k.tube([Vector3(0.347, 0.023, 0.345), Vector3(0.366, 0.023, 0.345)],
		[0.007, 0.0046], Kit.HERE, white, false, 1, 8)
	_lead(k, [Vector3(0.35, 0.260, 0.379), Vector3(0.353, 0.20, 0.379), Vector3(0.378, 0.08, 0.370),
		Vector3(0.414, 0.016, 0.337), Vector3(0.455, 0.004, 0.302), Vector3(0.444, 0.004, 0.272),
		Vector3(0.397, 0.005, 0.259), Vector3(0.373, 0.009, 0.282), Vector3(0.394, 0.018, 0.325),
		Vector3(0.387, 0.023, 0.345), Vector3(0.364, 0.023, 0.345)], 0.0036, white)


static func _socket(k: LivingKit, at: Transform3D, black: Material) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.002, 0.0006, 0.008), at * Kit.put(s * 0.006, 0, 0.004), black, 0)
	k.lathe([[0.0026, 0.0004], [0, 0.0004]], at * Kit.put(0, 0, -0.007), black, 0, 10)


static func records(root: Node3D, at: Transform3D) -> Dictionary:
	var k := LivingKit.start("RecordCabinet")
	k.frame = at
	var wood := Mats.of("oak", Color(0.93, 0.86, 0.78))
	var walnut := Mats.of("walnut")
	var black := Mats.of("plastic", Color(0.025, 0.026, 0.030))
	var rubber := Mats.of("rubber", Color(0.022, 0.022, 0.024))
	var metal := Mats.of("brushed_metal")
	var brass := Mats.of("brass")
	var paper := Mats.of("paper")
	var gi := Mats.color("oak", Color(0.93, 0.86, 0.78))
	_board(k, root, Vector3(1.05, 0.018, 0.40), Kit.put(0, 0.691, 0), wood, gi, 0.006)
	_board(k, root, Vector3(1.014, 0.018, 0.40), Kit.put(0, 0.184, 0), wood, gi)
	_board(k, root, Vector3(1.014, 0.018, 0.375), Kit.put(0, 0.536, -0.0035), wood, gi)
	for x: float in [-0.516, 0.516]:
		_board(k, root, Vector3(0.018, 0.489, 0.40), Kit.put(x, 0.4375, 0), wood, gi)
	k.box(Vector3(1.014, 0.489, 0.018), Vector3(0, 0.4375, 0.191), wood)
	_board(k, root, Vector3(0.018, 0.334, 0.375), Kit.put(0, 0.36, -0.0035), wood, gi)
	_board(k, root, Vector3(0.018, 0.137, 0.375), Kit.put(0.03, 0.6135, -0.0035), wood, gi)
	_legs(k, [-0.455, 0.455], 0.15, wood, metal)
	_edging(k, 0.525, 0.20, 0.691, 0.536, 0.018, wood)
	_nosing(k, 0.506, 0.191, 0.536, wood)
	_sleeves(k, paper)
	Kit.solid(root, Vector3(0.336, 0.315, 0.315), at * Kit.put(-0.330, 0.3505, -0.020), &"paper", Color(0.25, 0.23, 0.21))
	Kit.solid(root, Vector3(0.2016, 0.315, 0.315), at * Kit.put(0.1158, 0.3505, -0.020), &"paper", Color(0.30, 0.27, 0.23))
	for i in 7:
		var lean := 2.0 + i * 10.0 / 6.0
		var xf := Kit.put(0.222 + i * 0.014 + sin(deg_to_rad(lean)) * 0.1575,
			0.193 + cos(deg_to_rad(lean)) * 0.1575, -0.02, 0, 0, -lean)
		Kit.solid(root, Vector3(0.0032, 0.315, 0.315), at * xf, &"paper", Color(0.30, 0.27, 0.23))
	_amplifier(k, root, at, black, rubber, metal, paper)
	_record_drawer(root, at, wood, brass, paper, gi)
	var player := at * Kit.put(-0.23, 0.70, 0)
	k.frame = player
	k.only(walnut)
	if not k.known: _plinth(k, walnut, black, rubber, metal, paper)
	Kit.solid(root, Vector3(0.445, 0.058, 0.355), player * Kit.put(0, 0.041, 0), &"wood", Mats.color("walnut"))
	var platter := _platter(root, player, metal, rubber, paper)
	var arm := _tonearm(k, root, player, black, metal)
	var lid := _lid(k, root, player, black, metal)
	k.frame = at
	# Short leads fold into the underside terminal block above the skirting.
	for i in 2:
		var x := -0.10 + i * 0.045
		var start := Vector3(x, 0.742, 0.178)
		k.box(Vector3(0.010, 0.009, 0.008), start, black, 0.001)
		k.box(Vector3(0.016, 0.015, 0.026), Vector3(x + 0.012, 0.1675, 0.126), black, 0.001)
		if not k.known:
			_lead(k, [start, Vector3(x, 0.742, 0.195), Vector3(x, 0.724, 0.205),
				Vector3(x + 0.012, 0.445, 0.205), Vector3(x - 0.009, 0.179, 0.205),
				Vector3(x - 0.009, 0.149 + i * 0.004, 0.205), Vector3(x + 0.012, 0.136 + i * 0.004, 0.163),
				Vector3(x + 0.012, 0.139, 0.126), Vector3(x + 0.012, 0.162, 0.126)], 0.0022, rubber)
	k.place(root)
	return {"platter": platter, "arm": arm, "lid": lid}


## The same stroke alphabet used on the kitchen labels, drawn in the existing
## surface. At the cabinet front the reader's right is local -x.
static func _legend(k: LivingKit, centre: Vector3, text: String, height: float, ink: Material, upright := false) -> void:
	if k.known: return k.only(ink)
	var up := Vector3.UP if upright else Vector3.BACK
	var normal := Vector3.LEFT.cross(up)
	for i in text.length():
		var ch := text[i]
		if ch == " ": continue
		for path: String in KitchenPrints.GLYPHS[ch].split("|"):
			var previous := Vector3.ZERO
			var first := true
			for pair: String in path.split(" "):
				var point := pair.split_floats(",")
				var x := (i - (text.length() - 1) * 0.5) * 1.02 + point[0] - 0.35
				var p := centre + (Vector3.LEFT * x * 0.84 + up * (0.5 - point[1])) * height
				if not first:
					var d := (p - previous).normalized() * (height * 0.062)
					var across := normal.cross(d)
					var a := previous - d * 0.5
					var b := p + d * 0.5
					k.quad(a + across, b + across, b - across, a - across, ink)
				previous = p
				first = false


## The sprung feet meet the oak at zero and the walnut at 12 mm. The inset
## aluminium face, edge inlay and front badge stay with the stationary deck.
static func _plinth(k: LivingKit, wood: Material, black: Material, rubber: Material, metal: Material, paper: Material) -> void:
	for x: float in [-0.177, 0.177]:
		for z: float in [-0.131, 0.131]:
			var foot := Vector3(x, 0, z)
			k.lathe([[0.014, 0], [0.016, 0.001], [0.016, 0.005], [0.014, 0.006],
				[0.014, 0.010], [0.018, 0.012]], foot, rubber, 0, 14)
			k.quiet = true
			k.lathe([[0.013, 0.006], [0.017, 0.0065], [0.017, 0.0095], [0.014, 0.010]], foot, metal, 0, 14)
			k.quiet = false
	k.slab(Vector3(0.445, 0.058, 0.355), 0.006, Vector3(0, 0.041, 0), wood, 0.002)
	k.box(Vector3(0.429, 0.003, 0.339), Vector3(0, 0.0715, 0), black, 0.0008)
	k.quiet = true
	var path := []
	for p: Vector2 in Kit.round_rect(0.445, 0.355, 0.006, 4):
		path.append(Vector3(p.x, 0, p.y))
	path.reverse()
	k.trim([[-0.0004, 0.017], [0.0002, 0.0173], [0.0002, 0.019], [-0.0004, 0.0193]], path, Vector3.UP, rubber, true, 0)
	k.tint = Color("d9bc92")
	k.trim([[-0.0004, 0.063], [0.0002, 0.0633], [0.0002, 0.064], [-0.0004, 0.0643]], path, Vector3.UP, metal, true, 0)
	k.box(Vector3(0.062, 0.016, 0.0016), Vector3(-0.148, 0.041, -0.178), metal, 0.00055)
	k.tint = Color.WHITE
	_mark(k, Vector3(-0.148, 0.041, -0.179), Vector2(0.059, 0.013), black)
	_legend(k, Vector3(-0.145, 0.041, -0.1792), "ORBIT", 0.006, metal, true)
	_badge(k, Vector3(-0.166, 0.041, -0.1793), metal)
	# The start switch and speed selector fit in the triangular space outside the record.
	var button := Vector3(-0.183, 0.073, -0.139)
	k.lathe([[0.011, 0], [0.011, 0.001], [0.010, 0.002], [0.008, 0.002]], button, metal, 0, 24)
	k.lathe([[0.0081, 0.0017], [0.0081, 0.0023], [0, 0.0023]], button, rubber, 0, 24)
	k.lathe([[0.007, 0.002], [0.007, 0.0045], [0.0063, 0.0051], [0, 0.0051]], button, metal, 0, 24)
	k.box(Vector3(0.026, 0.001, 0.010), Vector3(-0.142, 0.0735, -0.142), metal, 0.0004)
	k.box(Vector3(0.022, 0.001, 0.007), Vector3(-0.142, 0.074, -0.142), rubber, 0)
	k.box(Vector3(0.006, 0.004, 0.008), Vector3(-0.148, 0.076, -0.142), metal, 0.0005)
	for j in 3:
		k.box(Vector3(0.0006, 0.0004, 0.006), Vector3(-0.1494 + 0.0014 * j, 0.078, -0.142), rubber, 0)
	k.tint = Color("e1d9be")
	_legend(k, Vector3(-0.183, 0.0732, -0.155), "START", 0.0038, paper)
	_legend(k, Vector3(-0.148, 0.0732, -0.128), "33", 0.0037, paper)
	_legend(k, Vector3(-0.136, 0.0732, -0.128), "45", 0.0037, paper)
	k.tint = Color.WHITE
	for x: float in [-0.202, 0.202]:
		for z: float in [-0.157, 0.157]:
			k.lathe([[0.003, 0.073], [0.0025, 0.0736], [0, 0.0736]], Vector3(x, 0, z), metal, 0, 10)
			k.box(Vector3(0.0037, 0.0002, 0.00065), Kit.put(x, 0.07365, z, x * 350 + z * 66), rubber, 0)
	k.quiet = false


static func _sleeves(k: LivingKit, paper: Material) -> void:
	k.only(paper)
	if k.known: return
	# The two banks cast solid shadows. Keep the seven tilted jackets at the
	# end independent so that the slivers of light between them survive.
	k.ghost = true
	k.box(Vector3(0.336, 0.315, 0.315), Vector3(-0.330, 0.3505, -0.020), paper, 0)
	k.box(Vector3(0.2016, 0.315, 0.315), Vector3(0.1158, 0.3505, -0.020), paper, 0)
	k.ghost = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 180054
	var print_rng := RandomNumberGenerator.new()
	print_rng.seed = 68317
	var palette: Array[Color] = [Color("29282c"), Color("444346"), Color("d4c7ab"), Color("67645b"),
		Color("343c40"), Color("8a3530"), Color("b79a49"), Color("356461"), Color("25272c"), Color("bdb39a")]
	for bay in 2:
		var count := 105 if bay == 0 else 70
		var colour := palette[0]
		for i in count:
			if i % 5 == 0: colour = palette[rng.randi_range(0, palette.size() - 1)]
			k.tint = colour * rng.randf_range(0.90, 1.04)
			var x := -0.4964 + i * 0.0032 if bay == 0 else 0.0166 + i * 0.0032
			var lean := 0.0
			if bay == 1 and i >= 63:
				lean = 2.0 + (i - 63) * 10.0 / 6.0
				x = 0.222 + (i - 63) * 0.014 + sin(deg_to_rad(lean)) * 0.1575
			var out := rng.randf_range(0.005, 0.015) if rng.randf() < 0.12 else 0.0
			out += print_rng.randf_range(-0.0025, 0.0045)
			var y := 0.193 + 0.1575 * cos(deg_to_rad(lean)) + absf(sin(deg_to_rad(lean))) * 0.0016
			var pose := Kit.put(x, y, -0.020 - out, 0, 0, -lean)
			k.quiet = lean == 0.0
			k.box(Vector3(0.0032, 0.315, 0.315), pose, paper, 0.0)
			var titled := i in [9, 22, 31, 48, 58, 66, 78, 86, 94, 102]
			# Short groups of type break up the spines. Some jackets carry a
			# publisher's band at one end, even when the lettering has worn off.
			k.quiet = true
			if bay == 0 and i == count - 1: _jacket(k, pose, paper)
			var angle := deg_to_rad(lean)
			k.tint = Color(0.81, 0.71, 0.56) if colour.g < 0.56 else Color(0.22, 0.19, 0.17)
			if print_rng.randf() < 0.36:
				var cursor := print_rng.randf_range(-0.035, 0.114)
				var width := print_rng.randf_range(0.00075, 0.00145)
				for j in print_rng.randi_range(3, 6):
					var height := print_rng.randf_range(0.002, 0.009)
					var centre := pose * Vector3(0, cursor - height * 0.5, -0.1578)
					if not titled: _mark(k, centre, Vector2(width, height), paper, angle)
					cursor -= height + print_rng.randf_range(0.0013, 0.0045)
			if print_rng.randf() < 0.16:
				var end := -1.0 if print_rng.randf() < 0.64 else 1.0
				var band := end * print_rng.randf_range(0.128, 0.147)
				if print_rng.randf() < 0.48: k.tint = Color(0.76, 0.36, 0.21)
				var size := print_rng.randf_range(0.004, 0.014)
				_mark(k, pose * Vector3(0, band, -0.1578), Vector2(0.003, size), paper, angle)
				if print_rng.randf() < 0.4:
					_mark(k, pose * Vector3(0, band - end * (size * 0.5 + 0.002), -0.1578), Vector2(0.003, 0.001), paper, angle)
			# Printed cloth tape, scuffed edges and a few readable catalogue titles.
			if (i + bay) % 4 == 1:
				k.tint = k.tint.lerp(colour, 0.60)
				_mark(k, pose * Vector3(0.0011, 0.006, -0.15767), Vector2(0.00045, 0.298), paper, angle)
			if titled:
				var frame := k.frame
				k.frame = frame * pose * Kit.put(0, 0.069 - 0.008 * (i % 4), -0.158, 0, 0, 90)
				var title: String = ["FROST", "ALPINE", "DRIFT", "DUSK", "MESA"][(i + 2 * bay) % 5]
				k.tint = Color("e2cfac") if colour.g < 0.56 else Color("42392e")
				_legend(k, Vector3.ZERO, title, 0.00205, paper, true)
				_legend(k, Vector3(-0.123, 0, 0), "LP " + str(i), 0.00165, paper, true)
				k.frame = frame
			k.quiet = false
	k.tint = Color.WHITE


## Only the end jacket faces the empty space. Print a mountain sunset on
## that sheet using the same paper surface as the spines.
static func _jacket(k: LivingKit, pose: Transform3D, paper: Material) -> void:
	var cabinet := k.frame
	k.frame = cabinet * pose * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.RIGHT * 0.0016)
	k.tint = Color("f1bb62")
	k.lathe([[0.081, 0], [0, 0]], Kit.put(0.028, 0.040, -0.0002, 0, -90), paper, 0, 40)
	k.tint = Color("ad4838")
	for i in 4:
		_mark(k, Vector3(0.028, 0.046 - i * 0.016, -0.00035), Vector2(0.162, 0.002 + i * 0.002), paper)
	var ridges := [
		[0.029, 0.013, 0.036, 0.003, -0.005, -0.028, 0.004, 0.024, 0.008],
		[0.011, -0.010, -0.032, -0.044, -0.025, -0.038, -0.020, 0.003, -0.011],
		[-0.018, -0.039, -0.048, -0.066, -0.078, -0.062, -0.044, -0.032, -0.029],
	]
	for row in ridges.size():
		k.tint = [Color("c8734e"), Color("645466"), Color("253d43")][row]
		var z := -0.0005 - row * 0.00015
		for j in 8:
			var a := (j - 4) * 0.033
			var b := a + 0.033
			k.quad(Vector3(a, -0.12, z), Vector3(b, -0.12, z),
				Vector3(b, ridges[row][j + 1], z), Vector3(a, ridges[row][j], z), paper)
	k.tint = Color("f2d9a5")
	_mark(k, Vector3(0, -0.130, -0.0002), Vector2(0.264, 0.002), paper)
	_legend(k, Vector3(-0.077, 0.131, -0.0005), "ALPINE", 0.012, paper, true)
	for i in 4:
		_mark(k, Vector3(-0.127 + i * 0.015, 0.095 + i * 0.005, -0.0002), Vector2(0.008, 0.015 + 0.010 * i), paper)
	k.frame = cabinet


static func _amplifier(k: LivingKit, root: Node3D, at: Transform3D, black: Material, rubber: Material, metal: Material, paper: Material) -> void:
	k.box(Vector3(0.42, 0.115, 0.30), Vector3(-0.238, 0.6025, -0.020), black, 0.002)
	k.box(Vector3(0.420, 0.109, 0.004), Vector3(-0.238, 0.6025, -0.172), metal, 0.001)
	k.quiet = true
	for i in 23:
		k.box(Vector3(0.004, 0.001, 0.070), Vector3(-0.41 + i * 0.015, 0.6608, 0.035), rubber, 0.0)
		k.box(Vector3(0.006, 0.034, 0.001), Vector3(-0.41 + i * 0.015, 0.625, 0.1308), rubber, 0.0)
	# Turned volume control, seated against the faceplate on a black collar.
	var knob := Kit.put(-0.085, 0.607, -0.174, 0, -90)
	k.lathe([[0.025, -0.0005], [0.025, 0.002], [0.021, 0.0025], [0.021, 0.010]], knob, rubber, 0, 28)
	k.lathe([[0.020, 0.006], [0.024, 0.007], [0.024, 0.026], [0.022, 0.0285],
		[0.019, 0.0285], [0.018, 0.0275], [0, 0.0275]], knob, metal, 0, 32)
	_mark(k, Vector3(-0.085, 0.621, -0.202), Vector2(0.0015, 0.007), rubber)
	for i in 21:
		var a := deg_to_rad(-135.0 + 13.5 * i)
		var centre := Vector3(-0.085, 0.607, -0.17435) + Vector3(sin(a), cos(a), 0) * 0.031
		_mark(k, centre, Vector2(0.001, 0.005 if i % 5 == 0 else 0.0025), black, a)
	for x: float in [-0.439, -0.037]:
		for y: float in [0.557, 0.648]:
			_screw(k, Vector3(x, y, -0.174), metal, black)
	for i in 3:
		var x := -0.41 + i * 0.037
		var a := (i - 1) * 0.66
		var dial := Kit.put(x, 0.580, -0.174, 0, -90)
		k.lathe([[0.009, 0], [0.009, 0.006], [0.007, 0.0065]], dial, rubber, 0, 18)
		k.lathe([[0.008, 0.006], [0.008, 0.017], [0.0072, 0.018], [0, 0.018]], dial, metal, 0, 20)
		_mark(k, Vector3(x + sin(a) * 0.004, 0.580 + cos(a) * 0.004, -0.1923), Vector2(0.001, 0.005), black, a)
		_mark(k, Vector3(x, 0.593, -0.1743), Vector2(0.001, 0.003), black)
	for i in 4:
		k.cylinder(0.004, 0.003, Kit.put(-0.272 + i * 0.026, 0.577, -0.174, 0, -90), rubber, 0.0005)
		k.rod(Vector3(-0.272 + i * 0.026, 0.577, -0.177), Vector3(-0.272 + i * 0.026, 0.580, -0.187), 0.0017, metal)
	# The original switchable dial sits beside two ivory moving-coil meters.
	k.box(Vector3(0.137, 0.039, 0.002), Vector3(-0.333, 0.623, -0.175), rubber, 0.001)
	_glow(root, at * Kit.put(-0.333, 0.623, -0.1765), Vector3(0.126, 0.029, 0.001),
		Color(1.0, 0.72, 0.38), 0.0, "AmplifierDial")      # dark until somebody plays a record (instance value `on`)
	k.tint = Color(0.18, 0.14, 0.11)
	_mark(k, Vector3(-0.333, 0.622, -0.1774), Vector2(0.118, 0.0008), paper)
	# One division per MHz, with a number under each fourth division.
	for i in 21:
		_mark(k, Vector3(-0.283 - i * 0.005, 0.627, -0.1774), Vector2(0.0008, 0.009 if i % 4 == 0 else 0.004), paper)
	k.tint = Color(0.95, 0.26, 0.09)
	_mark(k, Vector3(-0.353, 0.623, -0.178), Vector2(0.0016, 0.022), paper)
	k.tint = Color.WHITE
	for x: float in [-0.219, -0.156]:
		k.box(Vector3(0.058, 0.038, 0.003), Vector3(x, 0.623, -0.1755), black, 0.001)
		k.tint = Color(0.97, 0.84, 0.62)
		_mark(k, Vector3(x, 0.623, -0.1773), Vector2(0.051, 0.031), paper)
		for i in 15:
			var a := deg_to_rad(-49.0 + i * 7.0)
			var centre := Vector3(x, 0.607, -0.1777) + Vector3(sin(a), cos(a), 0) * 0.026
			k.tint = Color(0.74, 0.16, 0.12) if i < 3 else Color(0.15, 0.12, 0.10)
			_mark(k, centre, Vector2(0.0008, 0.004 if i % 2 == 0 else 0.002), paper, a)
		k.tint = Color.WHITE
		_mark(k, Vector3(x + 0.0095, 0.616, -0.1781), Vector2(0.0008, 0.026), black, 0.83)
		_mark(k, Vector3(x, 0.610, -0.1783), Vector2(0.011, 0.005), black)
	# Screen print and switch positions on the brushed faceplate.
	for i in 3:
		var x := -0.410 + i * 0.037
		_legend(k, Vector3(x, 0.562, -0.1743), ["BAL", "TREBLE", "BASS"][i], 0.0034, black, true)
		for direction: float in [-1.0, 1.0]:
			_mark(k, Vector3(x + direction * 0.009, 0.589, -0.1743), Vector2(0.0007, 0.0023), black, 0.785 * direction)
	for i in 4:
		_legend(k, Vector3(-0.272 + i * 0.026, 0.562, -0.1743), ["FM", "AUX", "PHONO", "ON"][i], 0.0034, black, true)
	_legend(k, Vector3(-0.085, 0.565, -0.1743), "VOLUME", 0.0038, black, true)
	for i in 6:
		_legend(k, Vector3(-0.283 - i * 0.020, 0.616, -0.1776), str(88 + i * 4), 0.0034, black, true)
	for i in 2:
		_legend(k, Vector3(-0.156 - i * 0.063, 0.620, -0.17765), ["L", "R"][i], 0.0038, black, true)
	k.quiet = false
	Kit.solid(root, Vector3(0.42, 0.115, 0.30), at * Kit.put(-0.238, 0.6025, -0.02), &"metal", Color(0.25, 0.25, 0.25))


static func _record_drawer(root: Node3D, at: Transform3D, wood: Material, brass: Material, paper: Material, gi: Color) -> void:
	var drawer := Leaf.slide(root, "RecordDrawer", at * Kit.put(0.272, 0.548, -0.006), Vector3.FORWARD, 0.26, 1.5)
	var k := LivingKit.new()
	var parts: Array = [[Vector3(0.459, 0.129, 0.018), Vector3(0, 0.0645, -0.187)],
		[Vector3(0.429, 0.008, 0.32), Vector3(0, 0.004, -0.013)],
		[Vector3(0.009, 0.092, 0.32), Vector3(-0.210, 0.054, -0.013)],
		[Vector3(0.009, 0.092, 0.32), Vector3(0.210, 0.054, -0.013)]]
	for part: Array in parts:
		k.box(part[0], part[1], wood, 0.001)
		drawer.solid(part[0], part[1], &"wood", gi)
	k.box(Vector3(0.411, 0.082, 0.009), Vector3(0, 0.049, 0.143), wood, 0.001)
	# Back the drawer front against the ends of both runners. The mitred bead
	# follows the face when the cat pulls the drawer clear of the cabinet.
	k.box(Vector3(0.429, 0.100, 0.005), Vector3(0, 0.050, -0.1755), wood, 0.0006)
	var rim := [Vector3(-0.212, 0.111, -0.196), Vector3(0.212, 0.111, -0.196),
		Vector3(0.212, 0.018, -0.196), Vector3(-0.212, 0.018, -0.196)]
	k.tint = Color(0.80, 0.72, 0.65)
	k.trim([[0.005, -0.0005], [0.003, 0.001], [0, 0.0025], [-0.002, 0.0025],
		[-0.005, 0.0003], [-0.005, -0.0005]], rim, Vector3.FORWARD, wood, true, 0.0004)
	k.tint = Color.WHITE
	drawer.handle = Vector3(0, 0.069, -0.209)
	_pull(k, drawer.handle, 0.013, brass)
	# Half-blind dovetails remain visible from the side when the drawer opens.
	k.tint = Color("c0926c")
	for side: float in [-1.0, 1.0]:
		var x := side * 0.21465
		for y: float in [0.023, 0.054, 0.085]:
			var points := [Vector3(x, y - 0.005, -0.177), Vector3(x, y - 0.008, -0.160),
				Vector3(x, y + 0.008, -0.160), Vector3(x, y + 0.005, -0.177)]
			if side < 0.0: points.reverse()
			k.quad(points[0], points[1], points[2], points[3], wood)
	k.tint = Color.WHITE
	k.lathe([[0.006, -0.001], [0.006, 0.001], [0.0036, 0.001], [0.0036, 0.0026], [0, 0.0026]],
		Kit.put(0, 0.069, -0.173, 0, 90), brass, 0, 12)
	_drawer_items(k, wood, brass, paper)
	var node := k.build(drawer, "Looks")
	if Kit.keep:
		var shade := Kit.new()
		for part: Array in parts: shade.box(part[0], part[1], wood, 0)
		shade.box(Vector3(0.411, 0.082, 0.009), Vector3(0, 0.049, 0.143), wood, 0)
		shade.box(Vector3(0.184, 0.009, 0.184), Vector3(-0.074, 0.0125, -0.038), paper, 0)
		shade.box(Vector3(0.124, 0.030, 0.039), Kit.put(0.116, 0.023, -0.042, -13), wood, 0)
		node.set_meta(&"kit", shade)


## A short stack of seven-inch singles, a record brush and the stepped 45
## adapter belong to the drawer mesh. Everything travels inside its runners.
static func _drawer_items(k: LivingKit, wood: Material, brass: Material, paper: Material) -> void:
	var frame := k.frame
	for i in 3:
		k.tint = [Color("c7b893"), Color("a64731"), Color("315758")][i]
		k.frame = frame * Kit.put(-0.081 + 0.007 * i, 0.008 + i * 0.003, -0.044 + 0.006 * i, [1.0, 6.0, -4.0][i])
		k.box(Vector3(0.184, 0.003, 0.184), Vector3(0, 0.0015, 0), paper, 0)
	# Through the die-cut window, the black disc, centre label and large bore.
	k.tint = Color("201d21")
	k.lathe([[0.045, 0.0031], [0, 0.0031]], Kit.HERE, paper, 0, 36)
	k.tint = Color("eab859")
	k.lathe([[0.039, 0.0033], [0, 0.0033]], Kit.HERE, paper, 0, 36)
	k.tint = Color("46301e")
	k.lathe([[0.019, 0.0035], [0, 0.0035]], Kit.HERE, paper, 0, 24)
	_legend(k, Vector3(0, 0.0035, 0.028), "45", 0.006, paper)
	k.tint = Color("f2ddaf")
	_legend(k, Vector3(0, 0.0032, 0.066), "ORBIT", 0.012, paper)
	for z: float in [-0.073, -0.065]:
		k.box(Vector3(0.184, 0.0004, 0.0025), Vector3(0, 0.0031, z), paper, 0)
	k.frame = frame * Kit.put(0.116, 0.008, -0.042, -13)
	k.tint = Color("2d2825")
	k.box(Vector3(0.113, 0.012, 0.030), Vector3(0, 0.006, 0), paper, 0)
	k.tint = Color("c2a17c")
	k.slab(Vector3(0.124, 0.018, 0.039), 0.009, Vector3(0, 0.021, 0), wood, 0.003)
	k.tint = Color.WHITE
	for x: float in [-0.051, 0.051]:
		k.box(Vector3(0.003, 0.0184, 0.0388), Vector3(x, 0.021, 0), brass, 0.0006)
	k.tint = Color("f3debf")
	_legend(k, Vector3(0, 0.0302, 0), "ORBIT", 0.006, paper)
	k.frame = frame
	k.tint = Color.WHITE
	k.lathe([[0.019, 0.008], [0.019, 0.010], [0.017, 0.011], [0.016, 0.016],
		[0.011, 0.019], [0.004, 0.019], [0.0033, 0.018], [0.0033, 0.008]], Vector3(0.15, 0, 0.047), brass, 0, 24)


static func _platter(root: Node3D, player: Transform3D, metal: Material, rubber: Material, paper: Material) -> Node3D:
	var platter := Node3D.new()
	platter.name = "Platter"
	platter.transform = player * Kit.put(-0.042, 0.074, -0.003)
	root.add_child(platter)
	var k := LivingKit.start("Disc")
	var vinyl := ShaderMaterial.new()
	vinyl.shader = preload("res://shaders/house/living_record.gdshader")
	for mat: Material in [metal, rubber, vinyl, paper]: k.only(mat)
	if not k.known:
		# One spinning silhouette. The strobe marks, vinyl and paper all turn
		# with the same spindle and cast no independent shadows.
		k.ghost = true
		k.lathe([[0, 0], [0.150, 0], [0.150, 0.0195], [0, 0.0195]], Kit.HERE, metal, 0, 48)
		k.ghost = false
		k.quiet = true
		k.lathe([[0, 0], [0.147, 0], [0.150, 0.002], [0.150, 0.0135],
			[0.149, 0.015], [0.146, 0.016], [0, 0.016]], Kit.HERE, metal, 0, 96)
		# Short radial faces replace hundreds of little casting boxes.
		for row in 3:
			var count := 120 if row == 1 else 96
			for i in count:
				var angle := TAU * (i + row * 0.25) / count
				var p := Vector3(0.15012 * sin(angle), 0.004 + 0.0038 * row, 0.15012 * cos(angle))
				var across := Vector3(cos(angle), 0, -sin(angle)) * (0.0011 if row == 1 else 0.0019)
				var up := Vector3.UP * 0.00083
				k.quad(p + across - up, p - across - up, p - across + up, p + across + up, rubber)
		k.lathe([[0.145, 0.0157], [0.149, 0.0162], [0.149, 0.0176], [0.1485, 0.018],
			[0, 0.018]], Kit.HERE, rubber, 0, 72)
		k.lathe([[0.003, 0.018], [0.1495, 0.018], [0.1495, 0.0195], [0.003, 0.0195]], Kit.HERE, vinyl, 0, 96)
		_label(k, paper)
		k.lathe([[0.003, 0.017], [0.003, 0.0286], [0.0027, 0.0296], [0.002, 0.030],
			[0, 0.030]], Kit.HERE, metal, 0, 18)
	k.place(platter)
	return platter


## Terracotta, ivory and petrol blue echo the loose sleeve beside the deck.
## The rings run from the outer radius inward to put the printed face on top.
static func _label(k: LivingKit, paper: Material) -> void:
	k.tint = Color("af5b36")
	k.lathe([[0.050, 0.0194], [0.050, 0.0199], [0.003, 0.0199]], Kit.HERE, paper, 0, 56)
	k.tint = Color("f5dfae")
	k.lathe([[0.047, 0.020], [0.0461, 0.020]], Kit.HERE, paper, 0, 56)
	k.lathe([[0.0072, 0.020], [0.0067, 0.020]], Kit.HERE, paper, 0, 24)
	k.lathe([[0.013, 0.020], [0, 0.020]], Vector3(0, 0, 0.026), paper, 0, 32)
	k.tint = Color("204454")
	k.lathe([[0.0068, 0.02012], [0, 0.02012]], Vector3(0.004, 0, 0.030), paper, 0, 24)
	k.tint = Color("f5dfae")
	_legend(k, Vector3(0.032, 0.0201, 0), "A", 0.008, paper)
	_legend(k, Vector3(-0.032, 0.0201, 0), "33", 0.005, paper)
	_legend(k, Vector3(0, 0.0201, -0.017), "ORBIT", 0.0063, paper)
	_legend(k, Vector3(0, 0.0201, -0.026), "STEREO", 0.003, paper)
	for i in 3:
		var w := 0.015 - i * 0.002
		var z := -0.032 - i * 0.002
		k.quad(Vector3(-w, 0.0201, z), Vector3(w, 0.0201, z), Vector3(w, 0.0201, z + 0.00075),
			Vector3(-w, 0.0201, z + 0.00075), paper)
	k.tint = Color.WHITE


static func _tonearm(k: LivingKit, root: Node3D, player: Transform3D, black: Material, metal: Material) -> Node3D:
	var arm := Node3D.new()
	arm.name = "Tonearm"
	arm.transform = player * Kit.put(0.155, 0.090, 0.111)
	root.add_child(arm)
	var pivot := Vector3(0.155, 0, 0.111)
	k.lathe([[0.023, 0.073], [0.023, 0.075], [0.021, 0.076], [0.020, 0.082],
		[0.018, 0.084], [0.009, 0.084]], pivot, metal, 0, 24)
	k.lathe([[0.013, 0.084], [0.013, 0.086], [0.009, 0.087], [0.009, 0.099], [0, 0.099]], pivot, black, 0, 18)
	k.quiet = true
	k.lathe([[0.0207, 0.077], [0.0207, 0.0786]], pivot, black, 0, 24)
	# The inside cheek of the cradle is low enough for the lifting arm to clear.
	var rest := Vector3(0.170, 0, -0.038)
	k.lathe([[0.009, 0.073], [0.009, 0.075], [0.005, 0.077], [0.004, 0.095]],
		rest, black, 0, 12)
	k.lathe([[0.0042, 0.079], [0.0042, 0.091]], rest, metal, 0, 12)
	k.box(Vector3(0.016, 0.004, 0.009), Vector3(0.170, 0.09625, -0.038), black, 0.0008)
	k.box(Vector3(0.002, 0.004, 0.009), Vector3(0.163, 0.0975, -0.038), black, 0.0005)
	k.box(Vector3(0.002, 0.008, 0.009), Vector3(0.177, 0.100, -0.038), black, 0.0005)
	k.lathe([[0.006, 0.073], [0.006, 0.077], [0.004, 0.081], [0, 0.081]],
		Vector3(0.18, 0, 0.09), black, 0, 12)
	k.tube([Vector3(0.18, 0.080, 0.09), Vector3(0.19, 0.102, 0.07),
		Vector3(0.190, 0.102, 0.061)], 0.0015, Kit.HERE, metal, false, 0, 7)
	k.box(Vector3(0.006, 0.005, 0.014), Vector3(0.190, 0.102, 0.060), black, 0.001)
	k.quiet = false
	var a := LivingKit.start("Arm")
	a.only(metal)
	a.only(black)
	if not a.known: _moving_arm(a, black, metal)
	a.place(arm)
	return arm


static func _moving_arm(a: LivingKit, black: Material, metal: Material) -> void:
	a.tube([Vector3(0, 0.018, 0.031), Vector3(0, 0.018, 0), Vector3(0.002, 0.018, -0.065),
		Vector3(0.016, 0.014, -0.115), Vector3(0.016, 0.010, -0.165), Vector3(0.003, 0.010, -0.209)],
		0.003, Kit.HERE, metal, true, 1, 10)
	# Two trunnions through the yoke and a graduated tracking force collar.
	a.lathe([[0.010, 0.006], [0.012, 0.008], [0.012, 0.023], [0.010, 0.026],
		[0.007, 0.027], [0, 0.027]], Kit.HERE, black, 0, 18)
	var weight := Kit.put(0, 0.018, 0.016, 0, 90)
	a.lathe([[0, 0], [0.013, 0], [0.014, 0.001], [0.014, 0.015], [0.013, 0.017],
		[0, 0.017]], weight, metal, 0, 20)
	a.quiet = true
	for side: float in [-1.0, 1.0]:
		var axis := Kit.put(side * 0.0095, 0.018, 0, 0, 0, -side * 90.0)
		a.lathe([[0.006, 0], [0.006, 0.0035], [0.005, 0.004], [0, 0.004]], axis, metal, 0, 12)
		a.box(Vector3(0.0004, 0.0009, 0.0065), Vector3(side * 0.0136, 0.018, 0), black, 0)
	a.lathe([[0.004, 0.027], [0.004, 0.0278], [0, 0.0278]], Kit.HERE, metal, 0, 12)
	a.lathe([[0.0143, 0.002], [0.0143, 0.009]], weight, black, 0, 20)
	for i in 24:
		var angle := TAU * i / 24.0
		a.box(Vector3(0.00055, 0.0004, 0.0045 if i % 4 == 0 else 0.0026),
			Kit.put(0.01428 * sin(angle), 0.018 + 0.01428 * cos(angle), 0.021, 0, 0, -15.0 * i), metal, 0)
	a.tube([Vector3(0.0076, 0.010, -0.194), Vector3(0.006, 0.010, -0.200),
		Vector3(0.003, 0.010, -0.209)], [0.0034, 0.0045, 0.0045], Kit.HERE, black, false, 0, 10)
	a.quiet = false
	var shell := Kit.put(0.0002, 0.0108, -0.218, 8)
	a.box(Vector3(0.014, 0.005, 0.028), shell, black, 0.001)
	a.tube([Vector3(0.007, 0.011, -0.214), Vector3(0.024, 0.014, -0.220), Vector3(0.027, 0.020, -0.226)],
		0.0012, Kit.HERE, metal, true, 1, 6)
	a.quiet = true
	for x: float in [-0.0042, 0.0042]:
		a.lathe([[0.0016, 0.0024], [0.0016, 0.0031], [0, 0.0031]],
			shell * Kit.put(x, 0, -0.004), metal, 0, 8)
		a.box(Vector3(0.0019, 0.00025, 0.0004), shell * Kit.put(x, 0.0032, -0.004, 18), black, 0)
	# Cartridge bottom 5.4 mm above this pivot. Only the diamond reaches the
	# playing surface at 3.5 mm, following the existing lift and tracking arc.
	a.tint = Color("df6a34")
	a.box(Vector3(0.010, 0.003, 0.015), Vector3(-0.001, 0.0069, -0.223), metal, 0.00055)
	a.tint = Color.WHITE
	a.tube([Vector3(-0.0014, 0.0057, -0.2177), Vector3(-0.0038, 0.00415, -0.2215)],
		[0.00067, 0.00036], Kit.HERE, metal, false, 0, 6)
	a.lathe([[0, 0.0035], [0.00038, 0.00415], [0, 0.00445]],
		Vector3(-0.0038, 0, -0.2215), metal, 0, 7)


static func _lid(k: Kit, root: Node3D, player: Transform3D, black: Material, metal: Material) -> Leaf:
	var lid := Leaf.hinge(root, "DustCover", player * Kit.put(0, 0.074, 0.175), Vector3.RIGHT, 62.0, 0.8)
	lid.sound = &"plastic_lid"
	lid.handle = Vector3(0, 0.05, -0.35)
	var glass := Mats.of("glass")
	var l := Kit.new()
	# The hinge is only 35 mm from the plaster. A swept rear corner clears
	# the wall at full travel and the compact counterweight when shut.
	var side := [[0, 0], [0, 0.037], [0.074, 0.075], [0.350, 0.075], [0.350, 0]]
	var shell := side + [[0.347, 0], [0.347, 0.072], [0.0748, 0.072], [0.003, 0.0352], [0.003, 0]]
	l.extrude(shell, 0.434, Kit.put(0, 0, 0, 90), glass, 0.0005)
	for x: float in [-0.2185, 0.2185]:
		l.extrude(side, 0.003, Kit.put(x, 0, 0, 90), glass, 0.0005)
	# The two outer hinge knuckles sit on the plinth. The centre knuckle,
	# retaining strap, finger grip and bump stops follow the cover itself.
	for x: float in [-0.145, 0.145]:
		k.box(Vector3(0.032, 0.013, 0.009), Vector3(x, 0.065, 0.177), black, 0.001)
		for s: float in [-1.0, 1.0]:
			var pin := Kit.put(x + s * 0.010, 0.074, 0.175, 0, 0, -90.0 * s)
			k.lathe([[0.0053, 0], [0.0053, 0.0055], [0.0046, 0.006], [0, 0.006]], pin, black, 0, 10)
			k.lathe([[0.0026, 0.0058], [0.0023, 0.0065], [0, 0.0065]], pin, metal, 0, 10)
		l.lathe([[0, -0.010], [0.0049, -0.010], [0.0049, 0.010], [0, 0.010]],
			Kit.put(x, 0, 0, 0, 0, 90), black, 0, 12)
		l.box(Vector3(0.019, 0.014, 0.006), Vector3(x, 0.009, -0.0015), black, 0.001)
	l.box(Vector3(0.054, 0.007, 0.006), Vector3(0, 0.050, -0.352), black, 0.0012)
	for x: float in [-0.192, 0.192]:
		l.box(Vector3(0.014, 0.004, 0.005), Vector3(x, -0.002, -0.3485), black, 0.0006)
	l.build(lid, "Looks")
	lid.solid(Vector3(0.44, 0.003, 0.35), Vector3(0, 0.0735, -0.175), &"glass")
	lid.place(1.0)
	return lid


## Shared details of the two cabinets. A turned pull on a shallow brass rosette.
static func _pull(k: Kit, handle: Vector3, neck: float, brass: Material) -> void:
	var face := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), handle)
	k.lathe([[0.0095, -neck - 0.0004], [0.0095, -neck + 0.001], [0.0085, -neck + 0.002],
		[0.005, -neck + 0.002], [0.0035, -neck + 0.0035], [0.0035, -0.004],
		[0.0088, -0.0015], [0.0095, 0.0], [0.0095, 0.004], [0.0085, 0.0055],
		[0.0055, 0.0065], [0, 0.0065]], face, brass, 0.0, 16)


## Lipping let into the exposed ends of the boards. The darker root of the bead
## catches a short shadow even in the open bay between the doors.
static func _nosing(k: Kit, half_width: float, depth: float, y: float, wood: Material) -> void:
	var path := [Vector3(half_width, y, -depth), Vector3(-half_width, y, -depth)]
	k.tint = Color(1.10, 1.05, 0.99)
	k.trim([[-0.001, -0.008], [0.001, -0.006], [0.001, -0.003], [0.0003, -0.002],
		[0.0003, -0.0006], [0.0018, 0.0005], [0.0018, 0.005], [-0.001, 0.008]],
		path, Vector3.UP, wood, false, 0.0003)
	k.tint = Color(0.49, 0.42, 0.38)
	k.box(Vector3(half_width * 2.0, 0.0014, 0.0005), Vector3(0, y - 0.0013, -depth - 0.0003), wood, 0.0)
	k.tint = Color.WHITE


static func _edging(k: Kit, half_width: float, depth: float, top: float, shelf: float, thickness: float, wood: Material) -> void:
	_nosing(k, half_width - 0.008, depth, top, wood)
	_nosing(k, half_width - thickness, depth, 0.175 + thickness * 0.5, wood)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(thickness, thickness, depth * 2.0),
			Vector3(s * (half_width - thickness * 0.5), 0.175 + thickness * 0.5, 0), wood, 0.001)
		k.tint = Color(0.66, 0.57, 0.49)
		for z: float in [-0.137, 0.137]:
			k.lathe([[0.0046, 0], [0.0041, 0.0005], [0, 0.0005]],
				Kit.put(s * half_width, shelf, z, 0, 0, -s * 90.0), wood, 0, 10)
		k.tint = Color.WHITE


static func _legs(k: Kit, xs: Array, z: float, wood: Material, metal: Material) -> void:
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			var foot := Vector3(x + signf(x) * 0.018, 0, s * (z + 0.018))
			var head := Vector3(x, 0.175, s * z)
			# Each leg shoulders into its own mounting block. Keep the crawlspace open.
			k.extrude([[-0.025, -0.009], [0.025, -0.009], [0.025, 0.0], [-0.025, 0.0]], 0.050, head, wood, 0.0015)
			k.tube([foot.lerp(head, 0.06), foot.lerp(head, 0.82), foot.lerp(head, 0.89),
				foot.lerp(head, 0.91), head], [0.010, 0.016, 0.017, 0.015, 0.015], Kit.HERE, wood, false, 0, 10)
			k.tint = Color(0.84, 0.62, 0.38)
			k.lathe([[0, 0], [0.0105, 0], [0.0115, 0.002], [0.012, 0.015], [0.0115, 0.016],
				[0, 0.016]], foot.lerp(head, 0.044) * Vector3(1, 0, 1), metal, 0, 10)
			k.tint = Color.WHITE


## Flat printed scales share their material's existing mesh and need no shadow.
static func _mark(k: LivingKit, p: Vector3, size: Vector2, mat: Material, angle := 0.0) -> void:
	if k.known: return k.only(mat)
	var h := Vector3(cos(angle), -sin(angle), 0) * size.x * 0.5
	var v := Vector3(sin(angle), cos(angle), 0) * size.y * 0.5
	k.quad(p - h - v, p + h - v, p + h + v, p - h + v, mat)


static func _screw(k: LivingKit, p: Vector3, metal: Material, dark: Material) -> void:
	k.lathe([[0.0026, -0.0002], [0.0021, 0.0008], [0, 0.0008]],
		Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), p), metal, 0, 8)
	_mark(k, p + Vector3.FORWARD * 0.001, Vector2(0.0034, 0.0006), dark, 12.0 * p.x + 6.0 * p.y)


static func _board(k: Kit, root: Node3D, size: Vector3, pose: Transform3D, mat: Material, gi: Color, radius := 0.0) -> void:
	if radius > 0.0: k.slab(size, radius, pose, mat, 0.001)
	else: k.box(size, pose, mat, 0.001)
	Kit.solid(root, size, k.frame * pose, &"wood", gi)


static func _glow(root: Node3D, pose: Transform3D, size: Vector3, color: Color, on: float, title: String) -> void:
	_glow_mat(root, pose, size, Fixtures.glow_mat(color), on, title)


static func _glow_mat(root: Node3D, pose: Transform3D, size: Vector3, mat: Material, on: float, title: String) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.transform = pose
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	node.set_instance_shader_parameter(&"on", on)

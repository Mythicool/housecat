class_name HallStorage
extends RefCounted
## Open-legged furniture leaves crawl space and individual boards for climbing.

const P := preload("res://src/house/furniture/hall_parts.gd")


# Kit keeps these plain blanks for RoomShadows and LeafShadows. The little
# beads, screws and joinery all stay in the visible mesh.
static func _caster(f := Kit.HERE) -> Kit:
	if not Kit.keep: return null
	var shade := Kit.new()
	shade.frame = f
	return shade


static func _finish(k: Kit, shade: Kit, parent: Node, title: String) -> void:
	var part := k.build(parent, title)
	if shade: part.set_meta(&"kit", shade)


# A flat chamfer on square stock needs only four edges, even at the corners.
static func _rail(k: Kit, size: Vector3, at: Variant, mat: Material, cut := 0.001) -> void:
	k.extrude(Kit.round_rect(size.x, size.y, 0.0), size.z, at, mat, cut, size.y > size.x)


# A mitred bead, seated slightly inside the field along both edges.
static func _bead(k: Kit, at: Transform3D, w: float, h: float, mat: Material) -> void:
	var path := [at * Vector3(-w, -h, 0), at * Vector3(w, -h, 0),
			at * Vector3(w, h, 0), at * Vector3(-w, h, 0)]
	k.trim([[0.005, -0.001], [0.005, 0.001], [0.0035, 0.003], [0.001, 0.004],
			[-0.001, 0.0035], [-0.004, 0.0005], [-0.005, -0.001]], path, at.basis.z, mat, true, 0.0)


static func console(root: Node3D) -> void:
	var f := P.CONSOLE
	var k := Kit.new()
	k.frame = f
	var oak := Mats.color("oak")
	var shade := _caster(f)
	for x: float in [-0.49, 0.49]:
		for z: float in [0.035, 0.255]:
			_console_leg(k, shade, x, z)
			P.solid(root, f, Vector3(x - 0.017, 0, z - 0.017), Vector3(x + 0.017, 0.758, z + 0.017), &"wood", oak)
	for x: float in [-0.49, 0.49]:
		var side := signf(x)
		_rail(k, Vector3(0.188, 0.12, 0.022), Kit.put(x, 0.696, 0.145, 90), P.m(k, &"oak", Color("ede1d3")))
		_bead(k, Kit.put(side * 0.501, 0.696, 0.145, side * 90), 0.081, 0.048, P.m(k, &"oak"))
		# The birch runners end behind the closed face. The narrow guides
		# leave two millimetres each side of the moving drawer box.
		_rail(k, Vector3(0.228, 0.010, 0.046), Kit.put(side * 0.454, 0.640, 0.150, 90), P.m(k, &"birch", Color("cbab8c")))
		_rail(k, Vector3(0.220, 0.025, 0.028), Kit.put(side * 0.466, 0.657, 0.150, 90), P.m(k, &"oak"))
		if shade:
			shade.box(Vector3(0.022, 0.120, 0.220), Vector3(x, 0.696, 0.145), Mats.of(&"oak"), 0.0)
			shade.box(Vector3(0.046, 0.010, 0.228), Vector3(side * 0.454, 0.640, 0.150), Mats.of(&"oak"), 0.0)
		P.solid(root, f, Vector3(x - 0.011, 0.636, 0.029), Vector3(x + 0.011, 0.756, 0.261), &"wood", oak)
	_rail(k, Vector3(0.96, 0.12, 0.012), Vector3(0, 0.696, 0.020), P.m(k, &"oak"))
	P.solid(root, f, Vector3(-0.48, 0.636, 0.014), Vector3(0.48, 0.756, 0.026), &"wood", oak)
	_rail(k, Vector3(0.862, 0.010, 0.031), Vector3(0, 0.640, 0.247), P.m(k, &"oak", Color("c3a38a")))
	# Set the lower edge in a little, leaving a lip under the bullnose.
	k.slab(Vector3(1.126, 0.011, 0.278), 0.014, Vector3(0, P.TOP - 0.0265, 0.145), P.m(k, &"oak", Color("d7bda3")), 0.0025)
	k.slab(Vector3(1.14, 0.021, 0.29), 0.018, Vector3(0, P.TOP - 0.0105, 0.145), P.m(k, &"oak"), 0.004)
	P.solid(root, f, Vector3(-0.57, P.TOP - 0.032, 0), Vector3(0.57, P.TOP, 0.29), &"wood", oak)
	k.slab(Vector3(0.96, 0.018, 0.234), 0.009, Vector3(0, P.SHELF - 0.009, 0.145), P.m(k, &"oak"))
	P.solid(root, f, Vector3(-0.48, P.SHELF - 0.018, 0.028), Vector3(0.48, P.SHELF, 0.262), &"wood", oak)
	# Pale scratches sit on the leading edge, where bags have rubbed the varnish away.
	for i in 7:
		var x: float = [-0.422, -0.390, -0.104, -0.096, 0.151, 0.421, 0.449][i]
		var a := Vector3(x, 0.778 + 0.003 * sin(i * 4.0), 0.2901)
		var b := a + Vector3(0.012 + 0.009 * cos(i * 2.4), 0.002 * cos(i), 0)
		k.tube([a, b], [0.0006, 0.0001], Kit.HERE, P.m(k, &"birch", Color("debc99")), false, 0, 4)
	if shade:
		var wood := Mats.of(&"oak")
		shade.box(Vector3(0.96, 0.12, 0.012), Vector3(0, 0.696, 0.020), wood, 0.0)
		shade.box(Vector3(0.862, 0.010, 0.031), Vector3(0, 0.640, 0.247), wood, 0.0)
		shade.box(Vector3(1.14, 0.032, 0.29), Vector3(0, P.TOP - 0.016, 0.145), wood, 0.0)
		shade.box(Vector3(0.96, 0.018, 0.234), Vector3(0, P.SHELF - 0.009, 0.145), wood, 0.0)
	_finish(k, shade, root, "ConsoleOak")
	_drawer(root, f)
	_mirror(root, f)


# Follow the spindle with the grain, including where the stock flares.
static func _turned_oak(k: Kit, at: Transform3D, profile: Array, sides: int) -> Array:
	var points := []
	var radii := []
	for p: Array in profile:
		points.append(Vector3(0, p[1], 0))
		radii.append(p[0])
	k.tube(points, radii, at, P.m(k, &"oak"), false, 0, sides)
	return points


# Square shoulders accept the shelf and apron tenons. The turned section
# stops at each shoulder and the broad foot sits directly on the floor.
static func _console_leg(k: Kit, shade: Kit, x: float, z: float) -> void:
	var at := Kit.put(x, 0, z)
	var profile := [[0.015, 0.0], [0.015, 0.006], [0.017, 0.010], [0.017, 0.014],
			[0.012, 0.021], [0.012, 0.037], [0.015, 0.183], [0.018, 0.191],
			[0.018, 0.196], [0.015, 0.200], [0.015, 0.224], [0.018, 0.228],
			[0.018, 0.233], [0.014, 0.243], [0.017, 0.563], [0.013, 0.581],
			[0.014, 0.589], [0.020, 0.600], [0.020, 0.608], [0.016, 0.615],
			[0.016, 0.620], [0.019, 0.623], [0.019, 0.628], [0.016, 0.631]]
	var points := _turned_oak(k, at, profile, 10)
	_rail(k, Vector3(0.038, 0.026, 0.038), Vector3(x, 0.211, z), P.m(k, &"oak"), 0.0015)
	_rail(k, Vector3(0.036, 0.129, 0.036), Vector3(x, 0.694, z), P.m(k, &"oak"), 0.0015)
	if z > 0.15:
		for y: float in [0.211, 0.657, 0.733]:
			k.lathe([[0.0035, 0], [0.0035, 0.0018], [0, 0.0018]], Kit.put(x, y, 0.2725, 0, 90),
					P.m(k, &"birch", Color("bc936c")), 0.0, 8)
	if shade:
		shade.tube([points[0], points[8], points[14], points[-1]], [0.014, 0.016, 0.016, 0.018],
				at, Mats.of(&"oak"), false, 0, 7)
		shade.box(Vector3(0.036, 0.129, 0.036), Vector3(x, 0.694, z), Mats.of(&"oak"), 0.0)


static func _drawer(root: Node3D, f: Transform3D) -> void:
	# A short stop keeps the open drawer outside the front door's entire swing.
	var drawer := Leaf.slide(root, "ConsoleDrawer", f, Vector3.BACK, 0.10, 2.4)
	drawer.handle = Vector3(0, 0.699, 0.309)
	drawer.latch = 0.08
	var k := Kit.new()
	var shade := _caster()
	var birch := Mats.color("birch")
	var boards: Array[Array] = [
		[Vector3(-0.45, 0.645, 0.039), Vector3(0.45, 0.655, 0.271)],
		[Vector3(-0.45, 0.655, 0.039), Vector3(-0.44, 0.740, 0.271)],
		[Vector3(0.44, 0.655, 0.039), Vector3(0.45, 0.740, 0.271)],
		[Vector3(-0.44, 0.655, 0.039), Vector3(0.44, 0.740, 0.049)]]
	for ends: Array in boards:
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		var size := b - a
		var centre := (a + b) * 0.5
		if size.z > size.x:
			_rail(k, Vector3(size.z, size.y, size.x), Kit.put(centre.x, centre.y, centre.z, 90), P.m(k, &"birch"))
		else:
			P.board(k, a, b, P.m(k, &"birch"), 0.001)
		if shade: P.board(shade, a, b, Mats.of(&"birch"), 0.0)
		drawer.solid(size, centre, &"wood", birch)
	# End grain of half-blind dovetails shows only on the sides when open.
	for side: float in [-1.0, 1.0]:
		for y: float in [0.668, 0.697, 0.726]:
			var at := Kit.put(side * 0.450, y, 0.270, 90)
			k.extrude([[0, -0.005], [0.012, -0.008], [0.012, 0.008], [0, 0.005]],
					0.001, at, P.m(k, &"oak", Color("dfc5a6")), 0.0002)
	_rail(k, Vector3(0.934, 0.112, 0.016), Vector3(0, 0.698, 0.279), P.m(k, &"oak", Color("edd5bd")), 0.002)
	_bead(k, Kit.put(0, 0.698, 0.287), 0.450, 0.041, P.m(k, &"oak"))
	drawer.solid(Vector3(0.934, 0.112, 0.016), Vector3(0, 0.698, 0.279), &"wood", Mats.color("oak"))
	# Cast bail with two turned sockets. The middle remains at the grip point.
	for x: float in [-0.042, 0.042]:
		k.lathe([[0.012, 0], [0.0125, 0.002], [0.0115, 0.0035], [0.009, 0.0035],
				[0.008, 0.0045], [0.005, 0.0055], [0.004, 0.010], [0.0048, 0.012], [0.0035, 0.013]],
				Kit.put(x, 0.704, 0.286, 0, 90), P.m(k, &"brass", Color("d8b694")), 0.0, 19)
		k.lathe([[0.005, 0], [0.005, 0.002], [0, 0.002]], Kit.put(x, 0.704, 0.272, 0, -90),
				P.m(k, &"brass", Color("b19879")), 0.0, 8)
	var pull := [Vector3(-0.042, 0.704, 0.297), Vector3(-0.042, 0.704, 0.301),
			Vector3(-0.040, 0.703, 0.304), Vector3(-0.035, 0.7015, 0.3055), Vector3(-0.029, 0.700, 0.306),
			Vector3(-0.019, 0.6992, 0.3065), Vector3(0, 0.699, 0.3065)]
	var radii := [0.0034, 0.0035, 0.0036, 0.0036, 0.0038, 0.0042, 0.0045]
	for i in range(pull.size() - 2, -1, -1):
		pull.append(Vector3(-1, 1, 1) * pull[i])
		radii.append(radii[i])
	k.tube(pull, radii, Kit.HERE, P.m(k, &"brass"), false, 0, 10)
	if shade:
		shade.box(Vector3(0.934, 0.112, 0.016), Vector3(0, 0.698, 0.279), Mats.of(&"oak"), 0.0)
		shade.tube([Vector3(-0.042, 0.704, 0.286), pull[3], pull[-4], Vector3(0.042, 0.704, 0.286)],
				0.004, Kit.HERE, Mats.of(&"brass"), false, 0, 6)
	_finish(k, shade, drawer, "DrawerJoinery")


static func _mirror(root: Node3D, f: Transform3D) -> void:
	var k := Kit.new()
	k.frame = f
	# Planar UVs on the silvered face prevent the surface grain pinching to
	# a star at the centre. The turned rim overlaps both disk and backing.
	var out := Kit.put(0, 1.47, 0.018, 0, 90)
	k.lathe([[0, 0], [0.309, 0], [0.309, 0.012], [0.307, 0.015], [0, 0.015]], out, P.m(k, &"walnut"), 0.0, 64)
	var circle := []
	for i in 64: circle.append(Vector2.from_angle(TAU * i / 64.0) * 0.286)
	k.extrude(circle, 0.002, Vector3(0, 1.47, 0.0335), P.m(k, &"chrome", Color("cad2cf")), 0.0003)
	k.lathe([[0.307, 0.012], [0.307, 0.019], [0.305, 0.023], [0.300, 0.026], [0.296, 0.027],
			[0.291, 0.025], [0.287, 0.019], [0.285, 0.0205], [0.283, 0.019], [0.283, 0.016]],
			out, P.m(k, &"brass"), 0.0, 64)
	var shade := _caster(f)
	if shade:
		shade.lathe([[0, 0], [0.309, 0], [0.309, 0.026], [0.285, 0.026], [0.285, 0.016], [0, 0.016]],
				out, Mats.of(&"walnut"), 0.0, 36)
	_finish(k, shade, root, "RoundMirror")
	# Thin mounted objects also have honest contact boxes if the cat reaches their rims.
	P.solid(root, f, Vector3(-0.309, 1.161, 0.018), Vector3(0.309, 1.779, 0.045), &"glass", Color("919a91"))


static func chest(root: Node3D) -> void:
	var f := P.CHEST
	var k := Kit.new()
	k.frame = f
	var oak := Mats.color("oak")
	var shade := _caster(f)
	for x: float in [-0.25, 0.25]:
		for z: float in [0.055, 0.225]:
			_chest_foot(k, shade, x, z)
			P.solid(root, f, Vector3(x - 0.0275, 0, z - 0.0275), Vector3(x + 0.0275, 0.11, z + 0.0275), &"wood", oak)
	var panels: Array[Array] = [
		[Vector3(-0.31, 0.105, 0.010), Vector3(0.31, 0.123, 0.270)],
		[Vector3(-0.33, 0.105, 0.010), Vector3(-0.31, 0.500, 0.270)],
		[Vector3(0.31, 0.105, 0.010), Vector3(0.33, 0.500, 0.270)],
		[Vector3(-0.31, 0.123, 0.010), Vector3(0.31, 0.500, 0.027)],
		[Vector3(-0.31, 0.123, 0.253), Vector3(0.31, 0.500, 0.270)]]
	for ends: Array in panels:
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		if a.z > 0.25:
			_chest_front(k, a, b)
		else:
			P.board(k, a, b, P.m(k, &"oak"))
		if shade: P.board(shade, a, b, Mats.of(&"oak"), 0.0)
		P.solid(root, f, a, b, &"wood", oak)
	for side: float in [-1.0, 1.0]:
		var end := Kit.put(side * 0.330, 0.292, 0.140, side * 90)
		_bead(k, end, 0.104, 0.120, P.m(k, &"oak", Color("d5bca2")))
		var x := side * 0.204
		# Fixed hinge pins. The middle of each pin runs through a sleeve
		# attached to the moving lid, right on the Leaf's rotation axis.
		_rail(k, Vector3(0.044, 0.034, 0.002), Vector3(x, 0.484, 0.0095), P.m(k, &"brass"))
		k.tube([Vector3(x - 0.022, 0.502, 0.010), Vector3(x + 0.022, 0.502, 0.010)],
				0.0033, Kit.HERE, P.m(k, &"brass", Color("c69769")), false, 1, 8)
	_finish(k, shade, root, "ChestBody")
	var lid := Leaf.hinge(root, "ChestLid", f * Kit.put(0, 0.502, 0.010), Vector3.RIGHT, -88.0, 4.0)
	lid.falls = 0.3
	lid.handle = Vector3(0, 0.013, 0.274)
	k = Kit.new()
	# An undercut lip at the front. Both boards share a flush hinge edge.
	k.slab(Vector3(0.668, 0.011, 0.270), 0.007, Vector3(0, 0.0055, 0.135), P.m(k, &"oak", Color("c6ad92")), 0.002)
	k.slab(Vector3(0.68, 0.015, 0.28), 0.010, Vector3(0, 0.0185, 0.14), P.m(k, &"oak"), 0.003)
	for x: float in [-0.204, 0.204]:
		_hinge_leaf(k, x)
	shade = _caster()
	if shade: shade.box(Vector3(0.68, 0.026, 0.28), Vector3(0, 0.013, 0.14), Mats.of(&"oak"), 0.0)
	_finish(k, shade, lid, "ChestLidOak")
	lid.solid(Vector3(0.68, 0.026, 0.28), Vector3(0, 0.013, 0.14), &"wood", oak)


static func _chest_foot(k: Kit, shade: Kit, x: float, z: float) -> void:
	var at := Kit.put(x, 0, z)
	_turned_oak(k, at, [[0.021, 0], [0.021, 0.005], [0.023, 0.007], [0.023, 0.011],
			[0.018, 0.016], [0.016, 0.024], [0.017, 0.034], [0.023, 0.047],
			[0.0265, 0.057], [0.027, 0.067], [0.025, 0.075], [0.019, 0.083],
			[0.022, 0.085], [0.022, 0.091], [0.018, 0.094]], 12)
	_rail(k, Vector3(0.055, 0.014, 0.055), Vector3(x, 0.099, z), P.m(k, &"walnut"), 0.002)
	if shade:
		shade.lathe([[0.021, 0], [0.017, 0.025], [0.027, 0.060], [0.024, 0.105]],
				at, Mats.of(&"oak"), 0.0, 8)


static func _chest_front(k: Kit, a: Vector3, b: Vector3) -> void:
	# Four tongue-and-groove boards, grain running with each plank. The
	# shallow bevels leave a real joint between boards, inside and out.
	var width := (b.x - a.x) * 0.25
	var tones := [Color("e6d2bf"), Color("fff6e4"), Color("efdec6"), Color("e7d1b4")]
	for i in 4:
		var centre := Vector3(a.x + width * (i + 0.5), (a.y + b.y) * 0.5, (a.z + b.z) * 0.5)
		_rail(k, Vector3(width, b.y - a.y, b.z - a.z), centre, P.m(k, &"oak", tones[i]), 0.0015)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.290
		_rail(k, Vector3(0.048, 0.386, 0.010), Vector3(x, 0.303, 0.274), P.m(k, &"walnut"), 0.002)
		for y: float in [0.138, 0.459]:
			k.lathe([[0.007, 0], [0.007, 0.0015], [0.005, 0.0025], [0, 0.0025]],
					Kit.put(x, y, 0.278, 0, 90), P.m(k, &"brass", Color("cba371")), 0.0, 10)
			_screw(k, Kit.put(x, y, 0.2805, 0, 0, side * y * 250))
	_rail(k, Vector3(0.532, 0.053, 0.008), Vector3(0, 0.1365, 0.273), P.m(k, &"oak"), 0.002)
	_rail(k, Vector3(0.532, 0.075, 0.008), Vector3(0, 0.4585, 0.273), P.m(k, &"oak"), 0.002)
	_bead(k, Kit.put(0, 0.292, 0.270), 0.261, 0.124, P.m(k, &"oak", Color("c3a58a")))
	_escutcheon(k)


static func _escutcheon(k: Kit) -> void:
	var outline := [[0, -0.034], [0.008, -0.030], [0.014, -0.024], [0.015, -0.018],
			[0.021, -0.013], [0.023, -0.006], [0.023, 0.014], [0.017, 0.016],
			[0.014, 0.024], [0.007, 0.029], [0, 0.030]]
	for i in range(outline.size() - 2, 0, -1):
		outline.append([-outline[i][0], outline[i][1]])
	var at := Kit.put(0, 0.458, 0.278)
	k.extrude(outline, 0.004, at, P.m(k, &"brass", Color("cfa677")), 0.0012)
	k.extrude(outline, 0.002, at * Transform3D(Basis.from_scale(Vector3(0.86, 0.88, 1)), Vector3(0, 0, 0.0025)),
			P.m(k, &"brass"), 0.0006)
	var hole := [Vector2(-0.0045, -0.012), Vector2(0.0045, -0.012)]
	for i in 15:
		var angle := lerpf(-1.10, PI + 1.10, i / 14.0)
		hole.append(Vector2(0, 0.005) + Vector2.from_angle(angle) * 0.0055)
	k.extrude(hole, 0.001, Vector3(0, 0.458, 0.2816), P.m(k, &"black_metal"), 0.0002)
	_screw(k, Kit.put(0, 0.477, 0.2815, 0, 0, 24))
	_screw(k, Kit.put(0, 0.437, 0.2815, 0, 0, -38))


static func _screw(k: Kit, at: Transform3D) -> void:
	k.lathe([[0.003, -0.0004], [0.003, 0.0005], [0.0023, 0.001], [0, 0.001]],
			at * Kit.put(0, 0, 0, 0, 90), P.m(k, &"brass", Color("c79461")), 0.0, 9)
	k.box(Vector3(0.0046, 0.0007, 0.0003), at * Kit.put(0, 0, 0.001), P.m(k, &"brass", Color("503622")), 0.0)


static func _hinge_leaf(k: Kit, x: float) -> void:
	k.lathe([[0.003, 0], [0.004, 0.0007], [0.004, 0.0233], [0.003, 0.024]],
			Kit.put(x - 0.012, 0, 0, 0, 0, -90), P.m(k, &"brass"), 0.0, 10)
	_rail(k, Vector3(0.023, 0.026, 0.002), Vector3(x, 0.014, -0.0005), P.m(k, &"brass"), 0.0004)
	var strap := [[-0.012, -0.001], [0.012, -0.001], [0.012, 0.020], [0.008, 0.027],
			[0.008, 0.037], [0.005, 0.042], [0, 0.045], [-0.005, 0.042],
			[-0.008, 0.037], [-0.008, 0.027], [-0.012, 0.020]]
	k.extrude(strap, 0.002, Kit.put(x, 0.0267, 0, 0, 90), P.m(k, &"brass", Color("e2c098")), 0.0005)
	for z: float in [0.011, 0.034]:
		_screw(k, Kit.put(x, 0.0277, z, 0, -90, (x + z) * 330))

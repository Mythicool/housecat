class_name KitchenPlaces
extends RefCounted
## Bar, table with chairs, open shelf, the corner of the cat, the trash can, and everything heavy that stands on the counters.

const P := preload("res://src/house/furniture/kitchen_parts.gd")
const S := preload("res://src/house/furniture/kitchen_small.gd")
const BAR := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(-4.46, 0, -1.0))           ## +z looks into the kitchen, x to the west
const BAR_TOP := 1.064
const SHELF := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(-6.14, 0, -1.062))
const BOARDS := [0.10, 0.46, 0.84, 1.22, 1.60]                                                      ## upper sides of the boards of the open shelf
const TABLE := Vector3(-5.80, 0, -2.80)
const CHAIRS := [[-5.72, -2.07, 7.0], [-4.99, -2.72, 104.0]]                                        ## x, z, yaw. The sitter looks to -z of the chair
const STOOLS := [[-4.74, -1.61, 12.0], [-4.17, -1.66, -31.0]]
const BOWL_FOOD := Vector3(-5.44, 0.006, -1.265)
const BOWL_WATER := Vector3(-5.22, 0.006, -1.30)
const TRASH := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(-1.835, 0, -2.40))
const SPINES: Array[Color] = [Color("a24e43"), Color("357b83"), Color("ba8e3f"), Color("835773"), Color("983f59"), Color("4d7651"), Color("b26638"), Color("668b47"), Color("624838"), Color("3d557b")]


# =====================================================================  bar
## A half wall in the passage to the living room: boards towards the sofa, book shelves towards the kitchen, a thick top of oak.
static func bar(root: Node3D) -> void:
	var f := BAR
	var k := Kit.new()
	k.frame = f
	var a := -0.505                  # free end, beside the way through
	var b := 0.492                   # at the wall
	for i in 13:
		var x := a + 0.012 + i * 0.0752
		P.board(k, Vector3(x, 0.10, -0.110), Vector3(x + 0.0738, 1.022, -0.092), P.paint(k), 0.0032)
	P.board(k, Vector3(a, 0.0, -0.126), Vector3(b, 0.118, -0.100), P.paint(k), 0.005)
	P.board(k, Vector3(a, 0.985, -0.118), Vector3(b, 1.022, -0.100), P.paint(k), 0.004)
	var end := f * Kit.put(a, 0, 0, -90)
	k.frame = end
	P.front(k, -0.100, 0.0, 0.232, 1.022, 0.0, P.paint(k))
	k.frame = f
	P.board(k, Vector3(b - 0.018, 0.0, -0.100), Vector3(b, 1.022, 0.130), P.white(k), 0.001)
	P.board(k, Vector3(a, 0.0, -0.094), Vector3(b, 1.022, -0.086), P.white(k), 0.0)
	for y: float in [0.100, 0.415, 0.725]: P.board(k, Vector3(a, y - 0.022, -0.086), Vector3(b - 0.018, y, 0.126), P.white(k), 0.002)
	P.board(k, Vector3(a, 0.0, 0.085), Vector3(b, 0.080, 0.095), P.paint(k), 0.0)
	P.board(k, Vector3(-0.012, 0.100, -0.086), Vector3(0.006, 1.022, 0.122), P.white(k), 0.0015)
	k.slab(Vector3(1.105, 0.042, 0.515), 0.028, Vector3(-0.0415, BAR_TOP - 0.021, 0.100), P.oak(k), 0.006)
	var dark := Kit.new()
	dark.frame = f
	var ink := P.dark(dark)
	P.board(dark, Vector3(a, 0.0, -0.115), Vector3(b, 1.022, -0.086), ink, 0.0)
	P.board(dark, Vector3(a - 0.02, 0.0, -0.10), Vector3(a, 1.022, 0.13), ink, 0.0)
	P.board(dark, Vector3(b - 0.018, 0.0, -0.10), Vector3(b, 1.022, 0.13), ink, 0.0)
	P.board(dark, Vector3(-0.012, 0.1, -0.086), Vector3(0.006, 1.022, 0.122), ink, 0.0)
	P.board(dark, Vector3(a, 0, -0.086), Vector3(b, 0.1, 0.095), ink, 0.0)
	P.board(dark, Vector3(-0.591, 1.022, -0.155), Vector3(0.508, BAR_TOP, 0.355), ink, 0.0)
	for y: float in [0.100, 0.415, 0.725]:
		P.board(dark, Vector3(a, y - 0.022, -0.086), Vector3(b, y, 0.126), ink, 0.0)
		P.board(k, Vector3(a, y - 0.019, 0.125), Vector3(b - 0.018, y - 0.014, 0.129), P.white(k), 0.0018)
	# Narrow stiles carry the corbels down to the upper shelf, clear of the books.
	P.board(k, Vector3(a, 0.991, 0.097), Vector3(b - 0.018, 1.022, 0.123), P.white(k), 0.002)
	P.board(dark, Vector3(a, 0.991, 0.097), Vector3(b, 1.022, 0.123), ink, 0.0)
	for x: float in [-0.158, 0.433]:
		var stile := Vector3(x, 0.8735, 0.125)
		k.box(Vector3(0.039, 0.297, 0.019), stile, P.white(k), 0.002)
		dark.box(Vector3(0.039, 0.297, 0.019), stile, ink, 0.0)
		var brace := Kit.put(x, 1.022, 0.134, -90)
		var o := [[0, 0], [0.191, 0], [0.191, -0.015], [0.185, -0.022], [0.161, -0.023], [0.129, -0.029],
				[0.096, -0.042], [0.070, -0.06], [0.049, -0.084], [0.031, -0.116], [0.020, -0.16], [0.018, -0.2], [0, -0.215]]
		k.extrude(o, 0.03, brace, P.white(k), 0.0022)
		dark.box(Vector3(0.19, 0.025, 0.03), brace * Kit.put(0.095, -0.0125, 0), ink, 0.0)
		dark.box(Vector3(0.025, 0.186, 0.03), brace * Kit.put(0.0125, -0.118, 0), ink, 0.0)
		k.cylinder(0.0046, 0.0019, Kit.put(x, 0.762, 0.134, 0, 90), P.brass(k), 0.0005)
		k.box(Vector3(0.006, 0.0008, 0.00025), Kit.put(x, 0.762, 0.136, 0, 0, 22), P.m(k, &"paper", Color("594124")), 0.0)
	_bar_books(k, dark)
	_storage_mesh(k, dark, root, "Bar")
	var gi := Mats.color("painted_wood", P.WHITE)
	P.solid(root, f, Vector3(-0.594, BAR_TOP - 0.042, -0.1575), Vector3(0.511, BAR_TOP, 0.3575), &"wood", Mats.color("oak"))
	P.solid(root, f, Vector3(a, 0.0, -0.12), Vector3(b, 1.022, -0.086), &"wood", Mats.color("painted_wood", P.SAGE))
	P.solid(root, f, Vector3(a - 0.02, 0.0, -0.10), Vector3(a, 1.022, 0.13), &"wood", gi)
	P.solid(root, f, Vector3(b - 0.018, 0.0, -0.10), Vector3(b, 1.022, 0.13), &"wood", gi)
	P.solid(root, f, Vector3(-0.012, 0.10, -0.09), Vector3(0.006, 1.022, 0.12), &"wood")
	P.solid(root, f, Vector3(a, 0.0, -0.09), Vector3(b, 0.10, 0.126), &"wood", gi)
	for y: float in [0.415, 0.725]: P.solid(root, f, Vector3(a, y - 0.022, -0.09), Vector3(b, y, 0.126), &"wood", gi)


## Keep the detailed bindings and wicker out of the room's shared static caster.
static func _storage_mesh(k: Kit, dark: Kit, root: Node3D, title: String) -> void:
	k.lod_edge = 0.0016
	k.build(root, title, Kit.HERE, false)
	var b: Kit.Buf = dark._bufs[P.dark(dark)]
	P._shadow(root, title + "Shadow", b.v, PackedInt32Array(Array(b.tri.to_byte_array().to_float32_array())))


static func _bar_books(k: Kit, dark: Kit) -> void:
	books(k, dark, Kit.put(-0.485, 0.725, 0.112), [0, 5, 8, 2, 6, 1, 9], 11)
	books(k, dark, Kit.put(0.02, 0.415, 0.112), [7, 3, 4, 9, 0, 6], 4)
	books(k, dark, Kit.put(-0.47, 0.100, 0.112), [2, 8, 1], 7)
	_napkins(k, dark)
	# The foot clears the bowl below. The upper flare rests on its rolled lip.
	for i in 3:
		var at := Vector3(-0.24, 0.415 + i * 0.022, 0.02)
		var c: Color = [Color("e4c991"), Color("779283"), Color("b86b4a")][i]
		var profile := [[0, 0.003], [0.032, 0.003], [0.034, 0], [0.04, 0], [0.043, 0.005], [0.06, 0.022],
				[0.076, 0.047], [0.081, 0.052], [0.0855, 0.069], [0.086, 0.071]]
		k.lathe(profile, at, P.m(k, &"glazed_ceramic", c), 0.0, 32)
		k.lathe([[0.086, 0.071], [0.085, 0.074], [0.081, 0.074], [0.079, 0.068], [0.074, 0.052], [0.062, 0.034], [0.038, 0.012], [0, 0.009]], at, P.m(k, &"glazed_ceramic", P.CREAM), 0.0, 32)
	dark.lathe([[0, 0], [0.04, 0], [0.081, 0.052], [0.086, 0.118], [0, 0.118]], Vector3(-0.24, 0.415, 0.02), P.dark(dark), 0.0, 12)
	_recipe_box(k, dark)
	_journals(k, dark)


static func _napkins(k: Kit, dark: Kit) -> void:
	var at := Kit.put(0.30, 0.725, 0.02)
	basket(k, at, Vector3(0.30, 0.13, 0.18))
	for i in 5:
		var c: Color = [P.CREAM, Color("a7b3a1"), Color("bd8a73")][i % 3]
		k.slab(Vector3(0.224, 0.027, 0.112), 0.012, at * Kit.put(0.003 * sin(i * 2.0), 0.0235 + 0.026 * i, 0, 2 * sin(i * 4.0)), P.m(k, &"linen", c), 0.006)
	# A folded corner hangs over the rolled wicker rim.
	var fold := func(u: float, v: float) -> Vector3:
		var a := clampf((v - 0.5) * PI * 2.0, 0, PI * 0.5)
		var z := minf(0.062, -0.05 + v * 0.224) + 0.046 * sin(a)
		var y := 0.1425 + 0.008 * smoothstep(0.23, 0.5, v) + 0.0018 * sin(u * 8.0 + v)
		y -= 0.023 * (1.0 - cos(a)) + maxf(0.0, v - 0.75) * 0.21
		return Vector3(-0.10 + u * 0.11, y, z + 0.002 * sin(u * 10.0) * v)
	k.sheet(8, 12, fold, at, P.m(k, &"linen", P.CREAM), Vector2(0.11, 0.19), 0.0018)
	dark.box(Vector3(0.275, 0.133, 0.165), at * Kit.put(0, 0.0665, 0), P.dark(dark), 0.0)
	dark.box(Vector3(0.11, 0.07, 0.016), at * Kit.put(-0.045, 0.107, 0.094), P.dark(dark), 0.0)


static func _recipe_box(k: Kit, dark: Kit) -> void:
	var at := Kit.put(-0.20, 0.100, 0.02)
	var blue := Color("739490")
	P.loft(k, Vector2(0.17, 0.14), 0.02, [[-0.006, 0.0], [0.0, 0.004], [0.003, 0.105], [0.0, 0.107], [-0.004, 0.103], [-0.008, 0.006]], at, P.m(k, &"glazed_ceramic", blue), 0.002, 4, true)
	for i in 9:
		var h := 0.11 + 0.003 * sin(i * 1.9)
		var z := 0.05 - i * 0.012
		k.box(Vector3(0.134, h, 0.012), at * Kit.put(0, 0.006 + h * 0.5, z), P.m(k, &"paper", Color(0.95, 0.91 - i * 0.008, 0.78)), 0.0)
		if i % 2 == 0:
			k.box(Vector3(0.024, 0.014, 0.002), at * Kit.put(0.013 * (i - 4), h + 0.011, z + 0.005), P.m(k, &"paper", SPINES[i]), 0.0006)
	# A brass label holder with the apple motif from a recipe card.
	k.box(Vector3(0.069, 0.03, 0.003), at * Kit.put(0, 0.065, 0.0725, 0, 1.7), P.brass(k), 0.001)
	k.box(Vector3(0.051, 0.019, 0.001), at * Kit.put(0, 0.065, 0.0744, 0, 1.7), P.m(k, &"paper", P.CREAM), 0.0)
	k.lathe([[0.0055, 0], [0, 0]], at * Kit.put(0, 0.0635, 0.0752, 0, 91.7), P.m(k, &"paper", Color("a94c36")), 0.0, 14)
	k.box(Vector3(0.0055, 0.0016, 0.00035), at * Kit.put(0.002, 0.0698, 0.07525, 0, 0, 31), P.m(k, &"paper", Color("586a44")), 0.0)
	for s: float in [-1, 1]:
		k.cylinder(0.002, 0.001, at * Kit.put(s * 0.03, 0.065, 0.074, 0, 90), P.brass(k), 0.0003)
	dark.box(Vector3(0.17, 0.116, 0.14), at * Kit.put(0, 0.058, 0), P.dark(dark), 0.0)


static func _journals(k: Kit, dark: Kit) -> void:
	for i in 9:
		var at := Kit.put(0.25 + 0.006 * sin(i * 3.0), 0.10 + i * 0.0062, 0.02, sin(i * 5.0) * 4.0)
		var c := SPINES[(i * 3 + 1) % 10]
		k.box(Vector3(0.207, 0.0049, 0.166), at * Kit.put(0, 0.00245, 0), P.m(k, &"paper", Color("f1dfbd")), 0.0)
		k.box(Vector3(0.21, 0.0013, 0.17), at * Kit.put(0, 0.00555, 0), P.m(k, &"paper", c), 0.0)
		k.box(Vector3(0.21, 0.0055, 0.0025), at * Kit.put(0, 0.00275, 0.084), P.m(k, &"paper", c), 0.0)
		if i == 8:
			for j in 3:
				k.box(Vector3(0.102 - j * 0.022, 0.0003, 0.0025), at * Kit.put(-0.017 - j * 0.011, 0.0063, -0.017 + j * 0.011), P.m(k, &"paper", P.CREAM), 0.0)
			k.lathe([[0.024, 0.0064], [0, 0.0064]], at * Kit.put(0.055, 0, 0.016), P.m(k, &"paper", Color("d99d45")), 0.0, 18)
	dark.box(Vector3(0.21, 0.0558, 0.17), Vector3(0.25, 0.1279, 0.02), P.dark(dark), 0.0)


## Book coordinates start at the lower left edge of each spine. The final
## volume pivots on the shelf until its cover touches the preceding book.
static func books(k: Kit, dark: Kit, at: Transform3D, which: Array, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var x := 0.0
	var previous := 0.0
	for i in which.size():
		var w := r.randf_range(0.022, 0.036)
		var h := r.randf_range(0.205, 0.262)
		var d := r.randf_range(0.150, 0.185)
		var t := at * Kit.put(x, 0, r.randf_range(-0.014, 0.0))
		if i == which.size() - 1:
			var a := deg_to_rad(13.0)
			var offset := minf(h * sin(a), previous * tan(a)) - 0.0012
			t = t * Kit.put(offset, 0, 0, 0, 0, 13.0)
		previous = h
		var c := SPINES[which[i]].lerp(Color(0.42, 0.38, 0.34), 0.38)
		for s: float in [0.00125, w - 0.00125]:
			k.box(Vector3(0.0025, h, d - 0.004), t * Kit.put(s, h * 0.5, -d * 0.5 - 0.002), P.m(k, &"linen", c), 0.0)
		k.box(Vector3(w, h, 0.004), t * Kit.put(w * 0.5, h * 0.5, -0.002), P.m(k, &"linen", c), 0.001)
		k.box(Vector3(w - 0.005, h - 0.008, d - 0.008), t * Kit.put(w * 0.5, h * 0.5, -d * 0.5), P.m(k, &"paper", Color("f2e3c4")), 0.0)
		P.card(k, StringName("spine_%d" % which[i]), t * Kit.put(w * 0.5, h * 0.5, 0.0003), Vector2(w - 0.002, h - 0.002))
		# A short woven headband and a few slips marking favourite recipes.
		k.box(Vector3(w - 0.005, 0.002, 0.004), t * Kit.put(w * 0.5, h - 0.0031, -0.006), P.m(k, &"linen", c.lightened(0.3)), 0.0)
		if which[i] in [0, 3, 7]:
			k.box(Vector3(0.00065, 0.017, 0.021), t * Kit.put(w * 0.48, h + 0.002, -d * (0.38 + 0.045 * (i % 5))), P.m(k, &"paper", Color("efc779")), 0.0)
		dark.box(Vector3(w, h, d), t * Kit.put(w * 0.5, h * 0.5, -d * 0.5), P.dark(dark), 0.0)
		x += w + 0.0012


## A flat basket of wicker with an uneven rim.
static func basket(k: Kit, at: Transform3D, size: Vector3) -> void:
	P.loft(k, Vector2(size.x, size.z) - Vector2(0.03, 0.03), 0.045, [[-0.01, 0.0], [0.0, 0.006], [0.015, size.y], [0.011, size.y + 0.004], [0.005, size.y], [-0.008, 0.012], [-0.03, 0.010]], at, P.m(k, &"wicker"), 0.003, 6, true)
	var ring := []
	for q: Vector2 in Kit.round_rect(size.x + 0.004, size.z + 0.004, 0.055, 5): ring.append(Vector3(q.x, size.y + 0.002 + 0.0015 * sin(q.x * 60.0), q.y))
	ring.append(ring[0])
	k.tube(ring, 0.0065, at, P.m(k, &"wicker"), false, 0, 8)


# =====================================================================  table, chairs, stools
static func seats(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Transform3D(Basis(Vector3.UP, 0.3), TABLE)
	S.table(k, Color(0.86, 0.90, 0.98))
	_table_mesh(k, root)
	var at := Transform3D(Basis.IDENTITY, TABLE)
	P.round_solid(root, 0.46, 0.032, at * Kit.put(0, 0.729, 0), &"wood", Mats.color("oak"))
	P.round_solid(root, 0.075, 0.60, at * Kit.put(0, 0.42, 0), &"wood", Mats.color("painted_wood"))
	P.round_solid(root, 0.20, 0.07, at * Kit.put(0, 0.035, 0), &"wood")
	var i := 0
	for c: Array in CHAIRS:
		k = Kit.new()
		k.frame = Kit.put(c[0], 0, c[1], c[2])
		S.chair(k, &"oak", Color(0.74, 0.76, 0.80))
		if i == 0: KitchenCloth.cushion(k, Kit.put(0, 0.450, -0.01), 0.385, Color(0.86, 0.78, 0.66))
		_chair_mesh(k, root, i)
		var t := Kit.put(c[0], 0, c[1], c[2])
		var top := 0.450 if i == 1 else 0.480
		P.solid(root, t, Vector3(-0.205, 0.414, -0.215), Vector3(0.205, top, 0.200), &"wood" if i == 1 else &"fabric", Mats.color("oak"))
		Kit.solid(root, Vector3(0.40, 0.43, 0.036), t * Kit.put(0, 0.655, 0.165, 0, 12), &"wood")
		for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: Kit.solid(root, Vector3(0.032, 0.414, 0.032), t * Kit.put(x * 0.176, 0.207, z * 0.180), &"wood")
		i += 1
	i = 0
	for c: Array in STOOLS:
		k = Kit.new()
		k.frame = Kit.put(c[0], 0, c[1], c[2])
		S.stool(k, Color(0.80, 0.83, 0.90))
		_stool_mesh(k, root, i)
		P.round_solid(root, 0.170, 0.035, Kit.put(c[0], 0.7025, c[1]), &"wood", Mats.color("oak"))
		for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: Kit.solid(root, Vector3(0.022, 0.66, 0.022), Kit.put(c[0], 0, c[1], c[2]) * Kit.put(x * 0.150, 0.34, z * 0.150), &"metal")
		i += 1


## Keep the open spaces below the seats. Only the larger turnings and rails
## need to interrupt the light, even when the lamps are close to the table.
static func _table_mesh(k: Kit, root: Node3D) -> void:
	var dark := Kit.new()
	dark.frame = k.frame
	var ink := P.dark(dark)
	dark.lathe([[0, 0.692], [0.178, 0.692], [0.178, 0.713], [0.372, 0.713], [0.372, 0.669],
			[0.394, 0.669], [0.394, 0.713], [0.459, 0.713], [0.459, 0.745], [0, 0.745]], Kit.HERE, ink, 0.0, 32)
	dark.lathe([[0, 0.123], [0.084, 0.123], [0.089, 0.182], [0.060, 0.225], [0.042, 0.283],
			[0.04, 0.407], [0.052, 0.47], [0.072, 0.503], [0.072, 0.538], [0.05, 0.579],
			[0.05, 0.665], [0.08, 0.693]], Kit.HERE, ink, 0.0, 12)
	for i in 4:
		dark.box(Vector3(0.055, 0.02, 0.20), Kit.put(0, 0, 0, i * 90 + 45) * Kit.put(0, 0.703, 0.275), ink, 0.0)
	for i in 3:
		var foot := Kit.put(0, 0, 0, 30 + i * 120)
		dark.extrude([[0.065, 0.187], [0.104, 0.181], [0.159, 0.145], [0.222, 0.09], [0.27, 0.062], [0.344, 0.052],
				[0.354, 0.022], [0.236, 0.029], [0.164, 0.069], [0.113, 0.107], [0.065, 0.131]],
				0.055, foot * Kit.put(0, 0, 0, -90), ink, 0.002)
		dark.box(Vector3(0.025, 0.021, 0.025), foot * Kit.put(0, 0.0105, 0.334), ink, 0.0)
	_storage_mesh(k, dark, root, "Table")


static func _chair_mesh(k: Kit, root: Node3D, i: int) -> void:
	var dark := Kit.new()
	dark.frame = k.frame
	var ink := P.dark(dark)
	dark.extrude([[-0.18, -0.225], [0.18, -0.225], [0.215, -0.18], [0.205, 0.116], [0.17, 0.184],
			[0.1, 0.212], [-0.1, 0.212], [-0.17, 0.184], [-0.205, 0.116], [-0.215, -0.18]],
			0.036, Kit.put(0, 0.432, 0, 0, 90), ink, 0.004)
	if i == 0: dark.box(Vector3(0.36, 0.038, 0.29), Vector3(0, 0.469, -0.05), ink, 0.0)
	var back := Kit.put(0, 0.442, 0.121, 0, 12)
	for s: float in [-1, 1]:
		for z: float in [-1, 1]:
			dark.tube([Vector3(s * 0.197, 0, z * 0.205), Vector3(s * 0.174, 0.18, z * 0.176),
					Vector3(s * 0.143, 0.417, z * 0.138)], [0.012, 0.015, 0.018], Kit.HERE, ink, false, 0, 6)
		dark.box(Vector3(0.048, 0.017, 0.333), Vector3(s * 0.144, 0.4055, 0), ink, 0.0)
		dark.tube([Vector3(s * 0.174, 0.18, -0.176), Vector3(s * 0.174, 0.18, 0.176)], 0.01, Kit.HERE, ink, false, 0, 5)
		dark.tube([Vector3(s * 0.185, 0.004, 0), Vector3(s * 0.178, 0.429, 0)], 0.016, back, ink, false, 0, 6)
	dark.tube([Vector3(-0.174, 0.18, 0), Vector3(0.174, 0.18, 0)], 0.01, Kit.HERE, ink, false, 0, 5)
	for j in 6:
		var x := (j - 2.5) * 0.049
		dark.tube([Vector3(x, 0.005, 0), Vector3(x * 0.88, 0.403, -0.002)], 0.007, back, ink, false, 0, 5)
	dark.box(Vector3(0.352, 0.038, 0.018), back * Kit.put(0, 0.412, 0), ink, 0.0)
	_storage_mesh(k, dark, root, "Chair%d" % i)


static func _stool_mesh(k: Kit, root: Node3D, i: int) -> void:
	var dark := Kit.new()
	dark.frame = k.frame
	var ink := P.dark(dark)
	dark.lathe([[0, 0.685], [0.169, 0.685], [0.169, 0.718], [0, 0.718]], Kit.HERE, ink, 0.0, 24)
	for x: float in [-1, 1]:
		for z: float in [-1, 1]:
			dark.tube([Vector3(x * 0.178, 0, z * 0.178), Vector3(x * 0.14, 0.15, z * 0.14), Vector3(x * 0.125, 0.24, z * 0.125),
					Vector3(x * 0.105, 0.687, z * 0.105)], [0.011, 0.009, 0.009, 0.009], Kit.HERE, ink, false, 0, 5)
	for spec: Vector3 in [Vector3(0.177, 0.24, 0.0075), Vector3(0.151, 0.65, 0.006)]:
		var r := spec.x
		dark.lathe([[r, -spec.z], [r + spec.z, 0], [r, spec.z], [r - spec.z, 0], [r, -spec.z]], Vector3(0, spec.y, 0), ink, 0.0, 24)
	_storage_mesh(k, dark, root, "Stool%d" % i)


# =====================================================================  open shelf
## Oak boards in a frame of black steel. A cat climbs it like a ladder.
static func shelf(root: Node3D) -> void:
	var f := SHELF
	var k := Kit.new()
	k.frame = f
	var hw := 0.40
	var d := 0.32
	var dark := Kit.new()
	dark.frame = f
	var ink := P.dark(dark)
	var metal := P.m(k, &"black_metal")
	for x: float in [-hw, hw]:
		for z: float in [0.012, d - 0.010]:
			var post := Vector3(x, 0.90, z)
			k.box(Vector3(0.016, 1.80, 0.016), post, metal, 0.002)
			dark.box(Vector3(0.016, 1.80, 0.016), post, ink, 0.0)
			k.box(Vector3(0.022, 0.014, 0.022), Vector3(x, 0.007, z), metal, 0.002)
		for y: float in [0.06, 1.792]:
			k.box(Vector3(0.015, 0.016, d - 0.022), Vector3(x, y, 0.161), metal, 0.002)
			dark.box(Vector3(0.015, 0.016, d - 0.022), Vector3(x, y, 0.161), ink, 0.0)
	var brace := [Vector3(-hw, 0.10, 0.010), Vector3(hw, 1.60, 0.010)]
	k.tube(brace, 0.004, Kit.HERE, metal, false, 0, 8)
	dark.tube(brace, 0.004, Kit.HERE, ink, false, 0, 4)
	for y: float in BOARDS:
		var plank := Vector3(hw * 2.0 - 0.018, 0.026, d - 0.004)
		var centre := Vector3(0, y - 0.013, d * 0.5)
		k.box(plank, centre, P.oak(k), 0.003)
		dark.box(plank, centre, ink, 0.0)
		# Steel cleats bear on the underside. Nothing projects above the climbing surface.
		for s: float in [-1, 1]:
			var support := Vector3(s * (hw - 0.014), y - 0.031, 0.16)
			k.box(Vector3(0.03, 0.01, 0.308), support, P.m(k, &"black_metal"), 0.0)
			dark.box(Vector3(0.03, 0.01, 0.308), support, ink, 0.0)
			k.box(Vector3(0.035, 0.017, 0.003), Vector3(s * (hw - 0.009), y - 0.0275, 0.3185), metal, 0.0008)
			k.lathe([[0.004, 0], [0.004, 0.0012], [0.003, 0.002], [0, 0.002]], Kit.put(s * hw, y - 0.027, 0.3198, 0, 90), P.brass(k), 0.0, 8)
		P.solid(root, f, Vector3(-hw, y - 0.026, 0.0), Vector3(hw, y, d), &"wood", Mats.color("oak"))
	for x: float in [-hw, hw]: P.solid(root, f, Vector3(x - 0.008, 0.0, 0.0), Vector3(x + 0.008, 1.80, 0.02), &"metal")
	_pantry_basket(k, dark)
	_pantry_pot(k, dark)
	books(k, dark, Kit.put(-0.385, BOARDS[2], 0.27), [9, 1, 4, 7, 0, 3, 5, 2, 8, 6], 3)
	k.frame = f * Kit.put(0.24, BOARDS[3], 0.15, 174)
	S.radio(k)
	dark.frame = k.frame
	dark.box(Vector3(0.265, 0.139, 0.098), Vector3(0, 0.0825, 0), ink, 0.0)
	for x: float in [-0.105, 0.105]:
		dark.box(Vector3(0.022, 0.013, 0.061), Vector3(x, 0.0065, 0), ink, 0.0)
	var strap := func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(-0.076, 0.076, u), 0.154 + 0.016 * sin(PI * u), (v - 0.5) * 0.016)
	dark.sheet(4, 1, strap, Kit.HERE, ink, Vector2(0.16, 0.016), 0.002)
	k.frame = f
	dark.frame = f
	_carafe(k, dark)
	_storage_mesh(k, dark, root, "OpenShelf")
	P.solid(root, f, Vector3(0.115, BOARDS[3], 0.08), Vector3(0.375, BOARDS[3] + 0.17, 0.22), &"wood")
	P.solid(root, f, Vector3(-0.38, BOARDS[2], 0.10), Vector3(-0.04, BOARDS[2] + 0.23, 0.27), &"paper")
	P.solid(root, f, Vector3(-0.36, BOARDS[0], 0.05), Vector3(-0.02, BOARDS[0] + 0.15, 0.29), &"plant")
	P.solid(root, f, Vector3(0.09, BOARDS[0], 0.06), Vector3(0.31, BOARDS[0] + 0.18, 0.28), &"metal")


static func _pantry_basket(k: Kit, dark: Kit) -> void:
	var at := Kit.put(-0.19, BOARDS[0], 0.17)
	basket(k, at, Vector3(0.34, 0.17, 0.25))
	# The liner rises under the middle of the heap so a few bulbs show above the rim.
	P.loft(k, Vector2(0.28, 0.185), 0.04, [[-0.005, 0.01], [0, 0.117], [0.007, 0.127], [-0.022, 0.136], [-0.038, 0.157]], at, P.m(k, &"wicker", Color("ad7958")), 0.0, 4, true)
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in 15:
		var c := Color("e4ac62").lerp(Color("8c3538"), r.randf())
		var x := (i % 5 - 2) * 0.058 + r.randf_range(-0.002, 0.002) + (0.009 if i >= 5 and i < 10 else -0.003)
		var z := (i / 5 - 1) * 0.062 + r.randf_range(-0.004, 0.004)
		var inset := minf(0.118 - absf(x), 0.0705 - absf(z))
		var y := 0.162 + 0.021 * clampf(inset / 0.016, 0.0, 1.0)
		var bulb := at * Kit.put(x, y, z, r.randf_range(-165, 165), r.randf_range(-30, 30), r.randf_range(-24, 24))
		var h := 0.020 + 0.003 * sin(2.1 * i)
		k.lathe([[0, -0.029], [0.021, -0.02], [0.028, -0.005], [0.027, 0.008], [0.021, h], [0.01, h + 0.006], [0.004, h + 0.012]], bulb, P.m(k, &"paper", c), 0.0, 12)
		var neck := Vector3(0, h + 0.008, 0)
		var tip := Vector3(0.008 * cos(i * 2.2), h + 0.021 + 0.005 * sin(i), 0.003)
		k.tube([neck, Vector3(0, h + 0.015, 0), tip], [0.006, 0.003, 0.0006], bulb, P.m(k, &"paper", Color("c49154")), false, 0, 5)
		k.tube([neck, tip + Vector3(-0.006, -0.003, -0.006)], [0.004, 0.0004], bulb, P.m(k, &"paper", Color("deb177")), false, 0, 4)
		if i >= 10 or (i >= 6 and i <= 8):
			dark.lathe([[0.027, 0.168], [0.019, y + h], [0, y + h + 0.014]], at * Kit.put(x, 0, z), P.dark(dark), 0.0, 6)
	dark.box(Vector3(0.307, 0.17, 0.225), at * Kit.put(0, 0.085, 0), P.dark(dark), 0.0)


static func _pantry_pot(k: Kit, dark: Kit) -> void:
	var at := Kit.put(0.20, BOARDS[0], 0.17)
	var red := Color("aa4230")
	var body := [[0, 0.002], [0.094, 0.002], [0.102, 0], [0.109, 0], [0.115, 0.003], [0.119, 0.008], [0.12, 0.016], [0.12, 0.145], [0.123, 0.148]]
	k.lathe(body, at, P.m(k, &"gloss", red), 0.0, 40)
	k.lathe([[0.123, 0.148], [0.125, 0.149], [0.125, 0.151], [0.122, 0.153], [0.12, 0.154]], at, P.m(k, &"black_metal"), 0.0, 40)
	var lid := [[0.12, 0.153], [0.126, 0.154], [0.126, 0.157], [0.122, 0.161], [0.11, 0.164],
			[0.104, 0.169], [0.088, 0.176], [0.061, 0.183], [0.04, 0.186], [0.038, 0.188], [0, 0.188]]
	k.lathe(lid, at, P.m(k, &"gloss", red), 0.0, 40)
	k.lathe([[0.018, 0.187], [0.018, 0.19], [0.01, 0.191], [0.009, 0.196], [0.018, 0.20], [0.019, 0.205], [0.016, 0.21], [0, 0.212]], at, P.brass(k), 0.0, 18)
	var ink := P.dark(dark)
	dark.lathe([[0, 0], [0.112, 0], [0.12, 0.01], [0.12, 0.16], [0.06, 0.183], [0, 0.188]], at, ink, 0.0, 16)
	dark.box(Vector3(0.027, 0.025, 0.027), at * Kit.put(0, 0.1995, 0), ink, 0.0)
	for s: float in [-1, 1]:
		var ear := [Vector3(s * 0.11, 0.114, -0.036), Vector3(s * 0.144, 0.119, -0.034), Vector3(s * 0.154, 0.122, -0.021),
				Vector3(s * 0.154, 0.122, 0.021), Vector3(s * 0.144, 0.119, 0.034), Vector3(s * 0.11, 0.114, 0.036)]
		k.tube(ear, 0.008, at, P.m(k, &"gloss", red), false, 0, 8)
		dark.tube(ear, 0.008, at, ink, false, 0, 4)
		for z: float in [-0.036, 0.036]:
			k.lathe([[0.014, 0.107], [0.013, 0.118], [0.009, 0.121], [0, 0.121]], at * Kit.put(0, 0.114, z, 0, 0, -90 * s), P.m(k, &"gloss", red), 0.0, 10)


static func _carafe(k: Kit, dark: Kit) -> void:
	var at := Kit.put(-0.30, BOARDS[3], 0.15)
	var clay := Color("f0ead6")
	var blue := Color("608486")
	var body := [[0, 0.004], [0.04, 0.004], [0.042, 0], [0.049, 0], [0.051, 0.003], [0.05, 0.007],
			[0.057, 0.014], [0.066, 0.025], [0.073, 0.042], [0.076, 0.061], [0.076, 0.077], [0.074, 0.091],
			[0.068, 0.108], [0.056, 0.134], [0.051, 0.147]]
	k.lathe(body, at, P.m(k, &"glazed_ceramic", clay), 0.0, 40)
	k.lathe([[0.051, 0.147], [0.0493, 0.153]], at, P.m(k, &"glazed_ceramic", blue), 0.0, 40)
	k.lathe([[0.0493, 0.153], [0.048, 0.159], [0.046, 0.172], [0.046, 0.185]], at, P.m(k, &"glazed_ceramic", clay), 0.0, 40)
	k.lathe([[0.042, 0.185], [0.043, 0.16], [0.049, 0.14], [0.065, 0.104], [0.071, 0.075], [0.068, 0.048], [0.051, 0.018], [0, 0.01]], at, P.m(k, &"glazed_ceramic", clay), 0.0, 40)
	# Pull one side of the rolled rim into the pour spout.
	var lip := [Vector2(0.046, 0.185), Vector2(0.049, 0.20), Vector2(0.055, 0.212), Vector2(0.055, 0.215),
			Vector2(0.053, 0.216), Vector2(0.051, 0.214), Vector2(0.045, 0.201), Vector2(0.042, 0.185)]
	var pour := func(u: float, v: float) -> Vector3:
		var p: Vector2 = lip[roundi(v * (lip.size() - 1))]
		var a := TAU * u
		var pull := pow(maxf(-cos(a), 0.0), 18.0) * smoothstep(0.185, 0.216, p.y)
		return Vector3(p.x * cos(a) - 0.014 * pull, p.y + 0.004 * pull, p.x * sin(a))
	k.sheet(40, lip.size() - 1, pour, at, P.m(k, &"glazed_ceramic", blue), Vector2(0.32, 0.064))
	var handle := [Vector3(0.043, 0.178, 0), Vector3(0.091, 0.19, 0), Vector3(0.11, 0.15, 0), Vector3(0.095, 0.096, 0), Vector3(0.07, 0.076, 0)]
	k.tube(handle, [0.01, 0.009, 0.0085, 0.0085, 0.012], at, P.m(k, &"glazed_ceramic", clay), true, 0, 10)
	dark.lathe([[0, 0], [0.05, 0], [0.075, 0.05], [0.075, 0.087], [0.049, 0.15], [0.046, 0.185], [0.054, 0.216], [0.05, 0.216], [0.04, 0.18], [0, 0.04]], at, P.dark(dark), 0.0, 12)
	dark.tube(handle, 0.009, at, P.dark(dark), false, 0, 5)


# =====================================================================  the corner of the cat, the trash can
static func cat_corner(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(-5.33, 0, -1.28, 183)
	P.loft(k, Vector2(0.56, 0.36), 0.05, [[0.0, 0.0], [0.0, 0.007], [-0.006, 0.010], [-0.012, 0.006], [-0.05, 0.005]], P.HERE, P.m(k, &"rubber", Color(0.36, 0.45, 0.47)), 0.002, 6, true)
	k.build(root, "CatMat", P.HERE, false)
	Kit.solid(root, Vector3(0.56, 0.006, 0.36), Kit.put(-5.33, 0.003, -1.28, 3), &"plastic")
	for i in 2:
		var at: Vector3 = [BOWL_FOOD, BOWL_WATER][i]
		var r: float = [0.076, 0.086][i]
		var n := Node3D.new()
		n.name = ["FoodBowl", "WaterBowl"][i]
		n.transform = Transform3D(Basis(Vector3.UP, 2.9 + i), at)
		n.add_to_group(["food_bowl", "water_bowl"][i])
		root.add_child(n)
		k = Kit.new()
		k.lathe([[0.0, 0.003], [r - 0.012, 0.003], [r - 0.010, 0.0], [r - 0.002, 0.001], [r + 0.004, 0.050], [r + 0.001, 0.054], [r - 0.003, 0.051], [r - 0.012, 0.014], [r - 0.022, 0.008], [0.0, 0.008]], P.HERE, P.m(k, &"glazed_ceramic", Color(0.95, 0.94, 0.90) if i == 0 else Color(0.62, 0.74, 0.77)), 0.002, 44)
		if i == 0:
			for w in 3: P.label(k, &"bowl", r + 0.0024, 0.036, Vector3(0, 0.009, 0), w * 120.0, w * 120.0 + 120.0)
		k.build(n, "Bowl")
		k = Kit.new()
		if i == 0: _kibble(k, r - 0.014)
		else: k.lathe([[0.0, 0.040], [r - 0.0055, 0.040]], P.HERE, P.m(k, &"glass"), 0.0, 40)
		k.build(n, ["Food", "Water"][i], P.HERE, false)              # the needs module scales or hides it
		P.round_solid(root, r, 0.030, Kit.put(at.x, at.y + 0.015, at.z), &"ceramic")


static func _kibble(k: Kit, r: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	k.lathe([[0.0, 0.012], [r, 0.014], [r * 0.95, 0.024], [r * 0.5, 0.032], [0.0, 0.034]], P.HERE, P.m(k, &"cork", Color(0.55, 0.36, 0.24)), 0.0, 20)
	for i in 95:
		var a := i * 2.39996
		var q := sqrt(i / 95.0) * r * 0.97
		var y := lerpf(0.036, 0.025, pow(q / r, 2.0)) + rng.randf_range(-0.002, 0.004)
		k.sphere(Vector3(0.0058, 0.0030, 0.0050) * rng.randf_range(0.85, 1.15), Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * 6.0, rng.randf_range(-0.9, 0.9))), Vector3(cos(a) * q, y, sin(a) * q)),
			P.m(k, &"cork", Color(0.62, 0.40, 0.26).lerp(Color(0.42, 0.24, 0.15), rng.randf())), 8)


static func trash(root: Node3D) -> void:
	var enamel := Color(0.93, 0.90, 0.83)
	var f := TRASH * Kit.put(0, 0, 0, 180)                          # the small objects look to -z
	var k := Kit.new()
	k.frame = f
	S.trash_body(k, enamel)
	k.lathe([[0.139, 0.50], [0.1395, 0.602], [0.150, 0.565], [0.1475, 0.520]], P.HERE, P.m(k, &"plastic", Color(0.80, 0.82, 0.82)), 0.002, 28)      # the bag hangs over the rim
	P.build(k, root, "TrashCan")
	P.round_solid(root, 0.142, 0.60, f * Kit.put(0, 0.30, 0), &"metal", Mats.color("gloss", enamel))
	var l := Leaf.hinge(root, "TrashLid", f * Kit.put(0, 0.602, 0.145), Vector3.RIGHT, 95.0, 0.5)
	k = Kit.new()
	S.trash_lid(k, enamel)
	P._looks(l, k)
	l.solid(Vector3(0.27, 0.022, 0.27), Vector3(0, 0.011, -0.145), &"metal")
	l.handle = Vector3(0, 0.012, -0.285)
	l.sound = &"trash"
	l.falls = 9.0
	l.add_to_group("trash_lid")


# =====================================================================  on the counters
static func counters(root: Node3D) -> void:
	var k := Kit.new()
	# Only the opaque silhouettes enter RoomShadows. The stone, open sink and tap
	# belong to NorthRun, and the working toaster keeps its own shadow.
	var dark := Kit.new()
	var ink := P.dark(dark)
	var on := func(x: float, z: float, yaw: float, y := P.TOP) -> void:
		k.frame = P.NORTH * Kit.put(x, y, z, 180.0 + yaw)
		dark.frame = k.frame
	var hold := func(what: StringName, surf: StringName, gi: Variant = null) -> void:
		var s: Vector3 = S.SIZE[what]
		Kit.solid(root, s, k.frame * Vector3(0, s.y * 0.5, 0), surf, gi)
	on.call(-2.86, 0.235, 3.0)
	S.coffee_machine(k)
	_coffee_shadow(dark, ink)
	hold.call(&"coffee_machine", &"metal", Color(0.45, 0.45, 0.45))
	on.call(-2.545, 0.150, -8.0)
	S.knife_block(k)
	dark.box(Vector3(0.108, 0.014, 0.166), Vector3(0, 0.007, 0), ink, 0.0)
	var lean := Kit.put(0, 0.014, -0.037, 0, 20)
	dark.box(Vector3(0.102, 0.12, 0.103), lean * Kit.put(0, 0.071, 0), ink, 0.0)
	for i in 5:
		var h := 0.081 + float(i % 3) * 0.01
		dark.box(Vector3(0.014, h, 0.013), lean * Kit.put((i - 2) * 0.019, 0.131 + h * 0.5, (i % 2) * 0.02 - 0.012), ink, 0.0)
	hold.call(&"knife_block", &"wood")
	Toaster.place(root, P.NORTH * Kit.put(-2.33, P.TOP, 0.425, 180.0), Color(0.66, 0.74, 0.70))          # in front of the wall cupboards: what it throws goes up beside them
	# The case shakes and the lever slides. Each keeps a single caster on its own moving mesh.
	for part: MeshInstance3D in root.get_node("Toaster").find_children("*", "MeshInstance3D", true, false):
		RoomShadows._one_shadow(part)
	on.call(-3.53, 0.255, -2.0)
	S.dish_rack(k)
	_rack_shadow(dark, ink)
	Kit.solid(root, Vector3(0.42, 0.10, 0.32), k.frame * Vector3(0, 0.05, 0), &"metal")
	on.call(-3.20, 0.058, 2.0)
	S.boards(k)
	var large := Kit.put(0, 0.00113, -0.027, 0, 7)
	dark.box(Vector3(0.292, 0.316, 0.02), large * Kit.put(0, 0.158, 0), ink, 0.0)
	dark.box(Vector3(0.16, 0.021, 0.02), large * Kit.put(0, 0.3265, 0), ink, 0.0)
	dark.box(Vector3(0.055, 0.049, 0.02), large * Kit.put(0, 0.3615, 0), ink, 0.0)
	for x: float in [-0.019, 0.019]:
		dark.box(Vector3(0.018, 0.02, 0.02), large * Kit.put(x, 0.396, 0), ink, 0.0)
	dark.box(Vector3(0.04, 0.012, 0.02), large * Kit.put(0, 0.412, 0), ink, 0.0)
	dark.box(Vector3(0.216, 0.284, 0.017), large * Kit.put(0.031, 0.13875, -0.022, 0, 1), ink, 0.0)
	Kit.solid(root, Vector3(0.28, 0.40, 0.04), k.frame * Vector3(0, 0.20, 0.0), &"wood")
	on.call(-3.150, 0.225, 20.0)
	S.paper_roll(k)
	dark.lathe([[0, 0], [0.061, 0], [0.061, 0.286], [0.019, 0.286], [0.019, 0.01], [0, 0.01]], Kit.HERE, ink, 0.0, 14)
	dark.lathe([[0.005, 0], [0.005, 0.292], [0.009, 0.3], [0, 0.31]], Kit.HERE, ink, 0.0, 6)
	# The rims must clear the projecting trim under the window sill.
	on.call(-3.885, 0.056, 12.0)
	S.soap(k)
	# Leave the clear glass above the soap open to the light.
	dark.lathe([[0, 0.007], [0.035, 0.007], [0.035, 0.088], [0, 0.088]], Kit.HERE, ink, 0.0, 10)
	dark.box(Vector3(0.05, 0.062, 0.002), Vector3(0, 0.077, -0.034), ink, 0.0)
	dark.lathe([[0, 0.155], [0.013, 0.155], [0.013, 0.167], [0.004, 0.167], [0.004, 0.186], [0, 0.186]], Kit.HERE, ink, 0.0, 8)
	dark.box(Vector3(0.021, 0.01, 0.05), Vector3(0, 0.187, -0.019), ink, 0.0)
	on.call(-4.505, 0.057, -20.0)
	S.brush_cup(k)
	dark.lathe([[0, 0], [0.028, 0], [0.038, 0.009], [0.039, 0.105], [0.036, 0.105], [0.035, 0.01], [0, 0.01]], Kit.HERE, ink, 0.0, 10)
	var brush := S.brush_pose()
	dark.box(Vector3(0.01, 0.16, 0.01), brush * Kit.put(0, 0.105, 0), ink, 0.0)
	dark.lathe([[0, 0], [0.022, 0], [0.022, 0.038], [0, 0.038]], brush * Kit.put(0, 0.188, -0.026, 0, 90), ink, 0.0, 8)
	on.call(-6.36, 0.235, 30.0)
	S.crock(k, Color(0.90, 0.86, 0.76))
	dark.lathe([[0, 0], [0.048, 0], [0.061, 0.008], [0.064, 0.148], [0.058, 0.148], [0.056, 0.012], [0, 0.012]], Kit.HERE, ink, 0.0, 12)
	for i in 2:
		var spoon := Kit.put(-0.018 + i * 0.028, 0.065, 0, -18 + i * 51, -5 + i * 12, 5 - i * 12)
		dark.box(Vector3(0.009, 0.18, 0.009), spoon * Kit.put(0, 0.11, 0), ink, 0.0)
		dark.box(Vector3(0.028, 0.054, 0.007), spoon * Kit.put(0, 0.229 - i * 0.02, 0), ink, 0.0)
	var spatula := Kit.put(-0.017, 0.062, 0.012, 24, 7, 6)
	dark.box(Vector3(0.008, 0.18, 0.008), spatula * Kit.put(0, 0.11, 0), ink, 0.0)
	dark.box(Vector3(0.032, 0.081, 0.004), spatula * Kit.put(0, 0.24, 0), ink, 0.0)
	dark.box(Vector3(0.012, 0.16, 0.012), Kit.put(0.023, 0.066, -0.01, -25, -7, -4) * Kit.put(0, 0.095, 0), ink, 0.0)
	hold.call(&"crock", &"ceramic")
	on.call(-6.20, 0.110, 0.0)
	S.oil_bottle(k)
	dark.lathe([[0, 0.006], [0.03, 0.008], [0.03, 0.165], [0, 0.165]], Kit.HERE, ink, 0.0, 10)
	dark.box(Vector3(0.016, 0.026, 0.016), Vector3(0, 0.257, 0), ink, 0.0)
	on.call(-6.105, 0.150, 40.0)
	S.mill(k, Color(0.55, 0.36, 0.22))
	dark.lathe([[0, 0], [0.026, 0], [0.024, 0.06], [0.014, 0.11], [0.027, 0.16], [0.023, 0.184], [0, 0.195]], Kit.HERE, ink, 0.0, 9)
	k.frame = KitchenMachines.STOVE * Kit.put(0.145, KitchenMachines.GRATE, 0.170, 145)
	S.kettle(k, Color(0.30, 0.42, 0.43))
	dark.frame = k.frame
	_kettle_shadow(dark, ink)
	hold.call(&"kettle", &"metal")
	k.frame = P.NORTH
	dark.frame = k.frame
	_appliance_cords(k, dark, ink)
	k.lod_edge = 0.0016
	k.build(root, "OnTheCounter", Kit.HERE, false)
	var b: Kit.Buf = dark._bufs[ink]
	P._shadow(root, "OnTheCounterShadow", b.v, PackedInt32Array(Array(b.tri.to_byte_array().to_float32_array())))
	_bread_box(root)
	_high_things(root)


static func _coffee_shadow(k: Kit, ink: Material) -> void:
	# Keep the open bay between the drip tray and the group head.
	for x: float in [-0.104, 0.104]:
		for z: float in [-0.114, 0.114]:
			k.box(Vector3(0.022, 0.012, 0.022), Vector3(x, 0.006, z), ink, 0.0)
	k.box(Vector3(0.262, 0.018, 0.275), Vector3(0, 0.021, 0.02), ink, 0.0)
	k.box(Vector3(0.256, 0.226, 0.102), Vector3(0, 0.143, 0.098), ink, 0.0)
	k.box(Vector3(0.262, 0.052, 0.244), Vector3(0, 0.282, 0.025), ink, 0.0)
	k.box(Vector3(0.228, 0.018, 0.156), Vector3(0, 0.039, -0.052), ink, 0.0)
	k.lathe([[0, 0], [0.034, 0], [0.038, 0.048], [0, 0.048]], Vector3(-0.025, 0.208, -0.058), ink, 0.0, 10)
	k.lathe([[0.009, 0], [0.012, 0.068], [0, 0.07]], Kit.put(-0.025, 0.221, -0.086, 0, -101), ink, 0.0, 6)
	k.tube([Vector3(0.093, 0.256, -0.051), Vector3(0.108, 0.215, -0.119), Vector3(0.108, 0.115, -0.119), Vector3(0.098, 0.095, -0.122)], 0.004, Kit.HERE, ink, false, 0, 4)


static func _rack_shadow(k: Kit, ink: Material) -> void:
	k.box(Vector3(0.413, 0.01, 0.313), Vector3(0, 0.0155, 0), ink, 0.0)
	for x: float in [-0.187, 0.187]:
		for z: float in [-0.137, 0.137]:
			k.box(Vector3(0.014, 0.011, 0.014), Vector3(x, 0.0055, z), ink, 0.0)
	for z: float in [-0.111, -0.085, 0.015, 0.105]:
		k.tube([Vector3(-0.198, 0.0285, z), Vector3(0.198, 0.0285, z)], 0.002, Kit.HERE, ink, false, 0, 4)
	# Open rack rails and five thin, separately tilted dishes admit the window light.
	for y: float in [0.0285, 0.07]:
		k.tube([Vector3(-0.198, y, -0.148), Vector3(0.198, y, -0.148), Vector3(0.198, y, 0.148), Vector3(-0.198, y, 0.148), Vector3(-0.198, y, -0.148)], 0.002, Kit.HERE, ink, false, 0, 4)
	for i in 5:
		var lean: float = [79.0, 82.0, 80.5, 77.0, 81.0][i]
		var a := deg_to_rad(lean)
		var y := 0.0305 + 0.115 * sin(a) - 0.018 * cos(a)
		var plate := Kit.put(-0.142 + i * 0.0545, y, 0.012 + 0.006 * (i % 2), 0, 0, lean)
		var stop := plate.origin.x + ((0.095 - y) * cos(a) + 0.0018) / sin(a)
		k.tube([Vector3(0, 0.026, -0.065), Vector3(0, 0.095, -0.065), Vector3(0, 0.095, 0.065), Vector3(0, 0.026, 0.065)], 0.0018, Vector3(stop, 0, plate.origin.z), ink, false, 0, 4)
		k.lathe([[0, 0.002], [0.07, 0.005], [0.115, 0.017], [0.114, 0.02], [0.07, 0.009], [0, 0.008]], plate, ink, 0.0, 16)
	k.lathe([[0, 0], [0.049, 0], [0.042, 0.03], [0.022, 0.051], [0, 0.051]], Vector3(0.144, 0.0305, 0.065), ink, 0.0, 10)
	k.lathe([[0, 0], [0.024, 0], [0.024, 0.062], [0, 0.062]], Vector3(0.151, 0.0305, -0.098), ink, 0.0, 8)
	for i in 3:
		k.box(Vector3(0.009, 0.034, 0.003), Kit.put(0.151 + 0.017 * (i - 1), 0.109, -0.108, 0, -4, 4 - i * 4), ink, 0.0)


static func _kettle_shadow(k: Kit, ink: Material) -> void:
	k.lathe([[0, 0], [0.066, 0], [0.08, 0.012], [0.085, 0.05], [0.077, 0.095], [0.061, 0.12], [0.04, 0.14], [0.025, 0.152], [0, 0.153]], Vector3(0.02, 0, 0), ink, 0.0, 16)
	k.lathe([[0.009, 0], [0.014, 0.013], [0, 0.02]], Vector3(0.02, 0.152, 0), ink, 0.0, 7)
	k.tube([Vector3(-0.05, 0.068, 0), Vector3(-0.076, 0.082, 0), Vector3(-0.093, 0.104, 0)], [0.021, 0.014, 0.011], Kit.HERE, ink, false, 0, 7)
	var arch := []
	for i in 9:
		var a := PI * i / 8.0
		arch.append(Vector3(0.02, 0.104 + 0.115 * sin(a), 0.073 * cos(a)))
	k.tube(arch, [0.006, 0.005, 0.005, 0.01, 0.011, 0.01, 0.005, 0.005, 0.006], Kit.HERE, ink, false, 0, 5)


## Recessed duplex sockets, occupied lower receptacles and ribbed cord grips.
static func _outlet(k: Kit, x: float) -> void:
	var ivory := Color("f5efe4")
	var plate := Transform3D(P.OUT.basis, Vector3(x, 1.105, 0.012))
	k.slab(Vector3(0.072, 0.006, 0.117), 0.005, plate, P.m(k, &"gloss", ivory), 0.0025)
	for y: float in [1.085, 1.125]:
		k.extrude(Kit.round_rect(0.037, 0.033, 0.012, 5), 0.001, Vector3(x, y, 0.015), P.dark(k), 0.0002)
		k.extrude(Kit.round_rect(0.0355, 0.0315, 0.011, 5), 0.003, Vector3(x, y, 0.0165), P.m(k, &"gloss", ivory), 0.0008)
	for s: float in [-1, 1]:
		k.box(Vector3(0.002, 0.007 - s * 0.0007, 0.0004), Vector3(x + s * 0.00635, 1.1285, 0.01805), P.dark(k), 0.0)
	k.extrude([[-0.0025, -0.002], [0.0025, -0.002], [0.0025, 0.0006], [0.0016, 0.002], [0, 0.0026], [-0.0016, 0.002], [-0.0025, 0.0006]], 0.0005, Vector3(x, 1.117, 0.018), P.dark(k), 0.0)
	k.cylinder(0.0027, 0.001, Kit.put(x, 1.105, 0.0149, 0, 90), P.m(k, &"brushed_metal"), 0.00025)
	k.box(Vector3(0.0042, 0.00065, 0.0003), Kit.put(x, 1.105, 0.01595, 0, 0, -28), P.dark(k), 0.0)
	k.extrude(Kit.round_rect(0.03, 0.031, 0.009, 4), 0.021, Vector3(x, 1.085, 0.028), P.dark(k), 0.003)
	for i in 3:
		k.box(Vector3(0.015, 0.0013, 0.001), Vector3(x, 1.081 + i * 0.003, 0.0387), P.m(k, &"rubber", Color(0.067, 0.066, 0.062)), 0.0004)
	var boot := Kit.put(x, 1.071, 0.03, 0, 180)
	k.lathe([[0.006, 0], [0.006, 0.005], [0.0049, 0.006], [0.0044, 0.013], [0.0033, 0.015]], boot, P.dark(k), 0.0, 10)
	for i in 3:
		var y := 0.006 + i * 0.0027
		k.lathe([[0.0048, y], [0.0054, y + 0.0007], [0.0045, y + 0.0015]], boot, P.dark(k), 0.0, 10)


static func _appliance_cords(k: Kit, dark: Kit, ink: Material) -> void:
	# The espresso cord enters the rear upright, the toaster cord its fixed plinth.
	# Keep the laid lengths on the stone without spline dips at the bends.
	for i in 2:
		var x := -2.70 if i == 0 else -2.42
		_outlet(k, x)
		dark.box(Vector3(0.028, 0.031, 0.023), Vector3(x, 1.085, 0.027), ink, 0.0)
		var path := [Vector3(x, 1.07, 0.03), Vector3(x, 1.05, 0.03)]
		var gland := Kit.put(-2.86, P.TOP, 0.235, 183) * Kit.put(-0.052, 0.042, 0.148, 0, 90)
		if i == 0:
			path.append_array([Vector3(-2.703, 0.986, 0.038), Vector3(-2.708, 0.961, 0.04), Vector3(-2.72, 0.942, 0.04),
					Vector3(-2.735, 0.929, 0.039), Vector3(-2.75, 0.9232, 0.038), Vector3(-2.768, 0.9232, 0.037),
					Vector3(-2.789, 0.929, 0.036), Vector3(-2.805, 0.944, 0.039), Vector3(-2.814, 0.957, 0.048), Vector3(-2.817, 0.962, 0.061)])
		else:
			gland = Kit.put(-2.31, P.TOP + 0.0195, 0.343, 0, -90)
			path.append_array([Vector3(-2.415, 0.989, 0.044), Vector3(-2.406, 0.961, 0.05), Vector3(-2.392, 0.942, 0.062),
					Vector3(-2.374, 0.929, 0.077), Vector3(-2.355, 0.9232, 0.092), Vector3(-2.315, 0.9232, 0.119),
					Vector3(-2.291, 0.9232, 0.143), Vector3(-2.277, 0.9232, 0.169), Vector3(-2.275, 0.9232, 0.195),
					Vector3(-2.282, 0.9232, 0.224), Vector3(-2.299, 0.9232, 0.262), Vector3(-2.307, 0.929, 0.291), Vector3(-2.31, 0.9395, 0.317)])
		path.append(gland * Vector3(0, 0.007, 0))
		k.lathe([[0.008, 0], [0.008, 0.004], [0.005, 0.007], [0.0045, 0.012], [0.003, 0.013]], gland, P.dark(k), 0.0, 12)
		# Round each bend inside the control polygon, preserving both plug ends.
		var curve := [path[0]]
		for j in range(1, path.size() - 1):
			var p: Vector3 = path[j]
			curve.append(p.lerp(path[j - 1], 0.25))
			curve.append(p.lerp(path[j + 1], 0.25))
		curve.append(path[-1])
		k.tube(curve, 0.0032, Kit.HERE, P.dark(k), false, 0, 8)
		dark.tube(path, 0.003, Kit.HERE, ink, false, 0, 4)


## A bread box with a rounded lid that turns up.
static func _bread_box(root: Node3D) -> void:
	var f := P.NORTH * Kit.put(-1.905, P.TOP, 0.045)
	var w := 0.375
	var d := 0.250
	var h := 0.185
	var paint := P.CREAM
	var k := Kit.new()
	k.frame = f
	P.board(k, Vector3(-w * 0.5, 0.008, 0.0), Vector3(w * 0.5, 0.020, d), P.oak(k), 0.003)
	P.board(k, Vector3(-w * 0.5 + 0.006, 0.020, 0.0), Vector3(w * 0.5 - 0.006, h, 0.010), P.m(k, &"gloss", paint), 0.002)
	var side := [Vector2(0, 0.020), Vector2(d - 0.010, 0.020), Vector2(d - 0.004, 0.070)]
	for i in 8: side.append(Vector2(0.085, 0.082) + Vector2.from_angle(i / 7.0 * PI * 0.5) * Vector2(d - 0.092, h - 0.084))
	side.append(Vector2(0, h - 0.002))
	for s: float in [-1.0, 1.0]: k.extrude(side, 0.007, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(s * (w * 0.5 - 0.0035), 0, 0)), P.m(k, &"gloss", paint), 0.002)
	for x: float in [-1.0, 1.0]: for z: float in [0.03, d - 0.03]: k.cylinder(0.010, 0.009, Vector3(x * (w * 0.5 - 0.03), 0, z), P.dark(k), 0.001)
	k.sphere(Vector3(0.060, 0.044, 0.105), Vector3(-0.03, 0.062, 0.12), P.m(k, &"cork", Color(0.78, 0.55, 0.36)), 20)      # half a loaf
	P.build(k, root, "BreadBox")
	P.solid(root, f, Vector3(-w * 0.5, 0.0, 0.0), Vector3(w * 0.5, 0.020, d), &"wood")
	P.solid(root, f, Vector3(-w * 0.5, 0.0, 0.0), Vector3(w * 0.5, h, 0.012), &"metal")
	for s: float in [-1.0, 1.0]: P.solid(root, f, Vector3(minf(s * w * 0.5, s * (w * 0.5 - 0.01)), 0.0, 0.0), Vector3(maxf(s * w * 0.5, s * (w * 0.5 - 0.01)), h - 0.02, d - 0.02), &"metal")
	# the lid turns around the middle of its curve
	var l := Leaf.hinge(root, "BreadLid", f * Kit.put(0, 0.082, 0.085), Vector3.RIGHT, -88.0, 0.5)
	k = Kit.new()
	var iw := w - 0.018
	k.sheet(1, 14, func(u: float, v: float) -> Vector3:
		var a := lerpf(PI * 0.5, 0.0, clampf(v / 0.80, 0.0, 1.0))
		var drop := maxf(v - 0.80, 0.0) / 0.20 * 0.058
		return Vector3((u - 0.5) * iw, sin(a) * (h - 0.085) - drop, cos(a) * (d - 0.093)), P.HERE, P.m(k, &"gloss", paint), Vector2(iw, 0.3), 0.003)
	P.knob(k, Vector3(0, -0.030, d - 0.0935))
	P._looks(l, k)
	l.solid(Vector3(iw, 0.012, 0.10), Vector3(0, h - 0.090, 0.03), &"metal")
	l.solid(Vector3(iw, 0.12, 0.012), Vector3(0, 0.0, d - 0.097), &"metal")
	l.handle = Vector3(0, -0.03, d - 0.07)
	l.falls = 5.0


## On top of the wall cupboards, where only a cat goes: a basket, an old pot, dust, and room to sit. The plant hangs down beside the window.
static func _high_things(root: Node3D) -> void:
	var k := Kit.new()
	var shade := Kit.new()
	k.frame = P.NORTH
	shade.frame = P.NORTH
	var y := KitchenCabinets.HIGH
	_linen_basket(k, shade, Kit.put(-2.02, y, 0.165, 4))
	_enamel_pail(k, shade, Kit.put(-6.36, y, 0.24))
	KitchenPlants.pothos(k, Kit.put(-5.90, y, 0.120), 5, shade)
	_storage_mesh(k, shade, root, "OnTheCupboards")
	P.solid(root, P.NORTH, Vector3(-2.20, y, 0.04), Vector3(-1.84, y + 0.19, 0.29), &"wood")
	P.solid(root, P.NORTH, Vector3(-6.47, y, 0.13), Vector3(-6.25, y + 0.20, 0.35), &"metal")
	P.solid(root, P.NORTH, Vector3(-5.98, y, 0.04), Vector3(-5.82, y + 0.15, 0.20), &"ceramic")


## Rolled blue rim, a raised foot and a bail folded down against the belly.
static func _enamel_pail(k: Kit, shade: Kit, at: Transform3D) -> void:
	var navy := Color("29466c")
	k.lathe([[0, 0.005], [0.087, 0.005], [0.089, 0.001], [0.094, 0.001], [0.097, 0.006],
			[0.097, 0.011], [0.095, 0.014], [0.096, 0.02], [0.109, 0.148], [0.111, 0.16],
			[0.111, 0.19], [0.114, 0.201], [0.114, 0.205], [0.109, 0.205], [0.107, 0.191],
			[0.107, 0.16], [0.105, 0.148], [0.092, 0.023], [0.088, 0.012], [0, 0.012]],
			at, P.m(k, &"gloss", Color("efebda")), 0.0015, 40)
	k.lathe([[0.111, 0.199], [0.117, 0.20], [0.120, 0.203], [0.120, 0.207], [0.117, 0.210],
			[0.11, 0.21], [0.107, 0.207], [0.107, 0.204], [0.110, 0.201]], at, P.m(k, &"gloss", navy), 0.0012, 40)
	for a: Vector2 in [Vector2(0.160, 0.165), Vector2(0.1685, 0.170)]:
		k.lathe([[0.1114, a.x], [0.1114, a.y]], at, P.m(k, &"gloss", navy), 0.0, 40)
	k.lathe([[0.093, 0.0], [0.0975, 0.003], [0.0975, 0.009], [0.096, 0.010]], at, P.m(k, &"gloss", navy), 0.001, 40)
	# The wire clears the rim of the cupboard and rests with its wood grip on the pot.
	for side: float in [-1, 1]:
		var pivot := at * Kit.put(side * 0.109, 0.182, 0, 0, 0, -90 * side)
		k.lathe([[0.015, -0.001], [0.015, 0.003], [0.012, 0.006], [0.006, 0.006], [0.006, 0.013], [0, 0.013]], pivot, P.m(k, &"gloss", navy), 0.0008, 16)
		var points := [Vector3(0.116 * side, 0.182, -0.005), Vector3(0.124 * side, 0.182, -0.005),
			Vector3(0.126 * side, 0.181, 0.001), Vector3(0.123 * side, 0.152, 0.045),
			Vector3(0.114 * side, 0.125, 0.082), Vector3(0.09 * side, 0.105, 0.107),
			Vector3(0.066 * side, 0.099, 0.119), Vector3(0.041 * side, 0.099, 0.119)]
		k.tube(points, 0.0025, at, P.m(k, &"brushed_metal"), true, 1, 7)
		k.cylinder(0.0095, 0.005, at * Kit.put(side * 0.042, 0.099, 0.119, 0, 0, -90 * side), P.m(k, &"brushed_metal"), 0.0007)
	k.lathe([[0, -0.043], [0.009, -0.043], [0.011, -0.038], [0.009, -0.035], [0.013, -0.018],
			[0.0135, 0], [0.013, 0.018], [0.009, 0.035], [0.011, 0.038], [0.009, 0.043], [0, 0.043]],
			at * Kit.put(0, 0.099, 0.119, 0, 0, 90), P.m(k, &"oak", Color("cc9564")), 0.0013, 14)
	shade.lathe([[0, 0.005], [0.094, 0.005], [0.114, 0.205], [0.107, 0.206], [0.091, 0.012], [0, 0.012]], at, P.dark(shade), 0.0, 14)

## A tea towel folded over the cane rim. The stripes share the fold's cross
## section so they stay woven into the cloth even when seen edge on.
static func _linen_basket(k: Kit, shade: Kit, at: Transform3D) -> void:
	basket(k, at, Vector3(0.36, 0.19, 0.25))
	var flax := Color("eadcc4")
	var blue := Color("416179")
	# Paired lashings around the lip and a darker reinforcing band near the foot.
	P.loft(k, Vector2(0.33, 0.22), 0.045, [[0.0008, 0.017], [0.0024, 0.019], [0.0028, 0.024], [0.0014, 0.025]], at, P.m(k, &"wicker", Color("bc9369")), 0.0005, 5)
	for side: float in [-1, 1]:
		for x: float in [-0.114, 0.114]:
			for strip in 3:
				var path := []
				var px := x + (strip - 1) * 0.004
				var centre := 0.192 + 0.0015 * sin(px * 60.0)
				for i in 10:
					var a := i * TAU / 9
					path.append(Vector3(px, centre + 0.007 * cos(a), side * (0.127 + 0.007 * sin(a))))
				k.tube(path, 0.0017, at, P.m(k, &"oak", Color("dba970")), false, 0, 5)
	var fold := [Vector2(0.072, 0.057), Vector2(0.089, 0.126), Vector2(0.105, 0.173), Vector2(0.11, 0.194),
		Vector2(0.115, 0.201), Vector2(0.123, 0.204), Vector2(0.131, 0.204), Vector2(0.138, 0.199),
		Vector2(0.140, 0.19), Vector2(0.139, 0.168), Vector2(0.137, 0.136), Vector2(0.136, 0.105), Vector2(0.137, 0.102)]
	var cloth := func(u: float, v: float) -> Vector3:
		var p: Vector2 = fold[roundi(v * (fold.size() - 1))]
		var wave := sin(19.0 * u + v * 2.5) * 0.0035 + cos(39.0 * u - v * 7.0) * 0.0018
		var drape := smoothstep(0.6, 1.0, v)
		return Vector3((u - 0.5) * 0.164 + 0.016 * drape, p.y + wave * 0.28 + drape * (0.018 * (u - 0.5) + 0.004 * sin(PI * u)), p.x + wave * (0.25 + drape))
	var bands := [0, 4, 5, 6, 8, 32, 34, 35, 36, 40]
	for i in bands.size() - 1:
		var start := float(bands[i]) / 40.0
		var columns := int(bands[i + 1]) - int(bands[i])
		var part := func(u: float, v: float) -> Vector3: return cloth.call(start + u * columns / 40.0, v)
		k.sheet(columns, fold.size() - 1, part, at, P.m(k, &"linen", blue if i % 2 else flax), Vector2(0.164 * columns / 40.0, 0.298), 0.0018)
	var hem := []
	for i in 41: hem.append(cloth.call(i / 40.0, 1.0))
	k.tube(hem, 0.0016, at, P.m(k, &"linen", flax), false, 1, 5)
	var ink := P.dark(shade)
	P.loft(shade, Vector2(0.33, 0.22), 0.045, [[0, 0.002], [0.015, 0.193], [0.006, 0.193], [-0.01, 0.012]], at, ink, 0.0, 2, true)
	shade.box(Vector3(0.163, 0.089, 0.024), at * Kit.put(0.008, 0.157, 0.125), ink, 0.0)


# =====================================================================  on the walls and in the windows
static func walls(root: Node3D) -> void:
	var k := Kit.new()
	KitchenCloth.blind(k, P.NORTH * Kit.put(-4.20, 2.180, -0.062), 1.955, 0.13, 3)
	KitchenCloth.blind(k, P.WEST * Kit.put(-0.745, 2.130, -0.062), 1.155, 0.02, 2)          # pulled up, so the moon reaches the tiles and the stone in the corner
	# a black board above the trash can
	k.frame = KitchenMachines.FRIDGE * Kit.put(0.585, 1.515, -0.030, 0, 0, 0.8)
	P.card(k, &"chalk", Vector3(0, 0, 0.012))
	k.trim([[0.0, 0.0], [0.0, 0.014], [0.004, 0.019], [0.022, 0.019], [0.026, 0.013], [0.026, 0.0]], _ring(0.170, 0.240), Vector3.BACK, P.oak(k), true, 0.002)
	k.box(Vector3(0.20, 0.010, 0.030), Vector3(0.02, -0.262, 0.022), P.oak(k), 0.002)
	k.rod(Vector3(-0.03, -0.252, 0.024), Vector3(0.02, -0.252, 0.027), 0.0045, P.m(k, &"plastic", Color(0.95, 0.95, 0.92)), 1)
	P.build(k, root, "OnTheWalls")
	KitchenCloth.runner(root, Kit.put(-4.18, 0, -4.03, -1.4))


## Corners of a rectangle, listed so that the outside lies on the right hand of the walk.
static func _ring(x: float, y: float) -> Array: return [Vector3(-x, -y, 0), Vector3(x, -y, 0), Vector3(x, y, 0), Vector3(-x, y, 0)]


## Crumbs, dust and three lost pieces of cat food: under the table, at the toaster, along the skirting, around the bowls.
static func crumbs(root: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var places := []
	var put := func(c: Vector3, spread: Vector2, n: int, size: float) -> void:
		for i in n:
			var q := Vector3(c.x + r.randfn(0.0, spread.x), c.y, c.z + r.randfn(0.0, spread.y))
			places.append(Transform3D(Basis.from_euler(Vector3(r.randf() * 6.0, r.randf() * 6.0, 0)).scaled(Vector3.ONE * size * r.randf_range(0.4, 1.3)), q))
	put.call(Vector3(-2.27, P.TOP + 0.001, -4.60), Vector2(0.10, 0.045), 46, 0.0028)
	put.call(TABLE + Vector3(0.16, 0.7462, 0.16), Vector2(0.09, 0.09), 40, 0.0026)
	put.call(TABLE + Vector3(0.10, 0.001, 0.40), Vector2(0.20, 0.17), 46, 0.0034)
	put.call(Vector3(-2.35, 0.001, -4.33), Vector2(0.30, 0.03), 34, 0.0032)
	put.call(Vector3(-4.35, BAR_TOP + 0.001, -1.12), Vector2(0.15, 0.06), 18, 0.0024)
	put.call(Vector3(-6.02, 0.001, -4.02), Vector2(0.03, 0.22), 22, 0.0034)
	var k := Kit.new()
	k.sphere(Vector3(1.0, 0.62, 0.8), P.HERE, P.m(k, &"cork", Color(0.80, 0.60, 0.38)), 6)
	Kit.spread(root, "Crumbs", k.mesh(), places, false)
	k = Kit.new()
	for i in 9:
		var q := BOWL_FOOD + Vector3(r.randf_range(-0.16, 0.13), 0.002, -r.randf_range(0.09, 0.20))
		k.sphere(Vector3(0.0058, 0.0030, 0.0050), Transform3D(Basis(Vector3.UP, r.randf() * 6.0), q), P.m(k, &"cork", Color(0.55, 0.34, 0.22)), 8)
	k.build(root, "LostFood", P.HERE, false)

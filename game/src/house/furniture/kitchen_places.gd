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
	for x: float in [-0.30, 0.26]:                       # brackets under the overhang
		var o := [Vector2(0, 0), Vector2(0.20, 0), Vector2(0.20, -0.022)]
		for i in 7: o.append(Vector2(0.032 + 0.165 * pow(1.0 - (i + 1) / 8.0, 1.0), -0.022 - 0.165 * pow((i + 1) / 8.0, 2.0)))
		o.append(Vector2(0.0, -0.215))
		k.extrude(o, 0.030, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, 1.022, 0.126)), P.white(k), 0.003)
	_bar_books(k)
	P.build(k, root, "Bar")
	var gi := Mats.color("painted_wood", P.WHITE)
	P.solid(root, f, Vector3(-0.594, BAR_TOP - 0.042, -0.1575), Vector3(0.511, BAR_TOP, 0.3575), &"wood", Mats.color("oak"))
	P.solid(root, f, Vector3(a, 0.0, -0.12), Vector3(b, 1.022, -0.086), &"wood", Mats.color("painted_wood", P.SAGE))
	P.solid(root, f, Vector3(a - 0.02, 0.0, -0.10), Vector3(a, 1.022, 0.13), &"wood", gi)
	P.solid(root, f, Vector3(b - 0.018, 0.0, -0.10), Vector3(b, 1.022, 0.13), &"wood", gi)
	P.solid(root, f, Vector3(-0.012, 0.10, -0.09), Vector3(0.006, 1.022, 0.12), &"wood")
	P.solid(root, f, Vector3(a, 0.0, -0.09), Vector3(b, 0.10, 0.126), &"wood", gi)
	for y: float in [0.415, 0.725]: P.solid(root, f, Vector3(a, y - 0.022, -0.09), Vector3(b, y, 0.126), &"wood", gi)


static func _bar_books(k: Kit) -> void:
	books(k, Kit.put(-0.485, 0.725, 0.112), [0, 5, 8, 2, 6, 1, 9], 11)
	books(k, Kit.put(0.02, 0.415, 0.112), [7, 3, 4, 9, 0, 6], 4)
	books(k, Kit.put(-0.47, 0.100, 0.112), [2, 8, 1], 7)
	# a basket with napkins, bowls, a stack of magazines
	basket(k, Kit.put(0.30, 0.725, 0.02), Vector3(0.30, 0.13, 0.18))
	for i in 3: k.lathe([[0.0, 0.0], [0.040, 0.0], [0.082, 0.050], [0.086, 0.074], [0.081, 0.074], [0.076, 0.050], [0.0, 0.007]], Vector3(-0.24, 0.415 + i * 0.022, 0.02), P.m(k, &"glazed_ceramic", [Color(0.93, 0.86, 0.70), Color(0.62, 0.70, 0.62), Color(0.80, 0.50, 0.36)][i]), 0.002, 28)
	var c := [Color(0.75, 0.30, 0.24), Color(0.30, 0.42, 0.50), Color(0.88, 0.84, 0.72), Color(0.42, 0.52, 0.38), Color(0.85, 0.68, 0.32)]
	for i in 9: k.box(Vector3(0.21, 0.0055, 0.17), Kit.put(0.25 + 0.006 * sin(i * 3.0), 0.103 + i * 0.0062, 0.02, sin(i * 5.0) * 4.0), P.m(k, &"paper", c[i % 5]), 0.0006)
	P.loft(k, Vector2(0.17, 0.14), 0.02, [[-0.006, 0.0], [0.0, 0.004], [0.003, 0.105], [0.0, 0.107], [-0.004, 0.103], [-0.008, 0.006]], Vector3(-0.20, 0.100, 0.02), P.m(k, &"glazed_ceramic", Color(0.58, 0.66, 0.68)), 0.002, 4, true)


## Cook books side by side. at: lower left corner of the row at the front. The last one leans.
static func books(k: Kit, at: Transform3D, which: Array, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var x := 0.0
	for i in which.size():
		var w := r.randf_range(0.022, 0.036)
		var h := r.randf_range(0.205, 0.262)
		var d := r.randf_range(0.150, 0.185)
		var t := at * Kit.put(x, 0, r.randf_range(-0.014, 0.0))
		if i == which.size() - 1: t = t * Kit.put(0.004 + h * 0.22, 0, 0, 0, 0, 13.0)
		var c := SPINES[which[i]].lerp(Color(0.42, 0.38, 0.34), 0.38)
		for s: float in [0.0, w - 0.0025]: k.box(Vector3(0.0025, h, d), t * Vector3(s + 0.00125, h * 0.5, -d * 0.5), P.m(k, &"linen", c), 0.0006)
		k.box(Vector3(w, h, 0.003), t * Vector3(w * 0.5, h * 0.5, -0.0015), P.m(k, &"linen", c), 0.001)
		k.box(Vector3(w - 0.005, h - 0.008, d - 0.008), t * Vector3(w * 0.5, h * 0.5, -d * 0.5), P.m(k, &"paper", Color(0.95, 0.91, 0.82)), 0.0)
		P.card(k, StringName("spine_%d" % which[i]), t * Kit.put(w * 0.5, h * 0.5, 0.0003), Vector2(w - 0.002, h - 0.002))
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
	P.build(k, root, "Table")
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
		P.build(k, root, "Chair%d" % i)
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
		P.build(k, root, "Stool%d" % i)
		P.round_solid(root, 0.170, 0.035, Kit.put(c[0], 0.7025, c[1]), &"wood", Mats.color("oak"))
		for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: Kit.solid(root, Vector3(0.022, 0.66, 0.022), Kit.put(c[0], 0, c[1], c[2]) * Kit.put(x * 0.150, 0.34, z * 0.150), &"metal")
		i += 1


# =====================================================================  open shelf
## Oak boards in a frame of black steel. A cat climbs it like a ladder.
static func shelf(root: Node3D) -> void:
	var f := SHELF
	var k := Kit.new()
	k.frame = f
	var hw := 0.40
	var d := 0.32
	for x: float in [-hw, hw]:
		for z: float in [0.012, d - 0.010]: P.board(k, Vector3(x - 0.008, 0.0, z - 0.008), Vector3(x + 0.008, 1.80, z + 0.008), P.m(k, &"black_metal"), 0.002)
		for y: float in [0.06, 1.792]: P.board(k, Vector3(x - 0.0075, y - 0.008, 0.012), Vector3(x + 0.0075, y + 0.008, d - 0.010), P.m(k, &"black_metal"), 0.002)
	k.rod(Vector3(-hw, 0.10, 0.010), Vector3(hw, 1.60, 0.010), 0.004, P.m(k, &"black_metal"), 0)
	for y: float in BOARDS:
		k.box(Vector3(hw * 2.0 - 0.018, 0.026, d - 0.004), Vector3(0, y - 0.013, d * 0.5), P.oak(k), 0.003)
		P.solid(root, f, Vector3(-hw, y - 0.026, 0.0), Vector3(hw, y, d), &"wood", Mats.color("oak"))
	for x: float in [-hw, hw]: P.solid(root, f, Vector3(x - 0.008, 0.0, 0.0), Vector3(x + 0.008, 1.80, 0.02), &"metal")
	# below: a crate with bottles, a basket with onions. Above: books, the radio, a big jug
	basket(k, Kit.put(-0.19, BOARDS[0], 0.17), Vector3(0.34, 0.17, 0.25))
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in 15:
		var c := Color(0.66, 0.38, 0.16).lerp(Color(0.56, 0.20, 0.22), r.randf() * 0.8)
		var q := Vector3(-0.30 + (i % 5) * 0.055 + r.randf_range(-0.01, 0.01), BOARDS[0] + 0.13 + 0.030 * (i / 10), 0.10 + (i / 5 % 2) * 0.075 + r.randf_range(-0.01, 0.01))
		k.lathe([[0.0, -0.028], [0.016, -0.026], [0.031, -0.008], [0.031, 0.008], [0.016, 0.026], [0.005, 0.034], [0.003, 0.046], [0.0, 0.047]], Transform3D(Basis.from_euler(Vector3(r.randf_range(-1.2, 1.2), r.randf() * 6.0, r.randf_range(-1.2, 1.2))), q), P.m(k, &"gloss", c), 0.004, 14)
	k.lathe([[0.0, 0.0], [0.115, 0.0], [0.120, 0.008], [0.120, 0.150], [0.126, 0.153], [0.123, 0.160], [0.075, 0.180], [0.0, 0.188]], Vector3(0.20, BOARDS[0], 0.17), P.m(k, &"gloss", Color(0.62, 0.20, 0.13)), 0.004, 36)
	k.sphere(Vector3(0.019, 0.014, 0.019), Vector3(0.20, BOARDS[0] + 0.198, 0.17), P.brass(k), 14)
	for s: float in [-1.0, 1.0]: k.tube([Vector3(0.20 + s * 0.118, BOARDS[0] + 0.118, 0.135), Vector3(0.20 + s * 0.154, BOARDS[0] + 0.120, 0.17), Vector3(0.20 + s * 0.118, BOARDS[0] + 0.118, 0.205)], 0.008, P.HERE, P.m(k, &"gloss", Color(0.62, 0.20, 0.13)), true, 0, 8)
	books(k, Kit.put(-0.385, BOARDS[2], 0.27), [9, 1, 4, 7, 0, 3, 5, 2, 8, 6], 3)
	k.frame = f * Kit.put(0.24, BOARDS[3], 0.15, 174)
	S.radio(k)
	k.frame = f
	k.lathe([[0.0, 0.0], [0.050, 0.0], [0.074, 0.050], [0.076, 0.090], [0.052, 0.150], [0.046, 0.185], [0.055, 0.215], [0.052, 0.216], [0.042, 0.185], [0.047, 0.150], [0.070, 0.090], [0.0, 0.010]], Vector3(-0.30, BOARDS[3], 0.15), P.m(k, &"glazed_ceramic", Color(0.93, 0.90, 0.82)), 0.002, 36)
	k.tube([Vector3(-0.254, BOARDS[3] + 0.185, 0.15), Vector3(-0.210, BOARDS[3] + 0.195, 0.15), Vector3(-0.190, BOARDS[3] + 0.150, 0.15), Vector3(-0.215, BOARDS[3] + 0.090, 0.15), Vector3(-0.230, BOARDS[3] + 0.080, 0.15)], [0.008, 0.009, 0.0085, 0.008, 0.007], P.HERE, P.m(k, &"glazed_ceramic", Color(0.93, 0.90, 0.82)), true, 0, 10)
	P.build(k, root, "OpenShelf")
	P.solid(root, f, Vector3(0.115, BOARDS[3], 0.08), Vector3(0.375, BOARDS[3] + 0.17, 0.22), &"wood")
	P.solid(root, f, Vector3(-0.38, BOARDS[2], 0.10), Vector3(-0.04, BOARDS[2] + 0.23, 0.27), &"paper")
	P.solid(root, f, Vector3(-0.36, BOARDS[0], 0.05), Vector3(-0.02, BOARDS[0] + 0.15, 0.29), &"plant")
	P.solid(root, f, Vector3(0.09, BOARDS[0], 0.06), Vector3(0.31, BOARDS[0] + 0.18, 0.28), &"metal")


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
	var on := func(x: float, z: float, yaw: float, y := P.TOP) -> void: k.frame = P.NORTH * Kit.put(x, y, z, 180.0 + yaw)          # the small objects look to -z, a counter needs them the other way round
	var hold := func(what: StringName, surf: StringName, gi: Variant = null) -> void:
		var s: Vector3 = S.SIZE[what]
		Kit.solid(root, s, k.frame * Vector3(0, s.y * 0.5, 0), surf, gi)
	on.call(-2.86, 0.235, 3.0)
	S.coffee_machine(k)
	hold.call(&"coffee_machine", &"metal", Color(0.45, 0.45, 0.45))
	on.call(-2.545, 0.150, -8.0)
	S.knife_block(k)
	hold.call(&"knife_block", &"wood")
	Toaster.place(root, P.NORTH * Kit.put(-2.33, P.TOP, 0.425, 180.0), Color(0.66, 0.74, 0.70))          # in front of the wall cupboards: what it throws goes up beside them
	on.call(-3.53, 0.255, -2.0)
	S.dish_rack(k)
	Kit.solid(root, Vector3(0.42, 0.10, 0.32), k.frame * Vector3(0, 0.05, 0), &"metal")
	on.call(-3.20, 0.058, 2.0)
	S.boards(k)
	Kit.solid(root, Vector3(0.28, 0.40, 0.04), k.frame * Vector3(0, 0.20, 0.0), &"wood")
	on.call(-3.150, 0.225, 20.0)
	S.paper_roll(k)
	# The rims must clear the projecting trim under the window sill.
	on.call(-3.885, 0.056, 12.0)
	S.soap(k)
	on.call(-4.505, 0.057, -20.0)
	S.brush_cup(k)
	on.call(-6.36, 0.235, 30.0)
	S.crock(k, Color(0.90, 0.86, 0.76))
	hold.call(&"crock", &"ceramic")
	on.call(-6.20, 0.110, 0.0)
	S.oil_bottle(k)
	on.call(-6.105, 0.150, 40.0)
	S.mill(k, Color(0.55, 0.36, 0.22))
	k.frame = KitchenMachines.STOVE * Kit.put(0.145, KitchenMachines.GRATE, 0.170, 145)
	S.kettle(k, Color(0.30, 0.42, 0.43))
	hold.call(&"kettle", &"metal")
	# cables on the tiles
	k.frame = P.NORTH
	for x: float in [-2.70, -2.42]:
		k.slab(Vector3(0.072, 0.006, 0.117), 0.005, Transform3D(P.OUT.basis, Vector3(x, 1.105, 0.012)), P.m(k, &"gloss", Color(0.95, 0.945, 0.92)), 0.0025)
		k.box(Vector3(0.030, 0.034, 0.024), Vector3(x, 1.085, 0.027), P.dark(k), 0.006)
	k.tube([Vector3(-2.70, 1.070, 0.030), Vector3(-2.705, 0.99, 0.050), Vector3(-2.73, 0.932, 0.045), Vector3(-2.78, 0.925, 0.070), Vector3(-2.82, 0.930, 0.10)], 0.0032, P.HERE, P.dark(k), true, 0, 6)
	k.tube([Vector3(-2.42, 1.070, 0.030), Vector3(-2.415, 0.98, 0.046), Vector3(-2.40, 0.927, 0.040), Vector3(-2.36, 0.924, 0.075), Vector3(-2.32, 0.928, 0.13)], 0.0032, P.HERE, P.dark(k), true, 0, 6)
	P.build(k, root, "OnTheCounter")
	_bread_box(root)
	_high_things(root)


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
	k.frame = P.NORTH
	var y := KitchenCabinets.HIGH
	basket(k, Kit.put(-2.02, y, 0.165, 4), Vector3(0.36, 0.19, 0.25))
	k.lathe([[0.0, 0.0], [0.105, 0.0], [0.112, 0.008], [0.112, 0.20], [0.119, 0.203], [0.116, 0.210], [0.108, 0.206], [0.108, 0.010], [0.0, 0.010]], Vector3(-6.36, y, 0.24), P.m(k, &"gloss", Color(0.86, 0.87, 0.84)), 0.003, 32)
	k.lathe([[0.108, 0.198], [0.1205, 0.2025], [0.1175, 0.212], [0.108, 0.208]], Vector3(-6.36, y, 0.24), P.m(k, &"gloss", Color(0.13, 0.22, 0.42)), 0.002, 32)
	KitchenPlants.pothos(k, Kit.put(-5.90, y, 0.120), 5)
	P.build(k, root, "OnTheCupboards")
	P.solid(root, P.NORTH, Vector3(-2.20, y, 0.04), Vector3(-1.84, y + 0.19, 0.29), &"wood")
	P.solid(root, P.NORTH, Vector3(-6.47, y, 0.13), Vector3(-6.25, y + 0.20, 0.35), &"metal")
	P.solid(root, P.NORTH, Vector3(-5.98, y, 0.04), Vector3(-5.82, y + 0.15, 0.20), &"ceramic")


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

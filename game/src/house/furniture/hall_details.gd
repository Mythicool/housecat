class_name HallDetails
extends RefCounted
## The low view needs woven edges, wet grit and visible hardware more than extra polygons high up.

const P := preload("res://src/house/furniture/hall_parts.gd")


static func rugs(root: Node3D) -> void:
	# The runner. The cat can surf on it, see RugSurf: it needs points every few centimetres, so that it folds, and a back.
	var k := Kit.new()
	var rust := Color("7a5143")
	var dark := Color("333f3b")
	var long := 4.58
	var strip := func(x0: float, x1: float, z0: float, z1: float, y: float, color: Color, thick: float) -> void:
		# The backing is 8 mm thick. Let it meet the floor at the fringe.
		k.sheet(maxi(roundi((x1 - x0) / 0.14), 1), maxi(roundi((z1 - z0) / 0.028), 1), func(u: float, v: float) -> Vector3:
			var z := lerpf(z0, z1, v)
			return Vector3(lerpf(x0, x1, u), y - 0.0015 * pow(absf(z) / long * 2.0, 60.0), z), Kit.HERE,
			P.m(k, &"carpet", color), Vector2(x1 - x0, z1 - z0), thick)
	for side: float in [-1.0, 1.0]:
		var cut: Array = [[0.2855, 0.2985, dark], [0.2985, 0.310, rust], [0.310, 0.346, P.CREAM], [0.346, 0.370, rust]]
		for c: Array in cut: strip.call(minf(side * c[0], side * c[1]), maxf(side * c[0], side * c[1]), -long * 0.5, long * 0.5, 0.0095, c[2], 0.008)
		strip.call(-0.310, 0.310, side * 2.23 - 0.024, side * 2.23 + 0.024, 0.0101, P.CREAM, 0.0)
		for i in 44:
			var x := -0.344 + i * 0.016
			k.tube([Vector3(x, 0.006, side * 2.286), Vector3(x + 0.003, 0.004, side * 2.315), Vector3(x + sin(i * 1.8) * 0.006, 0.002, side * (2.333 + 0.004 * sin(i)))], 0.0014, Kit.HERE, P.m(k, &"cotton", P.CREAM), false, 0, 5)
	strip.call(-0.2855, 0.2855, -long * 0.5, long * 0.5, 0.0095, rust, 0.008)
	for motif in 13:
		var z := -1.98 + motif * 0.33
		var corner: Array = [Vector3(0, 0.010, z - 0.105), Vector3(0.115, 0.010, z), Vector3(0, 0.010, z + 0.105), Vector3(-0.115, 0.010, z)]
		var pts := []
		for i in 16: pts.append((corner[i / 4] as Vector3).lerp(corner[(i / 4 + 1) % 4], (i % 4) / 4.0))
		pts.append(corner[0])
		k.tube(pts, 0.004, Kit.HERE, P.m(k, &"carpet", P.CREAM.darkened(0.13)), false, 0, 5)
		k.box(Vector3(0.035, 0.001, 0.035), Kit.put(0, 0.010, z, 45), P.m(k, &"carpet", Color("35463f")), 0.0002)
	RugSurf.lay(root, Kit.put(1.42, 0, 1.69), k, Vector2(0.37, long * 0.5), "WornRunner", Mats.color("carpet", rust))
	k = Kit.new()
	k.frame = Kit.put(1.40, 0, 4.595)
	k.slab(Vector3(0.92, 0.011, 0.53), 0.023, Vector3(0, 0.0055, 0), P.m(k, &"rubber", Color("302f2b")), 0.002)
	k.slab(Vector3(0.87, 0.004, 0.48), 0.016, Vector3(0, 0.013, 0), P.m(k, &"sisal", Color("9c8761")), 0.001)
	for i in 17:
		k.box(Vector3(0.002, 0.001, 0.39), Vector3(-0.39 + i * 0.048, 0.0155, 0), P.m(k, &"sisal", Color("6e634d")), 0.0002)
	# Snow gathers at the door-facing edge; tiny flattened lumps read as melting crumbs.
	for i in 23:
		var x := -0.35 + fmod(i * 0.137, 0.70)
		var z := 0.045 + fmod(i * 0.061, 0.17)
		var r := 0.003 + 0.002 * (i % 4)
		k.sphere(Vector3(r, 0.002 + (i % 3) * 0.001, r * 0.8), Vector3(x, 0.017, z), P.m(k, &"snow"), 8)
	for i in 12:
		k.sphere(Vector3(0.002, 0.001, 0.003), Vector3(-0.30 + fmod(i * 0.113, 0.6), 0.016, fmod(i * 0.041, 0.20)), P.m(k, &"rubber", Color("37332d")), 6)
	k.build(root, "SnowyDoorMat")
	Kit.solid(root, Vector3(0.92, 0.015, 0.53), Kit.put(1.40, 0.0075, 4.595), &"carpet", Mats.color("sisal"))


static func walls(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = P.CHEST
	var shade := HallStorage._caster(k.frame)
	for i in 3:
		var at := Kit.put(-0.43 + i * 0.43, 1.40 + (0.006 if i == 1 else 0), 0.012)
		_picture(k, at, i)
		if shade: shade.box(Vector3(0.34, 0.44, 0.052), at.translated_local(Vector3(0, 0, -0.006)), P.m(shade, &"walnut"), 0.0)
	HallStorage._finish(k, shade, root, "ThreeWinterPrints")
	# Shallow boxes follow each frame instead of filling the air between the pictures.
	for i in 3:
		P.solid(root, P.CHEST, Vector3(-0.60 + i * 0.43, 1.18, 0.006), Vector3(-0.26 + i * 0.43, 1.626, 0.035), &"wood", Mats.color("walnut"))
	k = Kit.new()
	var f := Kit.put(2.325, 0, 3.72, -90)
	k.frame = f
	shade = HallStorage._caster(f)
	# Stepped walnut back returns to the plaster behind the oak face.
	k.extrude(Kit.round_rect(0.350, 0.190, 0.018, 5), 0.023, Vector3(0, 1.46, -0.0045), P.m(k, &"walnut"), 0.003)
	k.extrude(Kit.round_rect(0.340, 0.180, 0.014, 5), 0.013, Vector3(0, 1.46, 0.012), P.m(k, &"oak"), 0.0035)
	var bead := Kit.round_rect(0.323, 0.163, 0.011, 4)
	var path := []
	for p: Vector2 in bead:
		path.append(Vector3(p.x, 1.46 + p.y, 0.0184))
	k.trim([[0.0016, -0.0004], [0.0012, 0.0005], [-0.0012, 0.0005], [-0.0016, -0.0004]], path, Vector3.BACK, P.m(k, &"walnut"), true, 0.0)
	if shade: shade.box(Vector3(0.350, 0.190, 0.035), Vector3(0, 1.46, 0.0015), P.m(shade, &"oak"), 0.0)
	for i in 4:
		var x := -0.12 + i * 0.08
		_key_hook(k, x, i)
		if shade: shade.box(Vector3(0.008, 0.021, 0.034), Vector3(x, 1.425, 0.035), P.m(shade, &"brass"), 0.0)
	for x: float in [-0.148, 0.148]:
		_key_screw(k, x, 1.523, 0.0185, x * 210)
	HallStorage._finish(k, shade, root, "KeyBoard")
	P.solid(root, f, Vector3(-0.175, 1.365, 0), Vector3(0.175, 1.555, 0.019), &"wood", Mats.color("oak"))


static func _key_screw(k: Kit, x: float, y: float, z: float, roll: float) -> void:
	k.sphere(Vector3(0.0031, 0.0031, 0.0012), Vector3(x, y, z), P.m(k, &"brass"), 10)
	k.box(Vector3(0.0048, 0.00065, 0.00045), Kit.put(x, y, z + 0.00105, 0, 0, roll), P.m(k, &"black_metal"), 0.0)


# Numbered enamel inserts sit inside brass bezels. The keys remain loose in the bowl.
const KEY_NUMBERS := [
	[[-4, 3], [0, 7], [0, -7]],
	[[-4, 4], [-2, 7], [2, 7], [4, 4], [3, 1], [-4, -6], [-4, -7], [4, -7]],
	[[-4, 7], [4, 7], [-1, 1], [2, 1], [4, -1], [4, -4], [1, -7], [-2, -7], [-4, -5]],
	[[2, -7], [2, 7], [-5, -2], [5, -2]],
]


static func _key_hook(k: Kit, x: float, index: int) -> void:
	k.extrude(Kit.round_rect(0.061, 0.031, 0.005, 3), 0.0035, Vector3(x, 1.490, 0.020), P.m(k, &"brass"), 0.0008)
	k.extrude(Kit.round_rect(0.045, 0.024, 0.003, 3), 0.001, Vector3(x, 1.490, 0.0218), P.m(k, &"glazed_ceramic", P.CREAM), 0.0003)
	var ink := []
	for p: Array in KEY_NUMBERS[index]:
		ink.append(Vector3(x + p[0] * 0.001, 1.490 + p[1] * 0.001, 0.02235))
	k.tube(ink, 0.00105, Kit.HERE, P.m(k, &"black_metal"), false, 1, 6)
	if index == 0:
		k.tube([Vector3(x - 0.004, 1.483, 0.02235), Vector3(x + 0.004, 1.483, 0.02235)], 0.00105, Kit.HERE, P.m(k, &"black_metal"), false, 1, 6)
	for side: float in [-1.0, 1.0]:
		k.sphere(Vector3(0.00155, 0.00155, 0.0008), Vector3(x + side * 0.026, 1.490, 0.0217), P.m(k, &"brass"), 8)
	k.extrude(Kit.round_rect(0.023, 0.046, 0.011, 5), 0.004, Vector3(x, 1.433, 0.020), P.m(k, &"brass"), 0.001)
	_key_screw(k, x, 1.448, 0.022, 19 + 38 * index)
	_key_screw(k, x, 1.418, 0.022, 73 - 26 * index)
	k.tube([Vector3(x, 1.433, 0.021), Vector3(x, 1.430, 0.029), Vector3(x, 1.415, 0.038),
			Vector3(x, 1.412, 0.048), Vector3(x, 1.419, 0.055), Vector3(x, 1.432, 0.057)],
			[0.007, 0.0046, 0.0038, 0.0035, 0.003, 0.003], Kit.HERE, P.m(k, &"brass"), true, 0, 9)
	k.sphere(0.0053, Vector3(x, 1.433, 0.057), P.m(k, &"brass"), 10)


const SNOW := Color("f3ead5")
const SHADE := Color("aec5c3")
const FIR := Color("284743")
const INK := Color("233539")
const RED := Color("ae5140")


static func _picture(k: Kit, f: Transform3D, index: int) -> void:
	var wall := k.frame
	k.frame = wall * f
	# Mitred walnut returns all the way to the plaster. A stepped inner lip
	# holds the bevel-cut mount in front of the raised paper silhouettes.
	var frame := [Vector3(0.15, -0.20, 0), Vector3(0.15, 0.20, 0),
			Vector3(-0.15, 0.20, 0), Vector3(-0.15, -0.20, 0)]
	k.trim([[0.020, -0.032], [0.020, 0.019], [0.017, 0.023], [0.013, 0.023],
			[0.010, 0.019], [0.006, 0.018], [0.003, 0.021], [0, 0.021], [0, 0.015]],
			frame, Vector3.BACK, P.m(k, &"walnut"), true, 0.0007)
	var mount := [Vector3(0.113, -0.149, 0), Vector3(0.113, 0.149, 0),
			Vector3(-0.113, 0.149, 0), Vector3(-0.113, -0.149, 0)]
	k.trim([[0.053, 0.017], [0.004, 0.017], [0, 0.013], [0, -0.001]],
			mount, Vector3.BACK, P.m(k, &"paper", P.CREAM), true, 0.0002)
	k.trim([[0.009, 0.0172], [0.008, 0.0172]], mount, Vector3.BACK, P.m(k, &"paper", Color("aa8754")), true)
	k.box(Vector3(0.31, 0.41, 0.007), Vector3(0, 0, -0.0035), P.m(k, &"paper", Color("79999a")), 0.0)
	_village(k, index)
	k.frame = wall


## Paper patterns in millimetres, measured from the centre of the mount.
## Only the cut edges need thickness. The little pasted details are flat.
static func _cut(k: Kit, xy: Array, z: float, color: Color, at := Vector2.ZERO, scale := 1.0) -> void:
	var edge := []
	for i in range(0, xy.size(), 2):
		edge.append((at + Vector2(xy[i], xy[i + 1]) * scale) * 0.001)
	k.extrude(edge, 0.00048, Vector3(0, 0, z * 0.001), P.m(k, &"paper", color), 0.00006)


static func _patch(k: Kit, x: float, y: float, w: float, h: float, z: float, color: Color) -> void:
	var p := Vector3(x - w * 0.5, y + h * 0.5, z) * 0.001
	var right := Vector3.RIGHT * w * 0.001
	var down := Vector3.DOWN * h * 0.001
	k.quad(p, p + right, p + right + down, p + down, P.m(k, &"paper", color))


## Three views of the same winter walk. The distant ridge and the snowbank
## leave each print at the height where they enter the next.
static func _village(k: Kit, index: int) -> void:
	if index == 1:
		var moon := []
		for i in 28: moon.append(Vector2(-0.024, 0.093) + Vector2.from_angle(TAU * i / 28.0) * 0.028)
		k.extrude(moon, 0.0005, Vector3(0, 0, 0.0007), P.m(k, &"paper", Color("ffe2a4")), 0.00006)
	for i in 16:
		var x := (i * 71 + 29 * index) % 208 - 104
		var y := (i * 43 + 17 * index) % 106 + 34
		if index == 1 and Vector2(x + 24, y - 93).length() < 34: continue
		var size := 1.6 + i % 3
		_patch(k, x, y, size, size, 1.1, SNOW)
	var cloud := Vector2(-64 + 60 * index, 97 - 23 * (index % 2))
	_cut(k, [-50, 0, -36, 4, -25, 4, -10, 10, 6, 9, 17, 4, 34, 3, 52, -1], 1.5, SHADE, cloud)
	var rise := 6 if index == 1 else 0
	var ridge := [10, 32, 5, 39]
	_cut(k, [-116, -152, 116, -152, 116, ridge[index + 1] - rise, 67, 26, 44, 47 - index * 9,
			5, 23, -29, 35, -64, 16 + index * 9, -116, ridge[index] - rise], 2.1, Color("627f7b"))
	for i in 6:
		_pine(k, Vector2(-99 + i * 39, -31), 39 + (i * 19 + index * 17) % 45, 2.7, Color("46635e"))
	_cut(k, [-116, -152, 116, -152, 116, -19 - rise, 54, -10, 4, -24, -61, -28, -116, -19 - rise], 3.5, SHADE)
	match index:
		0:
			_cottage(k, Vector2(37, -54), 0.73, RED)
			_pine(k, Vector2(-27, -74), 108, 7.6, Color("375953"))
			_pine(k, Vector2(-75, -83), 177, 8.2, FIR)
		1:
			_cottage(k, Vector2(4, -58), 1.16, RED)
			_pine(k, Vector2(-75, -74), 120, 7.8, FIR)
			_pine(k, Vector2(91, -70), 80, 8.3, FIR)
		2:
			_cottage(k, Vector2(-51, -60), 0.68, Color("546963"))
			_pine(k, Vector2(26, -58), 92, 7.6, Color("375953"))
			_pine(k, Vector2(79, -77), 185, 8.2, FIR)
	var bank := [-76, -35, -56, -70]
	_cut(k, [-116, -152, 116, -152, 116, bank[index + 1] - rise, 60, -47, 5, -53, -48, -57,
			-116, bank[index] - rise], 9.0, SNOW)
	if index == 1:
		_cut(k, [-12, -53, 2, -53, 35, -81, 27, -94, -9, -115, -2, -130,
				36, -152, -46, -152, -55, -130, -40, -110, 9, -87, 11, -78], 9.7, SHADE)
		# A little grey cat sits beside the bend in the lane.
		_cut(k, [-11, 0, -13, 7, -9, 15, -4, 20, -6, 25, -5, 34, 0, 30, 6, 30,
				11, 34, 10, 24, 7, 20, 9, 3, 12, 0], 10.4, INK, Vector2(-73, -115))
		_cut(k, [-80, -112, -93, -111, -98, -103, -96, -98, -100, -96, -104, -104,
				-101, -113, -91, -117, -78, -116], 11.0, INK)
	else:
		var side := 1.0 if index == 0 else -1.0
		_cut(k, [-115, -152, 115, -152, 115, -91, 56, -103, -33, -112, -115, -82], 9.7, SHADE)
		for i in 6:
			var x := side * (13 + 19 * i)
			_patch(k, x, -108 + i * 2, 6, 32, 10.3, FIR)
			_patch(k, x, -92 + i * 2, 8, 3, 10.4, SNOW)
		_cut(k, [0, -100, 115 * side, -88, 115 * side, -93, 0, -105], 11.0, FIR)
		if index == 2:
			# The red-breasted visitor from the garden.
			_cut(k, [-65, -94, -70, -82, -67, -75, -56, -74, -46, -79, -54, -81,
					-58, -93], 11.5, RED)
			_cut(k, [-97, -86, -75, -81, -68, -72, -59, -72, -55, -77, -64, -80,
					-68, -89], 12.1, INK)


static func _pine(k: Kit, at: Vector2, height: float, z: float, color: Color) -> void:
	var scale := height * 0.01
	_cut(k, [-2, 0, 2, 0, 2, 14, 22, 12, 10, 37, 18, 35, 6, 59, 11, 57, 0, 100,
			-13, 54, -7, 57, -19, 32, -11, 35, -22, 11, -2, 14], z, color, at, scale)
	if height < 90: return
	_cut(k, [0, 100, -13, 54, -3, 66, 1, 62, 5, 68, 11, 57], z + 0.55, SNOW, at, scale)
	_cut(k, [-19, 32, -11, 35, -4, 41, 6, 38, -1, 46, -11, 44], z + 0.55, SHADE, at, scale)


static func _cottage(k: Kit, at: Vector2, scale: float, color: Color) -> void:
	_cut(k, [-39, 0, 43, 0, 43, 53, 13, 80, -11, 80, -39, 53], 4.2, color, at, scale)
	_cut(k, [16, 0, 43, 0, 43, 53, 16, 53], 4.8, color.darkened(0.30), at, scale)
	_cut(k, [-14, 80, 14, 80, 48, 51, 16, 51], 5.4, INK, at, scale)
	_cut(k, [16, 74, 16, 92, 25, 92, 25, 67], 6.0, color, at, scale)
	_cut(k, [-45, 52, -12, 85, 17, 85, 49, 54, 46, 50, 14, 78, -9, 78, -42, 47],
			6.6, SNOW, at, scale)
	_cut(k, [-16, 0, -3, 0, -3, 22, -16, 22], 5.0, FIR, at, scale)
	for xy: Vector2 in [Vector2(-28, 14), Vector2(6, 14), Vector2(-28, 39), Vector2(6, 39),
			Vector2(-11, 64), Vector2(30, 37), Vector2(30, 14)]:
		var p := at + xy * scale
		_patch(k, p.x, p.y, 11 * scale, 14 * scale, 5.7, INK)
		_patch(k, p.x, p.y, 8 * scale, 11 * scale, 6.1, Color("ffd185"))
		_patch(k, p.x, p.y, 1.4 * scale, 12 * scale, 6.5, INK)
		_patch(k, p.x, p.y - 7 * scale, 13 * scale, 2 * scale, 6.5, SNOW)


# A pair of overglaze bands and a willow motif follow the curvature of the pot.
static func _willow(k: Kit, index: int) -> void:
	var at := Kit.put(0, 0, 0, index * 45.0)
	var blue := Color("254b53")
	var jade := Color("4d8077")
	var stem := []
	for i in 10:
		var a := 0.062 * sin(i * 0.78)
		stem.append(Vector3(0.118 * sin(a), 0.077 + i * 0.027, 0.118 * cos(a)))
	k.tube(stem, [0.0025, 0.0024, 0.0023, 0.0022, 0.0020, 0.0019, 0.0018, 0.0017, 0.0016, 0.0012], at, P.m(k, &"glazed_ceramic", blue), false, 1, 6)
	for j in range(1, 9):
		var sign_x := 1.0 if j % 2 == 1 else -1.0
		var start := 0.062 * sin(j * 0.78)
		var leaf := func(u: float, v: float) -> Vector3:
			var width := 0.002 + sin(PI * v) * 0.079
			var a := start + sign_x * (0.268 * v + 0.062 * sin(PI * v)) + (1.0 - 2.0 * u) * width
			var r := 0.1185 + 0.001 * sin(PI * u) * sin(PI * v)
			return Vector3(r * sin(a), 0.077 + j * 0.027 + v * 0.056, r * cos(a))
		k.sheet(2, 7, leaf, at, P.m(k, &"glazed_ceramic", blue if (index + j) % 3 else jade), Vector2(0.02, 0.06))
	for i in 3:
		var a := 0.062 * sin(9 * 0.78) + 0.057 * (i - 1)
		var bud := Kit.put(0.118 * sin(a), 0.327 if i == 1 else 0.320, 0.118 * cos(a), rad_to_deg(a))
		k.sphere(Vector3(0.005, 0.006, 0.002), at * bud, P.m(k, &"glazed_ceramic", P.RUST), 8)


static func umbrella_stand(root: Node3D) -> void:
	var f := Kit.put(2.18, 0, 3.22)
	var k := Kit.new()
	k.frame = f
	var cream := Color("c3c5af")
	var blue := Color("254b53")
	k.lathe([[0, 0.008], [0.089, 0.008], [0.091, 0], [0.105, 0], [0.108, 0.012],
			[0.115, 0.019], [0.118, 0.033], [0.118, 0.377], [0.115, 0.391], [0.116, 0.404],
			[0.111, 0.412], [0.107, 0.401], [0.106, 0.380], [0.105, 0.044], [0.098, 0.025],
			[0, 0.025]], Kit.HERE, P.m(k, &"glazed_ceramic", cream), 0.002, 48)
	k.lathe([[0.112, 0.397], [0.121, 0.400], [0.125, 0.408], [0.122, 0.416], [0.116, 0.418],
			[0.109, 0.417], [0.105, 0.410], [0.106, 0.401], [0.110, 0.399]], Kit.HERE, P.m(k, &"glazed_ceramic", blue), 0.0015, 48)
	for y: float in [0.048, 0.362]:
		k.lathe([[0.117, y - 0.008], [0.119, y - 0.006], [0.119, y + 0.006], [0.117, y + 0.008]], Kit.HERE, P.m(k, &"glazed_ceramic", blue), 0.0, 48)
		for offset: float in [-0.012, 0.012]:
			k.lathe([[0.117, -0.002], [0.119, -0.001], [0.119, 0.001], [0.117, 0.002]], Vector3(0, y + offset, 0), P.m(k, &"glazed_ceramic", blue), 0.0, 48)
	for i in 8: _willow(k, i)
	var shade := HallStorage._caster(f)
	if shade:
		shade.lathe([[0, 0], [0.108, 0], [0.120, 0.414], [0.109, 0.414], [0.102, 0.025], [0, 0.025]], Kit.HERE, P.m(shade, &"glazed_ceramic", cream), 0.0, 16)
	HallStorage._finish(k, shade, root, "UmbrellaCrock")
	# Four hollow walls preserve the opening instead of placing an invisible lid over the stand.
	for side: float in [-1.0, 1.0]:
		P.solid(root, f, Vector3(side * 0.112 - 0.008, 0.025, -0.107), Vector3(side * 0.112 + 0.008, 0.418, 0.107), &"ceramic", Mats.color("glazed_ceramic", cream))
		P.solid(root, f, Vector3(-0.104, 0.025, side * 0.112 - 0.008), Vector3(0.104, 0.418, side * 0.112 + 0.008), &"ceramic", Mats.color("glazed_ceramic", cream))
	Kit.solid(root, Vector3(0.205, 0.025, 0.205), f * Kit.put(0, 0.0125, 0), &"ceramic", Mats.color("glazed_ceramic", cream))

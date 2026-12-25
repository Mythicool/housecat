class_name UtilityStorage
extends RefCounted
## Joinery, stored laundry and service equipment. Only fixed objects are meshed here.

const P := preload("res://src/house/furniture/utility_parts.gd")


static func worktop(root: Node3D) -> void:
	var k := Kit.new()
	var top := Vector3(-0.31, 0.88, -4.695)
	var size := Vector3(1.28, 0.04, 0.57)
	Kit.solid(root, size, top, &"wood", Mats.color(&"oak"))
	# Five oil-finished boards running the length of the appliance pair.
	for i in 5:
		var tone := 0.935 + 0.055 * sin(i * 5.4)
		var shade := Color(tone, tone * 0.978, tone * 0.916)
		k.slab(Vector3(1.28, 0.04, 0.11385), 0.003, top + Vector3(0, 0, 0.114 * (i - 2)), P.mat(k, &"oak", shade), 0.0013)
	# An eased edge, with a narrow contrasting fillet below the round-over.
	k.box(Vector3(1.276, 0.002, 0.001), Vector3(-0.31, 0.87, -4.4103), P.mat(k, &"walnut"), 0.00035)
	for x: float in [-0.89, 0.28]:
		k.box(Vector3(0.038, 0.023, 0.51), Vector3(x, 0.8485, -4.715), P.mat(k, &"oak"))
		for z: float in [-4.89, -4.496]:
			k.cylinder(0.005, 0.002, Vector3(x, 0.8981, z), P.mat(k, &"birch", Color("b88a59")), 0.0003)
	# Short nicks near the front. Leave the sorting area and landing clear.
	for mark: Vector4 in [Vector4(-0.264, -4.48, 0.021, 19), Vector4(-0.263, -4.474, 0.012, 27),
			Vector4(-0.293, -4.464, 0.018, 36), Vector4(0.145, -4.526, 0.019, -43)]:
		k.box(Vector3(mark.z, 0.00018, 0.0006), Kit.put(mark.x, 0.90004, mark.y, mark.w), P.mat(k, &"oak", Color("937e63")), 0)
	var mesh := k.build(root, "OiledWorktop")
	if Kit.keep:
		var shadow := Kit.new()
		shadow.box(size, top, Mats.of(&"oak"), 0.0)
		mesh.set_meta(&"kit", shadow)


static func shelf(root: Node3D) -> void:
	var k := Kit.new()
	var size := Vector3(1.26, 0.026, 0.26)
	var centre := Vector3(-0.31, P.SHELF - 0.013, -4.85)
	P.box(k, root, size, Transform3D(Basis.IDENTITY, centre), &"painted_wood", Color("ced8c1"))
	# Painted lip, lower bead and a pinstripe echoing the basket binding.
	k.box(Vector3(1.256, 0.017, 0.007), Vector3(-0.31, 1.563, -4.72), P.mat(k, &"painted_wood", Color("6a9187")), 0.002)
	k.box(Vector3(1.248, 0.002, 0.001), Vector3(-0.31, 1.568, -4.7164), P.mat(k, &"painted_wood", P.WHITE), 0.0004)
	var shade := Kit.new() if Kit.keep else null
	if shade: shade.box(size, centre, Mats.of(&"painted_wood"), 0)
	for x: float in [-0.80, 0.19]:
		var dark := P.mat(k, &"black_metal", Color("91afa0"))
		k.box(Vector3(0.033, 0.204, 0.012), Vector3(x, 1.452, -4.974), dark, 0.002)
		k.box(Vector3(0.030, 0.012, 0.239), Vector3(x, 1.548, -4.861), dark, 0.002)
		# A concave cast web broadens into both flanges, leaving open space below.
		var brace := []
		for i in 13:
			var a := PI * 0.5 * i / 12.0
			brace.append(Vector3(x, 1.38 + 0.165 * sin(a), -4.969 + 0.204 * (1.0 - cos(a))))
		k.tube(brace, 0.007, Kit.HERE, dark, false, 0, 9)
		var curl := []
		for i in 25:
			var a := 1.79 * PI * i / 24.0
			var r := 0.028 - 0.019 * pow(i / 24.0, 2)
			curl.append(Vector3(x, 1.518 + r * cos(a), -4.946 + r * sin(a)))
		k.tube(curl, 0.004, Kit.HERE, dark, false, 1, 7)
		k.sphere(0.0056, curl[-1], dark, 9)
		for y: float in [1.368, 1.522]:
			_screw(k, Vector3(x, y, -4.968), y * 286.0)
		if shade:
			shade.box(Vector3(0.033, 0.204, 0.012), Vector3(x, 1.452, -4.974), dark, 0)
			shade.tube([brace[0], brace[4], brace[8], brace[12]], 0.007, Kit.HERE, dark, false, 0, 5)
	var mesh := k.build(root, "ShelfAndBrackets")
	if shade: mesh.set_meta(&"kit", shade)


static func _screw(k: Kit, pos: Vector3, angle: float) -> void:
	k.lathe([[0.005, -0.001], [0.005, 0.001], [0.0038, 0.002], [0, 0.002]],
		Transform3D(P.OUT.basis, pos), P.mat(k, &"brass"), 0, 12)
	k.box(Vector3(0.006, 0.00075, 0.0003), Kit.put(pos.x, pos.y, pos.z + 0.002, 0, 0, angle), P.mat(k, &"black_metal"), 0)


# Each coil follows the same flare and corner radius as the rush body.
# This stops the strands at the corners from sticking through the rim.
static func _coil(k: Kit, h: float, offset: float, r: float, tint: Color) -> void:
	# Start on the flat so the two end rings share the same tangent.
	var path := [Vector3(0.245 + offset, h, 0)]
	for p: Vector2 in Kit.round_rect(0.49 + 2 * offset, 0.38 + 2 * offset, 0.060 + offset, 7):
		path.append(Vector3(p.x, h, p.y))
	path.append(path[0])
	k.tube(path, r, Kit.HERE, P.mat(k, &"birch", tint), false, 0, 8)


static func _binding(k: Kit) -> void:
	# A doubled rim lashed with pale cane. Even spacing along the long flats
	# as well as the curves, with the join tucked under the inner lip.
	var straw := Color("d19f72")
	_coil(k, 0.018, 0.001, 0.004, Color("89603f"))
	_coil(k, 0.026, 0.002, 0.002, straw)
	_coil(k, 0.193, 0.017, 0.0022, straw)
	_coil(k, 0.202, 0.018, 0.005, Color("3e7273"))
	_coil(k, 0.211, 0.019, 0.0022, straw)
	_coil(k, 0.219, 0.018, 0.0048, Color("a16a43"))
	_coil(k, 0.226, 0.013, 0.008, straw)
	var rope := P.mat(k, &"birch", Color("956741"))
	var corners := Kit.round_rect(0.516, 0.406, 0.073, 5)
	for i in corners.size():
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % corners.size()]
		var count := maxi(1, roundi(a.distance_to(b) / 0.022))
		var tangent := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
		var outward := Vector3.UP.cross(tangent)
		for n in count:
			var point := a.lerp(b, (n + 0.5) / count)
			var origin := Vector3(point.x, 0.226, point.y)
			var wrap := []
			for j in 9:
				var angle := -1.40 + j * 0.73
				wrap.append(origin + outward * (0.009 * cos(angle)) + Vector3.UP * (0.009 * sin(angle)) + tangent * ((j - 4) * 0.00091))
			k.tube(wrap, 0.00135, Kit.HERE, rope, false, 0, 5)


static func _grip(k: Kit, side: float) -> void:
	var x := 0.262 * side
	# The two feet slip under the coloured band. Two curved arms carry a
	# tightly wound grip, just below the 26.5 cm clearance above the counter.
	var frame := P.mat(k, &"birch", Color("966444"))
	for s: float in [-1, 1]:
		k.tube([Vector3(0.251 * side, 0.174, 0.072 * s), Vector3(x, 0.204, 0.070 * s),
			Vector3(x, 0.235, 0.065 * s), Vector3(x, 0.253, 0.052 * s),
			Vector3(x, 0.256, 0.031 * s)], 0.005, Kit.HERE, frame, true, 0, 8)
	# A pair of lashings passes over each foot and back into the weave.
	var binding := P.mat(k, &"birch", Color("c49766"))
	for s: float in [-1, 1]:
		for j in 2:
			var y := 0.185 + j * 0.0031
			var wrap := []
			for i in 9:
				var a := i * PI / 8.0
				wrap.append(Vector3((0.255 + 0.008 * sin(a)) * side, y + 0.001 * cos(a), s * 0.071 + 0.008 * cos(a)))
			k.tube(wrap, 0.0015, Kit.HERE, binding, false, 0, 5)
	var at := Kit.put(x, 0.256, -0.043) * P.OUT
	k.tint = Color("966444")
	k.lathe([[0, 0], [0.006, 0], [0.0068, 0.004], [0.006, 0.01], [0.006, 0.076],
		[0.0068, 0.082], [0.006, 0.086], [0, 0.086]], at, frame, 0.0, 12)
	var twist := []
	for i in 201:
		var angle := i * TAU / 10.0
		twist.append(Vector3(0.00625 * cos(angle), 0.006 + i * 0.00037, 0.00625 * sin(angle)))
	k.tube(twist, 0.0019, at, P.mat(k, &"birch", Color("d3a772")), false, 0, 5)


static func _basket_shade(b: Sled) -> void:
	# Sled moves separately from the room. Keep the hollow shadow with it
	# instead of casting each wrap and each thread of the towels.
	var shade := Kit.new()
	var mat := Mats.of(&"wicker")
	KitchenParts.loft(shade, Vector2(0.49, 0.38), 0.060, [[-0.012, 0], [0.019, 0.229],
		[0.004, 0.229], [-0.014, 0.060]], Kit.HERE, mat, 0.0, 3, true)
	for side: float in [-1, 1]:
		var x := side * 0.262
		shade.tube([Vector3(x, 0.222, -0.065), Vector3(x, 0.256, -0.049), Vector3(x, 0.256, 0.049),
			Vector3(x, 0.222, 0.065)], 0.006, Kit.HERE, mat, false, 0, 5)
	var mesh := shade.build(b, "BasketShadow", Kit.HERE, false)
	mesh.mesh.surface_set_material(0, null)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


static func basket(root: Node3D) -> void:
	var b := Sled.of(root, Kit.put(-0.56, P.TOP, -4.695), "laundry basket")          # it slides off the counter, too
	b.add_to_group("warm_basket")
	b.set_meta("scratch", true)
	b.set_meta("warm", true)
	# Sled.hollow mounts the moving contacts directly on the rigid body.
	b.set_meta("surf", &"wood")
	b.half = Vector2(0.245, 0.19)
	b.deck = 0.053
	b.rim = 0.225
	b.ways = [PI * 0.5, -PI * 0.5] as Array[float]
	b.words = "Curl up on the warm towels"
	b.hollow(Vector2(0.255, 0.20), 0.225)
	var k := Kit.new()
	KitchenParts.loft(k, Vector2(0.49, 0.38), 0.060, [[-0.025, 0], [-0.008, 0.003], [0, 0.012],
		[0.020, 0.225], [0.013, 0.228], [0.004, 0.226], [-0.012, 0.025], [-0.035, 0.018]],
		Kit.HERE, P.mat(k, &"wicker", Color(1.17, 1.19, 1.14)), 0.002, 7, true)
	_binding(k)
	k.slab(Vector3(0.444, 0.009, 0.334), 0.035, Vector3(0, 0.0045, 0), P.mat(k, &"birch", Color("936039")), 0.001)
	for side: float in [-1, 1]: _grip(k, side)
	# A shallow soft nest, not a basket filled to the rim, keeps the inside usable.
	k.pillow(Vector3(0.43, 0.035, 0.31), Vector3(0, 0.0355, 0), P.mat(k, &"terry", Color(0.85, 0.79, 0.66)), 0.002)
	UtilityCloth.towel(k, Kit.put(-0.10, 0.058, -0.035, -12), Vector2(0.19, 0.24), Color(0.72, 0.78, 0.73))
	UtilityCloth.towel(k, Kit.put(0.07, 0.057, 0.02, 8), Vector2(0.18, 0.23), Color(0.91, 0.87, 0.77))
	k.build(b, "WovenLaundryBasket", Kit.HERE, false)
	_basket_shade(b)
	b.solid(Vector3(0.46, 0.053, 0.35), Kit.put(0, 0.0265, 0), &"fabric", Mats.color(&"terry"))
	for sign_: float in [-1.0, 1.0]:
		b.solid(Vector3(0.018, 0.195, 0.40), Kit.put(sign_ * 0.250, 0.1275, 0), &"wood", Mats.color(&"wicker"))
		b.solid(Vector3(0.49, 0.195, 0.018), Kit.put(0, 0.1275, sign_ * 0.195), &"wood", Mats.color(&"wicker"))


# The tapered nose goes at the top, leaving the two folded feet below.
static func _board_width(y: float) -> float:
	var u := clampf((y - 0.17) / 0.39, 0.0, 1.0)
	return 0.154 - 0.041 * u * u - 0.082 * pow(u, 10.0)


static func ironing_board(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(-1.425, 0.67, -3.13, 90)
	var shape := [Vector2(-0.140, -0.56), Vector2(0.140, -0.56), Vector2(0.154, -0.546)]
	for side: float in [1, -1]:
		for i in 21:
			var y := 0.17 + (i if side > 0 else 20 - i) * 0.0195
			shape.append(Vector2(side * _board_width(y), y))
	shape.append(Vector2(-0.154, -0.546))
	var cotton := Color("a6bdb5")
	var edging := Color("577c79")
	k.extrude(shape, 0.026, Kit.HERE, P.mat(k, &"cotton", cotton), 0.006)
	# A stitched binding with a continuous join centred on the straight lower edge.
	var welt := [Vector3(0.0, -0.555, 0.010)]
	for p: Vector2 in shape:
		welt.append(Vector3(p.x * 0.97, p.y * 0.991, 0.010))
	welt.append(welt[0])
	k.tube(welt, 0.004, Kit.HERE, P.mat(k, &"cotton", edging), false, 0, 8)
	for i in 17:
		var y := -0.51 + i * 0.064
		for line in 3:
			var h := y + line * 0.006
			var width := 2.0 * (_board_width(h) - 0.011)
			k.box(Vector3(width, 0.0038 if line == 1 else 0.0012, 0.00025),
				Vector3(0, h, 0.01305), P.mat(k, &"cotton", edging if line == 1 else P.WHITE), 0.0)
	# Canvas keeper, brass snaps and a little sewn-on size tag.
	k.slab(Vector3(0.307, 0.002, 0.039), 0.004, Kit.put(0, -0.397, 0.014) * P.OUT, P.mat(k, &"linen", edging), 0.0005)
	for side: float in [-1, 1]:
		for i in 24:
			k.box(Vector3(0.006, 0.0009, 0.0005), Vector3(-0.139 + i * 0.012, -0.397 + 0.015 * side, 0.015), P.mat(k, &"cotton", P.WHITE), 0)
		k.cylinder(0.006, 0.002, Kit.put(side * 0.124, -0.397, 0.015) * P.OUT, P.mat(k, &"brass"), 0.0005)
	k.box(Vector3(0.057, 0.026, 0.001), Vector3(0, -0.397, 0.0155), P.mat(k, &"cotton", P.WHITE), 0.0004)
	var frame := k.frame
	k.frame = frame * Kit.put(0, -0.397, 0.0162) * P.OUT
	OfficeTech.stamp(k, Vector3.ZERO, "112", edging, 0.0028, &"cotton")
	k.frame = frame
	var steel := P.mat(k, &"brushed_metal")
	for side: float in [-1, 1]:
		var z := -0.044 + side * 0.011
		k.rod(Vector3(side * 0.107, -0.473, z), Vector3(-side * 0.071, 0.315, z), 0.009, steel)
		k.box(Vector3(0.051, 0.049, 0.022), Vector3(-side * 0.071, 0.315, z + 0.007), steel, 0.003)
		k.rod(Vector3(side * 0.107, -0.475, z), Vector3(side * 0.117, -0.475, -0.010), 0.010, steel)
		k.rod(Vector3(side * 0.107, -0.475, z), Vector3(side * 0.132, -0.475, z), 0.014, P.mat(k, &"rubber", P.DARK))
		k.tint = Color.WHITE
	k.cylinder(0.021, 0.052, Kit.put(0, -0.003, -0.064) * P.OUT, steel, 0.002)
	k.rod(Vector3(-0.09, 0.315, -0.037), Vector3(0.09, 0.315, -0.037), 0.011, steel)
	# Wall brackets reach the folded crossbar rather than floating at its ends.
	for x: float in [-0.045, 0.045]:
		k.box(Vector3(0.028, 0.072, 0.010), Vector3(x, 0.321, -0.109), steel)
		k.tube([Vector3(x, 0.302, -0.106), Vector3(x, 0.302, -0.042), Vector3(x, 0.308, -0.022),
			Vector3(x, 0.325, -0.022)], 0.005, Kit.HERE, steel, true, 1, 8)
	var mesh := k.build(root, "FoldedIroningBoard")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = frame
		shade.extrude(shape, 0.026, Kit.HERE, Mats.of(&"cotton"), 0)
		for side: float in [-1, 1]:
			shade.rod(Vector3(side * 0.107, -0.473, -0.044), Vector3(-side * 0.071, 0.315, -0.044), 0.009, steel)
		mesh.set_meta(&"kit", shade)
	Kit.solid(root, Vector3(0.052, 1.12, 0.32), Vector3(-1.435, 0.67, -3.13), &"fabric", Mats.color(&"cotton", P.BLUE))


# Fold the two faces around the same gusset. Leave a smooth printable panel
# in the middle and gather the paper into the narrow seal at the top.
static func _paper(side: float, u: float, v: float) -> Vector3:
	var x := 2.0 * u - 1.0
	var y := (1.0 - v) * 0.45
	var hip := smoothstep(0.032, 0.18, y) - smoothstep(0.26, 0.448, y)
	var seam := smoothstep(0.331, 0.453, y)
	var fold := smoothstep(0.65, 1.0, absf(x))
	var width := 0.119 + 0.019 * hip - 0.008 * seam
	var depth := lerpf(0.111 - 0.009 * (1 - smoothstep(0.0, 0.081, y)), 0.009, seam)
	var pinch := 0.005 * sin(9.0 * x + y * 32.0) + 0.003 * sin(17.0 * x - y * 61.0)
	depth += fold * (pinch - 0.032) * (1.0 - seam) + seam * (1.0 - seam) * 1.5 * pinch
	return Vector3(width * x, y, side * depth)


static func _food_label(k: Kit) -> void:
	var fir := Color("305950")
	var cream := Color("f6e5bc")
	var gold := Color("e8ae58")
	var rust := Color("bc5837")
	var frame := k.frame
	k.slab(Vector3(0.163, 0.001, 0.212), 0.015, Kit.put(0, 0.218, 0.111) * P.OUT, P.mat(k, &"paper", fir), 0.00025)
	for side: float in [-1, 1]:
		k.box(Vector3(0.135, 0.0015, 0.0004), Vector3(0, 0.218 + side * 0.093, 0.1116), P.mat(k, &"paper", gold), 0)
		k.box(Vector3(0.132, 0.0007, 0.0004), Vector3(0, 0.218 + side * 0.089, 0.1116), P.mat(k, &"paper", gold), 0)
	var head := Kit.put(0, 0.239, 0.1117)
	k.cylinder(0.057, 0.0005, head * P.OUT, P.mat(k, &"paper", gold), 0)
	for side: float in [-1, 1]:
		var ear := head * Kit.put(side * 0.026, 0.016, 0.0007)
		k.extrude([[-0.016, 0], [0.016, 0], [side * 0.013, 0.029]], 0.0005, ear, P.mat(k, &"paper", cream), 0)
		k.extrude([[-0.010, 0], [0.010, 0], [side * 0.010, 0.020]], 0.0004, ear * Kit.put(0, 0.004, 0.0004), P.mat(k, &"paper", rust), 0)
	k.sphere(Vector3(0.044, 0.033, 0.0009), head * Kit.put(0, -0.004, 0.0012), P.mat(k, &"paper", cream), 28)
	for side: float in [-1, 1]:
		var line := P.mat(k, &"paper", fir)
		k.tube([Vector3(0.01 * side, 0.001, 0), Vector3(0.015 * side, -0.002, 0),
			Vector3(0.021 * side, -0.002, 0), Vector3(0.026 * side, 0.002, 0)], 0.0013, head * Kit.put(0, 0, 0.0024), line, true, 1, 6)
		for i in 3:
			k.box(Vector3(0.021, 0.0011, 0.0004), head * Kit.put(0.036 * side, -0.011 - 0.004 * i, 0.0023, 0, 0, side * (11 - 14 * i)), line, 0)
	k.extrude([[-0.005, 0], [0.005, 0], [0, -0.005]], 0.0004, head * Kit.put(0, -0.007, 0.0023), P.mat(k, &"paper", rust), 0)
	k.frame = frame * Kit.put(0, 0.160, 0.1119) * P.OUT
	OfficeTech.stamp(k, Vector3.ZERO, "KIBBLE", cream, 0.0047, &"paper")
	k.frame = frame


static func sack(root: Node3D) -> void:
	var k := Kit.new()
	k.frame = Kit.put(-1.30, 0, -4.815)
	var kraft := Color("c99565")
	for side: float in [-1, 1]:
		k.sheet(24, 30, func(u: float, v: float) -> Vector3:
			return _paper(side, u if side > 0 else 1.0 - u, v),
			Kit.HERE, P.mat(k, &"paper", kraft), Vector2(0.26, 0.45))
		k.sheet(6, 30, func(u: float, v: float) -> Vector3:
			var p := _paper(side, 1.0 if side > 0 else 0.0, v)
			p.x += side * (0.003 - 0.018 * absf(1.0 - v * 2.0)) * (1.0 - absf(2.0 * u - 1.0))
			p.z *= 1.0 - 2.0 * u
			return p, Kit.HERE, P.mat(k, &"paper", Color("b8885b")), Vector2(0.18, 0.45))
	# Close the bag on the same folded outline as both gussets. A rectangular
	# bottom would pierce the corners and both inset side panels.
	k.sheet(24, 6, func(u: float, v: float) -> Vector3:
		var p := _paper(1, u, 1)
		var fold := 1.0 - absf(2.0 * v - 1.0)
		var x := 2.0 * u - 1.0
		p.x -= 0.015 * x * pow(x, 8) * fold
		p.z *= 1.0 - 2.0 * v
		p.y = 0.003 * (1.0 - x * x) * fold
		return p, Kit.HERE, P.mat(k, &"paper", kraft), Vector2(0.238, 0.204))
	for i in 2:
		k.box(Vector3(0.229, 0.014, 0.023), Vector3(0, 0.45 + 0.013 * i, 0), P.mat(k, &"paper", kraft.darkened(0.08 * (i + 1))), 0.003)
	for i in 28:
		k.box(Vector3(0.005, 0.0014, 0.0007), Vector3(-0.108 + i * 0.008, 0.462, 0.0117), P.mat(k, &"cotton", P.WHITE), 0)
	_food_label(k)
	var mesh := k.build(root, "GussetedCatFoodSack")
	if Kit.keep:
		var shade := Kit.new()
		shade.frame = k.frame
		KitchenParts.loft(shade, Vector2(0.26, 0.211), 0.024,
			[[-0.012, 0], [0.004, 0.23], [0, 0.343], [-0.068, 0.46]], Kit.HERE, Mats.of(&"paper"), 0.0, 3, true)
		mesh.set_meta(&"kit", shade)
	Kit.solid(root, Vector3(0.28, 0.43, 0.23), Kit.put(-1.30, 0.215, -4.815), &"paper", Mats.color(&"paper", Color(0.66, 0.48, 0.29)))


static func boiler(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(-1.28, 1.24, -4.82)
	k.slab(Vector3(0.38, 0.30, 0.60), 0.04, f * Kit.put(0, 0.36, 0, 0, 90), P.mat(k, &"gloss", P.WHITE), 0.012)
	Kit.solid(root, Vector3(0.38, 0.60, 0.30), f * Kit.put(0, 0.36, 0), &"metal", Mats.color(&"gloss", P.WHITE))
	var panel := Kit.put(-1.28, 1.37, -4.67)
	k.slab(Vector3(0.325, 0.008, 0.092), 0.018, panel * Kit.put(0, 0, 0.001) * P.OUT, P.mat(k, &"gloss", Color("b9bdb5")), 0.002)
	k.slab(Vector3(0.312, 0.006, 0.080), 0.013, panel * Kit.put(0, 0, 0.005) * P.OUT, P.mat(k, &"plastic", Color("343933")), 0.001)
	for side: float in [-1, 1]:
		_screw(k, Vector3(-1.28 + side * 0.142, 1.37, -4.662), side * 17)
	# Louvres sit below the fold and cast a fine lip shadow.
	for i in 16:
		var x := -1.28 + 0.016 * (i - 7.5)
		k.box(Vector3(0.006, 0.029, 0.001), Vector3(x, 1.815, -4.6699), P.mat(k, &"black_metal"), 0.0004)
		k.box(Vector3(0.006, 0.032, 0.003), Kit.put(x - 0.0025, 1.815, -4.669, 14), P.mat(k, &"gloss", P.WHITE), 0.001)
	k.box(Vector3(0.364, 0.0012, 0.001), Vector3(-1.28, 1.445, -4.6699), P.mat(k, &"gloss", Color("777972")), 0)
	_gauge(k, panel * Kit.put(-0.080, 0, 0.007))
	var dial := panel * Kit.put(0.079, 0, 0.007)
	k.lathe([[0.023, 0], [0.024, 0.003], [0.022, 0.006], [0.022, 0.012],
		[0.019, 0.014], [0, 0.014]], dial * P.OUT, P.mat(k, &"plastic", P.WHITE), 0.0006, 28)
	k.box(Vector3(0.002, 0.014, 0.001), dial * Kit.put(-0.005, 0.01, 0.014, 0, 0, 26), P.mat(k, &"plastic", P.DARK), 0)
	for i in 13:
		k.box(Vector3(0.0011, 0.004 if i % 3 == 0 else 0.002, 0.0006), dial * Kit.put(0, 0, 0, 0, 0, i * 22 - 132) * Kit.put(0, 0.029, 0.001), P.mat(k, &"plastic", P.WHITE), 0)
	for i in 2:
		var led := panel * Kit.put(-0.009 + 0.018 * i, 0, 0.008)
		k.cylinder(0.0046, 0.0015, led * P.OUT, P.mat(k, &"brushed_metal"), 0.0004)
		k.sphere(Vector3(0.0034, 0.0034, 0.002), led * Kit.put(0, 0, 0.001), P.mat(k, &"gloss", Color("87b385") if i == 0 else Color("80513c")), 10)
	for x: float in [-1.46, -1.16]: _pipe(k, x)
	var mesh := k.build(root, "BoilerAndServicePipes")
	if Kit.keep:
		var shade := Kit.new()
		shade.box(Vector3(0.38, 0.60, 0.30), f * Kit.put(0, 0.36, 0), Mats.of(&"gloss"), 0)
		for x: float in [-1.46, -1.16]:
			shade.box(Vector3(0.018, 1.16, 0.018), Vector3(x, 0.72, -4.96), Mats.of(&"copper"), 0)
		mesh.set_meta(&"kit", shade)


static func _gauge(k: Kit, at: Transform3D) -> void:
	k.lathe([[0.029, 0], [0.030, 0.004], [0.030, 0.007], [0.028, 0.009],
		[0.025, 0.009], [0.024, 0.005]], at * P.OUT, P.mat(k, &"brushed_metal"), 0.00045, 28)
	k.cylinder(0.026, 0.004, at * Kit.put(0, 0, 0.001) * P.OUT, P.mat(k, &"plastic", Color("eee9d8")), 0)
	for i in 25:
		var pos := at * Kit.put(0, 0, 0.0053, 0, 0, 132 - i * 11)
		k.box(Vector3(0.0008, 0.002 + (0.002 if i % 4 == 0 else 0.0), 0.00035), pos * Kit.put(0, 0.021, 0), P.mat(k, &"plastic", Color("b53120") if i >= 20 else P.DARK), 0)
	var needle := at * Kit.put(0, 0, 0.006, 0, 0, 27)
	k.box(Vector3(0.0013, 0.023, 0.0007), needle * Kit.put(0, 0.006, 0), P.mat(k, &"plastic", Color("9b3029")), 0)
	k.cylinder(0.0025, 0.002, at * Kit.put(0, 0, 0.0054) * P.OUT, P.mat(k, &"black_metal"), 0)
	k.cylinder(0.025, 0.0009, at * Kit.put(0, 0, 0.0078) * P.OUT, P.mat(k, &"glass"), 0)


static func _pipe(k: Kit, x: float) -> void:
	var right := x > -1.3
	# The copper elbows turn into the wall at the bottom and reach the
	# actual underside of the case behind the rolled corners at the top.
	var foot := Vector3(x, 0.14, -4.96)
	var inset := 0.0 if right else 0.023
	k.tube([Vector3(x, 0.14, -4.987), foot, foot + Vector3(0, 0.025, 0),
		Vector3(x, 1.10, -4.96), Vector3(x + inset, 1.19, -4.945), Vector3(x + inset, 1.30, -4.945)],
		0.009, Kit.HERE, P.mat(k, &"copper"), false, 0, 12)
	for y: float in [0.22, 0.75, 1.093]:
		k.box(Vector3(0.038, 0.016, 0.012), Vector3(x, y, -4.974), P.mat(k, &"gloss", P.WHITE), 0.002)
		k.cylinder(0.0115, 0.012, Vector3(x, y - 0.006, -4.96), P.mat(k, &"gloss", P.WHITE), 0.001)
		_screw(k, Vector3(x + 0.014, y, -4.968), 31.0)
	var brass := P.mat(k, &"brass")
	k.cylinder(0.015, 0.021, Vector3(x + inset, 1.281, -4.945), brass, 0.002)
	k.cylinder(0.012, 0.033, Vector3(x, 0.422, -4.96), brass, 0.002)
	for y: float in [0.414, 0.452, 1.269]:
		k.lathe([[0.012, 0], [0.016, 0.002], [0.016, 0.01], [0.012, 0.012]],
			Vector3(x + (inset if y > 1.0 else 0.0), y, -4.96 if y < 1.0 else -4.945), brass, 0, 6)
	var valve := Kit.put(x, 0.438, -4.960)
	k.cylinder(0.008, 0.021, valve * P.OUT, brass, 0.001)
	k.box(Vector3(0.045, 0.010, 0.007), valve * Kit.put(0, 0, 0.021, 0, 0, -8 if right else 7),
		P.mat(k, &"plastic", Color("993623") if right else Color("456f82")), 0.002)
	_screw(k, Vector3(x, 0.438, -4.9355), -25.0)

class_name HallShoes
extends RefCounted
## The tall boot bay has no middle shelf; the other bay holds two more pairs.

const P := preload("res://src/house/furniture/hall_parts.gd")
const SOLE := Color("383833")


static func build(root: Node3D) -> void:
	var f := P.COATS
	var k := Kit.new()
	k.frame = f
	_bench(k, root)
	_joinery(k)
	var bench := k.build(root, "SlattedShoeRack")
	if Kit.keep:
		# RoomShadows needs the gaps between the slats but not their bevels.
		var shade := Kit.new()
		shade.frame = f
		_bench(shade, null)
		bench.set_meta(&"kit", shade)
	for pair in 3:
		for side in 2:
			var x: float = [-0.425, 0.08, 0.15][pair] + side * 0.145
			var y := 0.275 if pair == 2 else 0.068
			_shoe(root, f * Kit.put(x, y, 0.163, -3.0 if side == 0 else 4.0), pair, side * 2.0 - 1.0)


static func _bench(k: Kit, root: Node3D) -> void:
	var f := k.frame
	var oak := Mats.color("oak")
	var bevel := 0.0025 if root else 0.0
	for y: float in [0.068, 0.50]:
		for strip in 4:
			var z := 0.048 + strip * 0.079
			var tint := Color.WHITE.darkened(0.024 * ((strip + 2) % 4))
			k.box(Vector3(1.12, 0.018, 0.068), Vector3(0, y - 0.009, z), P.m(k, &"oak", tint), bevel)
			if root:
				P.solid(root, f, Vector3(-0.56, y - 0.018, z - 0.034), Vector3(0.56, y, z + 0.034), &"wood", oak)
		k.box(Vector3(1.068, 0.022, 0.014), Vector3(0, y - 0.029, 0.304), P.m(k, &"oak"), bevel)
		for x: float in [-0.542, 0.542]:
			k.box(Vector3(0.022, 0.024, 0.270), Vector3(x, y - 0.030, 0.172), P.m(k, &"oak"), bevel)
	for x: float in [-0.545, 0.545]:
		for z: float in [0.035, 0.31]:
			k.box(Vector3(0.026, 0.482, 0.026), Vector3(x, 0.241, z), P.m(k, &"oak"), bevel)
			if root:
				P.solid(root, f, Vector3(x - 0.013, 0, z - 0.013), Vector3(x + 0.013, 0.50, z + 0.013), &"wood", oak)
	for z: float in [0.048, 0.127, 0.206, 0.285]:
		k.box(Vector3(0.60, 0.018, 0.068), Vector3(0.23, 0.266, z), P.m(k, &"oak"), bevel)
		if root:
			P.solid(root, f, Vector3(-0.07, 0.257, z - 0.034), Vector3(0.53, 0.275, z + 0.034), &"wood", oak)
	# Two bent steel brackets carry the short shelf back to the frame.
	var iron := P.m(k, &"black_metal")
	for x: float in [-0.056, 0.515]:
		k.box(Vector3(0.020, 0.415, 0.008), Vector3(x, 0.275, 0.021), iron, bevel * 0.5)
		k.box(Vector3(0.020, 0.008, 0.294), Vector3(x, 0.253, 0.166), iron, bevel * 0.5)
		k.tube([Vector3(x, 0.196, 0.023), Vector3(x, 0.251, 0.132)], 0.004, Kit.HERE, iron, false, 0, 6)
	for x: float in [-0.53, 0.53]:
		k.tube([Vector3(x, 0.08, 0.035), Vector3(x, 0.47, 0.303)], 0.004, Kit.HERE, iron, false, 0, 6)


static func _joinery(k: Kit) -> void:
	# Pegs on the seat, small inset feet and slotted bolts through the cross braces.
	for side: float in [-1, 1]:
		var x := side * 0.545
		for z: float in [0.048, 0.127, 0.206, 0.285]:
			k.lathe([[0.004, 0.499], [0.004, 0.5004], [0.003, 0.5007], [0, 0.5007]],
					Vector3(x, 0, z), P.m(k, &"oak", Color("a07858")), 0.0, 8)
		for z: float in [0.035, 0.31]:
			k.box(Vector3(0.027, 0.010, 0.027), Vector3(x, 0.006, z), P.m(k, &"black_metal"), 0.0015)
			var y := 0.080 if z < 0.1 else 0.470
			var joint := Kit.put(x, y, minf(z, 0.303), 0, 0, -90 * side)
			var iron := P.m(k, &"black_metal")
			k.lathe([[0.006, -0.016], [0.006, 0.012], [0.009, 0.013], [0.009, 0.014],
					[0.006, 0.015], [0.005, 0.017], [0, 0.017]], joint, iron, 0.0, 9)
			k.box(Vector3(0.008, 0.0005, 0.0013), joint * Kit.put(0, 0.017, 0, 32 * side),
					P.m(k, &"black_metal", Color("454039")), 0.0)
			k.lathe([[0.006, 0.012], [0.006, 0.014], [0.004, 0.015], [0, 0.015]],
					Kit.put(x, 0.040 if z < 0.1 else 0.470, 0.31, 0, 90),
					P.m(k, &"oak", Color("ab8668")), 0.0, 10)


# Longitudinal stations shared by the sole, upper, toe cap and shadow.
# Each gives z, half-width, leather height and canvas height in metres.
const LAST := [
	Vector4(-0.134, 0.006, 0.017, 0.017), Vector4(-0.131, 0.018, 0.041, 0.041),
	Vector4(-0.122, 0.032, 0.058, 0.060), Vector4(-0.106, 0.040, 0.062, 0.064),
	Vector4(-0.084, 0.043, 0.057, 0.058), Vector4(-0.061, 0.042, 0.056, 0.057),
	Vector4(-0.041, 0.040, 0.071, 0.071), Vector4(-0.024, 0.041, 0.090, 0.093),
	Vector4(-0.008, 0.042, 0.088, 0.091), Vector4(0.008, 0.044, 0.082, 0.085),
	Vector4(0.024, 0.047, 0.075, 0.078), Vector4(0.040, 0.050, 0.069, 0.072),
	Vector4(0.056, 0.052, 0.062, 0.066), Vector4(0.071, 0.0525, 0.058, 0.062),
	Vector4(0.084, 0.052, 0.055, 0.059), Vector4(0.096, 0.049, 0.053, 0.057),
	Vector4(0.108, 0.044, 0.050, 0.054), Vector4(0.118, 0.037, 0.046, 0.050),
	Vector4(0.126, 0.028, 0.041, 0.044), Vector4(0.132, 0.015, 0.030, 0.033),
	Vector4(0.134, 0.006, 0.017, 0.017)
]


static func _shoe(root: Node3D, f: Transform3D, kind: int, hand: float) -> void:
	var k := Kit.new()
	k.frame = f
	var c: Color = [Color("513a2c"), Color("b2b6ad"), Color("542b24")][kind]
	var mat: StringName = &"cotton" if kind == 1 else &"leather"
	# The inner waist narrows and the toe turns towards the other foot.
	var last: Array[Vector4] = []
	for p: Vector4 in LAST:
		var offset := hand * (0.003 * exp(-pow((p.x + 0.026) / 0.044, 2.0)) - 0.005 * smoothstep(0.036, 0.12, p.x))
		last.append(Vector4(offset, p.w if kind == 1 else p.z, p.x, minf(p.y - absf(offset) * 0.55, 0.0525 - absf(offset))))
	_sole(k, last, kind)
	var dye := c if kind == 1 else c.lerp(Color("c1794a"), 0.24)
	_upper(k, last, kind, dye, mat)
	if kind == 0:
		_boot(k, hand, dye)
		P.solid(root, f, Vector3(-0.043, 0.080, -0.109), Vector3(0.043, 0.306, -0.023), &"fabric", Mats.color(mat, c))
	else:
		_collar(k, kind, dye, mat)
		_laces(k, last, kind, hand, dye, mat)
	var shoe := k.build(root, ["Boot", "Sneaker", "Oxford"][kind])
	if Kit.keep:
		shoe.set_meta(&"kit", _shoe_shadow(f, last, kind))
	P.solid(root, f, Vector3(-0.0525, 0, -0.134), Vector3(0.0525, 0.019, 0.134), &"plastic", Mats.color("rubber", SOLE))
	P.solid(root, f, Vector3(-0.044, 0.019, -0.086), Vector3(0.044, 0.082, 0.114), &"fabric", Mats.color(mat, c))


static func _sole(k: Kit, last: Array[Vector4], kind: int) -> void:
	var outline: Array = []
	var welt: Array = []
	for side: int in [1, -1]:
		for i in last.size():
			var p := last[i if side > 0 else -1 - i]
			outline.append(Vector2(p.x + side * p.w, -p.z))
			welt.append(Vector3(p.x + side * (p.w - 0.0016), 0.018, p.z * 0.987))
	var deck := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0.0095, 0))
	k.extrude(outline, 0.019, deck, P.m(k, &"rubber", Color("b7b4a5") if kind == 1 else SOLE), 0.0018)
	welt.append(welt[0])
	var edge: Color = [Color("896345"), P.CREAM, Color("86482f")][kind]
	k.tube(welt, 0.0022, Kit.HERE, P.m(k, &"rubber", edge), false, 0, 4)


# A lightly flattened arch, with the part at the very ends buried in the welt.
static func _at(p: Vector4, u: float) -> Vector3:
	var a := Vector2.from_angle((1.0 - u) * PI)
	var x := a.x * (p.w - 0.003) * (1.0 + 0.28 * a.y * a.y)
	var y := 0.017 + (p.y - 0.017) * a.y * (1.0 + 0.27 * a.x * a.x)
	return Vector3(p.x + x, y, p.z * 0.974)


static func _upper(k: Kit, last: Array[Vector4], kind: int, c: Color, mat: StringName) -> void:
	# Leave one free row beyond the eyestays for the stitches.
	var cap := 13 if kind == 0 else 14
	var vamp := func(u: float, v: float) -> Vector3:
		return _at(last[roundi(v * cap)], u)
	var toe := func(u: float, v: float) -> Vector3:
		return _at(last[cap + roundi(v * (last.size() - 1 - cap))], u)
	k.sheet(16, cap, vamp, Kit.HERE, P.m(k, mat, c.lightened(0.075)), Vector2(0.176, 0.20))
	var tip := P.CREAM if kind == 1 else c.lightened(0.028)
	k.sheet(16, last.size() - 1 - cap, toe, Kit.HERE, P.m(k, &"rubber" if kind == 1 else mat, tip), Vector2(0.176, 0.06))
	var seam: Array = []
	for i in 17:
		seam.append(_at(last[cap], i / 16.0))
	k.tube(seam, 0.0013, Kit.HERE, P.m(k, mat, c.darkened(0.18)), false, 0, 5)
	# Saddle stitching around the toe follows the same cross section as the seam.
	for i in range(2, 14):
		var a := _at(last[cap], i / 16.0)
		var b := _at(last[cap], (i + 1) / 16.0)
		var offset := (_at(last[cap - 1], i / 16.0) - a) * 0.23
		k.tube([a.lerp(b, 0.16) + offset, a.lerp(b, 0.84) + offset], 0.00075,
				Kit.HERE, P.m(k, &"cotton", c.darkened(0.24) if kind == 1 else c.lightened(0.31)), false, 0, 4)


static func _boot(k: Kit, hand: float, c: Color) -> void:
	var shaft := Vector3(0, 0, -0.066)
	var leather := P.m(k, &"leather", c.lightened(0.06))
	k.lathe([[0.034, 0.032], [0.042, 0.066], [0.044, 0.084], [0.042, 0.096],
			[0.0425, 0.103], [0.041, 0.108], [0.0415, 0.113], [0.040, 0.120],
			[0.040, 0.143], [0.046, 0.216], [0.047, 0.268], [0.049, 0.299],
			[0.049, 0.306], [0.047, 0.310], [0.041, 0.310]], shaft, leather, 0.0, 24)
	k.lathe([[0.041, 0.310], [0.038, 0.303], [0.030, 0.084], [0, 0.084]], shaft,
			P.m(k, &"leather", c.darkened(0.45)), 0.0, 24)
	# The cuff strap hugs the calf. Its buckle curves across the front quarter.
	k.lathe([[0.046, 0.239], [0.049, 0.240], [0.0495, 0.259], [0.046, 0.260]], shaft,
			P.m(k, &"leather", c.darkened(0.16)), 0.0, 24)
	var at := Kit.put(0, 0.250, shaft.z, 26.0 * hand) * Kit.put(0, 0, 0.051)
	var frame: Array = []
	for p: Vector2 in Kit.round_rect(0.031, 0.023, 0.004, 2):
		frame.append(Vector3(p.x, p.y, -p.x * p.x * 10.0))
	frame.append(frame[0])
	var metal := P.m(k, &"brass", Color("d9c5a0"))
	k.tube(frame, 0.0019, at, metal, false, 0, 6)
	k.tube([Vector3(-0.015, 0, -0.002), Vector3(0, 0, 0)], 0.0014, at, metal, false, 0, 6)
	for i in range(1, 4):
		var a := hand * (0.84 + i * 0.15)
		var p := Vector3(sin(a) * 0.049, 0.25, shaft.z + cos(a) * 0.049)
		k.sphere(0.0019, p, P.m(k, &"leather", c.darkened(0.65)), 6)
	var tab := [Vector2(-0.112, 0.279), Vector2(-0.117, 0.309), Vector2(-0.115, 0.320),
			Vector2(-0.110, 0.324), Vector2(-0.104, 0.321), Vector2(-0.102, 0.300)]
	k.sheet(1, tab.size() - 1, func(u: float, v: float) -> Vector3:
		var p: Vector2 = tab[roundi(v * (tab.size() - 1))]
		return Vector3((u - 0.5) * 0.014, p.y, p.x),
			Kit.HERE, P.m(k, &"leather", c.lightened(0.12)), Vector2(0.014, 0.075), 0.002)


static func _collar(k: Kit, kind: int, c: Color, mat: StringName) -> void:
	var at := Transform3D(Basis.from_scale(Vector3(1, 1, 1.16)), Vector3(0, 0, -0.077))
	var h := 0.096 if kind == 1 else 0.087
	k.lathe([[0.030, 0.032], [0.037, 0.055], [0.038, h - 0.014], [0.039, h - 0.007],
			[0.037, h - 0.002], [0.033, h], [0.029, h - 0.001]], at, P.m(k, mat, c), 0.0, 20)
	k.lathe([[0.029, h - 0.001], [0.027, h - 0.005], [0.026, 0.064], [0, 0.064]], at,
			P.m(k, mat, c.darkened(0.48)), 0.0, 20)


static func _laces(k: Kit, last: Array[Vector4], kind: int, hand: float, c: Color, mat: StringName) -> void:
	var lace := P.CREAM if kind == 1 else Color("c38858")
	var radius := 0.0015 if kind == 1 else 0.00115
	var knot := _at(last[7], 0.5) + Vector3.UP * 0.006
	for side: float in [-1, 1]:
		var u := 0.5 + 0.125 * side
		var panel := func(s: float, t: float) -> Vector3:
			var p := last[6 + roundi(t * 7)]
			return _at(p, 0.5 + 0.1875 * side + (s - 0.5) * 0.25) + Vector3.UP * 0.0013
		k.sheet(4, 7, panel, Kit.HERE, P.m(k, mat, c.darkened(0.09)), Vector2(0.043, 0.11))
		for i in range(7, 13):
			var p := _at(last[i], u) + Vector3.UP * 0.0013
			var across := (_at(last[i], u + 0.01) - _at(last[i], u - 0.01)).normalized()
			var forward := _at(last[i + 1], u) - _at(last[i], u)
			var up := forward.cross(across).normalized()
			var eye := Transform3D(Basis(across, up, across.cross(up)), p)
			k.lathe([[0.0032, -0.0004], [0.0032, 0.0008], [0.0015, 0.0011]], eye,
					P.m(k, &"brass", Color("d4bd94")), 0.0, 7)
			var thread := P.m(k, &"cotton", lace)
			if i == 7: k.tube([p, knot], radius, Kit.HERE, thread, false, 0, 5)
			if i == 12: continue
			# Alternate which strand crosses on top, lifting the middle over the tongue.
			var q := _at(last[i + 1], 1.0 - u) + Vector3.UP * 0.0013
			var lift := 1.9 * radius if (i % 2 == 0) == (side > 0) else 0.0
			var first := _at(last[i].lerp(last[i + 1], 0.25), 0.5 + 0.0625 * side)
			var mid := _at(last[i].lerp(last[i + 1], 0.5), 0.5)
			var end := _at(last[i].lerp(last[i + 1], 0.75), 0.5 - 0.0625 * side)
			first.y += 0.0026 + 0.55 * lift
			mid.y += radius + 0.0003 + lift
			end.y += 0.0026 + 0.55 * lift
			k.tube([p, first, mid, end, q], radius, Kit.HERE, thread, false, 0, 5)
		# Loose loops droop over the sides, then the two tips lie on the upper.
		var wing := side * (0.031 + hand * side * 0.004)
		var slack := 0.009 + hand * side * 0.004
		var bow := [knot, knot + Vector3(wing * 0.37, 0.003, -0.007),
				knot + Vector3(wing * 0.62, 0.003, -0.012), knot + Vector3(wing * 0.80, -slack * 0.2, -0.014),
				knot + Vector3(wing * 0.94, -slack * 0.74, -0.013), knot + Vector3(wing, -slack, -0.008),
				knot + Vector3(wing * 0.97, 0.001 - slack, -0.003), knot + Vector3(wing * 0.86, -slack * 0.78, 0.001),
				knot + Vector3(wing * 0.69, -slack * 0.35, 0.004), knot + Vector3(wing * 0.40, 0.0, 0.004),
				knot, knot + Vector3(wing * 0.5, 0.001, 0.007), knot + Vector3(wing * 0.8, -0.002, 0.012),
				_at(last[8], 0.5 + 0.205 * side) + Vector3.UP * 0.004,
				_at(last[9], 0.5 + 0.243 * side) + Vector3.UP * 0.003,
				_at(last[10], 0.5 + 0.275 * side) + Vector3.UP * 0.002]
		k.tube(bow, radius, Kit.HERE, P.m(k, &"cotton", lace), false, 0, 5)
	k.sphere(Vector3(0.005, 0.003, 0.004), knot, P.m(k, &"cotton", lace), 8)


## The room's lamps see the same last sampled every second station, the
## opening and the height of the shaft. Stitches, eyelets and bows stay local.
static func _shoe_shadow(f: Transform3D, last: Array[Vector4], kind: int) -> Kit:
	var shade := Kit.new()
	shade.frame = f
	var skin := func(u: float, v: float) -> Vector3:
		var p := last[roundi(v * 10.0) * 2]
		var a := Vector2.from_angle(TAU * (u - 0.5))
		return Vector3(p.x + a.y * p.w, maxf(0.0, 0.017 + (p.y - 0.017) * a.x), p.z)
	var mat := Mats.of(&"rubber")
	shade.sheet(10, 10, skin, Kit.HERE, mat)
	if kind == 0:
		shade.lathe([[0.04, 0.043], [0.041, 0.121], [0.049, 0.309], [0.039, 0.309],
				[0.031, 0.078], [0, 0.078]], Vector3(0, 0, -0.066), mat, 0.0, 10)
	else:
		var h := 0.094 if kind == 1 else 0.086
		shade.lathe([[0.035, 0.039], [0.038, h], [0.028, h], [0, 0.060]],
				Vector3(0, 0, -0.077), mat, 0.0, 10)
	return shade

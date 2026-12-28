class_name PropShapesWear
extends RefCounted
## Coordinates below are fractions of the finished bounding box; scaling never changes the caller's frame.

const SIZES := {
	&"button": Vector3(0.012, 0.003, 0.012), &"clothes_peg": Vector3(0.009, 0.011, 0.045),
	&"glove": Vector3(0.09, 0.023, 0.19), &"hat": Vector3(0.20, 0.10, 0.21),
	&"scarf": Vector3(0.26, 0.035, 0.22), &"shoe": Vector3(0.10, 0.11, 0.26),
	&"hand_towel": Vector3(0.16, 0.035, 0.22), &"comb": Vector3(0.035, 0.006, 0.16),
	&"hairbrush": Vector3(0.05, 0.026, 0.14), &"hand_cream": Vector3(0.038, 0.11, 0.026),
	&"lip_balm": Vector3(0.016, 0.067, 0.016), &"nail_polish": Vector3(0.03, 0.065, 0.03),
	&"perfume": Vector3(0.06, 0.11, 0.04), &"soap": Vector3(0.055, 0.024, 0.085),
	&"shampoo": Vector3(0.065, 0.21, 0.045), &"toothbrush": Vector3(0.014, 0.018, 0.19),
	&"toothbrush_cup": Vector3(0.075, 0.10, 0.075), &"rubber_duck": Vector3(0.075, 0.08, 0.09),
	&"cotton_jar": Vector3(0.085, 0.115, 0.085), &"paper_roll": Vector3(0.105, 0.10, 0.13),
	&"umbrella": Vector3(0.055, 0.84, 0.055),
}

const COLORS := {
	&"button": Color(0.72, 0.62, 0.44), &"clothes_peg": Color(0.80, 0.67, 0.46),
	&"glove": Color(0.53, 0.31, 0.25), &"hat": Color(0.33, 0.36, 0.28),
	&"scarf": Color(0.57, 0.31, 0.23), &"shoe": Color(0.24, 0.16, 0.11),
	&"hand_towel": Color(0.49, 0.61, 0.57), &"comb": Color(0.35, 0.19, 0.08),
	&"hairbrush": Color(0.42, 0.22, 0.12), &"hand_cream": Color(0.88, 0.83, 0.69),
	&"lip_balm": Color(0.46, 0.32, 0.52), &"nail_polish": Color(0.43, 0.13, 0.17),
	&"perfume": Color(0.69, 0.49, 0.25), &"soap": Color(0.88, 0.80, 0.63),
	&"shampoo": Color(0.35, 0.47, 0.39), &"toothbrush": Color(0.36, 0.57, 0.60),
	&"toothbrush_cup": Color(0.49, 0.61, 0.57), &"rubber_duck": Color(0.93, 0.68, 0.14),
	&"cotton_jar": Color(0.78, 0.74, 0.63), &"paper_roll": Color(0.84, 0.70, 0.49),
	&"umbrella": Color(0.09, 0.13, 0.22),
}

class FittedKit extends Kit:
	var parts: Array[Dictionary] = []
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)

	func raw(mat: Variant, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, t: PackedVector4Array, uv: PackedVector2Array, tri: PackedVector3Array) -> void:
		for p: Vector3 in xf * v:
			low = low.min(p)
			high = high.max(p)
		parts.append({"mat": mat, "xf": xf, "v": v, "n": n, "t": t, "uv": uv, "tri": tri, "tint": tint})

	func append_to(target: Kit, size: Vector3) -> void:
		# Fit the actual bevels and seams too, keeping the underside precisely on the floor.
		var scale := size / (high - low)
		var offset := -Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5) * scale
		var fit := Transform3D(Basis.from_scale(scale), offset)
		for part: Dictionary in parts:
			target.tint = part.tint
			var tangents: PackedVector4Array = part.t.duplicate()
			for i in tangents.size():
				var t := tangents[i]
				var direction := (target.frame.basis * fit.basis * Vector3(t.x, t.y, t.z)).normalized()
				tangents[i] = Vector4(direction.x, direction.y, direction.z, t.w)
			target.raw(part.mat, target.frame * fit * part.xf, part.v, part.n, tangents, part.uv, part.tri)
		target.tint = Color.WHITE

static func build(k: Kit, kind: StringName, o: Dictionary) -> bool:
	if not SIZES.has(kind):
		return false
	var s: Vector3 = SIZES[kind]
	var requested: Variant = o.get("size", s)
	if requested is Vector3:
		s = requested
	else:
		s *= float(requested) / s[s.max_axis_index()]
	var c: Color = o.get("color", COLORS[kind])
	var m := Mats.of("plastic", c)
	var target := k
	var fitted := FittedKit.new()
	k = fitted
	k.tint = Color.WHITE
	match kind:
		&"button": _button(k, s, m)
		&"clothes_peg": _clothes_peg(k, s, m)
		&"glove": _glove(k, s, m)
		&"hat": _hat(k, s, m)
		&"scarf": _scarf(k, s, m)
		&"shoe": _shoe(k, s, m)
		&"hand_towel": _hand_towel(k, s, m)
		&"comb": _comb(k, s)
		&"hairbrush": _hairbrush(k, s, c)
		&"hand_cream": _hand_cream(k, s, m)
		&"lip_balm": _lip_balm(k, s, m)
		&"nail_polish": _nail_polish(k, s, c)
		&"perfume": _perfume(k, s, c, str(o.get("holds", "perfume")) != "")
		&"soap": _soap(k, s, c)
		&"shampoo": _shampoo(k, s, c)
		&"toothbrush": _toothbrush(k, s, c)
		&"toothbrush_cup": _toothbrush_cup(k, s, c)
		&"rubber_duck": _rubber_duck(k, s, m)
		&"cotton_jar": _cotton_jar(k, s, c, str(o.get("holds", "cotton")) != "")
		&"paper_roll": _paper_roll(k, s, m)
		&"umbrella": _umbrella(k, s, m)
		_:
			return false
	if kind == &"toothbrush" and o.get("upright", false):          # the head is up, it leans in its cup
		var was := target.frame
		target.frame = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, s.z * 0.5, -s.y * 0.5))
		fitted.append_to(target, s)
		target.frame = was
		return true
	fitted.append_to(target, s)
	return true

static func _at(s: Vector3, x := 0.0, y := 0.0, z := 0.0) -> Transform3D:
	return Transform3D(Basis.from_scale(s), Vector3(x, y, z) * s)

static func _box(k: Kit, s: Vector3, dims: Vector3, p: Vector3, m: Material) -> void:
	k.box(dims, _at(s, p.x, p.y, p.z), m, 0.0)

static func _button(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0], [0.5, 0], [0.5, 0.8], [0.43, 1], [0.36, 0.8], [0, 0.8]], _at(s), m, 0.0, 12)
	k.tint = Color(0.06, 0.05, 0.04)
	for i in 4:
		k.lathe([[0, 0], [0.065, 0]], _at(s, (i % 2 - 0.5) * 0.23, 0.81, (i / 2 - 0.5) * 0.23), m, 0.0, 6)

static func _clothes_peg(k: Kit, s: Vector3, m: Material) -> void:
	# Separate jaws leave the nose open; the coil and its two legs bind them.
	for y: float in [0.18, 0.82]:
		k.extrude([[-0.5, -0.5], [0.5, -0.5], [0.5, 0.37], [0.32, 0.5], [-0.32, 0.5], [-0.5, 0.37]], 0.36, _at(s, 0, y, 0) * Kit.put(0, 0, 0, 0, 90), m, 0.0)
	var wire := Mats.of("brushed_metal")
	var points: Array = []
	for i in 25:
		var a := TAU * i / 8.0
		points.append(Vector3(-0.38 + i * 0.76 / 24.0, 0.5 + cos(a) * 0.18, sin(a) * 0.055))
	k.tube(points, 0.035, _at(s), wire, false, 0, 4)
	for x: float in [-0.38, 0.38]:
		k.tube([Vector3(x, 0.5, 0), Vector3(x, 0.3, 0.2)], 0.035, _at(s), wire, false, 0, 4)

static func _glove(k: Kit, s: Vector3, m: Material) -> void:
	k.sphere(Vector3(0.36, 0.43, 0.28), _at(s, -0.1, 0.43, 0.04), m, 12)
	for i in 4:
		k.sphere(Vector3(0.085, 0.38, 0.19 - absf(i - 1.5) * 0.018), _at(s, -0.375 + i * 0.18, 0.43, -0.31), m, 8)
	k.sphere(Vector3(0.15, 0.35, 0.17), _at(s, 0.35, 0.40, 0.09), m, 8)
	_box(k, s, Vector3(0.65, 1, 0.18), Vector3(-0.08, 0.5, 0.41), m)
	k.tint = Color(0.72, 0.72, 0.72)
	for i in 9:
		_box(k, s, Vector3(0.025, 0.025, 0.17), Vector3(-0.36 + i * 0.07, 0.99, 0.41), m)

static func _hat(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0], [0.48, 0], [0.5, 0.3], [0.44, 0.72], [0.30, 0.92], [0, 1]], _at(s), m, 0.0, 20)
	k.lathe([[0.46, 0.04], [0.5, 0.04], [0.5, 0.3], [0.46, 0.3]], _at(s), m, 0.0, 20)
	k.tint = Color(0.8, 0.8, 0.8)
	for i in 24:
		var a := TAU * i / 24.0
		k.tube([Vector3(cos(a) * 0.497, 0.05, sin(a) * 0.497), Vector3(cos(a) * 0.497, 0.29, sin(a) * 0.497)], 0.003, _at(s), m, false, 0, 4)

static func _scarf(k: Kit, s: Vector3, m: Material) -> void:
	for i in 3:
		k.slab(Vector3(1.0 - i * 0.04, 0.30, 0.94), 0.08, _at(s, 0, 0.15 + i * 0.32, 0.03), m, 0.02)
	k.tint = Color(0.75, 0.75, 0.75)
	for i in 12:
		k.tube([Vector3(-0.46 + i * 0.083, 0.1, -0.42), Vector3(-0.45 + i * 0.083, 0.05, -0.495)], 0.005, _at(s), m, false, 0, 4)

static func _shoe(k: Kit, s: Vector3, m: Material) -> void:
	var rubber := Mats.of("rubber")
	k.tint = Color(0.22, 0.20, 0.18)
	k.slab(Vector3(1, 0.16, 1), 0.35, _at(s, 0, 0.08, 0), rubber, 0.02)
	k.tint = Color.WHITE
	k.sphere(Vector3(0.48, 0.28, 0.35), _at(s, 0, 0.40, -0.14), m, 16)
	k.lathe([[0.40, 0.16], [0.43, 0.8], [0.35, 1], [0.27, 1], [0.27, 0.70], [0, 0.65]], _at(s, 0, 0, 0.28) * Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3.ZERO), m, 0.0, 16)
	k.tint = Color(0.92, 0.88, 0.78)
	for i in 4:
		k.tube([Vector3(-0.23, 0.64 + i * 0.06, -0.22 + i * 0.09), Vector3(0.23, 0.67 + i * 0.06, -0.16 + i * 0.09)], 0.012, _at(s), rubber, false, 0, 5)
		k.tube([Vector3(0.23, 0.64 + i * 0.06, -0.22 + i * 0.09), Vector3(-0.23, 0.67 + i * 0.06, -0.16 + i * 0.09)], 0.012, _at(s), rubber, false, 0, 5)
	for side: float in [-1, 1]:
		k.tube([Vector3(side * 0.45, 0.27, -0.28), Vector3(side * 0.42, 0.32, 0.16), Vector3(side * 0.35, 0.8, 0.42)], 0.007, _at(s), rubber, false, 0, 4)

static func _hand_towel(k: Kit, s: Vector3, m: Material) -> void:
	# The recessed bands between folds make three separate layers readable at floor level.
	for i in 3:
		k.slab(Vector3(1 - i * 0.02, 0.30, 1 - i * 0.02), 0.04, _at(s, 0, 0.15 + i * 0.35, 0), m, 0.015)
	k.tint = Color(0.8, 0.8, 0.8)
	for z: float in [-0.43, 0.43]:
		_box(k, s, Vector3(0.94, 0.02, 0.025), Vector3(0, 0.99, z), m)
	for i in 16:
		_box(k, s, Vector3(0.012, 0.022, 0.005), Vector3(-0.44 + i * 0.058, 0.99, -0.405), m)

static func _comb(k: Kit, s: Vector3) -> void:
	# Continuous polished acetate, with a rounded spine and two thicker end guards.
	var shell := ShaderMaterial.new()
	shell.shader = load("res://shaders/house/tortoise.gdshader")
	k.extrude(Kit.round_rect(s.x * 0.35, s.z, s.y * 0.8, 4), s.y,
		Kit.put(0.325 * s.x, s.y * 0.5, 0, 0, -90), shell, s.y * 0.29)
	for side: float in [-1.0, 1.0]:
		var guard := []
		for p: Vector2 in [Vector2(0.28, 0.454), Vector2(0.28, 0.499), Vector2(-0.23, 0.496),
				Vector2(-0.43, 0.49), Vector2(-0.49, 0.48), Vector2(-0.5, 0.47),
				Vector2(-0.48, 0.463), Vector2(-0.42, 0.457)]:
			guard.append(Vector2(p.x * s.x, p.y * side * s.z))
		k.extrude(guard, s.y * 0.82, Kit.put(0, s.y * 0.5, 0, 0, 90), shell, s.y * 0.23)
	# Coarse teeth at one end, fine teeth at the other. Taper each from an oval
	# root to a closed tip. Gaps run all the way through to the shoulder.
	for bank in 2:
		var count := 15 if bank == 0 else 23
		var step := 0.90 / float(count) * 0.5
		for i in count:
			var z := -0.45 + bank * 0.45 + (i + 0.5) * step
			var reach := 0.682 - 0.08 * z * z
			var tooth := _at(s, 0.21, 0.50, z) * Kit.put(0, 0, 0, 0, 0, 90)
			tooth.basis = tooth.basis.scaled_local(Vector3(0.33 if bank == 0 else 0.26, reach, step * 0.32))
			k.lathe([[1, 0], [0.71, 0.83], [0.48, 0.973], [0, 1]], tooth, shell, 0, 6 if bank == 0 else 4)


static func _hairbrush(k: Kit, s: Vector3, c: Color) -> void:
	var resin := Mats.of("gloss")
	var rubber := Mats.of("rubber")
	# Retain the original paddle, handle and corner pin extrema sampled by PropLooks._hull.
	k.tint = c
	k.slab(Vector3(1, 0.24, 0.56), 0.26, _at(s, 0, 0.12, -0.22), resin, 0.02)
	k.slab(Vector3(0.25, 0.23, 0.5), 0.10, _at(s, 0, 0.12, 0.25), resin, 0.02)
	k.extrude([[-0.25, -0.04], [-0.17, 0.042], [-0.119, 0.116], [0.119, 0.116],
		[0.17, 0.042], [0.25, -0.04]], 0.21, _at(s, 0, 0.118, 0) * Kit.put(0, 0, 0, 0, 90), resin, 0.018)
	k.tint = Color("cc9a5f")
	k.extrude(Kit.round_rect(0.252, 0.021, 0.010, 2), 0.239, _at(s, 0, 0.1255, 0.127) * Kit.put(0, 0, 0, 0, 90), resin, 0.006)
	k.tint = Color("452a23")
	k.extrude(Kit.round_rect(0.23, 0.26, 0.075, 3), 0.009, _at(s, 0, 0.235, 0.297) * Kit.put(0, 0, 0, 0, 90), rubber, 0.003)
	for i in 7:
		k.tint = Color("674434")
		_box(k, s, Vector3(0.171, 0.011, 0.008), Vector3(0, 0.24, 0.204 + 0.030 * i), rubber)
	k.tint = Color("9e6951")
	k.sphere(Vector3(0.432, 0.126, 0.24), _at(s, 0, 0.244, -0.22), rubber, 16)
	# Stagger the rows. Pins splay out from the cushion, each with a small
	# closed resin bead, leaving a gap all round it for a lock of hair.
	for row in 9:
		var count := 5 - row % 2
		for col in count:
			var x := (col - (count - 1) * 0.5) * 0.16
			var dz := (row - 4) * 0.0475
			var corner := absf(x) > 0.31 and absf(dz) > 0.18
			var h := 1.0 if corner else 0.975 + 0.019 * cos(row * 5.2 + col * 3.3)
			var p := Vector3(x, h, -0.22 + dz)
			var shift := signf(dz) * 0.0058 if corner else 0.0
			p.z += shift
			var root := Vector3(x * 0.82, 0.257, -0.22 + dz * 0.82)
			k.tint = Color("362421")
			k.tube([s * root, s * (p - Vector3.UP * 0.047)], [s.y * 0.028, s.y * 0.017], Kit.HERE, rubber, false, 0, 4)
			k.tint = Color("663827") if (col + row) % 3 else Color("83432b")
			var tip := _at(s, x, h - 0.074, p.z)
			var width := 0.013 if absf(x) > 0.31 else 0.020
			tip.basis = tip.basis.scaled_local(Vector3(width, 0.074, 0.0072))
			if corner:
				# Pull the inner half of each corner bead in. Retain both outer
				# vertices of the original cap for the sampled collision hull.
				tip.basis.x.z -= signf(x) * shift * s.z
			k.lathe([[0.40, 0], [1, 0.46], [1 if corner else 0.77, 1 if corner else 0.89], [0, 1]], tip, resin, 0, 4 if corner else 5)

static func _hand_cream(k: Kit, s: Vector3, m: Material) -> void:
	var bottle := Transform3D(Basis.from_scale(s / Vector3(38, 110, 26)), Vector3.ZERO)
	var ink := _care_print(s, false)
	# In millimetres, from the folded end down to the screw neck. The soft
	# shoulders are almost round. The full width is caught in the crimp.
	var section: Array[Vector3] = [
		Vector3(18.72, 104.45, 0.50), Vector3(18.70, 103.1, 0.77),
		Vector3(18.46, 100.5, 1.20), Vector3(18.04, 93.0, 3.48),
		Vector3(17.16, 80.0, 6.92), Vector3(16.06, 64.0, 9.48),
		Vector3(15.07, 47.0, 11.64), Vector3(13.55, 30.0, 12.82),
		Vector3(12.79, 22.4, 13.0), Vector3(12.49, 20.5, 12.84),
		Vector3(12.06, 19.4, 12.37), Vector3(10.23, 17.8, 10.28),
		Vector3(8.99, 17.24, 8.99), Vector3(8.64, 16.86, 8.64),
		Vector3(8.64, 14.52, 8.64)]
	var rows := section.size() - 1
	k.sheet(28, rows, func(u: float, v: float) -> Vector3:
		var ring := section[roundi(v * rows)]
		var x := sin(u * TAU)
		var z := cos(u * TAU)
		# Slight squeeze marks down both edges of the laminate.
		var fold := smoothstep(0.56, 0.96, absf(x)) * smoothstep(35.0, 84.0, ring.y)
		var crease := fold * (0.68 + 0.32 * sin(ring.y * 0.48 + x * 8.1))
		return Vector3(x * ring.x, ring.y, z * ring.z * (1.0 - 0.23 * crease)),
		bottle, ink, Vector2(0.078, 0.090))
	k.box(Vector3(38.0, 6.8, 1.64), bottle * Kit.put(0, 106.6, 0), ink, 0.29)
	# Rounded screw lid with a recessed underside, knurled barrel, narrow
	# metallic bead and a dark pressure seam just below the tube shoulder.
	k.tint = Color("24484e")
	k.lathe([[0, 0.54], [8.9, 0.54], [9.7, 0], [11.2, 0], [11.76, 0.40],
		[11.95, 1.05], [11.95, 1.63], [11.46, 1.98], [11.46, 11.20],
		[11.95, 11.49], [11.95, 13.72], [11.8, 14.36], [11.36, 14.84],
		[10.83, 15.0], [8.2, 15.0]], bottle, m, 0, 24)
	k.tint = Color("366369")
	_care_grip(k, bottle, m, 12.16, 1.82, 11.31, 32)
	k.tint = Color("191b23")
	k.lathe([[9.20, 14.84], [9.20, 15.49], [8.49, 15.60]], bottle, m, 0, 24)
	k.tint = Color.WHITE
	k.lathe([[11.80, 12.04], [12.08, 12.17], [12.08, 13.09], [11.80, 13.16]], bottle, ink, 0, 24)


static func _lip_balm(k: Kit, s: Vector3, m: Material) -> void:
	var stick := Transform3D(Basis.from_scale(s / Vector3(16, 67, 16)), Vector3.ZERO)
	var ink := _care_print(s, true)
	# Standing cap down. Both the cap and the twist wheel reach the roll
	# diameter, so they bear on the dresser when the cat bats the stick over.
	k.lathe([[0, 0.44], [5.65, 0.44], [6.16, 0], [7.18, 0], [7.73, 0.27],
		[8.0, 0.85], [7.84, 19.90], [7.76, 20.46], [7.58, 20.86],
		[7.0, 20.86]], stick, m, 0, 20)
	k.tint = Color("593c5e")
	k.lathe([[7.24, 20.67], [7.24, 21.56], [6.9, 21.74]], stick, m, 0, 20)
	k.tint = Color.WHITE
	k.lathe([[7.70, 17.99], [8.0, 18.12], [8.0, 19.24], [7.70, 19.32]], stick, ink, 0, 20)
	k.lathe([[7.04, 21.27], [7.56, 21.45], [7.69, 21.87], [7.69, 22.45],
		[7.37, 22.78], [7.37, 57.50], [7.18, 57.9], [7.18, 59.10]], stick, m, 0, 20)
	k.lathe([[7.30, 23.36], [7.51, 23.51], [7.51, 56.75], [7.30, 56.87]], stick, ink, 0, 20)
	k.tint = Color("865774")
	k.lathe([[7.26, 57.99], [7.3, 58.51], [6.97, 58.67]], stick, m, 0, 20)
	k.tint = Color.WHITE
	k.lathe([[6.9, 58.54], [7.75, 58.83], [7.93, 59.12], [7.93, 59.90],
		[7.34, 60.22], [7.34, 65.32], [7.85, 65.52], [7.85, 66.15],
		[7.27, 66.86], [6.74, 67], [6.16, 67], [5.54, 66.45], [0, 66.45]], stick, m, 0, 20)
	k.tint = Color("f0ddea")
	_care_grip(k, stick, m, 8.0, 60.05, 65.47, 24)
	k.tint = Color.WHITE
	k.lathe([[5.20, 66.34], [5.20, 66.53], [5.02, 66.70], [0, 66.70]], stick, ink, 0, 20)


## Four samples per flute. The sleeve's bevels disappear into the core
## above and below so neither end has an exposed open edge.
static func _care_grip(k: Kit, xf: Transform3D, m: Material, r: float, lo: float, hi: float, count: int) -> void:
	k.sheet(4 * count, 3, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 3)
		var crest := (roundi(u * count * 4) % 4) < 2
		var radius := r if crest else r - 0.38
		if row == 0 or row == 3: radius = r - 0.94
		var y := hi if row == 0 else (hi - 0.30 if row == 1 else (lo + 0.30 if row == 2 else lo))
		return Vector3(sin(u * TAU) * radius, y, cos(u * TAU) * radius),
		xf, m, Vector2(TAU * r * 0.001, (hi - lo) * 0.001))


static func _care_print(s: Vector3, stick: bool) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/hand_care.gdshader")
	ink.set_shader_parameter("balm", stick)
	ink.set_shader_parameter("to_mm", (Vector3(16, 67, 16) if stick else Vector3(38, 110, 26)) / s)
	return ink


## A small fan of five foiled petals links the atomisers and lacquer. Viewed from +Z.
static func _petals(k: Kit, at: Transform3D, r: float, m: Material) -> void:
	var was := k.frame
	for i in 5:
		var length := r * (1.0 - absf(i - 2.0) * 0.14)
		k.frame = was * at * Kit.put(0, 0, 0, 0, 0, (i - 2) * 29.0)
		k.quad(Vector3(0, length, 0), Vector3(r * 0.111, length * 0.58, 0),
			Vector3(0, r * 0.12, 0), Vector3(-r * 0.111, length * 0.58, 0), m)
	k.frame = was


static func _nail_polish(k: Kit, s: Vector3, c: Color) -> void:
	var enamel := Mats.of("gloss")
	var body := _at(s) * Kit.put(0, 0, 0, 15)
	# The raised glass foot stays clear even under the heavy, opaque lacquer.
	k.lathe([[0, 0], [0.451, 0], [0.5, 0.041], [0.5, 0.462], [0.473, 0.505],
		[0.305, 0.544], [0.278, 0.574], [0.221, 0.574], [0.22, 0.51], [0.418, 0.457],
		[0.418, 0.091], [0.37, 0.076], [0, 0.076]], body, Mats.of("glass"), 0, 12)
	k.tint = c.lerp(Color("c72c48"), 0.21)
	k.lathe([[0, 0.078], [0.37, 0.078], [0.414, 0.092], [0.414, 0.440],
		[0.405, 0.450], [0, 0.447]], body, enamel, 0, 12)
	k.tint = Color("251e20")
	k.lathe([[0.07, 0.426], [0.07, 0.544], [0.311, 0.544], [0.308, 0.613],
		[0.275, 0.979], [0.246, 1], [0, 1]], body, enamel, 0, 16)
	k.tint = Color("d6b079")
	k.lathe([[0.313, 0.573], [0.313, 0.593]], body, enamel, 0, 16)
	k.lathe([[0.153, 1.001], [0.132, 1.001]], body, enamel, 0, 12)
	# The counter faces +Z in the bottle's local frame.
	_petals(k, Kit.put(0, s.y * 0.235, s.z * 0.485), s.x * 0.175, enamel)


## Successive cut rings, including the bevels on the inside of the heel. Identical
## sections on the fluid and cavity leave a narrow border without overlapping facets.
static func _crystal(k: Kit, s: Vector3, cut: Array[Vector2], profile: Array, glass: Material) -> void:
	var last := PackedVector3Array()
	for j in profile.size():
		var ring := PackedVector3Array()
		var r: float = profile[j][0]
		var h: float = profile[j][1]
		for p in cut: ring.append(Vector3(p.x * r, h, p.y * r) * s)
		if j == 0:
			for i in range(1, ring.size() - 1, 2):
				k.quad(ring[0], ring[i + 2], ring[i + 1], ring[i], glass)
		else:
			for i in ring.size():
				k.quad(last[i - 1], last[i], ring[i], ring[i - 1], glass)
		last = ring
	for i in range(1, last.size() - 1, 2):
		k.quad(last[0], last[i], last[i + 1], last[i + 2], glass)


static func _perfume(k: Kit, s: Vector3, c: Color, filled: bool) -> void:
	var glass := Mats.of("glass").duplicate() as ShaderMaterial
	glass.resource_name = "glass"
	glass.shader = preload("res://shaders/house/perfume.gdshader")
	var amber := c.r > c.g
	var metal := Mats.of("brass" if amber else "brushed_metal")
	var enamel := Mats.of("gloss")
	var front := 0.329 if amber else 0.268
	var side := 0.28 if amber else 0.152
	var cut: Array[Vector2] = [
		Vector2(-front, -0.5), Vector2(front, -0.5), Vector2(0.433, -0.405), Vector2(0.5, -side),
		Vector2(0.5, side), Vector2(0.433, 0.405), Vector2(front, 0.5), Vector2(-front, 0.5),
		Vector2(-0.433, 0.405), Vector2(-0.5, side), Vector2(-0.5, -side), Vector2(-0.433, -0.405)]
	if filled:
		var dye := c.lerp(Color("f29b28") if amber else Color("43b4a0"), 0.56)
		var level := 0.418 if amber else 0.491
		# Only the fluid opts in to the absorption branch of the glass shader.
		k.tint = Color(dye.r, dye.g, dye.b, 0.47)
		_crystal(k, s, cut, [[0.773, 0.094], [0.842, 0.115], [0.842, level],
			[0.801, level - 0.008]], glass)
	k.tint = Color.WHITE
	var shoulder := 0.605 if amber else 0.543
	# A shallow push-up leaves just the cut perimeter touching the dresser.
	_crystal(k, s, cut, [[0.794, 0.013], [0.884, 0], [0.947, 0.005],
		[1, 0.038], [1, shoulder], [0.929, shoulder + 0.029],
		[0.425, 0.673], [0.346, 0.703], [0.346, 0.725], [0.26, 0.725], [0.26, 0.664],
		[0.849, shoulder - 0.013], [0.849, 0.114], [0.78, 0.092]], glass)
	# Curved pickup tube runs to a corner, clear of the paper label.
	k.tint = Color("dac9a9" if amber else "bfd3d1")
	k.tube([Vector3(0, 0.689, 0), Vector3(0.006, 0.55, 0.014), Vector3(0.115, 0.29, 0.049),
		Vector3(0.24, 0.116, 0.09)], 0.014, _at(s), enamel, false, 0, 6)
	_atomiser(k, s, metal, enamel, amber)
	_perfume_label(k, s, metal, enamel, amber)


static func _atomiser(k: Kit, s: Vector3, metal: Material, enamel: Material, amber: bool) -> void:
	# The crimp, stem and press button are circular on both bottle sizes.
	var r := minf(s.x * 0.209, s.z * 0.316)
	var pump := _at(Vector3(r, s.y, r))
	k.tint = Color("3b322a" if amber else "244842")
	k.lathe([[0, 0.546], [0.27, 0.546], [0.283, 0.694], [0.953, 0.694], [0.955, 0.713]], pump, enamel, 0, 12)
	k.tint = Color.WHITE
	k.lathe([[0.81, 0.676], [1, 0.689], [1, 0.769], [0.933, 0.78], [0.39, 0.78],
		[0.359, 0.79], [0.359, 0.851]], pump, metal, 0, 16)
	k.tint = Color("906c44" if amber else "66817c")
	k.lathe([[1.01, 0.708], [1.01, 0.727]], pump, metal, 0, 16)
	k.tint = Color.WHITE
	k.lathe([[0.35, 0.834], [0.694, 0.834], [0.756, 0.847], [0.756, 0.978],
		[0.703, 0.993], [0.628, 1], [0, 1]], pump, metal, 0, 16)
	var jet := Kit.put(0, 0.917 * s.y, -0.713 * r, 0, -90) * _at(Vector3.ONE * r)
	# The sideways jet has a ferrule, recessed dark seat and drilled outlet.
	k.lathe([[0.182, 0], [0.182, 0.083], [0.142, 0.122], [0.107, 0.122]], jet, metal, 0, 12)
	k.tint = Color("292423")
	k.lathe([[0.124, 0.105], [0.042, 0.105], [0.030, 0.091], [0, 0.091]], jet, enamel, 0, 10)


static func _perfume_label(k: Kit, s: Vector3, metal: Material, enamel: Material, amber: bool) -> void:
	var was := k.frame
	var r := s.x * 0.216
	k.frame = was * Kit.put(0, s.y * 0.329, -s.z * 0.5, 180)
	k.tint = Color.WHITE
	k.extrude(Kit.round_rect(r * 2.0, r * 1.86, r * 0.14, 2), 0.00036, Vector3(0, 0, 0.00013), metal, 0.00009)
	k.tint = Color("502e21" if amber else "21483f")
	var u := Vector3.RIGHT * r * 0.925
	var v := Vector3.UP * r * 0.855
	var o := Vector3.BACK * 0.00037
	k.quad(o - u + v, o + u + v, o + u - v, o - u - v, enamel)
	k.tint = Color.WHITE
	_petals(k, Kit.put(0, -r * 0.043, 0.00044), r * 0.80, metal)
	k.frame = k.frame * Kit.put(0, -r * 0.445, 0.00046, 0, 90)
	OfficeTech.stamp(k, Vector3.ZERO, "IRIS" if amber else "SAGE", Color("efe0bb"), r * 0.087, &"gloss")
	k.frame = was

## Cap a convex section sampled in order, omitting the repeated seam vertex.
static func _end_face(k: Kit, ring: PackedVector3Array, mat: Material) -> void:
	for i in range(1, ring.size() - 1, 2):
		k.quad(ring[0], ring[i], ring[i + 1], ring[i + 2], mat)


static func _soap(k: Kit, s: Vector3, c: Color) -> void:
	# A worn cake with a shallow pressed cartouche, rounded heel and narrow mould seam.
	var wax := Mats.of("plastic")
	k.tint = c
	var profile := [Vector2(0.62, 0), Vector2(0.768, 0), Vector2(0.89, 0.056),
		Vector2(0.979, 0.207), Vector2(0.993, 0.408), Vector2(1, 0.443), Vector2(0.992, 0.48),
		Vector2(0.967, 0.688), Vector2(0.90, 0.862), Vector2(0.786, 0.966),
		Vector2(0.62, 1), Vector2(0.53, 0.993), Vector2(0.462, 0.947), Vector2(0.424, 0.941)]
	var outline := func(u: float, v: float) -> Vector3:
		var p: Vector2 = profile[roundi(v * (profile.size() - 1))]
		var d := Vector2.from_angle(TAU * u)
		d = Vector2(signf(d.x) * pow(absf(d.x), 0.59), signf(d.y) * pow(absf(d.y), 0.59))
		return s * Vector3(d.x * p.x * 0.5, p.y, d.y * p.x * 0.5)
	k.sheet(24, profile.size() - 1, outline, Kit.HERE, wax, Vector2(1.62 * (s.x + s.z), s.y * 2.1))
	var top := PackedVector3Array()
	var bottom := PackedVector3Array()
	for i in 24:
		top.append(outline.call(i / 24.0, 1.0))
		bottom.append(outline.call((23 - i) / 24.0, 0.0))
	_end_face(k, bottom, wax)
	k.tint = c.darkened(0.12)
	_end_face(k, top, wax)
	# Low relief of a sprig pressed into the bar. Fold each leaf along its midrib.
	var was := k.frame
	k.frame = was * _at(s, 0, 0.941, 0) * Kit.put(0, 0, 0, -14)
	k.tint = c.lightened(0.22)
	var stem: Array[Vector3] = [Vector3(0, 0, 0.153), Vector3(-0.013, 0, 0.101),
		Vector3(-0.022, 0, 0.017), Vector3(-0.014, 0, -0.063), Vector3(0.004, 0, -0.104)]
	k.tube(stem, [0.002, 0.009, 0.009, 0.007, 0.004], Kit.HERE, wax, false, 0, 6)
	for j in 7:
		var root := stem[1 + (j >> 1)]
		var side := 1.0 if j % 2 == 0 else -1.0
		var tip := root + Vector3((0.114 - j * 0.006) * side, 0, -0.064)
		if j == 6: tip = Vector3(0.03, 0, -0.179)
		var across := Vector3(tip.z - root.z, 0, root.x - tip.x).normalized()
		k.sheet(2, 5, func(u: float, v: float) -> Vector3:
			var swell := sin(PI * v)
			var w := u * 2.0 - 1.0
			var point := root.lerp(tip, v) + across * w * (0.002 + 0.029 * swell)
			point.y = 0.028 * swell * (1.0 - absf(w)) - 0.0004
			return point, Kit.HERE, wax, Vector2(0.004, 0.008))
	k.frame = was


static func _shampoo(k: Kit, s: Vector3, c: Color) -> void:
	var blend := 0 if c.g > c.r else (2 if c.b > 0.6 else 1)
	var shell := ShaderMaterial.new()
	shell.shader = preload("res://shaders/house/shampoo.gdshader")
	shell.set_shader_parameter("blend_id", blend)
	var body := _at(s)
	k.tint = c
	# Keep the envelope sampled for the hull, including all four corners of
	# the moulded back panel. The front lettering follows the bottle itself.
	k.lathe([[0, 0.009], [0.388, 0.009], [0.412, 0], [0.45, 0], [0.50, 0.06],
		[0.50, 0.70], [0.28, 0.85], [0.25, 0.875], [0.25, 0.91], [0, 0.91]], body, shell, 0, 20)
	var cap := Mats.of("gloss")
	k.tint = c.lightened(0.045)
	_box(k, s, Vector3(0.50, 0.35, 0.10), Vector3(0, 0.43, -0.45), cap)
	var dark: Color = [Color("24483f"), Color("573c2c"), Color("545348")][blend]
	k.tint = dark
	k.lathe([[0.232, 0.890], [0.29, 0.890], [0.29, 0.896], [0.266, 0.901],
		[0.266, 0.943], [0.249, 0.947], [0.249, 0.953], [0.272, 0.957],
		[0.283, 0.978], [0.29, 1], [0.244, 1], [0.227, 0.994], [0, 0.994]], body, cap, 0, 16)
	k.tint = Color("c8b791")
	k.lathe([[0.269, 0.909], [0.269, 0.916]], body, cap, 0, 16)
	k.tint = Color("191f1e")
	k.lathe([[0.251, 0.947], [0.251, 0.953]], body, cap, 0, 16)
	# Small thumbnail recess and the catch lip above it.
	k.extrude(Kit.round_rect(s.x * 0.17, s.y * 0.027, 0.0024, 3), s.z * 0.043,
		Vector3(0, 0.935 * s.y, 0.25 * s.z), cap, 0.00015)
	k.tint = dark.lightened(0.22)
	k.extrude(Kit.round_rect(s.x * 0.134, s.y * 0.011, 0.001, 2), s.z * 0.032,
		Vector3(0, 0.953 * s.y, 0.26 * s.z), cap, 0.00008)
	# Split hinge knuckles at the back of the flip lid.
	for j in 3:
		k.tint = dark if j == 1 else c
		k.lathe([[0, 0], [0.0015, 0], [0.0015, s.x * 0.058], [0, s.x * 0.058]],
			Kit.put(s.x * (-0.089 + j * 0.060), s.y * 0.951, -s.z * 0.238, 0, 0, -90), cap, 0, 8)


## Section in the brush's rest frame. The upright adapter above still rotates
## the entire fitted result over the same 190 mm span.
static func _brush_point(section: Vector4, angle: float, s: Vector3) -> Vector3:
	var d := Vector2.from_angle(angle)
	var x := signf(d.x) * pow(absf(d.x), 0.645)
	var y := -signf(d.y) * pow(absf(d.y), 0.645)
	return s * Vector3(x * section.y, section.z + y * section.w, section.x)


static func _toothbrush(k: Kit, s: Vector3, c: Color) -> void:
	# Distance along the brush, half-width, centre height, half-thickness.
	var rail: Array[Vector4] = [
		Vector4(-0.500, 0.097, 0.155, 0.058), Vector4(-0.494, 0.296, 0.155, 0.124),
		Vector4(-0.478, 0.471, 0.155, 0.150), Vector4(-0.459, 0.500, 0.155, 0.155),
		Vector4(-0.365, 0.486, 0.155, 0.155), Vector4(-0.346, 0.432, 0.158, 0.145),
		Vector4(-0.318, 0.268, 0.142, 0.134), Vector4(-0.271, 0.194, 0.136, 0.129),
		Vector4(-0.212, 0.240, 0.16, 0.147), Vector4(-0.164, 0.326, 0.186, 0.181),
		Vector4(-0.104, 0.404, 0.209, 0.209), Vector4(0.013, 0.390, 0.218, 0.212),
		Vector4(0.146, 0.340, 0.204, 0.199), Vector4(0.322, 0.38, 0.215, 0.209),
		Vector4(0.427, 0.403, 0.224, 0.222), Vector4(0.48, 0.337, 0.219, 0.214),
		Vector4(0.496, 0.209, 0.21, 0.146), Vector4(0.5, 0.114, 0.21, 0.073)]
	var handle := Mats.of("gloss")
	k.tint = c
	k.sheet(12, rail.size() - 1, func(u: float, v: float) -> Vector3:
		return _brush_point(rail[roundi(v * (rail.size() - 1))], TAU * u, s),
		Kit.HERE, handle, Vector2(s.x * 2.4, s.z))
	var head := PackedVector3Array()
	var tail := PackedVector3Array()
	for i in 12:
		head.append(_brush_point(rail[0], TAU * (11 - i) / 12.0, s))
		tail.append(_brush_point(rail[-1], TAU * i / 12.0, s))
	_end_face(k, head, handle)
	_end_face(k, tail, handle)
	# Twin inlaid grips follow the changing handle cross-section, front and back.
	var grip := Mats.of("plastic")
	for side: float in [-1.0, 1.0]:
		k.tint = c.darkened(0.31)
		k.sheet(4, 7, func(u: float, v: float) -> Vector3:
			var j := roundi(v * 7)
			var end := j == 0 or j == 7
			var angle := (u - 0.5) * PI * (0.333333 if end else 0.666667)
			var lift := 0.019 if j == 0 else 0.013
			return _brush_point(rail[8 + j], angle - PI * 0.5 * side, s) + Vector3.UP * s.y * lift * side,
			Kit.HERE, grip, Vector2(0.009, 0.125))
		# A thumb pad on each face gives a grip whichever way the brush rests.
		k.tint = c.lightened(0.34)
		for j in 5:
			var t := (j + 0.6) / 5.2
			var middle := rail[10].lerp(rail[11], t)
			var line := []
			for i in 3:
				var angle := (i - 1) * PI / 6.0 - PI * 0.5 * side
				line.append(_brush_point(middle, angle, s) + Vector3.UP * s.y * 0.013 * side)
			k.tube(line, s.x * 0.029, Kit.HERE, grip, false, 0, 4)
	# Individual nylon tufts. Physical bore sizes avoid stretching a tuft by the
	# length of the handle. Tips fan apart and follow a shallow cleaning wave.
	for row in 8:
		for col in 4:
			var outer := col == 0 or col == 3
			var reach := 1.0 if row == 0 else 0.906 + 0.054 * cos(row * 1.01) + (0.039 if outer else 0.0)
			var x := (col - 1.5) * 0.201
			var z := -0.463 + row * 0.015
			var dye := Color("f4f2df")
			if (outer and row >= 5) or row == 0: dye = c.lightened(0.33)
			elif outer and row < 4: dye = Color("a6ccc0")
			# Three finer bundles per socket splay towards the ends.
			for strand in 3:
				var a := TAU * strand / 3.0 + 0.82 * row + 0.45 * col
				var dx := cos(a) * 0.043
				var dz := sin(a) * 0.0031
				var tuft := _at(s, x + dx * 0.65, 0.231, z + dz * 0.65)
				tuft.basis = tuft.basis.scaled_local(Vector3(0.035, reach - 0.231 - strand * 0.008, 0.0027))
				tuft.basis.y.z = s.z * ((row - 3.5) * 0.00145 + dz * 0.4)
				tuft.basis.y.x = s.x * (x * 0.098 + dx * 0.4)
				k.tint = dye.darkened(0.06 * strand)
				k.lathe([[0.8, 0], [1, 0.99], [0, 1]], tuft, grip, 0, 4)


static func _toothbrush_cup(k: Kit, s: Vector3, c: Color) -> void:
	var glaze := Mats.of("glazed_ceramic")
	var cup := _at(s)
	# Narrow unglazed standing ring. The ceramic wall flares very slightly
	# above it, with a rolled lip and a continuous return to the inside floor.
	k.tint = Color("c2a98e")
	k.lathe([[0, 0.018], [0.338, 0.018], [0.35, 0], [0.403, 0], [0.421, 0.027]],
		cup, glaze, 0, 24)
	k.tint = c
	k.lathe([[0.421, 0.027], [0.425, 0.071], [0.423, 0.089], [0.46, 0.605],
		[0.493, 0.92], [0.5, 0.965]], cup, glaze, 0, 24)
	k.tint = Color("eae1c9")
	k.lathe([[0.5, 0.965], [0.499, 0.986], [0.491, 0.998], [0.475, 1],
		[0.458, 0.99], [0.452, 0.965], [0.406, 0.222], [0.393, 0.161],
		[0.365, 0.139], [0, 0.139]], cup, glaze, 0, 24)
	k.lathe([[0.465, 0.625], [0.466, 0.636]], cup, glaze, 0, 24)
	k.lathe([[0.493, 0.887], [0.494, 0.898]], cup, glaze, 0, 24)
	# A hand-painted band of leaves follows the planar facets of the glaze.
	var was := k.frame
	for i in 12:
		var y := 0.766 + 0.012 * sin(3.7 * i)
		var radius := (0.46 + (y - 0.605) * 0.033 / 0.315) * cos(PI / 24.0)
		k.frame = was * Kit.put(0, 0, 0, 30 * i + 7.5) * Kit.put(0, s.y * y, s.x * radius + 0.00016, 0, 4.49)
		var h := s.y * (0.061 + 0.005 * cos(3.3 * i))
		var w := s.x * 0.048
		k.tint = Color("eae1c9") if i % 3 else Color("ced4b4")
		k.quad(Vector3(w * 0.75, h, 0), Vector3(w, h * 0.14, 0),
			Vector3(-w * 0.75, -h, 0), Vector3(-w, -h * 0.14, 0), glaze)
	k.frame = was

static func _rubber_duck(k: Kit, s: Vector3, m: Material) -> void:
	k.sphere(Vector3(0.5, 0.32, 0.41), _at(s, 0, 0.32, 0.09), m, 16)
	k.sphere(Vector3(0.30, 0.30, 0.26), _at(s, 0, 0.70, -0.14), m, 12)
	k.tint = Color(1, 0.45, 0.08)
	k.sphere(Vector3(0.22, 0.065, 0.15), _at(s, 0, 0.64, -0.35), m, 8)
	k.tint = Color(0.04, 0.04, 0.03)
	for x: float in [-0.22, 0.22]:
		k.sphere(Vector3(0.038, 0.04, 0.038), _at(s, x, 0.79, -0.30), m, 8)

static func _cotton_jar(k: Kit, s: Vector3, c: Color, filled: bool) -> void:
	var jar := _at(s)
	var glass := Mats.of("glass")
	# Thick bevelled heel, a rolled lip and the return down the inside wall.
	k.lathe([[0, 0.012], [0.38, 0.012], [0.415, 0], [0.445, 0], [0.479, 0.018],
		[0.488, 0.055], [0.488, 0.779], [0.478, 0.81], [0.479, 0.837],
		[0.46, 0.846], [0.448, 0.835], [0.453, 0.095], [0.425, 0.063], [0, 0.059]],
		jar, glass, 0, 24)
	if filled:
		var cotton := ShaderMaterial.new()
		cotton.shader = preload("res://shaders/house/cotton_wool.gdshader")
		# Three loosely compressed wads per layer. The upper three sit in
		# the gaps of the first layer, with a seventh nestling in the centre.
		for i in 7:
			var a := (i % 3) * TAU / 3 + (1.08 if i >= 3 else 0.0) + 0.2
			var y := 0.208 if i < 3 else 0.455 + 0.012 * cos(i * 1.9)
			var p := Vector3(0.21 * cos(a), y, 0.21 * sin(a))
			if i == 6: p = Vector3(0.02, 0.617, 0.024)
			k.tint = Color.WHITE.lerp(Color("ece5d4"), 0.3 + 0.28 * sin(i * 4.1))
			_wool(k, s, p, i, cotton)
	# The dark inner seal disappears into the skirt of the spun-metal lid.
	var lid := Mats.of("brushed_metal")
	k.tint = Color("3d4641")
	k.lathe([[0, 0.811], [0.45, 0.811], [0.481, 0.815], [0.482, 0.835]],
		jar, lid, 0, 24)
	k.tint = c.lightened(0.55)
	k.lathe([[0.455, 0.819], [0.491, 0.819], [0.50, 0.826], [0.495, 0.84],
		[0.495, 0.883], [0.482, 0.896], [0.449, 0.901], [0.401, 0.901],
		[0.388, 0.895], [0.361, 0.895], [0.341, 0.901], [0, 0.91]], jar, lid, 0, 24)
	k.tint = c.darkened(0.12)
	k.lathe([[0.497, 0.847], [0.497, 0.858]], jar, lid, 0, 24)
	k.lathe([[0.152, 0.905], [0.143, 0.92], [0.093, 0.922]], jar, lid, 0, 16)
	k.tint = c.lightened(0.62)
	k.lathe([[0.091, 0.906], [0.097, 0.923], [0.066, 0.939], [0.091, 0.955],
		[0.118, 0.964], [0.122, 0.979], [0.109, 0.992], [0, 1]], jar, lid, 0, 16)


static func _wool(k: Kit, s: Vector3, centre: Vector3, seed_index: int, cotton: Material) -> void:
	var phase := seed_index * 2.4
	var radii := Vector3(0.214, 0.170, 0.209) if seed_index < 6 else Vector3(0.243, 0.143, 0.219)
	var ball := func(u: float, v: float) -> Vector3:
		var a := TAU * u + phase
		var b := (v - 0.5) * 3.04
		var point := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
		point.y += 0.115 * cos(2.0 * a + phase) * cos(b)
		var lumps := 0.083 * sin(a * 3.0 + phase) + 0.074 * cos(5.0 * b + a * 2.0 - phase)
		var p := centre + point * radii * (1.0 + lumps * cos(b))
		# Compress against the glass base and leave room for the loose fibres.
		var plan := Vector2(p.x, p.z).limit_length(0.436)
		return Vector3(plan.x, maxf(p.y, 0.059), plan.y) * s
	k.sheet(12, 8, ball, Kit.HERE, cotton, Vector2(0.175, 0.092))
	var top := PackedVector3Array()
	var bottom := PackedVector3Array()
	for i in 12:
		top.append(ball.call(i / 12.0, 1.0))
		bottom.append(ball.call((11 - i) / 12.0, 0.0))
	_end_face(k, top, cotton)
	_end_face(k, bottom, cotton)
	# Lay a few stray loops over the shoulders, anchored on the mesh edges.
	for j in 5:
		var u := (2 * j + seed_index) / 12.0
		var v := (3 + (j + seed_index) % 4) / 8.0
		var a: Vector3 = ball.call(u, v)
		var b: Vector3 = ball.call(u + 1.0 / 12.0, v)
		var mid := a.lerp(b, 0.47)
		mid += (mid - centre * s).normalized() * 0.00067
		k.tube([a.lerp(centre * s, 0.024), mid, b.lerp(centre * s, 0.024)],
			0.00011, Kit.HERE, cotton, false, 0, 3)

static func _paper_roll(k: Kit, s: Vector3, m: Material) -> void:
	var paper := Mats.of("paper")
	# The core is open all the way through; concentric end rings suggest wound sheets.
	k.lathe([[0.17, 0], [0.5, 0], [0.5, 1], [0.17, 1], [0.17, 0]], _at(s, 0, 0, 0.10) * Transform3D(Basis.from_scale(Vector3(1, 1, 0.8)), Vector3.ZERO), paper, 0.0, 24)
	k.tint = Color(0.55, 0.40, 0.26)
	k.lathe([[0.17, 0], [0.17, 1], [0.18, 1], [0.18, 0]], _at(s, 0, 0, 0.10) * Transform3D(Basis.from_scale(Vector3(1, 1, 0.8)), Vector3.ZERO), m, 0.0, 20)
	k.tint = Color(0.88, 0.86, 0.82)
	for r: float in [0.27, 0.36, 0.44]:
		k.lathe([[r, 1], [r + 0.003, 1]], _at(s, 0, 0, 0.10) * Transform3D(Basis.from_scale(Vector3(1, 1, 0.8)), Vector3.ZERO), paper, 0.0, 24)
	k.tint = Color.WHITE
	k.sheet(4, 5, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 0.65, 0.02 + 0.70 * (1 - v) * (1 - v), -0.28 - 0.22 * v), _at(s), paper, Vector2(0.1, 0.1), 0.001)

static func _umbrella(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0.19], [0.2, 0.20], [0.45, 0.38], [0.5, 0.72], [0.18, 0.95], [0, 1]], _at(s), m, 0.0, 12)
	k.tint = Color(0.58, 0.58, 0.62)
	for i in 6:
		var a := TAU * i / 6.0
		k.tube([Vector3(cos(a) * 0.18, 0.22, sin(a) * 0.18), Vector3(cos(a) * 0.49, 0.72, sin(a) * 0.49), Vector3(0, 1, 0)], 0.006, _at(s), m, false, 0, 4)
	k.tint = Color(0.35, 0.35, 0.38)
	k.lathe([[0.46, 0.56], [0.46, 0.59]], _at(s), m, 0.0, 12)
	k.tint = Color.WHITE
	k.tube([Vector3(0, 0.24, 0), Vector3(0, 0.065, 0), Vector3(0.18, 0.035, 0), Vector3(0.35, 0.065, 0), Vector3(0.35, 0.11, 0)], 0.035, _at(s), Mats.of("walnut"), false, 1, 8)

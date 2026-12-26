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
		&"soap": _soap(k, s, m)
		&"shampoo": _shampoo(k, s, m)
		&"toothbrush": _toothbrush(k, s, m)
		&"toothbrush_cup": _toothbrush_cup(k, s, m)
		&"rubber_duck": _rubber_duck(k, s, m)
		&"cotton_jar": _cotton_jar(k, s, m)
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
	k.extrude([[-0.32, 0.14], [0.32, 0.14], [0.5, 0.97], [-0.5, 0.97]], 0.92, _at(s), m, 0.02)
	_box(k, s, Vector3(1, 0.03, 1), Vector3(0, 0.985, 0), m)
	k.tint = Color(0.85, 0.84, 0.8)
	_box(k, s, Vector3(0.64, 0.14, 0.92), Vector3(0, 0.07, 0), m)
	_box(k, s, Vector3(0.56, 0.30, 0.012), Vector3(0, 0.53, -0.466), m)

static func _lip_balm(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0], [0.5, 0], [0.5, 0.32], [0.46, 0.33], [0.46, 1], [0, 1]], _at(s), m, 0.0, 16)
	k.tint = Color(0.86, 0.83, 0.73)
	k.lathe([[0.465, 0.34], [0.465, 0.70]], _at(s), m, 0.0, 16)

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

static func _soap(k: Kit, s: Vector3, m: Material) -> void:
	k.slab(Vector3(1, 1, 1), 0.23, _at(s, 0, 0.5, 0), m, 0.10)
	k.tint = Color(0.85, 0.85, 0.8)
	k.slab(Vector3(0.50, 0.008, 0.36), 0.12, _at(s, 0, 1, 0), m, 0.0)

static func _shampoo(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0], [0.45, 0], [0.5, 0.06], [0.5, 0.70], [0.28, 0.85], [0.25, 0.91], [0, 0.91]], _at(s), m, 0.0, 20)
	k.tint = Color(0.24, 0.25, 0.23)
	k.lathe([[0, 0.89], [0.29, 0.89], [0.29, 1], [0, 1]], _at(s), m, 0.0, 16)
	k.tint = Color(0.94, 0.91, 0.79)
	_box(k, s, Vector3(0.50, 0.35, 0.02), Vector3(0, 0.43, -0.49), m)

static func _toothbrush(k: Kit, s: Vector3, m: Material) -> void:
	k.slab(Vector3(0.68, 0.24, 0.78), 0.12, _at(s, 0, 0.12, 0.11), m, 0.02)
	k.slab(Vector3(1, 0.24, 0.24), 0.10, _at(s, 0, 0.12, -0.38), m, 0.02)
	var white := Mats.of("plastic")
	for i in 15:
		var x := (i % 3 - 1) * 0.28
		var z := -0.47 + (i / 3) * 0.045
		k.tube([Vector3(x, 0.24, z), Vector3(x, 1, z)], 0.055, _at(s), white, false, 0, 5)

static func _toothbrush_cup(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0], [0.42, 0], [0.5, 1], [0.46, 1], [0.38, 0.07], [0, 0.07]], _at(s), m, 0.0, 24)

static func _rubber_duck(k: Kit, s: Vector3, m: Material) -> void:
	k.sphere(Vector3(0.5, 0.32, 0.41), _at(s, 0, 0.32, 0.09), m, 16)
	k.sphere(Vector3(0.30, 0.30, 0.26), _at(s, 0, 0.70, -0.14), m, 12)
	k.tint = Color(1, 0.45, 0.08)
	k.sphere(Vector3(0.22, 0.065, 0.15), _at(s, 0, 0.64, -0.35), m, 8)
	k.tint = Color(0.04, 0.04, 0.03)
	for x: float in [-0.22, 0.22]:
		k.sphere(Vector3(0.038, 0.04, 0.038), _at(s, x, 0.79, -0.30), m, 8)

static func _cotton_jar(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0], [0.5, 0], [0.5, 0.86], [0.46, 0.86], [0.46, 0.06], [0, 0.06]], _at(s), Mats.of("glass"), 0.0, 20)
	var cotton := Mats.of("cotton")
	for i in 6:
		k.sphere(Vector3(0.22, 0.16, 0.22), _at(s, cos(i * 2.4) * 0.20, 0.23 + (i / 3) * 0.27, sin(i * 2.4) * 0.20), cotton, 8)
	k.lathe([[0, 0.86], [0.5, 0.86], [0.5, 0.93], [0.12, 0.93], [0.12, 1], [0, 1]], _at(s), m, 0.0, 20)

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

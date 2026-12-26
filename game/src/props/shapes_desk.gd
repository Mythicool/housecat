class_name PropShapesDesk
extends RefCounted
## Fractional object coordinates keep all details proportional when a room requests a different size.

const SIZES := {
	&"binder": Vector3(0.065, 0.29, 0.245), &"box": Vector3(0.16, 0.24, 0.16),
	&"storage_box": Vector3(0.40, 0.245, 0.25), &"parcel": Vector3(0.28, 0.32, 0.34),
	&"light_bulb_box": Vector3(0.10, 0.15, 0.10), &"tape": Vector3(0.055, 0.02, 0.055),
	&"sticky_notes": Vector3(0.076, 0.009, 0.076), &"calculator": Vector3(0.08, 0.012, 0.13),
	&"stapler": Vector3(0.04, 0.035, 0.12), &"pen_cup": Vector3(0.065, 0.11, 0.065),
	&"scissors_case": Vector3(0.09, 0.045, 0.20), &"tin_can": Vector3(0.07, 0.085, 0.07),
	&"coin": Vector3(0.017, 0.002, 0.017), &"bell": Vector3(0.045, 0.055, 0.045),
	&"detergent_bottle": Vector3(0.085, 0.23, 0.08), &"spray_bottle": Vector3(0.065, 0.23, 0.075),
	&"brush": Vector3(0.09, 0.035, 0.045),
}

const COLORS := {
	&"binder": Color(0.31, 0.38, 0.36), &"box": Color(0.67, 0.45, 0.29),
	&"storage_box": Color(0.89, 0.87, 0.81), &"parcel": Color(0.68, 0.49, 0.31),
	&"light_bulb_box": Color(0.25, 0.36, 0.52), &"tape": Color(0.73, 0.59, 0.35),
	&"sticky_notes": Color(0.89, 0.80, 0.45), &"calculator": Color(0.19, 0.20, 0.19),
	&"stapler": Color(0.15, 0.17, 0.18), &"pen_cup": Color(0.89, 0.87, 0.81),
	&"scissors_case": Color(0.35, 0.19, 0.12), &"tin_can": Color(0.34, 0.42, 0.32),
	&"coin": Color(0.76, 0.64, 0.38), &"bell": Color(0.26, 0.14, 0.07),
	&"detergent_bottle": Color(0.71, 0.75, 0.49), &"spray_bottle": Color(0.36, 0.51, 0.53),
	&"brush": Color(0.65, 0.48, 0.28),
}

class FittedKit extends Kit:
	var parts: Array[Dictionary] = []
	var body: Material                ## white. Parts of it without a tint get the colour of the thing, a tint is a colour of its own: a white label stays white on a red folder
	var skin := Color.WHITE
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)

	func raw(mat: Variant, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, t: PackedVector4Array, uv: PackedVector2Array, tri: PackedVector3Array) -> void:
		for p: Vector3 in xf * v:
			low = low.min(p)
			high = high.max(p)
		parts.append({"mat": mat, "xf": xf, "v": v, "n": n, "t": t, "uv": uv, "tri": tri, "tint": skin if mat == body and tint == Color.WHITE else tint})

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
	var m := Mats.of("plastic")
	var target := k
	var fitted := FittedKit.new()
	fitted.body = m
	fitted.skin = c
	k = fitted
	k.tint = Color.WHITE
	match kind:
		&"binder": _binder(k, s, m)
		&"box": _box_shape(k, s, m)
		&"storage_box": _storage_box(k, s, m)
		&"parcel": _parcel(k, s, m)
		&"light_bulb_box": _light_bulb_box(k, s, m)
		&"tape": _tape(k, s, m)
		&"sticky_notes": _sticky_notes(k, s, m)
		&"calculator": _calculator(k, s, m)
		&"stapler": _stapler(k, s, m)
		&"pen_cup": _pen_cup(k, s, m, clampi(int(o.get("count", 7)), 5, 7))
		&"scissors_case": _scissors_case(k, s, m)
		&"tin_can": _tin_can(k, s, m)
		&"coin": _coin(k, s, m)
		&"bell": _bell(k, s, m)
		&"detergent_bottle": _detergent_bottle(k, s, m)
		&"spray_bottle": _spray_bottle(k, s, m)
		&"brush": _brush(k, s, m)
		_:
			return false
	fitted.append_to(target, s)
	return true

static func _at(s: Vector3, x := 0.0, y := 0.0, z := 0.0) -> Transform3D:
	return Transform3D(Basis.from_scale(s), Vector3(x, y, z) * s)

static func _box(k: Kit, s: Vector3, dims: Vector3, p: Vector3, m: Material) -> void:
	k.box(dims, _at(s, p.x, p.y, p.z), m, 0.0)

static func _label(k: Kit, s: Vector3, y: float, z: float, m: Material) -> void:
	# Marks are geometry, so labels need neither a font nor a texture file.
	k.tint = Color(0.95, 0.92, 0.83)
	_box(k, s, Vector3(0.55, 0.28, 0.003), Vector3(0, y, z), m)
	k.tint = Color(0.15, 0.16, 0.14)
	for i in 3:
		_box(k, s, Vector3(0.35 - i * 0.06, 0.012, 0.004), Vector3(-0.04, y + 0.07 - i * 0.065, z - 0.003), m)
	k.tint = Color.WHITE

static func _binder(k: Kit, s: Vector3, m: Material) -> void:
	for x: float in [-0.47, 0.47]:
		_box(k, s, Vector3(0.06, 1, 1), Vector3(x, 0.5, 0), m)
	_box(k, s, Vector3(0.90, 1, 0.05), Vector3(0, 0.5, -0.475), m)
	k.tint = Color(0.94, 0.91, 0.81)
	_box(k, s, Vector3(0.80, 0.95, 0.91), Vector3(0, 0.50, 0.02), m)
	_label(k, s, 0.67, -0.502, m)
	# the ring for the finger: round and of its own size, whatever the size of the folder. The hole behind it is dark
	var r := minf(s.x * 0.24, 0.0135)
	var at := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.17, -0.5) * s)
	k.tint = Color(0.06, 0.055, 0.05)
	k.lathe([[r * 0.80, 0.0004], [0, 0.0004]], at, m, 0.0, 20)
	k.tint = Color.WHITE
	k.lathe([[r, 0], [r, 0.0006], [r * 0.93, 0.0020], [r * 0.80, 0.0022], [r * 0.72, 0.0012], [r * 0.72, 0]], at, Mats.of("brushed_metal"), 0.0002, 24)

static func _box_shape(k: Kit, s: Vector3, m: Material) -> void:
	_box(k, s, Vector3(1, 1, 1), Vector3(0, 0.5, 0), m)
	_label(k, s, 0.55, -0.502, m)
	k.tint = Color(0.53, 0.47, 0.37)
	_box(k, s, Vector3(0.006, 0.004, 0.98), Vector3(0, 1, 0), m)
	_box(k, s, Vector3(0.98, 0.005, 0.005), Vector3(0, 0.92, -0.501), m)

static func _storage_box(k: Kit, s: Vector3, m: Material) -> void:
	_box(k, s, Vector3(0.97, 0.88, 0.97), Vector3(0, 0.44, 0), m)
	_box(k, s, Vector3(1, 0.10, 1), Vector3(0, 0.95, 0), m)
	k.tint = Color(0.3, 0.28, 0.24)
	_box(k, s, Vector3(0.24, 0.08, 0.006), Vector3(0, 0.75, -0.488), m)
	_label(k, s, 0.40, -0.49, m)

static func _parcel(k: Kit, s: Vector3, m: Material) -> void:
	_box(k, s, Vector3(1, 1, 1), Vector3(0, 0.5, 0), m)
	k.tint = Color(0.76, 0.61, 0.38)
	_box(k, s, Vector3(0.16, 0.003, 1), Vector3(0, 1, 0), m)
	for z: float in [-0.5, 0.5]:
		_box(k, s, Vector3(0.16, 1, 0.003), Vector3(0, 0.5, z), m)
	_label(k, s, 0.55, -0.504, m)
	k.tint = Color(0.1, 0.1, 0.1)
	for i in 13:
		_box(k, s, Vector3(0.006 + (i % 3) * 0.003, 0.045, 0.003), Vector3(-0.23 + i * 0.023, 0.45, -0.511), m)
	k.tint = Color(0.95, 0.92, 0.83)
	k.sheet(2, 3, func(u: float, v: float) -> Vector3:
		return Vector3(0.12 + u * 0.15, 0.67 + v * 0.04, -0.509 - v * v * 0.025), _at(s), m, Vector2(0.04, 0.02), 0.001)

static func _light_bulb_box(k: Kit, s: Vector3, m: Material) -> void:
	_box_shape(k, s, m)
	k.tint = Color(0.98, 0.87, 0.53)
	k.sphere(Vector3(0.18, 0.13, 0.005), _at(s, 0, 0.31, -0.508), m, 12)
	_box(k, s, Vector3(0.14, 0.09, 0.01), Vector3(0, 0.17, -0.508), m)

static func _tape(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0.32, 0], [0.5, 0], [0.5, 1], [0.32, 1], [0.32, 0]], _at(s), m, 0.0, 24)
	k.tint = Color(0.8, 0.73, 0.58)
	k.lathe([[0.30, 0], [0.32, 0], [0.32, 1], [0.30, 1], [0.30, 0]], _at(s), m, 0.0, 24)
	k.tint = Color(0.92, 0.88, 0.74)
	k.lathe([[0.45, 1], [0.454, 1]], _at(s), m, 0.0, 24)

static func _sticky_notes(k: Kit, s: Vector3, m: Material) -> void:
	_box(k, s, Vector3(1, 1, 1), Vector3(0, 0.5, 0), m)
	k.tint = Color(0.74, 0.63, 0.30)
	for i in 7:
		_box(k, s, Vector3(0.98, 0.012, 0.003), Vector3(0, 0.10 + i * 0.12, -0.501), m)
	# somebody was on the telephone and drew somebody
	k.tint = Color(0.10, 0.12, 0.30)
	var face := []
	for q: Vector2 in [Vector2(-14, -2), Vector2(-16, -16), Vector2(-9, -11), Vector2(0, -12.5), Vector2(9, -11), Vector2(16, -16), Vector2(14, -2), Vector2(9, 8), Vector2(0, 10.5), Vector2(-9, 8), Vector2(-14, -2)]: face.append(Vector3(q.x * 0.001, s.y, -q.y * 0.001))          # upright for whoever sits before it, that is at -z
	k.tube(face, 0.0005, Kit.HERE, m, false, 0, 4)
	for side: float in [-1.0, 1.0]:
		k.cylinder(0.0012, 0.0004, Vector3(side * 0.006, s.y, 0.003), m, 0.0)
		k.tube([Vector3(0, s.y, -0.0020), Vector3(side * 0.0022, s.y, -0.0046), Vector3(side * 0.0050, s.y, -0.0034)], 0.0004, Kit.HERE, m, true, 0, 4)
		for z: float in [0.0, 0.0030]: k.rod(Vector3(side * 0.0100, s.y, -0.0010 - z), Vector3(side * 0.0230, s.y, 0.0010 - z * 1.8), 0.0003, m, 0)

static func _calculator(k: Kit, s: Vector3, m: Material) -> void:
	k.slab(Vector3(1, 0.7, 1), 0.08, _at(s, 0, 0.35, 0), m, 0.02)
	var detail := Mats.of("plastic")
	k.tint = Color(0.15, 0.22, 0.18)
	_box(k, s, Vector3(0.79, 0.025, 0.23), Vector3(0, 0.71, -0.31), detail)
	k.tint = Color(0.04, 0.07, 0.05)
	for i in 5:
		for j in 3:
			_box(k, s, Vector3(0.065, 0.01, 0.008), Vector3(0.29 - i * 0.12, 0.73, -0.37 + j * 0.055), detail)
	for i in 20:
		k.tint = Color(0.65, 0.64, 0.58) if i < 16 else Color(0.66, 0.24, 0.12)
		_box(k, s, Vector3(0.16, 0.28, 0.11), Vector3((i % 4 - 1.5) * 0.22, 0.86, -0.08 + (i / 4) * 0.12), detail)

static func _stapler(k: Kit, s: Vector3, m: Material) -> void:
	k.slab(Vector3(1, 0.16, 1), 0.12, _at(s, 0, 0.08, 0), m, 0.02)
	var metal := Mats.of("brushed_metal")
	_box(k, s, Vector3(0.60, 0.12, 0.77), Vector3(0, 0.34, -0.03), metal)
	_box(k, s, Vector3(0.70, 0.70, 0.16), Vector3(0, 0.50, 0.38), m)
	k.slab(Vector3(0.94, 0.25, 0.94), 0.13, _at(s, 0, 0.875, 0), m, 0.03)
	_box(k, s, Vector3(0.50, 0.01, 0.12), Vector3(0, 0.17, -0.34), metal)

static func _pen_cup(k: Kit, s: Vector3, m: Material, count: int) -> void:
	# The requested box includes the pens, so the cup ends below the tips.
	k.lathe([[0, 0], [0.45, 0], [0.5, 0.63], [0.46, 0.63], [0.41, 0.06], [0, 0.06]], _at(s), m, 0.0, 20)
	var pen := Mats.of("plastic")
	for i in count:
		var a := i * 2.4
		var x := cos(a) * 0.26
		var z := sin(a) * 0.26
		var h := 1.0 - (i % 3) * 0.045
		k.tint = Color(0.12 + (i % 3) * 0.22, 0.16 + (i % 2) * 0.30, 0.35)
		k.tube([Vector3(x, 0.15, z), Vector3(x, h, z)], 0.035, _at(s), pen, false, 0, 6)
		k.tint = Color(0.8, 0.78, 0.70)
		_box(k, s, Vector3(0.018, 0.14, 0.014), Vector3(x + 0.035, h - 0.1, z), pen)

static func _scissors_case(k: Kit, s: Vector3, m: Material) -> void:
	k.extrude([[-0.5, -0.5], [0.5, -0.5], [0.46, -0.1], [0.10, 0.5], [-0.10, 0.5], [-0.46, -0.1]], 1, _at(s, 0, 0.5, 0) * Kit.put(0, 0, 0, 0, -90), m, 0.01)
	k.tint = Color(0.85, 0.74, 0.52)
	for i in 12:
		var z := -0.46 + i * 0.081
		var x := 0.43 * (0.5 + z) + 0.03
		for side: float in [-1, 1]:
			_box(k, s, Vector3(0.018, 0.02, 0.022), Vector3(side * x, 0.98, z), m)
	k.tint = Color(0.26, 0.22, 0.18)
	_box(k, s, Vector3(0.7, 0.01, 0.025), Vector3(0, 1, 0.30), m)

static func _tin_can(k: Kit, s: Vector3, m: Material) -> void:
	var metal := Mats.of("brushed_metal")
	k.lathe([[0, 0], [0.5, 0], [0.5, 0.05], [0.47, 0.06], [0.47, 0.94], [0.5, 0.95], [0.5, 1], [0, 1]], _at(s), metal, 0.0, 24)
	for y: float in [0.18, 0.24, 0.76, 0.82]:
		k.lathe([[0.47, y], [0.48, y + 0.012], [0.47, y + 0.024]], _at(s), metal, 0.0, 24)
	k.lathe([[0.47, 0.30], [0.47, 0.70]], _at(s), m, 0.0, 24)
	k.lathe([[0.37, 1], [0.38, 1]], _at(s), metal, 0.0, 24)

static func _coin(k: Kit, s: Vector3, m: Material) -> void:
	# A low-sided rim and shallow relief stay below the tiny-object triangle budget.
	var metal := Mats.of("brass")
	k.lathe([[0, 0], [0.5, 0], [0.5, 1], [0.42, 1], [0.42, 0.8], [0, 0.8]], _at(s), metal, 0.0, 16)
	k.lathe([[0, 0.8], [0.19, 0.8], [0.19, 0.94], [0, 0.94]], _at(s), metal, 0.0, 8)
	k.tint = Color(0.62, 0.56, 0.43)
	for i in 10:
		var a := TAU * i / 10.0
		_box(k, s, Vector3(0.035, 0.4, 0.035), Vector3(cos(a) * 0.48, 0.5, sin(a) * 0.48), m)

static func _bell(k: Kit, s: Vector3, m: Material) -> void:
	var brass := Mats.of("brass")
	k.lathe([[0.45, 0], [0.5, 0.04], [0.37, 0.16], [0.25, 0.48], [0.08, 0.58], [0.04, 0.52], [0.21, 0.43], [0.33, 0.12], [0.43, 0]], _at(s), brass, 0.0, 20)
	k.lathe([[0, 0.54], [0.09, 0.54], [0.12, 0.91], [0.09, 1], [0, 1]], _at(s), m, 0.0, 12)
	k.sphere(Vector3(0.09, 0.06, 0.09), _at(s, 0, 0.07, 0), brass, 8)

static func _detergent_bottle(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0], [0.45, 0], [0.5, 0.08], [0.5, 0.63], [0.31, 0.82], [0.22, 0.87], [0, 0.87]], _at(s), m, 0.0, 20)
	k.tint = Color(0.32, 0.38, 0.22)
	k.lathe([[0, 0.84], [0.25, 0.84], [0.25, 1], [0, 1]], _at(s), m, 0.0, 16)
	for i in 12:
		var a := TAU * i / 12.0
		_box(k, s, Vector3(0.018, 0.10, 0.018), Vector3(cos(a) * 0.25, 0.92, sin(a) * 0.25), m)
	_label(k, s, 0.40, -0.50, m)

static func _spray_bottle(k: Kit, s: Vector3, m: Material) -> void:
	k.lathe([[0, 0], [0.43, 0], [0.5, 0.07], [0.5, 0.54], [0.20, 0.74], [0.17, 0.82], [0, 0.82]], _at(s), m, 0.0, 20)
	k.tint = Color(0.88, 0.87, 0.78)
	_box(k, s, Vector3(0.36, 0.12, 0.40), Vector3(0, 0.85, 0), m)
	_box(k, s, Vector3(0.30, 0.10, 0.65), Vector3(0, 0.95, -0.15), m)
	k.tube([Vector3(0, 0.91, -0.28), Vector3(0, 0.81, -0.37), Vector3(0, 0.75, -0.29)], 0.035, _at(s), m, false, 0, 5)
	k.tint = Color(0.1, 0.11, 0.1)
	_box(k, s, Vector3(0.10, 0.035, 0.01), Vector3(0, 0.95, -0.48), m)
	_label(k, s, 0.35, -0.50, m)

static func _brush(k: Kit, s: Vector3, m: Material) -> void:
	k.slab(Vector3(1, 0.32, 1), 0.15, _at(s, 0, 0.84, 0), m, 0.02)
	var bristle := Mats.of("rubber")
	k.tint = Color(0.72, 0.62, 0.44)
	for i in 45:
		var x := (i % 9 - 4) * 0.10
		var z := (i / 9 - 2) * 0.18
		k.tube([Vector3(x, 0, z), Vector3(x, 0.69, z)], 0.028, _at(s), bristle, false, 0, 4)

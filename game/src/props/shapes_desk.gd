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
		&"brush": _brush(k, s, c)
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

## Keep the support rings, rear panel corners and upper lands sampled by
## PropLooks._hull. Step the label well inwards between the heel and shoulder.
static func _laundry_body(k: Kit, s: Vector3, m: Material, product: int) -> void:
	var spray := product == 1
	var foot := 0.43 if spray else 0.45
	var heel := 0.07 if spray else 0.08
	var shoulder := 0.54 if spray else 0.63
	var top := 0.489 if spray else (0.531 if product == 2 else 0.517)
	k.lathe([[0, 0.012], [foot - 0.084, 0.012], [foot - 0.054, 0], [foot, 0],
		[0.50, heel], [0.498, heel + 0.01], [0.487, heel + 0.022], [0.487, top]],
		_at(s), m, 0.0, 20)
	# A flat moulded panel on the rear, bedded into the wall. Staggered
	# lines of directions and the short bars of the batch mark.
	var y := 0.35 if spray else 0.40
	# Roll into the cylindrical wall on all four sides of the panel.
	var panel: Array[Vector2] = [
		Vector2(-0.38, -0.264), Vector2(-0.348, -0.373), Vector2(-0.275, -0.5015),
		Vector2(-0.244, -0.5015), Vector2(0.244, -0.5015), Vector2(0.275, -0.5015),
		Vector2(0.348, -0.373), Vector2(0.38, -0.264)]
	var rolls: Array[Vector3] = [
		Vector3(-0.215, 0.68, 0.80), Vector3(-0.174, 0.9, 0.958),
		Vector3(-0.14, 1, 1), Vector3(-0.13, 1, 1), Vector3(0.13, 1, 1),
		Vector3(0.14, 1, 1), Vector3(0.157, 0.934, 0.965),
		Vector3(0.187, 0.58, 0.88), Vector3(0.216, 0.14, 0.70)]
	k.sheet(panel.size() - 1, rolls.size() - 1, func(u: float, v: float) -> Vector3:
		var p := panel[roundi(u * (panel.size() - 1))]
		var q := rolls[roundi(v * (rolls.size() - 1))]
		return Vector3(p.x * q.y, y + q.x, p.y * q.z) * s,
		Kit.HERE, m, Vector2(s.x, s.y * 0.4))
	k.tint = Color("e8e2ca")
	_box(k, s, Vector3(0.492, 0.26, 0.0015), Vector3(0, y, -0.502), m)
	k.tint = Color("46554e")
	for i in 5:
		var width := 0.30 + 0.08 * cos(i * 1.7)
		_box(k, s, Vector3(width, 0.006, 0.003), Vector3(0.201 - width * 0.5, y + 0.094 - 0.024 * i, -0.5035), m)
	for i in 13:
		_box(k, s, Vector3(0.007 + 0.0038 * (i % 3), 0.048, 0.003),
			Vector3(0.196 - i * 0.020, y - 0.068, -0.5035), m)
	k.tint = Color.WHITE
	# The left side draws in around the handle on the jugs. The opposite
	# shoulder and front still sit on the original 20-sided section.
	if spray:
		k.lathe([[0.487, top], [0.49, 0.505], [0.50, 0.515], [0.50, shoulder]],
			_at(s), m, 0.0, 20)
	else:
		# Height, left and right radii, depth.
		var rings: Array[Vector4] = [
			Vector4(top, 0.487, 0.487, 0.487), Vector4(0.541, 0.488, 0.496, 0.496),
			Vector4(0.55, 0.448, 0.499, 0.499), Vector4(0.572, 0.251, 0.499, 0.499),
			Vector4(0.599, 0.123, 0.50, 0.50), Vector4(shoulder, 0.087, 0.50, 0.50),
			Vector4(0.705, 0.064, 0.433, 0.422), Vector4(0.765, 0.085, 0.362, 0.334),
			Vector4(0.802, 0.133, 0.303, 0.275), Vector4(0.825, 0.202, 0.235, 0.226),
			Vector4(0.844, 0.214, 0.214, 0.214)]
		k.sheet(20, rings.size() - 1, func(u: float, v: float) -> Vector3:
			var q := rings[roundi(v * (rings.size() - 1))]
			var d := Vector2.from_angle(u * TAU)
			return Vector3(d.x * (q.y if d.x < 0 else q.z), q.x, d.y * q.w) * s,
			Kit.HERE, m, Vector2(PI * s.x, 0.4 * s.y))
	var bottom := 0.147 if spray else (0.108 if product == 2 else 0.121)
	_laundry_label(k, s, bottom, 0.442 if spray else top - 0.008, product)


## Each strip matches one facet of the wall. Setting shift off keeps (0,0)
## at the upper left on all three products, looking from the room (+Z).
static func _laundry_label(k: Kit, s: Vector3, low: float, high: float, product: int) -> void:
	var print_mat := ShaderMaterial.new()
	print_mat.shader = preload("res://shaders/house/laundry_label.gdshader")
	print_mat.set_shader_parameter("product", product)
	var was := k.shift
	k.shift = false
	# Ease the corners in the two end strips, keeping the ink undistorted.
	var f := func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * TAU * 0.3
		var cut := 0.024 if u == 0.0 or u == 1.0 else 0.0
		var y := lerpf(high, low, lerpf(cut, 1.0 - cut, v))
		return Vector3(s.x * 0.490 * sin(a), s.y * y, s.z * 0.490 * cos(a))
	k.sheet(6, 1, f, Kit.HERE, print_mat)
	k.shift = was


static func _detergent_bottle(k: Kit, s: Vector3, m: Material) -> void:
	var large := s.y > 0.26
	_laundry_body(k, s, m, 2 if large else 0)
	# A hollow loop from the left shoulder to the neck. Broaden the feet
	# where the handhold joins, with shallow finger scallops on the inside.
	var rings: Array[Vector4] = [
		Vector4(-0.333, 0.48, 0.114, 0.151), Vector4(-0.348, 0.542, 0.135, 0.165),
		Vector4(-0.382, 0.576, 0.113, 0.141), Vector4(-0.406, 0.601, 0.094, 0.121),
		Vector4(-0.418, 0.63, 0.082, 0.107), Vector4(-0.397, 0.657, 0.078, 0.11),
		Vector4(-0.383, 0.684, 0.084, 0.105), Vector4(-0.363, 0.712, 0.077, 0.111),
		Vector4(-0.348, 0.739, 0.081, 0.108), Vector4(-0.33, 0.77, 0.078, 0.109),
		Vector4(-0.301, 0.803, 0.088, 0.114), Vector4(-0.265, 0.825, 0.092, 0.13),
		Vector4(-0.203, 0.836, 0.076, 0.143), Vector4(-0.098, 0.832, 0.002, 0.159)]
	k.sheet(10, rings.size() - 1, func(u: float, v: float) -> Vector3:
		var i := roundi(v * (rings.size() - 1))
		var p := rings[i]
		var d := Vector2.from_angle(TAU * u)
		var bend := clampf((i - 9) / 4.0, 0.0, 1.0) * 0.026
		return Vector3(p.x + d.x * p.z, p.y - bend * d.x, p.w * d.y) * s,
		Kit.HERE, m, Vector2(s.x * 0.6, s.y * 0.41))
	# Retaining bead, tamper band and measuring cap with rolled top.
	k.lathe([[0.214, 0.841], [0.233, 0.845], [0.234, 0.852], [0.202, 0.855],
		[0.202, 0.885]], _at(s), m, 0.0, 20)
	var gloss := Mats.of("gloss")
	var green := Color("415841") if large else Color("637343")
	k.tint = green.darkened(0.22)
	k.lathe([[0.196, 0.857], [0.231, 0.859], [0.236, 0.872], [0.227, 0.873],
		[0.227, 0.879]], _at(s), gloss, 0.0, 16)
	k.tint = green
	k.lathe([[0.219, 0.877], [0.248, 0.878], [0.248, 0.889], [0.237, 0.895],
		[0.237, 0.975], [0.25, 0.987], [0.25, 1], [0.221, 1],
		[0.203, 0.994], [0, 0.994]], _at(s), gloss, 0.0, 16)
	k.tint = green.lightened(0.055)
	for i in 24:
		var a := i * TAU / 24
		k.box(Vector3(0.023, 0.078, 0.021), _at(s, sin(a) * 0.236, 0.934, cos(a) * 0.236)
			* Kit.put(0, 0, 0, rad_to_deg(a)), gloss, 0)
	k.tint = Color("e2ce98")
	k.lathe([[0.249, 0.882], [0.249, 0.887]], _at(s), gloss, 0.0, 16)


static func _spray_bottle(k: Kit, s: Vector3, m: Material) -> void:
	_laundry_body(k, s, m, 1)
	# Sweep the neck back under the palm. The pump faces the room without
	# moving the four corners of its cover, or the bottle's supporting feet.
	var rings: Array[Vector4] = [
		Vector4(0.54, 0.50, 0.50, 0), Vector4(0.557, 0.478, 0.47, -0.022),
		Vector4(0.583, 0.413, 0.412, -0.067), Vector4(0.612, 0.305, 0.305, -0.135),
		Vector4(0.639, 0.229, 0.242, -0.18), Vector4(0.671, 0.188, 0.192, -0.196),
		Vector4(0.73, 0.172, 0.167, -0.19), Vector4(0.765, 0.184, 0.176, -0.18),
		Vector4(0.784, 0.199, 0.182, -0.18)]
	k.sheet(20, rings.size() - 1, func(u: float, v: float) -> Vector3:
		var q := rings[roundi(v * (rings.size() - 1))]
		var d := Vector2.from_angle(TAU * u)
		return Vector3(d.x * q.y, q.x, d.y * q.z + q.w) * s,
		Kit.HERE, m, Vector2(s.x * PI, 0.3 * s.y))
	var gloss := Mats.of("gloss")
	var ivory := Color("e2dfcd")
	var jade := Color("285458")
	var accent := Color("c98248")
	var neck := _at(s, 0, 0, -0.18)
	k.tint = jade
	k.lathe([[0.19, 0.771], [0.213, 0.774], [0.213, 0.781], [0.194, 0.784],
		[0.194, 0.80]], neck, gloss, 0, 16)
	k.tint = ivory
	k.lathe([[0.182, 0.786], [0.223, 0.788], [0.224, 0.838],
		[0.202, 0.844], [0.147, 0.844], [0.147, 0.878]], neck, gloss, 0, 16)
	for i in 16:
		var a := i * TAU / 16.0
		k.box(Vector3(0.025, 0.039, 0.021), neck * Kit.put(0, 0, 0, rad_to_deg(a))
			* Kit.put(0, 0.813, 0.222), gloss, 0)
	# Curved trigger and piston beneath the overhanging head. Profile in Z,Y.
	var side := _at(s) * Kit.put(0, 0, 0, -90)
	k.tint = jade
	k.extrude([[-0.296, 0.854], [-0.048, 0.854], [0.009, 0.879], [0.038, 0.929],
		[-0.343, 0.935]], 0.267, side, gloss, 0.011)
	k.tint = ivory
	k.extrude([[-0.459, 0.949], [-0.385, 0.926], [-0.288, 0.897], [0.049, 0.89],
		[0.093, 0.922], [0.101, 0.996], [-0.467, 0.996]], 0.292, side, gloss, 0.007)
	_box(k, s, Vector3(0.30, 0.011, 0.65), Vector3(0, 0.9945, -0.15), gloss)
	k.tint = jade
	k.extrude([[0.007, 0.913], [0.123, 0.913], [0.188, 0.858],
		[0.225, 0.812], [0.274, 0.779], [0.325, 0.761], [0.319, 0.746],
		[0.289, 0.743], [0.221, 0.762], [0.174, 0.785], [0.112, 0.838],
		[0.056, 0.862]], 0.166, side, gloss, 0.009)
	k.tint = accent
	k.extrude([[0.189, 0.86], [0.227, 0.813], [0.273, 0.781], [0.317, 0.765],
		[0.294, 0.768], [0.253, 0.785], [0.215, 0.812]], 0.133, side, gloss, 0.002)
	k.tint = ivory
	k.lathe([[0.053, 0], [0.053, 0.225], [0, 0.225]],
		_at(s, 0, 0.862, -0.105) * Kit.put(0, 0, 0, 0, 90)
		* Transform3D(Basis.from_scale(Vector3(1, 1, s.x / s.y)), Vector3.ZERO), gloss, 0, 10)
	for direction: float in [-1.0, 1.0]:
		k.tint = jade
		var pivot := Kit.put(direction * 0.141 * s.x, 0.913 * s.y, 0.034 * s.z, 0, 0, -90 * direction)
		k.lathe([[0.0036, 0], [0.0036, 0.00067], [0.003, 0.0011], [0, 0.0011]], pivot, gloss, 0, 12)
		k.tint = ivory
		k.lathe([[0.00164, 0.0011], [0, 0.0011]], pivot.translated(Vector3.RIGHT * 0.0001 * direction), gloss, 0, 10)
	# Quarter-turn nozzle with a ribbed ring and recessed spray orifice.
	var nozzle := Kit.put(0, 0.947 * s.y, 0, 0, 90)
	nozzle.basis = nozzle.basis.scaled_local(Vector3(s.x, s.z, s.x))
	k.tint = jade
	k.lathe([[0.101, 0.057], [0.116, 0.102], [0.107, 0.111], [0.105, 0.205],
		[0.093, 0.213], [0.073, 0.213], [0.070, 0.197], [0, 0.197]], nozzle, gloss, 0, 16)
	for i in 8:
		k.box(Vector3(0.024, 0.073, 0.018), nozzle * Kit.put(0, 0, 0, i * 45.0)
			* Kit.put(0, 0.159, 0.105), gloss, 0)
	k.tint = accent
	k.lathe([[0.067, 0.196], [0.060, 0.207], [0.028, 0.207], [0.023, 0.210],
		[0.011, 0.210], [0.010, 0.203]], nozzle, gloss, 0, 12)
	k.tint = Color("172529")
	k.lathe([[0.014, 0.202], [0, 0.202]], nozzle, gloss, 0, 8)


static func _brush(k: Kit, s: Vector3, c: Color) -> void:
	# Pinched sides on a pair of rounded oak facings. Narrower waist and
	# recessed band leave a grip on the edges even with soapy hands.
	var wood := Mats.of("oak", Color.WHITE, 0.38)
	var fibre := Mats.of("rubber")
	var contour := Kit.round_rect(s.x, s.z, s.z * 0.42, 5)
	for i in contour.size():
		var q: Vector2 = contour[i]
		q.y *= 1.0 - 0.12 * exp(-24.0 * q.x * q.x / (s.x * s.x))
		contour[i] = q
	# Insert the hollow of the grip in the long, straight portions too.
	for edge in [17, 5]:
		var a: Vector2 = contour[edge]
		var b: Vector2 = contour[edge + 1]
		for j in range(5, 0, -1):
			var q := a.lerp(b, j / 6.0)
			q.y = signf(q.y) * s.z * 0.5 * (1.0 - 0.12 * exp(-24.0 * q.x * q.x / (s.x * s.x)))
			contour.insert(edge + 1, q)
	var face := Kit.put(0, s.y * 0.622, 0, 0, -90)
	k.tint = c.lerp(Color.WHITE, 0.65)
	k.extrude(contour, s.y * 0.164, face, wood, s.y * 0.046)
	face.origin.y = s.y * 0.731
	face.basis = face.basis.scaled_local(Vector3(0.954, 0.896, 1.0))
	k.tint = Color("384e43")
	k.extrude(contour, s.y * 0.085, face, fibre, s.y * 0.021)
	k.tint = c.lerp(Color.WHITE, 0.865)
	k.extrude(contour, s.y * 0.24, Kit.put(0, s.y * 0.88, 0, 0, -90), wood, s.y * 0.099)
	# Each dark socket carries a core and six finer sprays of tampico. The outer
	# ones splay outward, with occasional short fibres among the cut ends.
	for row in 5:
		for col in 9:
			var x := (col - 4) * 0.093
			var z := (row - 2) * 0.155
			var root := Vector3(x, 0.54, z) * s
			var phase := 2.41 * (row * 9 + col)
			var r := s.z * 0.062
			k.tint = Color("573b26")
			k.lathe([[0, -0.00019], [r, -0.0001], [r * 1.04, 0.0001]],
				root, fibre, 0.0, 7)
			for j in 7:
				var angle := phase + j * TAU / 6.0
				var d := Vector3(cos(angle), 0, sin(angle)) if j < 6 else Vector3.ZERO
				var root_xz := root + d * (r * 0.57)
				var tip := s * Vector3(x * 1.083, 0, z * 1.18) + d * (r * (0.83 + 0.087 * cos(phase - j)))
				tip.y = 0.0 if j % 3 == 0 else s.y * 0.021 * (1.0 + sin(2.14 * j + phase))
				var width := r * (0.326 + 0.037 * sin(angle))
				var tuft := Transform3D(Basis(Vector3.RIGHT * width, root_xz - tip,
					Vector3.BACK * width), tip)
				k.tint = Color("cda365").lerp(Color("ebe0b6"), 0.47 + 0.42 * cos(angle + 0.7 * phase))
				k.lathe([[0, 0], [1, 0.009], [0.84, 1.008]], tuft, fibre, 0, 3)

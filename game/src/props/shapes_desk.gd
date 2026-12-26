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
		&"binder": _binder(k, s, c, int(o.get("file_id", 0)))
		&"box":
			if o.get("sundry") == "powder": _carton(k, s, false)
			else: _box_shape(k, s, m)
		&"storage_box": _storage_box(k, s, c, int(o.get("file_id", 6)))
		&"parcel": _parcel(k, s, c)
		&"light_bulb_box":
			if o.get("sundry") == "bulb": _carton(k, s, true)
			else: _light_bulb_box(k, s, m)
		&"tape": _tape(k, s, c)
		&"sticky_notes": _sticky_notes(k, s, c)
		&"calculator": _calculator(k, s, c)
		&"stapler": _stapler(k, s, c)
		&"pen_cup": _pen_cup(k, s, c, clampi(int(o.get("count", 7)), 5, 7))
		&"scissors_case": _scissors_case(k, s, c)
		&"tin_can":
			match o.get("sundry"):
				"polish": _household_tin(k, s, false)
				"sewing": _household_tin(k, s, true)
				_: _tin_can(k, s, m)
		&"coin": _coin(k, s, c)
		&"bell": _bell(k, s, c)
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

static func _archive_ink(product: int) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/archive_label.gdshader")
	ink.set_shader_parameter("product", product)
	return ink


## Work in a frame facing the room. Bridge each cut edge to the rectangular
## board, then turn all the way into the opening. The back is in shadow.
static func _cut_panel(k: Kit, s: Vector2, centre: Vector3, depth: float,
		hole: Array, dye: Color, board: Material) -> void:
	var boundary := func(u: float) -> Vector3:
		var p: Vector2 = hole[roundi(u * hole.size()) % hole.size()]
		return centre + Vector3(p.x, p.y, 0)
	k.tint = dye
	k.sheet(hole.size(), 1, func(u: float, v: float) -> Vector3:
		var d := Vector2.from_angle(TAU * u)
		d /= maxf(absf(d.x), absf(d.y))
		var height := s.y - centre.y if d.y > 0 else centre.y
		var edge := centre + Vector3(0.5 * s.x * d.x, height * d.y, 0)
		return boundary.call(u) if v < 0.5 else edge,
		Kit.HERE, board, Vector2(2 * (s.x + s.y), s.x * 0.5))
	k.tint = dye.darkened(0.66)
	k.sheet(hole.size(), 1, func(u: float, v: float) -> Vector3:
		return boundary.call(u) + Vector3.FORWARD * (1.0 - v) * depth,
		Kit.HERE, board, Vector2(0.15, depth))
	k.tint = Color("231f1c")
	var back := PackedVector3Array()
	for p: Vector2 in hole:
		back.append(centre + Vector3(p.x, p.y, -depth))
	# Triangle fan directed towards the viewer (the ring runs CCW).
	back.reverse()
	_desk_cap(k, back, board)


## Folded metal lip around the grip and label holder. Each section specifies
## how far the edge spreads, then how far it stands proud of the board.
static func _bead(k: Kit, size: Vector2, radius: float, at: Vector3,
		profile: Array[Vector2], metal: Material) -> void:
	var rings := []
	for q: Vector2 in profile:
		rings.append(Kit.round_rect(size.x + 2 * q.x, size.y + 2 * q.x, radius + q.x, 3))
	k.sheet(16, profile.size() - 1, func(u: float, v: float) -> Vector3:
		var j := roundi(v * (profile.size() - 1))
		var p: Vector2 = rings[j][roundi(16 * u) % 16]
		return Vector3(p.x, p.y, profile[j].y),
		at, metal, Vector2(2 * (size.x + size.y), 0.01))


static func _archive_card(k: Kit, face: Vector3, size: Vector2, product: int,
		metal: Material, board: Material) -> void:
	var large := product >= 6
	var band := 0.0043 if large else 0.0018
	var z := 0.0014 if large else 0.00085
	# Slip the paper into its holder, in front of the board but just below
	# the top of the turned metal edge.
	k.tint = Color("e7ddc6")
	k.box(Vector3(size.x + 0.0016, size.y + 0.0016, z), face + Vector3.BACK * (0.38 * z), board, 0)
	k.tint = Color("d7ae77") if large else Color("d8cdbc")
	_bead(k, size + Vector2.ONE * 0.0007, 0.001, face, [
		Vector2(0, 0.46 * z), Vector2(0, 1.45 * z), Vector2(band * 0.34, 1.74 * z),
		Vector2(band * 0.84, 1.48 * z), Vector2(band, -0.0002)], metal)
	if large:
		for side: float in [-1.0, 1.0]:
			var wing := face + Vector3((size.x * 0.5 + 0.009) * side, 0, 0.00055)
			k.tint = Color("c89966")
			k.extrude(Kit.round_rect(0.0138, size.y * 0.59, 0.004, 2), 0.0016, wing, metal, 0.00043)
			k.tint = Color("f0d49f")
			k.lathe([[0.0033, 0.00065], [0.0026, 0.00187], [0, 0.0021]],
				Kit.put(wing.x, wing.y, wing.z, 0, 90), metal, 0, 10)
	k.tint = Color.WHITE
	var shift := k.shift
	k.shift = false
	k.sheet(1, 1, func(u: float, v: float) -> Vector3:
		return Vector3(size.x * (u - 0.5), size.y * (0.5 - v), z),
		face, _archive_ink(product))
	k.shift = shift


static func _binder(k: Kit, s: Vector3, c: Color, product: int) -> void:
	var board := Mats.of("paper")
	var metal := Mats.of("brushed_metal")
	var was := k.frame
	k.frame = was * Kit.put(0, 0, 0, 180)
	var face := s.z * 0.50 - 0.0018
	var eye := Vector3(0, 0.185 * s.y, face)
	var opening := []
	for i in 24: opening.append(Vector2.from_angle(i * TAU / 24) * 0.0115)
	_cut_panel(k, Vector2(s.x * 0.924, s.y), eye, 0.012, opening, c, board)
	# Rolled finger eyelet. The metal returns down the inside edge into
	# the recess, short of the backing card a full 12 mm behind the spine.
	k.tint = Color("dcd1bb")
	k.lathe([[0.0143, -0.0002], [0.0143, 0.0007], [0.0136, 0.0015],
		[0.0124, 0.0018], [0.0112, 0.00125], [0.0109, 0], [0.011, -0.0047]],
		Kit.put(0, eye.y, face, 0, 90), metal, 0, 24)
	# Rolled edges and a narrow hinge score on the outside of both boards.
	for side: float in [-1.0, 1.0]:
		k.tint = c
		k.box(Vector3(0.055 * s.x, s.y, s.z - 0.0025),
			Vector3(0.4725 * side * s.x, 0.5 * s.y, -0.00125), board, 0.00115)
		k.tint = c.darkened(0.24)
		k.box(Vector3(0.0011, s.y * 0.998, 0.0016), Vector3(side * s.x * 0.433,
			s.y * 0.50, face - 0.00048), board, 0)
		k.tint = c.lightened(0.12)
		k.box(Vector3(0.00115, s.y * 0.995, 0.0017), Vector3(side * s.x * 0.453,
			s.y * 0.50, face - 0.00035), board, 0.00047)
	k.tint = c.darkened(0.11)
	k.box(Vector3(s.x * 0.909, s.y * 0.991, 0.0012), Vector3(0, s.y * 0.50, face - 0.013), board, 0)
	for y: float in [0.001, s.y - 0.001]:
		k.tint = c.darkened(0.08)
		k.box(Vector3(s.x * 0.919, 0.002, 0.003), Vector3(0, y, face - 0.00156), board, 0)
	# Small bundles of papers and thin tabbed dividers, set far enough back
	# to leave a real space behind the finger hole.
	for i in 8:
		var x := (i - 3.5) * 0.103 * s.x
		var h := (0.933 + 0.012 * sin(i * 4.27 + product)) * s.y
		k.tint = Color("ede5d4").darkened(0.035 + 0.034 * cos(i * 2.52))
		k.box(Vector3(0.103 * s.x, h, s.z * 0.891),
			Vector3(x, 0.498 * s.y, -s.z * (0.018 + 0.005 * sin(i * 2.15))), board, 0)
		if i % 2 == 0:
			k.tint = Color("c5a573") if i % 4 == 0 else c.lightened(0.26)
			k.box(Vector3(0.0006, s.y * 0.116, s.z * 0.047),
				Vector3(x, (0.17 + 0.098 * i) * s.y, -s.z * 0.469), board, 0)
	for y: float in [0.066, 0.315]:
		k.tint = Color("bbab94")
		k.lathe([[0.0029, -0.0002], [0.0027, 0.0006], [0.0018, 0.00097], [0, 0.00076]],
			Kit.put(0, s.y * y, face, 0, 90), metal, 0, 10)
	_archive_card(k, Vector3(0, 0.64 * s.y, face),
		Vector2(0.044 * s.x / 0.065, 0.126 * s.y / 0.29), product, metal, board)
	k.frame = was

static func _box_shape(k: Kit, s: Vector3, m: Material) -> void:
	_box(k, s, Vector3(1, 1, 1), Vector3(0, 0.5, 0), m)
	_label(k, s, 0.55, -0.502, m)
	k.tint = Color(0.53, 0.47, 0.37)
	_box(k, s, Vector3(0.006, 0.004, 0.98), Vector3(0, 1, 0), m)
	_box(k, s, Vector3(0.98, 0.005, 0.005), Vector3(0, 0.92, -0.501), m)

static func _storage_box(k: Kit, s: Vector3, c: Color, product: int) -> void:
	var was := k.frame
	k.frame = was * Kit.put(0, 0, 0, 180)
	var board := Mats.of("paper")
	var metal := Mats.of("brushed_metal")
	var front := 0.477 * s.z
	var grip := Vector3(0, 0.718 * s.y, front)
	var mouth := Vector2(0.26 * s.x, 0.114 * s.y)
	var radius := 0.039 * s.y
	# The front wall turns into a cut-through finger slot. Its rounded
	# reinforcement and dark back meet the board all around the cut edge.
	_cut_panel(k, Vector2(0.97 * s.x, 0.904 * s.y), grip, s.z * 0.082,
		Kit.round_rect(mouth.x, mouth.y, radius, 3), c, board)
	k.tint = Color("ac8d65")
	_bead(k, mouth, radius, grip, [Vector2(-0.0006, -0.003), Vector2(-0.0006, 0.0004),
		Vector2(0.0004, 0.0015), Vector2(0.0023, 0.0013), Vector2(0.0031, -0.0003)], metal)
	k.tint = c
	_box(k, s, Vector3(0.941, 0.891, 0.871), Vector3(0, 0.4585, -0.0475), board)
	_box(k, s, Vector3(0.969, 0.036, 0.958), Vector3(0, 0.018, -0.0025), board)
	for side: float in [-1.0, 1.0]:
		k.tint = c
		k.box(Vector3(0.022 * s.x, 0.895 * s.y, 0.959 * s.z),
			Vector3(0.474 * s.x * side, 0.4555 * s.y, -0.0035 * s.z), board, 0.0016)
		# The sleeve folds around the corner. Its exposed edge and the row of
		# small brass rivets run up the face of the box inside the lid.
		k.tint = c.darkened(0.049)
		_box(k, s, Vector3(0.048, 0.897, 0.006), Vector3(0.461 * side, 0.45, 0.477), board)
		k.tint = c.darkened(0.17)
		_box(k, s, Vector3(0.0025, 0.892, 0.006), Vector3(0.437 * side, 0.45, 0.4773), board)
		for y: float in [0.095, 0.791]:
			k.tint = Color("deb77d")
			k.lathe([[0.003, -0.0003], [0.003, 0.00045], [0.0024, 0.0013], [0, 0.00155]],
				Kit.put(s.x * side * 0.461, y * s.y, 0.48 * s.z, 0, 90), metal, 0, 10)
	# The rolled lower edge of the lid wraps a darker, seated return.
	k.tint = c.darkened(0.39)
	k.box(s * Vector3(0.977, 0.023, 0.976), Vector3(0, 0.875 * s.y, 0), board, 0.0007)
	k.tint = c.lightened(0.048)
	k.box(s * Vector3(1, 0.125, 1), Vector3(0, 0.9375 * s.y, 0), board, 0.0021)
	k.tint = c.darkened(0.086)
	k.box(s * Vector3(0.997, 0.013, 0.997), Vector3(0, 0.879 * s.y, 0), board, 0.00065)
	_archive_card(k, Vector3(0, 0.40 * s.y, front),
		Vector2(0.41, 0.14) * s.x, product, metal, board)
	k.frame = was


static func _parcel(k: Kit, s: Vector3, c: Color) -> void:
	var board := Mats.of("cardboard")
	var tape := Mats.of("gloss")
	var paper := Mats.of("paper")
	var was := k.frame
	k.frame = was * Kit.put(0, 0, 0, 180)
	# Reserve space for the label curling towards the viewer. Both the curl
	# and the tape fold stay inside the original shipping dimensions.
	var back := -0.5 * s.z + 0.0012
	var front := 0.5 * s.z - 0.0136
	var depth := front - back
	var mid := (front + back) * 0.5
	var kraft := c.lerp(Color.WHITE, 0.91)
	k.tint = kraft
	k.box(Vector3(0.995 * s.x, 0.966 * s.y, depth), Vector3(0, 0.486 * s.y, mid),
		board, 0.0037)
	k.tint = Color("846a52")
	k.box(Vector3(0.986 * s.x, 0.015 * s.y, depth - 0.003),
		Vector3(0, 0.968 * s.y, mid), board, 0.0012)
	for side: float in [-1.0, 1.0]:
		k.tint = kraft.darkened(0.017 if side > 0 else 0.0)
		k.box(Vector3(0.493 * s.x, 0.029 * s.y, depth),
			Vector3(side * s.x * 0.25, 0.982 * s.y, mid), board, 0.0016)
		# Where the board doubles back around the vertical seam.
		k.tint = kraft.darkened(0.085)
		k.box(Vector3(0.055 * s.x, 0.962 * s.y, 0.00165),
			Vector3(side * s.x * 0.455, 0.486 * s.y, front - 0.0003), board, 0.00048)
	# Serrated ends and a few shallow wrinkles where the paper tape bends.
	var w := 0.086 * s.x
	var path: Array[Vector2] = [
		Vector2(back - 0.00042, 0.744 * s.y), Vector2(back - 0.00042, 0.974 * s.y),
		Vector2(back - 0.00038, 0.992 * s.y), Vector2(back + 0.0009, 0.997 * s.y),
		Vector2(back + 0.003, 0.998 * s.y), Vector2(front - 0.0041, 0.998 * s.y),
		Vector2(front - 0.001, 0.9975 * s.y), Vector2(front + 0.00036, 0.992 * s.y),
		Vector2(front + 0.00042, 0.983 * s.y), Vector2(front + 0.00042, 0.738 * s.y)]
	var folded := func(u: float, v: float) -> Vector3:
		var i := roundi(v * (path.size() - 1))
		var p := path[i]
		var crease := 0.00042 * pow(maxf(0, sin(34.0 * u + 0.8 * i)), 3.0)
		if i == 0 or i == path.size() - 1:
			p.y += (u - 0.5) * 0.006 + (roundi(u * 18) % 2) * 0.0016
		elif i == 3 or i == 6:
			p.y += crease
		elif i == 7 or i == 8:
			p.x += crease
		return Vector3((u * 2 - 1) * w + p.x * 0.012, p.y, p.x)
	k.tint = Color("ba8e52")
	k.sheet(18, path.size() - 1, folded, Kit.HERE, tape,
		Vector2(w * 2, depth + s.y * 0.50))
	# A dark line under the tape marks the meeting edges of the top flaps.
	k.tint = Color("986938")
	k.box(Vector3(0.0018, 0.00056, depth - 0.009),
		Vector3(0, 0.998 * s.y, mid), tape, 0)
	k.tint = Color("b9915a")
	for z: float in [front + 0.00029, back - 0.00029]:
		var run := 0.185 if z > 0 else 0.222
		k.box(Vector3(w * 2, s.y * run, 0.00058),
			Vector3(-z * 0.012, s.y * run * 0.5, z), tape, 0)
	k.box(Vector3(w * 2, 0.00115, depth + 0.0001), Vector3(0, 0.000575, mid), tape, 0)
	# Stencilled orientation arrows on the box ends.
	for side: float in [-1.0, 1.0]:
		k.frame = was * Kit.put(0, 0, mid, side * 90)
		k.tint = Color("514b3c")
		for x: float in [-0.019, 0.019]:
			k.extrude([[-0.004, 0], [0.004, 0], [0.004, 0.033], [0.014, 0.033],
				[0, 0.055], [-0.014, 0.033], [-0.004, 0.033]],
				0.0005, Kit.put(x - side * 0.28 * depth, s.y * 0.69, s.x * 0.4976), board, 0)
		k.box(Vector3(0.074, 0.004, 0.0005), Vector3(-side * 0.28 * depth, s.y * 0.673,
			s.x * 0.4976), board, 0)
	k.frame = was * Kit.put(0, 0, 0, 180)
	# A single piece of printed stock. Bend the last 20 mm around a
	# diagonal axis rather than laying a second sticker over the address.
	var print_size := Vector2(0.60 * s.x, 0.325 * s.y)
	var curl := func(u: float, v: float, underside: bool) -> Vector3:
		var x := (u - 0.5) * print_size.x
		var y := (0.5 - v) * print_size.y
		var d := maxf(0, (u - 1) * print_size.x * 0.8 - v * print_size.y * 0.6 + 0.020)
		var a := d / 0.013
		var radius := 0.0133 if underside else 0.013
		var recoil := radius * sin(a) - d
		return Vector3(x + recoil * 0.8, 0.55 * s.y + y + recoil * 0.6,
			front + 0.0135 - radius * cos(a))
	# Reserve eleven strips in each direction for the turned corner. Remap
	# the ink to the cut stock so the print keeps its true proportions.
	var address := func(u: float, v: float) -> Vector2:
		var x := minf(0.40 * u * 13, 0.80 + (13 * u - 2) * (0.20 / 11))
		var y := maxf(0.36 * v * (13.0 / 11), 0.36 + (13 * v - 11) * 0.32)
		return Vector2(x, y)
	var stock := Kit.new()
	stock.shift = false
	stock.sheet(13, 13, func(u: float, v: float) -> Vector3:
		var p: Vector2 = address.call(u, v)
		return curl.call(p.x, p.y, false), Kit.HERE, paper)
	var top: Kit.Buf = stock._bufs[paper]
	var printed := PackedVector2Array()
	for point: Vector2 in top.uv:
		printed.append(address.call(point.x, point.y))
	k.tint = Color.WHITE
	k.raw(_archive_ink(9), k.frame, top.v, top.n, top.t, printed, top.tri)
	k.tint = Color("efe6d3")
	k.sheet(13, 13, func(u: float, v: float) -> Vector3:
		var p: Vector2 = address.call(1.0 - u, v)
		return curl.call(p.x, p.y, true), Kit.HERE, paper, print_size)
	for edge in 4:
		k.sheet(13, 1, func(u: float, v: float) -> Vector3:
			var uv: Vector2 = [Vector2(u, 0), Vector2(1, u), Vector2(1 - u, 1), Vector2(0, 1 - u)][edge]
			var p: Vector2 = address.call(uv.x, uv.y)
			return curl.call(p.x, p.y, v < 0.5), Kit.HERE, paper, Vector2(print_size.x, 0.0003))
	k.frame = was

static func _light_bulb_box(k: Kit, s: Vector3, m: Material) -> void:
	_box_shape(k, s, m)
	k.tint = Color(0.98, 0.87, 0.53)
	k.sphere(Vector3(0.18, 0.13, 0.005), _at(s, 0, 0.31, -0.508), m, 12)
	_box(k, s, Vector3(0.14, 0.09, 0.01), Vector3(0, 0.17, -0.508), m)

static func _tape(k: Kit, s: Vector3, c: Color) -> void:
	var board := Mats.of("cardboard")
	var film := Mats.of("gloss")
	var lining := ShaderMaterial.new()
	lining.shader = preload("res://shaders/house/tape.gdshader")
	lining.set_shader_parameter("part", 0)
	var wound := ShaderMaterial.new()
	wound.shader = lining.shader
	wound.set_shader_parameter("part", 1)
	var was := k.frame
	var shift := k.shift
	k.frame = was * Transform3D(Basis.from_scale(s / Vector3(0.055, 0.020, 0.055)), Vector3.ZERO)
	# The printed liner rolls over a laminated board core, a hair proud of
	# the film on both sides. Keep the bore open through to the desktop.
	const SIDES := 48
	k.shift = false
	k.sheet(SIDES, 1, func(u: float, v: float) -> Vector3:
		var a := TAU * (u + 5.0 / SIDES)
		return Vector3(0.013 * cos(a), 0.0198 - v * 0.0196, 0.013 * sin(a)),
		Kit.HERE, lining)
	k.shift = shift
	k.tint = Color("eee5c8")
	k.lathe([[0.013, 0.0002], [0.01312, 0.00002], [0.01343, 0],
		[0.01368, 0.00004]], Kit.HERE, board, 0, SIDES)
	k.lathe([[0.01368, 0.01996], [0.01343, 0.020], [0.01312, 0.01998],
		[0.013, 0.0198]], Kit.HERE, board, 0, SIDES)
	k.tint = Color("ac8054")
	k.lathe([[0.01368, 0.00004], [0.01428, 0.00004], [0.01439, 0.00012],
		[0.01448, 0.00004], [0.01489, 0.00004], [0.015, 0.00019]], Kit.HERE, board, 0, SIDES)
	k.lathe([[0.015, 0.01981], [0.01489, 0.01996], [0.01448, 0.01996],
		[0.01439, 0.01988], [0.01428, 0.01996], [0.01368, 0.01996]], Kit.HERE, board, 0, SIDES)
	# The thumb has pressed the last turns in under the folded start.
	# Both sawn faces and the barrel share their exact edge samples.
	var radius := func(a: float) -> float:
		return 0.0275 - 0.00096 * smoothstep(0.32, 0.73, a) * (1 - smoothstep(1.16, 1.55, a))
	k.tint = Color.WHITE
	k.shift = false
	for top: bool in [false, true]:
		k.sheet(SIDES, 1, func(u: float, v: float) -> Vector3:
			var a := TAU * (1.0 - u if top else u)
			var r := lerpf(0.015, radius.call(a) - 0.00018, v)
			return Vector3(cos(a) * r, 0.01981 if top else 0.00019, sin(a) * r),
			Kit.HERE, wound)
	k.shift = shift
	k.tint = c.lerp(Color("f4b85a"), 0.68)
	k.sheet(SIDES, 5, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var j := roundi(v * 5)
		var y: float = [0.00019, 0.00026, 0.00045, 0.01955, 0.01974, 0.01981][j]
		var cut: float = [0.00018, 0.000043, 0, 0, 0.000043, 0.00018][j]
		var r: float = radius.call(a) - cut
		return Vector3(r * cos(a), y, r * sin(a)), Kit.HERE, film, Vector2(0.172, 0.020))
	# The doubled strip stands away at the torn, finely serrated end.
	# Register the adhered part to the barrel facets so it cannot disappear
	# into the outer turn midway along its length.
	var fold: Array[Vector2] = [Vector2(5 * TAU / SIDES, -0.00004), Vector2(6 * TAU / SIDES, 0.000105),
		Vector2(7 * TAU / SIDES, 0.000125), Vector2(8 * TAU / SIDES, 0.00016), Vector2(1.097, 0.00021),
		Vector2(1.104, 0.00034), Vector2(1.102, 0.00050), Vector2(1.092, 0.00062),
		Vector2(0.99, 0.00063), Vector2(0.90, 0.00067), Vector2(0.81, 0.00079)]
	k.tint = Color("ffe1a2")
	k.sheet(fold.size() - 1, 18, func(u: float, v: float) -> Vector3:
		var p := fold[roundi(u * (fold.size() - 1))]
		var a := p.x + (v - 0.5) * 0.036 * smoothstep(0.3, 0.5, u)
		if u > 0.99:
			a += 0.020 * (roundi(18 * v) % 2) + 0.045 * v
		var r: float = radius.call(a) + p.y
		return Vector3(r * cos(a), 0.00032 + 0.01936 * v, r * sin(a)),
		Kit.HERE, film, Vector2(0.022, 0.01936), 0.000092)
	k.frame = was

## One print surface per object. Keep both ends of U inside the requested
## legend tile even when the mesh stores the coordinates at half precision.
static func _stationery_ink() -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/stationery.gdshader")
	return ink


static func _printed_face(k: Kit, ink: Material, tile: int, at: Transform3D, w: float, d: float) -> void:
	var was := k.frame
	var panel := at
	panel.basis = panel.basis.scaled_local(Vector3(w / 0.98, 1, d))
	k.frame = was * panel
	k.quad(Vector3(-0.49, 0, -0.5), Vector3(0.49, 0, -0.5),
		Vector3(0.49, 0, 0.5), Vector3(-0.49, 0, 0.5), ink, Vector2(tile + 0.01, 0))
	k.frame = was


static func _sticky_notes(k: Kit, s: Vector3, c: Color) -> void:
	var paper := Mats.of("paper")
	k.tint = Color("b59b78")
	_box(k, s, Vector3(0.989, 0.045, 0.989), Vector3(0, 0.0225, 0), paper)
	# Little groups of leaves, aligned along the gum at the back. The cut
	# edges separate by tenths of a millimetre towards the thumbed side.
	var level := 0.045
	for i in 22:
		var t := (i + 1) / 22.0
		var next := 0.045 + 0.77 * t + 0.012 * sin(t * PI) * sin(i * 1.89)
		var depth := 0.988 + 0.0025 * t + 0.0014 * sin(i * 0.67) + 0.00045 * cos(i * 2.72)
		k.tint = c.darkened(0.053 + 0.049 * sin(i * 2.81))
		_box(k, s, Vector3(0.992, next - level, depth), Vector3(0.0009 * cos(i * 1.6),
			(level + next) * 0.5, depth * 0.5 - 0.495), paper)
		level = next
	# Lift only the near corner of the handwritten top leaf. Match the cut
	# edges and underside to the same bend, with no air at the glued edge.
	var leaf := func(u: float, v: float) -> Vector3:
		var curl := maxf(0, (0.61 * u + v - 1.27) / 0.34)
		var lip := 0.173 * curl * curl + 0.014 * v * v * (1 - u)
		return Vector3((u - 0.5) * 0.99 - 0.001 * curl, 0.827 + lip,
			v * 0.994 - 0.495 - 0.002 * curl * curl) * s
	k.tint = c
	# Use the same grid as the unprinted piece of paper. Only its upper
	# points carry the art; the edges and back are unmarked stock.
	var stock := Kit.new()
	stock.shift = false
	stock.sheet(9, 10, leaf, Kit.HERE, paper, Vector2(0.98, 1))
	var top: Kit.Buf = stock._bufs[paper]
	var printed := Transform2D(0, Vector2(21.01, 0)) * top.uv
	k.raw(_stationery_ink(), k.frame, top.v, top.n, top.t, printed, top.tri)
	var back := func(u: float, v: float) -> Vector3:
		return leaf.call(1.0 - u, v) - Vector3.UP * s.y * 0.012
	k.sheet(9, 10, back, Kit.HERE, paper, Vector2(s.x, s.z))
	for edge in 4:
		k.sheet(9 if edge % 2 == 0 else 10, 1, func(u: float, v: float) -> Vector3:
			var uv: Vector2 = [Vector2(u, 0), Vector2(1, u), Vector2(1 - u, 1), Vector2(0, 1 - u)][edge]
			return leaf.call(uv.x, uv.y) - Vector3.UP * (1.0 - v) * s.y * 0.012,
			Kit.HERE, paper, Vector2(s.x, 0.0001))


## Cap an even-sided convex ring, ordered clockwise from the outside.
static func _desk_cap(k: Kit, ring: PackedVector3Array, m: Material) -> void:
	for i in range(1, ring.size() - 1, 2):
		k.quad(ring[0], ring[i], ring[i + 1], ring[i + 2], m)


static func _calculator(k: Kit, s: Vector3, c: Color) -> void:
	var plastic := Mats.of("plastic")
	var ink := _stationery_ink()
	var dark := Color("151a1b")
	# Lower pan, parting line and upper moulding. The four feet carry the
	# case clear of the desk even when the calculator is pushed sideways.
	k.tint = dark
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			k.lathe([[0, 0], [0.039, 0], [0.046, 0.073]], _at(s, side * 0.395, 0, end * 0.421)
				* Transform3D(Basis.from_scale(Vector3(1, 1, s.x / s.z)), Vector3.ZERO), plastic, 0, 10)
	k.tint = c.darkened(0.2)
	k.slab(s * Vector3(0.975, 0.272, 0.983), s.x * 0.074, Vector3.UP * s.y * 0.198, plastic, s.y * 0.087)
	k.tint = dark
	k.slab(s * Vector3(0.969, 0.101, 0.977), s.x * 0.07, Vector3.UP * s.y * 0.339, plastic, 0)
	k.tint = c.lightened(0.052)
	k.slab(s * Vector3(1, 0.299, 1), s.x * 0.078, Vector3.UP * s.y * 0.502, plastic, s.y * 0.094)
	# Slightly raked LCD in a dark bezel, above a row of soft keys.
	var screen := Kit.put(0, s.y * 0.71, -0.302 * s.z, 0, 2.5)
	k.tint = dark
	k.slab(s * Vector3(0.889, 0.25, 0.193), s.x * 0.035, screen, plastic, s.y * 0.049)
	k.tint = Color("53685a")
	k.slab(s * Vector3(0.817, 0.034, 0.153), s.x * 0.013,
		screen * Kit.put(0, 0.133 * s.y, 0), plastic, s.y * 0.011)
	k.tint = Color.WHITE
	_printed_face(k, ink, 20, screen * Kit.put(0, 0.157 * s.y, 0), 0.781 * s.x, 0.13 * s.z)
	# Four tiny photovoltaic cells behind a black frame.
	k.tint = dark
	_box(k, s, Vector3(0.371, 0.04, 0.051), Vector3(0.234, 0.664, -0.445), plastic)
	for i in 4:
		k.tint = Color("563a38").darkened(i * 0.038)
		_box(k, s, Vector3(0.078, 0.008, 0.036), Vector3(0.106 + i * 0.085, 0.687, -0.445), plastic)
	# Narrow rollover on each cap and a recessed seat visible all around.
	var rim := Kit.round_rect(0.179 * s.x, 0.101 * s.z, 0.026 * s.x, 2)
	for i in 20:
		var x := (i % 4 - 1.5) * 0.226 * s.x
		var z := (-0.091 + floori(i / 4.0) * 0.124) * s.z
		var dye := Color("444746") if i % 4 < 3 and i >= 4 else Color("536768")
		if i == 0 or i == 19: dye = Color("b14e29")
		if i == 9 or i == 16: dye = dye.lightened(0.045)
		var key := func(u: float, v: float) -> Vector3:
			var q: Vector2 = rim[roundi(u * rim.size()) % rim.size()]
			var profile: Vector2 = [Vector2(1.12, 0.656), Vector2(1, 0.683),
				Vector2(0.95, 0.903), Vector2(0.835, 0.989)][roundi(v)]
			return Vector3(x + q.x * profile.x, profile.y * s.y, z + q.y * profile.x)
		k.tint = dark
		k.sheet(rim.size(), 1, key, Kit.HERE, plastic)
		k.tint = dye
		k.sheet(rim.size(), 2, func(u: float, v: float) -> Vector3:
			return key.call(u, 1 + 2 * v), Kit.HERE, plastic)
		var top := PackedVector3Array()
		for j in rim.size(): top.append(key.call(j / float(rim.size()), 3.0))
		_desk_cap(k, top, plastic)
		_printed_face(k, ink, i, Kit.put(x, s.y, z), 0.123 * s.x, 0.074 * s.z)
		if i == 9:
			k.tint = Color("d5c9a8")
			_box(k, s, Vector3(0.036, 0.011, 0.004), Vector3(x / s.x, 0.993, z / s.z + 0.04), plastic)


static func _stapler(k: Kit, s: Vector3, c: Color) -> void:
	var housing := Mats.of("plastic")
	var steel := Mats.of("brushed_metal")
	var dark := Color("181e20")
	var was := k.frame
	# Low rubber shoe and cast base, with the clincher under the nose (-Z).
	k.tint = dark
	k.slab(s * Vector3(0.89, 0.066, 0.959), s.x * 0.178, Vector3.UP * s.y * 0.033,
		housing, 0.00065)
	k.tint = c
	k.slab(s * Vector3(1, 0.15, 1), s.x * 0.196, Vector3.UP * s.y * 0.128,
		housing, 0.0013)
	k.tint = Color("a9a796")
	k.slab(s * Vector3(0.604, 0.047, 0.153), s.x * 0.072,
		Vector3(0, s.y * 0.22, -0.362 * s.z), steel, 0.00048)
	for side: float in [-1.0, 1.0]:
		k.tint = dark
		k.extrude(Kit.round_rect(s.x * 0.182, 0.0018, 0.00075, 2), 0.00028,
			Kit.put(side * s.x * 0.128, s.y * 0.245, -s.z * 0.366, side * 6.0, -90), housing, 0.00007)
	# Folded steel magazine. The dark gap between the flanges contains the
	# follower, staple strip and the driver descending from the palm lever.
	k.tint = Color("aea997")
	k.box(s * Vector3(0.573, 0.062, 0.773), Vector3(0, s.y * 0.405, -s.z * 0.012),
		steel, 0.00068)
	k.tint = dark
	_box(k, s, Vector3(0.456, 0.115, 0.689), Vector3(0, 0.492, -0.019), housing)
	for side: float in [-1.0, 1.0]:
		k.tint = Color("d3d1c7")
		k.frame = was * _at(s, side * 0.261, 0, 0) * Kit.put(0, 0, 0, -90)
		k.extrude([[-0.395, 0.412], [0.369, 0.412], [0.372, 0.60], [0.34, 0.633],
			[0.23, 0.61], [-0.376, 0.572], [-0.395, 0.551]], 0.048, Kit.HERE, steel, 0.006)
		# Staple gauge and the last visible ribs of the strip.
		k.frame = was * _at(s) * Kit.put(0, 0, 0, 90 * side)
		k.tint = dark
		k.extrude(Kit.round_rect(0.147, 0.062, 0.021, 2), 0.006,
			Kit.put(0.248 * side, 0.491, 0.285), housing, 0.001)
		k.tint = Color("c2b99d")
		for i in 9:
			k.box(Vector3(0.003, 0.042, 0.004),
				Vector3((0.309 - i * 0.006) * side, 0.491, 0.288), steel, 0)
		# Bent rear ears straddle the magazine. Boss and pin share an axis.
		k.frame = was * _at(s, side * 0.331, 0, 0) * Kit.put(0, 0, 0, -90)
		k.tint = c.lightened(0.095)
		k.extrude([[0.208, 0.191], [0.44, 0.191], [0.44, 0.491],
			[0.417, 0.571], [0.38, 0.616], [0.324, 0.619], [0.292, 0.575]],
			0.069, Kit.HERE, housing, 0.012)
		k.frame = was
		var axle := Kit.put(side * s.x * 0.348, s.y * 0.482, s.z * 0.36, 0, 0, side * -90.0)
		k.tint = Color("c8bc9b")
		k.lathe([[0.0041, 0], [0.0041, 0.0012], [0.0034, 0.0017],
			[0.00205, 0.0017], [0.0018, 0.0014], [0, 0.0014]], axle, steel, 0, 16)
	k.tint = Color("676b68")
	_box(k, s, Vector3(0.443, 0.281, 0.051), Vector3(0, 0.563, -0.367), steel)
	_box(k, s, Vector3(0.431, 0.266, 0.115), Vector3(0, 0.582, 0.352), steel)
	# Shallow leaf spring flexing up against the back of the rail.
	k.sheet(1, 7, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * s.x * 0.159,
			s.y * (0.192 + sin(v * 1.82) * 0.19), s.z * (0.24 - v * 0.293)),
		Kit.HERE, steel, Vector2(0.006, 0.035), 0.00054)
	k.tint = dark
	k.slab(s * Vector3(0.68, 0.087, 0.819), s.x * 0.096, Vector3(0, s.y * 0.685, -0.026 * s.z),
		housing, 0.00069)
	# Crown the thumb end and taper the overhang back towards the hinge.
	var sections: Array[Vector4] = [
		Vector4(-0.474, 0.055, 0.807, 0.018), Vector4(-0.473, 0.154, 0.807, 0.044),
		Vector4(-0.469, 0.255, 0.807, 0.071), Vector4(-0.454, 0.397, 0.816, 0.132),
		Vector4(-0.415, 0.484, 0.83, 0.15), Vector4(-0.311, 0.488, 0.849, 0.151),
		Vector4(-0.171, 0.451, 0.834, 0.141), Vector4(0.04, 0.413, 0.803, 0.124),
		Vector4(0.272, 0.41, 0.773, 0.11), Vector4(0.364, 0.398, 0.742, 0.11),
		Vector4(0.405, 0.35, 0.735, 0.098), Vector4(0.43, 0.213, 0.731, 0.069),
		Vector4(0.435, 0.128, 0.73, 0.042), Vector4(0.437, 0.044, 0.729, 0.014)]
	var shell := func(u: float, v: float) -> Vector3:
		var p := sections[roundi(v * (sections.size() - 1))]
		var d := Vector2.from_angle(TAU * u)
		return Vector3(p.y * signf(d.x) * pow(absf(d.x), 0.53),
			p.z - p.w * signf(d.y) * pow(absf(d.y), 0.51), p.x) * s
	k.tint = c.lightened(0.083)
	k.sheet(16, sections.size() - 1, shell, Kit.HERE, housing, Vector2(s.x * 2.4, s.z))
	var front := PackedVector3Array()
	var rear := PackedVector3Array()
	for i in 16:
		front.append(shell.call((15 - i) / 16.0, 0.0))
		rear.append(shell.call(i / 16.0, 1.0))
	_desk_cap(k, front, housing)
	_desk_cap(k, rear, housing)


static func _pen_cup(k: Kit, s: Vector3, c: Color, count: int) -> void:
	# The stationery is part of this prop's height. Keep the stoneware
	# below the clips and give it a return all the way to its inner floor.
	var ceramic := Mats.of("glazed_ceramic")
	var pot := _at(s)
	k.tint = Color("be9f79")
	k.lathe([[0, 0.014], [0.343, 0.014], [0.353, 0], [0.411, 0],
		[0.42, 0.022], [0.428, 0.03]], pot, ceramic, 0, 24)
	var jade := Color("466960")
	k.tint = jade
	k.lathe([[0.415, 0.024], [0.445, 0.035], [0.466, 0.064], [0.471, 0.148]],
		pot, ceramic, 0, 24)
	k.tint = c
	k.lathe([[0.471, 0.148], [0.491, 0.60], [0.50, 0.625], [0.499, 0.653],
		[0.488, 0.664], [0.456, 0.664], [0.443, 0.652], [0.439, 0.63],
		[0.417, 0.142], [0.407, 0.104], [0.37, 0.081], [0, 0.081]], pot, ceramic, 0, 24)
	k.tint = jade
	k.lathe([[0.475, 0.173], [0.476, 0.188]], pot, ceramic, 0, 24)
	k.lathe([[0.491, 0.566], [0.492, 0.582]], pot, ceramic, 0, 24)
	# Pairs of loose painted leaves applied to the facets, each one
	# following the flare of the pot.
	var was := k.frame
	for i in 12:
		var y := 0.364 + 0.018 * sin(i * 3.61)
		var r := (0.471 + (y - 0.148) * 0.02 / 0.452) * cos(PI / 24)
		k.frame = was * Kit.put(0, 0, 0, 30 * i + 7.5) * Kit.put(0, y * s.y, r * s.x + 0.00015,
			0, rad_to_deg(atan(0.02 * s.x / (0.452 * s.y))))
		for side: float in [-1.0, 1.0]:
			k.tint = jade.lightened(0.105 if side > 0 else 0.01)
			var d := Vector3(0.048 * s.x * side, (0.08 + 0.006 * sin(i * 4.1)) * s.y, 0)
			var base := Vector3(0, (side * 0.026 - 0.054) * s.y, 0)
			k.sheet(2, 4, func(u: float, v: float) -> Vector3:
				var x := (0.045 + sin(PI * v)) * 0.018 * s.x * (0.5 - u) * 2.0
				return base + d * v + Vector3.RIGHT * x, Kit.HERE, ceramic, Vector2(0.003, 0.009))
	k.frame = was
	var plastic := Mats.of("plastic")
	var metal := Mats.of("brushed_metal")
	var dyes := [Color("b36037"), Color("395865"), Color("535541"), Color("252d32"),
		Color("d5a351"), Color("813d37"), Color("566e5c")]
	var heights := [0.961, 0.923, 1.0, 0.892, 0.94, 0.977, 0.903]
	var angles: Array[float] = [0.14, 0.383, 0.297, 0.261, -0.135, 0.019, 0.043]
	for i in count:
		# Lay each shaft from its foot to its contact at the inner lip.
		var radius := s.x * (0.064 if i == 3 or i == 6 else 0.052)
		var a := TAU * i / count + angles[i]
		var floor_r := s.x * (0.30 + 0.032 * cos(i * 1.53))
		# A pencil flat and the unadorned barrel are narrower than their caps.
		var contact_r := radius * (0.866 if i == 0 or i == 2 or i == 4 else 0.9)
		var lean := atan((s.x * 0.437 - contact_r - floor_r) / (s.y * (0.635 - 0.081)))
		var base := Vector3(floor_r * sin(a), 0.081 * s.y, floor_r * cos(a))
		var length := (float(heights[i]) - 0.081) * s.y / cos(lean)
		k.frame = was * Kit.put(base.x, base.y, base.z, rad_to_deg(a), rad_to_deg(lean))
		var pen := Transform3D(Basis.from_scale(Vector3(radius, length, radius)), Vector3.ZERO)
		k.tint = dyes[i]
		if i == 0 or i == 4:
			# Hexagonal coloured pencils with exposed cedar and a graphite core.
			k.lathe([[0, 0], [1, 0], [1, 0.875]], pen, plastic, 0, 6)
			k.tint = Color("dfbc84")
			k.lathe([[1, 0.875], [0.36, 0.967]], pen, plastic, 0, 6)
			k.tint = Color("303036")
			k.lathe([[0.36, 0.967], [0.087, 1], [0, 1]], pen, plastic, 0, 6)
		elif i == 2:
			k.lathe([[0, 0], [1, 0], [1, 0.887]], pen, plastic, 0, 6)
			k.tint = Color("d5c69d")
			k.lathe([[0.94, 0.879], [1.04, 0.885], [1.04, 0.9], [0.992, 0.906],
				[1.04, 0.912], [1.04, 0.937], [0.94, 0.943]], pen, metal, 0, 12)
			k.tint = Color("c47765")
			k.lathe([[0.956, 0.939], [0.956, 0.989], [0.81, 1], [0, 1]], pen, plastic, 0, 12)
		else:
			var marker := i == 3 or i == 6
			var barrel: Color = dyes[i]
			k.tint = Color("e6dcbe") if marker else barrel
			k.lathe([[0, 0], [0.87, 0], [0.91, 0.719], [0.86, 0.748]], pen, plastic, 0, 10)
			k.tint = Color("d8c8a1")
			k.lathe([[0.88, 0.722], [1.025, 0.728], [1.025, 0.744]], pen, metal, 0, 10)
			k.tint = barrel
			if marker:
				k.lathe([[1.028, 0.741], [1.06, 0.755], [1.021, 0.971], [0.911, 0.994],
					[0.74, 1], [0.61, 0.995], [0, 0.995]], pen, plastic, 0, 10)
			else:
				k.lathe([[1.02, 0.742], [0.951, 0.927], [0.805, 0.938], [0, 0.938]],
					pen, plastic, 0, 10)
				k.tint = Color("d6cbb2")
				k.lathe([[0.594, 0.93], [0.594, 0.989], [0.5, 1], [0, 1]],
					pen, metal, 0, 10)
			# A bent pocket clip turns back towards its barrel at the tip.
			k.tint = barrel.lightened(0.16) if marker else Color("c6bca4")
			k.extrude([[0.78, 0.915], [1.15, 0.915], [1.364, 0.899], [1.37, 0.756],
				[1.14, 0.754], [1.02, 0.765], [1.19, 0.779], [1.19, 0.887],
				[0.79, 0.897]], 0.53, pen, plastic if marker else metal, 0.004)
	k.frame = was

## Each stitch enters the leather at both ends. Work along one straight
## length of seam at a time to keep the thread against the cut pattern.
static func _saddle(k: Kit, a: Vector3, b: Vector3, up: Vector3, thread: Material) -> void:
	var count := maxi(1, roundi(a.distance_to(b) / 0.005))
	var step := (b - a) / count
	var w := step.normalized().cross(up) * 0.00054
	for i in count:
		var mid := a + step * (i + 0.5) + up * 0.00031
		var left := mid - step * 0.426 - up * 0.00036 - w * 0.38
		var right := mid + step * 0.426 - up * 0.00036 + w * 0.38
		k.quad(left - w * 0.41, mid - w, mid + w, left + w * 0.41, thread)
		k.quad(mid - w, right - w * 0.41, right + w * 0.41, mid + w, thread)


static func _scissors_case(k: Kit, s: Vector3, c: Color) -> void:
	var leather := Mats.of("leather")
	var thread := Mats.of("linen")
	var brass := Mats.of("brass")
	var was := k.frame
	k.frame = was * Transform3D(Basis.from_scale(s / Vector3(0.09, 0.045, 0.20)), Vector3.ZERO)
	# Half-width, crown and station on the cut pattern. The moulded cover
	# and flat back share a continuous welt, with the opening at the bows.
	var rows: Array[Vector3] = [
		Vector3(0.0065, 0.0079, -0.0995), Vector3(0.0096, 0.0084, -0.0984),
		Vector3(0.0116, 0.0097, -0.0956), Vector3(0.0132, 0.0118, -0.089),
		Vector3(0.0172, 0.0147, -0.071), Vector3(0.022, 0.0173, -0.052),
		Vector3(0.031, 0.023, -0.020), Vector3(0.0376, 0.0277, -0.001),
		Vector3(0.0423, 0.031, 0.014), Vector3(0.044, 0.0327, 0.027),
		Vector3(0.0442, 0.033, 0.035)]
	var side := PackedVector2Array()
	for p in rows:
		side.append(Vector2(p.x, p.z))
	side.append_array(PackedVector2Array([Vector2(0.0442, 0.075), Vector2(0.043, 0.085),
		Vector2(0.040, 0.091), Vector2(0.035, 0.095), Vector2(0.027, 0.097),
		Vector2(0.014, 0.098)]))
	var cut: Array = []
	for p in side:
		cut.append(p)
	for i in range(side.size() - 1, -1, -1):
		cut.append(Vector2(-side[i].x, side[i].y))
	k.tint = c.darkened(0.092)
	k.extrude(cut, 0.0046, Kit.put(0, 0.0023, 0, 0, 90), leather, 0.00054)
	# Polished edge cord between the two leather layers.
	k.tint = Color("42221a")
	k.sheet(cut.size(), 5, func(u: float, v: float) -> Vector3:
		var j := roundi(u * cut.size()) % cut.size()
		var p: Vector2 = cut[j]
		var d: Vector2 = (cut[(j + 1) % cut.size()] - cut[j - 1]).normalized()
		var radial := Vector3(d.y, 0, -d.x) * cos(TAU * v) + Vector3.UP * sin(TAU * v)
		return Vector3(p.x, 0.0033, p.y) + radial * 0.00082,
		Kit.HERE, leather, Vector2(0.48, 0.005))

	var cover := func(section: int, row: int) -> Vector3:
		var p := rows[row]
		var w := p.x - 0.0053
		var j := absi(section)
		var x: float = [0, w * 0.41, w * 0.72, w * 0.88, w * 0.96, w * 0.994,
			w, p.x - 0.0009, p.x - 0.0002, p.x - 0.0002][j]
		var h: float = [1, 1, 0.865, 0.63, 0.26, 0.048, 0, 0, 0, 0][j]
		var y := lerpf(0.0073, p.y, h)
		if j == 8: y = 0.00666
		if j == 9: y = 0.00404
		return Vector3(signi(section) * x, y, p.z)
	k.tint = c.lightened(0.074)
	k.sheet(18, rows.size() - 1, func(u: float, v: float) -> Vector3:
		return cover.call(roundi(u * 18) - 9, roundi(v * (rows.size() - 1))),
		Kit.HERE, leather, Vector2(0.108, 0.135))
	k.tint = c
	k.sheet(16, 1, func(u: float, v: float) -> Vector3:
		var p: Vector3 = cover.call(roundi(u * 16) - 8, 0)
		p.y = lerpf(0.004, p.y, v)
		return p, Kit.HERE, leather, Vector2(0.013, 0.004))
	# Turn the lip back over a dark throat. The shanks enter through it.
	k.tint = c.lightened(0.13)
	k.sheet(16, 3, func(u: float, v: float) -> Vector3:
		var p: Vector3 = cover.call(roundi(u * 16) - 8, rows.size() - 1)
		var bend := sin(v * PI)
		p.z += 0.0012 * bend
		p.y -= v * minf(0.00265, p.y - 0.004)
		return p, Kit.HERE, leather, Vector2(0.103, 0.0046))
	k.tint = Color("211713")
	k.sheet(16, 2, func(u: float, v: float) -> Vector3:
		var p: Vector3 = cover.call(roundi(u * 16) - 8, rows.size() - 1)
		p.y = lerpf(maxf(0.004, p.y - 0.00265), 0.004, maxf(0, 2 * v - 1))
		p.z -= minf(2 * v, 1) * 0.0038
		return p, Kit.HERE, leather, Vector2(0.092, 0.029))
	k.tint = Color("dca971")
	for edge: float in [-1, 1]:
		for i in range(2, rows.size()):
			var a := rows[i - 1]
			var b := rows[i]
			_saddle(k, Vector3(edge * (a.x - 0.00312), 0.0073, a.z),
				Vector3(edge * (b.x - 0.00312), 0.0073, b.z), Vector3.UP, thread)
		_saddle(k, Vector3(edge * 0.0062, 0.0073, -0.0984),
			Vector3(edge * 0.0025, 0.0073, -0.0992), Vector3.UP, thread)
	# Blind-tooled winter sprig on the flat portion of the crown.
	var crown := k.frame
	var slope := rows[6] - rows[5]
	k.frame = crown * Kit.put(0, rows[5].y + 0.00010, rows[5].z, 0,
		-rad_to_deg(atan2(slope.y, slope.z)))
	k.tint = c.darkened(0.23)
	k.quad(Vector3(-0.00034, 0, 0.002), Vector3(0.00034, 0, 0.002),
		Vector3(0.00034, 0, 0.030), Vector3(-0.00034, 0, 0.030), leather)
	for i in 4:
		for edge: float in [-1, 1]:
			var z := 0.009 + 0.0064 * i + edge * 0.00072
			var x := edge * (0.0044 + i * 0.00068)
			var tip := Vector3(x, 0.00014, z - 0.0061)
			var base := Vector3(0, 0.00013, z)
			var mid := base.lerp(tip, 0.5)
			var cross := Vector3(0.00135, 0, x * 0.215)
			k.tint = c.darkened(0.19)
			k.quad(tip, mid + cross, base, mid - cross, leather)
			k.tint = c.lightened(0.185)
			k.quad(tip, mid + cross * 1.34, base, mid + cross, leather)
	k.frame = crown

	# A suede pad supports both forged bows. The larger bow takes two
	# fingers and the retaining strap passes over their inner rails.
	k.tint = c.darkened(0.29)
	k.extrude([[-0.029, 0.032], [0.029, 0.032], [0.0385, 0.047], [0.0385, 0.076],
		[0.032, 0.089], [0.020, 0.093], [-0.020, 0.093], [-0.032, 0.089],
		[-0.0385, 0.076], [-0.0385, 0.047]], 0.0133, Kit.put(0, 0.011, 0, 0, 90),
		leather, 0.0035)
	k.tint = Color("f8dfb1")
	for edge: float in [-1.0, 1.0]:
		var reach := 0.024 if edge < 0 else 0.0195
		var center := 0.087 - reach
		k.sheet(20, 8, func(u: float, v: float) -> Vector3:
			var a := TAU * u
			var out := Vector3(reach * sin(a), 0, 0.0148 * cos(a)).normalized()
			var ring := Vector3(0.020 * edge + 0.0148 * sin(a), 0.0218, center + reach * cos(a))
			return ring + 0.00438 * (out * cos(TAU * v) - Vector3.UP * sin(TAU * v)),
			Kit.HERE, brass, Vector2(0.13, 0.0275))
		k.tube([Vector3(0.007 * edge, 0.021, 0.030), Vector3(0.0116 * edge, 0.0214, 0.038),
			Vector3(0.0165 * edge, 0.0218, center - reach + 0.001)],
			[0.0033, 0.00372, 0.0042], Kit.HERE, brass, false, 0, 7)
	_case_strap(k, c, leather, brass, thread)
	k.frame = was


static func _case_strap(k: Kit, c: Color, leather: Material, brass: Material, thread: Material) -> void:
	# Half-width, height and depth on the outside of the bent strap.
	var flap: Array[Vector3] = [
		Vector3(0.0036, 0.03194, 0.0008), Vector3(0.0088, 0.03235, 0.0025),
		Vector3(0.0128, 0.0332, 0.006), Vector3(0.0148, 0.03483, 0.014),
		Vector3(0.0148, 0.03652, 0.027), Vector3(0.0141, 0.03686, 0.0355),
		Vector3(0.0132, 0.03464, 0.044), Vector3(0.0128, 0.0306, 0.058),
		Vector3(0.0128, 0.03002, 0.068), Vector3(0.0128, 0.03052, 0.080),
		Vector3(0.0128, 0.0302, 0.090), Vector3(0.0128, 0.0285, 0.0956),
		Vector3(0.0128, 0.0243, 0.0988), Vector3(0.0128, 0.0198, 0.100),
		Vector3(0.0128, 0.0094, 0.0995), Vector3(0.0128, 0.0034, 0.0968)]
	var outer: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for j in flap.size():
		var d := flap[mini(j + 1, flap.size() - 1)] - flap[maxi(j - 1, 0)]
		outer.append(Vector3(0, flap[j].y, flap[j].z))
		normals.append(Vector3(0, d.z, -d.y).normalized())
	k.tint = c.lightened(0.14)
	k.sheet(1, flap.size() - 1, func(u: float, v: float) -> Vector3:
		var j := roundi(v * (flap.size() - 1))
		return outer[j] + Vector3.RIGHT * ((2 * u - 1) * (flap[j].x - 0.00065)),
		Kit.HERE, leather, Vector2(0.028, 0.121))
	k.tint = c.darkened(0.10)
	k.sheet(7, flap.size() - 1, func(u: float, v: float) -> Vector3:
		var j := roundi(v * (flap.size() - 1))
		var w := flap[j].x
		var a := w - 0.00065
		var h := roundi(7 * u)
		var x: float = [a, w, w, a, -a, -w, -w, -a][h]
		var y: float = [0, 0.00064, 0.00332, 0.004, 0.004, 0.00332, 0.00064, 0][h]
		return outer[j] + Vector3.RIGHT * x - normals[j] * y,
		Kit.HERE, leather, Vector2(0.036, 0.121))
	k.quad(outer[0] - Vector3.RIGHT * 0.0036 - normals[0] * 0.004,
		outer[0] + Vector3.RIGHT * 0.0036 - normals[0] * 0.004,
		outer[0] + Vector3.RIGHT * 0.0036, outer[0] - Vector3.RIGHT * 0.0036, leather)
	k.tint = Color("f3c18c")
	for edge: float in [-1, 1]:
		for j in range(1, flap.size()):
			var a := outer[j - 1] + Vector3.RIGHT * ((flap[j - 1].x - 0.00246) * edge)
			var b := outer[j] + Vector3.RIGHT * ((flap[j].x - 0.00246) * edge)
			_saddle(k, a, b, normals[j].lerp(normals[j - 1], 0.5).normalized(), thread)
	# A dark compressed seat, rolled bezel and inset domed snap.
	var latch := Kit.put(0, 0.0351, 0.0165, 0, -7.4)
	k.tint = c.darkened(0.32)
	k.lathe([[0.0104, -0.001], [0.0104, 0.00055], [0.00968, 0.0011],
		[0.0077, 0.0011]], latch, leather, 0, 20)
	k.tint = Color("e8c692")
	k.lathe([[0.008, 0.0005], [0.00917, 0.0014], [0.00917, 0.00294],
		[0.0088, 0.0035], [0.0075, 0.0035], [0.0072, 0.00298]], latch, brass, 0, 20)
	k.tint = Color("fff1c8")
	k.lathe([[0.0072, 0.00298], [0.00694, 0.00406], [0.0064, 0.00506],
		[0.00523, 0.00598], [0.0035, 0.00672], [0, 0.0071]], latch, brass, 0, 20)

static func _tin_can(k: Kit, s: Vector3, m: Material) -> void:
	var metal := Mats.of("brushed_metal")
	k.lathe([[0, 0], [0.5, 0], [0.5, 0.05], [0.47, 0.06], [0.47, 0.94], [0.5, 0.95], [0.5, 1], [0, 1]], _at(s), metal, 0.0, 24)
	for y: float in [0.18, 0.24, 0.76, 0.82]:
		k.lathe([[0.47, y], [0.48, y + 0.012], [0.47, y + 0.024]], _at(s), metal, 0.0, 24)
	k.lathe([[0.47, 0.30], [0.47, 0.70]], _at(s), m, 0.0, 24)
	k.lathe([[0.37, 1], [0.38, 1]], _at(s), metal, 0.0, 24)

## Shelf goods opt in explicitly. Titles are not part of the PropLooks cache key.
## The print faces the room (+Z), from UV (0,0) at the top left.
static func _sundries_print(k: Kit, s: Vector3, product: int) -> void:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/house/sundries.gdshader")
	ink.set_shader_parameter("product", product)
	var was := k.shift
	k.shift = false
	k.tint = Color.WHITE
	if product < 2:
		k.sheet(1, 1, func(u: float, v: float) -> Vector3:
			return Vector3((u - 0.5) * 0.972, 0.972 - v * 0.961, 0.495) * s,
			Kit.HERE, ink)
	else:
		# Exactly twelve of the wall's 32 facets, just outside the lacquer.
		var height := 0.555 if product == 2 else 0.58
		k.sheet(12, 1, func(u: float, v: float) -> Vector3:
			var a := (u - 0.5) * 0.75 * PI
			return Vector3(0.470 * sin(a), 0.753 - height * v, 0.470 * cos(a)) * s,
			Kit.HERE, ink)
	k.shift = was


static func _carton(k: Kit, s: Vector3, bulb: bool) -> void:
	var paper := Mats.of("paper")
	var dye := Color("324561") if bulb else Color("cf8746")
	var ink := Color("ecbc69") if bulb else Color("204f40")
	var edge := Color("b69e77")
	var was := k.frame
	# Slightly eased corner folds, with unprinted board showing under the flaps.
	k.tint = dye
	k.box(s * Vector3(0.986, 0.976, 0.986), Vector3.UP * s.y * 0.488,
		paper, s.x * 0.006)
	k.frame = was * _at(s)
	k.tint = edge
	k.box(Vector3(0.984, 0.006, 0.98), Vector3(0, 0.978, 0), paper, 0.002)
	k.tint = dye.darkened(0.36)
	k.box(Vector3(0.969, 0.004, 0.971), Vector3(0, 0.982, 0), paper, 0.001)
	if bulb:
		# A tucked lid. The thumb cut reveals the darker folded tab below it.
		var flap := [Vector2(-0.492, -0.478), Vector2(-0.47, -0.494)]
		for i in 11:
			var a := i * PI / 10.0
			flap.append(Vector2(-0.125 * cos(a), -0.494 + 0.117 * sin(a)))
		flap.append_array([Vector2(0.47, -0.494), Vector2(0.492, -0.478),
			Vector2(0.492, 0.489), Vector2(-0.492, 0.489)])
		k.tint = dye
		k.extrude(flap, 0.016, Kit.put(0, 0.992, 0, 0, -90), paper, 0.002)
		k.tint = ink
		k.box(Vector3(0.96, 0.0015, 0.024), Vector3(0, 1.0, -0.364), paper, 0)
		# Small sun stamped on the lid, echoed on the side of the carton.
		k.lathe([[0.099, 1.002], [0, 1.002]], Kit.HERE, paper, 0, 20)
		for i in 12:
			k.box(Vector3(0.021, 0.002, 0.067 if i % 2 else 0.116),
				Kit.put(0, 1.001, 0, 30.0 * i) * Kit.put(0, 0, 0.194), paper, 0)
	else:
		# Two overlapping flaps, a shadow in the tear strip and its loose end.
		k.tint = dye
		k.box(Vector3(0.98, 0.009, 0.527), Vector3(0, 0.988, -0.228), paper, 0.003)
		k.tint = dye.lightened(0.04)
		k.box(Vector3(0.98, 0.012, 0.483), Vector3(0, 0.994, 0.25), paper, 0.003)
		k.tint = ink
		k.box(Vector3(0.965, 0.002, 0.088), Vector3(0, 1.0, 0.11), paper, 0)
		k.tint = edge
		for i in 20:
			var x := (i - 9.5) * 0.045
			for z: float in [0.052, 0.169]:
				k.box(Vector3(0.028, 0.002, 0.007), Vector3(x, 1.0, z), paper, 0)
		k.tint = Color("f0cb85")
		var pull := Kit.put(0.393, 1.002, 0.11, 0, 0, 1.5) * Kit.put(0, 0, 0, 0, -90)
		k.extrude([[-0.083, -0.043], [0.074, -0.043], [0.086, 0.0],
			[0.074, 0.043], [-0.083, 0.043]], 0.004, pull, paper, 0.001)
		k.tint = ink
		for x: float in [-0.024, 0.016]:
			k.extrude([[0.018, 0.026], [0.002, 0.026], [-0.021, 0],
				[0.002, -0.026], [0.018, -0.026], [-0.005, 0]], 0.0014,
				pull * Kit.put(x, 0, 0.0024), paper, 0)
	# Fold witness and register rules around the three unillustrated faces.
	for yaw: float in [-90.0, 90.0, 180.0]:
		k.frame = was * _at(s) * Kit.put(0, 0, 0, yaw)
		k.tint = ink
		k.box(Vector3(0.974, 0.075, 0.003), Vector3(0, 0.082, 0.493), paper, 0)
		k.box(Vector3(0.974, 0.009, 0.003), Vector3(0, 0.139, 0.493), paper, 0)
		k.box(Vector3(0.974, 0.012, 0.003), Vector3(0, 0.915, 0.493), paper, 0)
		if yaw != 180.0:
			# Little line drawings on the side flaps, at a true aspect ratio.
			var icon := Kit.put(0, 0.51 if bulb else 0.418, 0.4937)
			icon.basis = icon.basis.scaled_local(Vector3(1, s.x / s.y, 0.32))
			if bulb:
				k.tube([Vector3(-0.096, -0.104, 0), Vector3(-0.155, 0.015, 0),
					Vector3(-0.141, 0.165, 0), Vector3(0, 0.243, 0), Vector3(0.141, 0.165, 0),
					Vector3(0.155, 0.015, 0), Vector3(0.096, -0.104, 0), Vector3(-0.096, -0.104, 0)],
					0.01, icon, paper, true, 0, 4)
				for i in 4:
					k.box(Vector3(0.174 - i * 0.016, 0.023, 0.005),
						icon * Kit.put(0, -0.145 - 0.032 * i, 0, 0, 0, 5), paper, 0)
				for direction: float in [-1.0, 1.0]:
					k.tube([Vector3(direction * 0.038, -0.106, 0),
						Vector3(direction * 0.073, 0.066, 0), Vector3(0, 0.03, 0)],
						0.006, icon, paper, false, 0, 4)
			else:
				k.tube([Vector3(-0.264, 0.124, 0), Vector3(-0.214, -0.131, 0),
					Vector3(0.214, -0.131, 0), Vector3(0.264, 0.124, 0)],
					0.013, icon, paper, false, 1, 4)
				var wave := []
				for i in 37:
					wave.append(Vector3((i - 18) * 0.014, 0.038 + 0.019 * sin(i * PI / 6.0), 0))
				k.tube(wave, 0.01, icon, paper, false, 0, 4)
				for bubble: Vector3 in [Vector3(-0.057, 0.145, 0.056),
					Vector3(0.051, 0.115, 0.029), Vector3(0.078, 0.217, 0.042)]:
					k.lathe([[bubble.z, 0.006], [bubble.z - 0.012, 0.006]],
						icon * Kit.put(bubble.x, bubble.y, 0, 0, 90), paper, 0, 12)
		if yaw == 90.0 and not bulb:
			# Perforated pour spout, its two folds and the half-round thumb tab.
			k.tint = dye.darkened(0.27)
			k.extrude([[-0.218, 0.83], [-0.146, 0.654], [0.146, 0.654], [0.218, 0.83]],
				0.004, Kit.put(0, 0, 0.494), paper, 0.001)
			k.tint = dye.lightened(0.075)
			k.extrude([[-0.202, 0.823], [-0.135, 0.662], [0.135, 0.662], [0.202, 0.823]],
				0.005, Kit.put(0, 0, 0.496), paper, 0.001)
			k.tint = ink
			k.extrude(Kit.round_rect(0.166, 0.054, 0.018, 3), 0.005,
				Kit.put(0, 0.824, 0.499), paper, 0.001)
			for i in 11:
				k.box(Vector3(0.015, 0.006, 0.004), Vector3((i - 5) * 0.023, 0.679, 0.499), paper, 0)
			k.tint = Color("f0cb85")
			k.extrude([[-0.04, -0.012], [0, 0.005], [0.04, -0.012], [0.04, -0.004],
				[0, 0.013], [-0.04, -0.004]], 0.002, Kit.put(0, 0.824, 0.5018), paper, 0)
		elif yaw == 180.0:
			# Barcode and narrow glue seam.
			k.tint = Color("e6d7b1")
			k.box(Vector3(0.604, 0.192, 0.004), Vector3(0, 0.344, 0.494), paper, 0)
			k.tint = Color("243731")
			for i in 22:
				var w := 0.005 + 0.002 * ((i * i + 5 * i + 2) % 7)
				var h := 0.133 if i % 10 < 2 else 0.111
				k.box(Vector3(w, h, 0.002), Vector3((i - 10.5) * 0.024, 0.362, 0.496), paper, 0)
			k.tint = dye.lightened(0.105)
			k.box(Vector3(0.036, 0.952, 0.005), Vector3(-0.461, 0.489, 0.494), paper, 0.001)
	k.frame = was
	_sundries_print(k, s, 1 if bulb else 0)


static func _household_tin(k: Kit, s: Vector3, sewing: bool) -> void:
	var tin := Mats.of("brushed_metal")
	var enamel := Mats.of("gloss")
	var body := _at(s)
	var paint := Color("205958") if sewing else Color("702e26")
	var gold := Color("e9c386")
	var rim := Color("dbc9a1") if sewing else Color("d5a979")
	# Concave tinplate bottom and a rolled standing seam with a continuous foot.
	k.tint = rim
	k.lathe([[0, 0.034], [0.364, 0.034], [0.406, 0.02], [0.438, 0],
		[0.484, 0], [0.50, 0.012], [0.50, 0.042], [0.482, 0.055], [0.455, 0.055]],
		body, tin, 0, 32)
	k.tint = paint
	k.lathe([[0.463, 0.049], [0.475, 0.071], [0.467, 0.105],
		[0.467, 0.79], [0.462, 0.807]], body, enamel, 0, 32)
	k.tint = gold
	k.lathe([[0.47, 0.13], [0.47, 0.143]], body, enamel, 0, 32)
	k.lathe([[0.47, 0.771], [0.47, 0.781]], body, enamel, 0, 32)
	# Vertical seam on the back of the tin. A dark joint separates the lid.
	k.tint = paint.lightened(0.12)
	_box(k, s, Vector3(0.026, 0.682, 0.014), Vector3(0, 0.447, -0.466), enamel)
	k.tint = paint.darkened(0.62)
	k.lathe([[0.461, 0.802], [0.472, 0.807], [0.473, 0.83]], body, enamel, 0, 32)
	k.tint = rim
	k.lathe([[0.466, 0.819], [0.492, 0.819], [0.50, 0.832], [0.50, 0.849],
		[0.49, 0.861], [0.481, 0.861]], body, tin, 0, 32)
	k.tint = paint.lightened(0.055)
	k.lathe([[0.485, 0.858], [0.485, 0.948], [0.493, 0.963]], body, enamel, 0, 32)
	k.tint = rim
	k.lathe([[0.490, 0.955], [0.498, 0.976], [0.486, 0.996], [0.46, 1],
		[0.426, 0.994], [0.402, 0.967]], body, tin, 0, 32)
	k.tint = paint
	k.lathe([[0.412, 0.97], [0.354, 0.964], [0, 0.964]], body, enamel, 0, 32)
	k.tint = gold
	k.lathe([[0.369, 0.968], [0.349, 0.967]], body, enamel, 0, 32)
	# Different pressed motifs on the lids. Keep these below the rolled rim
	# so the cans can still rest on either end.
	var was := k.frame
	k.frame = was * body
	if sewing:
		# Raised button and a ring of running stitches.
		for i in 18:
			k.box(Vector3(0.064, 0.005, 0.014),
				Kit.put(0, 0.965, 0, i * 20.0) * Kit.put(0, 0, 0.291), enamel, 0)
		k.lathe([[0.197, 0.963], [0.188, 0.977], [0.156, 0.978],
			[0.144, 0.971], [0, 0.971]], Kit.HERE, enamel, 0, 20)
		k.tint = paint.darkened(0.28)
		for x: float in [-0.052, 0.052]:
			for z: float in [-0.052, 0.052]:
				k.lathe([[0.032, 0.973], [0, 0.973]], Vector3(x, 0, z), enamel, 0, 10)
		k.tint = Color("f4e5bd")
		for sign_x: float in [-1.0, 1.0]:
			k.tube([Vector3(0.052 * sign_x, 0.97, -0.052), Vector3(0, 0.984 + 0.006 * sign_x, 0),
				Vector3(-0.052 * sign_x, 0.97, 0.052)], 0.008, Kit.HERE, enamel, false, 0, 5)
	else:
		# Stamped glints and two concentric rules on a vintage polish tin.
		k.lathe([[0.326, 0.966], [0.317, 0.966]], Kit.HERE, enamel, 0, 28)
		for glint: Vector3 in [Vector3(-0.055, 0.014, 0.211), Vector3(0.128, -0.109, 0.083),
			Vector3(0.142, 0.117, 0.058)]:
			var outline := []
			for i in 8:
				var radius := glint.z * (1.0 if i % 2 == 0 else 0.305)
				outline.append(Vector2.from_angle(PI * 0.25 * i) * radius)
			k.extrude(outline, 0.008, Kit.put(glint.x, 0.967, glint.y, 0, -90), enamel, 0.002)
		# Worn thumb purchase on each side of the lid.
		k.tint = rim
		for side: float in [-1.0, 1.0]:
			for i in 7:
				k.box(Vector3(0.012, 0.052, 0.018),
					Kit.put(0, 0.903, 0, 90 * side + (i - 3) * 4.5) * Kit.put(0, 0, 0.483), tin, 0)
	k.frame = was
	_sundries_print(k, s, 3 if sewing else 2)


static func _coin(k: Kit, s: Vector3, c: Color) -> void:
	const REEDS := 40
	var metal := Mats.of("brass")
	var mint := ShaderMaterial.new()
	mint.shader = preload("res://shaders/house/mint.gdshader")
	# The field is recessed below a fine inner bead and a wider, worn
	# guard rim. The two dies share one surface, in adjacent UV tiles.
	for face in 2:
		var sign_y := 1.0 if face == 0 else -1.0
		var y := s.y * (0.5 + sign_y * 0.428)
		var center := Vector2(0.5 + face, 0.5)
		var v := PackedVector3Array([Vector3(0, y, 0)])
		var uv := PackedVector2Array([center])
		var tri := PackedVector3Array()
		for i in REEDS:
			var a := TAU * i / REEDS
			v.append(Vector3(0.40 * s.x * cos(a), y, sign_y * 0.40 * s.x * sin(a)))
			uv.append(center + Vector2(cos(a), sin(a)) * 0.498)
			tri.append(Vector3(0, i + 1, 1 + (i + 1) % REEDS))
		var n := PackedVector3Array()
		n.resize(v.size())
		n.fill(Vector3.UP * sign_y)
		var t := PackedVector4Array()
		t.resize(v.size())
		t.fill(Vector4(1, 0, 0, 1))
		k.tint = Color.WHITE
		k.raw(mint, k.frame, v, n, t, uv, tri)
		var rim: Array[Vector2] = []
		for p: Array in [[0.40, 0.428], [0.410, 0.466], [0.423, 0.424],
				[0.454, 0.495], [0.479, 0.50], [0.50, 0.421]]:
			rim.append(Vector2(p[0] * s.x, (0.5 + sign_y * p[1]) * s.y))
		if face == 0: rim.reverse()
		k.tint = c.lerp(Color.WHITE, 0.80)
		k.lathe(rim, Kit.HERE, metal, 0, REEDS)
	# Cut the grooves into a continuous belt. Each end of a groove runs
	# out into its original flat, matching the rim even at grazing angles.
	k.tint = c.lerp(Color.WHITE, 0.40)
	k.sheet(REEDS * 3, 3, func(u: float, v: float) -> Vector3:
		var j := roundi(u * REEDS * 3)
		var row := roundi(v * 3)
		var a := TAU * floorf(j / 3.0) / REEDS
		var b := a + TAU / REEDS
		var p := Vector2(cos(a), sin(a)).lerp(Vector2(cos(b), sin(b)), (j % 3) / 3.0)
		var y: float = [0.079, 0.153, 0.847, 0.921][row]
		var depth := 0.015 if j % 3 == 1 and row in [1, 2] else 0.0
		var r := (0.5 - depth) * s.x
		return Vector3(r * p.x, s.y * y, r * p.y),
		Kit.HERE, metal, Vector2(PI * s.x, s.y * 0.842))


## Preserve all three lands that PropLooks samples for its convex hull:
## the two 20-sided lip rings and the outer 12-sided edge of the finial.
static func _bell(k: Kit, s: Vector3, c: Color) -> void:
	var brass := Mats.of("brass")
	var walnut := Mats.of("walnut")
	var polish := Color("fff2c9")
	var groove := Color("997455")
	var turn := func(profile: Array, finish: Color, facets: int) -> void:
		var curve: Array[Vector2] = []
		for p: Array in profile:
			curve.append(Vector2(p[0] * s.x, p[1] * s.y))
		k.tint = finish
		k.lathe(curve, Kit.HERE, brass, 0, facets)

	# Sound bow, turned fillet and gently concave waist. The foot is a
	# narrow level ring, open all the way up to the internal crown.
	turn.call([[0.43, 0], [0.45, 0], [0.485, 0.029], [0.5, 0.04],
		[0.493, 0.052], [0.475, 0.061], [0.453, 0.064]], polish, 20)
	turn.call([[0.453, 0.064], [0.449, 0.069], [0.451, 0.077]], groove, 20)
	turn.call([[0.451, 0.077], [0.437, 0.087], [0.394, 0.128],
		[0.359, 0.176], [0.325, 0.225], [0.296, 0.289], [0.273, 0.358],
		[0.262, 0.412]], Color.WHITE, 20)
	turn.call([[0.262, 0.412], [0.264, 0.423], [0.265, 0.433],
		[0.260, 0.438]], polish, 20)
	turn.call([[0.260, 0.438], [0.249, 0.446]], groove, 20)
	turn.call([[0.249, 0.446], [0.246, 0.459], [0.231, 0.484], [0.20, 0.511],
		[0.159, 0.529], [0.105, 0.540], [0.080, 0.542]], Color.WHITE, 20)
	turn.call([[0, 0.499], [0.084, 0.493], [0.134, 0.482], [0.178, 0.458],
		[0.205, 0.433], [0.219, 0.404], [0.232, 0.35], [0.254, 0.276],
		[0.285, 0.207], [0.317, 0.148], [0.359, 0.092], [0.397, 0.053],
		[0.417, 0.029], [0.43, 0]], Color("c7a989"), 20)

	# The ferrule seats against the crown, covering the walnut tenon.
	turn.call([[0.118, 0.532], [0.14, 0.539], [0.143, 0.547], [0.139, 0.554],
		[0.118, 0.558], [0.103, 0.560]], polish, 16)
	turn.call([[0.103, 0.560], [0.098, 0.58]], groove, 16)
	turn.call([[0.098, 0.58], [0.112, 0.588], [0.112, 0.594],
		[0.101, 0.601], [0.067, 0.601]], polish, 16)
	var grip: Array[Vector2] = []
	for p: Array in [[0.081, 0.59], [0.092, 0.60], [0.091, 0.618],
			[0.097, 0.626], [0.104, 0.643], [0.098, 0.653], [0.087, 0.66],
			[0.074, 0.676], [0.070, 0.70], [0.080, 0.75], [0.098, 0.792],
			[0.108, 0.831], [0.108, 0.853], [0.103, 0.867], [0.086, 0.883],
			[0.092, 0.893], [0.113, 0.906], [0.115, 0.929], [0.107, 0.944],
			[0.091, 0.952], [0.071, 0.966]]:
		grip.append(Vector2(p[0] * s.x, p[1] * s.y))
	# Walnut grain runs lengthwise. Rotate its tangent with its UV.
	var stock := Kit.new()
	stock.lathe(grip, Kit.HERE, walnut, 0, 16)
	var wood: Kit.Buf = stock._bufs[walnut]
	for i in wood.v.size():
		var old := wood.t[i]
		var along := wood.n[i].cross(Vector3(old.x, old.y, old.z)).normalized()
		wood.t[i] = Vector4(along.x, along.y, along.z, old.w)
		wood.uv[i] = Vector2(-wood.uv[i].y, wood.uv[i].x)
	k.tint = c.lerp(Color.WHITE, 0.88)
	k.raw(walnut, k.frame, wood.v, wood.n, wood.t, wood.uv, wood.tri)
	turn.call([[0.070, 0.955], [0.095, 0.962], [0.097, 0.977], [0.09, 1],
		[0.059, 1], [0.050, 0.994], [0.038, 0.993], [0.025, 0.999], [0, 0.999]], polish, 12)

	# Two interlocked eyes at right angles suspend the striker. The ball
	# clears the surface even when the open bell sits on a tabletop.
	turn.call([[0, 0.49], [0.021, 0.476], [0.053, 0.474], [0.067, 0.484],
		[0.077, 0.502]], groove, 12)
	k.tint = polish
	for eye in 2:
		var center := 0.452 if eye == 0 else 0.381
		var rise := 0.048 if eye == 0 else 0.052
		k.sheet(12, 6, func(u: float, v: float) -> Vector3:
			var a := TAU * u
			var wire := Vector3(cos(a) * cos(TAU * v), sin(a) * cos(TAU * v), -sin(TAU * v))
			return Vector3(0.044 * s.x * cos(a), s.y * (center + rise * sin(a)), 0) + wire * s.x * 0.0093,
			Kit.put(0, 0, 0, eye * 90), brass, Vector2(s.y * 0.29, s.x * 0.058))
	# Start tangent to the pole so every meridian of the striker shares
	# the same normal there, without a pinched highlight at the centre.
	turn.call([[0, 0.014], [0.021, 0.014], [0.051, 0.025], [0.074, 0.046],
		[0.084, 0.076], [0.072, 0.107], [0.043, 0.125], [0.031, 0.131],
		[0.015, 0.16], [0.011, 0.306], [0.026, 0.318], [0.024, 0.341],
		[0, 0.348]], Color("fff1d7"), 12)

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

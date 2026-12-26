extends RefCounted
## Small loose hardware. Work in mm, then return each finished piece to
## its original bounds before PropLooks handles the requested room fit.

const FRAME_BOX := AABB(Vector3(-0.063312, 0.000788, -0.001400), Vector3(0.126623, 0.042425, 0.131912))
const KEY_BOX := AABB(Vector3(-0.015809, 0.001049, -0.026417), Vector3(0.077488, 0.004451, 0.090226))


static func glasses(k: Kit, o: Dictionary) -> void:
	var shades: bool = o.get("shades", false)
	var f := Kit.new()
	var frame := Mats.of(&"gloss")
	if shades:
		var resin := ShaderMaterial.new()
		resin.shader = preload("res://shaders/house/tortoise.gdshader")
		frame = resin
	var metal := Mats.of(&"brass")
	# Each pane is a single curved, two-sided surface. Tinted lenses use
	# the same glass pass and cast no opaque shadow through the frames.
	var lens := Mats.of(&"glass").duplicate() as ShaderMaterial
	lens.resource_name = "glass"
	lens.set_shader_parameter(&"body", 0.74 if shades else 0.095)
	lens.set_shader_parameter(&"edge", 0.92 if shades else 0.34)
	lens.set_shader_parameter(&"tint", Color("a16b40") if shades else Color("bbdae1"))
	var hue := Color("322328") if o.get("size") is Vector3 else Color("21232b")
	for sign_: float in [-1.0, 1.0]:
		f.tint = hue
		_rim(f, frame, lens, sign_, shades)
		_hinge(f, frame, metal, hue, sign_)
		_temple(f, frame, metal, hue, sign_, shades)
		_rest(f, frame, metal, hue, sign_, shades)
	f.tint = hue
	var span := 8.65 if shades else 10.65
	f.tube([Vector3(-span, 26.4, 0), Vector3(-span + 1.32, 26.6, 0.1),
		Vector3(-5.9, 28.1, 0.12), Vector3(-3.3, 29.25, 0.04), Vector3(0, 29.55, 0),
		Vector3(3.3, 29.25, 0.04), Vector3(5.9, 28.1, 0.12), Vector3(span - 1.32, 26.6, 0.1),
		Vector3(span, 26.4, 0)], [1.08, 1.51, 1.29, 1.14, 1.12, 1.14, 1.29, 1.51, 1.08],
		Kit.HERE, frame, false, 0, 7)
	_finish(k, f, FRAME_BOX)


## A broad polished brow and a finer rim under the lens. Both the
## frame and lens follow the same slightly squared oval.
static func _rim(k: Kit, frame: Material, lens: Material, s: float, shades: bool) -> void:
	var rx := 24.8 if shades else 24.0
	var ry := 19.25 if shades else 20.0
	var square := 0.32 if shades else 0.13
	var cx := (32.8 if shades else 34.0) * s
	var ring := [Vector2(-1.36, 0), Vector2(-1.31, 0.90), Vector2(-0.87, 1.22),
		Vector2(0.81, 1.22), Vector2(1.35, 0.74), Vector2(1.35, -0.76),
		Vector2(0.83, -1.29), Vector2(-1.03, -1.29), Vector2(-1.36, 0)]
	var edge := func(u: float, v: float) -> Vector3:
		var d := Vector2.from_angle(TAU * u)
		var section: Vector2 = ring[roundi(v * 8.0)]
		var wide := section.x * (1.56 if shades else 1.0) * (1.0 + 0.115 * d.y)
		return Vector3(cx + (rx + wide) * d.x * (1.0 + square * d.y * d.y),
			22.0 + (ry + wide) * d.y * (1.0 + square * d.x * d.x), section.y)
	k.sheet(40, 8, edge, Kit.HERE, frame, Vector2(141, 8.5))
	# The front of the meniscus lies behind the lip of the eyewire.
	k.tint = Color.WHITE
	var first := (k._bufs[lens] as Kit.Buf).v.size() if k._bufs.has(lens) else 0
	k.lathe([[0, -1.16], [0.41, -0.97], [0.76, -0.49], [1, 0.07]],
		Kit.put(cx, 22, 0, 0, 90), lens, 0.0, 40)
	var b: Kit.Buf = k._bufs[lens]
	for i in range(first, b.v.size()):
		var a := TAU * ((i - first) % 41) / 40.0
		var p := b.v[i]
		var x := (p.x - cx) * (rx - 0.38) * (1.0 + square * sin(a) * sin(a))
		var y := (p.y - 22.0) * (ry - 0.38) * (1.0 + square * cos(a) * cos(a))
		b.v[i] = Vector3(cx + x, 22 + y, p.z)
		b.n[i] = Vector3(x * 0.0042, y * 0.0057, -1).normalized()
		b.uv[i] = Vector2(x, y)


## Flattened endpiece with a recessed brass hinge pin and a pair of
## front rivets. The wire and the temple each bury into the joint.
static func _hinge(k: Kit, frame: Material, metal: Material, hue: Color, s: float) -> void:
	var side := Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	k.tint = hue
	k.extrude([[56, 24.7], [59.7, 25.6], [61.36, 26.6], [61.55, 29.75],
		[60.97, 30.45], [57.3, 30.05], [55.05, 29.4]], 2.5, side * Kit.put(0, 0, 0.34), frame, 0.32)
	k.tint = Color("bfaa89")
	k.lathe([[0, -2.54], [1.19, -2.54], [1.19, 2.52], [0.92, 2.74], [0, 2.74]],
		Kit.put(s * 60, 27.8, 2.02), metal, 0.0, 8)
	k.tint = Color("61432e")
	k.box(Vector3(1.41, 0.055, 0.24), Kit.put(s * 60, 30.55, 2.02, 27 * s), metal, 0.0)
	k.tint = Color("f4e1b9")
	for y: float in [27.0, 28.91]:
		k.lathe([[0.52, 0], [0.52, 0.27], [0.37, 0.38], [0, 0.4]],
			Kit.put(s * 59.66, y, -0.86, 0, -90), metal, 0.0, 7)


static func _temple(k: Kit, frame: Material, metal: Material, hue: Color, s: float, shades: bool) -> void:
	k.tint = hue
	# A paddle at the hinge tapers into a thin shaft, gently flaring
	# again over the ears. The last section turns down to the table.
	var sections := [Vector3(60.1, 27.7, 2.55), Vector3(60.42, 27.7, 4.6),
		Vector3(60.9, 27.6, 11.7), Vector3(61.72, 27.25, 29), Vector3(62, 26.3, 62),
		Vector3(61.7, 25.9, 89.4), Vector3(61.42, 25.1, 97.5), Vector3(60.9, 22.0, 105.9),
		Vector3(60.4, 15.9, 113.2), Vector3(60.05, 8.1, 120.3), Vector3(59.6, 3.55, 125.4),
		Vector3(59.2, 2.71, 128), Vector3(59.02, 2.71, 129.73)]
	var wide := [0.64, 1.29, 1.15, 0.89, 0.84, 0.94, 1.18, 1.32, 1.44, 1.36, 1.31, 1.29, 0.38]
	var deep := [1.86, 2.31, 2.18, 1.38, 1.24, 1.35, 1.55, 1.89, 2.52, 2.48, 2.08, 1.83, 0.45]
	var arm := func(u: float, v: float) -> Vector3:
		var j := roundi(v * 12.0)
		var p: Vector3 = sections[j]
		var edge := Vector2.from_angle(-u * TAU)
		var thickness := float(wide[j]) * (1.07 if shades else 1.0)
		return Vector3(p.x + edge.x * thickness, p.y + edge.y * float(deep[j]), p.z)
	var side := Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	k.sheet(8, 12, arm, side, frame, Vector2(9, 133))
	k.sphere(Vector3(0.64, 0.64, 0.55), Vector3(s * 59.02, 2.71, 129.65), frame, 6)
	k.tint = Color("e5ca9e")
	k.extrude([[2.0, 0.0], [0.8, 0.48], [-2, 0], [0.8, -0.48]], 0.33,
		side * Kit.put(61.88, 27.71, 9, 90), metal, 0.08)


static func _rest(k: Kit, frame: Material, metal: Material, hue: Color, s: float, shades: bool) -> void:
	k.tint = Color("c1ab86")
	k.tube([Vector3(s * (8.25 if shades else 10.5), 21, 0.4), Vector3(s * 9.24, 20.6, 2.58),
		Vector3(s * 8.4, 19.17, 4.16)], 0.53, Kit.HERE, metal, false, 0, 6)
	k.tint = hue.lightened(0.13)
	k.sphere(Vector3(1.19, 3.78, 2.08), Kit.put(s * 8.15, 18.15, 4.73, s * 21, 12, s * 15), frame, 8)


## A split steel ring threads through three different punched blanks.
## The overlapping tips follow the back arc, clear of the bows.
static func keys(k: Kit, _o: Dictionary) -> void:
	var f := Kit.new()
	var nickel := Mats.of(&"chrome")
	var wire := []
	var radii := []
	for degrees: int in [165, 176, 187, 198, 209, 220, 231, 242, 253, 264, 275, 286,
			297, 308, 319, 330, 341, 352, 363, 367, 373, 377, 386, 395, 404, 413,
			417, 423, 427, 436, 445, 454, 463, 467, 473, 477, 486, 495, 504, 513, 522, 531,
			542, 553, 564, 575, 586, 597, 608, 619, 630, 641, 652, 663, 674, 685]:
		var angle := float(degrees)
		var lift := smoothstep(363, 377, angle) - smoothstep(413, 427, angle) + smoothstep(463, 477, angle)
		# Two full-gauge strands on the counter, pinched where they
		# pass over and under the punched metal.
		var lead := smoothstep(319, 341, angle)
		var tail := smoothstep(501, 531, angle)
		var y := lerpf(1.84, 1.60, lead) + 3.30 * lift - 1.38 * tail
		radii.append(0.91 - 0.35 * (lead - tail))
		wire.append(Vector3(sin(deg_to_rad(angle)) * 15, y, cos(deg_to_rad(angle)) * 15))
	f.tube(wire, radii, Kit.HERE, nickel, false, 1, 6)
	for i in 3:
		var material := Mats.of(&"brass") if i == 1 else nickel
		var colour: Color = [Color("d2c3af"), Color("edd295"), Color("c6d6e5")][i]
		var at := Kit.put(0, 3.25, 0, 10 + i * 50)
		_bow(f, at, material, colour, i)
		_blade(f, at, material, colour, i)
	_finish(k, f, KEY_BOX)


static func _bow(k: Kit, at: Transform3D, metal: Material, colour: Color, index: int) -> void:
	var profile := [0.62, 0.94, 0.94, 0.62, -0.62, -0.94, -0.94, -0.62, 0.62]
	var gauge := [2.74, 3.04, 0.958, 1.0, 1.0, 0.958, 3.04, 2.74, 2.74]
	var head := func(u: float, v: float) -> Vector3:
		var theta := u * TAU
		var j := roundi(v * 8)
		var d := Vector2(sin(theta), cos(theta))
		var outer := Vector2(6.78, 8.0) * d
		if index == 0:
			outer.x *= 1.0 + 0.17 * d.y
		elif index == 1:
			outer *= cos(PI / 8) / cos(fposmod(theta, PI / 4) - PI / 8)
		else:
			outer *= Vector2(1.0 + 0.38 * d.y * d.y, 1.0 + 0.30 * d.x * d.x)
		var p := (outer if j >= 2 and j <= 5 else d) * float(gauge[j])
		if j >= 2 and j <= 5: p.y += 3.06
		return Vector3(p.x, profile[j], 15 + p.y)
	k.tint = colour
	k.sheet(16, 8, head, at, metal, Vector2(46, 17))
	# Dark stamped cartouche with two, three or four raised dashes.
	k.tint = colour.darkened(0.47)
	k.extrude([[-3.72, 21.52], [-2.88, 20.37], [2.88, 20.37], [3.72, 21.52],
		[2.88, 22.67], [-2.88, 22.67]], 0.12, at * Kit.put(0, 0.94, 0, 0, 90), metal, 0.045)
	k.tint = Color.WHITE
	for j in 2 + index:
		var x := (j - 0.5 * (1 + index)) * 1.27
		k.box(Vector3(0.54, 0.12, 1.35), at * Kit.put(x, 1.04, 21.52, 18), metal, 0.0)


static func _blade(k: Kit, at: Transform3D, metal: Material, colour: Color, index: int) -> void:
	var bites: Array = [[2.92, 1.23, 2.35, 1.67, 3.04, 1.16],
		[1.38, 2.88, 2.61, 1.05, 1.29, 2.41],
		[1.14, 1.85, 3.02, 1.84, 2.67, 2.95]][index]
	var blade := [[-3.02, 23.5], [3.02, 23.5], [3.02, 26.4], [5.16, 26.4],
		[5.16, 29.1], [4.28, 29.1]]
	for j in bites.size():
		var z := 31.1 + 4.84 * j
		var r := 4.28 - float(bites[j])
		blade.append_array([[4.28, z], [r, z + 1.68], [r, z + 2.59], [4.28, z + 4.22]])
	blade.append_array([[4.28, 60.74], [1.58, 64.0], [-2.1, 64.0], [-4.25, 61.31],
		[-4.25, 29.45], [-5.16, 29.45], [-5.16, 26.4], [-3.02, 26.4]])
	# The long underside lands and both outside ends of the ring share
	# one bearing plane, even with the three different blank thicknesses.
	var base := -1.99
	var gauge := 3.05 + 0.22 * index
	k.tint = colour
	k.extrude(blade, gauge, at * Kit.put(0, base + 0.5 * gauge, 0, 0, 90), metal, 0.25)
	# A stepped ward, with a dark milling pass alongside the raised land.
	for sign_: float in [-1.0, 1.0]:
		var face := base + (gauge if sign_ > 0.0 else 0.0)
		k.tint = colour.darkened(0.38)
		k.extrude([[-3.23, 28.24], [-1.5, 28.24], [-1.5, 63.47], [-3.23, 61.38]],
			0.14, at * Kit.put(0, face - sign_ * 0.007, 0, 0, 90), metal, 0.041)
		k.tint = colour.lightened(0.22)
		k.extrude([[-1.64, 28.07], [-1.34, 27.62], [-0.92, 27.62], [-0.64, 28.07],
			[-0.64, 63.21], [-1.64, 63.21]], 0.28, at * Kit.put(0, face + sign_ * 0.058, 0, 0, 90), metal, 0.11)


static func _finish(k: Kit, src: Kit, target: AABB) -> void:
	var first: Kit.Buf = src._bufs.values()[0]
	var bounds := AABB(first.v[0], Vector3.ZERO)
	for b: Kit.Buf in src._bufs.values():
		for p: Vector3 in b.v: bounds = bounds.expand(p)
	var gain := target.size / bounds.size
	var place := k.frame * Transform3D(Basis.from_scale(gain), target.position - bounds.position * gain)
	for material: Material in src._bufs:
		var b: Kit.Buf = src._bufs[material]
		for j in b.uv.size(): b.uv[j] *= 0.001
		k.raw(material, place, b.v, b.n, b.t, b.uv, b.tri)
		var dst: Kit.Buf = k._bufs[material]
		var offset := dst.c.size() - b.c.size()
		if offset == 0:
			dst.c = b.c
		else:
			for i in b.c.size(): dst.c[offset + i] = b.c[i]

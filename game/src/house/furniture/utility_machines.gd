class_name UtilityMachines
extends RefCounted
## Fronts are rings and separate panels, so opening a porthole really reveals a cavity.

const P := preload("res://src/house/furniture/utility_parts.gd")


static func washer(root: Node3D) -> void:
	root.add_to_group("washer")
	_machine(root, -0.62, 0.60, 0.13, false)


static func dryer(root: Node3D) -> void:
	_machine(root, 0.02, 0.58, 0.0, true)


static func _machine(root: Node3D, x: float, width: float, offset: float, dry: bool) -> void:
	var k := Kit.new()
	root.transform = Kit.put(x, 0, -4.98)
	var frame := Kit.HERE
	k.frame = frame
	var enamel := P.WHITE if not dry else Color(0.85, 0.87, 0.83)
	# Leave feet and a real hollow body instead of an invisible full collision cube.
	for sx: float in [-1.0, 1.0]:
		for z: float in [0.07, 0.43]:
			k.cylinder(0.023, 0.036, Vector3(sx * (width * 0.5 - 0.055), 0, z), P.mat(k, &"rubber", P.DARK))
		P.box(k, root, Vector3(0.016, 0.80, 0.49), Kit.put(sx * (width * 0.5 - 0.008), 0.435, 0.245), &"gloss", enamel)
		for y: float in [0.12, 0.72]:
			k.box(Vector3(0.002, 0.013, 0.34), Vector3(sx * (width * 0.5 + 0.0005), y, 0.24), P.mat(k, &"gloss", Color(0.68, 0.70, 0.66)), 0.001)
	P.box(k, root, Vector3(width - 0.032, 0.014, 0.49), Kit.put(0, 0.828, 0.245), &"gloss", enamel)
	P.box(k, root, Vector3(width - 0.032, 0.030, 0.47), Kit.put(0, 0.05, 0.24), &"black_metal")
	P.box(k, root, Vector3(width - 0.032, 0.76, 0.014), Kit.put(0, 0.435, 0.009), &"brushed_metal")
	# Keep the audited strips around the two openings. The enamel skin is a
	# single pressing, including the washer's narrow right-hand return.
	var r := 0.165 if not dry else 0.18
	var cy := 0.427
	var edge := r + 0.025
	for side: float in [-1.0, 1.0]:
		var a := -width * 0.5 if side < 0 else offset + edge
		var b := offset - edge if side < 0 else width * 0.5
		if b > a:
			Kit.solid(root, Vector3(b - a, 0.80, 0.016), Kit.put((a + b) * 0.5, 0.435, 0.495), Mats.surf(&"gloss"), Mats.color(&"gloss", enamel))
	for span: Vector2 in [Vector2(0.07, cy - edge), Vector2(cy + edge, 0.835)]:
		Kit.solid(root, Vector3(edge * 2, span.y - span.x, 0.016), Kit.put(offset, (span.x + span.y) * 0.5, 0.495), Mats.surf(&"gloss"), Mats.color(&"gloss", enamel))
	_face(k, width, offset, cy, r, enamel)
	var face := Kit.put(offset, cy, 0.507) * P.OUT
	# A folded boot returns into the drum. Its bead compresses against the door.
	k.lathe([[r + 0.004, -0.006], [r + 0.004, -0.002], [r, 0.003], [r - 0.005, 0.0052],
			[r - 0.009, 0.0048], [r - 0.014, -0.001], [r - 0.015, -0.011],
			[r - 0.019, -0.014], [r - 0.022, -0.019], [r - 0.020, -0.024], [r - 0.022, -0.032]],
			face, P.mat(k, &"rubber", Color("484c49") if dry else Color("383c3f")), 0.0, 48)
	k.lathe([[r - 0.020, -0.031], [r - 0.024, -0.029], [r - 0.024, -0.026],
			[r - 0.022, -0.024], [r - 0.019, -0.024]], face, P.mat(k, &"chrome"), 0.0, 48)
	_drum(k, root, frame, offset, cy, r - 0.022)
	_controls(k, width, dry, root, frame)
	_service(k, width, enamel, dry)
	_mount(k, offset, cy, r)
	var body := k.build(root, "Housing")
	if Kit.keep: body.set_meta(&"kit", _housing_shadow(width, offset, cy, r))
	_door(root, frame, offset, cy, r, dry)


## Join the rim to actual corner angles, even when the opening is off centre.
static func _face(k: Kit, width: float, x: float, y: float, r: float, enamel: Color, shadow := false) -> void:
	var h := width * 0.5
	var centre := Vector2(x, y)
	var corners := [Vector2(h, 0.835), Vector2(-h, 0.835), Vector2(-h, 0.035), Vector2(h, 0.035)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var start := (a - centre).angle()
		var arc := (a - centre).angle_to(b - centre)
		var panel := func(u: float, v: float) -> Vector3:
			var inner := centre + Vector2.from_angle(start + arc * u) * (r - 0.002)
			var p := inner.lerp(a.lerp(b, u), v)
			return Vector3(p.x, p.y, 0.503)
		k.sheet(6 if shadow else 16, 1, panel, Kit.HERE, P.mat(k, &"gloss", enamel), Vector2(0.6, 0.19))
	if shadow: return
	for s: float in [-1, 1]:
		k.box(Vector3(0.005, 0.8, 0.015), Vector3(s * (h - 0.0025), 0.435, 0.495), P.mat(k, &"gloss", enamel), 0.0006)
	for height: float in [0.038, 0.832]:
		k.box(Vector3(width - 0.009, 0.006, 0.016), Vector3(0, height, 0.4945), P.mat(k, &"gloss", enamel), 0.0005)


static func _housing_shadow(width: float, x: float, y: float, r: float) -> Kit:
	var k := Kit.new()
	var solid := Mats.of(&"gloss")
	for s: float in [-1, 1]:
		for z: float in [0.07, 0.43]:
			k.box(Vector3(0.043, 0.036, 0.043), Vector3(s * (width * 0.5 - 0.055), 0.018, z), solid, 0)
		k.box(Vector3(0.016, 0.80, 0.503), Vector3(s * (width * 0.5 - 0.008), 0.435, 0.2515), solid, 0)
	for h: float in [0.05, 0.825]:
		k.box(Vector3(width, 0.02, 0.491), Vector3(0, h, 0.2455), solid, 0)
	k.box(Vector3(width - 0.032, 0.77, 0.014), Vector3(0, 0.435, 0.009), solid, 0)
	k.box(Vector3(width - 0.012, 0.084, 0.016), Vector3(0, 0.105, 0.511), solid, 0)
	k.box(Vector3(width - 0.012, 0.115, 0.01), Vector3(0, 0.759, 0.508), solid, 0)
	k.box(Vector3(0.05, 0.05, 0.02), Vector3(-0.06, 0.765, 0.523), solid, 0)
	_face(k, width, x, y, r, P.WHITE, true)
	# The open mouth, lower lip and steel drum remain hollow when the door swings away.
	k.lathe([[r + 0.004, 0.501], [r - 0.011, 0.512], [r - 0.023, 0.48],
			[r - 0.022, 0.126], [0, 0.126]], Kit.put(x, y, 0) * P.OUT, solid, 0, 24)
	return k


static func _drum(k: Kit, root: Node3D, frame: Transform3D, x: float, y: float, r: float) -> void:
	var steel := P.mat(k, &"brushed_metal", Color(0.73, 0.75, 0.74))
	var front := 0.478
	var back := 0.12
	# Each patch has a real eight-sided hole. 240 holes, 1920 quads, merged into the housing mesh.
	for row in 6:
		for col in 40:
			var angle := TAU * (col + 0.5) / 40.0
			var z := lerpf(back, front, (row + 0.5) / 6.0)
			for i in 8:
				var a := TAU * i / 8.0
				var b := TAU * (i + 1) / 8.0
				var corners: Array[Vector3] = []
				for s: Vector2 in [Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 1)]:
					var d := Vector2(cos(s.x), sin(s.x))
					var outside := d / maxf(absf(d.x), absf(d.y)) * Vector2(PI * r / 40.0, (front - back) / 12.0)
					var p := (d * 0.0026).lerp(outside, s.y)
					var t := angle + p.x / r
					corners.append(Vector3(x + cos(t) * r, y + sin(t) * r, z + p.y))
				k.quad(corners[3], corners[2], corners[1], corners[0], steel)
	# A darker tub behind the perforations, concentric pressings in the back plate
	# and a rolled lip. Keep the paddles and the five cat contacts in place.
	var axis := Kit.put(x, y, back) * P.OUT
	k.lathe([[r + 0.006, front - back], [r + 0.006, 0]], axis, P.mat(k, &"rubber", P.DARK), 0, 40)
	k.lathe([[0, 0], [r + 0.006, 0], [r, 0.006], [r - 0.012, 0.010], [r - 0.024, 0.006],
			[r * 0.57, 0.006], [r * 0.54, 0.009], [r * 0.50, 0.009], [r * 0.47, 0.006],
			[0.044, 0.006], [0.029, 0.017], [0.024, 0.018], [0.02, 0.015], [0, 0.015]],
			axis, P.mat(k, &"brushed_metal", Color("ced0ca")), 0, 36)
	for i in 6:
		var a := TAU * i / 6.0
		k.lathe([[0.004, 0.005], [0.0035, 0.007], [0, 0.0074]],
				axis * Kit.put(cos(a) * 0.059, 0, sin(a) * 0.059), P.mat(k, &"brushed_metal"), 0, 8)
	k.tint = Color(0.73, 0.75, 0.74)
	for i in 3:
		var a := TAU * i / 3.0
		k.rod(Vector3(x + cos(a) * (r - 0.009), y + sin(a) * (r - 0.009), back + 0.02), Vector3(x + cos(a) * (r - 0.009), y + sin(a) * (r - 0.009), front - 0.02), 0.009, steel)
	# Small contact strips follow the lower curve, allowing a cat to enter rather than stand in a solid machine.
	for i in 5:
		var a := -PI * 0.5 + (i - 2) * 0.24
		Kit.solid(root, Vector3(0.037, 0.012, front - back), frame * Kit.put(x + cos(a) * r, y + sin(a) * r - 0.006, (front + back) * 0.5, 0, 0, rad_to_deg(a + PI * 0.5)), &"metal", Mats.color(&"brushed_metal"))


static func _plate(k: Kit, width: float, height: float, depth: float, at: Variant, radius: float, mat: Material) -> void:
	k.extrude(Kit.round_rect(width, height, radius, 3), depth, at, mat, 0)


static func _screw(k: Kit, at: Vector3) -> void:
	k.lathe([[0.0031, -0.0003], [0.0031, 0.0004], [0.0025, 0.0009], [0, 0.0009]],
			Kit.put(at.x, at.y, at.z) * P.OUT, P.mat(k, &"brushed_metal"), 0.0, 8)
	for i in 2:
		k.box(Vector3(0.0041, 0.0008, 0.0002), Kit.put(at.x, at.y, at.z + 0.00095, 0, 0, 21 + i * 90), P.mat(k, &"plastic", P.DARK), 0)


static func _service(k: Kit, width: float, enamel: Color, dry: bool) -> void:
	k.box(Vector3(width - 0.012, 0.078, 0.019), Vector3(0, 0.105, 0.509), P.mat(k, &"gloss", enamel), 0.002)
	var x := width * 0.5 - 0.075
	_plate(k, 0.108, 0.067, 0.002, Vector3(x, 0.106, 0.519), 0.013, P.mat(k, &"rubber", Color("5e635e")))
	_plate(k, 0.105, 0.064, 0.005, Vector3(x, 0.106, 0.521), 0.012, P.mat(k, &"plastic", enamel))
	_plate(k, 0.027, 0.006, 0.0006, Vector3(x, 0.133, 0.5236), 0.003, P.mat(k, &"plastic", Color("60635d")))
	k.box(Vector3(0.022, 0.002, 0.003), Vector3(x, 0.131, 0.524), P.mat(k, &"gloss", enamel), 0.0004)
	# Deep return-air grille on the dryer. The washer has a shorter bank of slots.
	var length := 0.328 if dry else 0.132
	var left := -width * 0.5 + 0.041
	var vents := 6 if dry else 4
	for i in vents:
		var y := 0.105 + (i - (vents - 1) * 0.5) * 0.009
		_plate(k, length, 0.005, 0.0008, Vector3(left + length * 0.5, y, 0.5187), 0.0023, P.mat(k, &"rubber", P.DARK))
		k.box(Vector3(length - 0.002, 0.0025, 0.005), Kit.put(left + length * 0.5, y + 0.002, 0.5198, 0, 17), P.mat(k, &"gloss", enamel), 0)
	for i in (4 if dry else 1):
		var rib := left + length * (i + 1) / (5.0 if dry else 2.0)
		k.box(Vector3(0.004, vents * 0.009, 0.002), Vector3(rib, 0.105, 0.519), P.mat(k, &"gloss", enamel), 0)
	for s: float in [-1, 1]:
		_screw(k, Vector3(s * (width * 0.5 - 0.015), 0.105, 0.5185))
		k.lathe([[0.022, 0.017], [0.024, 0.019], [0.024, 0.025], [0.022, 0.027]],
				Vector3(s * (width * 0.5 - 0.055), 0, 0.43), P.mat(k, &"brushed_metal"), 0, 12)


## Printed lines sit just proud of the panel. Each stroke uses one strip.
static func _ink(k: Kit, at: Vector3, points: Array, color: Color, weight := 0.0014) -> void:
	var last := points.size() - 1
	var line := func(u: float, v: float) -> Vector3:
		var i := roundi(u * last)
		var direction: Vector2 = points[mini(i + 1, last)] - points[maxi(i - 1, 0)]
		var p: Vector2 = points[i] + direction.orthogonal().normalized() * (weight * (v - 0.5))
		return Vector3(p.x, p.y, 0)
	k.sheet(last, 1, line, at, P.mat(k, &"gloss", color), Vector2(0.03, weight))


static func _icon(k: Kit, at: Vector3, symbol: StringName, color: Color) -> void:
	match symbol:
		&"wash":
			_ink(k, at, [Vector2(-0.009, 0.006), Vector2(-0.006, -0.006), Vector2(0.006, -0.006), Vector2(0.009, 0.006)], color)
			var wave := []
			for j in 15: wave.append(Vector2((j - 7) * 0.001, 0.001 + 0.0011 * sin(j * PI / 3.5)))
			_ink(k, at, wave, color)
		&"heat":
			for i in 3:
				var steam := []
				for j in 9: steam.append(Vector2((i - 1) * 0.005 + 0.001 * sin(j * PI / 4.0), (j - 4) * 0.0015))
				_ink(k, at, steam, color)
		&"start":
			_ink(k, at, [Vector2(-0.007, 0.006), Vector2(0.001, 0), Vector2(-0.007, -0.006), Vector2(-0.007, 0.0066)], color, 0.0018)
			for d: float in [0.005, 0.009]: _ink(k, at, [Vector2(d, 0.006), Vector2(d, -0.006)], color, 0.002)
		_:
			var curve := []
			for j in 21:
				var t := j / 20.0
				var angle := TAU * t
				var radius := 0.0068
				if symbol == &"power": angle = PI * (0.68 + 1.64 * t)
				if symbol == &"spin":
					angle *= 1.8
					radius = 0.001 + 0.0065 * t
				curve.append(Vector2.from_angle(angle) * radius)
			_ink(k, at, curve, color)
			if symbol == &"power": _ink(k, at, [Vector2(0, 0), Vector2(0, 0.008)], color)
			if symbol == &"clock": _ink(k, at, [Vector2(0, 0.0045), Vector2.ZERO, Vector2(0.0033, -0.002)], color)


static func _controls(k: Kit, width: float, dry: bool, root: Node3D, frame: Transform3D) -> void:
	var ivory := Color("dcdfd6") if dry else P.WHITE
	var accent := Color("9b623e") if dry else Color("346364")
	var print_color := Color("3d4443")
	k.box(Vector3(width - 0.008, 0.116, 0.009), Vector3(0, 0.759, 0.507), P.mat(k, &"plastic", ivory), 0.002)
	k.box(Vector3(width - 0.014, 0.0024, 0.001), Vector3(0, 0.708, 0.5116), P.mat(k, &"gloss", accent), 0)
	# Powder drawer and condensate reservoir have an undercut finger pull.
	var drawer := -width * 0.5 + 0.084
	_plate(k, 0.134, 0.078, 0.002, Vector3(drawer, 0.761, 0.512), 0.006, P.mat(k, &"plastic", print_color))
	_plate(k, 0.131, 0.075, 0.006, Vector3(drawer, 0.761, 0.515), 0.005, P.mat(k, &"gloss", ivory))
	_plate(k, 0.102, 0.014, 0.001, Vector3(drawer, 0.749, 0.5182), 0.005, P.mat(k, &"rubber", Color("505350")))
	k.extrude([Vector2(-0.054, 0.003), Vector2(-0.05, -0.0025), Vector2(0.05, -0.0025), Vector2(0.054, 0.003)],
			0.012, Kit.put(drawer, 0.755, 0.523, 0, 7), P.mat(k, &"brushed_metal"), 0.0009)
	_icon(k, Vector3(drawer - 0.043, 0.779, 0.5183), &"heat" if dry else &"wash", accent)
	# Indexed selector. A chrome skirt surrounds the enamel cap.
	var selector := Kit.put(-0.06, 0.765, 0.5115) * P.OUT
	k.lathe([[0.030, -0.001], [0.03, 0.001], [0.028, 0.003], [0, 0.003]],
			selector, P.mat(k, &"rubber", print_color), 0, 32)
	k.lathe([[0.024, 0.002], [0.027, 0.004], [0.027, 0.016], [0.025, 0.020], [0.021, 0.021], [0.018, 0.017]],
			selector, P.mat(k, &"chrome"), 0, 32)
	k.lathe([[0.021, 0.017], [0.021, 0.0203], [0.016, 0.0215], [0, 0.0217]],
			selector, P.mat(k, &"gloss", ivory), 0, 28)
	k.box(Vector3(0.0025, 0.011, 0.001), Vector3(-0.06, 0.781, 0.5331), P.mat(k, &"plastic", accent), 0)
	for i in range(-6, 7):
		var a := PI * i / 8.0
		var major := i % 3 == 0
		k.box(Vector3(0.002, 0.008 if major else 0.004, 0.0006),
				Kit.put(-0.06 - sin(a) * 0.036, 0.765 + cos(a) * 0.036, 0.5116, 0, 0, rad_to_deg(a)),
				P.mat(k, &"gloss", accent if major else print_color), 0)
	_icon(k, Vector3(-0.116, 0.77, 0.5118), &"heat" if dry else &"wash", print_color)
	_icon(k, Vector3(-0.004, 0.77, 0.5118), &"clock" if dry else &"spin", print_color)
	# Recessed readout and a bank of three push buttons. Keep the washer's
	# standby dashes, leave the dryer's glass dark.
	_plate(k, 0.14, 0.047, 0.003, Vector3(0.097, 0.778, 0.5125), 0.006, P.mat(k, &"brushed_metal"))
	_plate(k, 0.136, 0.043, 0.003, Vector3(0.097, 0.778, 0.5135), 0.005, P.mat(k, &"gloss", Color("1c2625")))
	for i in 3:
		var x := 0.048 + i * 0.049
		_plate(k, 0.042, 0.023, 0.002, Vector3(x, 0.735, 0.512), 0.005, P.mat(k, &"rubber", print_color))
		_plate(k, 0.039, 0.020, 0.007, Vector3(x, 0.735, 0.515), 0.004, P.mat(k, &"plastic", ivory))
		var symbol: StringName = [&"heat", &"clock" if dry else &"spin", &"power"][i]
		_icon(k, Vector3(x, 0.735, 0.5188), symbol, print_color)
		if not dry:
			_plate(k, 0.014, 0.0027, 0.0005, Vector3(0.085 + i * 0.023, 0.778, 0.5151),
					0.001, P.mat(k, &"gloss", Color("92bc86")))
	_icon(k, Vector3(0.047, 0.778, 0.5153), &"clock" if dry else &"wash", Color("678381"))
	k.lathe([[0.006, 0.51], [0.006, 0.515], [0.004, 0.517], [0, 0.517]],
			Kit.put(0.193, 0.762, 0) * P.OUT, P.mat(k, &"chrome"), 0, 14)
	k.lathe([[0.023, 0.511], [0.023, 0.513], [0.020, 0.514], [0, 0.514]],
			Kit.put(0.237, 0.762, 0) * P.OUT, P.mat(k, &"rubber", print_color), 0, 24)
	k.lathe([[0.020, 0.513], [0.0195, 0.518], [0.017, 0.52], [0, 0.52]],
			Kit.put(0.237, 0.762, 0) * P.OUT, P.mat(k, &"gloss", accent), 0, 24)
	_icon(k, Vector3(0.237, 0.762, 0.5203), &"start", P.WHITE)
	# An emissive lens is visible even with the room bulb off; it does not add an expensive point light.
	var glow := Mats.of(&"gloss").duplicate() as ShaderMaterial
	glow.shader = load("res://shaders/house/glow.gdshader")
	glow.set_shader_parameter("light", Color(0.22, 0.85, 0.26) if not dry else Color(0.72, 0.35, 0.08))
	glow.set_shader_parameter("body", Color(0.08, 0.25, 0.09))
	glow.set_shader_parameter("power", 2.0)
	k.tint = Color.WHITE
	var light := Kit.new()
	light.sphere(0.0035, Kit.put(0.193, 0.762, 0.519), glow, 10)
	# It has its own instance parameter so the whole housing cannot accidentally glow.
	var lens := light.build(root, "RunningLight", frame, false)
	lens.set_instance_shader_parameter("on", 1.0 if not dry else 0.0)


## The two outer knuckles belong to the casing. The middle one turns with
## the porthole on its Leaf axis. The opposite strike sits in the rubber bead.
static func _mount(k: Kit, x: float, y: float, r: float) -> void:
	var pivot := x - r
	for dy: float in [-0.052, 0.052]:
		var h := y + dy
		_plate(k, 0.034, 0.037, 0.005, Vector3(pivot - 0.014, h, 0.505), 0.006, P.mat(k, &"brushed_metal"))
		for s: float in [-1, 1]:
			_screw(k, Vector3(pivot - 0.024, h + s * 0.009, 0.5075))
			k.box(Vector3(0.014, 0.007, 0.017), Vector3(pivot - 0.005, h + s * 0.0125, 0.5145), P.mat(k, &"brushed_metal"), 0.0008)
			k.lathe([[0.003, 0.009], [0.005, 0.009], [0.005, 0.016], [0.004, 0.017], [0, 0.017]],
					Kit.put(pivot, h, 0.524, 0, 0, 90 - s * 90), P.mat(k, &"chrome"), 0.0, 10)
		k.cylinder(0.0027, 0.033, Vector3(pivot, h - 0.0165, 0.524), P.mat(k, &"brushed_metal"), 0)
	var catch_x := x + r - 0.009
	_plate(k, 0.022, 0.044, 0.009, Vector3(catch_x, y + 0.015, 0.508), 0.005, P.mat(k, &"plastic", Color("666966")))
	_plate(k, 0.008, 0.018, 0.001, Vector3(catch_x, y + 0.015, 0.5125), 0.002, P.mat(k, &"rubber", P.DARK))
	for s: float in [-1, 1]: _screw(k, Vector3(catch_x, y + 0.015 + s * 0.015, 0.5125))


static func _door(root: Node3D, frame: Transform3D, x: float, y: float, r: float, dry: bool) -> void:
	var hinge := frame * Kit.put(x - r, y, 0.524)
	var leaf := Leaf.hinge(root, "DryerDoor" if dry else "WasherDoor", hinge, Vector3.UP, -88.0, 1.8)
	leaf.handle = Vector3(r * 1.84, 0.015, 0.025)
	leaf.latch = 0.32
	var k := Kit.new()
	var f := Kit.put(r, 0, 0) * P.OUT
	# The inner rebate grips a dished pane. The return ring and gasket are
	# visible from inside the door and leave the middle clear in the shadow.
	k.lathe([[r - 0.032, 0.008], [r - 0.028, -0.009], [r - 0.024, -0.012],
			[r - 0.004, -0.012], [r + 0.001, -0.008], [r + 0.002, 0.007], [r, 0.014], [r - 0.028, 0.014]],
			f, P.mat(k, &"plastic", Color("535957") if dry else Color("394340")), 0, 48)
	k.lathe([[r + 0.001, 0.005], [r + 0.003, 0.008], [r + 0.003, 0.014],
			[r - 0.002, 0.022], [r - 0.008, 0.025], [r - 0.019, 0.026], [r - 0.023, 0.025],
			[r - 0.027, 0.021], [r - 0.027, 0.013]],
			f, P.mat(k, &"gloss" if dry else &"chrome", Color("e5e5dc") if dry else Color.WHITE), 0, 56)
	k.lathe([[r - 0.024, 0.0225], [r - 0.027, 0.0215], [r - 0.030, 0.017], [r - 0.030, 0.012],
			[r - 0.028, 0.012]], f, P.mat(k, &"chrome"), 0, 48)
	k.lathe([[r - 0.029, 0.015], [r - 0.032, 0.013], [r - 0.032, 0.006], [r - 0.031, 0.004]],
			f, P.mat(k, &"rubber", P.DARK), 0, 48)
	k.lathe([[0, -0.017], [r * 0.48, -0.016], [r * 0.64, -0.013],
			[r - 0.044, -0.007], [r - 0.030, 0.008], [r - 0.029, 0.014],
			[r - 0.046, -0.003], [r * 0.63, -0.009], [r * 0.46, -0.012], [0, -0.013]],
			f, P.mat(k, &"glass"), 0.0, 48)
	for dy: float in [-0.052, 0.052]:
		k.lathe([[0.0028, -0.0088], [0.005, -0.0088], [0.005, 0.0088], [0.0028, 0.0088]],
				Vector3(0, dy, 0), P.mat(k, &"chrome"), 0, 12)
		k.box(Vector3(0.019, 0.015, 0.008), Vector3(0.012, dy, 0), P.mat(k, &"brushed_metal"), 0.001)
	# A rounded release paddle spans the rim at the existing grab point.
	var grip := r * 1.85
	k.extrude(Kit.round_rect(0.031, 0.079, 0.009), 0.016, Vector3(grip, 0.012, 0.0185),
			P.mat(k, &"rubber", P.DARK), 0.0009)
	k.extrude(Kit.round_rect(0.022, 0.069, 0.008), 0.006, Vector3(grip + 0.003, 0.012, 0.028),
			P.mat(k, &"plastic", Color("727675") if dry else Color("4f5958")), 0.001)
	for i in 3:
		k.box(Vector3(0.0015, 0.041, 0.0017), Vector3(grip - 0.002 + i * 0.005, 0.012, 0.03035), P.mat(k, &"plastic", P.DARK), 0)
	k.box(Vector3(0.005, 0.013, 0.006), Vector3(2 * r - 0.009, 0.015, -0.013), P.mat(k, &"brushed_metal"), 0.0006)
	var porthole := k.build(leaf, "Porthole")
	if Kit.keep:
		var shade := Kit.new()
		shade.lathe([[r - 0.031, -0.012], [r + 0.002, -0.012], [r + 0.002, 0.024],
				[r - 0.031, 0.024], [r - 0.031, -0.012]], f, Mats.of(&"gloss"), 0, 28)
		shade.box(Vector3(0.031, 0.078, 0.019), Vector3(grip, 0.012, 0.021), Mats.of(&"gloss"), 0)
		porthole.set_meta(&"kit", shade)
	# Narrow chords approximate a disc without colliding with the corners of the stationary face.
	for i in 9:
		var dy := (i - 4) * r * 2.0 / 9.0
		var half := sqrt(maxf(0, r * r - pow(absf(dy) + r * 0.9 / 9.0, 2)))
		leaf.solid(Vector3(half * 2, r * 2 / 9, 0.032), Vector3(r, dy, 0.005), &"glass", Mats.color(&"glass"))

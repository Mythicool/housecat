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
	# The small washer has a right-offset porthole: its entire open sweep misses the west house door.
	var r := 0.165 if not dry else 0.18
	var cy := 0.427
	var edge := r + 0.025
	for side: float in [-1.0, 1.0]:
		var a := -width * 0.5 if side < 0 else offset + edge
		var b := offset - edge if side < 0 else width * 0.5
		if b > a:
			P.box(k, root, Vector3(b - a, 0.80, 0.016), Kit.put((a + b) * 0.5, 0.435, 0.495), &"gloss", enamel)
	for span: Vector2 in [Vector2(0.07, cy - edge), Vector2(cy + edge, 0.835)]:
		P.box(k, root, Vector3(edge * 2, span.y - span.x, 0.016), Kit.put(offset, (span.x + span.y) * 0.5, 0.495), &"gloss", enamel)
	# Four corner patches meet the round aperture without covering it.
	for q in 4:
		var patch := func(u: float, v: float) -> Vector3:
			var a := (q + u) * PI * 0.5
			var circular := Vector2(cos(a), sin(a))
			var outer := circular * edge / maxf(absf(circular.x), absf(circular.y))
			var p := (circular * r).lerp(outer, v)
			return Vector3(offset + p.x, cy + p.y, 0.504)
		k.sheet(12, 2, patch, Kit.HERE, P.mat(k, &"gloss", enamel), Vector2(0.3, 0.04), 0.002)
	var face := Kit.put(offset, cy, 0.507) * P.OUT
	k.lathe([[r - 0.015, -0.030], [r, -0.020], [r + 0.009, 0], [r + 0.003, 0.007], [r - 0.010, 0.003], [r - 0.020, -0.030]], face, P.mat(k, &"rubber", P.DARK), 0.001, 48)
	_drum(k, root, frame, offset, cy, r - 0.022)
	_controls(k, width, dry, root, frame)
	# Toe plate and service flap carry the marks visible at a cat's eye height.
	k.box(Vector3(width - 0.012, 0.078, 0.019), Vector3(0, 0.105, 0.509), P.mat(k, &"gloss", enamel), 0.002)
	k.slab(Vector3(0.105, 0.005, 0.064), 0.012, Kit.put(width * 0.5 - 0.075, 0.106, 0.522, 0, 90), P.mat(k, &"plastic", enamel))
	for i in 8:
		k.box(Vector3(0.028, 0.0012, 0.0008), Kit.put(-width * 0.35 + i * 0.012, 0.090 + (i % 3) * 0.004, 0.520, 0, 0, i * 7.0), P.mat(k, &"plastic", Color(0.46, 0.48, 0.45)), 0.0)
	k.build(root, "Housing")
	_door(root, frame, offset, cy, r, dry)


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
	# Back has shallow stamped ribs; the lip of the drum remains open at the front.
	k.lathe([[0, 0], [r, 0], [r, 0.006], [0, 0.006]], Kit.put(x, y, back) * P.OUT, steel, 0.001, 48)
	for i in 3:
		var a := TAU * i / 3.0
		k.rod(Vector3(x + cos(a) * (r - 0.009), y + sin(a) * (r - 0.009), back + 0.02), Vector3(x + cos(a) * (r - 0.009), y + sin(a) * (r - 0.009), front - 0.02), 0.009, steel)
	# Small contact strips follow the lower curve, allowing a cat to enter rather than stand in a solid machine.
	for i in 5:
		var a := -PI * 0.5 + (i - 2) * 0.24
		Kit.solid(root, Vector3(0.037, 0.012, front - back), frame * Kit.put(x + cos(a) * r, y + sin(a) * r - 0.006, (front + back) * 0.5, 0, 0, rad_to_deg(a + PI * 0.5)), &"metal", Mats.color(&"brushed_metal"))


static func _controls(k: Kit, width: float, dry: bool, root: Node3D, frame: Transform3D) -> void:
	k.box(Vector3(width - 0.028, 0.09, 0.006), Vector3(0, 0.761, 0.508), P.mat(k, &"plastic", P.WHITE), 0.002)
	k.lathe([[0, 0], [0.026, 0], [0.027, 0.014], [0.023, 0.019], [0, 0.019]], Kit.put(-0.06, 0.765, 0.514) * P.OUT, P.mat(k, &"chrome"), 0.001, 32)
	k.box(Vector3(0.002, 0.012, 0.0015), Vector3(-0.06, 0.777, 0.534), P.mat(k, &"plastic", P.DARK), 0.0002)
	for i in 12:
		var a := i * TAU / 15.0 - 1.0
		k.box(Vector3(0.004, 0.0014, 0.001), Kit.put(-0.06 + cos(a) * 0.037, 0.765 + sin(a) * 0.037, 0.515, 0, 0, rad_to_deg(a)), P.mat(k, &"plastic", P.DARK), 0)
	k.box(Vector3(0.081, 0.030, 0.004), Vector3(0.107, 0.765, 0.515), P.mat(k, &"plastic", P.DARK))
	for i in 3:
		k.box(Vector3(0.011, 0.002, 0.002), Vector3(0.084 + i * 0.022, 0.768, 0.518), P.mat(k, &"plastic", Color(0.55, 0.73, 0.49)), 0)
	k.box(Vector3(0.09, 0.044, 0.008), Vector3(-width * 0.5 + 0.062, 0.765, 0.515), P.mat(k, &"gloss", P.WHITE))
	k.box(Vector3(0.06, 0.004, 0.009), Vector3(-width * 0.5 + 0.062, 0.761, 0.522), P.mat(k, &"plastic", Color(0.60, 0.63, 0.59)))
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


static func _door(root: Node3D, frame: Transform3D, x: float, y: float, r: float, dry: bool) -> void:
	var hinge := frame * Kit.put(x - r, y, 0.524)
	var leaf := Leaf.hinge(root, "DryerDoor" if dry else "WasherDoor", hinge, Vector3.UP, -88.0, 1.8)
	leaf.handle = Vector3(r * 1.84, 0.015, 0.025)
	leaf.latch = 0.32
	var k := Kit.new()
	var f := Kit.put(r, 0, 0) * P.OUT
	k.lathe([[r - 0.023, -0.012], [r - 0.003, -0.012], [r + 0.003, 0.006], [r - 0.003, 0.023], [r - 0.025, 0.026], [r - 0.031, 0.006], [r - 0.023, -0.012]], f, P.mat(k, &"chrome"), 0.002, 48)
	k.lathe([[0, -0.017], [r * 0.56, -0.015], [r * 0.78, -0.003], [r - 0.029, 0.013], [r - 0.025, 0.017], [r * 0.76, 0.001], [r * 0.55, -0.011], [0, -0.013]], f, P.mat(k, &"glass"), 0.001, 48)
	k.box(Vector3(0.025, 0.073, 0.016), Vector3(r * 1.85, 0.012, 0.024), P.mat(k, &"plastic", P.DARK), 0.004)
	for dy: float in [-0.052, 0.052]:
		k.box(Vector3(0.023, 0.019, 0.020), Vector3(0.004, dy, 0), P.mat(k, &"brushed_metal"))
	k.build(leaf, "Porthole")
	# Narrow chords approximate a disc without colliding with the corners of the stationary face.
	for i in 9:
		var dy := (i - 4) * r * 2.0 / 9.0
		var half := sqrt(maxf(0, r * r - pow(absf(dy) + r * 0.9 / 9.0, 2)))
		leaf.solid(Vector3(half * 2, r * 2 / 9, 0.032), Vector3(r, dy, 0.005), &"glass", Mats.color(&"glass"))

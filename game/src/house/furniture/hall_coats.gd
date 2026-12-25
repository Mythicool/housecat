class_name HallCoats
extends RefCounted
## Garments hang from real hooks; broad folds carry their weight down from the shoulders.

const P := preload("res://src/house/furniture/hall_parts.gd")


static func build(root: Node3D) -> void:
	var f := P.COATS
	var k := Kit.new()
	k.frame = f
	var shade := _shadow(f)
	k.box(Vector3(1.16, 0.19, 0.025), Vector3(0, 1.735, 0.0125), P.m(k, &"oak"), 0.005)
	for y: float in [1.651, 1.819]:
		k.box(Vector3(1.15, 0.012, 0.009), Vector3(0, y, 0.027), P.m(k, &"oak", Color("dcbea5")), 0.003)
	for x: float in [-0.48, -0.24, 0, 0.24, 0.48]:
		_hook(k, x, shade)
	k.slab(Vector3(1.20, 0.025, 0.24), 0.012, Vector3(0, 1.9275, 0.12), P.m(k, &"oak"))
	for x: float in [-0.48, 0.48]:
		k.box(Vector3(0.030, 0.009, 0.198), Vector3(x, 1.911, 0.116), P.m(k, &"black_metal"), 0.001)
		k.tube([Vector3(x, 1.796, 0.021), Vector3(x, 1.910, 0.19)], 0.008, Kit.HERE, P.m(k, &"black_metal"), false, 0, 8)
	var rail := k.build(root, "PegRailAndShelf")
	if shade:
		var oak := Mats.of(&"oak")
		shade.box(Vector3(1.16, 0.19, 0.025), Vector3(0, 1.735, 0.0125), oak, 0.0)
		shade.box(Vector3(1.20, 0.025, 0.24), Vector3(0, 1.9275, 0.12), oak, 0.0)
		for x: float in [-0.48, 0.48]:
			shade.tube([Vector3(x, 1.796, 0.021), Vector3(x, 1.910, 0.19)], 0.008, Kit.HERE, oak, false, 0, 5)
		rail.set_meta(&"kit", shade)
	P.solid(root, f, Vector3(-0.58, 1.64, 0), Vector3(0.58, 1.83, 0.025), &"wood", Mats.color("oak"))
	P.solid(root, f, Vector3(-0.60, 1.915, 0), Vector3(0.60, 1.94, 0.24), &"wood", Mats.color("oak"))
	_coat(root, f * Kit.put(-0.34, 0, 0), true)
	_coat(root, f * Kit.put(0.20, 0.025, -0.008), false)
	_scarf(root, f)
	_bag(root, f)


## RoomShadows reads this smaller Kit once during boot. It follows the same
## folds and paths as the visible clothes without all their seams and buttons.
static func _shadow(f: Transform3D) -> Kit:
	if not Kit.keep: return null
	var shade := Kit.new()
	shade.frame = f
	return shade


## The shallow upper horn carries a hanger. The much deeper crook below
## takes the scarf and shoulder strap, leaving the brass ends visible.
static func _hook(k: Kit, x: float, shade: Kit) -> void:
	var mount := Kit.put(x, 1.746, 0.024, 0, 90)
	k.lathe([[0.025, 0], [0.025, 0.005], [0.022, 0.008], [0.018, 0.008], [0.014, 0.012], [0, 0.012]],
			mount, P.m(k, &"brass", Color("c6a379")), 0.0, 14)
	for d: float in [-0.018, 0.018]:
		k.sphere(Vector3(0.0035, 0.0035, 0.002), Vector3(x + d, 1.746, 0.032), P.m(k, &"black_metal"), 6)
	var low := [Vector3(x, 1.746, 0.030), Vector3(x, 1.731, 0.046), Vector3(x, 1.724, 0.064),
			Vector3(x, 1.724, 0.079), Vector3(x, 1.732, 0.095), Vector3(x, 1.748, 0.103), Vector3(x, 1.767, 0.103)]
	k.tube(low, [0.011, 0.008, 0.0065, 0.0065, 0.0065, 0.006, 0.008], Kit.HERE, P.m(k, &"brass"), false, 0, 8)
	k.lathe([[0.008, 0], [0.011, 0.004], [0.011, 0.010], [0.007, 0.015], [0, 0.017]],
			Vector3(x, 1.764, 0.103), P.m(k, &"brass"), 0.0, 9)
	var high := [Vector3(x, 1.748, 0.030), Vector3(x, 1.775, 0.045), Vector3(x, 1.790, 0.063),
			Vector3(x, 1.792, 0.078), Vector3(x, 1.804, 0.092)]
	k.tube(high, [0.009, 0.007, 0.006, 0.006, 0.007], Kit.HERE, P.m(k, &"brass"), false, 0, 8)
	k.sphere(0.011, high[-1], P.m(k, &"brass"), 8)
	if shade:
		var metal := Mats.of(&"brass")
		shade.tube([low[0], low[2], low[4], low[6]], 0.007, Kit.HERE, metal, false, 0, 5)
		shade.tube([high[0], high[2], high[4]], 0.007, Kit.HERE, metal, false, 0, 5)


static func _coat(root: Node3D, f: Transform3D, winter: bool) -> void:
	var k := Kit.new()
	k.frame = f
	var shade := _shadow(f)
	var color := P.OLIVE if winter else Color("b89857")
	var length := 0.91 if winter else 1.08
	var shoulder := 1.68
	var rows := 24 if winter else 20
	var cloth := PackedVector3Array()
	var drape := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var side := sin(a)
		var neck := smoothstep(0.0, 0.090, v)
		var waist := exp(-pow((v - 0.38) * 6.0, 2.0))
		var width := lerpf(0.162, 0.17 if winter else 0.19, v) - 0.019 * waist
		width *= 0.37 + 0.63 * neck
		var pleat := (0.005 + 0.011 * v) * (sin(7.0 * a + 0.91 * v) + 0.43 * sin(11.0 * a - 2.1 * v))
		var pad := 0.015 * pow(sin(PI * 8.0 * v), 2.0) * neck if winter else 0.0
		var x := side * (width + 0.27 * pleat + 0.5 * pad) + 0.006 * sin(PI * v)
		var y := shoulder - v * length - absf(side) * 0.019 + 0.009 * v * sin(3.0 * a)
		y += 0.010 * (1.0 - neck) - 0.006 * sin(PI * v) * cos(a * 2.0)
		# The unsupported front edge falls away from the wooden hanger.
		var opening := maxf(0.0, 1.0 - absf(side) / 0.82) * smoothstep(0.2, 0.6, cos(a))
		var throat := opening * maxf(0.0, 1.0 - v / 0.20)
		y -= (0.088 if winter else 0.135) * throat
		y += v * (0.009 * side + 0.004 * sin(5.0 * a + v))
		var depth := 0.047 + 0.004 * neck + pleat + pad
		var p := Vector3(x, y, 0.145 + cos(a) * depth + 0.004 * throat)
		cloth.append(p)
		return p
	var cotton := P.m(k, &"cotton", color)
	k.sheet(32, rows, drape, Kit.HERE, cotton, Vector2(0.80, length), 0.003)
	# The lining is the back of the same sheet, visible through the open V.
	var buf: Kit.Buf = k._bufs[cotton]
	var face := 33 * (rows + 1)
	var lining := color.darkened(0.39 if winter else 0.29)
	for i in range(face, face * 2): buf.c[i] = lining
	# Barycentric positions on the actual front panels. The seam wrapping
	# through zero is the centre front, where the two button bands overlap.
	var on := func(turn: float, v: float) -> Vector3:
		var a := fposmod(turn, 1.0) * 32.0
		var b := clampf(v, 0.0, 1.0) * rows
		var row := mini(floori(b), rows - 1)
		var j := row * 33 + floori(a)
		a -= floorf(a)
		b -= row
		var third := cloth[j + 1] if a > b else cloth[j + 33]
		return cloth[j] * (1.0 - maxf(a, b)) + cloth[j + 34] * minf(a, b) + third * absf(a - b)
	_fastening(k, on, color, rows, winter)
	for side: float in [-1.0, 1.0]:
		_sleeve(k, color, side, winter, shade)
		_lapel(k, on, color, side, winter)
		_pocket(k, on, color, side, winter)
	_hanger(k, winter)
	var coat := k.build(root, "WinterCoat" if winter else "RainCoat")
	if shade:
		shade.sheet(16, 12 if winter else 10, on, Kit.HERE, Mats.of(&"cotton"))
		coat.set_meta(&"kit", shade)
	P.solid(root, f, Vector3(-0.17, shoulder - length - 0.025, 0.083), Vector3(0.17, 1.65, 0.211), &"fabric", Mats.color("cotton", color))


static func _fastening(k: Kit, on: Callable, color: Color, rows: int, winter: bool) -> void:
	if winter:
		for row in range(2, 8):
			var seam: Array = []
			for j in range(-7, 8):
				var p: Vector3 = on.call(j / 32.0, row / 8.0)
				seam.append(p + Vector3.BACK * 0.0009)
			k.tube(seam, 0.0011, Kit.HERE, P.m(k, &"cotton", color.darkened(0.25)), false, 0, 4)
	var band := func(u: float, v: float) -> Vector3:
		var p: Vector3 = on.call((u - 0.5) * 0.038, v)
		return p + Vector3.BACK * (0.002 + 0.005 * sin(PI * u) * smoothstep(0.0, 0.08, v))
	k.sheet(4, rows, band, Kit.HERE, P.m(k, &"cotton", color.lightened(0.055)), Vector2(0.038, 0.98), 0.002)
	# Rolled hem and the narrow rib-knit binding around the neck opening.
	var hem: Array = []
	var neck: Array = []
	for j in 33:
		hem.append(on.call(j / 32.0, 1.0))
		neck.append(on.call(j / 32.0, 0.0))
	k.tube(hem, 0.003, Kit.HERE, P.m(k, &"cotton", color.darkened(0.14)), false, 0, 5)
	k.tube(neck, 0.005, Kit.HERE, P.m(k, &"knit", color.darkened(0.32)), false, 0, 6)
	for i in 6:
		var p: Vector3 = on.call(0.0, (5.0 + 3.0 * i) / rows if winter else (4.0 + 2.5 * i) / rows)
		_button(k, p + Vector3.BACK * 0.006, winter)


static func _button(k: Kit, p: Vector3, winter: bool, basis := Basis.IDENTITY) -> void:
	var button := Color("38352b") if winter else Color("69452a")
	var at := Transform3D(basis, p)
	k.lathe([[0.009, -0.001], [0.011, 0.001], [0.011, 0.004], [0.008, 0.005], [0.006, 0.003], [0, 0.003]],
			at * Kit.put(0, 0, 0, 0, 90), P.m(k, &"plastic", button), 0.0, 12)
	for dy: float in [-0.002, 0.002]:
		k.tube([Vector3(-0.002, dy, 0.0035), Vector3(0.002, -dy, 0.0035)], 0.0007, at,
				P.m(k, &"cotton", Color("b3a283")), false, 0, 4)


static func _sleeve(k: Kit, color: Color, side: float, winter: bool, shade: Kit) -> void:
	var end := 1.090 + side * (0.012 if winter else -0.018)
	# Follow the body's small rightward drift. Both terminal rings share
	# the cuff axis so the rolled edge covers them all the way around.
	var wrist := Vector3(side * 0.198 + 0.006, end, 0.198)
	var cuff := Transform3D(Basis.from_euler(Vector3(-0.135, 0, -side * 0.045)), wrist)
	var path := [Vector3(side * 0.070, 1.611, 0.138), Vector3(side * 0.108, 1.599, 0.138),
			Vector3(side * 0.140, 1.581, 0.139), Vector3(side * 0.167, 1.552, 0.140),
			Vector3(side * 0.181, 1.514, 0.141), Vector3(side * 0.190, 1.460, 0.143),
			Vector3(side * 0.196, 1.385, 0.148), Vector3(side * 0.198, 1.360, 0.152),
			Vector3(side * 0.200, 1.338, 0.156), Vector3(side * 0.200, 1.322, 0.159),
			Vector3(side * 0.199, 1.302, 0.163), Vector3(side * 0.199 + 0.004, 1.222, 0.179),
			cuff * Vector3(0, 0.069, 0), cuff * Vector3(0, 0.035, 0)]
	k.tube(path, [0.035, 0.048, 0.055, 0.057, 0.056, 0.054, 0.052, 0.049, 0.050, 0.050, 0.046, 0.047, 0.043, 0.039],
			Kit.HERE, P.m(k, &"cotton", color), false, 0, 12)
	if shade:
		shade.tube([path[0], path[2], path[4], path[8], path[11], wrist],
				[0.035, 0.055, 0.056, 0.050, 0.047, 0.043], Kit.HERE, Mats.of(&"cotton"), false, 0, 7)
	# The dark inner sleeve turns into the rolled hem at the wrist.
	k.lathe([[0, 0.155], [0.022, 0.130], [0.032, 0.088], [0.035, 0.038]],
			cuff, P.m(k, &"cotton", color.darkened(0.56)), 0.0, 12)
	k.lathe([[0.035, 0.038], [0.035, 0.003], [0.038, 0.0], [0.043, 0.003], [0.044, 0.044],
			[0.046, 0.049], [0.045, 0.055], [0.037, 0.055]], cuff,
			P.m(k, &"knit" if winter else &"cotton", color.darkened(0.13 if winter else 0.06)), 0.0, 12)
	if not winter:
		var strap := func(u: float, v: float) -> Vector3:
			var t := u if side > 0 else 1.0 - u
			var a := side * lerpf(-0.58, 1.56, t)
			var height := 0.026 - 0.009 * (1.0 - smoothstep(0.0, 0.15, t))
			return Vector3(0.047 * sin(a), 0.027 + (0.5 - v) * height, 0.047 * cos(a))
		k.sheet(8, 2, strap, cuff, P.m(k, &"cotton", color.lightened(0.08)), Vector2(0.10, 0.026), 0.004)
		var button := cuff * Kit.put(0, 0.027, 0, -side * 13.0) * Kit.put(0, 0, 0.046)
		_button(k, button.origin, false, button.basis)


static func _lapel(k: Kit, on: Callable, color: Color, side: float, winter: bool) -> void:
	# Each row follows the cloth between two turns around the neckline.
	# The inner edge rolls outward, the outer edge breaks at the raincoat notch.
	var rows: Array[Vector3] = [
		Vector3(0.000, 0.105, 0.302), Vector3(0.016, 0.077, 0.259),
		Vector3(0.037, 0.053, 0.212), Vector3(0.061, 0.035, 0.157)
	]
	if winter:
		rows.append_array([Vector3(0.082, 0.019, 0.109), Vector3(0.102, 0.011, 0.078),
				Vector3(0.114, 0.006, 0.047)])
	else:
		rows.append_array([Vector3(0.069, 0.031, 0.100), Vector3(0.080, 0.028, 0.146),
				Vector3(0.107, 0.024, 0.111), Vector3(0.141, 0.020, 0.076),
				Vector3(0.172, 0.017, 0.044), Vector3(0.191, 0.015, 0.022)])
	var n := rows.size() - 1
	var collar := func(u: float, v: float) -> Vector3:
		var t := u if side > 0 else 1.0 - u
		var row := rows[roundi(v * n)]
		var p: Vector3 = on.call(side * lerpf(row.y, row.z, t), row.x)
		var roll := sin(PI * v)
		p.y -= roll * (0.004 * side + 0.006 * t)
		p.z += 0.004 + roll * (0.009 * (1.0 - t) + 0.013 * sin(PI * t))
		return p
	k.sheet(6, n, collar, Kit.HERE, P.m(k, &"cotton", color.lightened(0.084)), Vector2(0.09, 0.18), 0.004)
	var facing: Array = []
	for j in n + 1:
		facing.append(collar.call(1.0 if side > 0 else 0.0, j / float(n)))
	k.tube(facing, 0.0016, Kit.HERE, P.m(k, &"cotton", color.darkened(0.09)), false, 0, 5)


static func _pocket(k: Kit, on: Callable, color: Color, side: float, winter: bool) -> void:
	var patch := func(u: float, v: float) -> Vector3:
		var t := u if side > 0.0 else 1.0 - u
		var turn := 0.041 + t * 0.112 + (0.5 - t) * smoothstep(0.80, 1.0, v) * 0.025
		var down := (0.514 + v * 0.162) if winter else (0.52 + v * 0.125 - t * 0.036)
		var p: Vector3 = on.call(side * turn, down)
		return p + Vector3.BACK * (0.004 + 0.007 * sin(PI * t) * sin(PI * v))
	k.sheet(5, 6, patch, Kit.HERE, P.m(k, &"cotton", color.darkened(0.12)), Vector2(0.104, 0.14), 0.003)
	var flap := func(u: float, v: float) -> Vector3:
		var p: Vector3 = patch.call(u, v * (0.23 + 0.083 * sin(u * PI)))
		return p + Vector3.BACK * (0.004 + 0.005 * v)
	k.sheet(5, 2, flap, Kit.HERE, P.m(k, &"cotton", color.lightened(0.072)), Vector2(0.104, 0.04), 0.003)


static func _hanger(k: Kit, winter: bool) -> void:
	var x := 0.10 if winter else 0.04
	var y := 1.800 - (0.0 if winter else 0.025)
	var z := 0.070 + (0.0 if winter else 0.008)
	k.tube([Vector3(-0.122, 1.570, 0.14), Vector3(0, 1.707, 0.14), Vector3(0.122, 1.570, 0.14)],
			0.009, Kit.HERE, P.m(k, &"oak"), false, 0, 7)
	var wire := [Vector3(0, 1.704, 0.14), Vector3(0, 1.721, 0.132), Vector3(x - 0.018, y - 0.025, z + 0.005),
			Vector3(x - 0.017, y - 0.010, z), Vector3(x - 0.012, y - 0.003, z), Vector3(x, y, z),
			Vector3(x + 0.012, y - 0.003, z), Vector3(x + 0.017, y - 0.010, z), Vector3(x + 0.017, y - 0.028, z)]
	k.tube(wire, 0.003, Kit.HERE, P.m(k, &"brass"), false, 0, 7)


static func _scarf(root: Node3D, f: Transform3D) -> void:
	var scarf := Node3D.new()
	scarf.name = "LongScarf"
	scarf.transform = f
	scarf.add_to_group("climbable")
	scarf.set_meta("scratch", true)
	root.add_child(scarf)
	var k := Kit.new()
	var shade := _shadow(Kit.HERE)
	var yarn := P.m(k, &"knit", P.RUST)
	for tail in 2:
		var length := 1.385 if tail == 0 else 1.115
		var fall := func(u: float, t: float) -> Vector3:
			# Closely spaced rows at the fringed end support woven stripes.
			var v := minf(t * 1.2, 0.90) + maxf(t - 0.75, 0.0) * 0.40
			var drape := smoothstep(0.0, 0.24, v * length)
			var spread := 0.046 + 0.079 * drape
			var x := lerpf(-0.010, -0.110 + tail * 0.022 + 0.011 * sin(v * 5.0 + tail), drape)
			var y := 1.745 - v * length + 0.006 * sin(u * 6.0 + tail) * v
			var z := lerpf(0.052 + tail * 0.028, 0.353 + tail * 0.031, drape)
			z += drape * (0.009 * sin(u * TAU * 2.0 + v) + 0.008 * sin(v * 8.0))
			return Vector3(x + (u - 0.5) * spread, y, z)
		k.tint = P.RUST
		var first := (k._bufs[yarn] as Kit.Buf).v.size() if k._bufs.has(yarn) else 0
		k.sheet(10, 36, fall, Kit.HERE, yarn, Vector2(0.125, length), 0.003)
		if shade: shade.sheet(4, 12, fall, Kit.HERE, yarn, Vector2.ONE, 0.003)
		var b: Kit.Buf = k._bufs[yarn]
		for row in range(27, 37):
			var stripe := P.RUST
			if row == 28 or row == 34: stripe = Color("c49063")
			if row == 30 or row == 31: stripe = P.CREAM
			for i in 11:
				var index := first + row * 11 + i
				b.c[index] = stripe
				b.c[index + 11 * 37] = stripe
		for i in 16:
			var u := (i + 0.5) / 16.0
			var p: Vector3 = fall.call(u, 1.0)
			var fan := (u - 0.5) * 0.012 + 0.003 * sin(i * 2.4)
			var tip := p + Vector3(fan, -0.041 - 0.005 * cos(i * 3.8), 0.005 * sin(i))
			k.tint = P.RUST.lightened(0.05 * (i % 3))
			k.tube([p + Vector3.UP * 0.002, p + Vector3(0, -0.006, 0), tip], [0.0023, 0.0027, 0.0012], Kit.HERE, yarn, false, 0, 5)
	k.tint = P.RUST
	k.sheet(10, 6, func(u: float, v: float) -> Vector3:
		return Vector3(-0.010 + (u - 0.5) * 0.046, 1.745 + 0.014 * sin(PI * v), 0.066 - 0.014 * cos(PI * v)),
			Kit.HERE, yarn, Vector2(0.046, 0.044), 0.003)
	var folds := k.build(scarf, "KnittedFolds")
	if shade: folds.set_meta(&"kit", shade)
	# The tails fall in front of the shoe rack instead of passing through its top slats.
	P.solid(scarf, Kit.HERE, Vector3(-0.17, 0.31, 0.332), Vector3(-0.025, 1.59, 0.402), &"fabric", Mats.color("knit", P.RUST)).add_to_group("climbable")


static func _bag(root: Node3D, f: Transform3D) -> void:
	var k := Kit.new()
	k.frame = f * Kit.put(0.47, 0, 0)
	# A gusseted school satchel with a turned flap and brass tongue clasp.
	var c := Color("774a32")
	k.extrude(Kit.round_rect(0.205, 0.237, 0.029, 5), 0.098, Vector3(0, 1.18, 0.30), P.m(k, &"leather", c), 0.009)
	for side: float in [-1.0, 1.0]:
		k.extrude(Kit.round_rect(0.076, 0.196, 0.024, 3), 0.007, Kit.put(0.101 * side, 1.18, 0.30, 90),
				P.m(k, &"leather", c.darkened(0.11)), 0.003)
	_bag_flap(k, c)
	var sling := [Vector3(-0.083, 1.324, 0.30), Vector3(-0.082, 1.364, 0.293),
			Vector3(-0.077, 1.45, 0.279), Vector3(-0.068, 1.533, 0.251), Vector3(-0.053, 1.61, 0.206),
			Vector3(-0.032, 1.678, 0.141), Vector3(-0.013, 1.723, 0.085), Vector3(-0.003, 1.733, 0.073),
			Vector3(0.010, 1.736, 0.068), Vector3(0.022, 1.733, 0.073), Vector3(0.031, 1.725, 0.086),
			Vector3(0.050, 1.682, 0.138), Vector3(0.065, 1.62, 0.198), Vector3(0.076, 1.538, 0.245),
			Vector3(0.082, 1.445, 0.275), Vector3(0.084, 1.357, 0.292), Vector3(0.083, 1.324, 0.30)]
	var strap := func(u: float, v: float) -> Vector3:
		var i := roundi(v * (sling.size() - 1))
		var d: Vector3 = sling[mini(i + 1, sling.size() - 1)] - sling[maxi(i - 1, 0)]
		var across := Vector3(-d.y, d.x, 0).normalized()
		return sling[i] + across * (u - 0.5) * 0.018 + Vector3.BACK * sin(PI * u) * 0.0015
	k.sheet(2, sling.size() - 1, strap, Kit.HERE, P.m(k, &"leather", c.darkened(0.13)), Vector2(0.018, 1.02), 0.004)
	for x: float in [-0.083, 0.083]:
		var loop: Array = []
		for q: Vector2 in Kit.round_rect(0.025, 0.027, 0.009, 3):
			loop.append(Vector3(x + q.x, 1.310 + q.y, 0.298))
		loop.append(loop[0])
		k.tube(loop, 0.0026, Kit.HERE, P.m(k, &"brass"), false, 0, 6)
		k.extrude(Kit.round_rect(0.018, 0.031, 0.005, 2), 0.008, Kit.put(x, 1.338, 0.297, 0, -11),
				P.m(k, &"leather", c), 0.0015)
		k.sphere(Vector3(0.0035, 0.0035, 0.002), Vector3(x, 1.342, 0.301), P.m(k, &"brass"), 8)
		k.sphere(Vector3(0.005, 0.005, 0.0025), Vector3(x, 1.268, 0.358), P.m(k, &"brass"), 8)
	k.extrude(Kit.round_rect(0.032, 0.088, 0.010, 2), 0.008, Vector3(0, 1.180, 0.362), P.m(k, &"leather", c.darkened(0.19)), 0.002)
	k.sphere(Vector3(0.003, 0.003, 0.002), Vector3(0, 1.212, 0.366), P.m(k, &"brass"), 8)
	k.cylinder(0.009, 0.013, Kit.put(0, 1.175, 0.348, 0, 90), P.m(k, &"brass"), 0.0)
	k.box(Vector3(0.043, 0.034, 0.006), Vector3(0, 1.175, 0.368), P.m(k, &"brass"), 0.002)
	k.box(Vector3(0.029, 0.020, 0.004), Vector3(0, 1.175, 0.372), P.m(k, &"leather", c.darkened(0.30)), 0.001)
	k.sphere(Vector3(0.005, 0.007, 0.003), Vector3(0, 1.175, 0.375), P.m(k, &"brass"), 8)
	var bag := k.build(root, "LeatherSatchel")
	var shade := _shadow(k.frame)
	if shade:
		var hide := Mats.of(&"leather")
		shade.extrude(Kit.round_rect(0.205, 0.237, 0.029, 2), 0.108, Vector3(0, 1.18, 0.305), hide, 0.004)
		var path := [Vector3(-0.083, 1.285, 0.30)]
		for i in range(1, sling.size(), 2): path.append(sling[i])
		path.append(Vector3(0.083, 1.285, 0.30))
		shade.tube(path, 0.007, Kit.HERE, hide, false, 0, 5)
		bag.set_meta(&"kit", shade)
	P.solid(root, f, Vector3(0.36, 1.0575, 0.2475), Vector3(0.58, 1.3025, 0.3525), &"fabric", Mats.color("leather", c))


## The hide bends from the back over the top and hangs a bit lower at
## the clasp. The turned edge follows the same rows as the flap.
static func _bag_flap(k: Kit, c: Color) -> void:
	var rows: Array[Vector3] = [
		Vector3(0.084, 1.294, 0.272), Vector3(0.091, 1.303, 0.298),
		Vector3(0.094, 1.305, 0.336), Vector3(0.098, 1.300, 0.349),
		Vector3(0.101, 1.289, 0.356), Vector3(0.103, 1.272, 0.359),
		Vector3(0.103, 1.226, 0.360), Vector3(0.103, 1.192, 0.360),
		Vector3(0.098, 1.182, 0.360), Vector3(0.091, 1.177, 0.359),
		Vector3(0.083, 1.175, 0.358)
	]
	var n := rows.size() - 1
	var flap := func(u: float, v: float) -> Vector3:
		var p := rows[roundi(v * n)]
		var x := u * 2.0 - 1.0
		var y := p.y - 0.005 * x * x * (1.0 - v) - 0.010 * (1.0 - x * x) * v * v + 0.002 * x * v
		return Vector3(p.x * x, y, p.z - 0.004 * x * x * v)
	k.sheet(10, n, flap, Kit.HERE, P.m(k, &"leather", c.lightened(0.081)), Vector2(0.205, 0.216), 0.006)
	var edge: Array = []
	for i in range(3, n + 1): edge.append(flap.call(0.0, i / float(n)))
	for i in range(1, 10): edge.append(flap.call(i / 10.0, 1.0))
	for i in range(n, 2, -1): edge.append(flap.call(1.0, i / float(n)))
	k.tube(edge, 0.0015, Kit.HERE, P.m(k, &"leather", Color("b7875c")), false, 0, 5)

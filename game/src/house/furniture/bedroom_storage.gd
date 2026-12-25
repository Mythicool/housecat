class_name BedroomStorage
extends RefCounted
## The wardrobe faces east; the chest faces north, wholly left of the south window.

const P := preload("res://src/house/furniture/bedroom_parts.gd")


static func wardrobe(root: Node3D) -> void:
	var f := Kit.put(2.48, 0, 3.40, 90)
	var k := Kit.new()
	k.frame = f
	var shade := _shadow(f)
	var paint := Mats.of(&"painted_wood")
	for x: float in [0.016, 1.684]:
		var side := signf(x - 0.85)
		var board := Kit.put(x, 1.135, 0.30)
		P.block(root, k, Vector3(0.032, 2.01, 0.60), board, &"painted_wood", P.PAINT)
		if shade: shade.box(Vector3(0.032, 2.01, 0.60), board, paint, 0.0)
		# A fine bead on each exposed end, and a lip behind the hinge knuckles.
		var end := Kit.put(x + side * 0.016, 1.135, 0.30, side * 90)
		k.trim([[0.014, -0.001], [0.012, 0.004], [0.004, 0.004], [0, 0.007],
				[-0.003, 0.007], [-0.008, -0.001]], _frame(end, 0.245, 0.948),
				end.basis.z, P.m(k, &"painted_wood", P.PAINT.lightened(0.05)), true, 0.0)
		k.box(Vector3(0.020, 1.955, 0.023), Vector3(x + side * 0.004, 1.135, 0.609),
				P.m(k, &"painted_wood", P.PAINT), 0.002)
		for y: float in [0.20, 1.72]:
			k.extrude(Kit.round_rect(0.017, 0.054, 0.0), 0.006, Vector3(x - side * 0.002, y + 0.167, 0.620),
					P.m(k, &"brass", Color("b99878")), 0.001)
	P.block(root, k, Vector3(1.636, 1.98, 0.012), Kit.put(0.85, 1.13, 0.006), &"birch")
	if shade: shade.box(Vector3(1.636, 1.98, 0.012), Vector3(0.85, 1.13, 0.006), paint, 0.0)
	for y: float in [0.14, 0.41, 1.87, 2.13]:
		var size := Vector3(1.70 if y > 2.0 else 1.636, 0.028, 0.60 if y > 2.0 else 0.56)
		if y > 2.0:
			k.box(Vector3(1.636, 0.035, 0.596), Vector3(0.85, y + 0.0035, 0.30),
					P.m(k, &"painted_wood", P.PAINT), 0.001)
			Kit.solid(root, size, f * Kit.put(0.85, y, 0.30), Mats.surf(&"painted_wood"), Mats.color(&"painted_wood", P.PAINT))
		else:
			P.shelf(root, k, size, Kit.put(0.85, y, 0.30), &"painted_wood", P.PAINT)
		if shade: shade.box(size, Vector3(0.85, y, 0.30), paint, 0.0)
		if y < 2.0:
			# Flush lipping on the front, with a cleat closing the gap at the back.
			for z: float in [0.016, 0.584]:
				k.extrude(Kit.round_rect(1.636, 0.026, 0.0), 0.010, Vector3(0.85, y, z),
						P.m(k, &"painted_wood", P.PAINT.darkened(0.08)), 0.0015)
	for x: float in [0.07, 1.63]:
		for z: float in [0.07, 0.53]:
			k.lathe([[0.016, 0], [0.017, 0.008], [0.019, 0.011], [0.019, 0.016],
					[0.015, 0.020], [0.022, 0.072], [0.020, 0.081], [0.024, 0.095],
					[0.024, 0.102]], Vector3(x, 0, z), P.m(k, &"birch", Color("cab098")), 0.0, 12)
			k.extrude(Kit.round_rect(0.054, 0.028, 0.0), 0.054, Vector3(x, 0.115, z),
					P.m(k, &"painted_wood", P.PAINT), 0.002)
			if shade: shade.box(Vector3(0.042, 0.13, 0.042), Vector3(x, 0.065, z), paint, 0.0)
			Kit.solid(root, Vector3(0.044, 0.13, 0.044), f * Kit.put(x, 0.065, z), &"wood", Mats.color(&"birch"))
	# The cornice seats the top on the upper shelf without projecting above the landing.
	P.block(root, k, Vector3(1.70, 0.040, 0.65), Kit.put(0.85, 2.17, 0.30), &"painted_wood", P.PAINT)
	if shade: shade.box(Vector3(1.70, 0.046, 0.65), Vector3(0.85, 2.167, 0.30), paint, 0.0)
	var edge := [Vector3(0.005, 0, 0.598), Vector3(1.695, 0, 0.598),
			Vector3(1.695, 0, 0.002), Vector3(0.005, 0, 0.002)]
	k.trim([[0.001, 2.118], [0.006, 2.121], [0.006, 2.127], [0.004, 2.13],
			[0.006, 2.137], [0.009, 2.142], [0.012, 2.144], [0.012, 2.151], [-0.008, 2.151]],
			edge, Vector3.UP, P.m(k, &"painted_wood", P.PAINT.darkened(0.06)), true, 0.0)
	k.box(Vector3(1.67, 0.027, 0.033), Vector3(0.85, 0.141, 0.605),
			P.m(k, &"painted_wood", P.PAINT), 0.003)
	k.rod(Vector3(0.045, 1.72, 0.30), Vector3(1.655, 1.72, 0.30), 0.013, P.m(k, &"brass"), 1)
	if shade: shade.box(Vector3(1.636, 0.026, 0.026), Vector3(0.85, 1.72, 0.30), paint, 0.0)
	for x: float in [0.031, 1.669]:
		var mount := Kit.put(x, 1.72, 0.30, 0, 0, signf(x - 0.85) * 90)
		k.lathe([[0.033, 0], [0.032, 0.005], [0.025, 0.007], [0.018, 0.011],
				[0.018, 0.023], [0.013, 0.024]], mount, P.m(k, &"brass", Color("dbbb8c")), 0.0, 14)
	_clothes(k, shade)
	_finish(k, shade, root, "WardrobeCarcassClothes")
	for i: int in 2:
		var left := i == 0
		var hx := 0.027 if left else 1.673
		var sign_x := 1.0 if left else -1.0
		var door := Leaf.hinge(root, "WardrobeLeft" if left else "WardrobeRight", f * Kit.put(hx, 0.167, 0.625), Vector3.UP, -100.0 if left else 100.0, 10.0)
		k = Kit.new()
		shade = _shadow()
		var cx := sign_x * 0.4065
		var handle_x := sign_x * 0.739
		_panels(k, cx, handle_x)
		_grip(k, handle_x)
		if shade:
			shade.box(Vector3(0.813, 1.94, 0.030), Vector3(cx, 0.97, -0.009), paint, 0.0)
			shade.box(Vector3(0.012, 0.154, 0.012), Vector3(handle_x, 0.97, 0.037), paint, 0.0)
		_finish(k, shade, door, "PanelAndHandle")
		door.solid(Vector3(0.813, 1.94, 0.036), Vector3(cx, 0.97, -0.006), &"wood", Mats.color(&"painted_wood", P.PAINT))
		door.handle = Vector3(handle_x, 0.97, 0.038)
		door.latch = 0.16
		# A small gap offers a glimpse of the shirts without blocking the dressing aisle.
		if left:
			door.place(0.19)
	_hatboxes(root, f)


static func _panels(k: Kit, cx: float, handle_x: float) -> void:
	var side := signf(cx)
	var paint := P.m(k, &"painted_wood", P.PAINT)
	k.box(Vector3(0.813, 1.94, 0.024), Vector3(cx, 0.97, -0.012), paint, 0.003)
	# End the rails between the stiles. The two mitred beads sit in their rebates.
	for x: float in [cx - 0.359, cx + 0.359]:
		k.extrude(Kit.round_rect(0.072, 1.924, 0.0), 0.011, Vector3(x, 0.97, 0.0035), paint, 0.0018, true)
	for y: float in [0.054, 0.970, 1.886]:
		k.extrude(Kit.round_rect(0.646, 0.092, 0.0), 0.011, Vector3(cx, y, 0.0035), paint, 0.0018)
	for y: float in [0.512, 1.428]:
		var frame := _frame(Kit.put(cx, y, 0), 0.323, 0.412)
		k.trim([[0.002, 0.006], [-0.001, 0.009], [-0.005, 0.010], [-0.008, 0.009],
				[-0.011, 0.004], [-0.018, 0.002], [-0.023, 0.004], [-0.025, 0.004], [-0.029, -0.001]],
				frame, Vector3.BACK, P.m(k, &"painted_wood", P.PAINT.darkened(0.06)), true, 0.0)
		k.trim([[-0.006, -0.023], [-0.003, -0.027], [0, -0.027], [0.004, -0.023]],
				frame, Vector3.BACK, paint, true, 0.0)
	for y: float in [0.20, 1.72]:
		var brass := P.m(k, &"brass", Color("b99878"))
		k.extrude(Kit.round_rect(0.021, 0.064, 0.004, 2), 0.004, Vector3(side * 0.010, y, 0.001), brass, 0.0006)
		k.lathe([[0, -0.038], [0.007, -0.035], [0.007, -0.030], [0.006, -0.028],
				[0.006, -0.011], [0.005, -0.010], [0.006, -0.009], [0.006, 0.009],
				[0.005, 0.010], [0.006, 0.011], [0.006, 0.029], [0.008, 0.032], [0.007, 0.035], [0, 0.038]],
				Vector3(0, y, -0.002), brass, 0.0, 10)
	# Little slivers rubbed through the paint on the latch stile and kick rail.
	for j in 7:
		var x := handle_x + side * (0.044 + 0.004 * sin(j * 4.2)) if j < 4 else cx + side * (0.300 - j * 0.084)
		var y: float = [0.887, 0.925, 0.966, 1.034, 0.012, 0.017, 0.013][j] + 0.001 * sin(j + cx)
		var w := 0.010 + 0.006 * sin(2.2 * j + side)
		k.extrude([[-w, 0], [-0.004, -0.001], [0.002, -0.0016], [w, 0], [0.001, 0.0005]],
				0.0008, Kit.put(x, y, 0.009, 0, 0, 87 if j < 4 else 3),
				P.m(k, &"painted_wood", Color("b59b7c")), 0.0001)


static func _grip(k: Kit, x: float) -> void:
	var brass := P.m(k, &"brass", Color("d5b590"))
	for y: float in [0.900, 1.040]:
		var at := Kit.put(x, y, 0.008, 0, 90)
		k.lathe([[0.016, 0], [0.017, 0.003], [0.015, 0.005], [0.012, 0.005], [0.009, 0.008],
				[0.005, 0.011], [0.005, 0.022], [0.007, 0.025], [0.007, 0.030]],
				at, brass, 0.0, 16)
		k.lathe([[0.008, 0], [0.008, 0.003], [0, 0.005]], Kit.put(x, y, -0.023, 0, -90), brass, 0.0, 10)
	k.lathe([[0, -0.082], [0.007, -0.080], [0.009, -0.076], [0.009, -0.065], [0.006, -0.060],
			[0.007, -0.054], [0.006, -0.051], [0.006, 0.051], [0.007, 0.054], [0.006, 0.060],
			[0.009, 0.065], [0.009, 0.076], [0.007, 0.080], [0, 0.082]], Vector3(x, 0.970, 0.038),
			P.m(k, &"brass"), 0.0, 14)


static func _clothes(k: Kit, shade: Kit) -> void:
	var colors: Array[Color] = [Color("d6ccbb"), P.BLUE, Color("636953"), Color("ae7058"),
			Color("414958"), P.CREAM, Color("807a6b")]
	var rail := k.frame
	for i: int in 7:
		var x: float = [0.214, 0.386, 0.535, 0.816, 0.992, 1.263, 1.434][i]
		var length: float = [0.756, 0.855, 0.704, 0.927, 0.785, 0.723, 0.878][i]
		var turn: float = [4, -2, -4, 5, 1, -3, 2][i]
		k.frame = rail * Kit.put(x, 0, 0.30, turn)
		if shade: shade.frame = k.frame
		_hanger(k)
		_shirt(k, shade, i, colors[i], length)
	k.frame = rail
	if shade: shade.frame = rail
	# Soft rolled edges on the stack leave the rest of the shelf for a cat.
	for i: int in 3:
		var at := Kit.put(1.28 + 0.008 * sin(i * 3.8), 1.905 + i * 0.040, 0.30, 2.5 * cos(4.3 * i))
		var w := 0.389 - 0.011 * i
		for side: float in [-1.0, 1.0]:
			var layer := at * Kit.put(0.003 * side, 0.010 * side, -0.002 * side, 0, -90)
			k.extrude(Kit.round_rect(w, 0.377, 0.018, 3), 0.023, layer,
					P.m(k, &"knit", colors[i].darkened(0.04 - 0.04 * side)), 0.008)
		if shade: shade.box(Vector3(w, 0.041, 0.38), at, Mats.of(&"knit"), 0.0)


static func _hanger(k: Kit) -> void:
	# The inside of the hook rests on the 26 mm brass rail.
	var hook := [Vector3(0, 1.640, 0), Vector3(0, 1.678, 0), Vector3(0, 1.689, -0.004),
			Vector3(0, 1.699, -0.013), Vector3(0, 1.710, -0.017)]
	for j in 11:
		var a := PI * j * 0.1
		hook.append(Vector3(0, 1.72 + 0.0154 * sin(a), -0.017 * cos(a)))
	hook.append(Vector3(0, 1.711, 0.017))
	k.tube(hook, 0.0026, Kit.HERE, P.m(k, &"brass"), false, 0, 6)
	k.sphere(0.0036, hook[-1], P.m(k, &"brass"), 6)
	# Drop the bow inside the sloping shoulder below the open collar.
	var bridge := []
	for j in 11:
		var z := (j - 5) * 0.031
		bridge.append(Vector3(0, 1.644 - 0.126 * pow(absf(z) / 0.155, 1.54), z))
	k.tube(bridge, [0.006, 0.009, 0.007, 0.007, 0.010, 0.012, 0.010, 0.007, 0.007, 0.009, 0.006],
			Kit.HERE, P.m(k, &"birch"), false, 0, 7)


static func _shirt(k: Kit, shade: Kit, i: int, color: Color, length: float) -> void:
	var buttoned := i != 2 and i != 5
	var mat := &"linen" if buttoned else &"knit"
	var phase := 1.83 * i
	var width := 0.175 + 0.012 * sin(phase)
	# Beginning at the button band, a single tube turns around both sides.
	# The first ring lies on the wooden bow and falls away at the throat.
	var body := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var neck := smoothstep(0.0, 0.092, v)
		var wide := lerpf(0.064, width + 0.021 * v, neck)
		var wave := sin(6.0 * a + phase + v) + 0.46 * cos(9.0 * a - 2.8 * v)
		var depth := 0.038 + (0.005 + v * 0.008) * wave + 0.007 * sin(PI * v * 2.0)
		var x := depth * cos(a) + 0.010 * sin(phase + 2.7 * v) * v
		var z := -wide * sin(a) + 0.008 * sin(3.5 * v + phase) * v
		var y := 1.652 - v * length - absf(sin(a)) * (0.020 + 0.013 * neck)
		y -= (1.0 - neck) * maxf(0, cos(a)) * (0.053 if buttoned else 0.035)
		y += v * (0.018 * sin(3 * a + phase) + 0.005 * wave)
		return Vector3(x, y, z)
	k.sheet(20, 12, body, Kit.HERE, P.m(k, mat, color), Vector2(0.79, length), 0.002)
	if shade: shade.sheet(10, 6, body, Kit.HERE, Mats.of(mat))
	var hem := []
	var collar := []
	for j in 21:
		hem.append(body.call(j / 20.0, 1.0))
		collar.append(body.call(j / 20.0, 0.0))
	k.tube(hem, 0.0027, Kit.HERE, P.m(k, mat, color.darkened(0.15)), false, 0, 4)
	if buttoned:
		var lapel := func(u: float, v: float) -> Vector3:
			var a := TAU * u
			var p: Vector3 = body.call(u, 0.0)
			var point := maxf(0.0, 1.0 - absf(cos(a) - 0.81) * 6.0)
			p.y += 0.023 * sin(PI * v) - (0.015 + 0.031 * point) * v
			p.z -= sin(a) * 0.046 * v
			p.x += cos(a) * 0.022 * v
			return p
		k.sheet(20, 3, lapel, Kit.HERE, P.m(k, mat, color.lightened(0.08)), Vector2(0.40, 0.05), 0.002)
		var strip := func(u: float, v: float) -> Vector3:
			var p: Vector3 = body.call(0.0, v)
			return p + Vector3(0.002, 0, (0.5 - u) * 0.020)
		k.sheet(1, 12, strip, Kit.HERE, P.m(k, mat, color.darkened(0.10)), Vector2(0.020, length))
		for j in range(2, 11, 2):
			var p: Vector3 = body.call(0.0, j / 12.0)
			k.lathe([[0.006, 0], [0.005, 0.004], [0, 0.004]], Kit.put(p.x, p.y, p.z, 0, 0, -90),
					P.m(k, &"birch", Color("f3e7cd")), 0, 8)
	else:
		k.tube(collar, 0.007, Kit.HERE, P.m(k, mat, color.darkened(0.20)), false, 0, 6)
	for side: float in [-1.0, 1.0]:
		_sleeve(k, shade, i, side, color, mat, width)


static func _sleeve(k: Kit, shade: Kit, i: int, side: float, color: Color, mat: StringName, width: float) -> void:
	var length: float = [0.46, 0.61, 0.25, 0.55, 0.595, 0.32, 0.56][i]
	length += 0.012 * side * cos(1.4 * i)
	var sleeve := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var arm := smoothstep(0.0, 0.32, v)
		var fold := sin(3.0 * a + 9.0 * v + i) * 0.005 + sin(21.0 * v + i) * 0.003
		var r := (0.050 - 0.016 * v + fold) * lerpf(0.26, 1.0, smoothstep(0.0, 0.20, v))
		var x := cos(a) * r + 0.018 * sin(3.2 * v + i) * v
		var y := 1.583 - length * v + 0.006 * sin(a + i) * v
		var z := side * (width - 0.062 + 0.084 * arm + 0.014 * v) - r * sin(a)
		return Vector3(x, y, z)
	k.sheet(12, 10, sleeve, Kit.HERE, P.m(k, mat, color), Vector2(0.265, length))
	if shade: shade.sheet(6, 5, sleeve, Kit.HERE, Mats.of(mat))
	# Turn the cuff back into its dark lining. This closes the bottom even at paw height.
	var turn := func(u: float, v: float) -> Vector3:
		var p: Vector3 = sleeve.call(u, 1.0)
		var start: Vector3 = sleeve.call(u, 0.9)
		var inset := smoothstep(0.40, 1.0, v)
		var d := Vector3(cos(TAU * u), 0, -sin(TAU * u))
		var turnup := p.lerp(start, 0.65 * absf(2.0 * v - 1.0))
		return turnup + d * (0.002 - 0.009 * inset) - Vector3.UP * 0.003
	k.sheet(12, 4, turn, Kit.HERE, P.m(k, mat, color.darkened(0.10)), Vector2(0.22, 0.056))
	var inside := func(u: float, v: float) -> Vector3:
		var p: Vector3 = turn.call(u, 1.0)
		var centre: Vector3 = sleeve.call(0.0, 1.0) + sleeve.call(0.5, 1.0)
		return p.lerp(centre * 0.5 + Vector3.UP * 0.076, v * 0.99)
	k.sheet(12, 1, inside, Kit.HERE, P.m(k, mat, color.darkened(0.61)), Vector2(0.2, 0.05))


static func _hatboxes(root: Node3D, f: Transform3D) -> void:
	var k := Kit.new()
	k.frame = f
	var shade := _shadow(f)
	for i: int in 2:
		var x := 0.34 + i * 0.82
		var radius := 0.23 - i * 0.025
		var bottom := 2.19
		var height := 0.21 + i * 0.045
		var tint := P.CREAM if i == 0 else P.BLUE
		var at := Kit.put(x, bottom, 0.30, -12 + i * 21)
		var rim := radius + 0.009
		k.lathe([[radius - 0.003, 0], [radius, 0.002], [radius, height + 0.002]],
				at, P.m(k, &"linen", tint), 0.0, 48)
		k.lathe([[radius - 0.002, height], [rim - 0.002, height], [rim, height + 0.002],
				[rim, height + 0.020], [rim - 0.003, height + 0.024], [0, height + 0.024]],
				at, P.m(k, &"linen", tint.darkened(0.12)), 0.0, 48)
		# Bound edges and a card tucked behind the rolled lip of the label holder.
		for y: float in [0.008, height - 0.020]:
			k.lathe([[radius + 0.0005, y], [radius + 0.0005, y + 0.006]],
					at, P.m(k, &"linen", tint.darkened(0.24)), 0.0, 48)
		var label := at * Kit.put(0, height * 0.62, radius - 0.005)
		k.extrude(Kit.round_rect(0.089, 0.040, 0.005, 2), 0.012, label, P.m(k, &"brass", Color("c2a481")), 0.001)
		k.extrude(Kit.round_rect(0.063, 0.027, 0.0), 0.002, label * Kit.put(0, 0, 0.006),
				P.m(k, &"linen", P.CREAM), 0.0004)
		for side: float in [-1.0, 1.0]:
			k.lathe([[0.003, 0], [0.003, 0.002], [0, 0.003]], label * Kit.put(side * 0.038, 0, 0.005, 0, 90),
					P.m(k, &"brass"), 0.0, 8)
		if shade:
			shade.lathe([[radius, 0], [rim, height + 0.024], [0, height + 0.024]], at,
					Mats.of(&"linen"), 0.0, 16)
		# Layered boxes approximate the circular landing without blocking the surrounding top.
		for strip: int in 5:
			var px := (strip - 2) * radius * 0.36
			var depth := 2.0 * sqrt(radius * radius - pow(absf(px) + radius * 0.18, 2.0))
			Kit.solid(root, Vector3(radius * 0.36, height + 0.024, depth), f * Kit.put(x + px, bottom + (height + 0.024) * 0.5, 0.30), &"fabric", Mats.color(&"linen", tint))
	_finish(k, shade, root, "HatBoxes")


# The shadow passes keep the open box of each drawer and the space under
# the chest. Small mouldings and fittings belong to the visible mesh.
static func _shadow(f := Kit.HERE) -> Kit:
	if not Kit.keep: return null
	var shade := Kit.new()
	shade.frame = f
	return shade


static func _finish(k: Kit, shade: Kit, root: Node3D, title: String) -> void:
	var part := k.build(root, title)
	if shade: part.set_meta(&"kit", shade)


static func _frame(at: Transform3D, x: float, y: float) -> Array:
	return [at * Vector3(-x, -y, 0), at * Vector3(x, -y, 0), at * Vector3(x, y, 0), at * Vector3(-x, y, 0)]


static func dresser(root: Node3D) -> void:
	var f := Transform3D(Basis.IDENTITY, P.DRESSER)
	var k := Kit.new()
	k.frame = f
	var shade := _shadow(f)
	for x: float in [-0.496, 0.496]:
		P.block(root, k, Vector3(0.028, 0.76, 0.46), Kit.put(x, 0.53, 0), &"walnut")
		var end := Kit.put(signf(x) * 0.510, 0.526, 0, signf(x) * 90)
		k.trim([[0.008, -0.001], [0.008, 0.003], [0.006, 0.005], [0.004, 0.005],
				[0, 0.002], [-0.004, 0.002], [-0.008, -0.001]], _frame(end, 0.194, 0.339),
				end.basis.z, P.m(k, &"walnut", Color("d5bba5")), true, 0.0)
		if shade: shade.box(Vector3(0.028, 0.76, 0.46), Vector3(x, 0.53, 0), Mats.of(&"walnut"), 0.0)
	P.block(root, k, Vector3(0.964, 0.76, 0.012), Kit.put(0, 0.53, 0.224), &"birch")
	if shade: shade.box(Vector3(0.964, 0.76, 0.012), Vector3(0, 0.53, 0.224), Mats.of(&"birch"), 0.0)
	for y: float in [0.164, 0.905]:
		P.block(root, k, Vector3(0.964, 0.028, 0.44), Kit.put(0, y, 0), &"walnut")
		if shade: shade.box(Vector3(0.964, 0.028, 0.44), Vector3(0, y, 0), Mats.of(&"walnut"), 0.0)
	P.shelf(root, k, Vector3(1.05, 0.036, 0.50), Kit.put(0, P.DRESSER_TOP - 0.018, 0), &"walnut")
	if shade: shade.box(Vector3(1.05, 0.036, 0.50), Vector3(0, P.DRESSER_TOP - 0.018, 0), Mats.of(&"walnut"), 0.0)
	# A stepped plinth over the four turned shoulders. The bottom stays
	# flush with the case so the clearance for the cat stays the same.
	k.trim([[-0.011, 0], [0.005, 0.001], [0.008, 0.004], [0.008, 0.012],
			[0.005, 0.015], [0.003, 0.016], [0.004, 0.020], [0, 0.025], [-0.011, 0.025]],
			[Vector3(-0.508, 0.151, 0.223), Vector3(0.508, 0.151, 0.223),
			Vector3(0.508, 0.151, -0.227), Vector3(-0.508, 0.151, -0.227)],
			Vector3.UP, P.m(k, &"walnut", Color("ddc3ac")), true, 0.0)
	for x: float in [-0.445, 0.445]:
		for z: float in [-0.18, 0.18]:
			_foot(root, k, shade, x, z)
	for row: int in 3:
		var y := 0.348 + row * 0.183
		P.block(root, k, Vector3(0.962, 0.012, 0.028), Kit.put(0, y, -0.208), &"walnut")
		if shade: shade.box(Vector3(0.962, 0.012, 0.028), Vector3(0, y, -0.208), Mats.of(&"walnut"), 0.0)
		for x: float in [-0.466, 0.466]:
			# The runner touches the underside of the next drawer.
			var at := Kit.put(x, y + 0.006, 0.012, 90)
			k.extrude(Kit.round_rect(0.412, 0.018, 0.0), 0.032, at, P.m(k, &"birch", Color("d2b08b")), 0.001)
			if shade: shade.box(Vector3(0.412, 0.018, 0.032), at, Mats.of(&"birch"), 0.0)
	_finish(k, shade, root, "ChestCarcass")
	for i: int in 4:
		_drawer(root, f, i)
	_mirror(root)


static func _foot(root: Node3D, k: Kit, shade: Kit, x: float, z: float) -> void:
	var path := []
	for y: float in [0, 0.007, 0.010, 0.014, 0.021, 0.079, 0.089, 0.099, 0.110, 0.118, 0.125, 0.130, 0.134]:
		path.append(Vector3(x, y, z))
	k.tube(path, [0.017, 0.017, 0.019, 0.019, 0.014, 0.020, 0.016, 0.018, 0.024, 0.023, 0.018, 0.020, 0.020],
			Kit.HERE, P.m(k, &"walnut"), false, 0, 12)
	k.extrude(Kit.round_rect(0.049, 0.020, 0.0), 0.049, Vector3(x, 0.142, z),
			P.m(k, &"walnut", Color("d9bca1")), 0.002)
	if shade:
		shade.tube([path[0], path[5], Vector3(x, 0.151, z)], [0.017, 0.019, 0.023],
				Kit.HERE, Mats.of(&"walnut"), false, 0, 8)
	Kit.solid(root, Vector3(0.044, 0.15, 0.044), k.frame * Kit.put(x, 0.075, z), &"wood", Mats.color(&"walnut"))


static func _drawer(root: Node3D, f: Transform3D, index: int) -> void:
	var y := 0.18 + index * 0.183
	var drawer := Leaf.slide(root, "BedroomDrawer%d" % index, f * Kit.put(0, y, 0), Vector3.FORWARD, 0.34, 4.5)
	var k := Kit.new()
	var shade := _shadow()
	k._parts = 13 * index   # a different section of the grain on each drawer
	var gi := Mats.color(&"birch")
	# Seat the floor and both sides in the back of the face. The handle
	# and all exposed joinery travel with the original five contact boxes.
	var floor_at := Kit.put(0, 0.007, -0.012, 0, -90)
	k.extrude(Kit.round_rect(0.944, 0.424, 0.0), 0.014, floor_at, P.m(k, &"birch"), 0.001)
	if shade: shade.box(Vector3(0.944, 0.014, 0.424), floor_at.origin, Mats.of(&"birch"), 0.0)
	drawer.solid(Vector3(0.944, 0.014, 0.395), Vector3(0, 0.007, -0.005), &"wood", gi)
	for x: float in [-0.465, 0.465]:
		k.extrude(Kit.round_rect(0.424, 0.140, 0.0), 0.014, Kit.put(x, 0.084, -0.012, 90),
				P.m(k, &"birch"), 0.001)
		if shade: shade.box(Vector3(0.014, 0.14, 0.424), Vector3(x, 0.084, -0.012), Mats.of(&"birch"), 0.0)
		# Only the flush end grain of the pins shows on the outer face.
		var up := Vector3.UP * signf(x)
		for j in 4:
			var pin := Vector3(signf(x) * 0.4723, 0.033 + j * 0.034, -0.223)
			var tail := pin + Vector3.BACK * 0.014
			k.quad(pin - up * 0.005, tail - up * 0.008, tail + up * 0.008, pin + up * 0.005,
					P.m(k, &"walnut", Color("f9dcbc")), k._offset())
		drawer.solid(Vector3(0.014, 0.14, 0.40), Vector3(x, 0.084, 0), &"wood", gi)
	k.extrude(Kit.round_rect(0.916, 0.14, 0.0), 0.014, Vector3(0, 0.084, 0.193), P.m(k, &"birch"), 0.001)
	if shade: shade.box(Vector3(0.916, 0.14, 0.014), Vector3(0, 0.084, 0.193), Mats.of(&"birch"), 0.0)
	drawer.solid(Vector3(0.93, 0.14, 0.014), Vector3(0, 0.084, 0.193), &"wood", gi)
	# A narrow reveal each side clears the carcass. Rebate the back of
	# the front to clear the horizontal dividers as the drawer closes.
	k.extrude(Kit.round_rect(0.960, 0.174, 0.003, 2), 0.0195, Vector3(0, 0.087, -0.23375), P.m(k, &"walnut"), 0.0025)
	if shade: shade.box(Vector3(0.960, 0.174, 0.0195), Vector3(0, 0.087, -0.23375), Mats.of(&"walnut"), 0.0)
	drawer.solid(Vector3(0.968, 0.174, 0.025), Vector3(0, 0.087, -0.231), &"wood", Mats.color(&"walnut"))
	# The handle frame faces the room, away from the south wall.
	k.frame = Kit.put(0, 0, -0.2435, 180)
	var centre := Kit.put(0, 0.087, 0)
	k.trim([[0.005, -0.001], [0.004, 0.002], [0.003, 0.003], [0.001, 0.0035],
			[-0.002, 0.0015], [-0.004, -0.001]], _frame(centre, 0.464, 0.071),
			Vector3.BACK, P.m(k, &"walnut", Color("ddc4a8")), true, 0.0)
	k.trim([[0.0009, 0.0003], [-0.0009, 0.0003]], _frame(centre, 0.455, 0.062),
			Vector3.BACK, P.m(k, &"birch", Color("96785c")), true, 0.0)
	if shade: shade.frame = k.frame
	for x: float in [-0.26, 0.26]:
		_bail(k, shade, x)
	_finish(k, shade, drawer, "DrawerBoxFrontPulls")
	drawer.handle = Vector3(-0.26, 0.092, -0.270)
	if index == 2:
		drawer.place(0.16)


static func _bail(k: Kit, shade: Kit, x: float) -> void:
	# Twin rosettes take the load above the bowed hand grip.
	for side: float in [-1.0, 1.0]:
		var at := Kit.put(x + side * 0.052, 0.105, -0.001, 0, 90)
		k.lathe([[0.012, 0], [0.013, 0.003], [0.011, 0.005], [0.006, 0.005],
				[0.0036, 0.012]], at, P.m(k, &"brass", Color("d2ac8a")), 0.0, 18)
	var half := [Vector3(-0.052, 0.105, 0.008), Vector3(-0.052, 0.105, 0.013),
			Vector3(-0.051, 0.104, 0.017), Vector3(-0.0485, 0.102, 0.0205),
			Vector3(-0.044, 0.099, 0.023), Vector3(-0.036, 0.0955, 0.025),
			Vector3(-0.022, 0.093, 0.026), Vector3(0, 0.092, 0.026)]
	var radii := [0.0038, 0.004, 0.00385, 0.0036, 0.00345, 0.00375, 0.00435, 0.0048]
	for j in range(half.size() - 2, -1, -1):
		half.append(half[j] * Vector3(-1, 1, 1))
		radii.append(radii[j])
	k.tube(half, radii, Kit.put(x, 0, 0), P.m(k, &"brass"), false, 0, 9)
	if shade:
		shade.tube([Vector3(-0.052, 0.105, 0), half[4], half[7], half[-5], Vector3(0.052, 0.105, 0)],
				0.004, Kit.put(x, 0, 0), Mats.of(&"brass"), false, 0, 5)


static func _mirror(root: Node3D) -> void:
	var k := Kit.new()
	var f := Kit.put(3.13, 1.39, 4.925)
	k.frame = f
	# The cove is mitred at each corner so the timber follows the frame.
	# Its inside lip overlaps the edge of the silvered plate.
	k.box(Vector3(0.667, 0.717, 0.026), Vector3(0, 0, 0.001), P.m(k, &"walnut"), 0.002)
	var front := Kit.put(0, 0, 0, 180)
	k.trim([[0.044, 0.007], [0.044, 0.016], [0.042, 0.020], [0.039, 0.021], [0.035, 0.018],
			[0.032, 0.017], [0.030, 0.014], [0.019, 0.014], [0.011, 0.017], [0.008, 0.022],
			[0.004, 0.023], [0.001, 0.021], [0.0, 0.019], [0, 0.014]], _frame(front, 0.291, 0.316),
			Vector3.FORWARD, P.m(k, &"walnut"), true, 0.0)
	k.trim([[0.002, 0.016], [0.001, 0.018], [-0.001, 0.018], [-0.002, 0.016]],
			_frame(front, 0.323, 0.348), Vector3.FORWARD, P.m(k, &"walnut", Color("af8e74")), true, 0.0)
	k.tint = Color.WHITE
	k.box(Vector3(0.585, 0.635, 0.0055), Vector3(0, 0, -0.01475), Mats.plain(Color(0.86, 0.89, 0.88), 0.035, 1.0), 0.001)
	Kit.solid(root, Vector3(0.67, 0.72, 0.032), f, &"glass", Color(0.73, 0.76, 0.75))
	var shade := _shadow(f)
	if shade: shade.box(Vector3(0.67, 0.72, 0.032), Kit.HERE, Mats.of(&"walnut"), 0.0)
	_finish(k, shade, root, "WalnutMirror")

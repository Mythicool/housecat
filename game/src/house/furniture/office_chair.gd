class_name OfficeChair
extends RefCounted
## The looks of the office chair. It turns and rolls: SwivelChair (src/goat/toys) is the body with castors and gas lift, its seat is a body of its own.

const P := preload("res://src/house/furniture/office_parts.gd")
const SEAM := Color("344940")
const PAD := Color("414a4e")
const WOOL := Color("b69475")


## Scripted bodies move outside RoomShadows. Give each half its own single
## shadow surface so it follows that body's motion, including during a spin.
static func _finish(k: Kit, shade: Kit, parent: Node3D, title: String) -> void:
	k.build(parent, title, Kit.HERE, false)
	var proxy := shade.build(parent, title + "Shadow", Kit.HERE, false)
	proxy.mesh.surface_set_material(0, null)
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


static func build(root: Node3D) -> void:
	var chair := SwivelChair.new()
	chair.transform = Transform3D(Basis.IDENTITY, P.CHAIR)
	root.add_child(chair)
	var k := Kit.new()
	var shade := Kit.new()
	_lift(k, shade)
	chair.solid(Vector3(0.055, 0.36, 0.055), Kit.put(0, 0.24, 0), &"metal", Mats.color(&"black_metal"))
	for i in 5:
		var a := TAU * i / 5.0 + 0.18
		var d := Vector3(cos(a), 0, sin(a))
		var end := d * 0.285
		_castor(k, shade, d, end)
		chair.solid(Vector3(0.065, 0.058, 0.065), Kit.put(end.x, 0.029, end.z), &"plastic", Mats.color(&"rubber", P.INK))
	_finish(k, shade, chair, "FiveCastors")
	var upper := chair.seat
	upper.transform = Kit.put(0, 0.42, 0, -9)
	upper.add_to_group(&"swivel")
	k = Kit.new()
	shade = Kit.new()
	_mechanism(k, shade)
	_seat(k, shade)
	chair.solid(Vector3(0.45, 0.080, 0.43), Kit.put(0, 0.026, 0), &"fabric", Mats.color(&"linen", P.GREEN), upper)
	for side: float in [-1.0, 1.0]:
		_arm(k, shade, side)
		chair.solid(Vector3(0.052, 0.028, 0.25), Kit.put(side * 0.28, 0.21, 0.015), &"fabric", Mats.color(&"rubber", P.INK), upper)
	var back := Kit.put(0, 0.29, 0.25, 0, 10)
	_back(k, shade, back)
	chair.solid(Vector3(0.43, 0.38, 0.065), back, &"fabric", Mats.color(&"linen", P.GREEN), upper)
	_cardigan(k, back)
	_finish(k, shade, upper, "UpholsteryAndCardigan")
	upper.set_meta("scratch", true)


## The collar belongs to the star. The piston enters the rotating tilt block.
static func _lift(k: Kit, shade: Kit) -> void:
	k.lathe([[0, 0.078], [0.027, 0.078], [0.032, 0.082], [0.035, 0.115],
		[0.041, 0.119], [0.043, 0.145], [0.040, 0.152], [0.033, 0.158],
		[0.032, 0.223], [0.031, 0.226], [0.028, 0.226], [0.028, 0.292],
		[0.026, 0.294], [0.024, 0.294], [0.024, 0.352], [0.022, 0.356],
		[0.016, 0.356]], Kit.HERE, P.m(k, &"black_metal"), 0, 22)
	k.lathe([[0.031, 0.217], [0.0325, 0.218], [0.0325, 0.221], [0.031, 0.222]], Kit.HERE, P.m(k, &"brushed_metal", Color("918a81")), 0, 20)
	k.lathe([[0.018, 0.348], [0.018, 0.382], [0.023, 0.382], [0.023, 0.399]], Kit.HERE, P.m(k, &"brushed_metal"), 0, 18)
	shade.lathe([[0, 0.078], [0.032, 0.078], [0.041, 0.15], [0.029, 0.16], [0.022, 0.39]],
		Kit.HERE, &"black_metal", 0, 9)


## A narrow fork swings between twin treads. Both wheels share one axle
## and the rubber meets the carpet at the original foot position.
static func _castor(k: Kit, shade: Kit, d: Vector3, end: Vector3) -> void:
	var across := d.cross(Vector3.UP)
	var spoke := Transform3D(Basis(d, Vector3.UP, across), Vector3.ZERO)
	var path := [Vector3(0.022, 0.132, 0), Vector3(0.055, 0.131, 0), Vector3(0.107, 0.126, 0),
		Vector3(0.177, 0.111, 0), Vector3(0.238, 0.091, 0), Vector3(0.271, 0.081, 0), Vector3(0.281, 0.080, 0)]
	k.tube(path, [0.022, 0.0225, 0.0205, 0.0185, 0.0165, 0.015, 0.012], spoke.scaled_local(Vector3(1, 1, 1.28)), P.m(k, &"black_metal"), false, 1, 9)
	shade.tube([path[0], path[2], path[4], path[-1]], [0.023, 0.021, 0.017, 0.014], spoke, &"black_metal", false, 0, 6)
	k.lathe([[0, 0.055], [0.009, 0.055], [0.011, 0.057], [0.011, 0.061], [0.009, 0.062],
		[0.009, 0.067], [0.009, 0.070], [0.009, 0.076]], end - d * 0.015, P.m(k, &"brushed_metal"), 0, 12)
	k.extrude([[-0.021, 0.056], [-0.019, 0.033], [-0.009, 0.018], [0.006, 0.018],
		[0.012, 0.025], [0.012, 0.038], [0.002, 0.056]], 0.010, Transform3D(spoke.basis, end), P.m(k, &"black_metal"), 0.001)
	var hub := end + Vector3.UP * 0.029
	for s: float in [-1.0, 1.0]:
		var axle := Transform3D(Basis(d * s, across * s, Vector3.DOWN), hub)
		k.lathe([[0, 0.005], [0.0255, 0.005], [0.028, 0.006], [0.029, 0.0085], [0.029, 0.018],
			[0.028, 0.020], [0.026, 0.021], [0.020, 0.021], [0.019, 0.019], [0, 0.019]], axle, P.m(k, &"rubber", PAD), 0, 16)
		k.lathe([[0.017, 0.018], [0.018, 0.020], [0.016, 0.022], [0.009, 0.022],
			[0.008, 0.021], [0, 0.021]], axle, P.m(k, &"black_metal"), 0, 12)
		k.lathe([[0.006, 0.020], [0.006, 0.022], [0.004, 0.023], [0, 0.023]], axle, P.m(k, &"brushed_metal", Color("b9b4a8")), 0, 10)
	shade.lathe([[0, -0.020], [0.029, -0.020], [0.029, 0.020], [0, 0.020]],
		Transform3D(Basis(d, across, Vector3.DOWN), hub), &"black_metal", 0, 10)
	shade.box(Vector3(0.022, 0.034, 0.018), end - d * 0.011 + Vector3.UP * 0.058, &"black_metal", 0)


static func _mechanism(k: Kit, shade: Kit) -> void:
	k.slab(Vector3(0.224, 0.012, 0.216), 0.017, Vector3(0, -0.012, 0.024), P.m(k, &"black_metal"), 0.002)
	k.slab(Vector3(0.170, 0.025, 0.134), 0.020, Vector3(0, -0.030, 0.016), P.m(k, &"plastic", PAD), 0.004)
	shade.box(Vector3(0.184, 0.034, 0.15), Vector3(0, -0.025, 0.010), &"black_metal", 0)
	for x: float in [-0.096, 0.096]:
		for z: float in [-0.068, 0.116]:
			k.lathe([[0.007, 0], [0.007, 0.002], [0.0055, 0.004], [0, 0.004]], Kit.put(x, -0.018, z, 0, 180), P.m(k, &"black_metal"), 0, 6)
	# The lever seats in a shouldered socket in the side of the housing.
	k.lathe([[0.012, 0], [0.012, 0.007], [0.010, 0.011], [0.005, 0.012]],
		Kit.put(0.083, -0.032, 0, 0, 0, -90), P.m(k, &"black_metal"), 0, 12)
	var lever := [Vector3(0.08, -0.032, 0), Vector3(0.135, -0.032, 0), Vector3(0.151, -0.034, -0.004),
		Vector3(0.228, -0.035, -0.038), Vector3(0.26, -0.035, -0.04)]
	k.tube(lever, 0.005, Kit.HERE, P.m(k, &"black_metal"), false, 0, 8)
	k.slab(Vector3(0.053, 0.019, 0.034), 0.012, Kit.put(0.26, -0.035, -0.04, 5), P.m(k, &"plastic", PAD), 0.005)
	for i in 4:
		k.box(Vector3(0.002, 0.002, 0.020), Kit.put(0.255 + i * 0.006, -0.0445, -0.04, 5), P.m(k, &"plastic", P.INK), 0)
	shade.tube([lever[0], lever[2], lever[-1]], [0.006, 0.005, 0.008], Kit.HERE, &"black_metal", false, 0, 5)


## A shallow sit hollow leaves the centre at the ride height. Round the
## front edge down over the seat pan and take in the corners beside the arms.
static func _seat(k: Kit, shade: Kit) -> void:
	k.slab(Vector3(0.467, 0.026, 0.445), 0.062, Vector3(0, 0.006, 0), P.m(k, &"plastic", P.INK), 0.006)
	var cushion := LivingSoft.block(k, Vector3(0.467, 0.058, 0.445), Vector3(0, 0.042, 0), P.m(k, &"linen", P.GREEN),
		{"radius": 0.026, "bulge": Vector3(0.003, 0.003, 0.002), "fold": 0.0011, "step": 0.028, "seed": 54,
		"bend": func(p: Vector3, _n: Vector3, u: Vector3) -> Vector3:
			var corner := pow(absf(u.x * u.z), 5.0)
			var hollow := exp(-pow(p.x / 0.103, 2.0) - pow((p.z - 0.022) / 0.141, 2.0))
			var roll := smoothstep(0.145, 0.219, -p.z)
			var y := 0.008 * smoothstep(0.115, 0.205, absf(p.x)) - 0.007 * hollow - 0.008 * roll
			return Vector3(-0.019 * u.x * corner, y * smoothstep(-0.8, 0.7, u.y), -0.019 * u.z * corner)})
	k.tint = SEAM
	cushion.piping(1, 1.0, 0.0025)
	shade.extrude(Kit.round_rect(0.467, 0.445, 0.05, 2), 0.075, Kit.put(0, 0.031, 0, 0, -90), &"black_metal", 0)


static func _arm(k: Kit, shade: Kit, s: float) -> void:
	# Both braces bolt through the underside of the pan. The outer brace
	# lands on a shoe below the pad, the rear brace on the backrest shell.
	k.slab(Vector3(0.071, 0.017, 0.094), 0.010, Vector3(s * 0.181, -0.014, 0.125), P.m(k, &"plastic", PAD), 0.002)
	var upright := [Vector3(s * 0.177, -0.014, 0.14), Vector3(s * 0.184, -0.014, 0.209),
		Vector3(s * 0.186, -0.007, 0.227), Vector3(s * 0.186, 0.013, 0.24),
		Vector3(s * 0.186, 0.157, 0.256), Vector3(s * 0.186, 0.266, 0.271)]
	var support := [Vector3(s * 0.189, -0.013, 0.116), Vector3(s * 0.234, -0.010, 0.116),
		Vector3(s * 0.254, 0.005, 0.114), Vector3(s * 0.278, 0.093, 0.088),
		Vector3(s * 0.28, 0.149, 0.042), Vector3(s * 0.28, 0.187, -0.024)]
	for path: Array in [upright, support]:
		k.tube(path, 0.012, Kit.HERE, P.m(k, &"black_metal"), true, 0, 8)
		shade.tube(path, 0.012, Kit.HERE, &"black_metal", false, 0, 5)
	var mount := Kit.put(s * 0.186, 0.236, 0.260, 0, 9)
	k.extrude(Kit.round_rect(0.046, 0.094, 0.012, 3), 0.029, mount, P.m(k, &"plastic", PAD), 0.002)
	for y: float in [-0.028, 0.028]:
		k.lathe([[0.006, 0], [0.006, 0.002], [0.005, 0.003], [0, 0.003]], mount * Kit.put(0, y, 0.014, 0, 90), P.m(k, &"black_metal"), 0, 10)
	k.slab(Vector3(0.044, 0.017, 0.143), 0.016, Kit.put(s * 0.28, 0.189, 0.018), P.m(k, &"plastic", PAD), 0.004)
	k.slab(Vector3(0.052, 0.011, 0.25), 0.022, Kit.put(s * 0.28, 0.201, 0.015), P.m(k, &"plastic", P.INK), 0.002)
	k.slab(Vector3(0.052, 0.020, 0.249), 0.022, Kit.put(s * 0.28, 0.214, 0.015), P.m(k, &"rubber", PAD), 0.007)
	shade.box(Vector3(0.05, 0.031, 0.246), Vector3(s * 0.28, 0.208, 0.015), &"black_metal", 0)


## Shared lumbar and shoulder curve for the back and draped knit.
static func _contour(x: float, y: float) -> float:
	return -0.017 * pow(x / 0.217, 2.0) - 0.013 * exp(-pow((y + 0.086) / 0.079, 2.0))


static func _back(k: Kit, shade: Kit, back: Transform3D) -> void:
	var pad := LivingSoft.block(k, Vector3(0.436, 0.384, 0.062), back, P.m(k, &"linen", P.GREEN),
		{"radius": 0.029, "bulge": Vector3(0.003, 0.002, 0.004), "step": 0.029, "seed": 28, "fold": 0.0013,
		"bend": func(p: Vector3, n: Vector3, u: Vector3) -> Vector3:
			var waist := exp(-pow((p.y + 0.054) / 0.081, 2.0))
			var edge := pow(absf(u.x * u.y), 5.0)
			var z := _contour(p.x, p.y)
			z += 0.004 * maxf(-n.z, 0.0) * exp(-pow((absf(p.x) - 0.124) / 0.015, 2.0))
			return Vector3(-u.x * (0.015 * waist + 0.016 * edge), -u.y * 0.016 * edge, z)})
	k.tint = SEAM
	pad.piping(2, -1.0, 0.0024)
	shade.extrude(Kit.round_rect(0.43, 0.38, 0.034, 2), 0.068, back * Kit.put(0, 0, -0.005), &"black_metal", 0)


## The knit lies across the curved top of the back, with one shoulder
## higher than the other. The sleeves overlap the outside of the body.
static func _cardigan(k: Kit, back: Transform3D) -> void:
	var drape := func(u: float, v: float) -> Vector3:
		var x := 0.343 * (u - 0.5) - 0.010 + 0.015 * v
		var crest := 0.162 - 0.004 * x
		var y := crest
		var z := 0.042
		var ripple := 0.005 * sin(19.0 * u + 2.0 * v) + 0.003 * cos(36.0 * u + 3.0 * v)
		if v < 0.125:
			y -= (1.0 - v * 8.0) * (0.060 + 0.014 * sin(u * 8.4))
			z = -0.045 + ripple * 0.5
		elif v < 0.45834:
			var angle := (v - 0.125) * PI * 3.0
			y += (0.036 - ripple * 0.22) * sin(angle)
			z = -cos(angle) * (0.045 - ripple * 0.5)
		else:
			var hang := (v * 24.0 - 11.0) / 13.0
			y -= hang * (0.293 + 0.021 * sin(u * 4.0 + 0.6) + 0.006 * sin(u * 15.0))
			z = 0.045 + 0.015 * hang * hang + ripple * (0.52 + hang)
			# The lower sides gather inside the two backrest mounts.
			x += 0.006 * sin(u * 8.0 + hang) * hang - (u - 0.5) * 0.046 * smoothstep(0.28, 0.54, hang)
		return Vector3(x, y, z + _contour(x, y))
	var knit := P.m(k, &"knit", WOOL)
	k.sheet(24, 24, drape, back, knit, Vector2(0.35, 0.49), 0.004)
	var yarn: Kit.Buf = k._bufs[knit]
	for j in 25:
		for i in 25:
			var edge := minf(i, 24 - i)
			if edge <= 1 or j < 2 or j > 21:
				yarn.c[j * 25 + i] = Color("966a4e") if j == 22 or edge == 1 else Color("af8766")
	for side: float in [-1.0, 1.0]:
		var sleeve := func(u: float, v: float) -> Vector3:
			var a := u * 2.0 - 1.0
			var x := side * (0.118 + 0.019 * sin(PI * v) - 0.026 * v * v)
			x += a * lerpf(0.045, 0.034, v)
			var y := 0.162 - v * (0.296 + 0.024 * side) + side * a * 0.014 * v + (1.0 - a * a) * 0.004
			var fold := 0.006 * sin(4.5 * a + v * 2.6) + 0.003 * sin(21.0 * v + side)
			var z := 0.071 + 0.014 * v + fold - 0.008 * a * a
			if v < 0.17:
				# Ease out of the same folded shoulder instead of crossing it.
				var shoulder: Vector3 = drape.call((x + 0.003125) / 0.343 + 0.5, 11.0 / 24.0)
				var start := shoulder.z - _contour(x, shoulder.y) + 0.0015
				z = lerpf(start, z, smoothstep(0.0, 0.17, v))
			return Vector3(x, y, z + _contour(x, y))
		var first := yarn.c.size()
		k.sheet(8, 16, sleeve, back, knit, Vector2(0.084, 0.30), 0.005)
		for j in range(14, 17):
			for i in 9:
				yarn.c[first + j * 9 + i] = Color("8b654e") if i % 2 == 0 else Color("a87c5e")
		var cuff := []
		for i in 9: cuff.append(sleeve.call(i / 8.0, 1.0))
		k.tube(cuff, 0.0027, back, P.m(k, &"knit", Color("956446")), false, 0, 5)
		k.tint = WOOL

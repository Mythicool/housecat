extends RefCounted
## The shovelled way to the lawn. Local +x is downhill, +z follows the grain
## of each tread. All hardware, snow and damp marks ride the same slope.

const RAMP_RUN := 1.18
const RAMP_WIDTH := 0.81
const PLANKS := 10


static func make(root: Node3D, garden: Garden) -> void:
	var start := Vector3(Porch.X1 - 0.025, Porch.TREAD + 0.014, Porch.GATE)
	var end := Vector3(Porch.X1 + RAMP_RUN, 0, Porch.GATE)
	end.y = garden.snow_level(end.x, end.z) - 0.015
	var span := start.distance_to(end)
	var basis := Basis(Vector3.BACK, atan2(end.y - start.y, end.x - start.x))
	var mid := Transform3D(basis, (start + end) * 0.5)
	# One continuous plane keeps paws and sled runners clear of the gaps.
	Kit.solid(root, Vector3(span, 0.05, RAMP_WIDTH), mid * Kit.put(0, -0.025, 0), &"wood", null, World.L_WORLD).name = "Ramp"
	var k := Kit.new()
	k.frame = mid
	var wood := Garden.mat(&"oak", Color.WHITE, 0.008)
	wood.set_shader_parameter("fence_oak", true)
	var iron := Garden.mat(&"", Color.WHITE, 0.0)
	var snow := PorchMake.snow()
	for side: float in [-1.0, 1.0]:
		k.tint = Color("675e55")
		k.box(Vector3(span, 0.112, 0.064), Vector3(0, -0.094, side * 0.30), wood, 0.005)
		k.tint = Color("877a6c")
		k.box(Vector3(span, 0.084, 0.045), Vector3(0, -0.003, side * 0.39), wood, 0.005)
		_straps(k, iron, span, side)
		k.tint = Color.WHITE
		_cap(k, snow, span, side)
		_drift(k, snow, span, side)
	var oak: Kit.Buf = k._bufs[wood]
	k.shift = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 8267
	_crust(k, snow, span, rng)
	for i in PLANKS:
		var x := span * ((i + 0.5) / PLANKS - 0.5)
		var tint := Color("99928d").lerp(Color("c5b49d"), 0.5 + 0.45 * sin(i * 8.2))
		k.tint = tint
		var first := oak.uv.size()
		k.box(Vector3(span / PLANKS - 0.005, 0.038, 0.74), Vector3(x, -0.019, 0), wood, 0.0035)
		# Centre a single 15 cm stave of the oak texture on each board.
		var uv := Vector2(fposmod(i * 0.673, 1.6), ((i % 4) + 0.5) * 0.15)
		for j in range(first, oak.uv.size()): oak.uv[j] += uv
		for side: float in [-1.0, 1.0]:
			var nail := Vector3(x + 0.006 * sin(i + side), 0, side * 0.30)
			k.tint = Color("5c4234")
			k.lathe([[0.008, 0], [0.006, 0.0006], [0, 0.0006]], nail, iron, 0, 10)
			k.tint = Color("85766a")
			k.lathe([[0.0057, 0], [0.005, 0.0016], [0, 0.002]], nail, iron, 0, 10)
		# Nearly a handspan between paws. The last impressions on the way
		# up are faint as the boards have soaked most of the meltwater.
		var step := [0, 2, 3, 5, 7, 8].find(i)
		if step < 0: continue
		var foot := 1.0 if step % 2 == 0 else -1.0
		var z := -0.086 + 0.054 * sin(i * 0.52) + foot * 0.029
		var paw := Transform2D(0.12 * foot + 0.19 * cos(i * 0.52), Vector2(0.016 * cos(i * 2.1), z))
		_print(oak, mid * Kit.put(x, 0, 0), uv, paw, tint, foot, 0.22 + 0.032 * i)
		# A little snow still clings to the fur on the first three steps.
		if step >= 3:
			k.tint = Color.WHITE
			for j in 2:
				var q := paw * Vector2(-0.012 + j * 0.026, foot * rng.randf_range(0.029, 0.043))
				_crumb(k, snow, x + q.x, q.y, rng.randf_range(0.0019, 0.0046))
	k.tint = Color.WHITE
	for side: float in [-1.0, 1.0]: _foot(k, snow, garden, end, side)
	k.build(root, "Walkway")


## Galvanised straps bolt the outside curbs to the ends of the treads.
static func _straps(k: Kit, iron: Material, span: float, side: float) -> void:
	for t: float in [0.05, 0.45, 0.85]:
		var x := span * (t - 0.5)
		k.tint = Color("626262")
		k.box(Vector3(0.053, 0.082, 0.004), Vector3(x, -0.003, side * 0.414), iron, 0.001)
		k.box(Vector3(0.053, 0.004, 0.044), Vector3(x, 0.040, side * 0.394), iron, 0.001)
		var head := Kit.put(x, -0.019, side * 0.416, 0, side * 90.0)
		k.tint = Color("483d35")
		k.lathe([[0.013, -0.001], [0.012, 0.001], [0, 0.001]], head, iron, 0, 12)
		k.tint = Color("9f9e92")
		k.lathe([[0.009, 0], [0.009, 0.006], [0.008, 0.007], [0, 0.007]], head, iron, 0, 6)


## Small tongues of packed snow follow a joint partway out from the
## bank. Each side breaks up at different places along the ramp.
static func _crust(k: Kit, snow: Material, span: float, rng: RandomNumberGenerator) -> void:
	k.tint = Color.WHITE
	for side: float in [-1.0, 1.0]:
		for i in range(1, PLANKS):
			if (i + int(side)) % 3 == 0: continue
			var u := i / float(PLANKS)
			var x := span * (u - 0.5)
			var edge := _width(u, side, PorchMake.bumps(Vector3(8.0 * x, side, 1.36)))
			var reach := edge + rng.randf_range(0.016, 0.071)
			var wide := rng.randf_range(0.010, 0.022)
			k.sheet(4, 6, func(s: float, t: float) -> Vector3:
				var a := 2.0 * s - 1.0
				var z := lerpf(0.016, reach, t)
				var ridge := (1.0 - a * a) * (1.0 - t * t)
				var w := wide * (1.0 - 0.6 * t) * (1.0 + 0.19 * sin(26.0 * t + x * 17.0))
				return Vector3(x + a * side * w, 0.009 * ridge - 0.0017, side * (0.373 - z)),
				Kit.HERE, snow)
			for j in 5:
				var across := edge * 0.75 + rng.randf_range(0.0, 0.064)
				var along := x + (-1.0 if j % 2 == 0 else 1.0) * rng.randf_range(0.013, 0.048)
				_crumb(k, snow, along, side * (0.373 - across), rng.randf_range(0.003, 0.011))


## A flat, broken lump, with the entire skirt tucked under the tread.
static func _crumb(k: Kit, snow: Material, x: float, z: float, r: float) -> void:
	k.sheet(4, 4, func(u: float, v: float) -> Vector3:
		var a := 2.0 * u - 1.0
		var b := 2.0 * v - 1.0
		var rise := (1.0 - a * a) * (1.0 - b * b)
		var w := r * (1.0 + 0.19 * sin(69.0 * x + b * 3.2))
		return Vector3(x + w * a * (1.0 - 0.38 * b * b), 0.59 * r * rise - 0.00045,
			z + r * b * (1.25 - 0.48 * a * a)), Kit.HERE, snow)


static func _width(u: float, side: float, n: float) -> float:
	return 0.067 + 0.033 * sin(14.0 * u + side) + 0.035 * u + 0.022 * n


## The top of each curb catches a narrow roll. Its lip curls back under
## the edge, and one scoured patch exposes the timber on each side.
static func _cap(k: Kit, snow: Material, span: float, side: float) -> void:
	var profile := [Vector2(-0.50, -0.22), Vector2(-1.0, 0.09), Vector2(-0.78, 0.77),
		Vector2(0.0, 1.0), Vector2(0.72, 0.86), Vector2(1.0, 0.17), Vector2(0.50, -0.22)]
	k.sheet(32, 6, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * span
		var p: Vector2 = profile[roundi(v * 6.0)]
		var swell := 0.56 * sin(u * 14.0 + side * 1.8) + 0.44 * sin(u * 36.0 + side)
		var width := 0.032 + 0.006 * swell
		var fleck := PorchMake.bumps(Vector3(x * 9.0, side, v * 1.4))
		var rise := 0.033 + 0.011 * swell + 0.011 * fleck
		var gap := absf(u - (0.49 + 0.18 * side))
		var cover := smoothstep(0.031, 0.136, gap) * smoothstep(0.0, 0.062, minf(u, 1.0 - u))
		var y := lerpf(0.031, 0.039 + rise * p.y, cover)
		var packed := lerpf(0.016, width, cover)
		return Vector3(x, y, side * 0.39 + packed * p.x),
		Kit.HERE, snow, Vector2(span, 0.064))


## The two ends meet different heights of lawn. Wind piles powder
## against the end grain and leaves the central boards clear.
static func _foot(k: Kit, snow: Material, garden: Garden, end: Vector3, side: float) -> void:
	k.sheet(10, 6, func(u: float, v: float) -> Vector3:
		var a := 2.0 * u - 1.0
		var b := 2.0 * v - 1.0
		var x := end.x - 0.027 + a * (0.13 - 0.036 * b * b) + 0.015 * b * side
		var z := end.z + 0.39 * side + b * 0.099 + 0.010 * sin(a * 4.0 + side)
		var shoulder := (1.0 - a * a) * (1.0 - b * b)
		var grain := PorchMake.bumps(Vector3(19.0 * x, side, 23.0 * z))
		var h := shoulder * (0.053 + 0.011 * side + 0.014 * grain)
		return Vector3(x, garden.snow_level(x, z) + h - 0.004, z),
		k.frame.affine_inverse(), snow)


## A continuous taper along the inside of each curb. Two uneven scallops
## run out over the boards as the snow deepens at the foot of the slope.
static func _drift(k: Kit, snow: Material, span: float, side: float) -> void:
	k.sheet(36, 6, func(u: float, v: float) -> Vector3:
		var across := v if side < 0.0 else 1.0 - v
		var x := (u - 0.5) * span
		var n := PorchMake.bumps(Vector3(8.0 * x, side, across * 1.7))
		var width := _width(u, side, n)
		var toe := pow(1.0 - across, 1.75)
		var h := (0.039 + 0.014 * n + 0.011 * sin(19.0 * u + side)) * toe
		h = lerpf(0.035, h, smoothstep(0.0, 0.19, across))
		h *= smoothstep(0.0, 0.05, minf(u, 1.0 - u))
		return Vector3(x, h - 0.002, side * (0.373 - across * width)),
		Kit.HERE, snow, Vector2(span, 0.1))


## The damp patches sample exactly the same grain as the oak below.
static func _print(b: Kit.Buf, at: Transform3D, uv: Vector2, paw: Transform2D, tint: Color, foot: float, wet: float) -> void:
	for j in range(-2, 3):
		var pad := j == 0
		var count := 18 if pad else 9
		var p := Vector2(0.011, 0)
		if not pad:
			p = Vector2(-0.017 + j * foot * 0.001, 0.0057 * j) if absi(j) == 1 else Vector2(-0.007, 0.0095 * j)
		var first := b.v.size()
		var rings := 3 if pad else 2
		_wet(b, at, uv, paw * p, tint.darkened(wet * 0.82))
		for i in count:
			var a := TAU * i / count
			var d := Vector2.from_angle(a)
			if pad:
				d.y *= 1.0 + d.x * 0.24
				d.x *= 1.0 + 0.16 * cos(6.0 * a + foot * 0.31) * maxf(d.x, 0.0)
			var ray := d * (Vector2(0.014, 0.018) if pad else Vector2(0.0088, 0.0056))
			# Water spreads furthest along the grain, especially at the
			# back of the pad where the paw pushed off the wood.
			var spread := sin(a * 3.0 + j + wet * 36.0)
			var dark := tint.darkened(wet * (0.89 + 0.11 * spread))
			_wet(b, at, uv, paw * (p + ray * (0.53 + 0.11 * spread)), dark)
			if pad:
				var damp := tint.darkened(wet * (0.37 + 0.12 * spread))
				_wet(b, at, uv, paw * (p + ray * 0.82), damp)
			var edge := paw * (p + ray)
			var bleed := 0.36 * maxf(d.x, 0.0) if pad else 0.035
			edge.y += ray.y * (bleed + 0.07 * spread)
			_wet(b, at, uv, edge, tint)
			var m := first + i * rings + 1
			var n := first + ((i + 1) % count) * rings + 1
			b.tri.append(Vector3(first, m, n))
			for r in range(rings - 1):
				b.tri.append(Vector3(m + r, m + r + 1, n + r + 1))
				b.tri.append(Vector3(m + r, n + r + 1, n + r))


static func _wet(b: Kit.Buf, at: Transform3D, uv: Vector2, q: Vector2, shade: Color) -> void:
	b.v.append(at * Vector3(q.x, 0.00048, q.y))
	b.uv.append(uv + Vector2(q.y, -q.x))
	b.n.append(at.basis.y)
	b.t.append(Vector4(0, 0, 1, 1))
	b.c.append(shade)

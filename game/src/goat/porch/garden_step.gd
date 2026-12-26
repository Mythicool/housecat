extends RefCounted
## The stone steps and the mat under the green door. Joints, the rubber lip
## and the tufts of coir all sit on the three original walking surfaces.


static func make(root: Node3D, garden: Garden) -> void:
	var door: Dictionary = Plan.OPENINGS[&"front"]
	var x := (float(door.from) + float(door.to)) * 0.5
	var brick := ShaderMaterial.new()
	brick.shader = preload("res://shaders/goat/step_brick.gdshader")
	var stone := Garden.mat(&"plaster", Color.WHITE, 0.0, 0.68)
	var snow := PorchMake.snow()
	var k := Kit.new()
	for i in 2:
		var y := -0.006 - 0.18 * i
		var wide := 1.46 + 0.18 * i
		var deep := 1.17 + 0.34 * i
		var mid := Vector3(x, y - 0.105, Porch.Z0 + deep * 0.5)
		_riser(k, brick, mid - Vector3.UP * 0.02, wide, deep, i)
		Kit.solid(root, Vector3(wide, 0.21, deep), mid, &"stone", null, World.L_WORLD)
		_flags(k, stone, mid + Vector3.UP * 0.083, wide + 0.024, deep + 0.012, i)
		for side: float in [-1.0, 1.0]:
			var corner := Vector3(x + side * wide * 0.5, y, Porch.Z0 + deep)
			_bank(k, snow, corner, side, i)
		if i == 1:
			_snow_line(k, snow, garden, x, Porch.Z0 + deep, wide)
	var mat := Vector3(x, 0.001, Porch.Z0 + 0.54)
	_mat(k, mat)
	k.build(root, "Doorstep")
	Kit.solid(root, Vector3(0.91, 0.022, 0.54), mat + Vector3.UP * 0.004, &"carpet")
	var nest := Uses.Nest.new()
	nest.prompt = "Loaf on the doormat"
	nest.spot = Transform3D(Basis(Vector3.UP, PI), mat + Vector3.UP * 0.015)
	nest.put_on(root, mat + Vector3.UP * 0.05, 0.25)


## Unroll each riser from the left return across the front to the right
## return. U counts seven or eight stretchers, V the two visible courses.
## Alpha tells the shader which riser this is. The lower one meets the snow.
static func _riser(k: Kit, brick: Material, mid: Vector3, wide: float, deep: float, step: int) -> void:
	var first := 0
	if k._bufs.has(brick):
		var prior: Kit.Buf = k._bufs[brick]
		first = prior.v.size()
	k.tint.a = float(step)
	k.box(Vector3(wide, 0.17, deep), mid, brick, 0.007)
	k.tint = Color.WHITE
	var buf: Kit.Buf = k._bufs[brick]
	for i in range(first, buf.v.size()):
		var p := buf.v[i] - mid
		var along := p.x + signf(p.x) * (deep * 0.5 - p.z)
		buf.uv[i] = Vector2(along * (7 + step) / wide, (0.085 - p.y) / (0.070 + 0.006 * step))


## Stagger the joints from one course to the next. The dark pointing sits
## a few millimetres below the worn noses of the flags.
static func _flags(k: Kit, stone: Material, mid: Vector3, wide: float, deep: float, step: int) -> void:
	k.tint = Color("56544d")
	k.box(Vector3(wide - 0.012, 0.036, deep - 0.012), mid, stone, 0.002)
	var count := 3 + step
	var span := wide / count
	for j in count:
		var pos := mid + Vector3.RIGHT * (span * (j + 0.5) - wide * 0.5)
		var base := Color("96918a").lerp(Color("aca79e"), 0.5 + 0.45 * sin(j * 4.5 + step))
		# Leave 2 mm at the front for the rolled edge of the stone.
		k.tint = base.darkened(0.14)
		k.box(Vector3(span - 0.004, 0.038, deep - 0.002), pos - Vector3(0, 0.003, 0.001), stone, 0.002)
		k.tint = base
		_flag_face(k, stone, pos, span - 0.004, deep, mid.x, wide, step)
	k.tint = Color.WHITE


## A close row of samples at each edge rounds over the nose. The rest of
## the stone stays within a millimetre of the original walking plane.
static func _flag_axis(t: float, length: float) -> float:
	if t == 0.0: return 0.002 - length * 0.5
	if t == 1.0: return length * 0.5 - 0.002
	return (t - 0.5) * (length - 0.017) / 0.8


static func _flag_face(k: Kit, stone: Material, pos: Vector3, width: float, depth: float, centre: float, wide: float, step: int) -> void:
	var buf: Kit.Buf = k._bufs[stone]
	var first := buf.v.size()
	var front := depth * 0.5
	k.sheet(10, 13, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 13.0)
		var p := Vector3(_flag_axis(u, width), 0.022, front)
		# Turn down the front and bury three sides just inside the box.
		if row > 10:
			p.y = 0.009 if row == 11 else (-0.016 if row == 12 else -0.020)
			if row == 13 or u == 0.0 or u == 1.0:
				p.z -= 0.0025
			return p
		p.z = _flag_axis(row * 0.1, depth)
		# Only the last 34 cm of the bottom course are exposed to the sky.
		if step == 1 and row >= 2 and row <= 9:
			p.z = front - lerpf(0.346, 0.0085, (row - 2) / 7.0)
		var cleft := PorchMake.bumps((pos + p) * 19.0)
		var edge := minf(minf(u, 1.0 - u), mini(row, 10 - row) * 0.1)
		if edge == 0.0: p.y -= 0.009
		elif edge < 0.11: p.y -= 0.0016 + 0.0014 * cleft
		else: p.y += 0.00065 * cleft
		return p, pos, stone)
	# The porous stone holds water against the brick and in the joints.
	# Let the same stains and texture carry down over the projecting lip.
	for i in range(first, buf.v.size()):
		var p := buf.v[i]
		var q := p - pos
		var mineral := PorchMake.bumps(p * 14.0)
		var flow := PorchMake.bumps(Vector3(p.x * 8.0, p.y * 3.0, p.z * 5.0))
		var bank := wide * 0.5 - absf(p.x - centre)
		var wet := 1.0 - smoothstep(0.14, 0.38, bank + 0.12 * flow)
		if step == 1:
			wet = maxf(wet, 1.0 - smoothstep(0.0, 0.11, q.z - front + 0.346 + 0.045 * flow))
		var seam := 1.0 - smoothstep(0.0, 0.065 + 0.026 * flow, width * 0.5 - absf(q.x))
		var lip := 1.0 - smoothstep(0.0, 0.046, front - q.z)
		var stain := maxf(wet, maxf(seam * (0.62 + 0.29 * flow), lip * (0.38 + 0.28 * flow)))
		var shade := k.tint.lerp(Color("565956"), 0.64 * stain)
		buf.c[i] = shade.darkened(0.08 * mineral + 0.065 * flow + 0.07 * seam + 0.055 * lip)
		buf.uv[i] = Vector2(p.x, p.z + maxf(0.0, 0.013 - q.y))


## A soft ridge with two round ends. Roll the snow out flat where it meets
## the stone, including at the two exposed corners of each tread.
static func _bank(k: Kit, snow: Material, corner: Vector3, side: float, step: int) -> void:
	var span := 0.88 + 0.17 * side if step == 0 else 0.35
	var phase := side * 1.9 + step
	k.sheet(12, 30 if step == 0 else 16, func(u: float, v: float) -> Vector3:
		var a := (1.0 - 2.0 * u) * side
		var width := 0.224 + 0.016 * sin(v * 9.0 + phase) + 0.009 * sin(v * 17.0 - phase)
		width += 0.019 * PorchMake.bumps(Vector3(phase, 0.0, v * span * 23.0))
		var x := -side * (0.002 + (a + 1.0) * 0.5 * width)
		var z := (v - 1.0) * span - 0.012
		var cap := maxf(0.0, 1.0 - minf(v, 1.0 - v) * span / 0.156)
		var mound := pow(maxf(0.0, 1.0 - a * a - cap * cap), 1.55)
		var h := 0.062 + 0.009 * sin(v * 13.0 - side) + PorchMake.bumps(Vector3(8 * x, phase, 8 * z)) * 0.019
		return Vector3(x, h * mound * (1.0 - 0.28 * a) - 0.002, z),
		corner, snow, Vector2(0.22, span))
	# A few grains kicked loose in clusters. The lower tread catches
	# more of them. Even the outermost grains fall short of the mat.
	var rng := RandomNumberGenerator.new()
	rng.seed = (261 if side > 0.0 else 853) + step
	for i in 3:
		var z := -0.16 - 0.21 * i + rng.randf_range(-0.04, 0.04)
		var reach := rng.randf_range(0.222, 0.232)
		if step == 1:
			z = -0.076 - 0.084 * i + rng.randf_range(-0.012, 0.012)
			reach += rng.randf_range(0.008, 0.084)
		for j in 4:
			var r := rng.randf_range(0.010, 0.015) if j == 0 else rng.randf_range(0.003, 0.008)
			var scatter := Vector3(-side * (reach + rng.randf_range(-0.018, 0.018)),
				-0.0005, z + rng.randf_range(-0.027, 0.027))
			_slush(k, snow, corner + scatter, r)


## A flattened clump melts into the stone at its ragged edges.
static func _slush(k: Kit, snow: Material, at: Vector3, r: float) -> void:
	k.sheet(4, 3, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z := v * 2.0 - 1.0
		var h := (1.0 - x * x) * (1.0 - z * z)
		var lean := 0.26 * sin(at.z * 110.0 + x * 2.7)
		var crust := 0.53 + 0.16 * sin(at.x * 172.0 + 4.0 * x + 3.0 * z)
		return Vector3(x + lean * z, crust * h - 0.10, (1.24 + lean) * z) * r,
		at, snow, Vector2(2.0, 2.5) * r)


## A thin scalloped line of crust collects against the brick. Both ends
## swell a little, but the middle wears through to the garden snow.
static func _snow_line(k: Kit, snow: Material, garden: Garden, centre: float, front: float, width: float) -> void:
	k.sheet(42, 6, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * (width + 0.048)
		var edge := width * 0.5 - absf(x)
		var corner := 1.0 - smoothstep(0.10, 0.36, edge)
		var ridges := PorchMake.bumps(Vector3(centre + x * 9.0, 1.0, front))
		var grain := PorchMake.bumps(Vector3(x * 26.0, v * 2.3, front))
		var z := front - 0.014 + v * (0.076 + 0.063 * corner + 0.028 * ridges)
		var h := 0.012 + 0.037 * corner + 0.014 * ridges + 0.006 * grain
		h *= smoothstep(-0.012, 0.072, edge) * (1.0 - smoothstep(0.12, 1.0, v))
		var y := garden.snow_level(centre + x, z) + h - 0.003
		return Vector3(centre + x, y, z), Kit.HERE, snow)


static func _mat(k: Kit, mat: Vector3) -> void:
	var rubber := Garden.mat(&"rubber", Color("3b3934"), 0.0)
	var coir := Garden.mat(&"carpet", Color.WHITE, 0.0, 0.82)
	k.frame = Transform3D(Basis.IDENTITY, mat)
	k.slab(Vector3(0.91, 0.014, 0.54), 0.026, Vector3.ZERO, rubber, 0.004)
	var rim := []
	for p: Vector2 in Kit.round_rect(0.888, 0.518, 0.018, 4):
		rim.append(Vector3(p.x, 0.006, p.y))
	rim.append(rim[0])
	k.tube(rim, 0.003, Kit.HERE, rubber, false, 0, 6)
	k.shift = false
	k.tint = Color("dca45e")
	k.slab(Vector3(0.866, 0.011, 0.496), 0.011, Vector3.UP * 0.0095, coir, 0.0025)
	_pile(k, coir, mat)
	k.tint = Color("384b40")
	for side: float in [-1.0, 1.0]:
		for band: Vector2 in [Vector2(0.222, 0.014), Vector2(0.202, 0.005)]:
			var z := side * band.x
			var x := band.x + 0.185
			var r := band.y * 0.5
			_ink(k, coir, 0.0, z - r, z + r, x + r, x + r)
			_ink(k, coir, x * side, -band.x + r, band.x - r, r, r)
		_pine(k, coir, side * 0.292, 0.10, 0.25)
		_pine(k, coir, side * 0.174, 0.11, 0.15)


## The middle has been rubbed darker by wet boots. Keep the same texture
## coordinates across the softer centre and the narrow rim of dry fibres.
static func _pile(k: Kit, coir: Material, mat: Vector3) -> void:
	var buf: Kit.Buf = k._bufs[coir]
	var first := buf.v.size()
	k.sheet(16, 10, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 0.834, 0.01535, (v - 0.5) * 0.468), Kit.HERE, coir)
	for i in range(first, buf.v.size()):
		var q := buf.v[i] - mat
		var uv := Vector2(q.x, q.z)
		var fibre := PorchMake.bumps(Vector3(q.x * 15.0, 0.0, q.z * 6.0))
		var dist := Vector2(q.x - q.z * 0.14, q.z * 1.28).length()
		var wear := 1.0 - smoothstep(0.06, 0.25, dist + 0.038 * fibre)
		buf.c[i] = k.tint.darkened(wear * (0.18 + 0.09 * fibre))
		buf.uv[i] = uv
	# A few loose handfuls of straw curl out over the front binding.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3922
	for i in 40:
		var x := rng.randf_range(-0.412, 0.412)
		for j in 5:
			k.tint = Color("876039").lerp(Color("f2c27b"), rng.randf())
			var root := Vector3(x + 0.002 * j, 0.014, rng.randf_range(0.233, 0.242))
			var bend := root + Vector3(rng.randf_range(-0.004, 0.004), rng.randf_range(0.002, 0.006), 0.006)
			var end := Vector3(bend.x + rng.randf_range(-0.005, 0.005), rng.randf_range(0.010, 0.015), rng.randf_range(0.250, 0.258))
			var w := Vector3.RIGHT * rng.randf_range(0.00055, 0.0011)
			k.quad(root - w, root + w, bend + w, bend - w, coir)
			k.quad(bend - w, bend + w, end + w * 0.3, end - w * 0.3, coir)


static func _pine(k: Kit, coir: Material, x: float, base: float, h: float) -> void:
	for j in 3:
		var z := base - h * (1.0 - j * 0.28)
		_ink(k, coir, x, z, z + 0.28 * h, (0.012 + j * 0.042) * h, (0.145 + j * 0.059) * h)
	_ink(k, coir, x, base - 0.16 * h, base, h * 0.037, h * 0.037)


## Reuse the exact UVs of the pile so that its relief runs through the ink.
static func _ink(k: Kit, coir: Material, x: float, back: float, front: float, a: float, b: float) -> void:
	const Y := 0.0159
	k.quad(Vector3(x - a, Y, back), Vector3(x + a, Y, back),
		Vector3(x + b, Y, front), Vector3(x - b, Y, front), coir, Vector2(x - a, back))

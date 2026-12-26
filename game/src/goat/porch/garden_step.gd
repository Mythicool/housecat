extends RefCounted
## The stone steps and the mat under the green door. Joints, the rubber lip
## and the tufts of coir all sit on the three original walking surfaces.


static func make(root: Node3D, garden: Garden) -> void:
	var door: Dictionary = Plan.OPENINGS[&"front"]
	var x := (float(door.from) + float(door.to)) * 0.5
	var brick := Garden.mat(&"brick", Color("b7aba4"), 0.0, 0.93)
	var stone := Garden.mat(&"plaster", Color.WHITE, 0.0, 0.68)
	var snow := PorchMake.snow()
	var k := Kit.new()
	for i in 2:
		var y := -0.006 - 0.18 * i
		var wide := 1.46 + 0.18 * i
		var deep := 1.17 + 0.34 * i
		var mid := Vector3(x, y - 0.105, Porch.Z0 + deep * 0.5)
		k.box(Vector3(wide, 0.17, deep), mid - Vector3.UP * 0.02, brick, 0.007)
		Kit.solid(root, Vector3(wide, 0.21, deep), mid, &"stone", null, World.L_WORLD)
		_flags(k, stone, mid + Vector3.UP * 0.083, wide + 0.024, deep + 0.012, i)
		for side: float in [-1.0, 1.0]:
			var corner := Vector3(x + side * wide * 0.5, y, Porch.Z0 + deep)
			_bank(k, snow, corner, side, i)
			if i == 1:
				# Powder kicked up against the lowest riser follows the crust.
				var foot := corner + Vector3(-side * 0.14, 0, 0.025)
				foot.y = garden.snow_level(foot.x, foot.z)
				PorchMake.cushion(k, Vector3(0.39 + 0.07 * side, 0.082, 0.19),
					Transform3D(Basis.IDENTITY, foot), snow, 3.5 * side)
	var mat := Vector3(x, 0.001, Porch.Z0 + 0.54)
	_mat(k, mat)
	k.build(root, "Doorstep")
	Kit.solid(root, Vector3(0.91, 0.022, 0.54), mat + Vector3.UP * 0.004, &"carpet")
	var nest := Uses.Nest.new()
	nest.prompt = "Loaf on the doormat"
	nest.spot = Transform3D(Basis(Vector3.UP, PI), mat + Vector3.UP * 0.015)
	nest.put_on(root, mat + Vector3.UP * 0.05, 0.25)


## Stagger the joints from one course to the next. The dark pointing sits
## a few millimetres below the worn noses of the flags.
static func _flags(k: Kit, stone: Material, mid: Vector3, wide: float, deep: float, step: int) -> void:
	k.tint = Color("625f59")
	k.box(Vector3(wide - 0.012, 0.036, deep - 0.012), mid, stone, 0.002)
	var count := 3 + step
	var span := wide / count
	for j in count:
		var pos := mid + Vector3.RIGHT * (span * (j + 0.5) - wide * 0.5)
		k.tint = Color("96918a").lerp(Color("aca79e"), 0.5 + 0.45 * sin(j * 4.5 + step))
		k.box(Vector3(span - 0.004, 0.044, deep), pos, stone, 0.005)
	k.tint = Color.WHITE


## A soft ridge with two round ends. Roll the snow out flat where it meets
## the stone, including at the two exposed corners of each tread.
static func _bank(k: Kit, snow: Material, corner: Vector3, side: float, step: int) -> void:
	var span := 0.88 + 0.17 * side if step == 0 else 0.35
	var phase := side * 1.9 + step
	k.sheet(12, 30 if step == 0 else 16, func(u: float, v: float) -> Vector3:
		var a := (1.0 - 2.0 * u) * side
		var width := 0.224 + 0.016 * sin(v * 9.0 + phase) + 0.009 * sin(v * 17.0 - phase)
		var x := -side * (0.002 + (a + 1.0) * 0.5 * width)
		var z := (v - 1.0) * span - 0.012
		var cap := maxf(0.0, 1.0 - minf(v, 1.0 - v) * span / 0.156)
		var mound := pow(maxf(0.0, 1.0 - a * a - cap * cap), 1.55)
		var h := 0.062 + 0.009 * sin(v * 13.0 - side) + PorchMake.bumps(Vector3(8 * x, phase, 8 * z)) * 0.019
		return Vector3(x, h * mound * (1.0 - 0.28 * a) - 0.002, z),
		corner, snow, Vector2(0.22, span))
	if step == 0:
		# A few loose crumbs break away from the shovelled edge beside the mat.
		var rng := RandomNumberGenerator.new()
		rng.seed = 261 if side > 0.0 else 853
		for i in 3:
			var z := -0.16 - 0.21 * i + rng.randf_range(-0.04, 0.04)
			for _j in 5:
				var r := rng.randf_range(0.003, 0.011)
				var at := corner + Vector3(-side * rng.randf_range(0.212, 0.258), -0.0006, z + rng.randf_range(-0.042, 0.042))
				k.sphere(Vector3(r, r * 0.55, r * 1.24), at, snow, 6)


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


static func _pine(k: Kit, coir: Material, x: float, base: float, h: float) -> void:
	for j in 3:
		var z := base - h * (1.0 - j * 0.28)
		_ink(k, coir, x, z, z + 0.28 * h, (0.012 + j * 0.042) * h, (0.145 + j * 0.059) * h)
	_ink(k, coir, x, base - 0.16 * h, base, h * 0.037, h * 0.037)


## Reuse the exact UVs of the pile so that its relief runs through the ink.
static func _ink(k: Kit, coir: Material, x: float, back: float, front: float, a: float, b: float) -> void:
	const Y := 0.0155
	k.quad(Vector3(x - a, Y, back), Vector3(x + a, Y, back),
		Vector3(x + b, Y, front), Vector3(x - b, Y, front), coir, Vector2(x - a, back))

class_name LivingSofa
extends RefCounted
## The moss green velvet sofa with clawed corners and a knitted blanket, and the old leather armchair. Both look towards -z, `at` is the floor below their middle.
## The solid boxes of the arms have the metadata `scratch` = true. LivingSofa.scratch(body, 0.1) makes the marks on that corner a little worse.

const GREEN := Color(0.51, 0.625, 0.385)
const CORD := Color(1.45, 1.45, 1.45)            ## the cords along the seams: their pile is spread by the bend, so they look paler
const SEAM := Color(0.62, 0.56, 0.52)             ## the cords of the leather chair are darker than its faces
const HIDE := Color(0.53, 0.305, 0.175)
const WIDE := 2.16
const DEEP := 0.94
const ARM := 0.17                ## width of an arm
const ARM_H := 0.60
const FREE := 0.172              ## height below it: a cat fits, a hand does not reach far


## A corner that a cat has scratched. The marks grow until the pile is gone.
static func scratch(body: Node, more: float) -> void:
	if not body.has_meta("claws"): return
	var c: Array = body.get_meta("claws")
	var m: ShaderMaterial = c[0]
	var spots: Array = m.get_shader_parameter("claw")
	spots[c[1]].w = clampf(spots[c[1]].w + more, 0.0, 1.0)
	m.set_shader_parameter("claw", spots)


static func sofa(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("Sofa")
	k.frame = at
	var velvet: ShaderMaterial = Mats.of("velvet", GREEN).duplicate()
	velvet.resource_name = &"velvet"
	var inner := WIDE - ARM * 2.0
	var x := WIDE * 0.5 - ARM * 0.5
	# frame below the seat, and the back
	LivingSoft.block(k, Vector3(inner + 0.02, 0.15, DEEP - 0.10), Vector3(0, FREE + 0.075, 0.03), velvet, {"radius": 0.022, "bulge": Vector3(0.0, 0.0, 0.005), "seed": 3})
	LivingSoft.block(k, Vector3(inner + 0.03, 0.56, 0.15), Kit.put(0, 0.525, 0.375, 0, 7), velvet, {"radius": 0.055, "bulge": Vector3(0.0, 0.012, 0.012), "seed": 4})
	for s: float in [-1.0, 1.0]:
		var arm := LivingSoft.block(k, Vector3(ARM, ARM_H - FREE, DEEP - 0.03), Vector3(s * x, (ARM_H + FREE) * 0.5, 0.0), velvet, {"radius": 0.060, "bulge": Vector3(0.012, 0.012, 0.006), "seed": 8 + int(s),
			"bend": func(p: Vector3, n: Vector3, u: Vector3) -> Vector3:      # the top is worn down a little where elbows and cats lie
				return Vector3(0, -0.010 * maxf(n.y, 0.0) * exp(-pow((p.z + 0.12) / 0.16, 2.0)), 0)})
		k.tint = CORD
		arm.piping(2, -1.0, 0.0040)
		k.tint = Color.WHITE
	# three seat cushions, the middle one is used the most
	var w := inner / 3.0
	for i in 3:
		var deep: float = [0.012, 0.026, 0.020][i]
		var off: float = [-0.05, 0.02, 0.04][i]
		var seat := LivingSoft.block(k, Vector3(w - 0.006, 0.165, 0.69), Kit.put((i - 1) * w, FREE + 0.150 + 0.080, -0.105 + [0.004, -0.006, 0.0][i], [0.4, -0.5, 0.3][i]), velvet,
			{"radius": 0.036, "bulge": Vector3(0.004, 0.022, 0.012), "fold": 0.0035, "seed": 21 + i, "step": 0.04,
			"bend": func(p: Vector3, n: Vector3, u: Vector3) -> Vector3:
				var y := -deep * exp(-(pow((p.x - off) / 0.17, 2.0) + pow((p.z - 0.03) / 0.20, 2.0))) if p.y > 0.0 else 0.0
				return Vector3(0, y, 0)})
		k.tint = CORD
		seat.piping(1, 1.0, 0.0040).piping(1, -1.0, 0.0040)
		k.tint = Color.WHITE
		# back cushions: heavy at the bottom, soft at the top, a dent where heads lean
		var back_at := Kit.put((i - 1) * w + [0.004, 0.0, -0.003][i], FREE + 0.150 + 0.165 + 0.225, 0.225, 0, 13, [0.8, -0.6, -1.2][i])
		var back := LivingSoft.block(k, Vector3(w - 0.010, 0.47, 0.20), back_at, velvet,
			{"radius": 0.050, "bulge": Vector3(0.006, 0.004, 0.040), "fold": 0.0055, "seed": 31 + i, "step": 0.025,
			"bend": func(p: Vector3, n: Vector3, u: Vector3) -> Vector3:
				var slump := 0.5 - 0.5 * u.y
				var top := smoothstep(0.35, 1.0, u.y)
				var z := (0.024 * slump - 0.030 * top) * u.z
				if n.z < 0.0:
					# Two broad pulled tufts on each cushion. The short creases radiate from the buried cord.
					var dx := absf(p.x) - 0.124
					var dy := p.y - 0.012
					var slit := absf(dx) - absf(0.68 * dy + 0.20 * dx)
					z += n.z * n.z * exp(-310.0 * (dx * dx + 0.65 * dy * dy)) * (0.026 + 0.011 * exp(-2000.0 * slit * slit))
				return Vector3(0, -0.022 * top * (1.0 - u.x * u.x) - 0.40 * deep * top, z)})
		for dx: float in [-0.124, 0.124]:
			_button(k, back, back_at, Vector2(dx, 0.012))
		k.tint = CORD
		back.piping(2, -1.0, 0.0040)
		k.tint = Color.WHITE
	# legs of turned walnut with brass feet
	for lx: float in [-1.0, 0.0, 1.0]: for z: float in [-0.36, 0.37]:
		if lx == 0.0 and z < 0.0: continue
		var leg := Vector3(lx * (WIDE * 0.5 - 0.10), 0, z)
		k.lathe([[0, 0], [0.013, 0], [0.016, 0.004], [0.018, 0.031], [0.0195, 0.032], [0.0195, 0.036], [0, 0.036]], leg, "brass", 0.0007)
		k.lathe([[0, 0.030], [0.016, 0.030], [0.017, 0.036], [0.027, 0.135], [0.028, 0.140], [0.026, 0.143], [0.026, 0.148], [0.032, 0.152], [0.032, FREE + 0.005], [0, FREE + 0.005]], leg, "walnut", 0.001)
	# Inset walnut rail supporting the front of the seat. Its bottom stays clear of the cat.
	k.box(Vector3(inner + ARM, 0.025, 0.060), Vector3(0, FREE + 0.010, -0.359), "walnut", 0.004)
	k.box(Vector3(inner - 0.020, 0.0025, 0.003), Vector3(0, FREE + 0.009, -0.389), "brass", 0.0006)
	# dust cloth below. It hangs a little, a cat lying there looks at it
	k.sheet(16, 8, func(u: float, v: float) -> Vector3: return Vector3((0.5 - u) * (inner + ARM), FREE - 0.001 - 0.013 * sin(PI * u) * sin(PI * v), (v - 0.5) * (DEEP - 0.12) + 0.02),
		Kit.HERE, Mats.of("linen", Color(0.13, 0.125, 0.12)), Vector2(inner, DEEP))
	# corners that the cat has worked on: front corners, the right one more
	var spots := [Vector4(-WIDE * 0.5 + 0.02, 0.36, -DEEP * 0.5 + 0.03, 0.72), Vector4(WIDE * 0.5 - 0.02, 0.38, -DEEP * 0.5 + 0.03, 0.95), Vector4(-WIDE * 0.5 + 0.02, 0.36, DEEP * 0.5 - 0.05, 0.25), Vector4(WIDE * 0.5 - 0.02, 0.36, DEEP * 0.5 - 0.05, 0.0)]
	for i in 4:
		var p := at * Vector3(spots[i].x, spots[i].y, spots[i].z)
		_threads(k, spots[i], int(spots[i].w * 34.0), i)
		spots[i] = Vector4(p.x, p.y, p.z, spots[i].w)
	velvet.set_shader_parameter("claw", spots)
	velvet.set_shader_parameter("claw_way", PackedFloat32Array([-1.0, 1.0, 1.0, -1.0]))
	_blanket(k, x)
	k.place(root)
	# solid boxes. The top of the seat lies a little below the cloth, so paws sink in
	var gi := Mats.color("velvet", GREEN)
	Kit.solid(root, Vector3(inner, 0.297, DEEP - 0.12), at * Kit.put(0, FREE + 0.1485, -0.02), &"fabric", gi).set_meta("bounce", 0.95)
	Kit.solid(root, Vector3(inner, 0.50, 0.24), at * Kit.put(0, 0.565, 0.325, 0, 9), &"fabric", gi)
	for s: float in [-1.0, 1.0]:
		var b := Kit.solid(root, Vector3(ARM, ARM_H - FREE, DEEP - 0.03), at * Kit.put(s * x, (ARM_H + FREE) * 0.5, 0), &"fabric", gi)
		b.name = "SofaArm"
		b.set_meta("scratch", true)
		b.set_meta("claws", [velvet, 0 if s < 0.0 else 1])


## Covered upholstery buttons. Anchor each one in the actual pulled surface including its folds.
static func _button(k: LivingKit, back: LivingSoft, at: Transform3D, point: Vector2) -> void:
	if k.known: return  # back.mat was already registered by the block
	var p := back.place(2, -1.0, 0, point.x, 1, point.y)
	k.quiet = true
	k.tint = Color(0.78, 0.76, 0.72)
	k.sphere(Vector3(0.014, 0.014, 0.007), at.translated_local(p + Vector3.FORWARD * 0.005), back.mat, 12)
	k.tint = Color.WHITE
	k.quiet = false


## Loose ends of thread at a scratched corner.
static func _threads(k: LivingKit, spot: Vector4, count: int, id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + id
	var out := Vector3(signf(spot.x) * 0.7, 0, signf(spot.z) * 0.7)
	var mat := Mats.of("cotton", Color(0.66, 0.68, 0.50))
	k.quiet = true
	for i in count:
		var side := rng.randf_range(-1.0, 1.0)
		# the corner is round: start on the arc
		var a := side * 0.75
		var dir := out.normalized().rotated(Vector3.UP, a)
		var base := Vector3(signf(spot.x) * (WIDE * 0.5 - 0.055), spot.y + rng.randf_range(-0.13, 0.12), signf(spot.z) * (DEEP * 0.5 - 0.070)) + dir * 0.052
		var len := rng.randf_range(0.008, 0.030)
		var side_dir := Vector3.UP.cross(dir) * rng.randf_range(-0.7, 0.7)
		var p := base + dir * len * 0.45 + side_dir * len * 0.4 + Vector3.UP * len * rng.randf_range(-0.1, 0.4)
		var q := base + dir * len * 0.6 + side_dir * len * 1.1 - Vector3.UP * len * rng.randf_range(0.3, 1.1)
		k.tint = Color.WHITE.lerp(Color(0.62, 0.72, 0.45), rng.randf())
		k.tube([base - dir * 0.002, p, q], [0.0007, 0.0006, 0.0004], Kit.HERE, mat, true, 0, 3)
	k.tint = Color.WHITE
	k.quiet = false


## A chunky knitted blanket, thrown over the left arm. It hangs outside almost to the floor, with folds and tassels.
static func _blanket(k: LivingKit, x: float) -> void:
	var wool := Mats.of("knit", Color(1.0, 0.975, 0.92), 2.3)
	var plain := Mats.of("cotton", Color(0.90, 0.86, 0.77))
	if k.known:
		k.only(wool)
		k.only(plain)
		return
	var n := FastNoiseLite.new()
	n.seed = 12
	n.frequency = 1.0
	var r := ARM * 0.5 + 0.012
	var top := ARM_H + 0.022
	# f(u, s): u runs along the arm (0 front .. 1 back), s is the way over it in metres, 0 on top, positive = outside
	var cloth := func(u: float, s: float) -> Vector3:
		var skew := 0.145 * s + 0.03 * n.get_noise_2d(u * 1.7, 3.0)
		var a := clampf(s / (r * 1.05), -PI * 0.5, PI * 0.5)
		var down := maxf(absf(s) - r * 1.05 * PI * 0.5, 0.0)
		var hang := smoothstep(0.02, 0.22, down)
		var wave := hang * (0.020 * sin(u * 15.0 + 2.6 * n.get_noise_2d(u * 2.0, 1.0) + s * 2.0) + 0.010 * sin(u * 31.0 + s * 5.0))
		var px := (r + 0.013) * sin(a) + signf(s) * (0.012 * hang + absf(wave) * 0.7 + wave * 0.5)
		var py := top - r * 0.62 * (1.0 - cos(a)) - down + 0.005 * n.get_noise_2d(u * 9.0, s * 9.0)
		# The inside end meets the seat and bunches in the corner.
		if s < 0.0 and down > 0.040:
			var spread := down - 0.040
			px -= spread * smoothstep(0.0, 0.04, spread)
			py += spread - 0.025 * smoothstep(0.0, 0.04, spread) + 0.008 * sin(u * 24.0) * hang
		var narrow := 1.0 - 0.10 * hang
		return Vector3(-x - px, py, -0.02 + (u - 0.5) * 0.52 * narrow + skew + 0.012 * sin(s * 11.0 + u * 5.0) * hang)
	var from := -0.305
	var to := 0.525
	var hem := func(u: float) -> float: return to + 0.052 * (u - 0.5) + 0.025 * n.get_noise_1d(u * 3.0)
	k.sheet(52, 52, func(u: float, v: float) -> Vector3: return cloth.call(u, lerpf(from, hem.call(u), v)), Kit.HERE, wool, Vector2(0.52, to - from), 0.011)
	# Cable stitches stand proud of the stocking stitch. Two strands alternate over and
	# under one another. They use the same cloth coordinates from the seat to the fringe.
	k.quiet = true
	for col: float in [0.10, 0.36, 0.64, 0.90]:
		for side: float in [-1.0, 1.0]:
			var strand := []
			for i in 65:
				var t := i / 64.0
				var angle := t * TAU * 5.0
				var u := col + 0.019 * side * cos(angle)
				var s := lerpf(from + 0.006, hem.call(u) - 0.048, t)
				var a := clampf(s / (r * 1.05), -PI * 0.5, PI * 0.5)
				if s < -0.20: a *= 1.0 - smoothstep(0.20, 0.25, -s)
				var p: Vector3 = cloth.call(u, s)
				strand.append(p + Vector3(-sin(a), cos(a), 0.0) * (0.0035 + 0.0046 * side * sin(angle)))
			k.tube(strand, 0.0055, Kit.HERE, plain, false, 0, 6)
	for d: float in [0.005, 0.030, 0.040]:
		var rib := []
		for i in 53:
			var u := i / 52.0
			rib.append(cloth.call(u, hem.call(u) - d))
		k.tint = Color.WHITE if d < 0.01 else Color(0.81, 0.53, 0.36)
		k.tube(rib, 0.005 if d < 0.01 else 0.0035, Kit.HERE, plain, false, 1, 6)
	k.tint = Color.WHITE
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 17:
		var u := (i + 0.5) / 17.0
		var p: Vector3 = cloth.call(u, hem.call(u)) + Vector3(0.004, 0.004, 0)
		k.sphere(0.0062, p + Vector3(0, -0.008, 0), plain, 8)
		for j in 5:
			var d := Vector3(rng.randf_range(-0.010, 0.010), -rng.randf_range(0.040, 0.056), rng.randf_range(-0.011, 0.011))
			k.tube([p + Vector3(0, -0.006, 0), p + d * 0.5 + Vector3(d.z, 0, d.x) * 0.25, p + d], [0.0022, 0.0021, 0.0015], Kit.HERE, plain, true, 1, 5)
	k.quiet = false


# =====================================================================  armchair
## Diamond buttoning, measured in grid steps of the chair back. The two diagonal folds pinch
## the hide at their crossing, then fade into the unbuttoned lower rail and the rolled edges.
const TUFT_X := 0.09375
const TUFT_Y := 0.1125


static func _chair_back(p: Vector3, n: Vector3, u: Vector3) -> Vector3:
	var arch := u.x * u.x
	var shift := Vector3(0, -0.030 * arch * maxf(u.y, 0.0), -0.055 * arch)
	if n.z >= 0.0: return shift
	var fade := n.z * n.z * (1.0 - smoothstep(0.20, 0.31, absf(p.x)))
	fade *= smoothstep(-0.16, -0.05, p.y) * (1.0 - smoothstep(0.17, 0.25, p.y))
	var x := p.x / TUFT_X
	var y := p.y / TUFT_Y + 0.5
	var a := 1.0 - absf(sin((x + y) * PI * 0.5))
	var b := 1.0 - absf(sin((x - y) * PI * 0.5))
	shift.z += fade * (0.010 * (a * a + b * b) + 0.018 * a * b - 0.011)
	return shift


## Domed brass tacks follow the front of the roll. Using the arm surface keeps the nails
## in contact even where the leather curves around the elbow.
static func _nails(k: LivingKit, arm: LivingSoft, at: Transform3D) -> void:
	var brass := Mats.of("brass")
	k.only(brass)
	if k.known: return
	k.quiet = true
	for side: float in [-1.0, 1.0]:
		for i in 14:
			var y := 0.137 - i * 0.021
			var p := arm.place(2, -1.0, 0, side * 0.033, 1, y)
			k.sphere(Vector3(0.0057, 0.0057, 0.0045), at.translated_local(p), brass, 8)
		for i in 5:
			var a := (i + 1) * PI / 6.0
			var p := arm.place(2, -1.0, 0, 0.033 * cos(a), 1, side * (0.137 + 0.033 * sin(a)))
			k.sphere(Vector3(0.0057, 0.0057, 0.0045), at.translated_local(p), brass, 8)
	k.quiet = false


## A club chair of cognac leather, worn at the edges.
static func armchair(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("Armchair")
	k.frame = at
	var hide_ := Mats.of("leather", HIDE, 0.62)
	var w := 0.84
	var d := 0.86
	var arm := 0.165
	var inner := w - arm * 2.0
	LivingSoft.block(k, Vector3(inner + 0.02, 0.15, d - 0.12), Vector3(0, 0.245, 0.02), hide_, {"radius": 0.02, "bulge": Vector3(0, 0, 0.004), "fold": 0.0015, "seed": 5})
	for s: float in [-1.0, 1.0]:
		# rolled arms that lean outwards and slope down to the front
		var arm_at := Kit.put(s * (w - arm) * 0.5, 0.385, 0.0, 0, 0, -s * 3.0)
		var a := LivingSoft.block(k, Vector3(arm, 0.43, d - 0.04), arm_at, hide_, {"radius": 0.078, "bulge": Vector3(0.010, 0.010, 0.004), "fold": 0.0030, "seed": 7 + int(s), "step": 0.032,
			"bend": func(p: Vector3, n: Vector3, u: Vector3) -> Vector3:
				var roll := smoothstep(0.16, 0.59, u.y)
				var waist := exp(-pow((u.y - 0.08) / 0.24, 2.0))
				var x := s * 0.018 * roll + u.x * (0.011 * roll - 0.014 * waist)
				var y := 0.030 * smoothstep(-0.4, 1.0, u.z) * smoothstep(-0.2, 1.0, u.y)
				y -= 0.012 * maxf(n.y, 0.0) * exp(-pow((p.z + 0.18) / 0.13, 2.0))
				return Vector3(x, y, 0)})
		k.tint = SEAM
		a.piping(2, -1.0, 0.0038).piping(2, 1.0, 0.0038)
		k.tint = Color.WHITE
		_nails(k, a, arm_at)
	# curved back
	var back_at := Kit.put(0, 0.60, 0.335, 0, 12)
	var back := LivingSoft.block(k, Vector3(w - 0.09, 0.60, 0.17), back_at, hide_, {"radius": 0.075, "bulge": Vector3(0.008, 0.014, 0.022), "fold": 0.0045, "seed": 12, "step": 0.019, "bend": _chair_back})
	for row in 3:
		for col in range(-2 + row % 2, 3, 2):
			_button(k, back, back_at, Vector2(col * TUFT_X, (row - 0.5) * TUFT_Y))
	k.tint = SEAM
	back.piping(2, -1.0, 0.0038).piping(2, 1.0, 0.0038)
	k.tint = Color.WHITE
	var seat := LivingSoft.block(k, Vector3(inner - 0.004, 0.16, 0.63), Kit.put(0, 0.40, -0.085, 0.8), hide_, {"radius": 0.042, "bulge": Vector3(0.004, 0.024, 0.011), "fold": 0.0021, "seed": 14, "step": 0.032,
		"bend": func(p: Vector3, _n: Vector3, _u: Vector3) -> Vector3: return Vector3(0, -0.030 * exp(-(pow(p.x / 0.16, 2.0) + pow((p.z - 0.02) / 0.18, 2.0))) if p.y > 0.0 else 0.0, 0)})
	k.tint = SEAM
	seat.piping(1, 1.0, 0.0038).piping(1, -1.0, 0.0038)
	k.tint = Color.WHITE
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var foot := Vector3(c.x * (w * 0.5 - 0.09), 0, c.y * (d * 0.5 - 0.10))
		k.lathe([[0, 0], [0.018, 0], [0.022, 0.005], [0.022, 0.011], [0.018, 0.017], [0.017, 0.027], [0.022, 0.045], [0.032, 0.073], [0.035, 0.089], [0.032, 0.101], [0.025, 0.109], [0.025, 0.117], [0.033, 0.123], [0.033, 0.176], [0, 0.176]], foot, "walnut", 0.001)
		k.lathe([[0.024, 0.109], [0.027, 0.109], [0.027, 0.116], [0.024, 0.116]], foot, "brass", 0.0007)
	# brass nails below the seat
	var brass := Mats.of("brass")
	k.quiet = true
	for i in 27: k.sphere(Vector3(0.0048, 0.0048, 0.0026), Vector3((i - 13) * inner / 27.0, 0.187, 0.02 - (d - 0.12) * 0.5 - 0.003), brass, 8)
	k.place(root)
	var gi := Mats.color("leather", HIDE)
	Kit.solid(root, Vector3(inner, 0.285, d - 0.14), at * Kit.put(0, 0.3175, 0), &"fabric", gi).set_meta("bounce", 0.9)
	Kit.solid(root, Vector3(w - 0.12, 0.60, 0.17), at * Kit.put(0, 0.60, 0.325, 0, 12), &"fabric", gi)
	for s: float in [-1.0, 1.0]: Kit.solid(root, Vector3(arm, 0.42, d - 0.06), at * Kit.put(s * (w - arm) * 0.5, 0.385, 0), &"fabric", gi).set_meta("scratch", true)

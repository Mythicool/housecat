class_name LivingCat
extends RefCounted
## Things that belong to the cat: the cat tree with rope posts, the bed and the basket with toys. `at` is the floor below the middle, fronts look towards -z.
## The posts are in the group "climbable" and have the metadata `scratch`.

const PLUSH := Color(0.70, 0.655, 0.59)
const HOUSE := 0.38                        ## top of the little house, the first step
const MIDDLE := 0.93
const TOP := 1.47


static func tree(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("CatTree")
	k.frame = at
	var plush := Mats.of("carpet", PLUSH)
	var dark := Mats.of("carpet", Color(0.44, 0.40, 0.36))
	LivingSoft.block(k, Vector3(0.50, 0.040, 0.50), Vector3(0, 0.020, 0), plush, {"radius": 0.018, "bulge": Vector3.ZERO, "fold": 0.0015, "step": 0.1})
	# the house: a box of plush with a round door
	var w := 0.36
	var y0 := 0.040
	var y1 := HOUSE - 0.030
	var door := [Vector2(-w * 0.5, y0), Vector2(-0.092, y0)]
	for i in 13: door.append(Vector2(-0.092 * cos(PI * i / 12.0), y0 + 0.125 + 0.092 * sin(PI * i / 12.0)))
	door.append_array([Vector2(0.092, y0), Vector2(w * 0.5, y0), Vector2(w * 0.5, y1), Vector2(-w * 0.5, y1)])
	k.extrude(door, 0.018, Vector3(0, 0, -w * 0.5 + 0.009), plush, 0.005)
	k.box(Vector3(w, y1 - y0, 0.018), Vector3(0, (y0 + y1) * 0.5, w * 0.5 - 0.009), plush, 0.005)
	for s: float in [-1.0, 1.0]: k.box(Vector3(0.018, y1 - y0, w - 0.030), Vector3(s * (w * 0.5 - 0.009), (y0 + y1) * 0.5, 0), plush, 0.005)
	k.box(Vector3(w - 0.04, 0.004, w - 0.04), Vector3(0, y0 + 0.002, 0), dark, 0.0)
	# soft edge around the door, a little chewed
	var rim := [Vector3(0.094, y0, -0.181), Vector3(0.095, 0.082, -0.182), Vector3(0.094, 0.143, -0.181)]
	for i in 17: rim.append(Vector3(0.094 * cos(PI * i / 16.0), y0 + 0.125 + 0.094 * sin(PI * i / 16.0), -w * 0.5 - 0.001))
	rim.append_array([Vector3(-0.094, 0.14, -0.181), Vector3(-0.095, 0.095, -0.180), Vector3(-0.094, y0, -0.181)])
	k.tube(rim, 0.0085, Kit.HERE, dark, true, 1, 8)
	LivingSoft.block(k, Vector3(0.42, 0.030, 0.42), Vector3(0, HOUSE - 0.015, 0), plush, {"radius": 0.014, "bulge": Vector3.ZERO, "fold": 0.0018, "step": 0.1})
	# posts with rope
	var p1 := Vector3(0.115, 0, 0.115)
	var p2 := Vector3(-0.12, 0, 0.11)
	_post(k, root, at, p1 + Vector3.UP * HOUSE, MIDDLE - 0.030 - HOUSE, true, dark)
	_post(k, root, at, p2 + Vector3.UP * HOUSE, TOP - 0.030 - HOUSE, false, dark)
	# middle place: an oval board
	_board(k, Vector3(0.10, MIDDLE - 0.015, 0.02), Vector2(0.38, 0.32), plush)
	# top place: a nest with a soft rim
	_board(k, Vector3(-0.06, TOP - 0.015, 0.02), Vector2(0.44, 0.38), plush)
	var cotton := Mats.of("cotton", Color(0.85, 0.82, 0.76))
	var felt := Mats.of("terry", Color(0.80, 0.30, 0.18))
	if k.known:
		k.only(cotton)
		k.only(felt)
	else:
		_perch(k, plush, cotton)
		_binding(k, rim, dark, cotton, felt)
		# A short, dense pile on the tree. The plain carpet loops read very large at nose height.
		for cloth: Material in [plush, dark]:
			var buf: Kit.Buf = k._bufs[cloth]
			for i in buf.uv.size(): buf.uv[i] *= 1.65
	k.place(root)
	var gi := Mats.color("carpet", PLUSH)
	Kit.solid(root, Vector3(0.50, 0.040, 0.50), at * Kit.put(0, 0.020, 0), &"carpet", gi)
	Kit.solid(root, Vector3(0.42, 0.030, 0.42), at * Kit.put(0, HOUSE - 0.015, 0), &"carpet", gi)
	Kit.solid(root, Vector3(w, y1 - y0, 0.018), at * Kit.put(0, (y0 + y1) * 0.5, w * 0.5 - 0.009), &"carpet")
	for s: float in [-1.0, 1.0]:
		Kit.solid(root, Vector3(0.018, y1 - y0, w), at * Kit.put(s * (w * 0.5 - 0.009), (y0 + y1) * 0.5, 0), &"carpet", gi)
		Kit.solid(root, Vector3(w * 0.5 - 0.092, y1 - y0, 0.018), at * Kit.put(s * (w * 0.25 + 0.046), (y0 + y1) * 0.5, -w * 0.5 + 0.009), &"carpet")
	Kit.solid(root, Vector3(0.34, 0.030, 0.28), at * Kit.put(0.10, MIDDLE - 0.015, 0.02), &"carpet", gi)
	Kit.solid(root, Vector3(0.38, 0.030, 0.33), at * Kit.put(-0.06, TOP - 0.015, 0.02), &"carpet", gi)


## Blanket stitches over the cut edge, corded corner seams and a felt paw appliqué.
static func _binding(k: LivingKit, rim: Array, dark: Material, cotton: Material, felt: Material) -> void:
	k.quiet = true
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.177, 0.177]:
			var p := Vector3(s * 0.177, 0.04, z)
			k.tube([p, p + Vector3.UP * 0.31], 0.005, Kit.HERE, dark, false, 0, 7)
	for i in rim.size() - 1:
		var p: Vector3 = rim[i]
		var q: Vector3 = rim[i + 1]
		var d := (q - p).normalized()
		var out := d.cross(Vector3.BACK)
		var count := maxi(1, roundi(p.distance_to(q) / 0.012))
		for j in count:
			var c := p.lerp(q, (j + 0.5) / count) + Vector3.FORWARD * 0.0084
			k.tube([c - out * 0.005 - d * 0.001 + Vector3.BACK * 0.002, c, c + out * 0.006 + d * 0.001 + Vector3.BACK * 0.002], 0.00085, Kit.HERE, cotton, false, 0, 4)
	var patch := Kit.put(-0.122, 0.272, -0.1805, 0, 0, 14)
	k.sphere(Vector3(0.016, 0.011, 0.0035), patch, felt, 12)
	for s: float in [-1.0, 1.0]:
		k.sphere(Vector3(0.0053, 0.008, 0.0028), patch * Kit.put(s * 0.007, 0.022, 0, 0, 0, -s * 9), felt, 8)
		k.sphere(Vector3(0.005, 0.007, 0.0028), patch * Kit.put(s * 0.020, 0.013, 0, 0, 0, -s * 25), felt, 8)
	# A knotted elastic through a sewn anchor, with a seam around the felt ball.
	var anchor := Vector3(-0.03, MIDDLE - 0.030, -0.10)
	var ball := Vector3(-0.030, MIDDLE - 0.255, -0.10)
	k.sphere(Vector3(0.009, 0.005, 0.009), anchor, dark, 10)
	k.tube([anchor, Vector3(-0.032, MIDDLE - 0.12, -0.102), ball + Vector3.UP * 0.020], 0.0014, Kit.HERE, cotton, true, 0, 4)
	k.sphere(Vector3(0.0036, 0.0048, 0.0036), ball + Vector3.UP * 0.023, cotton, 8)
	k.lathe([[0.0206, -0.0014], [0.0215, 0], [0.0206, 0.0014]], Transform3D(Basis(Vector3.BACK, -0.43), ball), cotton, 0.0, 16)
	k.quiet = false
	k.sphere(0.021, ball, felt, 16)


static func _board(k: LivingKit, at: Vector3, size: Vector2, mat: Material) -> void:
	if k.known: return k.only(mat)
	var o := []
	for i in 40:
		var a := TAU * i / 40.0
		# between an ellipse and a rectangle
		o.append(Vector2(size.x * 0.5 * signf(cos(a)) * pow(absf(cos(a)), 0.62), size.y * 0.5 * signf(sin(a)) * pow(absf(sin(a)), 0.62)))
	k.extrude(o, 0.030, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), at), mat, 0.010)
	var welt := []
	for p: Vector2 in o: welt.append(at + Vector3(p.x, -0.001, -p.y))
	welt.append(welt[0])
	k.quiet = true
	k.tint = Color(0.63, 0.52, 0.44)
	k.tube(welt, 0.0025, Kit.HERE, mat, false, 0, 5)
	k.tint = Color.WHITE
	k.quiet = false


static func _perch(k: LivingKit, plush: Material, cotton: Material) -> void:
	var nest := []
	var widths := []
	var seam := []
	for i in 41:
		var a := lerpf(-0.35, PI + 0.35, i / 40.0)
		var taper := smoothstep(0.0, 7.0, mini(i, 40 - i))
		var r := 0.032 + 0.007 * taper + 0.0016 * sin(a * 5.0) - 0.003 * pow(absf(sin(3.0 * a + 1.0)), 24.0)
		var p := Vector3(-0.06 + cos(a) * 0.20, TOP + r - 0.008, 0.02 + sin(a) * 0.17)
		nest.append(p)
		widths.append(r)
		seam.append(p + Vector3(-cos(a), 0.48, -sin(a) * 1.176).normalized() * r)
	# Cut the round ends separately so the pile doesn't converge on the tips.
	k.tube(nest, widths, Kit.HERE, plush, false, 1, 14)
	for end: int in [0, -1]: k.sphere(widths[end], nest[end], plush, 14)
	k.quiet = true
	k.tube(seam, 0.0021, Kit.HERE, cotton, false, 2, 5)
	# The washable seat sinks to the landing plane in the middle.
	var cushion := func(u: float, v: float) -> Vector3:
		var a := -TAU * u
		var roll := sin(PI * pow(v, 3.0))
		var y := 0.0008 + (0.006 + 0.002 * sin(a * 9.0 + sin(a * 3.0))) * roll - 0.003 * pow(v, 14.0)
		return Vector3(-0.06 + 0.191 * v * cos(a), TOP + y, 0.02 + 0.159 * v * sin(a))
	var cloth: Kit.Buf = k._bufs[cotton]
	var start := cloth.v.size()
	_pad(k, cushion, cotton, 40, 9)
	# A soft depression in the pile inside the rolled edge. Leave the
	# landing surface in place and show the compression in its nap.
	for i in range(start, cloth.v.size()):
		var point := cloth.uv[i] - Vector2(-0.06, 0.02)
		var radius := (point / Vector2(0.191, 0.159)).length()
		var recess := smoothstep(0.77, 1.0, radius) + 0.36 * exp(-pow(radius / 0.44, 2.0))
		cloth.c[i] = Color(0.95, 0.90, 0.81).lerp(Color(0.59, 0.49, 0.41), recess)
		cloth.uv[i] *= 0.36
	k.quiet = false


## A post wound with sisal rope. used: the cat has scratched here for years, the rope is torn at the height of its paws.
static func _post(k: LivingKit, root: Node3D, at: Transform3D, foot: Vector3, high: float, used: bool, dark: Material) -> void:
	var rope := Mats.of("sisal", Color(1.0, 0.92, 0.78))
	var r := 0.040
	if k.known:
		k.only(rope)
	else:
		k.quiet = true
		_winding(k, foot, high, r, rope, used)
		# Turn the ends under carpet cuffs at the mounting plates.
		var cuff := [[0.048, -0.001], [0.049, 0.003], [0.047, 0.005], [0.047, 0.013], [0.048, 0.015], [0.047, 0.017], [0.041, 0.017]]
		k.lathe(cuff, foot, dark, 0.0, 24)
		k.lathe(cuff, Kit.put(foot.x, foot.y + high, foot.z, 0, 180), dark, 0.0, 24)
		k.quiet = false
		k.ghost = true
		k.cylinder(r + 0.004, high, foot, rope, 0.0)
		k.ghost = false
	var b := StaticBody3D.new()
	b.name = "Post"
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	b.transform = at * Kit.put(foot.x, foot.y + high * 0.5, foot.z)
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r + 0.005
	s.height = high
	c.shape = s
	b.add_child(c)
	b.set_meta("surf", &"carpet")
	b.set_meta("scratch", true)
	b.add_to_group("climbable")
	root.add_child(b)


## One continuous helix. Shift the last meridian up by a full turn, so the
## two cut edges coincide. Both open ends are hidden inside the cuffs.
static func _winding(k: LivingKit, foot: Vector3, high: float, r: float, rope: Material, used: bool) -> void:
	var turns := int(high / 0.0088)
	var pitch := high / turns
	var profile := []
	for i in turns:
		profile.append([r + 0.002, i * pitch])
		profile.append([r + 0.006, (i + 0.34) * pitch])
		profile.append([r + 0.006, (i + 0.66) * pitch])
	profile.append([r + 0.002, high])
	var first := (k._bufs[rope] as Kit.Buf).v.size() if k._bufs.has(rope) else 0
	var sides := 24
	k.lathe(profile, foot, rope, 0.0, sides)
	var buf: Kit.Buf = k._bufs[rope]
	var base := k.frame * foot
	for i in range(first, buf.v.size()):
		var index := i - first
		var u := (index % (sides + 1)) / float(sides)
		var height := (buf.v[i] - base).dot(k.frame.basis.y)
		var y := height + (u - 0.5) * pitch
		var pull := sin(2.0 * TAU * u + y * 33.0) + 0.4 * sin(5.0 * TAU * u - y * 69.0)
		var loosen := exp(-pow((y - high * 0.62) / 0.085, 2.0)) if used else 0.0
		buf.v[i] += k.frame.basis.y * (clampf(y + (0.0004 + 0.0012 * loosen) * pull, 0.0, high) - height)
		var crease := index % ((sides + 1) * 3) <= sides
		var dye := Color(0.62, 0.49, 0.39) if crease else Color(1.0, 0.97, 0.92)
		buf.c[i] = dye.lerp(Color(0.72, 0.58, 0.43), 0.09 + 0.06 * pull + 0.13 * loosen)
	if not used: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 70:
		var a := rng.randf_range(-2.6, 0.4)
		var y := clampf(rng.randfn(high * 0.62, high * 0.14), 0.05, high - 0.03)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var long := rng.randf_range(0.012, 0.050)
		var b := foot + Vector3(0, y, 0) + d * r
		k.tint = Color.WHITE * rng.randf_range(0.85, 1.15)
		k.tint.a = 1.0
		var split := b + d * 0.008 + side * long * rng.randf_range(-0.6, 0.6)
		var tip := b + d * (0.007 + long * 0.43) + side * long * rng.randf_range(-1.0, 1.0)
		var drop := Vector3.DOWN * long * rng.randf_range(0.2, 1.0)
		k.tube([b, split, split.lerp(tip, 0.7) + drop * 0.2, tip + drop], [0.0014, 0.0011, 0.0008, 0.00024], Kit.HERE, rope, false, 0, 3)
	k.tint = Color.WHITE


## A round bed like a big soft ring, pressed flat at the entrance.
static func bed(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("CatBed")
	k.frame = at
	var fur := Mats.of("terry", Color(0.66, 0.63, 0.60))
	var knit := Mats.of("knit", Color(0.96, 0.93, 0.87), 1.2)
	if k.known:
		k.only(fur)
		k.only(knit)
	else:
		_bolster(k, fur, knit)
	k.place(root)
	var pad_body := Kit.solid(root, Vector3(0.40, 0.034, 0.37), at * Kit.put(0, 0.017, 0), &"fabric", Color(0.62, 0.60, 0.57))
	pad_body.set_meta("bed", true)
	pad_body.set_meta("bounce", 0.6)
	for i in 8:
		if i == 6: continue
		var a := TAU * i / 8.0
		Kit.solid(root, Vector3(0.10, 0.085, 0.20), at * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.262, 0.0425, sin(a) * 0.245)), &"fabric")


## The fabric is cut from a flat piece. Lay the stitches across the cushion
## instead of shrinking every row down to a point in the middle.
static func _pad(k: LivingKit, shape: Callable, mat: Material, nu: int, nv: int) -> void:
	var first := (k._bufs[mat] as Kit.Buf).v.size() if k._bufs.has(mat) else 0
	k.sheet(nu, nv, shape, Kit.HERE, mat)
	var buf: Kit.Buf = k._bufs[mat]
	var inverse := k.frame.affine_inverse()
	for i in range(first, buf.v.size()):
		var p := inverse * buf.v[i]
		buf.uv[i] = Vector2(p.x, p.z)
		if i <= first + nu: buf.n[i] = k.frame.basis.y
		var t := k.frame.basis.x.slide(buf.n[i]).normalized()
		buf.t[i] = Vector4(t.x, t.y, t.z, 1.0)


static func _bolster(k: LivingKit, fur: Material, knit: Material) -> void:
	var n := FastNoiseLite.new()
	n.frequency = 1.0
	n.seed = 3
	var ring := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var b := TAU * v
		var door := exp(-pow(wrapf(a - PI * 1.5, -PI, PI) / 0.55, 2.0))      # -z is the entrance
		var fat := (0.070 - 0.026 * door) * (1.0 + 0.09 * n.get_noise_2d(cos(a) * 5.0, sin(a) * 5.0))
		# The cover gathers on the inside curve and draws in at the piping.
		var tuck := pow(absf(sin(4.0 * a + 0.52 * sin(3.0 * a) + 0.36 * cos(b))), 22.0)
		var fold := tuck * smoothstep(-0.1, 0.65, sin(b) - 0.6 * cos(b))
		var radius := fat * (1.0 - 0.145 * fold - 0.046 * pow(maxf(0.0, cos(b)), 62.0))
		var rr := 0.250 + 0.010 * n.get_noise_2d(cos(a) * 2.0 + 9.0, sin(a) * 2.0) + cos(b) * radius
		return Vector3(cos(a) * rr, maxf(fat * 0.92 + sin(b) * radius * 0.95, 0.001), sin(a) * rr * 0.93)
	var count := 80
	k.sheet(count, 20, ring, Kit.HERE, fur, Vector2(1.57, 0.44))
	var buf: Kit.Buf = k._bufs[fur]
	var welt := []
	for j in 21:
		# A darker bottom panel, joined under the welt on the outside.
		var dye := Color.WHITE.lerp(Color(0.67, 0.56, 0.51), smoothstep(10.0, 12.0, j))
		for i in count + 1:
			buf.c[j * (count + 1) + i] = dye
			if j == 0: welt.append(ring.call(i / float(count), 0.0))
	# A slept-in hollow between four pulled stitches, with a little extra
	# stuffing at the back where the pad meets the rolled edge.
	var pad := func(u: float, v: float) -> Vector3:
		var a := -TAU * u
		var x := cos(a) * v * 0.225
		var z := sin(a) * v * 0.209
		var dent := Vector2(x + 0.024, z - 0.017).length_squared()
		var stitch := Vector2(absf(x + z * 0.07) - 0.087, absf(z) - 0.066).length_squared()
		var h := 0.041 + 0.011 * pow(v, 3.0) - 0.013 * exp(-dent * 110.0) - 0.014 * exp(-stitch * 2400.0)
		h += 0.006 * n.get_noise_2d(x * 22.0, z * 22.0) + 0.004 * sin(a * 11.0 + v * 5.0) * v * v
		return Vector3(x, h, z)
	_pad(k, pad, knit, 56, 16)
	k.quiet = true
	k.tint = Color(0.85, 0.67, 0.52)
	k.tube(welt, 0.0034, Kit.HERE, knit, false, 0, 6)
	# A folded rust-coloured tab caught in the seam. It follows the same
	# section as the cover so the corners sit against the cloth.
	var label := func(u: float, v: float) -> Vector3:
		var t := 0.626 + u * 0.019
		var p: Vector3 = ring.call(t, 0.917 + v * 0.082)
		return p + Vector3(cos(TAU * t), 0, sin(TAU * t)) * (0.002 + 0.0015 * sin(PI * v))
	k.tint = Color(0.62, 0.31, 0.18)
	k.sheet(4, 5, label, Kit.HERE, knit, Vector2(0.036, 0.032), 0.0015)
	k.tint = Color.WHITE
	for i in 5:
		var p: Vector3 = label.call((i + 0.5) / 5.0, 0.15)
		var side := Vector3(0.0018, 0, -0.00155)
		k.tube([p - side, p + side], 0.00075, Kit.HERE, knit, false, 0, 4)
	k.quiet = false


## A low basket for the toys. The toys themselves are loose things.
static func basket(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("ToyBasket")
	k.frame = at
	var rope := Mats.of("sisal", Color(1.0, 0.95, 0.86), 1.4)
	var leather := Mats.of("leather", Color(0.55, 0.33, 0.20))
	if k.known:
		k.only(rope)
		k.only(leather)
	else:
		_coils(k, rope)
		for s: float in [-1.0, 1.0]: _strap(k, s, leather, rope)
	k.place(root)
	Kit.solid(root, Vector3(0.24, 0.012, 0.24), at * Kit.put(0, 0.006, 0), &"wood")
	for i in 8:
		var a := TAU * i / 8.0
		Kit.solid(root, Vector3(0.012, 0.16, 0.125), at * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.153, 0.082, sin(a) * 0.153)), &"wood")


## The last coil is rolled over the edge. One continuous profile goes from
## the underside up over the lip and back down to the floor under the toys.
static func _coils(k: LivingKit, rope: Material) -> void:
	var profile := [[0, 0], [0.124, 0]]
	for i in 11:
		for offset: float in [-0.5, -0.18, 0.18]:
			var r := 0.138 + 0.030 * sin(PI * (i + offset) * 0.9 / 13.0)
			profile.append([r + (-0.0017 if offset < -0.4 else 0.0029), 0.007 + (i + offset) * 0.0135])
	profile.append_array([[0.1585, 0.14875], [0.162, 0.152], [0.161, 0.158], [0.158, 0.1645],
		[0.155, 0.168], [0.151, 0.170], [0.147, 0.169], [0.143, 0.166], [0.143, 0.161],
		[0.146, 0.154], [0.150, 0.14875]])
	for i in range(10, 0, -1):
		for offset: float in [0.0, -0.5]:
			var r := 0.138 + 0.030 * sin(PI * (i + offset) * 0.9 / 13.0)
			profile.append([r - (0.0124 if offset == 0.0 else 0.0097), 0.007 + (i + offset) * 0.0135])
	profile.append_array([[0.120, 0.012], [0.0, 0.012]])
	k.lathe(profile, Kit.HERE, rope, 0, 36)
	# Pressed-in seams and small changes of tension from one turn to the next.
	var buf: Kit.Buf = k._bufs[rope]
	var inverse := k.frame.affine_inverse()
	for i in buf.v.size():
		var p := inverse * buf.v[i]
		var y := p.y
		if y <= 0.012: continue
		var a := atan2(p.z, p.x)
		var rise := smoothstep(0.012, 0.045, y)
		var ripple := sin(3.0 * a + y * 17.0) + 0.58 * sin(7.0 * a - y * 28.0)
		p.y += rise * 0.0011 * ripple * (1.0 - 0.7 * smoothstep(0.146, 0.170, y))
		p += Vector3(p.x, 0, p.z) * (rise * 0.006 * sin(5.0 * a - y * 16.0))
		buf.v[i] = k.frame * p
		var crease := 1.0 - smoothstep(0.05, 0.72, absf(cos(PI * (y - 0.007) / 0.0135)))
		var lay := Color.WHITE.lerp(Color(0.69, 0.56, 0.43), crease)
		if y > 0.149: lay = Color(0.96, 0.89, 0.77)
		elif y < 0.029: lay *= Color(0.86, 0.73, 0.60)
		buf.c[i] = lay.lerp(Color(0.84, 0.74, 0.65), 0.08 + 0.05 * ripple)


## Flat leather bends round the handhold. The ends follow the curve of the
## basket, so both edges of the strap lie against the plaited wall.
static func _strap(k: LivingKit, s: float, leather: Material, rope: Material) -> void:
	var path: Array[Vector3] = [
		Vector3(0.164, 0.126, -0.041), Vector3(0.158, 0.150, -0.041), Vector3(0.162, 0.166, -0.040),
		Vector3(0.168, 0.176, -0.035), Vector3(0.174, 0.182, -0.026), Vector3(0.176, 0.184, -0.014),
		Vector3(0.176, 0.184, 0.014), Vector3(0.174, 0.182, 0.026), Vector3(0.168, 0.176, 0.035),
		Vector3(0.162, 0.166, 0.040), Vector3(0.158, 0.150, 0.041), Vector3(0.164, 0.126, 0.041)]
	var section: Array[Vector2] = [Vector2(8, -1.3), Vector2(8, 1.3), Vector2(6.8, 2.3), Vector2(-6.8, 2.3),
		Vector2(-8, 1.3), Vector2(-8, -1.3), Vector2(-6.8, -2.3), Vector2(6.8, -2.3)]
	# Unroll the leather in metres, leaving its texture seam on the back bevel.
	section.append(section[0])
	var stride := section.size()
	var across := PackedFloat32Array([0.0])
	for i in range(1, stride):
		across.append(across[-1] + section[i].distance_to(section[i - 1]) * 0.001)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var run := 0.0
	var mirror := Vector3(s, 1, 1)
	for j in path.size():
		var p := path[j] * mirror
		if j > 0: run += path[j].distance_to(path[j - 1])
		var d := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized() * mirror
		var side := d.cross(Vector3(s, 0, p.z * 5.8)).normalized()
		var face := side.cross(d)
		var grain := k.frame.basis * d
		for i in stride:
			var q: Vector2 = section[i]
			var norm := Vector2(1, 0.16) if absf(q.x) == 8 else Vector2(0.16, 1)
			v.append(p + (side * q.x + face * q.y) * 0.001)
			n.append((side * norm.x * signf(q.x) + face * norm.y * signf(q.y)).normalized())
			t.append(Vector4(grain.x, grain.y, grain.z, -1))
			uv.append(Vector2(run, across[i]))
			if j == 0 or i == 0: continue
			var a := (j - 1) * stride + i - 1
			var b := a + 1
			tri.append(Vector3(a, b, b + stride))
			tri.append(Vector3(a, b + stride, a + stride))
	var last := v.size() - stride
	for i in range(1, 7):
		tri.append(Vector3(0, i + 1, i))
		tri.append(Vector3(last, last + i, last + i + 1))
	k.raw(leather, k.frame, v, n, t, uv, tri)
	# Short running stitches sit on the broad face, just inside the cut edge.
	k.quiet = true
	k.tint = Color(0.90, 0.73, 0.52)
	for j: int in [0, 4, 5, 6, 10]:
		var a := j * stride + 2
		var b := a + stride
		var count := 2 if j == 4 or j == 6 else 4
		var half_width := (v[a + 1] - v[a]).lerp(v[b + 1] - v[b], 0.5) * 0.04
		for f: float in [0.13, 0.87]:
			var start := v[a].lerp(v[a + 1], f) + n[a].lerp(n[a + 1], f) * 0.0004
			var end := v[b].lerp(v[b + 1], f) + n[b].lerp(n[b + 1], f) * 0.0004
			for i in count:
				var lo := start.lerp(end, (i + 0.18) / count)
				var hi := start.lerp(end, (i + 0.82) / count)
				k.quad(lo - half_width, lo + half_width, hi + half_width, hi - half_width, rope)
	k.tint = Color.WHITE
	k.quiet = false

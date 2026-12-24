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
	var rim := []
	for i in 17: rim.append(Vector3(0.094 * cos(PI * i / 16.0), y0 + 0.125 + 0.094 * sin(PI * i / 16.0), -w * 0.5 - 0.001))
	rim = [Vector3(0.094, y0, -w * 0.5 - 0.001)] + rim + [Vector3(-0.094, y0, -w * 0.5 - 0.001)]
	k.tube(rim, 0.0085, Kit.HERE, dark, true, 1, 8)
	LivingSoft.block(k, Vector3(0.42, 0.030, 0.42), Vector3(0, HOUSE - 0.015, 0), plush, {"radius": 0.014, "bulge": Vector3.ZERO, "fold": 0.0018, "step": 0.1})
	# posts with rope
	var p1 := Vector3(0.115, 0, 0.115)
	var p2 := Vector3(-0.12, 0, 0.11)
	_post(k, root, at, p1 + Vector3.UP * HOUSE, MIDDLE - 0.030 - HOUSE, true)
	_post(k, root, at, p2 + Vector3.UP * HOUSE, TOP - 0.030 - HOUSE, false)
	# middle place: an oval board
	_board(k, Vector3(0.10, MIDDLE - 0.015, 0.02), Vector2(0.38, 0.32), plush)
	# top place: a nest with a soft rim, on a second short post for the look of it
	_board(k, Vector3(-0.06, TOP - 0.015, 0.02), Vector2(0.44, 0.38), plush)
	var nest := []
	for i in 41:
		var a := lerpf(-0.35, PI + 0.35, i / 40.0) + PI * 0.0
		nest.append(Vector3(-0.06 + cos(a) * 0.20, TOP + 0.030 + 0.004 * sin(i * 1.7), 0.02 + sin(a) * 0.17))
	k.tube(nest, 0.040, Kit.HERE, plush, false, 2, 14)
	# a felt ball on an elastic string under the middle place
	k.tube([Vector3(-0.03, MIDDLE - 0.03, -0.10), Vector3(-0.032, MIDDLE - 0.12, -0.102), Vector3(-0.030, MIDDLE - 0.235, -0.10)], 0.0014, Kit.HERE, Mats.of("cotton", Color(0.85, 0.82, 0.76)), true, 0, 4)
	k.sphere(0.021, Vector3(-0.030, MIDDLE - 0.255, -0.10), Mats.of("terry", Color(0.80, 0.30, 0.18)), 14)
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


static func _board(k: Kit, at: Vector3, size: Vector2, mat: Material) -> void:
	var o := []
	for i in 40:
		var a := TAU * i / 40.0
		# between an ellipse and a rectangle
		o.append(Vector2(size.x * 0.5 * signf(cos(a)) * pow(absf(cos(a)), 0.62), size.y * 0.5 * signf(sin(a)) * pow(absf(sin(a)), 0.62)))
	k.extrude(o, 0.030, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), at), mat, 0.010)


## A post wound with sisal rope. used: the cat has scratched here for years, the rope is torn at the height of its paws.
static func _post(k: LivingKit, root: Node3D, at: Transform3D, foot: Vector3, high: float, used: bool) -> void:
	var rope := Mats.of("sisal", Color(1.0, 0.92, 0.78))
	var r := 0.040
	var pitch := 0.0088
	var p := [[r, 0.0]]
	var turns := int(high / pitch)
	for i in turns:
		var y := (i + 0.5) * high / turns
		for q: Vector2 in [Vector2(0.0022, -0.42), Vector2(0.0060, -0.16), Vector2(0.0060, 0.16), Vector2(0.0022, 0.42)]: p.append([r + q.x, y + q.y * pitch])
	p.append([r, high])
	k.quiet = true
	k.lathe(p, foot, rope, 0.0, 26)
	if used:
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		for i in 70:
			var a := rng.randf_range(-2.6, 0.4)
			var y := clampf(rng.randfn(high * 0.62, high * 0.14), 0.05, high - 0.03)
			var d := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-d.z, 0, d.x)
			var long := rng.randf_range(0.012, 0.050)
			var b := foot + Vector3(0, y, 0) + d * (r + 0.004)
			k.tint = Color.WHITE * rng.randf_range(0.85, 1.15)
			k.tint.a = 1.0
			k.tube([b, b + d * long * 0.5 + side * long * rng.randf_range(-0.6, 0.6), b + d * long * 0.7 + side * long * rng.randf_range(-1.0, 1.0) - Vector3(0, long * rng.randf_range(0.2, 1.0), 0)], [0.0012, 0.0009, 0.0005], Kit.HERE, rope, true, 0, 3)
		k.tint = Color.WHITE
	k.quiet = false
	k.ghost = true
	k.cylinder(r + 0.004, high, foot + Vector3(0, high * 0.5, 0), rope, 0.0)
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


## A round bed like a big soft ring, pressed flat at the entrance.
static func bed(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("CatBed")
	k.frame = at
	var n := FastNoiseLite.new()
	n.frequency = 1.0
	n.seed = 3
	var fur := Mats.of("terry", Color(0.66, 0.63, 0.60))
	var ring := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var b := TAU * v
		var door := exp(-pow(wrapf(a - PI * 1.5, -PI, PI) / 0.55, 2.0))      # -z is the entrance
		var fat := (0.070 - 0.026 * door) * (1.0 + 0.10 * n.get_noise_2d(cos(a) * 5.0, sin(a) * 5.0) + 0.05 * sin(a * 14.0) * maxf(sin(b), 0.0))
		var rr := 0.250 + 0.010 * n.get_noise_2d(cos(a) * 2.0 + 9.0, sin(a) * 2.0) + cos(b) * fat
		return Vector3(cos(a) * rr, maxf(fat * 0.92 + sin(b) * fat * 0.95, 0.002), sin(a) * rr * 0.93)
	k.sheet(64, 18, ring, Kit.HERE, fur, Vector2(1.57, 0.44))
	var pad := func(u: float, v: float) -> Vector3:
		var a := -TAU * u
		var q := v * 0.225
		return Vector3(cos(a) * q, 0.038 + 0.014 * pow(v, 3.0) - 0.010 * exp(-v * v * 5.0) + 0.006 * n.get_noise_2d(cos(a) * q * 22.0, sin(a) * q * 22.0), sin(a) * q * 0.93)
	k.sheet(40, 9, pad, Kit.HERE, Mats.of("knit", Color(0.96, 0.93, 0.87), 1.2), Vector2(1.1, 0.2))
	k.place(root)
	var pad_body := Kit.solid(root, Vector3(0.40, 0.034, 0.37), at * Kit.put(0, 0.017, 0), &"fabric", Color(0.62, 0.60, 0.57))
	pad_body.set_meta("bed", true)
	pad_body.set_meta("bounce", 0.6)
	for i in 8:
		if i == 6: continue
		var a := TAU * i / 8.0
		Kit.solid(root, Vector3(0.10, 0.085, 0.20), at * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.262, 0.0425, sin(a) * 0.245)), &"fabric")


## A low basket for the toys. The toys themselves are loose things.
static func basket(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("ToyBasket")
	k.frame = at
	var rope := Mats.of("sisal", Color(1.0, 0.95, 0.86), 1.4)
	# coiled rope: rings that grow
	var outer := [[0.0, 0.0], [0.125, 0.0]]
	var inner := [[0.0, 0.012]]
	for i in 12:
		var y := 0.007 + i * 0.0135
		var r := 0.138 + 0.030 * sin(PI * minf(i / 13.0, 1.0) * 0.9)
		for q: Vector2 in [Vector2(-0.0012, -0.42), Vector2(0.0030, 0.0), Vector2(-0.0012, 0.42)]: outer.append([r + q.x, y + q.y * 0.0135])
		if i > 0: inner.push_front([r - 0.013, y])
	inner.append([0.0, 0.012])
	outer.append([0.152, 0.170])
	outer.append([0.142, 0.170])
	inner.reverse()
	k.lathe(outer, Kit.HERE, rope, 0.0, 44)
	var ins := []
	for i in 12: ins.append([0.138 + 0.030 * sin(PI * minf((11 - i) / 13.0, 1.0) * 0.9) - 0.012, 0.166 - i * 0.0135])
	ins.append([0.12, 0.012])
	ins.append([0.0, 0.012])
	k.lathe(ins, Kit.HERE, rope, 0.0, 44)
	for s: float in [-1.0, 1.0]: k.tube([Vector3(s * 0.150, 0.150, -0.040), Vector3(s * 0.175, 0.185, -0.028), Vector3(s * 0.175, 0.185, 0.028), Vector3(s * 0.150, 0.150, 0.040)], 0.0062, Kit.HERE, Mats.of("leather", Color(0.55, 0.33, 0.20)), true, 0, 7)
	k.place(root)
	Kit.solid(root, Vector3(0.24, 0.012, 0.24), at * Kit.put(0, 0.006, 0), &"wood")
	for i in 8:
		var a := TAU * i / 8.0
		Kit.solid(root, Vector3(0.012, 0.16, 0.125), at * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.153, 0.082, sin(a) * 0.153)), &"wood")

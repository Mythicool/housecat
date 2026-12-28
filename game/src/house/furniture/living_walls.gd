class_name LivingWalls
extends RefCounted
## What hangs on the walls or is built into them: pictures, clock, curtain rods, a shelf, the window seat.

static var _paint: ShaderMaterial


## A picture. at: middle of its back on the wall, it looks towards -z. art: number of the picture in living_picture.gdshader. size: of the painted part. mount: white paper around it.
static func picture(k: Kit, at: Transform3D, art: int, size: Vector2, frame: Variant, mount := 0.0, wide := 0.022) -> void:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://shaders/house/living_picture.gdshader")
	var old := k.frame
	k.frame = old * at
	var s := size * 0.5
	var o := s + Vector2(mount, mount)
	k.tint = Color8(art * 8, roundi(size.x * 100.0), roundi(size.y * 100.0))
	k.quad(Vector3(s.x, s.y, -0.0085), Vector3(-s.x, s.y, -0.0085), Vector3(-s.x, -s.y, -0.0085), Vector3(s.x, -s.y, -0.0085), _paint)
	k.tint = Color.WHITE
	var paper := Mats.of("paper", Color(0.98, 0.97, 0.94))
	var gold := Mats.of("brass", Color(0.86, 0.80, 0.68))
	k.box(Vector3(o.x * 2.0 + 0.01, o.y * 2.0 + 0.01, 0.008), Vector3(0, 0, -0.00425), paper, 0)
	# A clockwise path puts the moulding outside the mount when the art faces -Z.
	var ring := [Vector3(-o.x, o.y, 0), Vector3(o.x, o.y, 0), Vector3(o.x, -o.y, 0), Vector3(-o.x, -o.y, 0)]
	if mount > 0.0:
		# A hand-cut mat with a hairline rule and a bevel down to the print.
		var cut := 0.0026 - mount
		k.trim([[0.001, 0.0108], [cut, 0.0108]], ring, Vector3.FORWARD, paper, true, 0)
		k.tint = Color("cfc2ad")
		k.trim([[cut, 0.0108], [-mount, 0.0085]], ring, Vector3.FORWARD, paper, true, 0)
		k.tint = Color("927861") if art == 4 else Color("817b65")
		k.trim([[cut + 0.007, 0.01105], [cut + 0.0062, 0.01105]], ring, Vector3.FORWARD, paper, true, 0)
		k.tint = Color.WHITE
		_cord(k, o, wide, at, gold)
	if art == 2:
		# Gilded hollow with two beads. The stamped leaves sit on a raised boss.
		k.trim([[wide, 0.0], [wide, 0.020], [0.031, 0.024], [0.028, 0.024], [0.025, 0.018],
			[0.021, 0.015], [0.015, 0.014], [0.009, 0.016], [0.007, 0.020], [0.004, 0.020],
			[0.002, 0.016], [0.0, 0.011], [0.0, 0.008]], ring, Vector3.FORWARD, frame, true, 0.0009)
		k.tint = Color("866747")
		k.trim([[0.021, 0.0153], [0.013, 0.0152]], ring, Vector3.FORWARD, frame, true, 0)
		k.tint = Color.WHITE
		for corner: Vector3 in ring: _rosette(k, corner, gold)
	else:
		# Ovolo on the outside, a narrow gilded fillet on the inside. The dark
		# line marking the mitre follows the profile over the face of each rail.
		var profile := [Vector2(wide, 0), Vector2(wide, 0.018), Vector2(wide - 0.001, 0.020),
			Vector2(wide - 0.003, 0.021), Vector2(wide * 0.45, 0.021), Vector2(0.004, 0.0185),
			Vector2(0.003, 0.015), Vector2(0, 0.014), Vector2(0, 0.008)]
		k.trim(profile, ring, Vector3.FORWARD, frame, true, 0)
		k.tint = Color("705b4e")
		for corner: Vector3 in ring:
			var radial := corner.sign()
			var half := Vector3(-radial.y, radial.x, 0) * 0.0003
			for i in range(2, 7):
				var a: Vector2 = profile[i]
				var b: Vector2 = profile[i - 1]
				var p := corner + radial * a.x + Vector3.FORWARD * (a.y + 0.0002)
				var q := corner + radial * b.x + Vector3.FORWARD * (b.y + 0.0002)
				k.quad(p - half, q - half, q + half, p + half, frame)
		k.tint = Color.WHITE
		k.trim([[0.003, 0.0149], [0.0025, 0.0158], [0.001, 0.0158], [0, 0.0138]],
			ring, Vector3.FORWARD, gold, true, 0)
	k.frame = old


static func _cord(k: Kit, o: Vector2, wide: float, at: Transform3D, gold: Material) -> void:
	# With the frame askew, the tack stays directly above its centre of mass.
	var y := o.y + wide + 0.042
	var x := y * at.basis.x.y / at.basis.y.y
	var black := Mats.of("black_metal")
	k.tube([Vector3(-o.x * 0.62, o.y + wide - 0.006, -0.004), Vector3(x - 0.002, y + 0.0028, -0.006),
		Vector3(x + 0.002, y + 0.0028, -0.006), Vector3(o.x * 0.62, o.y + wide - 0.006, -0.004)],
		0.00085, Kit.HERE, black, false, 0, 6)
	k.lathe([[0.0022, 0], [0.0022, 0.007], [0.0055, 0.0075], [0.0054, 0.009],
		[0.004, 0.0105], [0, 0.011]], Kit.put(x, y, 0, 0, -90), gold, 0, 12)


static func _rosette(k: Kit, corner: Vector3, gold: Material) -> void:
	var c := corner + corner.sign() * 0.017
	k.lathe([[0.010, 0.013], [0.011, 0.0180], [0.009, 0.019], [0.0036, 0.019],
		[0.0036, 0.022], [0.0021, 0.023], [0, 0.0235]], Kit.put(c.x, c.y, 0, 0, -90), gold, 0, 12)
	for i in 8:
		var a := TAU * i / 8.0
		var radial := Vector3(cos(a), sin(a), 0)
		var across := Vector3(-radial.y, radial.x, 0)
		k.sheet(2, 2, func(u: float, v: float) -> Vector3:
			var ridge := 1.0 - absf(u * 2.0 - 1.0)
			var p := c + radial * (0.003 + 0.0075 * u) + across * ((v - 0.5) * (0.001 + ridge * 0.004))
			return p + Vector3.FORWARD * (0.0187 + ridge * (0.0009 + 0.0026 * (1.0 - absf(v * 2.0 - 1.0)))),
			Kit.HERE, gold, Vector2(0.0075, 0.005))


## Black iron brackets and a thick oak board. at: middle of the back edge at the wall, y is the top of the board.
static func shelf(root: Node3D, at: Transform3D, size: Vector3) -> void:
	var k := LivingKit.start("WallShelf")
	k.frame = at
	var oak := Mats.of("oak", Color(0.80, 0.70, 0.60))
	var iron := Mats.of("black_metal")
	var brass := Mats.of("brass")
	var h := size.y
	var d := size.z
	# The landing stays full depth. Only the lower front edge is rebated.
	k.ghost = true
	k.box(size, Vector3(0, -h * 0.5, -d * 0.5), oak, 0)
	k.ghost = false
	k.quiet = true
	var path: Array[Vector3] = [Vector3(size.x * 0.5, 0, 0), Vector3(-size.x * 0.5, 0, 0)]
	k.trim([[0, -h], [d - 0.007, -h], [d - 0.003, -h + 0.002], [d - 0.002, -h + 0.005],
		[d - 0.003, -h + 0.008], [d - 0.003, -h + 0.010], [d, -h + 0.012], [d, -0.003],
		[d - 0.001, -0.001], [d - 0.003, 0], [0, 0]], path, Vector3.UP, oak, false, 0)
	k.tint = Color("82614e")
	var upper := Vector3(0, -h + 0.010, -d + 0.0028)
	var lower := upper + Vector3.DOWN * 0.002
	k.quad(path[0] + upper, path[1] + upper, path[1] + lower, path[0] + lower, oak)
	k.tint = Color.WHITE
	for s: float in [-1.0, 1.0]:
		var x := s * (size.x * 0.5 - 0.14)
		var bend: Array[Vector3] = [Vector3(x, -h - 0.113, -0.003), Vector3(x, -h - 0.104, -0.020),
			Vector3(x, -h - 0.073, -0.046), Vector3(x, -h - 0.035, -0.104), Vector3(x, -h - 0.003, -d + 0.066)]
		k.ghost = true
		k.box(Vector3(0.025, 0.14, 0.004), Vector3(x, -h - 0.072, -0.002), iron, 0)
		k.tube([bend[0], bend[2], bend[-1]], 0.005, Kit.HERE, iron, false, 0, 4)
		k.ghost = false
		k.extrude(Kit.round_rect(0.025, 0.14, 0.007, 3), 0.004, Vector3(x, -h - 0.072, -0.002), iron, 0.0007)
		k.extrude(Kit.round_rect(0.025, d - 0.03, 0.007, 3), 0.004, Kit.put(x, -h - 0.002, -d * 0.5 + 0.015, 0, -90), iron, 0.0007)
		k.tube(bend, 0.005, Kit.HERE, iron, true, 0, 8)
		# Slotted heads face out from the wall strap and down from the shelf.
		for y: float in [0.022, 0.131]:
			_screw(k, Kit.put(x, -h - y, -0.004, 0, -90), brass)
		for z: float in [0.032, d - 0.043]:
			_screw(k, Kit.put(x, -h - 0.004, -z, 0, 180), brass)
	k.place(root)
	Kit.solid(root, size, at * Kit.put(0, -size.y * 0.5, -size.z * 0.5), &"wood", Mats.color("oak", Color(0.80, 0.70, 0.60)))


static func _screw(k: Kit, at: Transform3D, brass: Material) -> void:
	k.tint = Color("c4ad91")
	k.lathe([[0.0044, -0.0003], [0.0044, 0.0005], [0.0032, 0.0014], [0, 0.0014]], at, brass, 0, 10)
	k.tint = Color("342d26")
	k.box(Vector3(0.0058, 0.0004, 0.0009), at * Kit.put(0, 0.00145, 0, (at.origin.y + at.origin.z) * 800.0), brass, 0)
	k.tint = Color.WHITE


## Rod with brackets and turned ends above an opening. The curtains come later and hang on its rings (they find the rods in the group "curtain_rod": metadata from, to).
static func rod(root: Node3D, opening: StringName, over := 0.13, more := 0.24) -> void:
	var o: Dictionary = Plan.OPENINGS[opening]
	var f := Shell.frame(o)
	var x := Shell.width(o) * 0.5 + more
	var y: float = o.head + over
	# At the piano the deepest folds need 60 mm clear of the 45 mm sill.
	var z := 0.110 if opening == &"living_west" else 0.085
	var k := Kit.new()
	k.frame = f
	var brass := Mats.of("brass", Color(0.90, 0.86, 0.78))
	k.rod(Vector3(-x, y, z), Vector3(x, y, z), 0.0115, brass, 0)
	for s: float in [-1.0, 1.0]:
		k.lathe([[0.0115, 0.0], [0.016, 0.002], [0.016, 0.012], [0.011, 0.018], [0.013, 0.024], [0.024, 0.042], [0.024, 0.052], [0.012, 0.070], [0.0, 0.074]], Transform3D(Basis(Vector3(0, 0, 1), -s * PI * 0.5), Vector3(s * x, y, z)), brass, 0.002)
	for bx: float in ([-x + 0.07, 0.0, x - 0.07] if x > 1.2 else [-x + 0.07, x - 0.07]):
		k.cylinder(0.022, 0.006, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(bx, y - 0.012, 0)), brass, 0.002)
		k.tube([Vector3(bx, y - 0.012, 0.004), Vector3(bx, y - 0.016, z * 0.6), Vector3(bx, y - 0.013, z)], 0.0055, Kit.HERE, brass)
		k.lathe([[0.0130, -0.006], [0.0165, -0.006], [0.0165, 0.006], [0.0130, 0.006]], Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(bx, y, z)), brass, 0.001)
	var n := k.build(root, "CurtainRod_" + opening)
	n.add_to_group("curtain_rod")
	n.set_meta("from", f * Vector3(-x, y, z))
	n.set_meta("to", f * Vector3(x, y, z))


# =====================================================================  window seat
const SEAT := Vector3(2.10, 0.365, 0.44)
const CUSHION := 0.068


## Compress the linen where the hardback lies. Blend back into the
## original seat hollow over two rows of stitching. The settled book
## sits about a millimetre below the top of the seat's collision box.
static func _seat_hollow(p: Vector3) -> Vector3:
	var q := Vector2(p.x - 0.35, p.z + 0.04).rotated(deg_to_rad(35.0))
	var outside := (q.abs() - Vector2(0.072, 0.10)).max(Vector2.ZERO)
	var limit := CUSHION * 0.5 - 0.01145
	p.y = lerpf(minf(p.y, limit), p.y, smoothstep(0.038, 0.12, outside.length()))
	return p


## A bench below the window with two drawers and a long cushion. at: floor in the middle of its back. Returns the drawers.
static func window_seat(root: Node3D, at: Transform3D) -> Array[Leaf]:
	var k := LivingKit.start("WindowSeat")
	k.frame = at
	var white := Mats.of("painted_wood")
	var s := SEAT
	var inner := (s.x - 0.022 * 3.0) * 0.5
	for x: float in [-1.0, 0.0, 1.0]:
		var post := x * (s.x - 0.022) * 0.5
		k.box(Vector3(0.022, s.y - 0.024, s.z - 0.012), Vector3(post, (s.y - 0.024) * 0.5, -s.z * 0.5 + 0.006), white)
		# Narrow flush stiles leave the same 3 mm running gap either side of each drawer.
		k.box(Vector3(0.022, 0.258, 0.019), Vector3(post, 0.210, -s.z + 0.003), white, 0.002)
		k.tint = Color(0.82, 0.81, 0.78)
		k.box(Vector3(0.010, 0.244, 0.002), Vector3(post, 0.210, -s.z - 0.007), white, 0.0008)
		k.tint = Color.WHITE
	k.box(Vector3(s.x - 0.044, 0.018, s.z - 0.02), Vector3(0, 0.072, -s.z * 0.5 + 0.008), white)
	k.tint = Color(0.72, 0.70, 0.66)
	k.box(Vector3(s.x, 0.062, 0.018), Vector3(0, 0.031, -s.z + 0.045), white)
	k.tint = Color.WHITE
	k.box(Vector3(s.x - 0.044, 0.014, 0.024), Vector3(0, 0.071, -s.z + 0.001), white, 0.002)
	var oak := Mats.of("oak", Color(0.86, 0.77, 0.68))
	k.box(Vector3(s.x + 0.012, 0.024, s.z + 0.006), Vector3(0, s.y - 0.012, -s.z * 0.5 - 0.003), oak, 0.004)
	k.tint = Color(0.70, 0.61, 0.54)
	k.box(Vector3(s.x + 0.002, 0.0035, 0.003), Vector3(0, s.y - 0.016, -s.z - 0.006), oak, 0.001)
	k.tint = Color.WHITE
	# cushion: one long pad, dented where somebody always sits, with a cord
	var cloth := Mats.of("linen", Color(0.80, 0.60, 0.30))
	var center := Vector3(0, s.y + CUSHION * 0.5 - 0.001, -s.z * 0.5)
	# The flat area has 48 by 9 cells. Bring the quilting thread through grid points.
	var spacing := (s.x - 0.07) / 8.0
	var row := (s.z - 0.06) * 2.5 / 9.0
	var pad := LivingSoft.block(k, Vector3(s.x - 0.03, CUSHION, s.z - 0.02), center, cloth, {"radius": 0.020, "bulge": Vector3(0.002, 0.008, 0.005), "fold": 0.0025, "seed": 61, "step": 0.043, "press": _seat_hollow,
		"bend": func(p: Vector3, _n: Vector3, u: Vector3) -> Vector3:
			var dx := fposmod(p.x, spacing) - spacing * 0.5
			var dz := absf(p.z) - row
			var pull := 0.010 * exp(-850.0 * (dx * dx + dz * dz))
			var sag := 0.014 * exp(-pow((p.x - 0.35) / 0.20, 2.0)) + 0.010 * exp(-pow((p.x + 0.55) / 0.15, 2.0))
			return Vector3(0, -(sag * (1.0 - 0.62 * u.z * u.z) + pull) * maxf(u.y, 0.0), 0)})
	k.tint = Color(0.78, 0.72, 0.65)
	pad.piping(1, 1.0, 0.0036).piping(1, -1.0, 0.0036)
	if not k.known:
		k.quiet = true
		for i in 8:
			for z: float in [-row, row]:
				var pin := pad.place(1, 1.0, 0, (i - 3.5) * spacing, 2, z)
				pin = _seat_hollow(pin + Vector3.UP * 0.006) - Vector3.UP * 0.006
				k.sphere(Vector3(0.010, 0.004, 0.010), center + pin + Vector3.UP * 0.002, cloth, 10)
		k.quiet = false
	k.tint = Color.WHITE
	k.place(root)
	var gi := Color(0.90, 0.88, 0.85)
	Kit.solid(root, Vector3(s.x, 0.024 + CUSHION - 0.012, s.z), at * Kit.put(0, s.y - 0.024 + (CUSHION + 0.012) * 0.5, -s.z * 0.5), &"fabric", Mats.color("linen", Color(0.80, 0.60, 0.30)))
	for x: float in [-1.0, 0.0, 1.0]: Kit.solid(root, Vector3(0.022, s.y - 0.024, s.z - 0.012), at * Kit.put(x * (s.x - 0.022) * 0.5, (s.y - 0.024) * 0.5, -s.z * 0.5 + 0.006), &"wood", gi)
	Kit.solid(root, Vector3(s.x - 0.044, 0.080, s.z - 0.045), at * Kit.put(0, 0.040, -s.z * 0.5 + 0.02), &"wood", gi)
	var out: Array[Leaf] = []
	for i in 2:
		var high := s.y - 0.024 - 0.084 - 0.006
		var l := Leaf.slide(root, "SeatDrawer%d" % (i + 1), at * Kit.put((i * 2 - 1) * (inner + 0.022) * 0.5, 0.084 + high * 0.5, -s.z), Vector3(0, 0, -1), 0.36, 6.0)
		_drawer(l, Vector3(inner - 0.006, high, s.z - 0.05), white, i == 0)
		out.append(l)
	return out


## A shallow field and a stepped moulding, cut back within the old front's 25 mm envelope.
static func _drawer_face(k: Kit, size: Vector3, white: Material) -> void:
	k.tint = Color(0.92, 0.91, 0.89)
	k.box(Vector3(size.x - 0.001, size.y - 0.001, 0.014), Vector3(0, 0, 0.007), white, 0.001)
	var x := size.x * 0.5 - 0.044
	var y := size.y * 0.5 - 0.044
	var path := [Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(x, -y, 0), Vector3(-x, -y, 0)]
	k.tint = Color.WHITE
	k.trim([[0.044, -0.002], [0.044, 0.008], [0.042, 0.0105], [0.015, 0.0105],
		[0.013, 0.008], [0.010, 0.008], [0.009, 0.010], [0.006, 0.010],
		[0.002, 0.004], [0.0, 0.003], [0.0, -0.001]], path, Vector3.FORWARD, white, true, 0.0007)
	k.tint = Color(0.65, 0.62, 0.58)
	k.trim([[0.0, 0.001], [-0.0025, 0.0005]], path, Vector3.FORWARD, white, true, 0.0)
	k.tint = Color.WHITE


## Pressed brass bin pull. The underside stays open and the lip circles the paw target.
static func _cup(k: Kit, x: float, brass: Material) -> void:
	var old := k.frame
	k.frame = old * Kit.put(x, 0, 0)
	k.tint = Color(0.78, 0.73, 0.66)
	k.extrude(Kit.round_rect(0.108, 0.040, 0.018, 4), 0.0036, Vector3(0, 0, -0.0016), brass, 0.0006)
	k.tint = Color.WHITE
	var hood := func(u: float, v: float) -> Vector3:
		var a := lerpf(0.025, PI - 0.025, u)
		var turn := v * PI * 0.5
		return Vector3(0.038 * cos(a), -0.011 + 0.030 * sin(a) * cos(turn), -0.003 - 0.034 * sin(a) * sin(turn))
	k.sheet(16, 6, hood, Kit.HERE, brass, Vector2(0.112, 0.052), 0.0016)
	var lip := []
	for i in 17: lip.append(hood.call(i / 16.0, 1.0))
	k.tube(lip, 0.0019, Kit.HERE, brass, false, 0, 6)
	for s: float in [-1.0, 1.0]:
		k.sphere(Vector3(0.0042, 0.0042, 0.0017), Vector3(s * 0.045, 0, -0.0035), brass, 10)
		k.tint = Color(0.29, 0.24, 0.20)
		k.box(Vector3(0.0055, 0.0008, 0.0008), Kit.put(s * 0.045, 0, -0.00495, 0, 0, s * 26.0 + 10.0), brass, 0.00015)
		k.tint = Color.WHITE
	k.frame = old


## The leaf stands in the middle of the front. size: width and height of the front, depth of the box.
static func _drawer(l: Leaf, size: Vector3, white: Material, blanket: bool) -> void:
	var k := Kit.new()
	var birch := Mats.of("birch")
	_drawer_face(k, size, white)
	var w := size.x - 0.03
	var h := size.y - 0.045
	for s: float in [-1.0, 1.0]: k.box(Vector3(0.012, h, size.z - 0.02), Vector3(s * (w - 0.012) * 0.5, -0.012, size.z * 0.5), birch, 0.001)
	k.box(Vector3(w - 0.026, h, 0.012), Vector3(0, -0.012, size.z - 0.016), birch, 0.001)
	k.box(Vector3(w - 0.026, 0.006, size.z - 0.03), Vector3(0, -0.012 - h * 0.5 + 0.012, size.z * 0.5), birch, 0.0)
	var brass := Mats.of("brass", Color(0.94, 0.90, 0.84))
	for s: float in [-1.0, 1.0]:
		_cup(k, s * size.x * 0.26, brass)
	if blanket:                                 # a folded wool blanket: the best bed in the house
		var wool := Mats.of("knit", Color(0.55, 0.64, 0.68), 0.9)
		for i in 3: LivingSoft.block(k, Vector3(0.52 - 0.02 * i, 0.034, 0.30), Kit.put(-0.12 + 0.01 * i, -0.012 - h * 0.5 + 0.032 + i * 0.033, size.z * 0.5 - 0.005 * i, 1.5 * i), wool,
			{"radius": 0.016, "bulge": Vector3(0.004, 0.004, 0.004), "fold": 0.0040, "seed": 71 + i, "step": 0.05})
		# its upper layer hangs out over the front, so everybody sees that somebody sleeps here
		var fold := FastNoiseLite.new()
		fold.frequency = 1.0
		var edge := size.y * 0.5 + 0.0045
		var way := [Vector2(-0.012 - h * 0.5 + 0.120, 0.19), Vector2(-0.012 - h * 0.5 + 0.125, 0.07), Vector2(edge - 0.012, 0.026), Vector2(edge, -0.004), Vector2(edge - 0.012, -0.023), Vector2(edge - 0.07, -0.024), Vector2(edge - 0.145, -0.026)]
		var drape := func(u: float, v: float) -> Vector3:
			var f := v * (way.size() - 1)
			var i := mini(int(f), way.size() - 2)
			var p: Vector2 = (way[i] as Vector2).cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, way.size() - 1)], f - i)
			var hang := smoothstep(0.60, 1.0, v)
			var x := (0.5 - u) * (0.42 - 0.044 * hang) - 0.04 + 0.036 * hang
			var drop := 0.019 * (u - 0.5) + 0.012 * fold.get_noise_1d(u * 4.0)
			var fall := 0.005 + 0.0025 * exp(-pow((u - 0.28 - 0.10 * v) * 10.0, 2.0)) + 0.0015 * sin(19.0 * u + v)
			return Vector3(x, p.x + hang * (drop + 0.002 * fold.get_noise_2d(u * 14.0, v * 9.0)), p.y - hang * fall)
		k.sheet(44, 24, drape, Kit.HERE, wool, Vector2(0.46, 0.40), 0.009)
		# A double woven stripe and a bound edge share the folds, even as the drawer slides.
		for row: int in [20, 21, 24]:
			var hem := []
			for i in 45: hem.append(drape.call(i / 44.0, row / 24.0))
			k.tint = Color(0.59, 0.67, 0.69) if row != 24 else Color(0.82, 0.88, 0.87)
			k.tube(hem, 0.0035 if row == 24 else 0.0022, Kit.HERE, wool, false, 1, 5)
		k.tint = Color(0.78, 0.84, 0.84)
		for i in 22:
			var u := (i + 0.5) / 22.0
			var p: Vector3 = drape.call(u, 1.0)
			k.tube([p + Vector3(0.003, 0.008, -0.001), p + Vector3(0, 0, -0.004),
				p + Vector3(-0.002, -0.004, 0.002), p + Vector3(-0.002, 0, 0.008)], 0.0012, Kit.HERE, wool, false, 0, 4)
		k.tint = Color.WHITE
	k.build(l, "Looks")
	l.solid(Vector3(size.x, size.y, 0.020), Vector3(0, 0, 0.004), &"wood", Color(0.90, 0.88, 0.85))
	for s: float in [-1.0, 1.0]: l.solid(Vector3(0.012, h, size.z - 0.02), Vector3(s * (w - 0.012) * 0.5, -0.012, size.z * 0.5), &"wood")
	l.solid(Vector3(w, h, 0.012), Vector3(0, -0.012, size.z - 0.016), &"wood")
	l.solid(Vector3(w, 0.010, size.z - 0.03), Vector3(0, -0.012 - h * 0.5 + 0.010, size.z * 0.5), &"wood")
	if blanket: l.solid(Vector3(0.50, 0.085, 0.29), Vector3(-0.11, -0.012 - h * 0.5 + 0.058, size.z * 0.5), &"fabric")
	l.handle = Vector3(size.x * 0.26, 0, -0.03)

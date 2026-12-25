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
	k.box(Vector3(o.x * 2.0 + 0.01, o.y * 2.0 + 0.01, 0.006), Vector3(0, 0, -0.0035), Mats.of("paper", Color(0.98, 0.97, 0.94)), 0.0)
	if mount > 0.0:                    # the cut edge of the mount
		for e: Array in [[Vector3(size.x + 0.006, 0.003, 0.002), Vector3(0, s.y + 0.0015, -0.0082)], [Vector3(size.x + 0.006, 0.003, 0.002), Vector3(0, -s.y - 0.0015, -0.0082)], [Vector3(0.003, size.y, 0.002), Vector3(s.x + 0.0015, 0, -0.0082)], [Vector3(0.003, size.y, 0.002), Vector3(-s.x - 0.0015, 0, -0.0082)]]:
			k.box(e[0], e[1], Mats.of("paper", Color(0.98, 0.97, 0.94)), 0.0)
	# A clockwise path puts the moulding outside the mount when the art faces -Z.
	var ring := [Vector3(-o.x, o.y, 0), Vector3(o.x, o.y, 0), Vector3(o.x, -o.y, 0), Vector3(-o.x, -o.y, 0)]
	if art == 2:
		# A hollow between two gilded beads, with a raised flower at each mitre.
		k.trim([[wide, 0.0], [wide, 0.020], [0.031, 0.024], [0.028, 0.024], [0.025, 0.018],
			[0.021, 0.015], [0.015, 0.014], [0.009, 0.016], [0.007, 0.020], [0.004, 0.020],
			[0.002, 0.016], [0.0, 0.011], [0.0, 0.008]], ring, Vector3.FORWARD, frame, true, 0.0009)
		for corner: Vector3 in ring:
			var c := corner + corner.sign() * 0.017 + Vector3.FORWARD * 0.016
			k.sphere(Vector3(0.0045, 0.0045, 0.0035), c + Vector3.FORWARD * 0.002, frame, 8)
			for i in 6:
				var turn := Basis(Vector3.BACK, TAU * i / 6.0)
				k.sphere(Vector3(0.005, 0.0028, 0.0028), Transform3D(turn, c + turn.x * 0.007), frame, 8)
	else:
		k.trim([[wide, 0.0], [wide, 0.016], [wide * 0.8, 0.021], [wide * 0.35, 0.018], [0.002, 0.013], [0.0, 0.008]], ring, Vector3.FORWARD, frame, true, 0.0015)
	k.frame = old


## Black iron brackets and a thick oak board. at: middle of the back edge at the wall, y is the top of the board.
static func shelf(root: Node3D, at: Transform3D, size: Vector3) -> void:
	var k := LivingKit.start("WallShelf")
	k.frame = at
	var oak := Mats.of("oak", Color(0.80, 0.70, 0.60))
	k.box(size, Vector3(0, -size.y * 0.5, -size.z * 0.5), oak, 0.004)
	for s: float in [-1.0, 1.0]:
		var x := s * (size.x * 0.5 - 0.14)
		k.box(Vector3(0.025, 0.004, size.z - 0.03), Vector3(x, -size.y - 0.002, -size.z * 0.5 + 0.015), "black_metal", 0.001)
		k.box(Vector3(0.025, 0.14, 0.004), Vector3(x, -size.y - 0.072, -0.002), "black_metal", 0.001)
		k.tube([Vector3(x, -size.y - 0.130, -0.006), Vector3(x, -size.y - 0.075, -0.045), Vector3(x, -size.y - 0.006, -size.z + 0.045)], 0.0045, Kit.HERE, "black_metal")
	k.place(root)
	Kit.solid(root, size, at * Kit.put(0, -size.y * 0.5, -size.z * 0.5), &"wood", Mats.color("oak", Color(0.80, 0.70, 0.60)))


## Rod with brackets and turned ends above an opening. The curtains come later and hang on its rings (they find the rods in the group "curtain_rod": metadata from, to).
static func rod(root: Node3D, opening: StringName, over := 0.13, more := 0.24) -> void:
	var o: Dictionary = Plan.OPENINGS[opening]
	var f := Shell.frame(o)
	var x := Shell.width(o) * 0.5 + more
	var y: float = o.head + over
	var z := 0.085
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


## A bench below the window with two drawers and a long cushion. at: floor in the middle of its back. Returns the drawers.
static func window_seat(root: Node3D, at: Transform3D) -> Array[Leaf]:
	var k := LivingKit.start("WindowSeat")
	k.frame = at
	var white := Mats.of("painted_wood")
	var s := SEAT
	var inner := (s.x - 0.022 * 3.0) * 0.5
	for x: float in [-1.0, 0.0, 1.0]: k.box(Vector3(0.022, s.y - 0.024, s.z - 0.012), Vector3(x * (s.x - 0.022) * 0.5, (s.y - 0.024) * 0.5, -s.z * 0.5 + 0.006), white)
	k.box(Vector3(s.x - 0.044, 0.018, s.z - 0.02), Vector3(0, 0.072, -s.z * 0.5 + 0.008), white)
	k.box(Vector3(s.x, 0.062, 0.018), Vector3(0, 0.031, -s.z + 0.045), white)
	k.box(Vector3(s.x + 0.012, 0.024, s.z + 0.006), Vector3(0, s.y - 0.012, -s.z * 0.5 - 0.003), Mats.of("oak", Color(0.86, 0.77, 0.68)), 0.004)
	# cushion: one long pad, dented where somebody always sits, with a cord
	var cloth := Mats.of("linen", Color(0.80, 0.60, 0.30))
	var pad := LivingSoft.block(k, Vector3(s.x - 0.03, CUSHION, s.z - 0.02), Vector3(0, s.y + CUSHION * 0.5 - 0.001, -s.z * 0.5), cloth, {"radius": 0.020, "bulge": Vector3(0.002, 0.008, 0.005), "fold": 0.0040, "seed": 61, "step": 0.05,
		"bend": func(p: Vector3, _n: Vector3, u: Vector3) -> Vector3: return Vector3(0, (-0.014 * exp(-pow((p.x - 0.35) / 0.20, 2.0)) - 0.010 * exp(-pow((p.x + 0.55) / 0.15, 2.0))) * maxf(u.y, 0.0), 0)})
	pad.piping(1, 1.0, 0.0036).piping(1, -1.0, 0.0036)
	for i in 8:                          # quilting buttons
		for z: float in [-0.13, -0.31]: k.sphere(Vector3(0.0085, 0.0035, 0.0085), Vector3((i - 3.5) * 0.26, s.y + CUSHION - 0.001, z), cloth, 10)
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


## The leaf stands in the middle of the front. size: width and height of the front, depth of the box.
static func _drawer(l: Leaf, size: Vector3, white: Material, blanket: bool) -> void:
	var k := Kit.new()
	var birch := Mats.of("birch")
	k.box(Vector3(size.x, size.y, 0.020), Vector3(0, 0, 0.004), white, 0.004)
	k.extrude(Kit.round_rect(size.x - 0.11, size.y - 0.09, 0.0), 0.006, Vector3(0, 0, -0.008), white, 0.003)
	var w := size.x - 0.03
	var h := size.y - 0.045
	for s: float in [-1.0, 1.0]: k.box(Vector3(0.012, h, size.z - 0.02), Vector3(s * (w - 0.012) * 0.5, -0.012, size.z * 0.5), birch, 0.001)
	k.box(Vector3(w - 0.026, h, 0.012), Vector3(0, -0.012, size.z - 0.016), birch, 0.001)
	k.box(Vector3(w - 0.026, 0.006, size.z - 0.03), Vector3(0, -0.012 - h * 0.5 + 0.012, size.z * 0.5), birch, 0.0)
	var brass := Mats.of("brass", Color(0.94, 0.90, 0.84))
	for s: float in [-1.0, 1.0]:                # cup handles
		k.lathe([[0.0, 0.0], [0.0085, 0.0], [0.0105, 0.004], [0.0060, 0.010], [0.0125, 0.021], [0.0110, 0.027], [0.0, 0.029]], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * size.x * 0.26, 0.0, -0.010)), brass, 0.0015)
	if blanket:                                 # a folded wool blanket: the best bed in the house
		for i in 3: LivingSoft.block(k, Vector3(0.52 - 0.02 * i, 0.034, 0.30), Kit.put(-0.12 + 0.01 * i, -0.012 - h * 0.5 + 0.032 + i * 0.033, size.z * 0.5 - 0.005 * i, 1.5 * i), Mats.of("knit", Color(0.55, 0.64, 0.68), 0.9),
			{"radius": 0.016, "bulge": Vector3(0.004, 0.004, 0.004), "fold": 0.0040, "seed": 71 + i, "step": 0.05})
		# its upper layer hangs out over the front, so everybody sees that somebody sleeps here
		var fold := FastNoiseLite.new()
		fold.frequency = 1.0
		var edge := size.y * 0.5 + 0.010
		var way := [Vector2(-0.012 - h * 0.5 + 0.120, 0.19), Vector2(-0.012 - h * 0.5 + 0.125, 0.07), Vector2(edge - 0.012, 0.030), Vector2(edge, 0.006), Vector2(edge - 0.012, -0.020), Vector2(edge - 0.07, -0.024), Vector2(edge - 0.145, -0.026)]
		k.sheet(44, 24, func(u: float, v: float) -> Vector3:
			var f := v * (way.size() - 1)
			var i := mini(int(f), way.size() - 2)
			var p: Vector2 = (way[i] as Vector2).cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, way.size() - 1)], f - i)
			var hang := smoothstep(0.60, 1.0, v)
			var x := (0.5 - u) * (0.42 - 0.03 * hang) - 0.04 + 0.03 * hang
			return Vector3(x, p.x + hang * 0.022 * fold.get_noise_1d(u * 5.0) + 0.004 * fold.get_noise_2d(u * 14.0, v * 9.0), p.y - hang * (0.008 + 0.006 * sin(u * 19.0 + 1.5 * fold.get_noise_1d(u * 3.0)))), Kit.HERE, Mats.of("knit", Color(0.55, 0.64, 0.68), 0.9), Vector2(0.46, 0.40), 0.009)
	k.build(l, "Looks")
	l.solid(Vector3(size.x, size.y, 0.020), Vector3(0, 0, 0.004), &"wood", Color(0.90, 0.88, 0.85))
	for s: float in [-1.0, 1.0]: l.solid(Vector3(0.012, h, size.z - 0.02), Vector3(s * (w - 0.012) * 0.5, -0.012, size.z * 0.5), &"wood")
	l.solid(Vector3(w, h, 0.012), Vector3(0, -0.012, size.z - 0.016), &"wood")
	l.solid(Vector3(w, 0.010, size.z - 0.03), Vector3(0, -0.012 - h * 0.5 + 0.010, size.z * 0.5), &"wood")
	if blanket: l.solid(Vector3(0.50, 0.085, 0.29), Vector3(-0.11, -0.012 - h * 0.5 + 0.058, size.z * 0.5), &"fabric")
	l.handle = Vector3(size.x * 0.26, 0, -0.03)

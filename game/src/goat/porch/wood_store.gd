extends RefCounted
## A low, open-fronted rack against the east return of the fence. The logs
## rest on bearers above the snow. The short roof pitches away from the cat.

const SITE := Vector2(11.42, 5.84)
const PITCH := -9.0
const SIDES := 18
# Centres and radii in mm. The bottom ten sit on the shelf at y = 125.
# The rest are packed tangent to two lower neighbours or one neighbour
# and a side post. Save that fit here so no physics runs when the yard loads.
const STACK := [
	Vector3(-684, 191, 66), Vector3(-537, 206, 81), Vector3(-378, 203, 78), Vector3(-213, 213, 88),
	Vector3(-51, 199, 74), Vector3(98, 200, 75), Vector3(243, 196, 71), Vector3(379, 190, 65),
	Vector3(518, 198, 73), Vector3(671, 204, 79), Vector3(322, 314, 71), Vector3(-689, 319, 61),
	Vector3(177, 316, 66), Vector3(-315, 360, 92), Vector3(22, 337, 82), Vector3(583, 322, 67),
	Vector3(-139, 365, 82), Vector3(-549, 376, 90), Vector3(453, 394, 82), Vector3(693, 380, 57),
	Vector3(246, 453, 88), Vector3(593, 469, 77), Vector3(-676, 479, 74), Vector3(85, 482, 76),
	Vector3(-427, 466, 62), Vector3(-222, 493, 70), Vector3(-68, 510, 79), Vector3(387, 537, 76),
	Vector3(-535, 527, 62), Vector3(-338, 548, 59), Vector3(519, 591, 66), Vector3(176, 587, 63),
	Vector3(36, 638, 86), Vector3(677, 593, 73), Vector3(-633, 621, 74), Vector3(-442, 601, 57),
	Vector3(-164, 611, 61), Vector3(-279, 651, 60), Vector3(289, 629, 58), Vector3(421, 666, 57),
	Vector3(-519, 685, 57), Vector3(590, 721, 82), Vector3(198, 718, 70), Vector3(-390, 715, 68),
	Vector3(-179, 754, 83), Vector3(-21, 794, 80), Vector3(329, 747, 65), Vector3(457, 811, 78),
	Vector3(694, 811, 56), Vector3(118, 824, 62), Vector3(588, 884, 72), Vector3(248, 859, 73),
	Vector3(-309, 815, 61), Vector3(-125, 882, 56), Vector3(42, 914, 56), Vector3(368, 915, 59),
]


static func make(root: Node3D, garden: Garden) -> void:
	var k := Kit.new()
	var at := Kit.put(SITE.x, garden.snow_level(SITE.x, SITE.y), SITE.y)
	var stain := Garden.mat(&"painted_wood", Color.WHITE, 0.025)
	var steel := Garden.mat(&"", Color.WHITE, 0.04)
	# The colour of the snow cover, with vertex shade under the timber.
	var snow := Garden.mat(&"", Color("e7ecf4"), 0.0)
	# Slatted sides let the stack dry. The legs extend below the snow even
	# at the downhill corner. A dark lining catches light between the logs.
	k.tint = Color("46372e")
	k.box(Vector3(1.56, 0.92, 0.036), Vector3(0, 0.56, -0.25), stain, 0.0)
	k.tint = Color("516c62")
	k.box(Vector3(1.6, 0.065, 0.474), Vector3(0, 0.0925, 0), stain, 0.005)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.79
		for z: float in [-0.225, 0.225]:
			var h := 1.086 + z * 0.158
			k.tint = Color("516c62")
			k.box(Vector3(0.079, h + 0.28, 0.076), Vector3(x, (h - 0.28) * 0.5, z), stain, 0.004)
			if z > 0.0:
				for y: float in [0.105, h - 0.075]:
					_strap(k, steel, side, Vector3(x, y, z + 0.038))
		# These slats die inside the posts. Cut the long bevels in the
		# profile instead of rounding all six faces of every board.
		var slat := Kit.round_rect(0.024, 0.109, 0.003, 1)
		for i in 6:
			k.tint = Color("41584e").lerp(Color("536b5f"), 0.5 + 0.4 * sin(i * 5.3 + side))
			k.extrude(slat, 0.39, Vector3(x, 0.20 + i * 0.15, 0), stain, 0.001, true)
		k.tint = Color("4c6559")
		k.box(Vector3(1.50, 0.069, 0.068), Vector3(0, 1.051 + side * 0.035, side * 0.225), stain, 0.004)
		k.box(Vector3(1.50, 0.112, 0.064), Vector3(0, 0.008, side * 0.184), stain, 0.0)
		k.tint = Color.WHITE
		_bank(k, garden, at.origin, x, snow)
	var roof := Kit.put(0, 1.11, 0, 0, PITCH)
	k.tint = Color("3d4544")
	k.box(Vector3(1.85, 0.043, 0.72), roof, steel, 0.005)
	# A folded zinc return on the leading edge, pinned to the fascia.
	k.tint = Color("848c905c")
	k.box(Vector3(1.844, 0.031, 0.005), roof * Kit.put(0, 0, 0.359), steel, 0.0)
	k.tint = Color("acb2ae5c")
	k.box(Vector3(1.844, 0.004, 0.008), roof * Kit.put(0, -0.016, 0.359), steel, 0.0)
	for i in 7:
		var pin := roof * Kit.put((i - 3) * 0.29, 0.002, 0.361, 0, 90)
		k.lathe([[0.005, 0], [0.004, 0.002], [0, 0.0026]], pin, steel, 0.0, 6)
	k.tint = Color.WHITE
	PorchMake.cushion(k, Vector3(1.89, 0.109, 0.751), roof * Kit.put(0, 0.023, 0), snow, 6.7)
	_stack(k)
	k.build(root, "WoodStore", at)
	Kit.solid(root, Vector3(1.66, 1.26, 0.54), at * Kit.put(0, 0.42, 0), &"wood", null, World.L_WORLD)
	Kit.solid(root, Vector3(1.85, 0.11, 0.72), at * roof * Kit.put(0, 0.032, 0), &"snow", null, World.L_WORLD).name = "StoreRoof"


## Coach screws through the end posts. The short return grips the
## outer cheek of the post, clear of the log ends.
static func _strap(k: Kit, steel: Material, side: float, p: Vector3) -> void:
	k.tint = Color("5056515c")
	k.box(Vector3(0.072, 0.038, 0.003), p + Vector3(0.005 * side, 0, 0.001), steel, 0.0)
	k.box(Vector3(0.003, 0.038, 0.054), p + Vector3(0.040 * side, 0, -0.025), steel, 0.0)
	var bolt := Kit.put(p.x, p.y, p.z, 0, 90)
	k.tint = Color("272b2b")
	k.lathe([[0.013, 0.002], [0.013, 0.004], [0.008, 0.004]], bolt, steel, 0.0, 9)
	k.tint = Color("a298845c")
	k.lathe([[0.009, 0.003], [0.009, 0.008], [0.007, 0.009], [0, 0.009]], bolt, steel, 0.0, 6)


static func _bank(k: Kit, garden: Garden, origin: Vector3, x: float, snow: Material) -> void:
	# A hollow at the post, with the leeward bank trailing along the sill.
	k.sheet(20, 7, func(u: float, v: float) -> Vector3:
		var a := -TAU * u
		var side := cos(a)
		var lump := 0.07 * sin(a * 3.0 + x) + 0.055 * cos(a * 5.0 - x)
		var r := 0.022 + v * (1.0 + lump - 0.32 * x * side)
		var p := Vector3(x + side * r * 0.29, 0.0, 0.225 + sin(a) * r * 0.211)
		var ridge := (0.075 + 0.017 * x + 0.06 * lump) * smoothstep(0.0, 0.34, v)
		var h := lerpf(0.013 + ridge, -0.009, smoothstep(0.34, 0.96, v))
		p.y = garden.snow_level(origin.x + p.x, origin.z + p.z) - origin.y + h
		return p, Kit.HERE, snow)
	var b: Kit.Buf = k._bufs[snow]
	for i in range(b.v.size() - 21 * 8, b.v.size()):
		var p := b.v[i]
		var gap := Vector2(p.x - x, p.z - 0.225).length()
		b.c[i] = Color("7a869a").lerp(Color.WHITE, smoothstep(0.038, 0.147, gap))


static func _stack(k: Kit) -> void:
	var bark := Garden.mat(&"bark", Color("b2987c"), 0.0, 0.38)
	var cut := ShaderMaterial.new()
	cut.shader = preload("res://shaders/goat/log_end.gdshader")
	var caps := Kit.Buf.new()
	k._bufs[cut] = caps
	var rng := RandomNumberGenerator.new()
	rng.seed = 389
	for piece: Vector3 in STACK:
		var radius := piece.z * 0.001
		var p := Vector3(piece.x * 0.001, piece.y * 0.001, rng.randf_range(0.163, 0.245))
		var wood := Color("77492f").lerp(Color("d1995f"), rng.randf())
		wood.a = rng.randf()
		# A few of the stoutest rounds were split into three kindling
		# wedges. All sections keep the original saw plane and grain.
		var pieces := 2 if radius > 0.065 and rng.randf() < 0.62 else 1
		if radius >= 0.080 and rng.randf() < 0.58: pieces = 3
		var roll := rng.randf() * TAU
		var tilt := Vector2.from_angle(roll + 0.64) * rng.randf_range(0.015, 0.106)
		var count := SIDES / pieces
		var front := p.z
		for part in pieces:
			if part > 0: p.z = front - rng.randf_range(0.011, 0.046)
			var arc := PackedVector2Array()
			var start := roll + TAU * part / pieces
			for j in count:
				var ray := Vector2.from_angle(start + TAU * j / SIDES)
				# Allow for the flat facets and a millimetre of bark variation.
				arc.append(ray * (radius + rng.randf_range(0.0022, 0.0037)))
			var inset := Vector2.ZERO
			if pieces > 1:
				arc.append(Vector2.from_angle(start + TAU / pieces) * (radius + 0.003))
				inset = Vector2.from_angle(start + PI / pieces) * 0.0009
				arc[0] += inset
				arc[count] += inset
			_billet(k, caps, bark, cut, p, arc, radius, wood.darkened((front - p.z) * 2.6), tilt, inset)


static func _billet(k: Kit, caps: Kit.Buf, bark: Material, cut: Material, p: Vector3,
		arc: PackedVector2Array, radius: float, wood: Color, tilt: Vector2, inset: Vector2) -> void:
	# Bark wraps only the original curved surface. The back ends butt
	# against the lining and are never exposed.
	var split := arc.size() < SIDES
	var n := arc.size() - 1 if split else arc.size()
	var length := p.z + 0.232
	k.tint = Color("ad9585").lerp(Color.WHITE, wood.a)
	k.sheet(1, n, func(u: float, v: float) -> Vector3:
		var q := arc[roundi(v * n) % arc.size()]
		return Vector3(q.x, q.y, lerpf(-length, q.dot(tilt), u)), p, bark, Vector2(length, n * TAU * radius / SIDES))
	# On a wedge, close the two cleft edges through the pith instead
	# of spanning them with a chord that would leave an empty centre.
	if n == SIDES / 3: arc.append(inset)
	var start := caps.v.size()
	var normal := Vector3(-tilt.x, -tilt.y, 1.0).normalized()
	var grain := Vector3(1.0, 0.0, tilt.x).normalized()
	for v: Vector2 in arc:
		caps.v.append(p + Vector3(v.x, v.y, v.dot(tilt)))
		caps.n.append(normal)
		caps.t.append(Vector4(grain.x, grain.y, grain.z, 1.0))
		caps.uv.append(v / radius)
		caps.c.append(wood)
	for j in range(2, arc.size()):
		caps.tri.append(Vector3(start, start + j, start + j - 1))
	k.tint = wood
	for j in range(n, arc.size()):
		var a := caps.v[start + j]
		var b := caps.v[start + (j + 1) % arc.size()]
		k.quad(Vector3(a.x, a.y, -0.232), a, b, Vector3(b.x, b.y, -0.232), cut, Vector2(3, 0))

extends RefCounted
## A low, open-fronted rack against the east return of the fence. The logs
## rest on bearers above the snow. The short roof pitches away from the cat.

const SITE := Vector2(11.42, 5.84)
const PITCH := -9.0


static func make(root: Node3D, garden: Garden) -> void:
	var k := Kit.new()
	var at := Kit.put(SITE.x, garden.snow_level(SITE.x, SITE.y), SITE.y)
	var stain := Garden.mat(&"painted_wood", Color.WHITE, 0.025)
	var steel := Garden.mat(&"", Color("3d4544"), 0.04)
	var snow := PorchMake.snow()
	# Slatted sides let the stack dry. The legs extend below the snow even
	# at the downhill corner. A dark lining catches light between the logs.
	k.tint = Color("46372e")
	k.box(Vector3(1.56, 0.92, 0.036), Vector3(0, 0.56, -0.25), stain, 0.003)
	k.tint = Color("516c62")
	k.box(Vector3(1.6, 0.065, 0.474), Vector3(0, 0.0925, 0), stain, 0.005)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.79
		for z: float in [-0.225, 0.225]:
			var h := 1.086 + z * 0.158
			k.tint = Color("516c62")
			k.box(Vector3(0.079, h + 0.28, 0.076), Vector3(x, (h - 0.28) * 0.5, z), stain, 0.004)
			for y: float in [0.105, h - 0.075]:
				k.tint = Color.WHITE
				k.sphere(Vector3(0.009, 0.009, 0.004), Vector3(x, y, z + 0.038), steel, 8)
		k.tint = Color("41584e")
		for i in 6:
			k.box(Vector3(0.024, 0.109, 0.39), Vector3(x, 0.20 + i * 0.15, 0), stain, 0.003)
		k.tint = Color("4c6559")
		k.box(Vector3(1.50, 0.069, 0.068), Vector3(0, 1.051 + side * 0.035, side * 0.225), stain, 0.004)
		k.box(Vector3(1.50, 0.112, 0.064), Vector3(0, 0.008, side * 0.184), stain, 0.004)
		k.tint = Color.WHITE
		var foot := Vector3(x, 0, 0.24)
		foot.y = garden.snow_level(SITE.x + x, SITE.y + foot.z) - at.origin.y - 0.02
		PorchMake.cushion(k, Vector3(0.46, 0.12, 0.36), Transform3D(Basis.IDENTITY, foot), snow, side)
	var roof := Kit.put(0, 1.11, 0, 0, PITCH)
	k.box(Vector3(1.85, 0.043, 0.72), roof, steel, 0.005)
	PorchMake.cushion(k, Vector3(1.89, 0.109, 0.751), roof * Kit.put(0, 0.023, 0), snow, 6.7)
	_stack(k)
	k.build(root, "WoodStore", at)
	Kit.solid(root, Vector3(1.66, 1.26, 0.54), at * Kit.put(0, 0.42, 0), &"wood", null, World.L_WORLD)
	Kit.solid(root, Vector3(1.85, 0.11, 0.72), at * roof * Kit.put(0, 0.032, 0), &"snow", null, World.L_WORLD).name = "StoreRoof"


static func _stack(k: Kit) -> void:
	var bark := Garden.mat(&"bark", Color("b2987c"), 0.0, 0.38)
	var cut := ShaderMaterial.new()
	cut.shader = preload("res://shaders/goat/log_end.gdshader")
	var caps := Kit.Buf.new()
	k._bufs[cut] = caps
	var rng := RandomNumberGenerator.new()
	rng.seed = 389
	# Each course rests in the valleys below. The two outer columns bear
	# against the posts. A few of the remaining billets were split in half.
	for row in 7:
		for i in range([0, 0, 0, 0, 1, 3, 5][row], 10 - row % 2):
			var x := (i - 4.5 + 0.5 * (row % 2)) * 0.148
			var p := Vector3(x, 0.20 + row * 0.126, rng.randf_range(0.165, 0.246))
			var outline := []
			var roll := rng.randf() * TAU
			for j in 14:
				var ray := Vector2.from_angle(TAU * j / 14.0 + roll)
				outline.append(ray * rng.randf_range(0.074, 0.081))
			if rng.randf() < 0.52:
				# Leave the blade-width kerf and push one half deeper than
				# the other. Both cuts share the axis of the original log.
				for half in 2:
					var section := []
					var away := Vector2.from_angle(roll + PI * (0.5 + half))
					for j in 8:
						var q: Vector2 = outline[(j + 7 * half) % 14]
						section.append(q + away * (0.0028 if j in [0, 7] else 0.0))
					_billet(k, caps, bark, p - Vector3.BACK * (0.044 * half), section, rng)
			else:
				_billet(k, caps, bark, p, outline, rng)


static func _billet(k: Kit, caps: Kit.Buf, bark: Material, p: Vector3, section: Array, rng: RandomNumberGenerator) -> void:
	var length := p.z + 0.217
	k.tint = Color.WHITE
	k.extrude(section, length, p - Vector3.BACK * length * 0.5, bark, 0.002, true)
	var wood := Color("885433").lerp(Color("cb955f"), rng.randf())
	wood.a = rng.randf()
	var start := caps.v.size()
	# Inset the cut into a strip of bark. A convex fan needs just one
	# vertex per corner. The material supplies the grain at close range.
	var centre := Vector2.ZERO
	for q: Vector2 in section: centre += q
	centre /= section.size()
	for q: Vector2 in section:
		var v := centre.lerp(q, 0.89)
		caps.v.append(p + Vector3(v.x, v.y, 0.0004))
		caps.n.append(Vector3.BACK)
		caps.t.append(Vector4(1, 0, 0, 1))
		caps.uv.append(v / 0.076)
		caps.c.append(wood)
	for j in range(2, section.size()):
		caps.tri.append(Vector3(start, start + j, start + j - 1))

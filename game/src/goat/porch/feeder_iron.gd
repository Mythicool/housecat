extends RefCounted
## Pressed ribs and fixings on the bird table's existing 76 mm steel socket.
## Model one face looking along +Z and fold it around the post four times.

const WALL := 0.038


static func make(root: Node3D, garden: Garden) -> void:
	var p := Garden.FEEDER
	p.y = Garden.height(p.x, p.z)
	var at := Transform3D(Basis(Vector3.UP, 0.4), p)
	var frost_line := garden.snow_level(p.x, p.z) - p.y
	var k := Kit.new()
	var zinc := Garden.mat(&"", Color.WHITE, 0.065)
	for face in 4:
		k.frame = Kit.put(0, 0, 0, face * 90.0)
		_fold(k, zinc)
		for side: float in [-1.0, 1.0]:
			_rib(k, zinc, 0.023 * side, frost_line)
		# The bolts cross at right angles, one above the other.
		_fastener(k, zinc, 0.119 if face % 2 == 0 else 0.072, face == 1 or face == 2)
	k.build(root, "FeederIron", at, false)


## A rolled return on the top and a dark, sloping shoulder below the collar.
## Each change of width mitres directly into the next face.
static func _fold(k: Kit, m: Material) -> void:
	var profile := [Vector2(0.041, 0.178), Vector2(0.0426, 0.1775),
		Vector2(0.0432, 0.176), Vector2(0.0427, 0.1745), Vector2(0.041, 0.174)]
	var shades := [Color("adbdc5"), Color("7c8b90"), Color("485359"), Color("252e35")]
	for i in 4:
		k.tint = shades[i]
		_strip(k, m, profile[i], profile[i + 1])
	k.tint = Color("374449")
	_strip(k, m, Vector2(0.041, 0.164), Vector2(WALL, 0.159))


static func _strip(k: Kit, m: Material, top: Vector2, bottom: Vector2) -> void:
	k.quad(Vector3(-top.x, top.y, top.x), Vector3(top.x, top.y, top.x),
		Vector3(bottom.x, bottom.y, bottom.x), Vector3(-bottom.x, bottom.y, bottom.x), m)


## Two shallow stiffening beads, pinched back into the flat sheet at either end.
static func _rib(k: Kit, m: Material, x: float, frost_line: float) -> void:
	var b: Kit.Buf = k._bufs[m]
	var first := b.v.size()
	var levels := [0.148, 0.145, 0.139, 0.064, 0.032, 0.026, 0.023]
	k.sheet(6, 6, func(u: float, v: float) -> Vector3:
		var y: float = levels[roundi(v * 6.0)]
		var rise := smoothstep(0.023, 0.032, y) * smoothstep(0.0, 0.009, 0.148 - y)
		return Vector3(x + (u - 0.5) * 0.010, y, WALL + 0.003 * sin(PI * u) * rise),
		Kit.HERE, m)
	for i in range(first, b.v.size()):
		var p := b.v[i]
		var ridge := smoothstep(0.0, 0.003, maxf(absf(p.x), absf(p.z)) - WALL)
		var tone := Color("374448").lerp(Color("69777b"), ridge)
		b.c[i] = Color("514640").lerp(tone, smoothstep(0.008, 0.068, p.y - frost_line))


static func _fastener(k: Kit, m: Material, y: float, nut: bool) -> void:
	var axis := Kit.put(0, y, WALL, 0, 90)
	# A dark compression ring, washer and either end of a single carriage bolt.
	k.tint = Color("282c2c")
	k.lathe([[0.013, 0], [0.0115, 0.0006]], axis, m, 0.0, 14)
	k.tint = Color("778484")
	k.lathe([[0.0115, 0.0006], [0.0115, 0.0019], [0.0108, 0.0024], [0, 0.0024]], axis, m, 0.0, 14)
	if nut:
		k.tint = Color("515858")
		k.lathe([[0.008, 0.0024], [0.008, 0.008], [0.0065, 0.009], [0.004, 0.009]], axis, m, 0.0, 6)
		k.tint = Color("857660")
		k.lathe([[0.004, 0.009], [0.004, 0.011], [0.0035, 0.0116], [0, 0.0116]], axis, m, 0.0, 10)
	else:
		k.tint = Color("9ba7a7")
		k.lathe([[0.008, 0.0024], [0.008, 0.0035], [0.0066, 0.005], [0.004, 0.006], [0, 0.0064]], axis, m, 0.0, 12)

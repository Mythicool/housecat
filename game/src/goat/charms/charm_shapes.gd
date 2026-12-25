class_name CharmShapes
extends RefCounted
## The looks of the lost bells and of the six charms. Everything is made once and used again.

const SIZE := 1.25               ## a charm is a little larger than true, or nobody sees it from behind

static var _made := {}


## A brass bell as wide as a walnut, dusty, on a torn end of an old collar with a tag. The origin is the middle of its underside.
static func lost_bell(cloth: Color) -> ArrayMesh:
	var key := "bell%s" % cloth.to_html()
	if _made.has(key): return _made[key]
	var k := Kit.new()
	k.frame = Transform3D(Basis.from_scale(Vector3.ONE * 1.45), Vector3.ZERO)
	var brass := Mats.of("brass", Color(0.92, 0.86, 0.70))
	var dark := Mats.plain(Color(0.03, 0.025, 0.02), 0.9)
	var r := 0.0135
	var c := Vector3(0, r, 0)
	k.sphere(r, c, brass, 24)
	k.lathe([[r - 0.0004, r - 0.0012], [r + 0.0009, r - 0.0008], [r + 0.0009, r + 0.0008], [r - 0.0004, r + 0.0012]], Kit.HERE, brass, 0.0004, 28)           # the seam
	for i in 2:                      # the slit below, a cross with round ends
		var d := Vector3(cos(i * PI * 0.5 + 0.4), 0, sin(i * PI * 0.5 + 0.4)) * r * 0.80
		k.tube([c + d * 1.02 + Vector3.DOWN * r * 0.45, c + d * 0.72 + Vector3.DOWN * r * 0.78, c + Vector3.DOWN * r * 1.0, c - d * 0.72 + Vector3.DOWN * r * 0.78, c - d * 1.02 + Vector3.DOWN * r * 0.45], 0.0013, Kit.HERE, dark, true, 0, 6)
	var ring := []
	for i in 13: ring.append(c + Vector3(cos(i * TAU / 12.0) * 0.0042, r + 0.0030 + sin(i * TAU / 12.0) * 0.0042, 0))
	k.tube(ring, 0.0010, Kit.HERE, brass, false, 0, 6)
	# what is left of the collar stands behind it on its edge, open where it tore
	var strap := KitchenParts.m(k, &"cotton", cloth)
	k.sheet(40, 3, func(u: float, v: float) -> Vector3:
		var a := lerpf(-2.05, 2.35, u)
		var wide := 0.034 + 0.004 * smoothstep(0.7, 1.0, u)
		var fray := 0.0022 * sin(v * 15.0 + 1.0) * smoothstep(0.96, 1.0, absf(u * 2.0 - 1.0))
		var lean := (1.0 - v) * 0.0025
		return Vector3(sin(a) * (wide + lean) + fray, 0.0005 + (1.0 - v) * 0.0115 + 0.004 * smoothstep(0.75, 1.0, u), r + 0.0315 - cos(a) * (0.033 + lean)), Kit.HERE, strap, Vector2(0.15, 0.0115), 0.0016)
	k.cylinder(0.0068, 0.0008, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, 0.2), Vector3(0.0255, 0.0065, 0.0165)), brass, 0.0002)
	_made[key] = k.mesh()
	return _made[key]


## It hangs from its origin, down along -y.
static func charm(id: StringName) -> ArrayMesh:
	if _made.has(id): return _made[id]
	var k := Kit.new()
	k.frame = Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.ZERO)
	var brass := Mats.of("brass")
	var ring := []
	for i in 11: ring.append(Vector3(cos(i * TAU / 10.0) * 0.0018, -0.0018 + sin(i * TAU / 10.0) * 0.0018, 0))
	k.tube(ring, 0.00045, Kit.HERE, brass, false, 0, 6)
	match id:
		&"thunder":                  # a megaphone, red outside, white inside
			var red := Mats.plain(Color(0.60, 0.035, 0.03), 0.30)
			var white := Mats.plain(Color(0.86, 0.83, 0.76), 0.35)
			var lie := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 - 0.25), Vector3(0, -0.0085, 0.006))
			k.lathe([[0.0, 0.0], [0.0021, 0.0], [0.0023, 0.003], [0.0030, 0.0065], [0.0075, 0.0135], [0.0078, 0.0140]], lie, red, 0.0003, 22)
			k.lathe([[0.0074, 0.0138], [0.0027, 0.0066], [0.0, 0.006]], lie, white, 0.0, 22)
			k.tube([lie * Vector3(0, 0.0035, -0.002), lie * Vector3(0, 0.002, -0.0055), lie * Vector3(0, 0.007, -0.0065), lie * Vector3(0, 0.0085, -0.0038)], 0.0007, Kit.HERE, white, true, 1, 6)
			k.rod(Vector3(0, -0.0035, 0), Vector3(0, -0.0070, 0), 0.0005, brass)
		&"static":                   # a ball of wool
			var wool := Mats.of("terry", Color(0.36, 0.60, 0.86))
			var c := Vector3(0, -0.0098, 0)
			k.sphere(0.0058, c, wool, 16)
			for i in 7:
				var turn := Basis.from_euler(Vector3(i * 1.1, i * 0.7, i * 1.9))
				var loop := []
				for j in 15: loop.append(c + turn * Vector3(cos(j * TAU / 14.0), 0.0, sin(j * TAU / 14.0)) * 0.0060)
				k.tube(loop, 0.0008, Kit.HERE, wool, false, 0, 5)
			k.tube([c + Vector3(0.004, -0.004, 0), c + Vector3(0.006, -0.008, 0.001), c + Vector3(0.003, -0.012, 0.0), c + Vector3(0.006, -0.015, -0.001)], 0.0006, Kit.HERE, wool, true, 2, 5)
		&"toast":
			toast(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * 0.155), Vector3(0, -0.0112, 0)))
		&"dot":                      # a small torch with a red eye
			var steel := Mats.of("chrome")
			k.lathe([[0.0, -0.0150], [0.0029, -0.0150], [0.0031, -0.0115], [0.0021, -0.0100], [0.0020, -0.0042], [0.0010, -0.0034], [0.0, -0.0034]], Kit.HERE, steel, 0.0003, 18)
			for i in 4: k.lathe([[0.0021, -0.0086 + i * 0.0010], [0.0024, -0.0084 + i * 0.0010], [0.0021, -0.0081 + i * 0.0010]], Kit.HERE, steel, 0.0, 16)
			k.sphere(Vector3(0.0027, 0.0022, 0.0027), Vector3(0, -0.0150, 0), _red(), 14)
		&"heavy":                    # a brass weight with a knob
			k.lathe([[0.0, -0.0170], [0.0060, -0.0170], [0.0063, -0.0160], [0.0063, -0.0080], [0.0056, -0.0072], [0.0026, -0.0064], [0.0022, -0.0054], [0.0034, -0.0044], [0.0030, -0.0034], [0.0, -0.0032]], Kit.HERE, brass, 0.0004, 24)
			k.lathe([[0.0063, -0.0130], [0.00655, -0.0126], [0.0063, -0.0122]], Kit.HERE, brass, 0.0, 24)
		&"rubber":
			var pink := Mats.plain(Color(0.72, 0.20, 0.26), 0.62)
			var hoop := []
			for j in 25: hoop.append(Vector3(cos(j * TAU / 24.0) * 0.0062, -0.0112 + sin(j * TAU / 24.0) * 0.0062, 0))
			k.tube(hoop, 0.0019, Kit.HERE, pink, false, 0, 9)
	_made[id] = k.mesh()
	return _made[id]


## A slice with butter, lying flat, 10 cm wide. The origin is the middle of the bread.
static func toast(k: Kit, at: Transform3D) -> void:
	var crust := Mats.of("cotton", Color(0.40, 0.20, 0.075))
	var crumb := Mats.of("cotton", Color(0.78, 0.55, 0.28))
	var butter := Mats.plain(Color(0.93, 0.76, 0.28), 0.22)
	var form := []                   # square below, two round shoulders above
	for p: Array in [[-0.043, -0.048], [0.043, -0.048], [0.047, -0.042], [0.046, 0.010], [0.052, 0.022], [0.050, 0.038], [0.038, 0.048], [0.020, 0.051], [-0.020, 0.051], [-0.038, 0.048], [-0.050, 0.038], [-0.052, 0.022], [-0.046, 0.010], [-0.047, -0.042]]: form.append(Vector2(p[0], p[1]))
	var up := at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	k.extrude(form, 0.014, up, crust, 0.003)
	var small := []
	for p: Vector2 in form: small.append(p * 0.90)
	k.extrude(small, 0.0152, up, crumb, 0.002)
	k.extrude(_blob(0.031, 0.10), 0.0030, up * Transform3D(Basis.IDENTITY, Vector3(-0.002, 0.004, 0.0085)), butter, 0.0014)
	k.slab(Vector3(0.024, 0.008, 0.022), 0.004, at * Kit.put(0.003, 0.0135, -0.004, 24), butter, 0.003)


static func _blob(r: float, much: float) -> Array:
	var l := []
	for i in 22:
		var a := i * TAU / 22.0
		l.append(Vector2(cos(a), sin(a)) * r * (1.0 + much * sin(a * 3.0 + 0.7) + much * 0.6 * sin(a * 5.0)))
	return l


static func _red() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED          # browser: a lit material of the engine takes seconds to translate
	m.albedo_color = Color(1.9, 0.07, 0.04)
	return m

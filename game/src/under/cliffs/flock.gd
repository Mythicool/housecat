extends RefCounted
## Three little mantelpiece animals. The foot, the colours under the
## glaze and the gilt edges are all part of the same ceramic surface.

const IVORY := Color("fbefce")
const HONEY := Color("e7ae48")
const INK := Color("251f29")
const BLUE := Color("23466b")
const JADE := Color("18625b")
const RUSSET := Color("a74929")
const RED := Color("bb2922")


static func draw(k: Kit, title: String, glaze: Material) -> void:
	var saved := k.tint
	# The hollow ring at the bottom is the only part that rests on the shelf.
	var foot := Kit.HERE.scaled_local(Vector3(1, 1, 1.26))
	k.tint = IVORY
	k.lathe([[0, 0.0014], [0.015, 0.0014], [0.016, 0], [0.019, 0],
		[0.020, 0.0024], [0.0226, 0.0038], [0.023, 0.005],
		[0.022, 0.006], [0.019, 0.007], [0, 0.007]], foot, glaze, 0.0, 28)
	k.tint = BLUE
	k.lathe([[0.0195, 0.0006], [0.0203, 0.0025], [0.0208, 0.0029]], foot, glaze, 0.0, 28)
	k.tint = HONEY
	k.lathe([[0.0227, 0.0038], [0.0232, 0.0044], [0.0231, 0.0052]], foot, glaze, 0.0, 28)
	match title:
		"china sheep": _sheep(k, glaze)
		"china hen": _hen(k, glaze)
		"china duck": _duck(k, glaze)
	k.tint = saved


static func _eye(k: Kit, glaze: Material, at: Vector3, side: float) -> void:
	k.tint = INK
	k.sphere(0.00205, at, glaze, 10)
	k.tint = IVORY
	k.sphere(0.00065, at + Vector3(side * 0.00085, 0.00085, -0.00135), glaze, 6)


static func _sheep(k: Kit, glaze: Material) -> void:
	var fawn := Color("bf8663")
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.006, 0.020]:
			var leg := Vector3(side * 0.010, 0, z)
			k.tint = fawn
			k.lathe([[0.0035, 0.008], [0.0038, 0.016], [0.0056, 0.027], [0.005, 0.032]], leg, glaze, 0.0, 10)
			k.tint = INK
			k.sphere(Vector3(0.0044, 0.0034, 0.005), leg + Vector3(0, 0.009, -0.0008), glaze, 10)
	k.tint = IVORY
	k.sphere(Vector3(0.019, 0.019, 0.024), Vector3(0, 0.035, 0.008), glaze, 20)
	k.sphere(Vector3(0.006, 0.008, 0.006), Kit.put(0, 0.038, 0.031, 0, -28), glaze, 10)
	# Scallops moulded into the fleece, with the higher row offset by half a curl.
	for row in 2:
		for i in 10:
			var a := (i + row * 0.5) * TAU / 10
			var r := 1.0 if row == 0 else 0.79
			k.tint = IVORY if (i + row) % 3 else Color("efe0bb")
			k.sphere(Vector3(0.008, 0.009, 0.008),
				Vector3(0.015 * r * cos(a), 0.034 + 0.011 * row, 0.008 + 0.020 * r * sin(a)), glaze, 10)
	k.tint = IVORY
	k.tube([Vector3(0, 0.032, -0.004), Vector3(0, 0.055, -0.014)], [0.014, 0.011], Kit.HERE, glaze, false, 0, 14)
	k.tint = JADE
	k.lathe([[0.0127, -0.0023], [0.0135, -0.0018], [0.0134, 0.002], [0.012, 0.0025]],
		Kit.put(0, 0.046, -0.010, 0, -24), glaze, 0.0, 18)
	k.tint = HONEY
	k.lathe([[0, 0], [0.0045, 0], [0.0046, 0.0014], [0.003, 0.003],
		[0.0025, 0.006], [0.0011, 0.007], [0.0011, 0.010]], Vector3(0, 0.033, -0.022), glaze, 0.0, 14)
	k.tint = fawn
	k.sphere(Vector3(0.013, 0.014, 0.012), Vector3(0, 0.059, -0.016), glaze, 18)
	for side: float in [-1.0, 1.0]:
		k.tint = fawn
		k.sphere(Vector3(0.009, 0.0045, 0.0038), Kit.put(0.0154 * side, 0.062, -0.015, 0, 0, -24 * side), glaze, 12)
		k.tint = Color("de947f")
		k.sphere(Vector3(0.005, 0.0021, 0.0016), Kit.put(0.0168 * side, 0.0614, -0.0176, 0, 0, -24 * side), glaze, 10)
		_eye(k, glaze, Vector3(side * 0.0072, 0.0605, -0.0258), side)
	k.tint = IVORY
	for i in range(-1, 2):
		k.sphere(0.0064, Vector3(i * 0.0075, 0.073 - absi(i) * 0.003, -0.017), glaze, 12)
	k.sphere(Vector3(0.0083, 0.0056, 0.0054), Vector3(0, 0.054, -0.026), glaze, 12)
	k.tint = INK
	k.sphere(Vector3(0.0025, 0.0016, 0.0012), Vector3(0, 0.055, -0.031), glaze, 8)


static func _feet(k: Kit, glaze: Material, webbed: bool) -> void:
	for side: float in [-1.0, 1.0]:
		k.tint = Color("c16d25")
		k.tube([Vector3(side * 0.009, 0.008, 0.001), Vector3(side * 0.008, 0.024, 0.004)],
			[0.0027, 0.004], Kit.HERE, glaze, false, 0, 10)
		if webbed:
			k.sphere(Vector3(0.0074, 0.0026, 0.010), Kit.put(side * 0.0095, 0.008, -0.006, -side * 12), glaze, 12)
		k.tint = HONEY
		for j in range(-1, 2):
			k.sphere(Vector3(0.0018, 0.0018, 0.008), Kit.put(side * 0.0098 + j * 0.002, 0.0088, -0.005,
				-8 * side - j * 19), glaze, 8)


## One contour from the belly to the head. Paint the rings of the same
## surface so no part of the breast can cut through the colour below it.
## Each row gives height, two radii, centre along z (mm) and slip.
static func _body(k: Kit, glaze: Material, rows: Array) -> void:
	const SIDES := 32
	var buf: Kit.Buf = k._bufs[glaze]
	var start := buf.c.size()
	var shape := func(u: float, v: float) -> Vector3:
		var row: Array = rows[roundi(v * (rows.size() - 1))]
		var a := u * TAU
		return Vector3(row[1] * sin(a), row[0], row[3] - row[2] * cos(a)) * 0.001
	k.sheet(SIDES, rows.size() - 1, shape, Kit.HERE, glaze, Vector2(0.137, 0.060))
	for j in rows.size():
		for i in SIDES + 1:
			var index := start + j * (SIDES + 1) + i
			buf.c[index] = rows[j][4]
			if j == 0:
				buf.n[index] = Vector3.DOWN
				buf.t[index] = Vector4(1, 0, 0, 1)


static func _hen(k: Kit, glaze: Material) -> void:
	_feet(k, glaze, false)
	# A fan of three blue-black sickle feathers above the russet saddle.
	for i in range(-1, 2):
		k.tint = BLUE if i else JADE
		k.sphere(Vector3(0.0058, 0.015, 0.005), Kit.put(i * 0.006, 0.046 - absi(i) * 0.004, 0.026,
			0, 34 + absi(i) * 10, -i * 14), glaze, 12)
	var ochre := Color("da8c43")
	_body(k, glaze, [
		[15, 0, 0, 4, IVORY], [16.2, 7, 10, 4, IVORY], [19, 12, 16, 4, IVORY],
		[23, 15.8, 21, 4, IVORY], [28, 18.1, 24.6, 4, IVORY],
		[31, 18.8, 25.6, 4, IVORY], [31.3, 18.83, 25.65, 4, RUSSET],
		[32.2, 18.92, 25.8, 4, RUSSET], [32.5, 18.95, 25.85, 4, ochre],
		[35, 19, 26, 3.8, ochre], [39, 18.5, 25.4, 2.6, ochre],
		[43, 17, 23.1, 0.1, ochre], [46, 15.2, 20, -3, ochre],
		[49, 13, 14.7, -8, ochre], [52, 11.2, 11, -12, ochre],
		[56, 10, 10, -14, ochre], [59, 9, 9, -14, ochre]])
	k.tint = ochre
	k.sphere(Vector3(0.011, 0.012, 0.011), Vector3(0, 0.059, -0.014), glaze, 18)
	for side: float in [-1.0, 1.0]:
		k.tint = RUSSET
		k.sphere(Vector3(0.006, 0.0125, 0.019), Kit.put(side * 0.016, 0.035, 0.006, 0, -19), glaze, 16)
		# Three ivory strokes sweep up the wing, each tipped with a gold fleck.
		for j in range(-1, 2):
			k.tint = IVORY
			var x := (0.0217 - absi(j) * 0.0009) * side
			k.sphere(Vector3(0.00095, 0.00165, 0.007), Kit.put(x, 0.035 + j * 0.0056, 0.007, 0, -18), glaze, 10)
			k.tint = HONEY
			k.sphere(0.00125, Vector3(x, 0.033 + j * 0.0056, -0.001), glaze, 8)
		k.tint = RED
		k.sphere(Vector3(0.0029, 0.0054, 0.0036), Vector3(side * 0.0025, 0.052, -0.024), glaze, 10)
		_eye(k, glaze, Vector3(side * 0.008, 0.061, -0.0213), side)
	k.tint = HONEY
	k.lathe([[0.0044, 0], [0.004, 0.005], [0.0017, 0.009], [0, 0.010]],
		Kit.put(0, 0.058, -0.022, 0, -99), glaze, 0.0, 12)
	k.tint = RED
	for j in range(-1, 3):
		k.sphere(Vector3(0.0033, 0.0069 - absi(j) * 0.0007, 0.0039),
			Kit.put(0, 0.073 - j * j * 0.0012, -0.015 + j * 0.005, 0, 14), glaze, 12)


static func _duck(k: Kit, glaze: Material) -> void:
	_feet(k, glaze, true)
	k.tint = INK
	k.sphere(Vector3(0.010, 0.0045, 0.014), Kit.put(0, 0.037, 0.024, 0, -28), glaze, 14)
	var buff := Color("d6c7a8")
	_body(k, glaze, [
		[13, 0, 0, 5, buff], [14, 6.8, 9, 5, buff], [16, 11.3, 15.5, 5, buff],
		[19, 14.8, 21, 5, buff], [22, 17.1, 24.4, 5, buff],
		[24.7, 18.4, 26.2, 5, buff], [25, 18.46, 26.27, 5, RUSSET],
		[29, 19, 27, 4.8, RUSSET], [33, 18.7, 26.8, 3.8, RUSSET],
		[37, 17.2, 24.3, 1.3, RUSSET], [41, 15.3, 19, -3.5, RUSSET],
		[44, 13.5, 14, -8, RUSSET], [47.2, 11.5, 11.5, -10, RUSSET],
		[47.5, 11.35, 11.35, -10.2, IVORY], [51.5, 9.6, 9.6, -11.5, IVORY],
		[51.8, 9.52, 9.52, -11.6, JADE], [55, 9, 9, -12, JADE], [59, 9, 9, -13, JADE]])
	k.tint = JADE
	k.sphere(Vector3(0.013, 0.014, 0.013), Vector3(0, 0.064, -0.013), glaze, 20)
	k.tint = Color("bb6424")
	k.sphere(Vector3(0.0077, 0.0019, 0.0072), Vector3(0, 0.0583, -0.0247), glaze, 14)
	k.tint = HONEY
	k.sphere(Vector3(0.0082, 0.0026, 0.0076), Vector3(0, 0.0605, -0.0246), glaze, 16)
	for side: float in [-1.0, 1.0]:
		k.tint = INK
		k.sphere(Vector3(0.0007, 0.0005, 0.001), Vector3(side * 0.003, 0.0627, -0.026), glaze, 8)
		k.tint = HONEY
		k.sphere(0.0027, Vector3(side * 0.0094, 0.0665, -0.0211), glaze, 10)
		_eye(k, glaze, Vector3(side * 0.010, 0.0665, -0.0219), side)
		# The mallard's blue wing panel is edged in white on both sides.
		k.tint = Color("776758")
		k.sphere(Vector3(0.0065, 0.011, 0.021), Kit.put(side * 0.0157, 0.032, 0.009, 0, -12), glaze, 16)
		k.tint = IVORY
		k.sphere(Vector3(0.0025, 0.006, 0.012), Kit.put(side * 0.020, 0.032, 0.012, 0, -12), glaze, 14)
		k.tint = Color("2b507e")
		k.sphere(Vector3(0.0022, 0.004, 0.011), Kit.put(side * 0.021, 0.032, 0.012, 0, -12), glaze, 14)

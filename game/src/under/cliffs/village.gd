extends RefCounted
## Two pieces from a little porcelain village. The same gilt-edged foot
## carries the shepherd and his cottage. All the colours share one glaze.

const IVORY := Color(0.99, 0.93, 0.79)
const GOLD := Color(0.94, 0.68, 0.27)
const BLUE := Color(0.14, 0.31, 0.54)
const INK := Color(0.12, 0.13, 0.18)
const LEAF := Color(0.19, 0.43, 0.32)
const RED := Color(0.77, 0.21, 0.16)
const WOOD := Color(0.34, 0.18, 0.12)
const SKIN := Color(1.0, 0.79, 0.64)


static func draw(k: Kit, title: String, glaze: Material) -> void:
	if title != "china shepherd" and title != "china house": return
	var saved := k.tint
	var oval := Kit.HERE.scaled_local(Vector3(1.0, 1.0, 1.26))
	k.tint = IVORY
	k.lathe([[0, 0.001], [0.018, 0.001], [0.019, 0], [0.021, 0],
		[0.022, 0.0007], [0.0215, 0.002], [0.022, 0.004], [0.023, 0.005],
		[0.023, 0.006], [0.022, 0.007], [0.019, 0.0075], [0, 0.0075]], oval, glaze, 0.0, 28)
	k.tint = BLUE
	k.lathe([[0.0215, 0.0019], [0.0219, 0.0022], [0.0222, 0.004], [0.022, 0.0041]], oval, glaze, 0.0, 28)
	k.tint = GOLD
	k.lathe([[0.0228, 0.0049], [0.0232, 0.0051], [0.0232, 0.0059], [0.0229, 0.006]], oval, glaze, 0.0, 28)
	if title == "china shepherd": _shepherd(k, glaze)
	else: _cottage(k, glaze)
	k.tint = saved


static func _shepherd(k: Kit, glaze: Material) -> void:
	# Stand off centre to leave room for the crook. The boots turn out.
	const X := -0.003
	for side: float in [-1.0, 1.0]:
		var leg := Kit.put(X + side * 0.006, 0, 0.001, -side * 12.0)
		k.tint = WOOD
		k.sphere(Vector3(0.0046, 0.0036, 0.007), leg * Kit.put(0, 0.010, -0.0035), glaze, 10)
		k.lathe([[0.004, 0.009], [0.0036, 0.013], [0.004, 0.017], [0.0047, 0.0174],
			[0.0047, 0.019], [0.0035, 0.019]], leg, glaze, 0.0, 10)
		k.tint = IVORY
		k.lathe([[0.0038, 0.018], [0.0051, 0.021], [0.0054, 0.029]], leg, glaze, 0.0, 10)
	# Bell-shaped coat, gilt piping and three little buttons.
	var coat := Kit.put(X, 0, 0).scaled_local(Vector3(1.0, 1.0, 0.85))
	k.tint = BLUE
	k.lathe([[0, 0.025], [0.0138, 0.025], [0.0142, 0.026], [0.0135, 0.029],
		[0.0105, 0.037], [0.011, 0.043], [0.012, 0.047], [0.010, 0.050],
		[0.006, 0.052], [0, 0.052]], coat, glaze, 0.0, 16)
	k.tint = GOLD
	k.lathe([[0.0139, 0.0266], [0.0143, 0.0268], [0.014, 0.028], [0.0136, 0.0282]], coat, glaze, 0.0, 16)
	for p: Vector2 in [Vector2(0.032, -0.0105), Vector2(0.038, -0.0091), Vector2(0.044, -0.0096)]:
		k.sphere(0.0013, Vector3(X, p.x, p.y), glaze, 8)
	for side: float in [-1.0, 1.0]:
		var hand := Vector3(0.021, 0.043, -0.011) if side > 0 else Vector3(-0.012, 0.036, -0.011)
		var elbow := Vector3(X + side * 0.015, 0.037, -0.001)
		var cuff := elbow.lerp(hand, 0.77)
		k.tint = BLUE
		k.tube([Vector3(X + side * 0.007, 0.047, 0), elbow.lerp(Vector3(X, 0.049, 0), 0.33),
			elbow, cuff], [0.0046, 0.0053, 0.0046, 0.0038], Kit.HERE, glaze, false, 0, 10)
		k.tint = GOLD
		k.tube([elbow.lerp(cuff, 0.79), cuff, cuff.lerp(hand, 0.4)], [0.0041, 0.0042, 0.0031], Kit.HERE, glaze, false, 0, 10)
		k.tint = SKIN
		k.sphere(Vector3(0.0035, 0.0036, 0.0033), hand, glaze, 10)
	k.tint = RED
	k.lathe([[0.007, 0.049], [0.009, 0.050], [0.009, 0.052], [0.006, 0.054], [0.003, 0.055]], Vector3(X, 0, 0), glaze, 0.0, 14)
	k.tube([Vector3(X - 0.003, 0.051, -0.008), Vector3(X - 0.006, 0.047, -0.009),
		Vector3(X - 0.005, 0.042, -0.009)], [0.002, 0.0018, 0.0004], Kit.HERE, glaze, false, 0, 8)
	k.sphere(0.0027, Vector3(X - 0.003, 0.051, -0.008), glaze, 8)
	_face(k, glaze, X)
	# The crook curls back towards his hat, with a gilt ferrule at the foot.
	var hook := [Vector3(0.021, 0.006, -0.011)]
	for i in 15:
		var a := i * PI * 1.15 / 14.0
		hook.append(Vector3(0.0158 + 0.0052 * cos(a), 0.063 + 0.0052 * sin(a), -0.011))
	k.tint = Color(0.58, 0.31, 0.13)
	k.tube(hook, 0.00145, Kit.HERE, glaze, false, 1, 8)
	k.tint = GOLD
	k.lathe([[0.0019, 0.0055], [0.0019, 0.011], [0.0014, 0.0115]], Vector3(0.021, 0, -0.011), glaze, 0.0, 10)
	k.sphere(0.00185, hook.back(), glaze, 8)


static func _face(k: Kit, glaze: Material, x: float) -> void:
	k.tint = WOOD
	k.sphere(Vector3(0.0113, 0.0118, 0.0105), Vector3(x, 0.061, 0.003), glaze, 14)
	k.tint = SKIN
	k.sphere(Vector3(0.0105, 0.011, 0.010), Vector3(x, 0.0617, -0.0015), glaze, 18)
	k.sphere(Vector3(0.0015, 0.0017, 0.0016), Vector3(x, 0.061, -0.0114), glaze, 8)
	for side: float in [-1.0, 1.0]:
		k.tint = WOOD
		for j in 3:
			k.sphere(0.0034, Vector3(x + side * 0.0091, 0.057 + j * 0.005, -0.001 - j * 0.002), glaze, 8)
		k.tint = INK
		k.sphere(Vector3(0.0010, 0.0015, 0.0008), Vector3(x + side * 0.004, 0.063, -0.01055), glaze, 8)
		k.tint = Color(0.94, 0.49, 0.40)
		k.sphere(Vector3(0.002, 0.0014, 0.0007), Kit.put(x + side * 0.006, 0.0597, -0.0094, -side * 36.0, -10.0), glaze, 8)
	k.tint = RED
	k.tube([Vector3(x - 0.0023, 0.0587, -0.0107), Vector3(x, 0.0579, -0.0109),
		Vector3(x + 0.0023, 0.0587, -0.0107)], 0.00045, Kit.HERE, glaze, false, 0, 6)
	var hat := Kit.put(x, 0.068, 0, 0, -5.0, 5.0)
	k.tint = BLUE
	k.lathe([[0, 0], [0.013, 0], [0.016, 0.001], [0.016, 0.002], [0.011, 0.002],
		[0.010, 0.003], [0.009, 0.009], [0.007, 0.011], [0, 0.0115]], hat, glaze, 0.0, 20)
	k.tint = GOLD
	k.lathe([[0.010, 0.0025], [0.0104, 0.003], [0.010, 0.005], [0.0095, 0.0052]], hat, glaze, 0.0, 20)
	k.tint = RED
	k.sphere(Vector3(0.0024, 0.0048, 0.0018), hat * Kit.put(-0.009, 0.006, -0.005, 0, 0, 29.0), glaze, 10)


static func _cottage(k: Kit, glaze: Material) -> void:
	# Cream render under a steep red roof. Each course overlaps the one below it.
	k.tint = IVORY
	k.extrude([[-0.016, 0.007], [0.016, 0.007], [0.016, 0.044], [0, 0.064],
		[-0.016, 0.044]], 0.034, Kit.HERE, glaze, 0.0008)
	var saved := k.frame
	for side: float in [-1.0, 1.0]:
		k.frame = saved * Kit.put(0, 0.063, 0, 0, 0, side * 39.0)
		for i in 5:
			k.tint = RED.lerp(WOOD, 0.07 * (i % 3))
			k.box(Vector3(0.0036, 0.0077, 0.041), Vector3(side * (0.0008 + i * 0.00025), -0.028 + i * 0.0063, 0), glaze, 0.00055)
	k.frame = saved
	k.tint = RED
	k.tube([Vector3(0, 0.065, -0.0205), Vector3(0, 0.065, 0.0205)], 0.0024, Kit.HERE, glaze, false, 1, 10)
	k.tint = WOOD
	k.box(Vector3(0.008, 0.026, 0.009), Vector3(-0.009, 0.064, 0.009), glaze, 0.0005)
	k.tint = RED
	k.box(Vector3(0.010, 0.0038, 0.011), Vector3(-0.009, 0.077, 0.009), glaze, 0.0006)
	k.tint = INK
	k.box(Vector3(0.006, 0.0005, 0.007), Vector3(-0.009, 0.0789, 0.009), glaze, 0.0)
	# Both gables and the sides are painted, even when the piece tips over.
	for turn: float in [0.0, 180.0]:
		k.frame = saved * Kit.put(0, 0, 0, turn)
		k.tint = WOOD
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(0.0024, 0.037, 0.0026), Vector3(side * 0.0153, 0.025, -0.0163), glaze, 0.0)
			k.box(Vector3(0.002, 0.020, 0.0015), Kit.put(side * 0.0083, 0.049, -0.017, 0, 0, side * 32.0), glaze, 0.0)
		k.box(Vector3(0.032, 0.0028, 0.0016), Vector3(0, 0.041, -0.017), glaze, 0.0)
		_window(k, glaze, Vector3(0, 0.0475, -0.017), 0.009)
		if turn == 0.0: _porch(k, glaze)
		else: _window(k, glaze, Vector3(0, 0.025, -0.017), 0.016)
		k.frame = saved * Kit.put(0, 0, 0, turn + 90.0)
		k.tint = WOOD
		k.box(Vector3(0.002, 0.036, 0.002), Vector3(0, 0.025, -0.016), glaze, 0.0)
		k.box(Vector3(0.033, 0.003, 0.0016), Vector3(0, 0.035, -0.016), glaze, 0.0)
		for side: float in [-1.0, 1.0]:
			_window(k, glaze, Vector3(side * 0.008, 0.024, -0.016), 0.010)
	k.frame = saved


static func _window(k: Kit, glaze: Material, at: Vector3, size: float) -> void:
	k.tint = BLUE
	k.box(Vector3(size, size, 0.002), at, glaze, 0.0)
	k.tint = Color(1.0, 0.77, 0.36)
	for h: float in [-0.21, 0.21]:
		for v: float in [-0.21, 0.21]:
			k.box(Vector3(size * 0.32, size * 0.32, 0.0006), at + Vector3(h * size, v * size, -0.001), glaze, 0.0)
	k.tint = WOOD
	k.box(Vector3(size * 1.15, 0.0014, 0.003), at - Vector3.UP * size * 0.5, glaze, 0.0)


static func _porch(k: Kit, glaze: Material) -> void:
	k.tint = WOOD
	k.box(Vector3(0.018, 0.003, 0.007), Vector3(0, 0.0085, -0.020), glaze, 0.0006)
	k.tint = BLUE
	k.extrude([[-0.007, 0.009], [0.007, 0.009], [0.007, 0.027], [0.005, 0.031],
		[0, 0.033], [-0.005, 0.031], [-0.007, 0.027]], 0.002, Vector3(0, 0, -0.017), glaze, 0.0003)
	k.tint = GOLD
	k.sphere(0.0013, Vector3(0.004, 0.018, -0.0184), glaze, 8)
	k.box(Vector3(0.005, 0.005, 0.0006), Kit.put(0, 0.026, -0.018, 0, 0, 45.0), glaze, 0.0)
	# A rose climbing each jamb.
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var p := Vector3(side * (0.011 + 0.0015 * (i % 2)), 0.011 + 0.006 * i, -0.018)
			k.tint = LEAF
			k.sphere(Vector3(0.0038, 0.005, 0.0036), p, glaze, 10)
			k.tint = RED
			k.sphere(0.0019, p + Vector3(-side * 0.001, 0.001, -0.0033), glaze, 8)

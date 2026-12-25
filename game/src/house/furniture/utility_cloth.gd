class_name UtilityCloth
extends RefCounted
## Cloth uses continuous folded sheets with a back and a hem, rather than thin boxes.

const P := preload("res://src/house/furniture/utility_parts.gd")


static func towel(k: Kit, at: Transform3D, size: Vector2, color: Color) -> void:
	# Both lengths fold under at the front. Follow the cushion top down at
	# the sides, gathering the green towel's back corner beside the cream one.
	var green := at.origin.x < 0
	var phase := 0.4 if green else 2.0
	var fold := func(u: float, v: float) -> Vector3:
		var row := v * 22.0
		var along := minf(1.0, minf(row, 22.0 - row) / 9.0)
		var turn := clampf((row - 9.0) * 0.25, 0, 1) * PI
		var x := (u - 0.5) * size.x * 0.92 + 0.002 * sin(5.0 * along + phase)
		if green: x -= 0.05 * u * u * (1.0 - along)
		var z := (along - 0.5) * (size.y - 0.017) + 0.005 * sin(12.0 * u + phase)
		var point := at * Vector3(x, 0, z)
		var fx := clampf(absf(point.x) / 0.207, 0, 1)
		var fz := clampf(absf(point.z) / 0.149, 0, 1)
		var bed := 0.0355 + 0.0165 * sqrt(maxf(0, (1.0 - pow(fx, 2.6)) * (1.0 - pow(fz, 2.6))))
		var roll := 0.0065 + 0.0014 * sin(12.0 * u + phase + along) + 0.0006 * sin(7.0 * along + u)
		return Vector3(x, bed - at.origin.y + roll * (1.0 + cos(turn)), z + roll * sin(turn))
	k.sheet(18, 22, fold, at, P.mat(k, &"terry", color), Vector2(size.x, size.y * 2), 0.004)
	var trim := Color("eee0c8") if green else P.BLUE
	for stripe: Vector2 in [Vector2(0.0, 0.007), Vector2(0.018, 0.025), Vector2(0.028, 0.031)]:
		var band := func(u: float, v: float) -> Vector3:
			var row := lerpf(stripe.x, stripe.y, v) * 9.0 / (size.y - 0.017)
			var p: Vector3 = fold.call(u, floorf(row) / 22.0)
			var q: Vector3 = fold.call(u, (floorf(row) + 1.0) / 22.0)
			return p.lerp(q, row - floorf(row)) + Vector3.UP * 0.0008
		k.sheet(18, 1, band, at, P.mat(k, &"cotton", color.darkened(0.12) if stripe.x == 0 else trim), Vector2(size.x, stripe.y - stripe.x))


## Use the chord heights of the rendered rope, including at the four grips.
static func _height(x: float) -> float:
	var col := (x + 1.45) * 24.0 / 1.77
	var left := floorf(col)
	return 2.48 - 0.11 * lerpf(sin(left * PI / 24.0), sin((left + 1.0) * PI / 24.0), col - left)


static func line(root: Node3D) -> void:
	var k := Kit.new()
	var shade: Kit = Kit.new() if Kit.keep else null
	var cord: Array[Vector3] = []
	for i in 25:
		var x := lerpf(-1.45, 0.32, i / 24.0)
		cord.append(Vector3(x, _height(x), -4.08))
	var rope := P.mat(k, &"cotton", Color("ccc0a4"))
	k.tube(cord, 0.002, Kit.HERE, rope, false, 0, 6)
	k.rod(Vector3(-0.65, 2.43, -4.31), Vector3(0.25, 2.43, -4.31), 0.002, rope)
	if shade:
		shade.tube(cord, 0.002, Kit.HERE, rope, false, 0, 4)
		shade.box(Vector3(0.9, 0.004, 0.004), Vector3(-0.20, 2.43, -4.31), rope, 0)
	# A wall socket above the west door and one opposite. A short ceiling
	# drop at either end carries the second line behind the shirts.
	var brass := P.mat(k, &"brass")
	for s: float in [-1, 1]:
		var joint := Vector3(-1.45 if s < 0 else 0.32, 2.48, -4.08)
		var run := 0.09 if s < 0 else 0.02
		k.lathe([[0, -0.001], [0.006, 0], [0.006, 0.008], [0.004, 0.010], [0.004, run - 0.008],
				[0.012, run - 0.006], [0.017, run - 0.003], [0.017, run]],
				Kit.put(joint.x, joint.y, joint.z, 0, 0, -90 * s), brass, 0, 14)
		var suspension := Vector3(0.25 if s > 0 else -0.65, 2.43, -4.31)
		k.lathe([[0, -0.006], [0.006, -0.004], [0.006, 0.005], [0.0035, 0.009],
				[0.0035, 0.158], [0.008, 0.162], [0.016, 0.165], [0.016, 0.17]], suspension, brass, 0, 12)
		if shade: shade.box(Vector3(0.007, 0.17, 0.007), suspension + Vector3.UP * 0.085, brass, 0)
	_shirt(k, shade, -0.39, 0.45, 0.50, Color(0.73, 0.80, 0.77))
	_shirt(k, shade, 0.055, 0.31, 0.36, Color(0.85, 0.81, 0.70))
	for x: float in [-0.54, -0.34, -0.08, 0.15]:
		_sock(k, shade, x, Color(0.63, 0.67, 0.72) if x < -0.20 else Color(0.85, 0.80, 0.69))
	var laundry := k.build(root, "DryingClothes")
	if shade: laundry.set_meta(&"kit", shade)


## A continuous front from the pegged hem to the scoop neck. The sleeve
## roots share the lower five rows of the side seams with the body.
static func _shirt(k: Kit, shade: Kit, x: float, width: float, height: float, color: Color) -> void:
	var small := width < 0.4
	var phase := 1.7 if small else 0.2
	var tint := Color("a46246") if small else Color("577779")
	var f := Kit.put(x, _height(x), -4.08)
	var front := func(u: float, v: float) -> Vector3:
		var q := u * 2.0 - 1.0
		var top := _height(x + q * 0.29 * width) - f.origin.y
		top += 0.003 - 0.01 * maxf(0, 1.0 - q * q * 1.3)
		# Distribute the last ten collar segments around an arc. Ease the
		# scoop in below the chest so it doesn't pull the stripes to a point.
		var neck := clampf(q * 2.4, -1.0, 1.0) * PI * 0.5
		var shoulder := smoothstep(0.72, 1.0, v)
		var bottom := -height + 0.004 + 0.008 * q * q
		var y := lerpf(top, bottom, v) + 0.118 * height * cos(neck) * shoulder
		q += shoulder * (sin(neck) - neck * 2.0 / PI) / 2.4
		var fold := width * (0.018 * sin(q * 8.3 + phase + v * 2.0) + 0.0045 * sin(q * 14.0 - v * 3.0))
		var dx := q * (0.29 * width - 0.007 * sin(v * PI)) + 0.003 * v * sin(4 * v + phase)
		return Vector3(dx, y, lerpf(0.0026, fold, smoothstep(0.0, 0.32, v)))
	k.sheet(24, 15, front, f, P.mat(k, &"cotton", color), Vector2(0.58 * width, height), 0.002)
	if shade: shade.sheet(10, 3, front, f, Mats.of(&"cotton"), Vector2.ONE, 0.002)
	for s: float in [-1, 1]:
		var sleeve := func(u: float, v: float) -> Vector3:
			var out := u if s > 0 else 1.0 - u
			var edge := 1.0 if s > 0 else 0.0
			var row := mini(4, floori(v * 5.0))
			var a: Vector3 = front.call(edge, (10 + row) / 15.0)
			var b: Vector3 = front.call(edge, (11 + row) / 15.0)
			var root := a.lerp(b, v * 5.0 - row)
			var cuff := Vector3(s * width * (0.49 + v * 0.077), -height * (0.615 + v * 0.261), 0.006 * sin(v * 6.6 + phase + s))
			var p := root.lerp(cuff, out)
			p.y -= 0.008 * sin(out * PI)
			p.z += 0.004 * sin(out * TAU) * sin(v * 4.0 + s)
			return p
		k.sheet(6, 10, sleeve, f, P.mat(k, &"cotton", color), Vector2(width * 0.25, height * 0.29), 0.002)
		if shade: shade.sheet(2, 3, sleeve, f, Mats.of(&"cotton"), Vector2.ONE, 0.002)
		var cuff_band := func(u: float, v: float) -> Vector3:
			var start: Vector3 = sleeve.call(0.0 if s < 0 else 5.0 / 6.0, v)
			var end: Vector3 = sleeve.call(1.0 / 6.0 if s < 0 else 1.0, v)
			var t := u * 0.52 if s < 0 else 0.48 + u * 0.52
			return start.lerp(end, t) + Vector3.BACK * 0.0007
		k.sheet(1, 10, cuff_band, f, P.mat(k, &"cotton", tint), Vector2(0.009, height * 0.29))
		var grip := x + s * width * 0.255
		_peg(k, shade, Vector3(grip, _height(grip), -4.08))
	# Interpolate the same rows as the shirt, so even narrow woven bands follow the folds.
	_band(k, f, front, 0, 24, 0.0, 0.27, color.darkened(0.13))
	_band(k, f, front, 7, 10, 14.61, 15.0, tint)
	if small:
		_band(k, f, front, 0, 24, 8.02, 8.62, tint)
		_band(k, f, front, 0, 24, 9.0, 9.20, tint)


static func _band(k: Kit, f: Transform3D, front: Callable, start: int, count: int, low: float, high: float, tint: Color) -> void:
	var sampler := func(u: float, v: float) -> Vector3:
		var col := (start + u * count) / 24.0
		var a: Vector3 = front.call(col, floorf(low) / 15.0)
		var b: Vector3 = front.call(col, (floorf(low) + 1.0) / 15.0)
		return a.lerp(b, lerpf(low, high, v) - floorf(low)) + Vector3.BACK * 0.0009
	k.sheet(count, 1, sampler, f, P.mat(k, &"cotton", tint), Vector2(0.22 * count / 24.0, (high - low) * 0.028))


static func _sock(k: Kit, shade: Kit, x: float, color: Color) -> void:
	var warm := x > -0.2
	var trim := Color("9c614b") if warm else Color("405769")
	var tilt := 3.0 if x < -0.4 or x > 0.0 else -3.0
	var f := Kit.put(x, 2.43, -4.31, 0, 0, tilt)
	var outline := [Vector2(-0.027, 0.003), Vector2(0.027, 0.003), Vector2(0.026, -0.035),
			Vector2(0.020, -0.10), Vector2(0.022, -0.120), Vector2(0.028, -0.130),
			Vector2(0.064, -0.154), Vector2(0.071, -0.162), Vector2(0.072, -0.173),
			Vector2(0.067, -0.184), Vector2(0.057, -0.192), Vector2(0.049, -0.193),
			Vector2(-0.016, -0.171), Vector2(-0.026, -0.164), Vector2(-0.030, -0.153),
			Vector2(-0.029, -0.139), Vector2(-0.022, -0.109), Vector2(-0.026, -0.031)]
	k.extrude(outline, 0.006, f, P.mat(k, &"knit", color), 0.0017)
	# Contrast yarn turns the heel and rounds the toe. Ribbing and a narrow
	# double band pick out the two pairs independently of the room light.
	for piece: Array in [[Vector2(0.045, -0.1415), outline[6], outline[7], outline[8], outline[9], outline[10],
				outline[11], Vector2(0.030, -0.1865), Vector2(0.039, -0.169)],
			[outline[15], Vector2(-0.027, -0.131), Vector2(-0.012, -0.136), Vector2(-0.004, -0.145),
				Vector2(-0.003, -0.154), Vector2(-0.009, -0.173), outline[12], outline[13], outline[14]]]:
		k.extrude(piece, 0.007, f, P.mat(k, &"knit", trim), 0.0008)
	for i in 8:
		k.box(Vector3(0.0023, 0.017, 0.007), f * Kit.put(-0.0224 + 0.0064 * i, -0.008, 0), P.mat(k, &"knit", color.lightened(0.12)), 0)
	for band: Vector2 in [Vector2(-0.021, 0.005), Vector2(-0.028, 0.002)]:
		k.box(Vector3(0.0528, band.y, 0.0072), f * Kit.put(0, band.x, 0), P.mat(k, &"knit", trim), 0)
	if shade:
		shade.extrude([outline[0], outline[1], outline[5], outline[7], outline[9],
				outline[11], outline[12], outline[14]], 0.006, f, Mats.of(&"knit"), 0)
	_peg(k, shade, f.origin, true)


static func _peg(k: Kit, shade: Kit, at: Vector3, sock := false) -> void:
	# Two profiled birch halves close on the hem under a round seat for the
	# cord. The coil straddles the pivot, with a wire end on each handle.
	var grip := 0.0031 if sock else 0.0009
	var axis := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), at)
	for s: float in [-1, 1]:
		var lip := grip * s + (0.0 if sock else 0.0016)
		var jaw := [Vector2(lip, -0.009), Vector2(lip, -0.003), Vector2(0.0039 * s, 0),
				Vector2(0.0026 * s, 0.004), Vector2(0.0028 * s, 0.012), Vector2(0.0042 * s, 0.014),
				Vector2(0.0028 * s, 0.017), Vector2(0.0054 * s, 0.035), Vector2(0.0096 * s, 0.035),
				Vector2(0.008 * s, 0.022), Vector2(0.0073 * s, -0.006), Vector2(0.0056 * s, -0.009)]
		k.extrude(jaw, 0.009, axis, P.mat(k, &"birch"), 0.00045)
	var wire := [Vector3(-0.005, 0.022, -0.008), Vector3(-0.005, 0.016, -0.006)]
	for i in 21:
		var angle := (i * 0.25 + 1.0) * PI
		wire.append(Vector3(0.009 * (i / 20.0 - 0.5), 0.014 + 0.0032 * sin(angle), 0.0032 * cos(angle)))
	wire.append(Vector3(0.005, 0.016, 0.006))
	wire.append(Vector3(0.005, 0.022, 0.008))
	k.tube(wire, 0.00075, Transform3D(Basis.IDENTITY, at), P.mat(k, &"brushed_metal"), false, 0, 5)
	if shade: shade.box(Vector3(0.009, 0.044, 0.015), at + Vector3.UP * 0.013, Mats.of(&"birch"), 0)

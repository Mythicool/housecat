extends RefCounted
## Windfall at the outer edge of the root drifts. A separate small batch
## under the feeder keeps the thin prints out of the shadow maps.


static func make(root: Node3D, garden: Garden) -> void:
	var k := Kit.new()
	var m := Garden.mat(&"", Color.WHITE, 0.0, 1.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2361
	for centre: Vector2 in [Vector2(-8.37, 11.81), Vector2(1.92, 11.46), Vector2(6.62, 13.58)]:
		k.frame = _rest(garden, centre, rng.randf_range(0.85, 2.4))
		_twig(k, m, sin(centre.x * 7.0))
		# The same wind turns most of the tips east, with a few caught
		# crosswise against the stick. Leave the scratch approach clear.
		for i in 5:
			var spread := 0.074 + 0.007 * i * i
			var p := centre + Vector2.from_angle(2.4 * i + centre.x) * Vector2(spread, spread * 0.71)
			k.frame = _rest(garden, p, rng.randf_range(0.6, 2.5) + (PI if i == 2 else 0.0))
			_leaf(k, m, rng)
	# Just beyond the drooping tips of the lowest boughs.
	for p: Vector2 in [Vector2(-10.15, 12.98), Vector2(-10.09, 13.11),
			Vector2(10.67, 9.53), Vector2(10.72, 9.67), Vector2(10.81, 9.61)]:
		k.frame = _rest(garden, p, rng.randf() * TAU)
		_cone(k, m, rng.randf_range(0.78, 1.13))
	k.build(root, "Windfall")
	k = Kit.new()
	rng.seed = 2361
	_feeder(k, m, garden, rng)
	k.build(root, "SeedSpill", Kit.HERE, false)


## A tangent to the triangulated crust. The low points of each object
## sink a few millimetres into the snow.
static func _rest(garden: Garden, p: Vector2, angle: float) -> Transform3D:
	var x := garden.snow_level(p.x - 0.018, p.y) - garden.snow_level(p.x + 0.018, p.y)
	var z := garden.snow_level(p.x, p.y - 0.018) - garden.snow_level(p.x, p.y + 0.018)
	var normal := Vector3(x, 0.036, z).normalized()
	var b := Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, angle)
	return Transform3D(b, Vector3(p.x, garden.snow_level(p.x, p.y), p.y))


static func _twig(k: Kit, m: Material, bend: float) -> void:
	var fork := Vector3(0, 0.012, -0.024)
	var joint := Vector3(-0.008 + 0.012 * bend, 0.016, 0.048)
	k.tint = Color("654534")
	k.tube([Vector3(-0.021, -0.007, -0.145), fork, joint, Vector3(0.016, 0, 0.13)],
		[0.006, 0.0048, 0.003, 0.001], Kit.HERE, m, false, 0, 6)
	k.tint = Color("856044")
	k.tube([fork, Vector3(0.038, 0.020, 0.012), Vector3(0.065 + bend * 0.026, 0.033, 0.083)],
		[0.0035, 0.002, 0.0004], Kit.HERE, m, false, 0, 5)
	k.tube([joint, Vector3(-0.057, 0.029, 0.106 - 0.025 * bend)], [0.0026, 0.0004], Kit.HERE, m, false, 0, 5)
	# A strip of peeling bark on the thicker end.
	k.tint = Color("c5ac8f")
	k.tube([fork + Vector3(-0.007, -0.003, -0.041), fork + Vector3(-0.002, 0.005, -0.009)],
		[0.0057, 0.0022], Kit.HERE, m, false, 0, 5)


## Each lobe folds up at its edge. Lay a vein along the two diagonals
## from the midrib to its tip so the colour follows the curl exactly.
const LOBES := [0.04, 0.33, 0.55, 0.57, 0.33, 0.67, 0.89, 0.94, 0.51,
	0.81, 1.0, 0.97, 0.47, 0.64, 0.58, 0.30, 0.015]


static func _leaf(k: Kit, m: Material, rng: RandomNumberGenerator) -> void:
	var rust := Color("6c311f").lerp(Color("ba672e"), rng.randf())
	var length := rng.randf_range(0.077, 0.108)
	var width := length * rng.randf_range(0.24, 0.32)
	var roll := rng.randf_range(-0.5, 0.5)
	var spine := PackedVector3Array()
	for i in LOBES.size():
		var v := i / 16.0
		var h := (v - 0.43) * (v - 0.43) * length * 0.56 + 0.0006
		spine.append(Vector3(roll * h, h, (v - 0.5) * length))
	var rib := rust.lerp(Color("e4af65"), 0.64)
	for side: float in [-1.0, 1.0]:
		var blade := PackedVector3Array()
		for i in LOBES.size():
			var span := width * float(LOBES[i]) * rng.randf_range(0.94, 1.05)
			var lean := roll + 0.27 * sin(0.42 * i)
			for u: float in [0.0, 0.55, 1.0]:
				var lift := u * (0.34 * u + lean * side + 0.05 * cos(i * 1.6))
				blade.append(spine[i] + Vector3(side * u, lift, u * 0.32) * span)
		var buf: Kit.Buf = k._bufs[m]
		var offset := buf.c.size()
		k.sheet(2, 16, func(u: float, v: float) -> Vector3:
			return blade[roundi(v * 16) * 3 + roundi(u * 2)], Kit.HERE, m)
		for i in blade.size():
			var tone := rust.darkened(rng.randf_range(0.05, 0.21))
			buf.c[offset + i] = tone.lerp(rib, 0.18 if i % 3 == 2 else 0.0)
		k.tint = rib
		for i in [3, 7, 11, 14]:
			var j := (int(i) - 2) * 3
			_vein(k, m, blade[j], blade[j + 4], 0.0006, 0.00042)
			_vein(k, m, blade[j + 4], blade[j + 8], 0.00042, 0.00008)
	for i in 16:
		_vein(k, m, spine[i], spine[i + 1], 0.00095 - 0.00005 * i, 0.00090 - 0.00005 * i)
	k.tube([Vector3(0, -0.002, -length * 0.74), spine[0]], [0.0008, 0.0011], Kit.HERE, m, false, 0, 4)


static func _vein(k: Kit, m: Material, a: Vector3, b: Vector3, w: float, end: float) -> void:
	var side := Vector3.UP.cross(b - a).normalized()
	a.y += 0.00032
	b.y += 0.00032
	k.quad(a - side * w, a + side * w, b + side * end, b - side * end, m)


## Overlapping scales in staggered whorls around a tapered dark core.
static func _cone(k: Kit, m: Material, size: float) -> void:
	var base := Vector3(0, 0.015, -0.043) * size
	var step := Vector3(0, -0.0011, 0.010) * size
	k.tint = Color("291912")
	k.tube([base - step * 0.3, base, base + step * 2, base + step * 6, base + step * 8.7],
		[0.0, 0.012 * size, 0.015 * size, 0.010 * size, 0.0], Kit.HERE, m, false, 0, 8)
	for i in 8:
		var r := (0.009 + 0.014 * sin(0.39 * i + 0.55)) * size
		for j in 10:
			var ray := Vector3.RIGHT.rotated(Vector3.BACK, j * TAU / 10 + 0.36 * i)
			if ray.y < -0.76: continue
			var half := ray.cross(Vector3.BACK) * (r * 0.30)
			var a := base + step * i + ray * r * 0.40
			var b := base + step * (i + 0.91 + 0.08 * sin(j * 3.8 + i)) + ray * r
			var ridge := b + ray * (0.09 * r) + step * 0.27
			var shade := Color("442619").lerp(Color("774328"), 0.45 + 0.38 * sin(i * 8.1 + j))
			k.tint = shade.darkened(0.16)
			k.quad(a - half * 0.55, a, ridge, b - half, m)
			k.tint = shade
			k.quad(a, a + half * 0.55, b + half, ridge, m)
			k.tint = shade.lerp(Color("ac754a"), 0.42)
			var lip := b + step * 0.56 - ray * 0.001
			k.quad(b - half, ridge, lip, lip - half * 0.51, m)
			k.quad(ridge, b + half, lip + half * 0.51, lip, m)


## First surface in SeedSpill. The tight inner edge follows the square
## metal sleeve. Wind has scoured the east side almost flush with the lawn.
static func _post_drift(k: Kit, m: Material, garden: Garden, post: Vector2) -> void:
	k.sheet(32, 8, func(u: float, v: float) -> Vector3:
		var angle := -TAU * u
		var ray := Vector2.from_angle(angle)
		var local := ray.rotated(0.4)
		var wall := 0.038 / maxf(absf(local.x), absf(local.y))
		var lee := 0.5 - 0.38 * ray.x + 0.28 * ray.y
		var ripple := sin(3.0 * angle + 0.4) + 0.5 * cos(5.0 * angle)
		var edge := 0.096 + 0.055 * lee + 0.006 * ripple
		var p := post + ray * lerpf(wall - 0.009, edge, v)
		var crest := 0.006 + 0.017 * lee + 0.002 * ripple
		var h := lerpf(0.002, crest, smoothstep(0.08, 0.38, v))
		h = lerpf(h, -0.003, smoothstep(0.38, 0.96, v))
		return Vector3(p.x, garden.snow_level(p.x, p.y) + h, p.y), Kit.HERE, m)
	var buf: Kit.Buf = k._bufs[m]
	var normal := _rest(garden, post, 0.0).basis.y
	for i in buf.v.size():
		var d := (Vector2(buf.v[i].x, buf.v[i].z) - post).rotated(0.4)
		var gap := maxf(absf(d.x), absf(d.y)) - 0.038
		buf.c[i] = Color("708299").lerp(Color("e7ecf4"), smoothstep(-0.004, 0.031, gap))
		var blend := smoothstep(0.52, 0.82, buf.uv[i].y - buf.uv[0].y)
		buf.n[i] = buf.n[i].lerp(normal, blend).normalized()


static func _feeder(k: Kit, m: Material, garden: Garden, rng: RandomNumberGenerator) -> void:
	var post := Vector2(Garden.FEEDER.x, Garden.FEEDER.z)
	_post_drift(k, m, garden, post)
	for i in 32:
		var ray := Vector2.from_angle(rng.randf_range(-0.45, 1.63))
		var p := post + ray * rng.randf_range(0.135, 0.35)
		k.frame = _rest(garden, p, rng.randf() * TAU)
		k.frame.origin.y -= 0.0003 + 0.00015 * (i % 4)
		var a := Vector3(0, -0.0004, -0.005)
		var b := Vector3(0, 0.0025, -0.001)
		var c := Vector3(0, 0.0006, rng.randf_range(0.005, 0.009))
		var shell := Color("382c26").lerp(Color("947044"), rng.randf())
		for side: float in [-1.0, 1.0]:
			k.tint = shell.lightened(0.29 if side > 0 and i % 3 == 0 else 0.0)
			k.quad(a, Vector3(0.002 * side, 0, -0.003), Vector3(0.003 * side, 0.0005, 0.001), b, m)
			k.quad(b, Vector3(0.003 * side, 0.0005, 0.001), c + Vector3.RIGHT * side * 0.0004, c, m)
	# Paired hops toward the seed, three toes forward and one pointing back.
	for i in 4:
		var pair := post + Vector2(0.175 + 0.043 * sin(i * 1.4), 0.67 - 0.121 * i)
		for side: float in [-1.0, 1.0]:
			var p := pair + Vector2(0.018, 0.006 * sin(1.8 * i)) * side
			k.frame = _rest(garden, p, 0.24 - 0.18 * side - 0.54 * cos(i * 1.4))
			for angle: float in [-0.80, 0.0, 0.80, PI]:
				var d := Vector3.FORWARD.rotated(Vector3.UP, angle)
				var tip := d * (0.021 if angle == 0.0 else 0.014) + Vector3.UP * 0.00065
				var w := Vector3.UP.cross(d) * 0.0018
				var heel := Vector3.UP * 0.0009
				k.tint = Color("879bb1")
				k.quad(heel - w, heel + w, tip + w * 0.23, tip - w * 0.23, m)

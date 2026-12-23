class_name PropPlants
extends RefCounted
## Small plants for pots. s: size number of the pot (see PropWalls: the rim has a radius of s * 1.05, the soil lies at s * 1.55). The same mesh is the plant that lies on the floor when the pot is broken.

## One material for all leaves, the colour of each leaf is in its corners. A material for every shade would make 20 surfaces out of one plant.
static func _m(k: Kit, name: String, c := Color.WHITE) -> Material:
	k.tint = c
	return Mats.of(name)


static func grow(k: Kit, plant: String, s: float, o: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(plant) + int(s * 1000.0)
	var y := s * 1.55
	k.lathe([[0.0, s * 0.35], [s * 0.60, s * 0.36], [s * 0.86, y - 0.004], [s * 0.70, y + 0.002], [0.0, y + 0.004]], Kit.HERE, _m(k, "soil"), 0.0, 20)
	if plant.contains("cactus"): _cactus(k, s, y, r)
	elif plant.contains("succulent"): _rosette(k, s, y, r)
	elif plant.contains("ivy") or plant.contains("pothos"): _trail(k, s, y, r, o)
	elif plant.contains("fern"): _fern(k, y, r, float(o.get("spread", s * 3.4)), float(o.get("height", s * 5.0)) - y)
	elif plant in ["basil", "chives", "parsley"]: _herb(k, plant, s, y, r)
	else: _grass(k, s, y, r)
	k.tint = Color.WHITE


static func _cactus(k: Kit, s: float, y: float, r: RandomNumberGenerator) -> void:
	var skin := _m(k, "leaf", Color(0.62, 0.80, 0.55))
	var h := s * 2.1
	var ribs := []
	for i in 20:
		var a := TAU * i / 20.0
		var w := s * (0.52 if i % 2 == 0 else 0.44)
		ribs.append(Vector2(cos(a) * w, sin(a) * w))
	k.sheet(40, 12, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var bulge := sin(PI * minf(0.12 + v * 0.88, 1.0)) * 0.65 + 0.35 * sqrt(maxf(1.0 - v, 0.0))
		var w := s * 0.56 * bulge * (1.0 + 0.09 * cos(a * 10.0))
		return Vector3(cos(-a) * w, y + v * h, sin(-a) * w), Kit.HERE, skin, Vector2(0.2, 0.1))
	for i in 60:
		var a := TAU * (i % 10) / 10.0
		var v := 0.1 + 0.8 * (i / 10) / 6.0
		var w := s * 0.61 * (sin(PI * minf(0.12 + v * 0.88, 1.0)) * 0.65 + 0.35 * sqrt(1.0 - v))
		var p := Vector3(cos(-a) * w, y + v * h, sin(-a) * w)
		for j in 2: k.rod(p, p + Vector3(cos(-a) * 0.006, r.randf_range(-0.004, 0.005), sin(-a) * 0.006), [0.0004, 0.0001], _m(k, "plastic", Color(0.92, 0.88, 0.72)), 0)
	k.sphere(Vector3(s * 0.16, s * 0.12, s * 0.16), Vector3(0, y + h, 0), _m(k, "gloss", Color(0.86, 0.22, 0.34)), 10)


static func _leaf(k: Kit, at: Transform3D, long: float, wide: float, droop: float, color: Color, mat := "leaf") -> void:
	k.sheet(3, 6, func(u: float, v: float) -> Vector3:
		var side := (u - 0.5) * 2.0
		var w := wide * 0.5 * pow(sin(PI * clampf(v * 0.90 + 0.07, 0.0, 1.0)), 0.75)
		return Vector3(side * w, absf(side) * w * 0.28 - droop * v * v * long, -v * long), at, _m(k, mat, color), Vector2(wide, long))


static func _rosette(k: Kit, s: float, y: float, r: RandomNumberGenerator) -> void:
	for ring in 4:
		var n: int = [9, 8, 6, 4][ring]
		for i in n:
			var a := 360.0 * i / n + ring * 23.0
			var tilt := [12.0, 32.0, 52.0, 72.0][ring] as float
			_leaf(k, Kit.put(0, y + 0.004 + ring * s * 0.13, 0, a + r.randf_range(-5, 5)) * Kit.put(0, 0, -s * 0.06, 0, tilt), s * (0.95 - ring * 0.16), s * 0.42, -0.25, Color(0.60 + ring * 0.05, 0.86, 0.72))


static func _trail(k: Kit, s: float, y: float, r: RandomNumberGenerator, o: Dictionary) -> void:
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var fall := s * r.randf_range(0.8, 2.4)
		var pts := [Vector3(0, y, 0) + d * s * 0.3, Vector3(0, y + s * 0.9, 0) + d * s * 0.8, Vector3(0, y + s * 0.5, 0) + d * s * 1.45, Vector3(0, maxf(y - fall, 0.012), 0) + d * s * 1.75]
		k.tube(pts, [0.0012, 0.0008], Kit.HERE, _m(k, "leaf", Color(0.55, 0.62, 0.40)), true, 0, 4)
		for j in 7:
			var q: Vector3 = (pts[1] as Vector3).lerp(pts[2], j / 3.0) if j < 3 else (pts[2] as Vector3).lerp(pts[3], (j - 3) / 3.0)
			_leaf(k, Kit.put(q.x, q.y, q.z, rad_to_deg(-a) - 90.0 + r.randf_range(-70, 70), r.randf_range(-35, 25)), s * r.randf_range(0.42, 0.62), s * 0.44, 0.3, Color(0.75, 0.95, 0.66).lerp(Color(0.92, 0.98, 0.80), r.randf() * 0.5))


static func _fern(k: Kit, y: float, r: RandomNumberGenerator, spread: float, high: float) -> void:
	for i in 22:
		var a := i * 2.39996
		var d := Vector3(cos(a), 0, sin(a))
		var far := spread * r.randf_range(0.55, 1.0)
		var up := high * r.randf_range(0.55, 1.0) * (1.15 - 0.6 * far / spread)
		var p := func(t: float) -> Vector3: return Vector3(0, y, 0) + d * far * (t * 0.55 + t * t * 0.45) + Vector3(0, up * (1.9 * t - 1.35 * t * t), 0)
		var pts := []
		for j in 7: pts.append(p.call(j / 6.0))
		k.tube(pts, [0.0017, 0.0005], Kit.HERE, _m(k, "leaf", Color(0.45, 0.55, 0.30)), true, 0, 4)
		var n := int(clampf(far / 0.016, 8, 22))
		for j in range(2, n):
			var t := float(j) / n
			var q: Vector3 = p.call(t)
			var w := 0.050 * sin(PI * pow(t, 0.7)) + 0.010
			for side: float in [-1.0, 1.0]:
				_leaf(k, Kit.put(q.x, q.y, q.z, rad_to_deg(-a) - 90.0 + side * 74.0, -14.0), w * minf(spread / 0.3 + 0.25, 1.2), 0.013, 0.25, Color(0.70, 0.95, 0.52).lerp(Color(0.85, 1.0, 0.62), t))


static func _herb(k: Kit, plant: String, s: float, y: float, r: RandomNumberGenerator) -> void:
	if plant == "chives":
		for i in 70:
			var a := i * 2.4
			var d := Vector3(cos(a), 0, sin(a)) * s * 0.7 * sqrt(r.randf())
			k.rod(Vector3(0, y, 0) + d, Vector3(0, y + s * r.randf_range(2.0, 3.4), 0) + d * r.randf_range(1.4, 2.4), [0.0013, 0.0005], _m(k, "leaf", Color(0.62, 0.95, 0.50)), 0)
		return
	for i in 14:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a)) * s * r.randf_range(0.2, 0.9)
		var top := Vector3(0, y + s * r.randf_range(1.3, 2.7), 0) + d * 1.35
		k.tube([Vector3(0, y, 0) + d * 0.6, top], [0.0016, 0.0010], Kit.HERE, _m(k, "leaf", Color(0.7, 0.95, 0.55)), true, 0, 4)
		for j in 6:
			var small := plant == "parsley"
			_leaf(k, Kit.put(top.x, top.y - j / 2 * s * 0.42, top.z, rad_to_deg(a) + j * 180.0 + j / 2 * 90.0, 18.0 - j * 4.0), s * (0.42 if small else 0.62), s * (0.30 if small else 0.40), 0.35, Color(0.62, 1.0, 0.45).lerp(Color(0.80, 1.0, 0.55), r.randf()))


static func _grass(k: Kit, s: float, y: float, r: RandomNumberGenerator) -> void:
	for i in 26: _leaf(k, Kit.put(0, y, 0, i * 137.5) * Kit.put(0, 0.004, 0, 0, 74.0 - i * 1.9), s * r.randf_range(2.2, 3.3), s * 0.34, 0.75, Color(0.8, 1.0, 0.65))

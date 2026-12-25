class_name CallerHair
extends RefCounted
## Hair for the two people who ring the bell, combed here and drawn by the shader of Robin's hair.
##   short(m)   Pat: short, gray at the sides, flat below the cap, a moustache like a broom, strong brows
##   tight(m)   Alex: every single hair combed back and tied into a knot. Not one hangs loose

const ROWS := HumanHair.ROWS
const KNOT := Vector3(0.0, 44.0, 181.0)       ## middle of the knot, millimetres from the middle between the eyes

static var _rng := RandomNumberGenerator.new()


static func _begin(seed_: int) -> void:
	_rng.seed = seed_
	HumanHair._rng.seed = seed_
	for l: Variant in [HumanHair._v, HumanHair._n, HumanHair._t, HumanHair._c, HumanHair._uv, HumanHair._uv2, HumanHair._root, HumanHair._bones, HumanHair._weights, HumanHair._ids]: l.clear()


# =====================================================================  Pat

static func short(m: SdfMesher) -> Array:
	_begin(41)
	var tries := 0
	var many := 0
	while many < 820 and tries < 9000:
		tries += 1
		var root := HumanHair._on_skull(tries)
		if HumanHair.scalp(root) < _rng.randf_range(-1.0, 4.0): continue
		many += 1
		var l := _bristle(root)
		HumanHair._strip(l)
		for k in 2: HumanHair._loose(l)
	for s: float in [-1.0, 1.0]:                          # whiskers before the ears
		for i in 34:
			var p := HumanHair._down(Vector3(s * 70.0, _rng.randf_range(-34.0, 6.0), _rng.randf_range(50.0, 63.0)))
			var l := _bristle(p)
			HumanHair._strip(l)
	_moustache(m)
	for s: float in [-1.0, 1.0]:
		for i in 26:
			var t := _rng.randf()
			var x := 9.0 + 42.0 * t
			_brow(Vector3(x * s, HumanHair.brow_y(x) + _rng.randf_range(-2.5, 3.0), lerpf(-19.0, -4.0, t * t)), s, t)
	return HumanHair.finish(m)


## Lies close to the head, away from the crown, down at the sides.
static func _bristle(root: Vector3) -> Dictionary:
	var n := HumanHair._out(root)
	var away := root - HumanHair.CROWN
	var dir := (away - n * away.dot(n)).normalized()
	dir = dir.lerp(Vector3(0.0, -1.0, 0.30), smoothstep(40.0, 66.0, absf(root.x)) * 0.8)
	dir = (dir - n * dir.dot(n) + n.cross(dir) * _rng.randfn(0.0, 0.20)).normalized()
	var long := _rng.randf_range(13.0, 25.0) * lerpf(0.7, 1.0, smoothstep(-40.0, 50.0, root.y))
	return _along_head(root, dir, long, 2.2 + 2.6 * _rng.randf(), _rng.randf_range(3.2, 5.6))


## A strip that starts at a root and slides over the head.
static func _along_head(root: Vector3, dir: Vector3, long: float, high: float, wide: float) -> Dictionary:
	var way: Array[Vector3] = []
	var outs: Array[Vector3] = []
	var p := root - HumanHair._out(root) * 1.6
	var step := long / (ROWS - 1)
	for i in ROWS:
		var s := i / (ROWS - 1.0)
		way.append(p)
		var o := HumanHair._out(p)
		outs.append(o)
		dir = (dir - o * dir.dot(o) * 0.9).normalized()
		p += dir * step
		var d := HumanHair._head(p) - lerpf(0.4, high, smoothstep(0.0, 0.5, s))
		p -= HumanHair._out(p) * d * (1.0 if d < 0.0 else 0.6)
	return {"way": way, "out": outs, "wide": wide, "roll": _rng.randfn(0.0, 0.25), "id": _rng.randf(), "deep": _rng.randf_range(0.55, 1.0)}


static func _moustache(m: SdfMesher) -> void:
	var a := m.dots({"part": 54, "bounds": CallerMake.SPECS.moustache.bounds, "cell": 0.0026})
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var p := v[i] * 1000.0 - HumanHair.MID
		if n[i].z > 0.35: continue                            # the side on the lip
		var side := signf(p.x) if absf(p.x) > 1.5 else [-1.0, 1.0].pick_random() as float
		var far := smoothstep(4.0, 40.0, absf(p.x))
		var dir := Vector3(side * lerpf(0.28, 0.95, far), lerpf(-1.0, -0.55, far), -0.12)
		dir = (dir - n[i] * dir.dot(n[i])).normalized()
		var long := _rng.randf_range(12.0, 19.0) * lerpf(1.0, 0.85, far)
		var pts: Array[Vector3] = []
		for k in 6:
			var s := k / 5.0
			pts.append(p + (dir * s + n[i] * (0.20 * s - 0.16 * s * s) + Vector3(0.0, -0.18, 0.10) * s * s) * long)
		for q in 3:
			var off := Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.2, 1.2), _rng.randf_range(-0.5, 0.5))
			var moved: Array[Vector3] = []
			for x in pts: moved.append(x + off)
			HumanHair._ribbon(moved, n[i], 1.0, _rng.randf_range(0.22, 0.40), _rng.randf_range(0.70, 1.0), _rng.randf(), 0.05)


static func _brow(p: Vector3, side: float, t: float) -> void:
	var n := Vector3(side * lerpf(0.05, 0.6, t), 0.25, -1.0).normalized()
	var dir := Vector3(side, lerpf(0.60, -0.25, t) + _rng.randfn(0.0, 0.20), 0.0)
	dir = (dir - n * dir.dot(n)).normalized()
	var long := _rng.randf_range(9.0, 15.0)
	var pts: Array[Vector3] = []
	for k in 6:
		var s := k / 5.0
		pts.append(p + (dir * s + n * (0.26 + 0.25 * s) * s + Vector3(0, -0.25, 0) * s * s) * long)
	for q in 4:
		var off := Vector3(_rng.randf_range(-1.4, 1.4), _rng.randf_range(-1.2, 1.2), 0.0)
		var moved: Array[Vector3] = []
		for x in pts: moved.append(x + off)
		HumanHair._ribbon(moved, n, 1.0, 0.30, 1.0, _rng.randf(), 0.05)


# =====================================================================  Alex

static func tight(m: SdfMesher) -> Array:
	_begin(77)
	var tries := 0
	var many := 0
	while many < 760 and tries < 9000:
		tries += 1
		var root := HumanHair._on_skull(tries)
		if HumanHair.scalp(root) < _rng.randf_range(0.0, 2.0) - 8.0 * smoothstep(35.0, 5.0, root.z): continue          # the skin paints its hairline softly: the strips begin before it
		many += 1
		HumanHair._strip(_pulled(root))
	for i in 300:                                             # the line of the forehead and the temples is closed
		var a := lerpf(-1.25, 1.25, i / 299.0)
		var root := HumanHair._down(Vector3(sin(a) * 74.0, 50.0 - 26.0 * absf(sin(a)) + _rng.randf_range(0.0, 13.0), 40.0 - cos(a) * 52.0))
		if HumanHair.scalp(root) > -10.0: HumanHair._strip(_pulled(root))
	# the knot: strips that are wound around a ball
	for i in 150:
		var tilt := _rng.randf_range(-0.55, 0.55)
		var start := _rng.randf() * TAU
		var r := _rng.randf_range(19.0, 24.5)
		var axis := Vector3(0.25, 0.30, 1.0).normalized().rotated(Vector3.RIGHT, tilt)
		var x := axis.cross(Vector3.UP).normalized()
		var y := axis.cross(x)
		var shift := _rng.randf_range(-0.85, 0.85)
		var way: Array[Vector3] = []
		var outs: Array[Vector3] = []
		for k in ROWS:
			var w := start + k / (ROWS - 1.0) * 2.1
			var o := (x * cos(w) + y * sin(w)) * sqrt(maxf(1.0 - shift * shift, 0.05)) + axis * shift * (1.0 - 0.10 * k / 8.0)
			outs.append(o.normalized())
			way.append(KNOT + o * r)
		HumanHair._strip({"way": way, "out": outs, "wide": _rng.randf_range(3.5, 6.0), "roll": _rng.randfn(0.0, 0.12), "id": _rng.randf(), "deep": smoothstep(18.0, 25.0, r)})
	return HumanHair.finish(m)


## From the root over the head to the knot, on the shortest way.
static func _pulled(root: Vector3) -> Dictionary:
	var way: Array[Vector3] = []
	var outs: Array[Vector3] = []
	var high := _rng.randf_range(2.6, 5.2)
	var end := KNOT + Vector3(_rng.randfn(0.0, 7.0), _rng.randfn(0.0, 7.0), -20.0)
	var lift := smoothstep(30.0, -20.0, root.y) * smoothstep(100.0, 84.0, root.z) * 40.0          # above the ear, not through it
	for i in ROWS:
		var s := pow(i / (ROWS - 1.0), 1.65)                  # short steps at the forehead, or the strips cut through the round skull
		var p := (root + HumanHair._out(root) * 0.15).lerp(end, s) + Vector3.UP * lift * sin(PI * s)
		if s < 0.97:
			for k in 6:
				var d := HumanHair._head(p) - lerpf(2.0, high + 1.4, smoothstep(0.0, 0.06, s))          # the real forehead is up to 2 mm higher than _head() says
				p -= HumanHair._out(p) * d * (1.0 if d < 0.0 else 0.35 * (1.0 - s))
		way.append(p)
		outs.append(HumanHair._out(p))
	return {"way": way, "out": outs, "wide": _rng.randf_range(4.0, 7.0), "roll": _rng.randfn(0.0, 0.08), "id": _rng.randf(), "deep": _rng.randf_range(0.7, 1.0)}

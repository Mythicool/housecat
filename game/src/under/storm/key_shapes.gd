extends RefCounted
## Forty lost keys on one ring, each one different: skeleton keys, door keys with a ragged edge, clock keys with wings, car keys in black plastic, tiny ones of diaries. One mesh for all of them.
## A key hangs from the origin of its frame: x away from the middle of the ring, y up, z along the ring. The alpha of its colour is its number, so the shader (storm_keys.gdshader) can swing each one alone.

const COUNT := 40
const RING := 1.7                ## radius of the ring, metres
const THICK := 0.055             ## from the pivot to the crown of the wire
const NONE := 1.0                ## alpha of what is no key

const BRASS := Color(0.80, 0.58, 0.27)
const PALE := Color(0.84, 0.70, 0.44)
const STEEL := Color(0.62, 0.62, 0.61)
const IRON := Color(0.27, 0.235, 0.21)
const COPPER := Color(0.68, 0.39, 0.25)
const METALS: Array[Color] = [BRASS, STEEL, BRASS, IRON, PALE, STEEL, COPPER, IRON]


## Everything that swings as one piece: the ring and its keys. Only arithmetic, for another core.
static func all(k: Kit, mat: Material) -> void:
	k.tint = Color(0.72, 0.50, 0.23, NONE)
	# One continuous length of spring wire, with both cut ends between keys.
	# Both turns must fit through the little diary keys, even upside down.
	var wire := THICK * 0.5
	var coil := []
	for j in 4 * COUNT - 3:
		var slot := (j - 1) * 0.5
		var a := TAU * slot / COUNT
		var y := wire * (1.0 - 2.0 * smoothstep(COUNT - 2.0, COUNT - 1.0, slot))
		coil.append(Vector3(cos(a) * RING, y, sin(a) * RING))
	k.tube(coil, wire, Kit.HERE, mat, false, 1, 14)
	for i in COUNT:
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + i * 17
		k.frame = place(i)
		k.tint = Color(METALS[(i * 5 + i / 8) % METALS.size()] * rng.randf_range(0.86, 1.10), i / 255.0)
		match i % 5:
			0: _skeleton(k, mat, rng, i)
			1, 3: _door(k, mat, rng, i)
			2:
				if i % 4 == 2: _car(k, mat, rng)
				else: _skeleton(k, mat, rng, i)
			4:
				if i % 3 == 0: _clock(k, mat, rng)
				else: _small(k, mat, rng)
	k.frame = Kit.HERE


static func angle(i: int) -> float: return i * TAU / COUNT


static func place(i: int) -> Transform3D:
	var out := Vector3(cos(angle(i)), 0.0, sin(angle(i)))
	return Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), out * RING)


## A bent rod in the plane of the key.
static func _bow(k: Kit, mat: Material, c: Vector2, r: Vector2, thick: float, n := 28) -> void:
	var p := []
	for i in n + 1: p.append(Vector3(c.x + sin(i * TAU / n) * r.x, c.y + cos(i * TAU / n) * r.y, 0.0))
	k.tube(p, thick, Kit.HERE, mat, false, 0, 12)


## The old ones with a round shaft and a bit. Four sorts of bows.
static func _skeleton(k: Kit, mat: Material, rng: RandomNumberGenerator, i: int) -> void:
	var t := rng.randf_range(0.030, 0.042)
	var top := THICK + t
	var end := 0.0
	match i % 4:
		0:          # oval
			_bow(k, mat, Vector2(0, top - 0.17), Vector2(0.125, 0.17), t)
			end = top - 0.34
		1:          # clover
			_bow(k, mat, Vector2(0, top - 0.105), Vector2(0.105, 0.105), t * 0.9)
			for s: float in [-1.0, 1.0]: _bow(k, mat, Vector2(s * 0.130, top - 0.275), Vector2(0.092, 0.092), t * 0.9)
			end = top - 0.34
			k.sphere(t * 1.5, Vector3(0, end + 0.09, 0), mat, 14)
		2:          # heart
			var p := []
			for j in 41:
				var a := j * TAU / 40.0
				# At a = 0 the cleft touches the top wire. At PI the
				# point meets the shaft, 22 profile units below it.
				var h := 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)
				p.append(Vector3(0.158 * pow(sin(a), 3.0), top + 0.01035 * (h - 5.0), 0.0))
			k.tube(p, t * 0.9, Kit.HERE, mat, false, 0, 12)
			end = top - 0.01035 * 22.0
		3:          # round, with a crown on top of it
			_bow(k, mat, Vector2(0, top - 0.145), Vector2(0.145, 0.145), t)
			for s: float in [-1.0, 1.0]: k.sphere(t * 1.25, Vector3(s * 0.165, top - 0.145, 0), mat, 12)
			end = top - 0.29
	var long := rng.randf_range(0.46, 0.78)
	var r := t * rng.randf_range(0.95, 1.15)
	# collar, shaft, collar, tip, on one lathe. It is turned upside down, so the profile runs from the tip to the bow
	k.lathe([[0.0, 0.0], [r * 0.55, 0.0], [r * 0.75, 0.012], [r, 0.03], [r, long * 0.80], [r * 1.35, long * 0.81], [r * 1.35, long * 0.84], [r, long * 0.85], [r, long * 0.91],
		[r * 1.75, long * 0.925], [r * 1.75, long * 0.955], [r * 1.1, long * 0.97], [r * 0.9, long + 0.01]], Vector3(0, end - long, 0), mat, 0.004, 18)
	# the bit: a plate with cuts, each one other
	var wide := rng.randf_range(0.15, 0.22)
	var high := rng.randf_range(0.15, 0.20)
	var y := end - long + 0.05
	var cuts := rng.randi_range(2, 4)
	var o := [Vector2(r * 0.6, y), Vector2(r + wide * 0.45, y)]
	var step := high / (cuts * 2.0 + 1.0)
	for c in cuts * 2 + 1:
		var x := r + wide if c % 2 == 0 else r + wide * rng.randf_range(0.42, 0.68)
		o.append(Vector2(x, y + c * step + (0.0 if c == 0 else 0.001)))
		o.append(Vector2(x, y + (c + 1) * step))
	o.append(Vector2(r * 0.6, y + high))
	k.extrude(o, t * 0.9, Kit.HERE, mat, 0.006)
	if rng.randf() < 0.5: k.extrude([Vector2(-r * 0.6, y), Vector2(-r - wide * 0.5, y), Vector2(-r - wide * 0.5, y + high * 0.35), Vector2(-r * 0.6, y + high * 0.35)], t * 0.9, Kit.HERE, mat, 0.006)


## One unbroken pressing. Each spoke joins the polygonal rim to a round,
## off-centre eyelet. Both faces use the same planar grain across the middle.
static func _head(k: Kit, mat: Material, r: float, mid: float, low: float, flat: float, style: int) -> void:
	var corners: int = [36, 6, 36, 8][style]
	var steps := 36 if corners == 36 else 24
	var half := PI / corners
	var z := flat * 0.5
	var hole := THICK - mid
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var off := Kit.GOLDEN * (k.tint.a * 255.0)
	# Back edge, rolled outer rim, face, raised lip, bore, then back again.
	var heights := [-z, -z + 0.008, z - 0.008, z, z, z + 0.006, z - 0.006, -z + 0.006, -z - 0.006, -z]
	var rows := heights.size()
	for j in steps:
		var a := TAU * j / steps
		var d := Vector2(sin(a), cos(a))
		var radius := r if corners == 36 else r * 0.98 / cos(fposmod(a, 2.0 * half) - half)
		var radial := Vector2(d.x * (1.12 if style == 2 else 1.0), d.y)
		var rim := Vector2(0, low) + radial * radius
		var face := rim - radial * 0.009
		var bore := Vector2(0, mid) + d * hole
		var lip := bore + d * 0.009
		var flank := bore + d * 0.018
		var points := [face, rim, rim, face, flank, lip, bore, bore, lip, flank]
		var out := Vector3(d.x, d.y, 0.0)
		var normals := [Vector3.FORWARD, out, out, Vector3.BACK, Vector3.BACK, Vector3.BACK, -out, -out, Vector3.FORWARD, Vector3.FORWARD]
		var tangent := k.frame.basis * Vector3(d.y, -d.x, 0)
		for m in points.size():
			var p: Vector2 = points[m]
			v.append(Vector3(p.x, p.y, heights[m]))
			n.append(normals[m])
			uv.append(Vector2(p.x, -p.y) + off)
			t.append(Vector4(tangent.x, tangent.y, tangent.z, 1.0))
			var x := j * rows + m
			var y := ((j + 1) % steps) * rows + m
			var next := 1 if m < rows - 1 else 1 - rows
			tri.append(Vector3(x, y, y + next))
			tri.append(Vector3(x, y + next, x + next))
	k.raw(mat, k.frame, v, n, t, uv, tri)


## The key of a front door: a flat head with a hole, a blade with teeth and a groove.
static func _door(k: Kit, mat: Material, rng: RandomNumberGenerator, i: int) -> void:
	var hole := 0.085
	var mid := THICK - hole
	var r := rng.randf_range(0.205, 0.255)
	var flat := 0.045
	var low := mid - r * 0.42          # the hole sits near the top of the head
	_head(k, mat, r, mid, low, flat, i % 4)
	# An oxidised maker's mark pressed on both faces, flanked by stepped wings.
	var base := k.tint
	k.tint = Color(base * 0.35, base.a)
	var stamp := []
	var rays := 4 + i % 3
	for j in rays * 2:
		var a := PI * j / rays
		stamp.append(Vector2(sin(a), cos(a)) * (0.058 if j % 2 == 0 else 0.027))
	var mark := low - r * 0.42
	k.extrude(stamp, flat + 0.005, Vector3(0, mark, 0), mat, 0.002)
	for s: float in [-1.0, 1.0]:
		for j in 2:
			var w := r * (0.32 - j * 0.10)
			k.box(Vector3(w, 0.014, flat + 0.004), Vector3(s * (0.067 + w * 0.5), mark + 0.013 - j * 0.027, 0), mat, 0.0)
	k.tint = base
	var top := low - r * 0.93
	var long := rng.randf_range(0.50, 0.70)
	var wide := rng.randf_range(0.055, 0.070)
	var o := [Vector2(-wide, top), Vector2(-wide, top - long + 0.05), Vector2(-wide * 0.3, top - long)]
	var teeth := rng.randi_range(5, 7)
	var y := top - long + 0.02
	var each := (long - 0.14) / teeth
	for j in teeth:
		var deep := rng.randf_range(0.10, 0.95)
		o.append(Vector2(wide * (1.0 - deep), y + each * 0.18))
		o.append(Vector2(wide * (1.0 - deep), y + each * 0.42))
		o.append(Vector2(wide * 1.15, y + each * 0.92))
		y += each
	o.append(Vector2(wide * 1.15, top))
	k.extrude(o, flat * 0.72, Kit.HERE, mat, 0.005)
	k.tint = Color(base * 0.46, base.a)
	k.box(Vector3(0.018, long * 0.84, flat * 0.72 + 0.003), Vector3(-wide * 0.55, top - long * 0.46, 0), mat, 0.002)
	k.tint = base
	k.box(Vector3(wide * 2.6, 0.05, flat * 1.02), Vector3(0, top - 0.012, 0), mat, 0.008)


## A winged clock key with a deep socket in the end of the barrel.
static func _clock(k: Kit, mat: Material, rng: RandomNumberGenerator) -> void:
	_bow(k, mat, Vector2(0, THICK + 0.026 - 0.10), Vector2(0.085, 0.10), 0.026, 24)
	var y := THICK + 0.026 - 0.20
	# Stamp both wings out of one blank so the polish runs across the waist.
	var blank := [Vector2(0, y - 0.012)]
	for s: float in [-1.0, 1.0]:
		for j in 17:
			var a := PI * (j if s < 0.0 else 16 - j) / 16.0
			blank.append(Vector2(s * (0.127 + 0.115 * sin(a) * (1.0 + 0.22 * cos(a))), y - 0.13 + 0.115 * cos(a)))
		if s < 0.0: blank.append(Vector2(0, y - 0.225))
	k.extrude(blank, 0.040, Kit.HERE, mat, 0.010)
	_dial(k, mat, y - 0.119)
	var long := rng.randf_range(0.30, 0.42)
	k.lathe([[0, 0.096], [0.022, 0.096], [0.022, 0.005], [0.028, 0.0], [0.045, 0.0],
		[0.058, 0.004], [0.058, 0.05], [0.040, 0.07], [0.036, long * 0.8], [0.055, long * 0.88],
		[0.040, long], [0, long]], Vector3(0, y - 0.22 - long, 0), mat, 0.004, 16)


## A watchmaker's mark. One stamp through the wing reads on either side.
static func _dial(k: Kit, mat: Material, y: float) -> void:
	var base := k.tint
	var at := Vector3(0, y, 0)
	k.tint = Color(base * 0.24, base.a)
	k.cylinder(0.078, 0.044, Kit.put(0, y, -0.022, 0, 90), mat, 0.001)
	for side: float in [-1.0, 1.0]:
		for row in 3:
			var w := 0.115 - row * 0.025
			k.box(Vector3(w, 0.010, 0.043), at + Vector3(side * (0.093 + w * 0.5), 0.031 - row * 0.029, 0), mat, 0.001)
	k.tint = Color(PALE, base.a)
	for j in 12:
		var xf := Kit.put(0, y, 0, 0, 0, j * 30.0)
		k.box(Vector3(0.006, 0.019 if j % 3 == 0 else 0.010, 0.047), xf.translated_local(Vector3.UP * 0.063), mat, 0.0)
	for angle_: float in [-60.0, 54.0]:
		var hand := 0.050 if angle_ < 0 else 0.038
		var xf := Kit.put(0, y, 0, 0, 0, angle_)
		k.box(Vector3(0.008, hand, 0.048), xf.translated_local(Vector3.UP * hand * 0.5), mat, 0.001)
	k.cylinder(0.009, 0.053, Kit.put(0, y, -0.0265, 0, 90), mat, 0.001)
	k.tint = base


## Black plastic with three buttons that nobody can press any more, and a blade.
static func _car(k: Kit, mat: Material, rng: RandomNumberGenerator) -> void:
	var tag := k.tint.a
	_bow(k, mat, Vector2(0, THICK + 0.022 - 0.10), Vector2(0.10, 0.10), 0.022, 24)
	k.tint = Color(0.030, 0.030, 0.033, tag)
	var y := THICK - 0.17
	var o := Kit.round_rect(0.30, 0.46, 0.11, 6).map(func(p: Vector2) -> Vector2: return Vector2(p.x * (1.0 - p.y * 0.25), p.y + y - 0.23))
	k.extrude(o, 0.120, Kit.HERE, mat, 0.034)
	k.tint = Color(0.075, 0.075, 0.080, tag)
	for j in 3: k.sphere(Vector3(0.048, 0.034, 0.020), Vector3(0, y - 0.13 - j * 0.095, 0.058), mat, 14)
	k.tint = Color(0.35, 0.035, 0.025, tag)
	k.sphere(Vector3(0.014, 0.014, 0.010), Vector3(0.08, y - 0.05, 0.058), mat, 10)
	k.tint = Color(STEEL, tag)
	var top := y - 0.45
	var long := rng.randf_range(0.42, 0.52)
	k.box(Vector3(0.125, long, 0.038), Vector3(0, top - long * 0.5, 0), mat, 0.007)
	var way := []          # the snake that is milled into it
	for j in 12: way.append(Vector3(0.036 * sin(j * 1.9 + rng.randf() * 0.5), top - 0.02 - j * long / 12.5, 0.018))
	k.tint = Color(STEEL * 0.42, tag)
	k.tube(way, 0.013, Kit.HERE, mat, true, 1, 7)


## Diaries, suitcases, money boxes.
static func _small(k: Kit, mat: Material, rng: RandomNumberGenerator) -> void:
	var r := rng.randf_range(0.090, 0.115)
	_bow(k, mat, Vector2(0, THICK + 0.024 - r), Vector2(r, r), 0.024, 22)
	var y := THICK + 0.024 - 2.0 * r
	var long := rng.randf_range(0.26, 0.38)
	k.lathe([[0, 0], [0.012, 0.0], [0.026, 0.004], [0.026, long * 0.82], [0.040, long * 0.86], [0.040, long * 0.92], [0.022, long + 0.01]], Vector3(0, y - long, 0), mat, 0.003, 14)
	k.box(Vector3(0.085, 0.030, 0.020), Vector3(0.055, y - long + 0.050, 0), mat, 0.004)
	k.box(Vector3(0.060, 0.030, 0.020), Vector3(0.045, y - long + 0.105, 0), mat, 0.004)

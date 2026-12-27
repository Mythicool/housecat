extends RefCounted
## What all cartons have in common: the answers of the seed, the numbers that the shader reads, the dented box. Used by carton.gd, carton_many.gd and carton_open.gd.

const Steel := preload("res://src/depot/steel.gd")
const LABELS: Array[StringName] = [&"none", &"white", &"fragile", &"torn"]
const BOARD := 0.004                           ## thickness of the board
const SHAPES := 12                             ## so many ways to be dented for each size. Print, dirt and labels are different for each seed
const INK := Color(0.10, 0.085, 0.075)
enum Face { LONG, SHORT, TOP, BOTTOM, EDGE, INSIDE, FLAP, FLAP_INSIDE }

static var _parts := {}                        ## corners of cartons that were made before
static var _lock := Mutex.new()                ## into() is also called on other cores
static var _next := 0


# --- materials ---

static func board(file: String) -> ShaderMaterial:
	return Steel._once(file, func() -> Material:
		var m := Steel.own(file)
		var s := TexBaker.get_set(&"cardboard")
		if not s.is_empty():
			m.set_shader_parameter("board_col", s.albedo)
			m.set_shader_parameter("board_relief", s.relief)
		return m) as ShaderMaterial


# --- what makes one different from the next ---

## All wishes, with an answer for each. The seed answers what nobody has asked for. few: so many different ones at most (each is a mesh of its own when it is loose).
static func full(o: Dictionary, few := 256) -> Dictionary:
	if o.get("full", false): return o
	var s: int = o.get("seed", -1)
	if s < 0:
		_next = (_next + 37) % few
		s = _next
	s = posmod(s, 256)
	var r := func(n: int) -> float: return fposmod(sin(s * 12.9898 + n * 78.233) * 43758.5453, 1.0)
	var label: StringName = o.get("label", &"")
	if label == &"": label = &"white" if r.call(101) < 0.52 else &"fragile" if r.call(101) < 0.64 else &"torn" if r.call(101) < 0.72 else &"none"
	var brown := Color(1, 1, 1).lerp(Color(0.86, 0.80, 0.74), r.call(102))
	if r.call(103) < 0.07: brown = Color(1.16, 1.28, 1.52)          # a white carton among the brown ones
	return {"full": true, "seed": s, "tint": o.get("tint", brown), "tape": o.get("tape", true), "label": label, "worn": o.get("worn", pow(r.call(104), 1.4)), "wet": o.get("wet", 0.0), "hole": o.get("hole", r.call(105) < 0.15), "words": o.get("words", "")}


static func key(p: Dictionary) -> String: return "%d %d %d %d%d%d" % [p.seed % SHAPES, roundi(p.worn * 3.0), roundi(p.wet * 3.0), LABELS.find(p.label), int(p.tape), int(p.hole)]


## The two whole numbers in front of the place on a face, see the head of carton.gdshaderinc.
static func code(size: Vector2, face: int, p: Dictionary) -> Vector2:
	var hole: bool = p.hole and face in [Face.SHORT, Face.INSIDE]
	return Vector2(clampi(roundi(size.x * 50.0), 1, 255) + 256 * face + 2048 * int(p.tape) + 4096 * int(hole), clampi(roundi(size.y * 50.0), 1, 255) + 256 * LABELS.find(p.label) + 1024 * roundi(p.wet * 3.0) + 4096 * roundi(p.worn * 3.0))


# --- the shape ---

## Corners of a shut carton with the middle of its bottom at the origin: [points, normals, tangents, uv, triangles].
static func part(size: Vector3, p: Dictionary) -> Array:
	var name := "%s %s" % [size, key(p)]
	_lock.lock()
	var had: Array = _parts.get(name, [])
	_lock.unlock()
	if not had.is_empty(): return had
	var s := Sheets.new()
	var h := size * 0.5
	var mid := Vector3(0, h.y, 0)
	s.dent = Dents.new(size, p.seed % SHAPES, p.worn)
	s.round_by = minf(0.004 + 0.006 * p.worn, minf(size.x, minf(size.y, size.z)) * 0.2)
	for f: Array in [[Vector3.RIGHT, Vector3.UP, Face.LONG], [Vector3.LEFT, Vector3.UP, Face.LONG], [Vector3.FORWARD, Vector3.UP, Face.SHORT], [Vector3.BACK, Vector3.UP, Face.SHORT], [Vector3.RIGHT, Vector3.FORWARD, Face.TOP], [Vector3.RIGHT, Vector3.BACK, Face.BOTTOM]]:
		var right: Vector3 = f[0]
		var up: Vector3 = f[1]
		var out := right.cross(up)
		var wide := Vector2(absf(right.dot(size)), absf(up.dot(size)))
		s.face(mid + out * absf(out.dot(h)), right * wide.x, up * wide.y, code(wide, f[2], p))
	var made := s.arrays()
	_lock.lock()
	_parts[name] = made
	_lock.unlock()
	return made


static func turned(t: PackedVector4Array, by: Basis) -> PackedVector4Array:
	var r := PackedVector4Array()
	r.resize(t.size())
	for i in t.size():
		var v := (by * Vector3(t[i].x, t[i].y, t[i].z)).normalized()
		r[i] = Vector4(v.x, v.y, v.z, t[i].w)
	return r


## Crushed corners and sides that bulge, for a carton with the middle of its bottom at the origin.
class Dents:
	var corners: Array[Vector4] = []           ## place, how deep
	var reach := 0.1
	var bulge := Vector3.ZERO
	var half := Vector3.ONE

	func _init(size: Vector3, n: int, worn: float) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 977 * n + 13
		half = size * 0.5
		reach = 0.42 * minf(size.x, minf(size.y, size.z))
		for i in 8:
			var c := Vector3(half.x * (1 if i & 1 else -1), size.y if i & 2 else 0.0, half.z * (1 if i & 4 else -1))
			corners.append(Vector4(c.x, c.y, c.z, pow(rng.randf(), 2.0) * worn * 0.24 * reach))
		var soft := minf(0.012, 0.016 * minf(size.x, size.z) / 0.4) * (0.35 + worn)
		bulge = Vector3(rng.randf_range(-0.5, 1.0), rng.randf_range(-1.0, 0.25), rng.randf_range(-0.5, 1.0)) * soft

	func moved(p: Vector3) -> Vector3:
		var r := p
		var u := Vector3(p.x / half.x, p.y / half.y - 1.0, p.z / half.z)
		r.x += signf(u.x) * bulge.x * pow(absf(u.x), 8.0) * (1.0 - u.y * u.y) * (1.0 - u.z * u.z)
		r.z += signf(u.z) * bulge.z * pow(absf(u.z), 8.0) * (1.0 - u.y * u.y) * (1.0 - u.x * u.x)
		if u.y > 0.0: r.y += bulge.y * pow(u.y, 8.0) * (1.0 - u.x * u.x) * (1.0 - u.z * u.z)
		for c in corners:
			var q := Vector3(c.x, c.y, c.z)
			var d := p.distance_to(q)
			if d < reach: r += (Vector3(0, half.y, 0) - q).normalized() * c.w * pow(1.0 - d / reach, 1.5)
		return r


## Collects faces of cardboard as corners and triangles.
class Sheets:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var dent: Dents = null
	var round_by := 0.0                        ## the edges are rounded off by so much
	var hinges := PackedFloat32Array()         ## only for open cartons: place of the hinge and number of the flap, for each corner

	func hinge(at: Vector3, flap: int) -> void: while hinges.size() < v.size() * 4: hinges.append_array([at.x, at.y, at.z, float(flap)])

	## A face around its middle, seen from outside: `right` and `up` are its whole width and height.
	func face(mid: Vector3, right: Vector3, up: Vector3, code: Vector2) -> void:
		var w := right.length()
		var h := up.length()
		var r := right / w
		var u := up / h
		var out := r.cross(u)
		var b := round_by
		var xs := [0.0, b / w, 0.3, 0.7, 1.0 - b / w, 1.0] if b > 0.0 else [0.0, 1.0]
		var ys := [0.0, b / h, 0.3, 0.7, 1.0 - b / h, 1.0] if b > 0.0 else [0.0, 1.0]
		var k := xs.size()
		var base := v.size()
		for j in k:
			for i in k:
				var x: float = (xs[i] - 0.5) * w
				var y: float = (ys[j] - 0.5) * h
				var q := out
				if b > 0.0:
					# the outermost row lies on the rounded edge that two faces share
					if i == 0 or i == k - 1: q += r * signf(x)
					if j == 0 or j == k - 1: q += u * signf(y)
					q = q.normalized()
				var inner := mid - out * b + r * clampf(x, b - w * 0.5, w * 0.5 - b) + u * clampf(y, b - h * 0.5, h * 0.5 - b)
				var place := inner + q * b
				if dent:
					# the slope of the bent sheet turns the normal
					var here := dent.moved(place)
					var e := 0.004
					var slope := (dent.moved(place + r * e) - here).cross(dent.moved(place + u * e) - here).normalized()
					q = (q + (slope - out) * 0.6).normalized()
					place = here
				v.append(place)
				n.append(q)
				t.append(Vector4(r.x, r.y, r.z, 1.0))
				uv.append(code + Vector2(xs[i], ys[j]) * 0.96 + Vector2(0.02, 0.02))
		for j in k - 1:
			for i in k - 1:
				var a := base + j * k + i
				tri.append(Vector3(a, a + k + 1, a + 1))
				tri.append(Vector3(a, a + k, a + k + 1))

	func arrays() -> Array: return [v, n, t, uv, tri]

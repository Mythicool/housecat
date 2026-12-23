class_name HumanExtras
extends RefCounted
## Everything hard or wet on Robin, in one mesh: round glasses, a watch on the left wrist, teeth and tongue. The three panes of glass are a second mesh.
## CUSTOM0: place in the rest pose, w = what it is (see KIND in shaders/human/extras.gdshader). UV: across and along, or the place on the dial.
## Millimetres from the middle between the eyes (glasses, mouth), or in the space of the hand (watch).

enum {HORN, METAL, STRAP, DIAL, TOOTH, GUM, TONGUE, LENS, WATCH_GLASS}
const MID := Vector3(0, 1606, -78)
const LENS_AT := Vector3(33.2, -3.5, -28.0)
const LENS_R := 22.4
const WRIST := Vector3(0.0, 0.0, -24.0)          ## middle of the strap, in the space of the hand

static var _v := PackedVector3Array()
static var _n := PackedVector3Array()
static var _uv := PackedVector2Array()
static var _at := PackedFloat32Array()
static var _bones := PackedInt32Array()
static var _ids := PackedInt32Array()


## [the mesh, the glass], both as arrays.
static func make() -> Array:
	_empty()
	for s: float in [-1.0, 1.0]: _side_of_glasses(s)
	var bridge: Array[Vector3] = []
	for i in 13:
		var x := lerpf(-11.6, 11.6, i / 12.0)
		bridge.append(Vector3(x, 3.6 + 2.6 * cos(x / 11.6 * PI * 0.5), -28.6 - 1.2 * cos(x / 11.6 * PI * 0.5)))
	_tube(bridge, 1.55, HORN, "head", 10, 1.0)
	_watch()
	_mouth()
	var solid := _arrays()
	_empty()
	for s: float in [-1.0, 1.0]: _pane(_lens_frame(s), LENS_R + 0.2, 2.2, LENS, "head")
	_pane(_dial_frame().translated_local(Vector3(0, 0, 1.6)), 15.3, 1.2, WATCH_GLASS, "twist2_l")
	return [solid, _arrays()]


# --- glasses ---
static func _lens_frame(s: float) -> Transform3D:
	var b := Basis.from_euler(Vector3(deg_to_rad(-7.0), deg_to_rad(4.0) * -s, 0.0))        # leaning ahead at the top, bent around the face
	return Transform3D(Basis(b.x, b.y, b.z), LENS_AT * Vector3(s, 1, 1))


static func _side_of_glasses(s: float) -> void:
	var f := _lens_frame(s)
	var ring: Array[Vector3] = []
	for i in 56: ring.append(f * (Vector3(cos(TAU * i / 56.0), sin(TAU * i / 56.0), 0.0) * (LENS_R + 1.1)))
	_tube(ring, 1.45, HORN, "head", 10, 1.25, true, f.basis.z)
	# the arm: hinge, along the temple, over the ear and down behind it
	var way: Array[Vector3] = [Vector3(55.6, 5.2, -27.0), Vector3(59.2, 5.6, -24.5), Vector3(61.6, 6.2, -14.0), Vector3(66.6, 9.0, 12.0), Vector3(70.4, 12.6, 44.0), Vector3(71.8, 16.0, 70.0), Vector3(71.8, 17.2, 82.0),
		Vector3(71.2, 13.0, 95.0), Vector3(69.8, 2.0, 104.0), Vector3(67.6, -13.0, 109.0)]
	var arm: Array[Vector3] = []
	for i in range(way.size() - 1):
		for k in 4: arm.append(way[i].cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, way.size() - 1)], k / 4.0) * Vector3(s, 1, 1))
	arm.append(way[-1] * Vector3(s, 1, 1))
	_tube(arm, 1.15, HORN, "head", 8, 1.75, false, Vector3.UP)
	for y: float in [2.4, 8.0]: _tube([Vector3(56.2 * s, y, -28.7), Vector3(57.4 * s, y, -28.9)], 0.75, METAL, "head", 8)        # rivets
	# the little pad on the nose and its wire
	var pad := Vector3(9.6 * s, -9.0, -21.5)
	_blob(Transform3D(Basis.from_euler(Vector3(0.25, 0.75 * s, 0.18 * s)), pad), Vector3(3.2, 5.6, 1.3), 2.0, LENS_R, HORN, "head", 10, 8)
	_tube([pad + Vector3(0.4 * s, 0.5, -0.5), pad + Vector3(1.8 * s, 1.5, -5.0), Vector3(12.4 * s, -5.0, -28.6)], 0.55, METAL, "head", 6)


# --- the watch ---
static func _wrist(h: Vector3) -> Vector3: return (HumanBones.joint("hand_r") * 1000.0 + HumanBones.hand_axes() * h) * Vector3(-1, 1, 1) - MID       # from the space of the right hand to the left side


static func _dial_frame() -> Transform3D:
	var o := _wrist(WRIST + Vector3(0, 24.2, 0))
	var z := (_wrist(WRIST + Vector3(0, 34.2, 0)) - o).normalized()             # out of the back of the hand
	var y := (_wrist(WRIST + Vector3(10, 24.2, 0)) - o).normalized()            # twelve o'clock points to the thumb
	return Transform3D(Basis(y.cross(z), y, z), o)


static func _watch() -> void:
	var loop: Array[Vector3] = []
	for i in 40:
		var a := TAU * i / 40.0
		loop.append(_wrist(WRIST + Vector3(cos(a) * 28.0, sin(a) * 21.8, 0.0)))
	var along := (_wrist(WRIST + Vector3(0, 0, 5)) - _wrist(WRIST)).normalized()
	_tube(loop, 1.35, STRAP, "twist2_l", 12, 6.4, true, along)
	var f := _dial_frame()
	_lathe(f, [[0.0, -5.0], [15.0, -5.0], [17.0, -3.4], [17.6, -0.6], [17.0, 1.6], [16.2, 2.3], [15.4, 2.3], [15.1, 1.6], [15.0, 0.3]], METAL, "twist2_l", 40)
	_lathe(f, [[15.1, 0.4], [8.0, 0.4], [0.0, 0.4]], DIAL, "twist2_l", 40)
	_tube([f * Vector3(17.0, 0, -0.8), f * Vector3(18.6, 0, -0.8), f * Vector3(20.2, 0, -0.8)], 1.7, METAL, "twist2_l", 10)            # crown


# --- the mouth ---
static func _mouth() -> void:
	var half := [4.35, 3.4, 3.9, 3.5, 3.4, 4.9, 4.7]            # half widths from the middle to the back
	var low := [2.75, 3.0, 3.4, 3.5, 3.5, 5.2, 5.0]
	for upper: bool in [true, false]:
		var bone := "head" if upper else "jaw"
		var gum: Array[Vector3] = []
		for s: float in [-1.0, 1.0]:
			var run := 0.0
			for i in 7:
				var w: float = half[i] if upper else low[i]
				run += w
				var at := _arch(run, upper)
				run += w + 0.12
				var tall: float = ([5.3, 4.7, 5.2, 4.3, 4.0, 3.7, 3.5] if upper else [4.4, 4.4, 5.0, 4.4, 4.0, 3.7, 3.5])[i]
				var deep := 2.6 if i < 3 else 4.4
				var b := Basis(Vector3.UP, -at.w * s)
				var bottom := (-68.0 if upper else -69.2) + (0.7 if i == 1 and upper else 0.0) + (0.25 * i if i > 2 else 0.0) * (1.0 if upper else -0.2)
				_blob(Transform3D(b, Vector3(at.x * s, bottom + (tall if upper else -tall), at.z)), Vector3(w, tall, deep * 0.72), 3.4, 1.0, TOOTH, bone, 10, 8)
		for i in 25:
			var r := lerpf(-54.0, 54.0, i / 24.0)
			var at := _arch(absf(r), upper)
			gum.append(Vector3(at.x * signf(r), -57.6 if upper else -79.6, at.z + 1.0))
		_tube(gum, 3.6, GUM, bone, 10)
	_blob(Transform3D(Basis.from_euler(Vector3(0.10, 0, 0)), Vector3(0, -77.0, 9.0)), Vector3(16.0, 5.4, 21.0), 2.2, 1.0, TONGUE, "jaw", 20, 14)
	_blob(Transform3D(Basis.IDENTITY, Vector3(0, -56.0, 12.0)), Vector3(20.0, 3.0, 22.0), 2.0, 1.0, GUM, "head", 16, 10)       # palate


## The place on the arch of the teeth, "run" millimetres from the middle, and its turn (w).
static func _arch(run: float, upper: bool) -> Vector4:
	var p := Vector2(0.0, -13.2 if upper else -11.6)
	var a := 0.0
	for i in 24:
		a = minf(atan(0.052 * p.x * (1.0 + 0.030 * p.x)), 1.35)
		p += Vector2(cos(a), sin(a)) * run / 24.0
	return Vector4(p.x, 0.0, p.y, a)


# --- building blocks ---
static func _empty() -> void:
	for l: Variant in [_v, _n, _uv, _at, _bones, _ids]: l.clear()


static func _add(p: Vector3, n: Vector3, uv: Vector2, kind: int, bone: String) -> void:
	var m := (p + MID) * 0.001
	_v.append(m)
	_n.append(n.normalized())
	_uv.append(uv)
	_at.append_array([m.x, m.y, m.z, float(kind)])
	_bones.append_array([HumanBones.id(bone), 0, 0, 0])


## A round bar along points. flat: how many times wider it is along "wide" than across.
static func _tube(way: Array[Vector3], r: float, kind: int, bone: String, segs := 8, flat := 1.0, closed := false, wide := Vector3.UP) -> void:
	var first := _v.size()
	var n := way.size()
	var run := 0.0
	for i in n:
		var t := (way[(i + 1) % n] - way[(i - 1 + n) % n]).normalized() if closed else (way[mini(i + 1, n - 1)] - way[maxi(i - 1, 0)]).normalized()
		var a := (wide - t * wide.dot(t)).normalized() if absf(t.dot(wide)) < 0.98 else t.cross(Vector3.RIGHT).normalized()
		var b := t.cross(a)
		if i > 0: run += way[i].distance_to(way[i - 1])
		for s in segs:
			var w := TAU * s / segs
			_add(way[i] + (a * cos(w) * flat + b * sin(w)) * r, a * cos(w) / flat + b * sin(w), Vector2(s / float(segs), run), kind, bone)
	for i in (n if closed else n - 1):
		for s in segs:
			var p := first + i * segs + s
			var q := first + i * segs + (s + 1) % segs
			var p2 := first + (i + 1) % n * segs + s
			var q2 := first + (i + 1) % n * segs + (s + 1) % segs
			_ids.append_array([p, p2, q, q, p2, q2])
	if closed: return
	for e in 2:                                                    # round ends
		var i := 0 if e == 0 else n - 1
		var t := (way[0] - way[1] if e == 0 else way[n - 1] - way[n - 2]).normalized()
		_add(way[i] + t * r * 0.7, t, Vector2.ZERO, kind, bone)
		var c := _v.size() - 1
		for s in segs:
			var p := first + i * segs + s
			var q := first + i * segs + (s + 1) % segs
			_ids.append_array([p, q, c] if e == 0 else [p, c, q])


## A turned shape around the z axis of f. profile: [radius, height] from outside to inside or from below to above.
static func _lathe(f: Transform3D, profile: Array, kind: int, bone: String, segs: int) -> void:
	for k in profile.size() - 1:
		var a := Vector2(profile[k][0], profile[k][1])
		var b := Vector2(profile[k + 1][0], profile[k + 1][1])
		var e := (b - a).normalized()
		var first := _v.size()
		for s in segs + 1:
			var w := TAU * s / segs
			var d := Vector3(cos(w), sin(w), 0.0)
			for p: Vector2 in [a, b]: _add(f * (d * p.x + Vector3(0, 0, p.y)), f.basis * (d * e.y + Vector3(0, 0, -e.x)), Vector2(d.x, d.y) * p.x, kind, bone)
			if s < segs:
				var i := first + s * 2
				_ids.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])


## A rounded box or ball (power 2 is an ellipsoid, more is boxier).
static func _blob(f: Transform3D, r: Vector3, power: float, scale_uv: float, kind: int, bone: String, segs: int, rings: int) -> void:
	var first := _v.size()
	for i in rings + 1:
		var a := PI * i / rings
		for s in segs:
			var w := TAU * s / segs
			var d := Vector3(sin(a) * cos(w), cos(a), sin(a) * sin(w))
			var k := pow(pow(absf(d.x), power) + pow(absf(d.y), power) + pow(absf(d.z), power), -1.0 / power)
			var p := d * k
			var n := Vector3(signf(p.x) * pow(absf(p.x), power - 1.0), signf(p.y) * pow(absf(p.y), power - 1.0), signf(p.z) * pow(absf(p.z), power - 1.0)) / r
			_add(f * (p * r), f.basis * n, Vector2(p.x, p.y) * scale_uv, kind, bone)
	for i in rings:
		for s in segs:
			var p := first + i * segs + s
			var q := first + i * segs + (s + 1) % segs
			_ids.append_array([p, q, p + segs, q, q + segs, p + segs])


## A pane of glass, bent a little to the outside (towards -z on the glasses, +z on the watch).
static func _pane(f: Transform3D, r: float, bulge: float, kind: int, bone: String) -> void:
	var out := -1.0 if kind == LENS else 1.0
	var first := _v.size()
	for i in 7:
		var d := r * i / 6.0
		for s in 32:
			var w := TAU * s / 32.0
			var h := bulge * (1.0 - d * d / (r * r))
			_add(f * Vector3(cos(w) * d, sin(w) * d, out * h), f.basis * Vector3(cos(w) * d * 2.0 * bulge / (r * r), sin(w) * d * 2.0 * bulge / (r * r), out), Vector2(cos(w), sin(w)) * d, kind, bone)
	for i in 6:
		for s in 32:
			var p := first + i * 32 + s
			var q := first + i * 32 + (s + 1) % 32
			_ids.append_array([p, q, p + 32, q, q + 32, p + 32] if out < 0.0 else [p, p + 32, q, q, p + 32, q + 32])


static func _arrays() -> Array:
	var weights := PackedFloat32Array()
	for i in _v.size(): weights.append_array([1.0, 0.0, 0.0, 0.0])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v.duplicate()
	a[Mesh.ARRAY_NORMAL] = _n.duplicate()
	a[Mesh.ARRAY_TEX_UV] = _uv.duplicate()
	a[Mesh.ARRAY_CUSTOM0] = _at.duplicate()
	a[Mesh.ARRAY_BONES] = _bones.duplicate()
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_INDEX] = _ids.duplicate()
	return a

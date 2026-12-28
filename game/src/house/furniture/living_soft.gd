class_name LivingSoft
extends RefCounted
## Upholstery for Kit: a block with round edges whose faces bulge like stuffed cloth, with small folds near the seams.
##   LivingSoft.block(k, Vector3(0.62, 0.17, 0.68), Kit.put(0, 0.38, 0), "velvet", {"radius": 0.035, "bulge": Vector3(0.008, 0.02, 0.012), "bend": shape}).piping(1, 1.0, 0.0045)
## options: radius of the edges, bulge (how far the middle of the x, y and z faces comes out), fold (height of the folds, metres), step (size of the grid),
## grain: axis along which the grain of wood runs (for beams that are not cloth at all).
## bend: func(p, n, u) -> Vector3 gives an extra shift for a point p with normal n, u is its place in the block, -1..1 on every axis. open: list of faces to leave out, such as [Vector3.DOWN].

var k: Kit
var at: Variant
var mat: Variant
var half: Vector3
var r: float
var bulge: Vector3
var fold: float
var level_top := false
var step: float
var grain := -1
var bend: Callable
var press: Callable                         ## final contact after folds and sag
var known := false
var _noise := FastNoiseLite.new()


static func block(k: Kit, size: Vector3, at: Variant, mat: Variant, o := {}) -> LivingSoft:
	var s := LivingSoft.new()
	s.k = k
	s.at = at
	s.mat = mat
	var mem := k as LivingKit
	s.known = mem != null and mem.known
	if s.known:                              # its mesh is kept in a file, only the material counts
		mem.only(mat)
		return s
	s.half = size * 0.5
	s.r = minf(o.get("radius", 0.035), minf(size.x, minf(size.y, size.z)) * 0.499)
	s.bulge = o.get("bulge", Vector3(0.008, 0.008, 0.008))
	s.fold = o.get("fold", 0.0025)
	s.level_top = o.get("level_top", false)
	s.step = o.get("step", 0.045)
	s.grain = o.get("grain", -1)
	s.bend = o.get("bend", Callable())
	s.press = o.get("press", Callable())
	s._noise.seed = o.get("seed", k._parts * 31 + 7)
	s._noise.frequency = 1.0
	s._noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	var open: Array = o.get("open", [])
	for f in 6:
		var n := Vector3.ZERO
		n[f >> 1] = 1.0 if (f & 1) == 0 else -1.0
		if not n in open: s._face(f >> 1, n[f >> 1])
	return s


## A cord along the edge between one face (axis 0 x, 1 y, 2 z, side 1 or -1) and its neighbours.
func piping(axis: int, side: float, radius: float, cord: Variant = null) -> LivingSoft:
	var pts := [Vector3.ZERO]
	if not known:
		pts.clear()
		for p in rim(axis, side): pts.append(p)
		pts.append(pts[0])
	if k is LivingKit: (k as LivingKit).quiet = true
	k.tube(pts, radius, at, cord if cord != null else mat, false, 0, 7)
	if k is LivingKit: (k as LivingKit).quiet = false
	return self


## The points of that edge, once around.
func rim(axis: int, side: float) -> PackedVector3Array:
	var a := (axis + 1) % 3
	var b := (axis + 2) % 3
	var ca := _cuts(half[a])
	var cb := _cuts(half[b])
	ca = ca.slice(1, ca.size() - 1)
	cb = cb.slice(1, cb.size() - 1)
	var out := PackedVector3Array()
	for i in ca.size() - 1: out.append(place(axis, side, a, ca[i], b, -half[b]))
	for i in cb.size() - 1: out.append(place(axis, side, a, half[a], b, cb[i]))
	for i in ca.size() - 1: out.append(place(axis, side, a, ca[ca.size() - 1 - i], b, half[b]))
	for i in cb.size() - 1: out.append(place(axis, side, a, -half[a], b, cb[cb.size() - 1 - i]))
	return out


## Where a point of the block really lies. pa and pb go along two axes of a face. Past the edge they run on around the corner, so normals fit together there.
func place(axis: int, side: float, a: int, pa: float, b: int, pb: float) -> Vector3:
	var p := Vector3.ZERO
	p[axis] = side * half[axis]
	p[a] = pa
	p[b] = pb
	var flat := half - Vector3(r, r, r)
	var c := p.clamp(-flat, flat)
	var n := (p - c).normalized()
	var q := c + n * r
	var u := q / half
	var m := u * u
	var f := Vector3.ONE - m * m
	var nn := n * n
	var edge := maxf(m.x * m.y, maxf(m.y * m.z, m.x * m.z))
	var out := nn.x * bulge.x * f.y * f.z + nn.y * bulge.y * f.x * f.z + nn.z * bulge.z * f.x * f.y
	out += fold * (_noise.get_noise_3d(q.x * 9.0, q.y * 9.0, q.z * 9.0) * 0.9 + (0.25 + 1.3 * edge) * _noise.get_noise_3d(q.x * 27.0, q.y * 27.0, q.z * 27.0))
	# A planed shelf must meet its collider under even a thin glass foot.
	if level_top: out *= 1.0 - smoothstep(0.0, 1.0, n.y)
	var s := q + n * out
	if bend.is_valid(): s += bend.call(q, n, u)
	if press.is_valid(): s = press.call(s)
	return s


## Places of the grid lines on one axis: the flat part in even steps, the round edge in four, and one point past the edge.
func _cuts(h: float) -> PackedFloat32Array:
	var flat := h - r
	var out := PackedFloat32Array()
	var turn: Array = [1.7, 1.0, 0.53, 0.21] if r < 0.045 else [1.35, 1.0, 0.727, 0.51, 0.325, 0.158]      # wide edges need more points to look round
	for d: float in turn: out.append(-flat - r * d)
	var m := maxi(1, ceili(flat * 2.0 / step))
	for i in m + 1: out.append(-flat + 2.0 * flat * i / m)
	turn.reverse()
	for d: float in turn: out.append(flat + r * d)
	return out


func _face(axis: int, side: float) -> void:
	var a := (axis + 1) % 3
	var b := (axis + 2) % 3
	var ca := _cuts(half[a])
	var cb := _cuts(half[b])
	var w := ca.size()
	var pts := PackedVector3Array()
	for j in cb.size(): for i in w: pts.append(place(axis, side, a, ca[i], b, cb[j]))
	var xf := k._xf(at)
	var off := k._offset()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var iw := w - 2
	# a, b and the axis are right handed, so for side 1 the way along a and then b turns against the clock
	for j in range(1, cb.size() - 1):
		for i in range(1, w - 1):
			var c := j * w + i
			var da := pts[c + 1] - pts[c - 1]
			var db := pts[c + w] - pts[c - w]
			v.append(pts[c])
			n.append(da.cross(db).normalized() * side)
			var td := (xf.basis * (db if grain == b else da)).normalized()
			t.append(Vector4(td.x, td.y, td.z, side if grain == b else -side))
			uv.append((Vector2(cb[j], ca[i]) if grain == b else Vector2(ca[i], cb[j])) + off)
	for j in cb.size() - 3: for i in iw - 1:
		var c := j * iw + i
		if side > 0.0:
			tri.append(Vector3(c, c + iw + 1, c + 1))
			tri.append(Vector3(c, c + iw, c + iw + 1))
		else:
			tri.append(Vector3(c, c + 1, c + iw + 1))
			tri.append(Vector3(c, c + iw + 1, c + iw))
	k.raw(mat, xf, v, n, t, uv, tri)

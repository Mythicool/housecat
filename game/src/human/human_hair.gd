class_name HumanHair
extends RefCounted
## Robin's hair in one mesh: locks (bent strips full of strands), single loose hairs, brows and lashes. Dark brown, messy, down to the neck.
## A lock starts on the scalp, is combed away from the crown and to the side, falls, and slides over the head without going into it.
## All numbers are millimetres from the middle between the eyes: x to the right, y up, -z ahead.
## What a point knows: CUSTOM0 root in the rest pose (metres) and kind (0 lock, 1 loose hair, 2 brow, 3 lash), UV across (-1 .. 1) and along (0 .. 1),
## UV2 a random number and the half width of a hair (metres), COLOR r openness to the light, g darker or lighter, b how freely it hangs. TANGENT the way of the strand.

const MID := Vector3(0, 1606, -78)
const LOCKS := 900
const LOOSE := 3000
const ROWS := 9                  ## cross lines of a lock
const THIN_ROWS := 7
const CROWN := Vector3(-13, 98, 122)        ## all hair leads away from here
const PART_X := 20.0             ## the parting

static var _rng := RandomNumberGenerator.new()
static var _v := PackedVector3Array()
static var _n := PackedVector3Array()
static var _t := PackedFloat32Array()
static var _c := PackedColorArray()
static var _uv := PackedVector2Array()
static var _uv2 := PackedVector2Array()
static var _root := PackedFloat32Array()
static var _bones := PackedInt32Array()
static var _weights := PackedFloat32Array()
static var _ids := PackedInt32Array()


## Combs all locks and loose hairs. It only computes, so it may run in a thread. Then call finish().
static func comb() -> void:
	_rng.seed = 5
	for l: Variant in [_v, _n, _t, _c, _uv, _uv2, _root, _bones, _weights, _ids]: l.clear()
	var locks: Array[Dictionary] = []
	var tries := 0
	while locks.size() < LOCKS and tries < LOCKS * 12:
		tries += 1
		var root := _on_skull(tries)
		if tries % 9 == 0: root = _down(CROWN + Vector3(_rng.randfn(0.0, 16.0), 8.0, _rng.randfn(0.0, 16.0)))        # the crown needs more
		if scalp(root) < _rng.randf_range(-1.0, 3.0): continue
		var l := _lock(root)
		if l.is_empty(): continue
		locks.append(l)
		_strip(l)
	for i in LOOSE: _loose(locks[_rng.randi() % locks.size()])


## Adds brows and lashes and gives the arrays. Brows need the place of the skin, so the mesher is asked, in the main thread.
static func finish(m: SdfMesher) -> Array:
	_brows(m)
	for side: float in [-1.0, 1.0]:
		_lashes(side, true, 82)
		_lashes(side, false, 46)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v.duplicate()
	a[Mesh.ARRAY_NORMAL] = _n.duplicate()
	a[Mesh.ARRAY_TANGENT] = _t.duplicate()
	a[Mesh.ARRAY_COLOR] = _c.duplicate()
	a[Mesh.ARRAY_TEX_UV] = _uv.duplicate()
	a[Mesh.ARRAY_TEX_UV2] = _uv2.duplicate()
	a[Mesh.ARRAY_CUSTOM0] = _root.duplicate()
	a[Mesh.ARRAY_BONES] = _bones.duplicate()
	a[Mesh.ARRAY_WEIGHTS] = _weights.duplicate()
	a[Mesh.ARRAY_INDEX] = _ids.duplicate()
	return a


## How far inside the hairline a point of the head lies. The same as scalp() in shaders/human/face.gdshaderinc.
static func scalp(p: Vector3) -> float:
	var front := p.y - lerpf(lerpf(63.0, 33.0, smoothstep(-14.0, 40.0, p.z)), -16.0, smoothstep(42.0, 55.0, p.z))
	var nape := p.y + 74.0
	var line := lerpf(front, nape, smoothstep(90.0, 104.0, p.z))
	var ear := (Vector2((p.y + 9.0) / 34.0, (p.z - 87.0) / 18.0).length() - 1.0) * 18.0
	return minf(line, ear if absf(p.x) > 40.0 else 99.0)


static func _ell(p: Vector3, r: Vector3) -> float:
	var k0 := (p / r).length()
	var k1 := (p / (r * r)).length()
	return k0 * (k0 - 1.0) / maxf(k1, 1e-5)


## Distance to the head, the ears and the neck, simpler than the shape itself.
static func _head(p: Vector3) -> float:
	var q := Vector3(absf(p.x), p.y, p.z)
	var d := _ell(q - Vector3(0, 38, 78), Vector3(74.5, 76.5, 88.5))
	d = minf(d, _ell(q - Vector3(0, -18, 40), Vector3(65, 100, 55)))
	var t := clampf((-64.0 - q.y) / 132.0, 0.0, 1.0)
	d = minf(d, q.distance_to(Vector3(0, -64, 68).lerp(Vector3(0, -196, 100), t)) - lerpf(47.0, 56.0, t))
	return minf(d, _ell(q - Vector3(72, -9, 90), Vector3(9, 32, 19)))


static func _out(p: Vector3) -> Vector3:
	var d := _head(p)
	return (Vector3(_head(p + Vector3(0.5, 0, 0)), _head(p + Vector3(0, 0.5, 0)), _head(p + Vector3(0, 0, 0.5))) - Vector3(d, d, d)).normalized()


## Points spread evenly over the skull (R2 sequence), a little shaken.
static func _on_skull(i: int) -> Vector3:
	var y := 1.0 - 2.0 * fmod(i * 0.7548777 + _rng.randf() * 0.02, 1.0)
	var a := TAU * fmod(i * 0.5698403, 1.0) + _rng.randf() * 0.1
	var d := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
	var p := Vector3(0, 30, 70) + d * 75.0
	return _down(p)


static func _down(p: Vector3) -> Vector3:
	for k in 5: p -= _out(p) * _head(p)
	return p


static func _lock(root: Vector3) -> Dictionary:
	var n := _out(root)
	var top := smoothstep(0.25, 0.95, n.y)
	var front := smoothstep(30.0, -5.0, root.z)
	var crown := (root - CROWN)
	var comb := (crown - n * crown.dot(n)).normalized()
	var side := signf(root.x - PART_X + _rng.randf_range(-7.0, 7.0))
	var sweep := Vector3(side * 1.0, 0.32, -0.42 - 0.3 * _rng.randf())
	comb = comb.lerp((sweep - n * sweep.dot(n)).normalized(), clampf(front * 0.9 + 0.5 * top * smoothstep(90.0, 20.0, root.z), 0.0, 0.9)).normalized()
	if absf(root.x) > 45.0 and root.y < 50.0 and root.z < 95.0: comb = comb.lerp(Vector3(0, -0.75, 0.66), 0.75).normalized()       # the sides go back over the ears
	comb = (comb + n.cross(comb) * _rng.randfn(0.0, lerpf(1.1, 0.22, smoothstep(6.0, 34.0, crown.length())))).normalized()
	var length := lerpf(88.0, 118.0, top) * _rng.randf_range(0.72, 1.12)
	if root.z > 95.0: length = lerpf(78.0, 128.0, smoothstep(-60.0, 60.0, root.y)) * _rng.randf_range(0.75, 1.12)
	length = lerpf(length, 92.0 * _rng.randf_range(0.8, 1.15), front)
	var over := smoothstep(-40.0, 95.0, root.y) * 9.0 + _rng.randf() * 5.0                       # locks from above lie over those from below
	var dir := (comb + n * lerpf(0.35, 0.85, top) * _rng.randf_range(0.6, 1.3)).normalized()
	var step := length / (ROWS - 1)
	var p := root - n * 2.0
	var way := [p]
	var outs := [n]
	var wild := _rng.randf_range(0.0, 1.0)
	for i in range(1, ROWS):
		var s := i / float(ROWS - 1)
		var o := _out(p)
		var lie := crown.lerp(p - CROWN, 0.5)
		lie = (lie - o * lie.dot(o)).normalized().lerp(comb, 1.0 - s)
		dir = (dir * 1.4 + lie * 0.35 + Vector3.DOWN * (0.22 + 0.75 * s) + Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * 0.10 * (1.0 + wild)).normalized()
		var next := p + dir * step
		var clear := lerpf(1.0, over, smoothstep(0.0, 0.35, s)) * (1.0 + 0.25 * sin(s * 5.0 + wild * 6.0))
		for k in 2:
			var d := _head(next) - clear
			if d < 0.0: next -= _out(next) * d
			elif d > over * 0.6 + 4.0: next -= _out(next) * (d - over * 0.6 - 4.0) * 0.25
		next = p + (next - p).normalized() * step
		dir = (next - p).normalized()
		p = next
		way.append(p)
		outs.append(_out(p))
	# cut: above the brows in front, at the lobe of the ear on the side, on the neck behind
	var cut := ROWS - 1.0
	var shift := _rng.randf_range(-9.0, 11.0) + front * (24.0 * _rng.randf() * _rng.randf() - 3.0)
	for i in range(1, ROWS):
		var w: Vector3 = way[i]
		var low := lerpf(lerpf(19.0, -34.0, smoothstep(12.0, 48.0, w.z)), -112.0, smoothstep(76.0, 108.0, w.z)) + shift
		if w.y < low:
			var before: Vector3 = way[i - 1]
			cut = i - 1.0 + clampf((before.y - low) / maxf(before.y - w.y, 0.01), 0.0, 1.0)
			break
	if cut < 1.6: return {}
	var a: Array[Vector3] = []
	var b: Array[Vector3] = []
	var phase := _rng.randf() * TAU
	var wave := _rng.randf_range(1.0, 5.5) * (0.6 + 0.8 * wild)
	var turns := _rng.randf_range(1.2, 2.3) * length / 100.0
	for i in ROWS:
		var f := cut * i / (ROWS - 1.0)
		var k := mini(int(f), ROWS - 2)
		var w := (way[k] as Vector3).lerp(way[k + 1], f - k)
		var o := (outs[k] as Vector3).lerp(outs[k + 1], f - k).normalized()
		var along: Vector3 = (way[k + 1] - way[k]).normalized()
		var s := i / (ROWS - 1.0)
		a.append(w + along.cross(o) * sin(phase + s * TAU * turns) * wave * s + o * (cos(phase + s * TAU * turns) * wave * 0.45 * s + 11.0 * pow(wild, 4.0) * s * s))
		b.append(o)
	return {"way": a, "out": b, "wide": _rng.randf_range(4.2, 8.6) * lerpf(0.8, 1.0, top), "roll": _rng.randfn(0.0, 0.30), "id": _rng.randf(), "deep": clampf(over / 14.0, 0.0, 1.0)}


static func _strip(l: Dictionary) -> void:
	var first := _v.size()
	var way: Array[Vector3] = l.way
	for i in ROWS:
		var s := i / (ROWS - 1.0)
		var t := (way[mini(i + 1, ROWS - 1)] - way[maxi(i - 1, 0)]).normalized()
		var o: Vector3 = l.out[i]
		var side := t.cross(o).normalized().rotated(t, l.roll * (0.4 + s))
		var up := side.cross(t)
		var w: float = l.wide * lerpf(0.75, 1.0, smoothstep(0.0, 0.3, s)) * lerpf(1.0, 0.42, smoothstep(0.35, 1.0, s))
		for k in 3:
			var u := k - 1.0
			_point(way[i] + side * w * u - up * w * 0.28 * u * u, (up + side * u * 0.75).normalized(), t, way[0], 0.0, Vector2(u, s), Vector2(l.id, w * 0.001), Color(lerpf(0.42, 1.0, l.deep) * lerpf(0.45, 1.0, smoothstep(0.0, 0.45, s)), l.id, s * s))
			if i < ROWS - 1 and k < 2:
				var p := first + i * 3 + k
				_ids.append_array([p, p + 3, p + 1, p + 1, p + 3, p + 4])


## A strand that has left its lock.
static func _loose(l: Dictionary) -> void:
	var way: Array[Vector3] = l.way
	var from := Vector2(_rng.randf_range(-1.0, 1.0) * l.wide, _rng.randf_range(-1.0, 2.0))
	var to := from + Vector2(_rng.randfn(0.0, 7.0), absf(_rng.randfn(0.0, 6.0)))
	var curl := _rng.randf_range(0.5, 3.2)
	var ph := _rng.randf() * TAU
	var turns := _rng.randf_range(1.0, 3.2)
	var reach := _rng.randf_range(0.75, 1.0)
	var pts: Array[Vector3] = []
	for i in THIN_ROWS:
		var s := i / (THIN_ROWS - 1.0)
		var f := s * reach * (ROWS - 1.0)
		var k := mini(int(f), ROWS - 2)
		var w := way[k].lerp(way[k + 1], f - k)
		var t := (way[k + 1] - way[k]).normalized()
		var o: Vector3 = l.out[k]
		var at := from.lerp(to, s * s) + Vector2(sin(ph + s * TAU * turns), cos(ph + s * TAU * turns)) * curl * s
		pts.append(w + t.cross(o).normalized() * at.x + o * at.y)
	_ribbon(pts, l.out[4], 1.0, _rng.randf_range(0.10, 0.22), lerpf(0.55, 1.0, l.deep), _rng.randf(), 0.9)


static func _ribbon(pts: Array[Vector3], n: Vector3, kind: float, half: float, open_: float, id: float, hang := 0.0) -> void:
	var first := _v.size()
	var rows := pts.size()
	for i in rows:
		var s := i / (rows - 1.0)
		var t := (pts[mini(i + 1, rows - 1)] - pts[maxi(i - 1, 0)]).normalized()
		for u: float in [-1.0, 1.0]:
			_point(pts[i], n, t, pts[0], kind, Vector2(u, s), Vector2(id, half * 0.001), Color(open_, id, hang * s * s))
		if i < rows - 1:
			var p := first + i * 2
			_ids.append_array([p, p + 2, p + 1, p + 1, p + 2, p + 3])


static func _point(p: Vector3, n: Vector3, t: Vector3, root: Vector3, kind: float, uv: Vector2, uv2: Vector2, c: Color) -> void:
	_v.append((p + MID) * 0.001)
	_n.append(n)
	_t.append_array([t.x, t.y, t.z, 1.0])
	var r := (root + MID) * 0.001
	_root.append_array([r.x, r.y, r.z, kind])
	_uv.append(uv)
	_uv2.append(uv2)
	_c.append(c)
	var low := 0.0 if kind > 1.5 else smoothstep(-35.0, -115.0, p.y) * smoothstep(60.0, 95.0, p.z) * 0.7         # what lies on the neck stays there when the head turns
	_bones.append_array([HumanBones.id("head"), HumanBones.id("neck"), 0, 0])
	_weights.append_array([1.0 - low, low, 0.0, 0.0])


static func brow_y(x: float) -> float:
	var t := clampf((x - 9.5) / 43.0, 0.0, 1.0)
	return 17.2 + 7.2 * sin(2.25 * t) - 3.6 * t * t


static func _brows(m: SdfMesher) -> void:
	var roots := PackedVector3Array()
	var facts: Array[Vector4] = []
	for side: float in [-1.0, 1.0]:
		for i in 380:
			var t := pow(_rng.randf(), 0.9)
			var x := 9.5 + 43.0 * t
			var wide := lerpf(4.3, 1.2, t * t) * smoothstep(-0.05, 0.10, t)
			var u := clampf(_rng.randfn(0.0, 0.5), -1.0, 1.0)
			var y := brow_y(x) + u * wide
			roots.append((Vector3(x * side, y, lerpf(-17.0, 0.0, t * t)) + MID) * 0.001)
			facts.append(Vector4(side, t, u, _rng.randf()))
	roots = m.settle(roots, 0)
	for i in roots.size():
		var f := facts[i]
		var p := roots[i] * 1000.0 - MID
		var n := Vector3(f.x * lerpf(0.05, 0.62, f.y), 0.12, -1.0).normalized()
		var up := lerpf(1.25, -0.10, smoothstep(0.0, 0.55, f.y)) - f.z * 0.45 * smoothstep(0.05, 0.3, f.y) + _rng.randfn(0.0, 0.12)
		var way := Vector3(f.x, up, 0.0)
		way = (way - n * way.dot(n)).normalized()
		var long := lerpf(8.6, 6.4, f.y) * lerpf(0.75, 1.1, f.w)
		var pts: Array[Vector3] = []
		for k in 4:
			var s := k / 3.0
			pts.append(p - n * 0.2 + (way * s + n * (0.24 * s - 0.20 * s * s) + Vector3(0, -0.10, 0) * s * s) * long)
		_ribbon(pts, n, 2.0, 0.135, 0.9, f.w)


static func _lashes(side: float, upper: bool, count: int) -> void:
	for i in count:
		var u := lerpf(-11.5 if upper else -8.0, 14.2, (i + _rng.randf()) / count)
		var t := clampf((u + 15.4) / 30.4, 0.0, 1.0)
		var lid := lid_edge(t, upper)
		var ay := lid / 13.0
		var ax := u / 13.0
		var out := Vector3(sin(ax) * cos(ay), sin(ay), -cos(ax) * cos(ay))
		var root := out * 13.6
		var long := (lerpf(5.0, 7.8, smoothstep(0.1, 0.85, t)) if upper else lerpf(2.8, 4.2, t)) * _rng.randf_range(0.75, 1.1)
		var fan := Vector3((t - 0.42) * 1.1 + _rng.randfn(0.0, 0.10), 0.0, 0.0)
		var pts: Array[Vector3] = []
		for k in 5:
			var s := k / 4.0
			var lift := (-0.42 + 0.85 * s) if upper else (-0.40 - 0.10 * s)
			var p := root + (out * 0.95 * s + Vector3.UP * lift * s + fan * s) * long
			pts.append(Vector3((p.x + 31.0) * side, p.y, p.z))
		_ribbon(pts, Vector3(out.x * side, out.y, out.z), 3.0, 0.085 if upper else 0.055, 1.0, _rng.randf())


## The edges of the lids, as lid_up and lid_down in shaders/human/face.gdshaderinc. t: 0 inner corner .. 1 outer corner.
static func lid_edge(t: float, upper: bool) -> float:
	var a := pow(t, 0.86 if upper else 1.12)
	var arch := pow(maxf(4.0 * a * (1.0 - a), 0.0), 0.66 if upper else 0.78)
	return lerpf(-1.7, 1.5, t) + (4.2 if upper else -5.0) * arch

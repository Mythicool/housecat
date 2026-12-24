class_name VisitorHair
extends RefCounted
## White hair for the man in the chimney: locks in the beard, a moustache, a ring of hair around the bald head, thick brows. They are combed here and drawn by the shader of Robin's hair.
## fuzz(): short fibres that stand out of the white wool of coat and cap. Their roots are scattered over the shape by the mesher, so they know their bones.

const ROWS := HumanHair.ROWS
static var _rng := RandomNumberGenerator.new()


static func hair(m: SdfMesher) -> Array:
	_rng.seed = 24
	HumanHair._rng.seed = 24
	for l: Variant in [HumanHair._v, HumanHair._n, HumanHair._t, HumanHair._c, HumanHair._uv, HumanHair._uv2, HumanHair._root, HumanHair._bones, HumanHair._weights, HumanHair._ids]: l.clear()
	var a := m.dots({"part": 26, "bounds": VisitorMake.SPECS.beard.bounds, "cell": 0.0085})
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var p := v[i] * 1000.0 - HumanHair.MID
		if p.z > -20.0 and p.y < -120.0 and n[i].z > 0.1: continue                # the back of the beard lies on the chest
		var l := _lock(p, n[i])
		HumanHair._strip(l)
		HumanHair._loose(l)
	for s: float in [-1.0, 1.0]:                                                  # brows like two caterpillars
		for i in 46:
			var t := _rng.randf()
			var p := Vector3((9.0 + 44.0 * t) * s, HumanHair.brow_y(9.0 + 44.0 * t) + _rng.randf_range(-3.0, 4.0), lerpf(-19.5, -4.0, t * t))
			_brow(p, s, t)
	return HumanHair.finish(m)


static func _lock(p: Vector3, n: Vector3) -> Dictionary:
	var side := signf(p.x)
	var moustache := p.y > -76.0 and p.z < -24.0 and absf(p.x) < 60.0
	var fringe := p.z > 60.0
	var fall := Vector3(0.0, -1.0, -0.18)
	if moustache: fall = Vector3(side, -0.42 + 0.9 * smoothstep(26.0, 56.0, absf(p.x)), 0.10)
	elif fringe: fall = Vector3(side * 0.12, -1.0, 0.35)
	else: fall += Vector3(-side * 0.35 * smoothstep(-120.0, -210.0, p.y) + side * 0.25 * smoothstep(-110.0, -60.0, p.y), 0.0, 0.0)
	var dir := (fall - n * fall.dot(n)).normalized()
	var long := _rng.randf_range(30.0, 52.0) if moustache else _rng.randf_range(38.0, 62.0) if fringe else _rng.randf_range(46.0, 84.0)
	var step := long / (ROWS - 1)
	var way: Array[Vector3] = []
	var outs: Array[Vector3] = []
	var phase := _rng.randf() * TAU
	var curl := _rng.randf_range(1.5, 6.5)
	var at := p - n * 2.5
	var across := dir.cross(n).normalized()
	for i in ROWS:
		var s := i / (ROWS - 1.0)
		var w := sin(phase + s * 6.5) * curl * s
		way.append(at + across * w + n * (2.5 + 5.0 * s * (1.0 - s) * 2.0 + cos(phase + s * 6.5) * curl * 0.5 * s))
		outs.append(n)
		at += (dir + across * 0.10 * sin(phase * 3.0)).normalized() * step + Vector3(0.0, 0.0, -0.6 * s)
	return {"way": way, "out": outs, "wide": _rng.randf_range(4.0, 7.5), "roll": _rng.randfn(0.0, 0.35), "id": _rng.randf(), "deep": _rng.randf_range(0.75, 1.0)}


static func _brow(p: Vector3, side: float, t: float) -> void:
	var n := Vector3(side * lerpf(0.05, 0.6, t), 0.25, -1.0).normalized()
	var dir := Vector3(side, lerpf(0.55, -0.35, t) + _rng.randfn(0.0, 0.25), 0.0)
	dir = (dir - n * dir.dot(n)).normalized()
	var long := _rng.randf_range(12.0, 21.0)
	var pts: Array[Vector3] = []
	for k in 7:
		var s := k / 6.0
		pts.append(p + (dir * s + n * (0.30 + 0.35 * s) * s + Vector3(0, -0.35, 0) * s * s) * long)
	for q in 5:
		var off := Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.4, 1.4), 0.0)
		var moved: Array[Vector3] = []
		for x in pts: moved.append(x + off)
		HumanHair._ribbon(moved, n, 1.0, 0.32, 1.0, _rng.randf(), 0.15)


static func fuzz(m: SdfMesher, names: Array) -> Array:
	_rng.seed = 7
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var root := PackedFloat32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var ids := PackedInt32Array()
	for name_: String in names:
		var a := m.dots({"part": VisitorMake.SPECS[name_].part, "bounds": VisitorMake.SPECS[name_].bounds, "cell": 0.0074})
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in at.size():
			for k in 2:
				var side := n[i].cross(Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn())).normalized()
				var dir := (n[i] + side * _rng.randf_range(0.2, 1.1) + Vector3(0, -0.25, 0)).normalized()
				var bend := side.rotated(n[i], _rng.randf_range(-1.5, 1.5))
				var long := _rng.randf_range(0.005, 0.0105)
				var first := v.size()
				var id := _rng.randf()
				for r in 3:
					var s := r / 2.0
					var p := at[i] - n[i] * 0.001 + (dir * s + bend * 0.55 * s * s) * long
					var way := (dir + bend * 1.1 * s).normalized()
					for u: float in [-1.0, 1.0]:
						v.append(p)
						nn.append(n[i])
						t.append_array([way.x, way.y, way.z, 1.0])
						c.append(Color(lerpf(0.75, 1.0, s), id, col[i].b if name_ != "wool" else 0.0))
						uv.append(Vector2(u, s))
						uv2.append(Vector2(id, 0.00026))
						root.append_array([at[i].x, at[i].y, at[i].z, 1.0])
						for w in 4:
							bones.append(a[Mesh.ARRAY_BONES][i * 4 + w])
							weights.append(a[Mesh.ARRAY_WEIGHTS][i * 4 + w])
					if r < 2:
						var p0 := first + r * 2
						ids.append_array([p0, p0 + 2, p0 + 1, p0 + 1, p0 + 2, p0 + 3])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = nn
	out[Mesh.ARRAY_TANGENT] = t
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_CUSTOM0] = root
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	out[Mesh.ARRAY_INDEX] = ids
	return out

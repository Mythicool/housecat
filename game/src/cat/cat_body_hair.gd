class_name CatBodyHair
extends RefCounted
## Builds everything that is a single hair: long hairs that stand out of the coat, tufts in the ears, whiskers.

const ROWS := 5                  ## cross lines of one hair of the coat


## Roots of the longer hairs, spread evenly over the skin.
static func roots(m: SdfMesher, bounds: AABB, cell: float) -> Array:
	return m.dots({"bounds": bounds, "cell": cell, "scatter": 0.95})


## Ribbons from roots: every corner of a ribbon is a copy of its root, the shader does the rest. order: how many rows of two corners.
static func ribbons(base: Array, rows: int) -> Array:
	var n: int = base[Mesh.ARRAY_VERTEX].size()
	var a := CatBodyFur.copies(base, rows * 2)
	var ids := PackedInt32Array()
	ids.resize(n * (rows - 1) * 6)
	var at := 0
	for i in n:
		for r in rows - 1:
			var p := i + r * 2 * n
			ids[at] = p
			ids[at + 1] = p + n
			ids[at + 2] = p + 2 * n
			ids[at + 3] = p + n
			ids[at + 4] = p + 3 * n
			ids[at + 5] = p + 2 * n
			at += 6
	a[Mesh.ARRAY_INDEX] = ids
	return a


## Long soft hairs that grow from the front rim of the ear across its opening.
static func ear_tufts(m: SdfMesher, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var foot := CatBodyBones.joint("eye_r") * Vector3(0, 1, 1) + Vector3(24.5, 14.0, 18.0) * 0.001     # EAR_FOOT in marks.gdshaderinc
	var y := Vector3(0.42, 0.90, 0.03).normalized()
	var z := Vector3(0.50, 0.0, -0.86)
	z = (z - y * z.dot(y)).normalized()
	var x := z.cross(y)
	var pos := PackedVector3Array()
	var dir := PackedVector3Array()
	var long := PackedFloat32Array()
	for i in count:
		var side := 1.0 if i % 2 == 0 else -1.0
		var inner := rng.randf() < 0.72
		var t := pow(rng.randf(), 1.3)
		var w := 18.0 * pow(1.0 - pow(t * 0.75, 1.8), 0.8)
		var e := Vector3(-w * rng.randf_range(0.70, 0.98), lerpf(-3.0, 30.0, t), 0.0) if inner else Vector3(w * rng.randf_range(0.75, 0.97), lerpf(-1.0, 16.0, t), 0.0)
		var u := clampf(e.x / w, -1.0, 1.0)
		e.z = -13.0 * (1.0 - 0.85 * pow(clampf(e.y / 45.0, 0.0, 1.0), 2.0)) * (1.0 - u * u) + 1.2
		var d := Vector3(0.75 if inner else -0.55, 0.62 + rng.randfn(0.0, 0.16), rng.randf_range(0.0, 0.35)).normalized()
		var p := foot + (x * e.x + y * e.y + z * e.z) * 0.001
		var q := x * d.x + y * d.y + z * d.z
		pos.append(p * Vector3(side, 1, 1))
		dir.append(q * Vector3(side, 1, 1))
		long.append(rng.randf_range(10.0, 18.0) * (1.0 - 0.45 * t) * (1.0 if inner else 0.6))
	var a := m.paint(pos)
	for i in pos.size():
		a[Mesh.ARRAY_VERTEX][i] = pos[i]
		var n: Vector3 = (z + x * 0.2) * Vector3(signf(pos[i].x), 1, 1)
		n = (n - dir[i] * n.dot(dir[i])).normalized()
		a[Mesh.ARRAY_NORMAL][i] = n
		for k in 3: a[Mesh.ARRAY_TANGENT][i * 4 + k] = dir[i][k]
		a[Mesh.ARRAY_COLOR][i] = Color(long[i] / 30.0, 1.0, 0.0, 1.0)
		a[Mesh.ARRAY_CUSTOM1][i * 4 + 3] = 1.0
	return a

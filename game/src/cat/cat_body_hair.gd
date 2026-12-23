class_name CatBodyHair
extends RefCounted
## Builds everything that is a single hair: long hairs that stand out of the coat, tufts in the ears, whiskers.


## Roots of the longer hairs, spread evenly over the skin.
static func roots(m: SdfMesher, bounds: AABB, cell: float, part := 0) -> Array:
	return m.dots({"part": part, "bounds": bounds, "cell": cell, "scatter": 0.95})


## Long soft hairs that grow from the front rim of the ear across its opening.
static func ear_tufts(m: SdfMesher, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var foot := CatBodyBones.joint("eye_r") * Vector3(0, 1, 1) + Vector3(26.5, 14.0, 19.0) * 0.001     # EAR_FOOT in marks.gdshaderinc
	var y := Vector3(0.47, 0.88, 0.02).normalized()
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
		var w := 18.0 * pow(1.0 - pow(t * 0.75, 2.0), 0.72)
		var e := Vector3(-w * rng.randf_range(0.70, 0.98), lerpf(-3.0, 30.0, t), 0.0) if inner else Vector3(w * rng.randf_range(0.75, 0.97), lerpf(-1.0, 16.0, t), 0.0)
		var u := clampf(e.x / w, -1.0, 1.0)
		e.z = -13.0 * (1.0 - 0.85 * pow(clampf(e.y / 41.0, 0.0, 1.0), 2.0)) * (1.0 - u * u) + 1.2
		var d := Vector3(0.75 if inner else -0.55, 0.62 + rng.randfn(0.0, 0.16), rng.randf_range(0.0, 0.35)).normalized()
		var p := foot + (x * e.x + y * e.y + z * e.z) * 0.001
		var q := x * d.x + y * d.y + z * d.z
		pos.append(p * Vector3(side, 1, 1))
		dir.append(q * Vector3(side, 1, 1))
		long.append(rng.randf_range(10.0, 18.0) * (1.0 - 0.45 * t) * (1.0 if inner else 0.6))
	for i in count * 3:                                   # a soft pale fringe along the whole rim
		var side := 1.0 if i % 2 == 0 else -1.0
		var out := 1.0 if rng.randf() < 0.5 else -1.0
		var t := rng.randf_range(0.02, 0.985)
		var w := 18.0 * pow(maxf(1.0 - t * t, 0.0), 0.72) + 0.4
		var e := Vector3(1.8 * sin(3.14 * t) + out * (w - 0.5), t * 41.0, rng.randf_range(-0.9, 0.2))
		var d := Vector3(out * lerpf(0.75, 0.25, t), 0.75 + rng.randfn(0.0, 0.12), rng.randf_range(-0.25, 0.35)).normalized()
		pos.append((foot + (x * e.x + y * e.y + z * e.z) * 0.001) * Vector3(side, 1, 1))
		dir.append((x * d.x + y * d.y + z * d.z) * Vector3(side, 1, 1))
		long.append(rng.randf_range(3.0, 5.4) * (1.0 - 0.35 * t))
	var a := m.paint(pos)
	for i in pos.size():
		a[Mesh.ARRAY_VERTEX][i] = pos[i]
		var n: Vector3 = (z + x * 0.2) * Vector3(signf(pos[i].x), 1, 1)
		n = (n - dir[i] * n.dot(dir[i])).normalized()
		a[Mesh.ARRAY_NORMAL][i] = n
		for k in 3: a[Mesh.ARRAY_TANGENT][i * 4 + k] = dir[i][k]
		a[Mesh.ARRAY_COLOR][i] = Color(long[i] / 30.0, 1.0, 0.0, 1.0)
		a[Mesh.ARRAY_CUSTOM0][i * 4 + 3] = 2.0      # tells the shader that this is a tuft
	return a


## Whiskers: [x, y, z of the root, length, direction x, y, z, bend y, z], right side, millimetres from the middle between the eyes.
const PAD := [
	[13.5, -10.4, -20.0, 22, 0.74, 0.42, -0.10, -0.10, 0.30], [14.0, -10.2, -16.0, 34, 0.80, 0.40, 0.05, -0.12, 0.30], [14.5, -10.0, -12.5, 42, 0.82, 0.36, 0.22, -0.14, 0.28],
	[12.0, -12.6, -23.0, 20, 0.80, 0.12, -0.28, -0.14, 0.26], [14.5, -12.6, -19.2, 40, 0.90, 0.16, -0.12, -0.18, 0.28], [15.0, -12.5, -15.5, 58, 0.93, 0.14, 0.05, -0.20, 0.28], [15.0, -12.4, -11.8, 66, 0.92, 0.12, 0.22, -0.22, 0.26],
	[11.5, -15.0, -23.2, 18, 0.80, -0.16, -0.30, -0.16, 0.24], [14.0, -15.0, -19.5, 38, 0.92, -0.08, -0.14, -0.22, 0.26], [15.0, -15.0, -15.8, 58, 0.95, -0.10, 0.03, -0.25, 0.26], [15.0, -15.0, -12.2, 68, 0.94, -0.10, 0.18, -0.26, 0.24],
	[10.5, -17.4, -21.5, 14, 0.74, -0.50, -0.26, -0.16, 0.20], [13.0, -17.3, -17.8, 30, 0.84, -0.42, -0.08, -0.22, 0.22], [13.5, -17.2, -14.0, 44, 0.86, -0.38, 0.10, -0.26, 0.22]]
const OTHER := [
	[11.0, 15.5, -4.0, 20, 0.30, 0.82, -0.36, -0.10, 0.75], [13.5, 16.0, -3.0, 28, 0.42, 0.80, -0.28, -0.14, 0.75], [16.0, 15.8, -2.0, 26, 0.55, 0.75, -0.22, -0.18, 0.70],
	[18.5, 15.0, -1.0, 20, 0.66, 0.68, -0.18, -0.18, 0.60], [12.5, 18.0, -1.0, 16, 0.36, 0.84, -0.20, -0.10, 0.70],
	[33.0, -6.0, 8.0, 26, 0.86, 0.06, 0.28, -0.18, 0.30], [32.5, -10.0, 10.0, 20, 0.84, -0.10, 0.30, -0.18, 0.28],
	[4.0, -28.0, -20.0, 11, 0.30, -0.80, -0.42, -0.10, 0.25], [6.0, -27.0, -17.0, 9, 0.50, -0.80, -0.20, -0.10, 0.25]]
const WHISKER_ROWS := 14

static func whiskers(m: SdfMesher) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mid := CatBodyBones.joint("eye_r") * Vector3(0, 1, 1)
	var pos := PackedVector3Array()
	var rows: Array[Array] = []
	for side in [1.0, -1.0]:
		for w: Array in PAD + OTHER:
			pos.append(mid + Vector3(w[0] * side, w[1] + rng.randfn(0.0, 0.25), w[2] + rng.randfn(0.0, 0.25)) * 0.001)
			rows.append([w, side])
	var a := m.paint(m.settle(pos))
	for i in rows.size():
		var w: Array = rows[i][0]
		var side: float = rows[i][1]
		var d := (Vector3(w[4] * side, w[5], w[6]).normalized() + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.035).normalized()
		var c := Vector3(0.0, w[7], w[8]) + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.03
		a[Mesh.ARRAY_NORMAL][i] = d
		var u := c.normalized()
		for k in 3: a[Mesh.ARRAY_TANGENT][i * 4 + k] = u[k]
		a[Mesh.ARRAY_TANGENT][i * 4 + 3] = 1.0
		a[Mesh.ARRAY_COLOR][i] = Color(w[3] * rng.randf_range(0.92, 1.08) / 100.0, c.length(), 1.0 if PAD.has(w) else 0.0, rng.randf())
	return a

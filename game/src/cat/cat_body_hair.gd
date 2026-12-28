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
	var sweep := PackedFloat32Array()
	# Clusters have a common direction but different tips. Start on the curved
	# leaf itself so the long hairs emerge from the rim rather than the head.
	for i in count * 3:
		var side := 1.0 if i % 2 == 0 else -1.0
		var inner := rng.randf() < 0.63
		var lock := rng.randi_range(0, 8 if inner else 5)
		var h := clampf(5.0 + lock * 3.18 + rng.randfn(0.0, 1.42), 3.0, 33.0)
		var t := h / 41.0
		var w := 18.0 * pow(1.0 - t * t, 0.72) + 0.4
		var u := (-1.0 if inner else 1.0) * rng.randf_range(0.72, 0.97)
		var depth := 13.0 * (1.0 - 0.85 * t * t)
		var slope := 2.0 * depth * u / w
		var e := Vector3(1.8 * sin(3.14 * t) + u * w, h, -depth * (1.0 - u * u) + 1.2 * sqrt(1.0 + slope * slope))
		# Each spray leans towards the tip a little differently. Hairs on the
		# outer wall cross the lower bowl, leaving the upper leaf open.
		var rise := (0.73 if inner else 0.81) + 0.34 * sin(lock * 2.3 + side * 0.45) + rng.randfn(0.0, 0.16)
		var d := Vector3(0.88 if inner else -1.05, rise, rng.randf_range(-0.11, 0.30)).normalized()
		pos.append((foot + (x * e.x + y * e.y + z * e.z) * 0.001) * Vector3(side, 1, 1))
		dir.append((x * d.x + y * d.y + z * d.z) * Vector3(side, 1, 1))
		var size := (23.0 if inner else 16.5) * (1.0 - 0.84 * t) * (0.94 + 0.27 * sin(lock * 3.8 + side * 0.35))
		long.append(size * lerpf(0.30, 1.18, pow(rng.randf(), 0.78)))
		sweep.append((-1.0 if inner else 1.0) * rng.randf_range(0.02, 0.39))
	for i in count * 3:                                   # a soft pale fringe along the whole rim
		var side := 1.0 if i % 2 == 0 else -1.0
		var out := 1.0 if rng.randf() < 0.5 else -1.0
		var t := rng.randf_range(0.02, 0.985)
		var w := 18.0 * pow(maxf(1.0 - t * t, 0.0), 0.72) + 0.4
		var e := Vector3(1.8 * sin(3.14 * t) + out * (w - 0.5), t * 41.0, rng.randf_range(-0.9, 0.2))
		var d := Vector3(out * lerpf(0.62, -0.42, t) + rng.randfn(0.0, 0.21), 0.82, rng.randf_range(-0.33, 0.44)).normalized()
		pos.append((foot + (x * e.x + y * e.y + z * e.z) * 0.001) * Vector3(side, 1, 1))
		dir.append((x * d.x + y * d.y + z * d.z) * Vector3(side, 1, 1))
		long.append(rng.randf_range(1.6, 5.8) * (1.0 - 0.34 * t))
		sweep.append(out * rng.randf_range(-0.05, 0.26))
	pos = m.settle(pos)
	var a := m.paint(pos)
	for i in pos.size():
		a[Mesh.ARRAY_VERTEX][i] = pos[i]
		var n: Vector3 = (z + x * 0.2) * Vector3(signf(pos[i].x), 1, 1)
		n = (n - dir[i] * n.dot(dir[i])).normalized()
		a[Mesh.ARRAY_NORMAL][i] = n
		for k in 3: a[Mesh.ARRAY_TANGENT][i * 4 + k] = dir[i][k]
		a[Mesh.ARRAY_COLOR][i] = Color(long[i] / 30.0, 0.5 + sweep[i], 0.0, 1.0)
		a[Mesh.ARRAY_CUSTOM0][i * 4 + 3] = 2.0 if i < count * 3 else 3.0     # ear tuft or fringe
	return a


## Four staggered rows. [row, column, length, initial direction xyz, bend yz].
## Follicles wrap around each pad, matching whisker_spots in coat.gdshaderinc.
const PAD := [
	[0, 0, 24, 0.73, 0.35, -0.52, -0.14, 0.44], [0, 1, 38, 0.82, 0.39, -0.25, -0.22, 0.42], [0, 2, 50, 0.83, 0.45, -0.04, -0.25, 0.40],
	[1, 0, 19, 0.68, 0.07, -0.65, -0.10, 0.32], [1, 1, 42, 0.86, 0.16, -0.39, -0.19, 0.30], [1, 2, 62, 0.92, 0.22, -0.09, -0.23, 0.38], [1, 3, 72, 0.94, 0.28, 0.11, -0.22, 0.38],
	[2, 0, 18, 0.68, -0.21, -0.65, -0.18, 0.29], [2, 1, 40, 0.88, -0.13, -0.32, -0.24, 0.30], [2, 2, 63, 0.95, -0.04, -0.14, -0.30, 0.32], [2, 3, 74, 0.94, 0.04, 0.16, -0.26, 0.28],
	[3, 0, 16, 0.72, -0.49, -0.48, -0.12, 0.22], [3, 1, 31, 0.86, -0.36, -0.30, -0.27, 0.23], [3, 2, 48, 0.87, -0.31, -0.03, -0.31, 0.22]]
## Other whiskers use [x, y, z of the root, length, direction xyz, bend yz], millimetres from the middle between the eyes.
const OTHER := [
	[11.0, 15.5, -4.0, 20, 0.30, 0.82, -0.36, -0.10, 0.75], [13.5, 16.0, -3.0, 28, 0.42, 0.80, -0.28, -0.14, 0.75], [16.0, 15.8, -2.0, 26, 0.55, 0.75, -0.22, -0.18, 0.70],
	[18.5, 15.0, -1.0, 20, 0.66, 0.68, -0.18, -0.18, 0.60], [12.5, 18.0, -1.0, 16, 0.36, 0.84, -0.20, -0.10, 0.70],
	[33.0, -6.0, 8.0, 26, 0.86, 0.06, 0.28, -0.18, 0.30], [32.5, -10.0, 10.0, 20, 0.84, -0.10, 0.30, -0.18, 0.28],
	[4.0, -28.0, -20.0, 11, 0.30, -0.80, -0.42, -0.10, 0.25], [6.0, -27.0, -17.0, 9, 0.50, -0.80, -0.20, -0.10, 0.25]]
const WHISKER_ROWS := 14


static func _pad_root(row: int, column: int) -> Vector3:
	var angle: float = [0.38, 0.13, 0.26, 0.45][row] + 0.36 * column
	var height := -11.15 - 2.12 * row + 0.38 * angle
	var radius := sqrt(1.0 - pow((height + 15.4) / 7.5, 2.0))
	return Vector3(7.9 + 9.0 * radius * sin(angle), height, -17.4 - 10.1 * radius * cos(angle))


static func whiskers(m: SdfMesher) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mid := CatBodyBones.joint("eye_r") * Vector3(0, 1, 1)
	var pos := PackedVector3Array()
	var rows: Array[Array] = []
	for side in [1.0, -1.0]:
		for w: Array in PAD + OTHER:
			var pad := w.size() == 8
			var root := _pad_root(w[0], w[1]) if pad else Vector3(w[0], w[1], w[2])
			root.y += rng.randfn(0.0, 0.09 if pad else 0.13)
			root.z += rng.randfn(0.0, 0.09 if pad else 0.18)
			pos.append(mid + root * Vector3(side, 1.0, 1.0) * 0.001)
			rows.append([w.slice(2 if pad else 3), side, pad])
	var a := m.paint(m.settle(pos))
	for i in rows.size():
		var w: Array = rows[i][0]
		var side: float = rows[i][1]
		if rows[i][2]:
			# The cheek blends into the pad, so settling on the nearest
			# point can slide a root away from its spot. Intersect the row
			# at the intended angle and height with the local tangent plane.
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][i]
			var origin := mid + Vector3(0.0079 * side, 0.0, -0.0174)
			var radial := ((pos[i] - origin) * Vector3(1, 0, 1)).normalized()
			var surface: Vector3 = a[Mesh.ARRAY_VERTEX][i]
			var reach := n.dot(surface - pos[i]) / maxf(n.dot(radial), 0.45)
			var follicle := pos[i] + radial * reach
			a[Mesh.ARRAY_VERTEX][i] = follicle
			for k in 3: a[Mesh.ARRAY_CUSTOM0][i * 4 + k] = follicle[k]
		var d := (Vector3(w[1] * side, w[2], w[3]).normalized() + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.045).normalized()
		var c := Vector3(0.0, w[4], w[5]) + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.032
		a[Mesh.ARRAY_NORMAL][i] = d
		var u := c.normalized()
		for k in 3: a[Mesh.ARRAY_TANGENT][i * 4 + k] = u[k]
		a[Mesh.ARRAY_TANGENT][i * 4 + 3] = 1.0
		a[Mesh.ARRAY_COLOR][i] = Color(w[0] * rng.randf_range(0.90, 1.08) / 100.0, c.length(), 1.0 if rows[i][2] else 0.0, rng.randf())
	return a

extends RefCounted
## Where big things stand on the floor, so that it gets dark and full of lint around their feet. Without that they seem to float.
## Reads the bodies of all parts once, when the whole place stands, and draws a small map of them from above on another core. floor.gdshader asks the map:
##   red: how much light still gets in here     green: 1 at the foot of a thing .. 0 half a metre away

const FROM := Vector2(18.0, -28.0)
const CELL := 0.125
const SIZE := Vector2i(288, 448)
const FLOOR := 0.5
const TOUCH := 0.16                            ## what hangs lower than that stands on the floor
const HIGH := 1.7                              ## what hangs higher gives no shade of its own
const TALL := 0.7                              ## what ends lower than that keeps less light away: the edge of the coins is a finger high and had a black pit around it


## For the material of the floor. It fades in, because the cat is there already.
static func lay(place: Node3D, floor_: ShaderMaterial) -> void:
	var list: Array[Array] = []          # [triangles, their place]
	var n := 0
	for c: CollisionShape3D in place.find_children("*", "CollisionShape3D", true, false):
		if not c.get_parent() is StaticBody3D or c.shape == null or c.disabled: continue
		var t := _low_part(c)
		if not t.is_empty(): list.append([t, c.global_transform if c.shape is ConcavePolygonShape3D else Transform3D.IDENTITY])
		n += 1
		if n % 40 == 0: await place.get_tree().process_frame
	var made: Array[Image] = []
	var job := WorkerThreadPool.add_task(func() -> void: made.append(_draw(list)), false, "feet of things")
	while not WorkerThreadPool.is_task_completed(job): await place.get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(job)
	floor_.set_shader_parameter("feet", ImageTexture.create_from_image(made[0]))
	place.create_tween().tween_method(func(v: float) -> void: floor_.set_shader_parameter("feet_on", v), 0.0, 1.0, 0.6)


## The triangles of a body that come near the floor. The boxes of floor and walls are not things.
static func _low_part(c: CollisionShape3D) -> PackedVector3Array:
	var at := c.global_transform
	var r := PackedVector3Array()
	var s := c.shape
	if s is BoxShape3D:
		var h := (s as BoxShape3D).size * 0.5
		if h.x > 17.0 or h.z > 17.0: return r
		var p: Array[Vector3] = []
		for i in 8: p.append(at * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
		if _lowest(p) < FLOOR + HIGH: for q: int in [0, 1, 5, 0, 5, 4, 0, 1, 3, 0, 3, 2, 4, 5, 7, 4, 7, 6, 0, 2, 6, 0, 6, 4, 1, 3, 7, 1, 7, 5, 2, 3, 7, 2, 7, 6]: r.append(p[q])
	elif s is ConcavePolygonShape3D: r = (s as ConcavePolygonShape3D).get_faces()
	elif s is ConvexPolygonShape3D or s is CylinderShape3D or s is SphereShape3D or s is CapsuleShape3D:
		var p: Array[Vector3] = []
		if s is ConvexPolygonShape3D: for v in (s as ConvexPolygonShape3D).points: p.append(at * v)
		else:
			var b := s.get_debug_mesh().get_aabb()
			for i in 16: for y: float in [b.position.y, b.end.y]: p.append(at * Vector3(cos(i * TAU / 16.0) * b.size.x * 0.5, y, sin(i * TAU / 16.0) * b.size.z * 0.5))
		var low := _lowest(p)
		if low > FLOOR + HIGH: return r
		var high := low
		var flat := PackedVector2Array()
		for v in p:
			flat.append(Vector2(v.x, v.z))
			high = maxf(high, v.y)
		var hull := Geometry2D.convex_hull(flat)
		for y: float in [low, high]: for i in range(1, hull.size() - 2): for q: int in [0, i, i + 1]: r.append(Vector3(hull[q].x, y, hull[q].y))
	return r


static func _lowest(p: Array[Vector3]) -> float:
	var low := INF
	for v in p: low = minf(low, v.y)
	return low


static func _draw(list: Array[Array]) -> Image:
	var air := PackedFloat32Array()          # metres of air between the floor and what is above it
	air.resize(SIZE.x * SIZE.y)
	air.fill(9.0)
	var top := PackedFloat32Array()          # how far it reaches up there, downwards, because _fill() keeps the lowest
	top.resize(air.size())
	for a in list:
		var t: PackedVector3Array = (a[1] as Transform3D) * (a[0] as PackedVector3Array)
		for i in range(0, t.size() - 2, 3):
			var low := minf(t[i].y, minf(t[i + 1].y, t[i + 2].y)) - FLOOR
			var high := maxf(t[i].y, maxf(t[i + 1].y, t[i + 2].y)) - FLOOR
			var on: Array[Vector2] = []
			for q in 3: on.append((Vector2(t[i + q].x, t[i + q].z) - FROM) / CELL)
			if low < HIGH and low > -1.4: _fill(air, on[0], on[1], on[2], maxf(low, 0.0))
			if high > 0.05: _fill(top, on[0], on[1], on[2], -minf(high, TALL))
	var foot := air.duplicate()          # cells to the next thing that touches the floor, a low one counts as if it were further away
	var over := PackedFloat32Array()
	over.resize(air.size())
	for i in air.size():
		var tall := -top[i] / TALL
		foot[i] = (1.0 - tall) * 1.2 / CELL if air[i] < TOUCH else 99.0
		over[i] = clampf(1.0 - air[i] / HIGH, 0.0, 1.0) * tall
	_spread(foot)
	for turn in 2: _blur(over, 3)
	var bytes := PackedByteArray()
	bytes.resize(air.size() * 2)
	for i in air.size():
		var d := foot[i] * CELL
		bytes[i * 2] = int(255.0 * (1.0 - 0.72 * exp(-d / 0.20)) * (1.0 - 0.42 * exp(-d / 1.15)) * (1.0 - 0.72 * over[i]))
		bytes[i * 2 + 1] = int(255.0 * exp(-d / 0.30))
	return Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RG8, bytes)


static func _fill(into: PackedFloat32Array, a: Vector2, b: Vector2, c: Vector2, value: float) -> void:
	var from := Vector2i(maxi(int(minf(a.x, minf(b.x, c.x))), 0), maxi(int(minf(a.y, minf(b.y, c.y))), 0))
	var to := Vector2i(mini(int(maxf(a.x, maxf(b.x, c.x))), SIZE.x - 1), mini(int(maxf(a.y, maxf(b.y, c.y))), SIZE.y - 1))
	var small := to.x - from.x < 2 and to.y - from.y < 2
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if small or Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), a, b, c): into[y * SIZE.x + x] = minf(into[y * SIZE.x + x], value)


## Distances in cells, there and back.
static func _spread(d: PackedFloat32Array) -> void:
	var w := SIZE.x
	for y in SIZE.y:
		for x in w:
			var i := y * w + x
			if x > 0: d[i] = minf(d[i], d[i - 1] + 1.0)
			if y > 0:
				d[i] = minf(d[i], d[i - w] + 1.0)
				if x > 0: d[i] = minf(d[i], d[i - w - 1] + 1.414)
				if x < w - 1: d[i] = minf(d[i], d[i - w + 1] + 1.414)
	for y in range(SIZE.y - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			if x < w - 1: d[i] = minf(d[i], d[i + 1] + 1.0)
			if y < SIZE.y - 1:
				d[i] = minf(d[i], d[i + w] + 1.0)
				if x > 0: d[i] = minf(d[i], d[i + w - 1] + 1.414)
				if x < w - 1: d[i] = minf(d[i], d[i + w + 1] + 1.414)


static func _blur(d: PackedFloat32Array, by: int) -> void:
	var w := SIZE.x
	for way: Vector2i in [Vector2i(1, w), Vector2i(w, 1)]:
		var long := w if way.x == 1 else SIZE.y
		for line in (SIZE.y if way.x == 1 else w):
			var sum := 0.0
			var old := PackedFloat32Array()
			for i in long: old.append(d[line * way.y + i * way.x])
			for i in range(-by, long):
				if i + by < long: sum += old[i + by]
				if i - by - 1 >= 0: sum -= old[i - by - 1]
				if i >= 0: d[line * way.y + i * way.x] = sum / (by * 2 + 1)

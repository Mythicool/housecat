extends RefCounted
## The hills: a cream blanket as wide as a street, thrown over everything that lies below it, a blue one in front of the organ, and a jumper that somebody has dropped on the eastern hill.
## All of them share one grid. Each layer lies on those below, so high(p) is always the uppermost wool, and the body of the hills is exactly what one sees.
## Everything here is arithmetic and runs on another core (work).

const Wool := preload("res://src/under/dunes/wool.gd")

const FROM := Vector2(22.0, -27.6)
const CELL := 0.15
const N := Vector2i(153, 141)
const FLOOR := 0.5
const NOTHING := -99.0
const STEEP := 0.82                               ## metres up for each metre along the grid
## x, z, height, radius
const HILLS: Array[Vector4] = [Vector4(30.5, -11.7, 2.5, 2.6), Vector4(24.9, -14.9, 3.0, 2.7), Vector4(33.9, -17.7, 3.2, 2.4), Vector4(40.1, -14.3, 3.1, 3.0), Vector4(25.0, -21.8, 1.7, 3.0), Vector4(28.6, -16.9, 0.5, 2.0)]
const SUN := Vector3(30.5, 3.20, -10.96)          ## the cushion: the light of the crack at z -22.4 falls just there
const TERRACE := 1.6                              ## the wool before the organ is flat, and so high
const CREAM := Color(0.84, 0.70, 0.49)
const BLUE := Color(0.23, 0.33, 0.43)
const RUST := Color(0.46, 0.155, 0.075)
const NECK := Vector2(0.35, -0.937)               ## the way from the hem of the jumper to its neck
const JUMPER := Vector2(40.0, -14.6)
## The sleeve that one can go through, from the shoulder to the cuff. wear.gd puts the roof on it.
const SLEEVE: Array[Vector2] = [Vector2(38.9, -16.7), Vector2(37.2, -16.6), Vector2(35.6, -15.4), Vector2(33.7, -14.6), Vector2(31.9, -14.9), Vector2(30.5, -15.8)]
const INSIDE: Array[Vector2] = [Vector2(38.9, -16.7), Vector2(37.2, -16.6), Vector2(35.6, -15.4), Vector2(33.7, -14.6), Vector2(32.0, -14.9)]          ## its lower side ends before the cuff
const ARM: Array[Vector2] = [Vector2(41.9, -15.3), Vector2(42.7, -13.9), Vector2(42.9, -12.3)]
const VENTS := [Vector2(24.4, -11.4), Vector2(33.3, -21.6), Vector2(34.6, -9.9), Vector2(42.2, -10.4)]
const SOCKET_RADIUS := 0.522
const FLAT: Array[Vector3] = [Vector3(SUN.x, SUN.z, 0.95), Vector3(33.3, -21.9, 0.8), Vector3(24.4, -11.4, 0.75), Vector3(42.2, -10.4, 0.75), Vector3(34.6, -9.9, 0.75), Vector3(36.6, -12.0, 1.0), Vector3(38.0, -11.45, 0.9)]          ## x, z, radius: here nothing is folded (cushion, nozzles, mitten)

static var _noise: FastNoiseLite

var buf := Wool.Buf.new()
var high := PackedFloat32Array()                  ## the uppermost wool at each point of the grid, NOTHING outside
var shape: ConcavePolygonShape3D


func work() -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = 77
	_noise.frequency = 1.0
	_noise.fractal_octaves = 2
	high.resize(N.x * N.y)
	high.fill(FLOOR)
	_layer(_blanket, CREAM, 0, 0.0, Vector2(24, -26), true)
	_layer(_blue, BLUE, 5, deg_to_rad(3.0), Vector2(28, -25), false)
	_layer(_jumper, RUST, 6, atan2(NECK.x, -NECK.y), JUMPER, false)
	var f := PackedVector3Array()
	for j in N.y - 1:
		for i in N.x - 1:
			var a := j * N.x + i
			if maxf(maxf(high[a], high[a + 1]), maxf(high[a + N.x], high[a + N.x + 1])) < FLOOR + 0.01: continue          # the edge comes down to the floor, or a cat would slip under the blanket
			f.append_array([_point(i, j), _point(i + 1, j), _point(i, j + 1), _point(i + 1, j), _point(i + 1, j + 1), _point(i, j + 1)])
	shape = ConcavePolygonShape3D.new()
	shape.set_faces(f)


func _point(i: int, j: int) -> Vector3: return Vector3(FROM.x + i * CELL, high[j * N.x + i], FROM.y + j * CELL)


## The height of the wool below or above a place. Outside of the hills the floor.
func at(x: float, z: float) -> float:
	var g := (Vector2(x, z) - FROM) / CELL
	var i := clampi(int(g.x), 0, N.x - 2)
	var j := clampi(int(g.y), 0, N.y - 2)
	var u := clampf(g.x - i, 0.0, 1.0)
	var w := clampf(g.y - j, 0.0, 1.0)
	var k := j * N.x + i
	return maxf(lerpf(lerpf(high[k], high[k + 1], u), lerpf(high[k + N.x], high[k + N.x + 1], u), w), FLOOR)


## One cloth on top of all that is there. f(p) gives [metres to its edge (+ inside), thickness, dye zone (negative for the blanket border), ribs 0..1]. ground: it makes the hills itself.
func _layer(f: Callable, dye: Color, pattern: int, turn: float, zero: Vector2, ground: bool) -> void:
	var h := PackedFloat32Array()
	var more: Array[Vector2] = []
	h.resize(N.x * N.y)
	more.resize(N.x * N.y)
	for j in N.y:
		for i in N.x:
			var p := FROM + Vector2(i, j) * CELL
			var k := j * N.x + i
			var r: Array = f.call(p)
			var d: float = r[0]
			if d < -0.45:
				h[k] = NOTHING
				continue
			more[k] = Vector2(r[2], r[3])
			var below := _hills(p, d) if ground else high[k]
			h[k] = below + (float(r[1]) * (1.0 - exp(-d * 0.9 / float(r[1]))) if d > 0.0 else d * 0.9)          # equally steep on both sides of the edge, or the edge would be a saw
	if ground:
		_soften(h)
		_seat_vents(h)
	if pattern == 6:
		# The blanket is in the shade beneath the jumper. It shows through
		# the dropped stitch and the moth holes, and just beyond the hem.
		for i in buf.v.size():
			var v := buf.v[i]
			if v.x < 29.0 or v.z < -18.8 or v.z > -10.6: continue
			var cell := Vector2i(((Vector2(v.x, v.z) - FROM) / CELL).round())
			var gap := h[cell.y * N.x + cell.x] - v.y
			if gap <= -0.15: continue
			var light := lerpf(1.0, 0.32, smoothstep(-0.15, 0.08, gap))
			buf.c[i] *= Color(light, light, light, 1.0)
	var number := PackedInt32Array()
	number.resize(N.x * N.y)
	number.fill(-1)
	var axis := Vector2(cos(turn), sin(turn))
	for j in N.y:
		for i in N.x:
			var k := j * N.x + i
			if h[k] == NOTHING: continue
			var l := h[k - 1] if i > 0 and h[k - 1] != NOTHING else h[k]
			var m := h[k + 1] if i < N.x - 1 and h[k + 1] != NOTHING else h[k]
			var o := h[k - N.x] if j > 0 and h[k - N.x] != NOTHING else h[k]
			var q := h[k + N.x] if j < N.y - 1 and h[k + N.x] != NOTHING else h[k]
			var n := Vector3(l - m, CELL * 2.0, o - q).normalized()
			var p := FROM + Vector2(i, j) * CELL
			number[k] = buf.v.size()
			buf.v.append(Vector3(p.x, h[k], p.y))
			buf.n.append(n)
			var t := (Vector3(axis.x, 0, axis.y) - n * n.dot(Vector3(axis.x, 0, axis.y))).normalized()
			buf.t.append_array([t.x, t.y, t.z, 1.0])
			buf.c.append(Color(dye.r, dye.g, dye.b, more[k].y))
			var g := p - zero
			buf.uv.append(Vector2(g.dot(axis), g.dot(Vector2(-axis.y, axis.x))) / Wool.STITCH)
			buf.uv2.append(Vector2(pattern, more[k].x))
	_shade_sockets(number)
	for j in N.y - 1:
		for i in N.x - 1:
			var k := j * N.x + i
			var a := number[k]
			var b := number[k + 1]
			var c := number[k + N.x]
			var d := number[k + N.x + 1]
			if a < 0 or b < 0 or c < 0 or d < 0: continue
			buf.idx.append_array([a, b, c, b, d, c])
	for k in high.size(): if h[k] != NOTHING: high[k] = maxf(high[k], h[k])


## The metal blocks the diffuse light on the few rows of stitches beside
## it. Tint the two faces of the knit together, keeping the cuff marks.
func _shade_sockets(number: PackedInt32Array) -> void:
	for p: Vector2 in VENTS:
		var grid := (p - FROM) / CELL
		var cell := Vector2i(grid)
		for j in range(cell.y - 5, cell.y + 7):
			for i in range(cell.x - 5, cell.x + 7):
				var index := number[j * N.x + i]
				if index < 0: continue
				var d := (Vector2(i, j) - grid).length() * CELL - SOCKET_RADIUS
				var shade := lerpf(0.46, 1.0, smoothstep(-0.07, 0.21, d))
				buf.c[index] *= Color(shade, shade, shade, 1.0)


## A heavy vent compresses the uphill side of the quilt. Keep its centre
## and the downhill folds. The cloth normals, the pipe and the walking
## surface all sample this same grid, so nothing pokes through the grate.
func _seat_vents(h: PackedFloat32Array) -> void:
	for p: Vector2 in VENTS:
		var grid := (p - FROM) / CELL
		var cell := Vector2i(grid)
		var k := cell.y * N.x + cell.x
		var u := grid.x - cell.x
		var v := grid.y - cell.y
		var level := lerpf(lerpf(h[k], h[k + 1], u), lerpf(h[k + N.x], h[k + N.x + 1], u), v)
		for j in range(cell.y - 10, cell.y + 12):
			for i in range(cell.x - 10, cell.x + 12):
				var d := (Vector2(i, j) - grid).length() * CELL
				# Seat the 62 cm rim inside a smooth depression. Blend out
				# before the edge of this patch and leave the centre intact.
				if d < 0.19 or d >= 1.45: continue
				var a := 1.0 - smoothstep(0.67, 1.45, d)
				var b := j * N.x + i
				h[b] = lerpf(h[b], minf(h[b], level + 0.008), a)


## No slope steeper than a cat walks: whatever is too high for its neighbour comes down. Two ways over the grid are enough.
static func _soften(h: PackedFloat32Array) -> void:
	for back in 2:
		for a in N.y:
			for b in N.x:
				var i := N.x - 1 - b if back else b
				var j := N.y - 1 - a if back else a
				var k := j * N.x + i
				if h[k] < FLOOR + 0.1: continue
				var s := 1 if back else -1
				if i + s >= 0 and i + s < N.x and h[k + s] > FLOOR + 0.1: h[k] = minf(h[k], h[k + s] + STEEP * CELL)
				if j + s >= 0 and j + s < N.y and h[k + s * N.x] > FLOOR + 0.1: h[k] = minf(h[k], h[k + s * N.x] + STEEP * CELL)
	for turn in 5:          # that alone would leave pyramids, cloth has no edges
		var was := h.duplicate()
		for j in range(1, N.y - 1):
			for i in range(1, N.x - 1):
				var k := j * N.x + i
				if minf(minf(was[k - 1], was[k + 1]), minf(was[k - N.x], was[k + N.x])) > FLOOR + 0.2: h[k] = was[k] * 0.4 + (was[k - 1] + was[k + 1] + was[k - N.x] + was[k + N.x]) * 0.15


# --- what lies below the blankets ---

static func _hills(p: Vector2, d: float) -> float:
	var h := 0.0
	for q in HILLS: h += q.z * exp(-(p - Vector2(q.x, q.y)).length_squared() / (q.w * q.w))
	# cloth hangs over a hill in folds, they run down from its top and are bent on their way
	var bend := Vector2(_noise.get_noise_2d(p.x * 0.23, p.y * 0.23), _noise.get_noise_2d(p.x * 0.23 + 40.0, p.y * 0.23)) * 2.6
	var w := p + bend
	var ridge := 1.0 - absf(sin(w.x * 1.05 + w.y * 0.62))
	var small := 1.0 - absf(sin(w.x * 1.1 - w.y * 2.0 + 1.0))
	var fold := 0.26 * ridge * ridge + 0.13 * small * small + 0.12 * _noise.get_noise_2d(p.x * 0.5, p.y * 0.5)
	var calm := 1.0
	for q in FLAT: calm = minf(calm, smoothstep(q.z * 0.75, q.z * 1.9, p.distance_to(Vector2(q.x, q.y))))
	var stage := smoothstep(27.0, 29.2, p.x) * smoothstep(43.6, 42.0, p.x) * smoothstep(-19.4, -21.2, p.y) * smoothstep(-27.4, -25.6, p.y)
	h = lerpf(h + fold * calm, TERRACE - FLOOR - 0.34, stage)
	var top := SUN.y - FLOOR - 0.34 - 0.16
	h = lerpf(h, top, smoothstep(1.35, 0.55, p.distance_to(Vector2(SUN.x, SUN.z))))
	return FLOOR + 0.20 * smoothstep(0.0, 0.7, d) + h * smoothstep(-0.4, 3.2, d)


# --- the outlines ---

## Metres to the edge of a box with round corners, + inside.
static func _inside(p: Vector2, half: Vector2, round: float) -> float:
	var q := p.abs() - half + Vector2(round, round)
	return round - q.max(Vector2.ZERO).length() - minf(maxf(q.x, q.y), 0.0)


static func near(p: Vector2, line: Array[Vector2]) -> float:
	var r := INF
	for i in line.size() - 1: r = minf(r, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return r


func _blanket(p: Vector2) -> Array:
	var q := p - Vector2(33.0, -17.4)
	q += Vector2(sin(p.y * 0.9) * 0.22 + sin(p.y * 2.3) * 0.08, sin(p.x * 0.55 + 1.0) * 0.34 + sin(p.x * 1.7) * 0.10)
	var d := _inside(q, Vector2(10.5, 9.85), 1.0)
	return [d, 0.14, minf(d - 0.78, 0.0), smoothstep(0.62, 0.52, d)]


func _blue(p: Vector2) -> Array:
	var q := (p - Vector2(35.1, -22.7)).rotated(-0.05)
	q.y += 0.16 * sin(p.x * 0.8)
	var d := _inside(q, Vector2(7.1, 2.55), 0.5)
	return [d, 0.12, 1.0 if d < 0.40 else 0.0, 0.0]


func _jumper(p: Vector2) -> Array:
	var q := p - JUMPER
	var along := q.dot(NECK)
	var aside := q.dot(Vector2(-NECK.y, NECK.x))
	var body := _inside(Vector2(aside + 0.10 * sin(along * 1.6), along), Vector2(2.25 - 0.10 * along, 2.8), 0.55)
	var neck := Vector2(aside, along - 2.75).length() - 0.80
	var arm := 0.72 - near(p, ARM)
	var sleeve := 0.68 - near(p, INSIDE)
	var d := maxf(body, arm)
	if neck < 0.0: return [maxf(d, 0.05), 0.03, 0.0, 0.0]
	if sleeve > d: return [sleeve, 0.05, 0.0, 0.0]
	return [d, 0.17, 0.0, 1.0 if along < -2.2 and body > arm else 0.0]

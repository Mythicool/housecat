extends RefCounted
## What lies on the hills: the roof of the sleeve, the collar, a mitten as a cave, a bobble hat that throws the cat up, and five socks. Each of them is the only one of its kind, so this is where they are.
## tube() makes all of them: rings along a line, each with its own width and height. Arithmetic only, it runs on another core (work).

const Wool := preload("res://src/under/dunes/wool.gd")
const Land := preload("res://src/under/dunes/land.gd")

const HAT := Vector2(26.2, -18.7)
const HAT_WIDE := 1.75
const HAT_HIGH := 2.7
const BOBBLE := 0.92
const MITTEN := [Vector2(36.3, -12.1), Vector2(37.8, -11.5), Vector2(39.7, -11.0)]          ## the mouth, the middle, the finger tips
const NEEDLES := [[Vector2(28.0, -8.9), Vector2(26.6, -10.8)], [Vector2(31.1, -7.3), Vector2(31.9, -9.0)]]

## where the leg begins, the heel, the toes, times, dye, pattern, second colour at heel and toe
const SOCKS := [
	[Vector2(23.4, -16.6), Vector2(24.6, -13.7), Vector2(26.4, -13.9), 1.0, Color(0.10, 0.17, 0.27), 1],
	[Vector2(38.6, -19.2), Vector2(35.7, -19.0), Vector2(34.9, -17.4), 0.95, Color(0.12, 0.20, 0.13), 2],
	[Vector2(27.9, -10.3), Vector2(27.2, -13.0), Vector2(28.9, -13.9), 0.9, Color(0.42, 0.055, 0.045), 3],
	[Vector2(41.7, -20.3), Vector2(41.5, -17.9), Vector2(40.2, -18.5), 0.72, Color(0.62, 0.42, 0.10), 4],
	[Vector2(30.4, -19.4), Vector2(30.3, -17.6), Vector2(31.4, -17.1), 0.62, Color(0.36, 0.35, 0.34), 5]]

var buf := Wool.Buf.new()                    ## all but the bobble
var bobble := Wool.Buf.new()
var shape: ConcavePolygonShape3D             ## mitten, sleeve, socks, collar
var hat: ConcavePolygonShape3D
var top := Vector3.ZERO                      ## the middle of the bobble
var land: Land


func _init(on: Land) -> void: land = on


func work() -> void:
	_sleeve()
	_collar()
	_mitten()
	for s: Array in SOCKS: _sock(s)
	shape = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(buf.faces())
	var from := buf.idx.size()
	_hat()
	hat = ConcavePolygonShape3D.new()
	var f := buf.faces()
	hat.set_faces(f.slice(from))
	_fringe()
	_bobble()


# --- rings ---

## line: the middle of each ring. size: half its width and half its height. o: dye, pattern, ribs (one number for each ring), zone (the same), last (the ring at the end, those after it are turned inwards), up (what is above for the rings), sides, cols (stitches around)
func tube(line: Array[Vector3], size: Array[Vector2], o: Dictionary) -> void:
	var sides: int = o.get("sides", 28)
	var up: Vector3 = o.get("up", Vector3.UP)
	var most := 0.0
	for s in size: most = maxf(most, PI * (s.x + s.y))
	var cols: float = o.get("cols", roundf(most / Wool.STITCH.x / 4.0) * 4.0)          # whole ribs all the way round
	var rows := []
	var uvs := []
	var dyes := []
	var marks := []
	var way := 0.0
	var ribs: Array = o.get("ribs", [])
	var zone: Array = o.get("zone", [])
	var dye: Color = o.dye
	var last: int = o.get("last", line.size() - 1)
	for j in line.size():
		var ahead := line[mini(j + 1, line.size() - 1)] - line[maxi(j - 1, 0)]
		if j >= last: ahead = line[last] - line[last - 1]          # the rings that go back into the tube look the same way
		if o.has("ways"): ahead = o.ways[j]
		var side := ahead.cross(up).normalized()
		var over := side.cross(ahead).normalized()
		if j > 0: way += maxf(line[j].distance_to(line[j - 1]), 0.7 * absf(size[j].x - size[j - 1].x))
		var r := PackedVector3Array()
		var u := PackedVector2Array()
		for i in sides + 1:
			var a := TAU * i / sides
			var c := cos(a)
			var s := sin(a)
			r.append(line[j] + side * signf(c) * pow(absf(c), 0.85) * size[j].x + over * signf(s) * pow(absf(s), 0.85) * size[j].y)
			u.append(Vector2(cols * i / sides, way / Wool.STITCH.y))
		rows.append(r)
		uvs.append(u)
		dyes.append(Color(dye.r, dye.g, dye.b, ribs[j] if j < ribs.size() else 0.0))
		marks.append(Vector2(o.get("pattern", 6), zone[j] if j < zone.size() else 0.0))
	(o.get("into", buf) as Wool.Buf).grid(rows, uvs, dyes, marks, true, line[line.size() / 2])


## A smooth line through some points, in steps of about `step` metres.
static func smooth(points: Array[Vector3], step: float) -> Array[Vector3]:
	var r: Array[Vector3] = []
	for i in points.size() - 1:
		var a := points[maxi(i - 1, 0)]
		var d := points[mini(i + 2, points.size() - 1)]
		var many := maxi(int(points[i].distance_to(points[i + 1]) / step), 2)
		for k in many: r.append(points[i].cubic_interpolate(points[i + 1], a, d, k / float(many)))
	r.append(points[-1])
	return r


func _on_land(line: Array[Vector2], above: float, step := 0.16) -> Array[Vector3]:
	var p: Array[Vector3] = []
	for q in line: p.append(Vector3(q.x, 0, q.y))
	var r := smooth(p, step)
	for i in r.size(): r[i].y = land.at(r[i].x, r[i].z)
	var flat := r.duplicate()
	for i in r.size():          # it is thick, so it does not follow every fold
		var y := 0.0
		for k in range(-2, 3): y += flat[clampi(i + k, 0, r.size() - 1)].y / 5.0
		r[i].y = maxf(y, flat[i].y) + above
	return r


# --- the jumper ---

## The way through: the wool of the hill is its floor. The cuff is at the end, rolled inwards.
func _sleeve() -> void:
	var line := _on_land(Land.SLEEVE, 0.0)
	var size: Array[Vector2] = []
	var ribs := []
	for i in line.size():
		var u := i / float(line.size() - 1)
		var sag := 0.05 * sin(i * 0.9) + 0.03 * sin(i * 2.3 + 1.0)
		size.append(Vector2(lerpf(0.98, 0.72, u) + sag, (lerpf(0.92, 0.70, u) + sag * 1.2) * smoothstep(-0.25, 0.10, u)))
		ribs.append(1.0 if u > 0.86 else 0.0)
	var last := line.size() - 1
	_roll(line, size, ribs, [], 0.09)
	tube(line, size, {"last": last, "dye": Land.RUST, "ribs": ribs, "sides": 32})


## The end of a tube turned inwards, so that one sees how thick the wool is.
static func _roll(line: Array[Vector3], size: Array[Vector2], ribs: Array, zone: Array, thick: float) -> void:
	var last := line[-1]
	var back := (line[-2] - last).normalized()
	var s := size[-1]
	var rib: float = ribs[-1] if not ribs.is_empty() else 0.0
	var z: float = zone[-1] if not zone.is_empty() else 0.0
	for r: Array in [[-0.35, 0.02], [-0.85, 0.05], [-1.0, 0.35], [-1.0, 5.0]]:
		line.append(last - back * (0.05 * thick / 0.09) + back * thick * float(r[1]))
		size.append(s + Vector2(thick, thick) * float(r[0]))
		ribs.append(rib)
		if not zone.is_empty(): zone.append(z)


func _collar() -> void:
	var line: Array[Vector3] = []
	var size: Array[Vector2] = []
	var ways: Array[Vector3] = []
	var side := Vector2(-Land.NECK.y, Land.NECK.x)
	for i in 41:
		var a := TAU * i / 40.0
		var p := Land.JUMPER + side * cos(a) * 0.92 + Land.NECK * (2.75 + sin(a) * 0.86)
		line.append(Vector3(p.x, land.at(p.x, p.y) + 0.10, p.y))
		size.append(Vector2(0.20, 0.15))
		var w := side * -sin(a) + Land.NECK * cos(a)
		ways.append(Vector3(w.x, 0, w.y))
	tube(line, size, {"dye": Land.RUST * Color(0.92, 0.92, 0.92), "ways": ways, "sides": 14, "cols": 16.0})


# --- the mitten ---

func _mitten() -> void:
	var dye := Color(0.10, 0.27, 0.24)
	var way: Array[Vector2] = []
	way.assign(MITTEN)
	var line := _on_land(way, 0.34)
	line.reverse()          # the mouth comes last
	var size: Array[Vector2] = []
	var ribs := []
	var zone := []
	for i in line.size():
		var u := i / float(line.size() - 1)          # 0 = finger tips
		var tip := sqrt(clampf(1.0 - pow(1.0 - minf(u / 0.30, 1.0), 2.0), 0.0, 1.0))
		var wrist := lerpf(1.0, 0.80, smoothstep(0.60, 0.74, u))
		size.append(Vector2(1.12 * tip * wrist + 0.01, (0.62 + 0.20 * smoothstep(0.72, 1.0, u)) * tip + 0.01))
		ribs.append(1.0 if u > 0.72 else 0.0)
		zone.append(1.0 if u > 0.72 else 0.0)
	var last := line.size() - 1
	_roll(line, size, ribs, zone, 0.10)
	tube(line, size, {"last": last, "dye": dye, "pattern": 3, "ribs": ribs, "zone": zone, "sides": 36})
	var a := line[int(line.size() * 0.52)]
	var along := (line[4] - a).normalized()
	var out := along.cross(Vector3.UP).normalized()
	var thumb := smooth([a + out * 0.55, a + out * 1.15 + along * 0.15, a + out * 1.55 + along * 0.75, a + out * 1.62 + along * 1.25] as Array[Vector3], 0.14)
	var fat: Array[Vector2] = []
	for i in thumb.size():
		var u := 1.0 - i / float(thumb.size() - 1)
		fat.append(Vector2(0.46, 0.36) * sqrt(clampf(1.0 - pow(1.0 - minf(u / 0.35, 1.0), 2.0), 0.0, 1.0)) + Vector2(0.005, 0.005))
		thumb[i].y = maxf(land.at(thumb[i].x, thumb[i].z) + 0.22, a.y - 0.1 * i / thumb.size())
	tube(thumb, fat, {"dye": dye, "pattern": 3, "sides": 22})


# --- socks ---

func _sock(s: Array) -> void:
	var from: Vector2 = s[0]
	var heel: Vector2 = s[1]
	var toe: Vector2 = s[2]
	var t: float = s[3]
	var a := (from - heel).normalized()
	var b := (toe - heel).normalized()
	var line := _on_land([toe, heel + b * 0.55 * t, heel + a * 0.45 * t, from] as Array[Vector2], 0.15 * t, 0.12)
	var bend := 0
	var best := INF
	for i in line.size():
		var d := Vector2(line[i].x, line[i].z).distance_to(heel)
		if d < best:
			best = d
			bend = i
	var size: Array[Vector2] = []
	var ribs := []
	var zone := []
	for i in line.size():
		var from_toe := 0.0
		for k in i: from_toe += line[k].distance_to(line[k + 1])
		var tip := sqrt(clampf(1.0 - pow(1.0 - minf(from_toe / (0.62 * t), 1.0), 2.0), 0.0, 1.0))
		var knee := exp(-pow((i - bend) / 2.6, 2.0))
		var end := smoothstep(line.size() - 6.0, line.size() - 1.0, i)
		size.append(Vector2((0.50 + 0.13 * knee + 0.05 * end) * t * tip + 0.005, (0.20 + 0.07 * knee + 0.09 * end + 0.02 * sin(i * 1.3)) * t * tip + 0.005))
		ribs.append(1.0 if i > line.size() - 8 else 0.0)
		zone.append(1.0 if from_toe < 0.55 * t or knee > 0.42 else 0.0)
	var last := line.size() - 1
	_roll(line, size, ribs, zone, 0.055 * t)
	tube(line, size, {"last": last, "dye": s[4], "pattern": s[5], "ribs": ribs, "zone": zone, "sides": 24})


# --- the hat ---

func _hat() -> void:
	var y := INF
	for a in 12: y = minf(y, land.at(HAT.x + cos(TAU * a / 12.0) * HAT_WIDE, HAT.y + sin(TAU * a / 12.0) * HAT_WIDE))
	y = maxf(y - 0.05, land.at(HAT.x, HAT.y) - 0.7)
	var line: Array[Vector3] = []
	var size: Array[Vector2] = []
	var ribs := []
	var zone := []
	var ways: Array[Vector3] = []
	# the brim is turned up: outside from its top down to the ground, then the crown rises behind it
	for r: Array in [[1.02, 0.78, 1, 1], [1.10, 0.74, 1, 1], [1.14, 0.55, 1, 1], [1.15, 0.25, 1, 1], [1.12, 0.0, 1, 1], [1.05, -0.12, 1, 1]]: _ring(line, size, ribs, zone, y, r)
	for l: Array in [line, size, ribs, zone]: l.reverse()
	for i in 13:
		var a := PI * 0.5 * i / 12.0
		_ring(line, size, ribs, zone, y, [cos(a) * (1.0 + 0.02 * sin(i * 2.0)) + 0.02, 0.72 + sin(a) * (HAT_HIGH - 0.72), 0, 0])
	for i in line.size(): ways.append(Vector3.UP)
	tube(line, size, {"dye": Color(0.40, 0.055, 0.05), "pattern": 3, "ribs": ribs, "zone": zone, "ways": ways, "up": Vector3.BACK, "sides": 48})
	top = Vector3(HAT.x, y + HAT_HIGH + BOBBLE * 0.72, HAT.y)


static func _ring(line: Array[Vector3], size: Array[Vector2], ribs: Array, zone: Array, y: float, r: Array) -> void:
	line.append(Vector3(HAT.x, y + float(r[1]), HAT.y))
	size.append(Vector2(HAT_WIDE, HAT_WIDE) * float(r[0]))
	ribs.append(float(r[2]))
	zone.append(float(r[3]))


## Some thousand cut threads that stand out from a ball.
func _bobble() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 2600:
		var y := 1.0 - 2.0 * (i + 0.5) / 2600.0
		var a := i * 2.39996
		var out := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		out = (out + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.22).normalized()
		var far := BOBBLE * rng.randf_range(0.86, 1.06)
		var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
		var dye := Color(0.74, 0.67, 0.53) if rng.randf() < 0.72 else Color(0.42, 0.06, 0.05)
		var droop := side * rng.randf_range(-0.07, 0.07) + Vector3.DOWN * 0.05
		thread([top + out * far * 0.62, top + out * far * 0.86 + droop * 0.3, top + out * far + droop] as Array[Vector3], [0.020, 0.024, 0.017], dye * rng.randf_range(0.80, 1.1), 4, bobble)


## A single thread of yarn.
func thread(line: Array[Vector3], thick: Array, dye: Color, sides := 6, into: Wool.Buf = null) -> void:
	var rows := []
	var uvs := []
	var dyes := []
	var marks := []
	var way := 0.0
	for j in line.size():
		var ahead := (line[mini(j + 1, line.size() - 1)] - line[maxi(j - 1, 0)]).normalized()
		var side := ahead.cross(Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT).normalized()
		var over := side.cross(ahead)
		var r: float = thick[mini(j, thick.size() - 1)]
		if j > 0: way += line[j].distance_to(line[j - 1]) / 0.036
		var ring := PackedVector3Array()
		var u := PackedVector2Array()
		for i in sides + 1:
			var a := TAU * i / sides
			ring.append(line[j] + (side * cos(a) + over * sin(a)) * r)
			u.append(Vector2(i / float(sides), way))
		rows.append(ring)
		uvs.append(u)
		dyes.append(Color(dye.r, dye.g, dye.b, 0.0))
		marks.append(Vector2(7, 0))
	(into if into else buf).grid(rows, uvs, dyes, marks, true, line[line.size() / 2])


## The knots along the edge of the great blanket, where one steps onto it.
func _fringe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 46:
		var x := 23.4 + i * 0.42
		var z := -6.6
		while z > -12.0 and float(land._blanket(Vector2(x, z))[0]) < 0.10: z -= 0.05
		for k in 6:
			var away := Vector2(rng.randf_range(-0.22, 0.22) + (k - 2.5) * 0.04, rng.randf_range(0.42, 0.62))
			var from := Vector3(x + (k - 2.5) * 0.013, Land.FLOOR + 0.16, z)
			var end := Vector3(x + away.x, Land.FLOOR + 0.05, z + away.y)
			var mid := from.lerp(end, 0.5) + Vector3(rng.randf_range(-0.10, 0.10), 0.05, 0)
			thread(smooth([from, mid, end] as Array[Vector3], 0.12), [0.022, 0.022, 0.022, 0.020, 0.012], Land.CREAM * rng.randf_range(0.86, 1.05), 6)
		var knot := Vector3(x, Land.FLOOR + 0.17, z + 0.05)
		tube([knot, knot + Vector3(0, -0.02, 0.05), knot + Vector3(0, -0.05, 0.11)] as Array[Vector3], [Vector2(0.03, 0.03), Vector2(0.075, 0.065), Vector2(0.045, 0.04)] as Array[Vector2], {"dye": Land.CREAM, "pattern": 7, "sides": 8, "cols": 1.0})

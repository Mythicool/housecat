extends RefCounted
## What lies on the hills: the roof of the sleeve, the collar, a mitten as a cave, a bobble hat that throws the cat up, and five socks. Each of them is the only one of its kind, so this is where they are.
## tube() makes all of them: rings along a line, each with its own width and height. Arithmetic only, it runs on another core (work).

const Wool := preload("res://src/under/dunes/wool.gd")
const Land := preload("res://src/under/dunes/land.gd")
const Ground := preload("res://src/under/shell_floor.gd")

const HAT := Vector2(26.2, -18.7)
const HAT_WIDE := 1.75
const HAT_HIGH := 2.7
const BOBBLE := 0.92
const MITTEN := [Vector2(36.3, -12.1), Vector2(37.8, -11.5), Vector2(39.7, -11.0)]          ## the mouth, the middle, the finger tips
## Head, point, height of the head. The shorter one leans farther into its skein.
const NEEDLES := [[Vector2(28.0, -8.9), Vector2(26.6, -10.8), 2.55], [Vector2(31.1, -7.3), Vector2(31.9, -9.0), 2.22]]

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
var fringe_shade: Image
var fringe_strip: ArrayMesh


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
	_darn()
	_ladder()
	_moth()
	_bobble()


# --- rings ---

## line: the middle of each ring. size: half its width and half its height. o: dye, pattern, ribs (one number for each ring), zone (the same), last (the ring at the end, those after it are turned inwards), up (what is above for the rings), sides, cols (stitches around)
func tube(line: Array[Vector3], size: Array[Vector2], o: Dictionary) -> void:
	var sides: int = o.get("sides", 28)
	var up: Vector3 = o.get("up", Vector3.UP)
	var most := 0.0
	for s in size: most = maxf(most, PI * (s.x + s.y))
	var repeat := 12.0 if o.get("pattern", 6) in [2, 3] else 4.0
	var cols: float = o.get("cols", roundf(most / Wool.STITCH.x / repeat) * repeat)          # whole ribs and colour motifs all the way round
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
		marks.append(Vector2(o.get("pattern", 0), zone[j] if j < zone.size() else 0.0))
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
func thread(line: Array[Vector3], thick: Array, dye: Color, sides := 6, into: Wool.Buf = null, axis := Vector3.UP) -> void:
	var rows := []
	var uvs := []
	var dyes := []
	var marks := []
	var way := 0.0
	for j in line.size():
		var ahead := (line[mini(j + 1, line.size() - 1)] - line[maxi(j - 1, 0)]).normalized()
		var side := ahead.cross(axis if absf(ahead.dot(axis)) < 0.95 else Vector3.RIGHT).normalized()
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


## Sample the same triangles as shell_floor, including the layer of dust.
## Adjacent tassels tend to lie on the same three or four grid points.
static func _floor_corner(cell: Vector2i, heights: Dictionary) -> float:
	if not heights.has(cell):
		var p := Ground.FROM + Vector2(cell) * Ground.CELL
		heights[cell] = Land.FLOOR + Ground.depth(p, Ground.trodden(p))
	return heights[cell]


static func boards(p: Vector2, heights: Dictionary) -> float:
	var grid := (p - Ground.FROM) / Ground.CELL
	var tile := Vector2i(grid.floor())
	var f := grid - Vector2(tile)
	var a := _floor_corner(tile, heights)
	var b := _floor_corner(tile + Vector2i.ONE, heights)
	var c := _floor_corner(tile + (Vector2i.RIGHT if f.x > f.y else Vector2i.DOWN), heights)
	return a * (1.0 - maxf(f.x, f.y)) + b * minf(f.x, f.y) + c * absf(f.x - f.y)


## The hall's 125 mm contact map is too coarse for a 30 mm strand.
## One strip follows the same grid and triangle diagonals as the floor.
const FIRST := Vector2i(12, 48)
const TILES := Vector2i(52, 8)
const PIXELS := 24


func _strip(heights: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for j in TILES.y + 1:
		for i in TILES.x + 1:
			var tile := FIRST + Vector2i(i, j)
			var p := Ground.FROM + Vector2(tile) * Ground.CELL
			v.append(Vector3(p.x, _floor_corner(tile, heights) + 0.0013, p.y))
			uv.append(Vector2(i, j) / Vector2(TILES))
			if i == 0 or j == 0: continue
			var end := v.size() - 1
			var start := end - TILES.x - 2
			indices.append_array([start, start + 1, end, start, end, end - 1])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = indices
	var strip := ArrayMesh.new()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return strip


static func _brushes() -> Array[Image]:
	var stamps: Array[Image] = []
	for k in 8:
		var image := Image.create(9, 9, false, Image.FORMAT_RGBA8)
		for y in 9:
			for x in 9:
				var d := Vector2(x - 4, y - 4).length_squared()
				var a := (0.24 * exp(-0.50 * d) + 0.08 * exp(-0.16 * d)) * (k + 1) / 8.0
				image.set_pixel(x, y, Color(0.046, 0.023, 0.015, a))
		stamps.append(image)
	return stamps


func _contact(line: Array[Vector3], widths: Array, heights: Dictionary, stamps: Array[Image]) -> void:
	var start := Ground.FROM + Vector2(FIRST) * Ground.CELL
	var last := Vector2.ZERO
	var opacity := 0.0
	for j in line.size():
		var p := Vector2(line[j].x, line[j].z)
		var gap := line[j].y - boards(p, heights) - float(widths[j])
		var next := (1.0 - smoothstep(0.0, 0.13, gap)) * minf(1.0, widths[j] / 0.014)
		var pixel := (p - start) * (PIXELS / Ground.CELL)
		if j > 0 and maxf(opacity, next) > 0.06:
			var steps := maxi(1, roundi(last.distance_to(pixel)))
			for i in steps:
				var u := i / float(steps)
				var brush := roundi(lerpf(opacity, next, u) * 8.0) - 1
				if brush < 0: continue
				var at := Vector2i(last.lerp(pixel, u).floor()) - Vector2i(4, 4)
				fringe_shade.blend_rect(stamps[brush], Rect2i(0, 0, 9, 9), at)
		last = pixel
		opacity = next


func contact() -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = ImageTexture.create_from_image(fringe_shade)
	mat.texture_repeat = false
	fringe_strip.surface_set_material(0, mat)
	fringe_shade = null
	return fringe_strip


## The knots along the edge of the great blanket, where one steps onto it.
func _fringe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var heights := {}
	fringe_strip = _strip(heights)
	fringe_shade = Image.create(TILES.x * PIXELS, TILES.y * PIXELS, false, Image.FORMAT_RGBA8)
	fringe_shade.fill(Color(0.046, 0.023, 0.015, 0.0))
	var stamps := _brushes()
	for i in 46:
		var x := 23.4 + i * 0.42
		var z := -6.6
		while z > -12.0 and float(land._blanket(Vector2(x, z))[0]) < 0.10: z -= 0.05
		var knot := Vector3(x, land.at(x, z) + 0.045, z + 0.04)
		# The two sides of the loop actually enter the fabric. A second yarn binds the neck.
		for side in [-1.0, 1.0]:
			var pull := Vector3.RIGHT * float(side)
			var root := Vector3(x, land.at(x, z - 0.12), z - 0.12) + pull * 0.055
			thread([root - Vector3.UP * 0.055, root + Vector3.UP * 0.035, knot + pull * 0.048 + Vector3(0, 0.024, -0.06), knot + pull * 0.028] as Array[Vector3], [0.027], Land.CREAM)
		var tie: Array[Vector3] = []
		for j in 25:
			var a := TAU * j / 12.0
			tie.append(knot + Vector3(cos(a) * 0.061, sin(a) * 0.043, (j - 12) * 0.0026))
		tie.push_front(knot - Vector3.BACK * 0.03)
		tie.append(knot + Vector3.BACK * 0.03)
		thread(tie, [0.017], Color(0.059, 0.155, 0.186) if i % 3 == 1 else Land.CREAM * 0.72, 6, null, Vector3.BACK)
		var sweep := rng.randf_range(-0.13, 0.13)
		for k in 6:
			var spread := (k - 2.5) * 0.046
			var start := knot + Vector3(spread * 0.32, rng.randf_range(-0.016, 0.016), -0.018)
			var bend := rng.randf_range(-0.038, 0.038)
			var touch := rng.randf_range(0.54, 0.80)
			var reach := rng.randf_range(0.43, 0.69)
			var line: Array[Vector3] = []
			var widths := []
			for j in 13:
				var u := j / 12.0
				var curl := sin(PI * u) * bend + u * u * 0.029 * sin(u * 9.0 + i + k * 0.46)
				var p := Vector2(lerpf(start.x, x + spread + sweep + bend, u) + curl, start.z + reach * u)
				var r := 0.0195 - 0.0038 * u - 0.013 * smoothstep(0.82, 1.0, u)
				var ground := boards(p, heights) + r * 0.86
				var y := lerpf(start.y, ground, smoothstep(0.01, touch, u))
				y = maxf(y, land.at(p.x, p.y) + r * 0.73)
				line.append(Vector3(p.x, y, p.y))
				widths.append(r)
			thread(line, widths, Land.CREAM * rng.randf_range(0.74, 1.06), 6)
			_contact(line, widths, heights, stamps)
	fringe_shade.generate_mipmaps()


## Inverse of the jumper panel's stitch coordinates in Land._layer.
## Follow its two triangles per square, even on the steep side of a fold.
func _stitch(column: float, row: float, height: float) -> Vector3:
	var neck := Land.NECK.normalized()
	var q := Land.JUMPER + Vector2(-neck.y, neck.x) * column * Wool.STITCH.x - neck * row * Wool.STITCH.y
	return Vector3(q.x, surface(q) + height, q.y)


## Within the hills, follow the actual diagonal of the cloth rather than
## interpolating across all four corners. The loose yarn is only 3 cm thick.
func surface(q: Vector2) -> float:
	var g := (q - Land.FROM) / Land.CELL
	var k := int(g.y) * Land.N.x + int(g.x)
	var f := g - g.floor()
	var step := Land.N.x
	if f.x + f.y > 1.0:
		k += step + 1
		f = Vector2.ONE - f
		step = -step
	return land.high[k] * (1.0 - f.x - f.y) + land.high[k + signi(step)] * f.x + land.high[k + step] * f.y


## A dropped stitch. Each row still has its crosswise thread, slack in
## the middle and buried in the two neighbouring columns. See wool_wear.
func _ladder() -> void:
	for i in range(4, 29):
		var row := i + 0.5
		var bow := 0.12 * sin(i * 3.74)
		var line: Array[Vector3] = [_stitch(5.73, row, -0.025), _stitch(5.98, row - bow, 0.007),
			_stitch(6.5, row + bow, -0.006 - 0.005 * cos(i * 1.93)),
			_stitch(7.02, row + bow * 0.3, 0.007), _stitch(7.27, row, -0.025)]
		thread(smooth(line, 0.024), [0.009, 0.012, 0.012, 0.011, 0.011, 0.011, 0.012, 0.012, 0.009], Land.RUST, 6)


## The three cuts in wool_wear. Put broken ends on the actual perimeter,
## with a little slack between the last loop and the split ends.
func _moth() -> void:
	for hole: Vector3 in [Vector3(-9.0, 17.0, 2.5), Vector3(-5.6, 21.0, 1.2), Vector3(13.0, 30.0, 1.5)]:
		var count := roundi(8.5 * hole.z)
		for i in count:
			var a := TAU * (i + 0.34 * sin(9.1 * i)) / count
			var radius := hole.z * (0.82 + 0.16 * sin(a * 3.0 + hole.x) + 0.10 * sin(a * 7.0))
			var out := Vector2.from_angle(a) * Vector2(1.0, 1.25)
			var side := out.orthogonal() * (0.28 * cos(7.2 * i))
			var edge := Vector2(hole.x, hole.y) + out * radius
			var root := edge + out * 0.48 - side
			var bend := edge + out * 0.19 - side * 0.67
			var tip := edge - out * (0.13 + 0.095 * sin(i * 2.1)) + side
			var loose := tip + side * 0.66 + out * (0.11 * sin(i * 4.7))
			var strand: Array[Vector3] = [_stitch(root.x, root.y, -0.020), _stitch(bend.x, bend.y, 0.003),
				_stitch(edge.x, edge.y, 0.007), _stitch(tip.x, tip.y, 0.002), _stitch(loose.x, loose.y, -0.011)]
			if i % 4 == 1:
				var tuck := loose + out * 0.42
				strand[-1] = _stitch(tuck.x, tuck.y, -0.012)
			thread(smooth(strand, 0.014), [0.004, 0.005, 0.0055, 0.005, 0.004, 0.003, 0.0027, 0.002, 0.001], Land.RUST * 1.1, 5)
			if i % 3 != 1:
				var split := loose - side + Vector2(0.07, 0.08)
				thread([strand[1], strand[2], _stitch(split.x, split.y, 0.006)], [0.0018, 0.0016, 0.0005], Land.RUST * 1.4, 4)


## An older repair next to the fresh moth holes. The warp sinks into the jumper at
## staggered ends. Each pass of the needle goes under the strands its neighbour crossed.
func _darn() -> void:
	var across := Vector2(-Land.NECK.y, Land.NECK.x)
	var patch := Land.JUMPER - across * 0.90 - Land.NECK * 2.02
	for warp in 2:
		var width := 5 if warp else 4
		var reach := 4 if warp else 5
		for i in range(-width, width + 1):
			var p: Array[Vector3] = []
			for j in range(-reach - 2, reach + 3):
				var cell := Vector2(i, j) if warp else Vector2(j, i)
				var q := patch + (across * cell.x - Land.NECK * cell.y) * 0.038
				var over := (i + j + warp) % 2 == 0
				var h := 0.041 if over else 0.012
				if absi(j) > reach:
					q += (Land.NECK if warp else across) * sin(i * 8.0 + j) * 0.013
					h = -0.038 if absi(j) == reach + 2 else 0.022
				p.append(Vector3(q.x, land.at(q.x, q.y) + h, q.y))
			var dye := Color(0.57, 0.24, 0.07) if warp else Color(0.39, 0.105, 0.045)
			if absi(i) == width - 1: dye = Land.CREAM * 0.77
			thread(p, [0.016], dye, 5)

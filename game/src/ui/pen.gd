class_name Pen
extends RefCounted
## Writes and draws with strokes, so the game needs no font file. Pen.write("text", size) returns a Written: a flat mesh for Ink (src/ui/ink.gd), its size, and the length of the whole line.
## Text: {words in braces} are pale. "\n" begins a new line. size: pixels from line to line at gap 1, small letters are 0.40 of it.
## UV.x of the mesh is the way that the pen has gone until there, so the shader can write it in. UV.y goes across the line, the ink ends at -1 and 1.
## Every letter has three slightly different shapes. They are made once and then only moved, so a page of 600 letters costs about 3 ms.

const EM := 25.0                 ## units of PenLetters in one size
const UP := 17.5                 ## from the top of a line to its writing line
const WIDE := 1.55               ## the mesh is this much wider than the ink, for soft edges
const TAKES := 3
const LIFT := 5.0                ## the time to lift the pen, in units of way
const SLANT := 0.07

class Written extends RefCounted:
	var mesh: ArrayMesh
	var size := Vector2.ZERO
	var length := 0.0                ## of all strokes, in units of UV.x
	var lines := 1
	var ends: PackedFloat32Array = []        ## width of each line

class Shape extends RefCounted:
	var points: PackedVector2Array = []
	var uv: PackedVector2Array = []
	var way := 0.0
	var advance := 0.0

static var _shapes := {}


## o: wide (wrap at this width, 0 = never), align (0 left, 0.5 middle, 1 right), weight (thickness of the pen, 1 = usual), gap (between lines), seed, pale (what {these words} are multiplied with), loose (how unsteady the hand is)
static func write(text: String, size: float, o := {}) -> Written:
	var out := Written.new()
	var k: float = size / EM
	var weight: float = o.get("weight", 1.0)
	var loose: float = o.get("loose", 1.0)
	var gap: float = o.get("gap", 1.0)
	var rows := split_up(text, size, o.get("wide", 0.0))
	var r := RandomNumberGenerator.new()
	r.seed = o.get("seed", hash(text))
	var v: PackedVector2Array = []
	var uv: PackedVector2Array = []
	var c: PackedColorArray = []
	var way := 0.0
	var pale := false
	var faint: Color = o.get("pale", Color(1, 1, 1, 0.55))
	for row: String in rows:
		var w := measure(row, size)
		out.ends.append(w)
		out.size.x = maxf(out.size.x, w)
	var room: float = maxf(o.get("wide", 0.0), out.size.x) if o.get("align", 0.0) > 0.0 else out.size.x
	out.size.x = room
	for i in rows.size():
		var x: float = (room - out.ends[i]) * float(o.get("align", 0.0))
		var y: float = (UP + i * EM * gap) * k
		for ch in rows[i]:
			if ch == "{" or ch == "}":
				pale = ch == "{"
				continue
			var s := shape(ch, r.randi() % TAKES, weight)
			if not s.points.is_empty():
				var turn := r.randf_range(-0.022, 0.022) * loose
				var big := k * r.randf_range(0.98, 1.03)
				v.append_array(Transform2D(Vector2(cos(turn), sin(turn)) * big, Vector2(sin(turn), -cos(turn)) * big, Vector2(x, y + r.randf_range(-0.35, 0.35) * k * loose)) * s.points)
				uv.append_array(Transform2D(0.0, Vector2(way, 0.0)) * s.uv)
				var tone: PackedColorArray = []
				tone.resize(s.points.size())
				tone.fill(faint if pale else Color.WHITE)
				c.append_array(tone)
				way += s.way
			else: way += LIFT
			x += s.advance * k
	out.lines = rows.size()
	out.length = way
	out.size.y = (EM + (rows.size() - 1) * EM * gap) * k
	out.mesh = _mesh(v, uv, c)
	return out


## A drawing of Doodles, `size` pixels high. seed changes the hand.
static func draw(doodle: StringName, size: float, weight := 1.0) -> Written:
	var d: Dictionary = Doodles.LIST[doodle]
	var key := "%s/%.2f" % [doodle, weight * d.size[1] / size]
	if not _shapes.has(key): _shapes[key] = _make(d.lines, 0, weight * d.size[1] / size * 1.7 / 1.5, 0.0, 0.0)
	var s: Shape = _shapes[key]
	var k: float = size / d.size[1]
	var out := Written.new()
	out.size = Vector2(d.size[0], d.size[1]) * k
	out.length = s.way
	var c: PackedColorArray = []
	c.resize(s.points.size())
	c.fill(Color.WHITE)
	out.mesh = _mesh(Transform2D(Vector2(k, 0), Vector2(0, -k), Vector2(0, size)) * s.points, s.uv, c)
	return out


static func measure(text: String, size: float) -> float:
	var w := 0.0
	for ch in text:
		if ch != "{" and ch != "}": w += _advance(ch)
	return w * size / EM


static func split_up(text: String, size: float, wide: float) -> PackedStringArray:
	var out: PackedStringArray = []
	for part in text.split("\n"):
		if wide <= 0.0:
			out.append(part)
			continue
		var row := ""
		for word in part.split(" "):
			var longer := word if row == "" else row + " " + word
			if row != "" and measure(longer, size) > wide:
				out.append(row)
				row = word
			else: row = longer
		out.append(row)
	return out


static func shape(ch: String, take: int, weight: float) -> Shape:
	var key := "%s%d%.2f" % [ch, take, weight]
	if not _shapes.has(key):
		var row := PenLetters.of(ch).split(";", true, 1)
		var s := _make(row[1], hash(ch) + take * 7919, weight * 0.80, 0.30, SLANT)
		s.advance = float(row[0]) + 1.0
		_shapes[key] = s
	return _shapes[key]


static func _advance(ch: String) -> float:
	return shape(ch, 0, 1.0).advance


## Strokes as text -> triangles. half: half the thickness. shake: how much the points differ from the plan.
static func _make(lines: String, sd: int, half: float, shake: float, slant: float) -> Shape:
	var s := Shape.new()
	if lines == "": return s
	var r := RandomNumberGenerator.new()
	r.seed = sd
	for stroke in lines.split("|"):
		var run: PackedVector2Array = []
		for p in stroke.split(" ", false):
			var sharp := p.ends_with("!")
			var xy := p.trim_suffix("!").split_floats(",")
			var q := Vector2(xy[0] + r.randf_range(-shake, shake), xy[1] + r.randf_range(-shake, shake))
			q.x += q.y * slant
			run.append(q)
			if sharp:
				_ribbon(s, _smooth(run), half)
				run = [q]
		if run.size() > 1: _ribbon(s, _smooth(run), half)
		s.way += LIFT
	return s


## A soft curve through all points (centripetal Catmull-Rom, it makes no loops at close points).
static func _smooth(p: PackedVector2Array) -> PackedVector2Array:
	if p.size() < 3: return p
	var out: PackedVector2Array = [p[0]]
	var last := p.size() - 1
	var ring := p[0].distance_to(p[last]) < 1.2
	for i in last:
		var a := p[i - 1] if i > 0 else (p[last - 1] if ring else p[0] * 2.0 - p[1])
		var b := p[i]
		var c := p[i + 1]
		var d := p[i + 2] if i + 2 <= last else (p[1] if ring else c * 2.0 - b)
		var t1 := maxf(sqrt(a.distance_to(b)), 0.01)
		var t2 := t1 + maxf(sqrt(b.distance_to(c)), 0.01)
		var t3 := t2 + maxf(sqrt(c.distance_to(d)), 0.01)
		var n := clampi(ceili(b.distance_to(c) / 1.3), 2, 7)
		for j in range(1, n + 1):
			var t := lerpf(t1, t2, j / float(n))
			var a1 := a * ((t1 - t) / t1) + b * (t / t1)
			var a2 := b * ((t2 - t) / (t2 - t1)) + c * ((t - t1) / (t2 - t1))
			var a3 := c * ((t3 - t) / (t3 - t2)) + d * ((t - t2) / (t3 - t2))
			var b1 := a1 * ((t2 - t) / t2) + a2 * (t / t2)
			var b2 := a2 * ((t3 - t) / (t3 - t1)) + a3 * ((t - t1) / (t3 - t1))
			out.append(b1 * ((t2 - t) / (t2 - t1)) + b2 * ((t - t1) / (t2 - t1)))
	return out


static func _ribbon(s: Shape, p: PackedVector2Array, half: float) -> void:
	var h := half * WIDE
	var n := p.size()
	var side: PackedVector2Array = []
	for i in n:
		var d := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized()
		side.append(Vector2(-d.y, d.x) * h)
	_cap(s, p[0], side[0], s.way)
	for i in n - 1:
		var a := s.way
		var b := a + p[i].distance_to(p[i + 1])
		s.points.append_array([p[i] + side[i], p[i] - side[i], p[i + 1] + side[i + 1], p[i + 1] + side[i + 1], p[i] - side[i], p[i + 1] - side[i + 1]])
		s.uv.append_array([Vector2(a, WIDE), Vector2(a, -WIDE), Vector2(b, WIDE), Vector2(b, WIDE), Vector2(a, -WIDE), Vector2(b, -WIDE)])
		s.way = b
	_cap(s, p[n - 1], -side[n - 1], s.way)


## Half a circle at the end of a stroke.
static func _cap(s: Shape, at: Vector2, side: Vector2, way: float) -> void:
	for i in 6:
		s.points.append_array([at, at + side.rotated(PI * i / 6.0), at + side.rotated(PI * (i + 1) / 6.0)])
		s.uv.append_array([Vector2(way, 0.0), Vector2(way, WIDE), Vector2(way, WIDE)])


static func _mesh(v: PackedVector2Array, uv: PackedVector2Array, c: PackedColorArray) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty(): return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

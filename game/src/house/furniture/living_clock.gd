class_name LivingClock
extends Node3D
## A round wall clock that shows the time of World.clock. The origin is the middle of its back on the wall, it looks towards -z.

## The other clocks ask LivingClock.shown() too. pretend: the hour that all clocks of the house show instead of the real one (three in the morning), -1 = none.

const R := 0.155
static var pretend := -1.0
var _hour: Node3D
var _minute: Node3D


static func make(root: Node3D, at: Transform3D) -> LivingClock:
	var c := LivingClock.new()
	c.name = "WallClock"
	c.transform = at
	root.add_child(c)
	c._build()
	return c


func _build() -> void:
	var k := LivingKit.new()
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	# A turned black case with a rolled lip, a brass retaining ring and paper
	# dial. The whole clock can swing, so the shadow stays under the face.
	var black := Mats.of("black_metal")
	var brass := Mats.of("brass")
	var paper := Mats.of("paper", Color(0.97, 0.94, 0.87))
	k.ghost = true
	k.lathe([[0, 0], [R, 0], [R, 0.032], [0, 0.032]], flat, black, 0, 28)
	k.ghost = false
	k.quiet = true
	k.lathe([[0.145, 0], [0.146, 0.003], [0.152, 0.004], [0.154, 0.006],
		[0.154, 0.009], [0.152, 0.011], [0.152, 0.025], [R, 0.028], [R, 0.031],
		[0.153, 0.0335], [0.149, 0.034], [0.145, 0.033], [0.142, 0.030], [0.140, 0.016]],
		flat, black, 0, 64)
	k.lathe([[0.145, 0.0325], [0.144, 0.0334], [0.142, 0.0334], [0.141, 0.032], [0.141, 0.029]],
		flat, brass, 0, 64)
	k.lathe([[0.141, 0.0166], [0, 0.0166]], flat, paper, 0, 64)
	_dial(k, flat, paper)
	k.tint = Color.WHITE
	k.lathe([[0.0033, 0.0166], [0.0033, 0.0236], [0.0051, 0.0240],
		[0.0051, 0.025], [0.0035, 0.026], [0, 0.026]], flat, brass, 0, 16)
	k.lathe([[0.0016, 0.0262], [0, 0.0262]], flat, black, 0, 12)
	k.place(self, "Face")
	var glass := Kit.new()
	glass.lathe([[0.142, 0.0290], [0.125, 0.0303], [0.08, 0.0311], [0, 0.0315]], flat, "glass", 0, 56)
	glass.build(self, "Glass", Kit.HERE, false)
	var enamel := Mats.plain(Color.WHITE, 0.46, 0.05)
	_hour = _hand(0.070, 0.0085, 0.0195, enamel)
	_minute = _hand(0.112, 0.0060, 0.0225, enamel)


# Upright strokes in a ten-unit cap height. Invert the six to print the nine.
const DIGITS := [
	[Vector2(0, 5), Vector2(1.7, 4.6), Vector2(2.7, 3), Vector2(3, 0), Vector2(2.7, -3),
		Vector2(1.7, -4.6), Vector2(0, -5), Vector2(-1.7, -4.6), Vector2(-2.7, -3),
		Vector2(-3, 0), Vector2(-2.7, 3), Vector2(-1.7, 4.6), Vector2(0, 5)],
	[Vector2(-2.2, 3.3), Vector2(0.3, 5), Vector2(0.3, -5)],
	[Vector2(-2.8, 2.8), Vector2(-2.3, 4), Vector2(-1.4, 4.8), Vector2(0, 5), Vector2(1.5, 4.8),
		Vector2(2.6, 3.8), Vector2(2.9, 2.4), Vector2(2.5, 1), Vector2(1.5, -0.3), Vector2(-2.8, -4.0), Vector2(-2.8, -5), Vector2(3.1, -5)],
	[Vector2(-2.8, 3.6), Vector2(-1.5, 4.7), Vector2(0.1, 5), Vector2(1.7, 4.7), Vector2(2.6, 3.7),
		Vector2(2.8, 2.6), Vector2(2.4, 1.4), Vector2(1.6, 0.6), Vector2(-0.7, 0.2)],
	[Vector2(1.7, -5.5), Vector2(1.7, 5), Vector2(0.5, 5), Vector2(-3.1, -0.55), Vector2(-3.1, -1.8), Vector2(3.6, -1.8)],
	[Vector2(2.8, 5), Vector2(-2.1, 5), Vector2(-2.6, 0.3), Vector2(-1.1, 1), Vector2(0.5, 1.1),
		Vector2(2.0, 0.6), Vector2(2.9, -0.6), Vector2(3, -2.2), Vector2(2.6, -3.6), Vector2(1.5, -4.6),
		Vector2(0.1, -5), Vector2(-1.6, -4.7), Vector2(-3, -3.5)],
	[Vector2(2.5, 4.3), Vector2(1.2, 5), Vector2(-0.3, 5), Vector2(-1.7, 4.4), Vector2(-2.6, 2.9),
		Vector2(-3, 0.7), Vector2(-3, -2.1), Vector2(-2.4, -3.9), Vector2(-1.2, -4.8), Vector2(0.3, -5),
		Vector2(1.7, -4.6), Vector2(2.7, -3.5), Vector2(3, -2), Vector2(2.7, -0.6), Vector2(1.6, 0.6),
		Vector2(0, 1), Vector2(-1.6, 0.6), Vector2(-2.9, -0.5)],
	[Vector2(-3.2, 5), Vector2(3, 5), Vector2(3, 4.0), Vector2(1.2, 1.3), Vector2(-0.1, -1.8), Vector2(-0.9, -5.3)],
	[Vector2(0, 0.2), Vector2(1.9, 1), Vector2(2.6, 2), Vector2(2.6, 3.3), Vector2(1.8, 4.5),
		Vector2(0, 5), Vector2(-1.8, 4.5), Vector2(-2.6, 3.3), Vector2(-2.6, 2), Vector2(-1.9, 1),
		Vector2(0, 0.2), Vector2(2.1, -0.7), Vector2(2.9, -1.7), Vector2(2.9, -3.2), Vector2(1.8, -4.6),
		Vector2(0, -5), Vector2(-1.8, -4.6), Vector2(-2.9, -3.2), Vector2(-2.9, -1.7), Vector2(-2.1, -0.7), Vector2(0, 0.2)]]


# Work in the plane as seen from the room, left to right and bottom to top.
static func _face(p: Vector2) -> Vector3:
	return Vector3(-p.x, p.y, -0.0170)


static func _stroke(k: Kit, centre: Vector2, path: Array, unit: float, paper: Material) -> void:
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var loop: bool = path[0] == path[-1]
	# Subdivide gentle bends on the bowls, leaving serifs and corners sharp.
	if path.size() >= 9:
		var smooth: Array[Vector2] = []
		var count := path.size() - (1 if loop else 0)
		for i in count:
			var p: Vector2 = path[i]
			var prev: Vector2 = path[(i + count - 1) % count]
			var next: Vector2 = path[(i + 1) % count]
			var incoming := p - prev
			var outgoing := next - p
			var run := minf(incoming.length(), outgoing.length())
			var bend := incoming.normalized().dot(outgoing.normalized())
			if (loop or (i > 0 and i < count - 1)) and run > 1.1 and bend > 0.42 and bend < 0.98:
				smooth.append(p - incoming.normalized() * run * 0.24)
				smooth.append(p + outgoing.normalized() * run * 0.24)
			else:
				smooth.append(p)
		if loop: smooth.append(smooth[0])
		path = smooth
	for i in path.size():
		var p: Vector2 = path[i]
		var before: Vector2 = path[i - 1] if i else path[-2] if loop else p
		var after: Vector2 = path[i + 1] if i + 1 < path.size() else path[1] if loop else p
		var start := (p - before).normalized()
		var end := (after - p).normalized()
		var direction := start + end
		var across := Vector2(-direction.y, direction.x) * (0.72 / maxf(0.65, 1.0 + start.dot(end)))
		var c := _face(centre + (p + across) * unit)
		var d := _face(centre + (p - across) * unit)
		if i: k.quad(a, c, d, b, paper)
		a = c
		b = d


static func _digit(k: Kit, centre: Vector2, n: int, paper: Material) -> void:
	var unit := 0.00236
	_stroke(k, centre, DIGITS[6 if n == 9 else n], -unit if n == 9 else unit, paper)
	if n == 1:
		_stroke(k, centre, [Vector2(-2.2, -5), Vector2(2.7, -5)], unit, paper)
	elif n == 3:
		_stroke(k, centre, [Vector2(-0.7, 0.2), Vector2(1.6, 0), Vector2(2.6, -0.8), Vector2(3, -2.1),
			Vector2(2.7, -3.4), Vector2(1.6, -4.6), Vector2(0, -5), Vector2(-1.7, -4.6), Vector2(-3, -3.4)], unit, paper)


static func _dial(k: Kit, flat: Transform3D, paper: Material) -> void:
	k.tint = Color("695446")
	k.lathe([[0.135, 0.01695], [0.1343, 0.01695]], flat, paper, 0, 72)
	k.lathe([[0.121, 0.01695], [0.1203, 0.01695]], flat, paper, 0, 72)
	for i in 60:
		var hour := i % 5 == 0
		var a := TAU * i / 60.0
		var up := Vector2(sin(a), cos(a))
		var half := Vector2(up.y, -up.x) * (0.0025 if hour else 0.0008)
		var outer := up * 0.1344
		var inner := up * (0.1209 if hour else 0.127)
		k.tint = Color("9e392a") if i % 15 == 0 else Color("282829")
		k.quad(_face(outer - half), _face(outer + half), _face(inner + half), _face(inner - half), paper)
		if not hour: continue
		var centre := up * 0.096
		var n := 12 if i == 0 else int(i / 5.0)
		k.tint = Color("202429")
		if n >= 10:
			# Leave a clear channel between the digits at the top of every hour.
			var spacing := 0.013 if n == 12 else 0.0094
			_digit(k, centre - Vector2(spacing, 0), 1, paper)
			centre.x += spacing
		_digit(k, centre, n % 10, paper)


func _hand(long: float, wide: float, z: float, mat: Material) -> Node3D:
	var k := Kit.new()
	var w := wide * 0.5
	k.tint = Color("191e23")
	k.extrude([[-w, -0.020], [w, -0.020], [w * 1.3, -0.016], [w, 0], [w * 1.35, long * 0.61],
		[w * 0.9, long * 0.85], [0, long], [-w * 0.9, long * 0.85], [-w * 1.35, long * 0.61],
		[-w, 0], [-w * 1.3, -0.016]], 0.0016, Vector3(0, 0, -z), mat, 0.0003)
	k.cylinder(0.0085 if wide > 0.007 else 0.0065, 0.0022, Kit.put(0, 0, -z + 0.001, 0, -90), mat, 0.0004)
	# A narrow enamel inlay runs with each hand, clear of the centre pin.
	k.tint = Color("e3c58b")
	var front := -z - 0.001
	k.quad(Vector3(w * 0.2, long * 0.78, front), Vector3(-w * 0.2, long * 0.78, front),
		Vector3(-w * 0.35, 0.014, front), Vector3(w * 0.35, 0.014, front), mat)
	return k.build(self, "Hand", Kit.HERE, false)


func _ready() -> void:
	Sfx.loop(&"clock_tick", self, -14.0)


static func shown() -> float: return pretend if pretend >= 0.0 else World.clock.hour if World.clock else 10.15


## Something was thrown against it: it hangs askew for a while, and then somebody has put it right.
func jolt() -> void:
	if not has_meta("hung"): set_meta("hung", rotation.z)
	var to: float = get_meta("hung")
	var t := create_tween()
	t.tween_property(self, ^"rotation:z", to + 0.5, 0.12)
	t.tween_property(self, ^"rotation:z", to + 0.22, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, ^"rotation:z", to, 0.4).set_delay(60.0)


func _process(_dt: float) -> void:
	var h := shown()
	# seen from the front (from -z) the clock turns to the right, which is a positive turn around +z
	_hour.rotation.z = TAU * fmod(h, 12.0) / 12.0
	_minute.rotation.z = TAU * fmod(h, 1.0)

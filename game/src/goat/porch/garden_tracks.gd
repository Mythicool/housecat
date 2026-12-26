extends RefCounted
## Old tracks that split at the ramp. The hunter and the moving cats leave
## their own fresh prints. Both of these paths share one unshadowed surface.

enum Mark { FORE, HIND, TOE, PAD }

# Three scallops behind the heel and two narrower lobes facing the toes.
const HEEL := [
	Vector2(1.00, 0.20), Vector2(0.94, 0.70), Vector2(0.69, 0.94), Vector2(0.38, 0.72),
	Vector2(0.00, 1.04), Vector2(-0.38, 0.72), Vector2(-0.69, 0.94), Vector2(-0.94, 0.70),
	Vector2(-1.00, 0.20), Vector2(-0.83, -0.34), Vector2(-0.56, -0.85), Vector2(-0.28, -1.00),
	Vector2(0.00, -0.82), Vector2(0.28, -1.00), Vector2(0.56, -0.85), Vector2(0.83, -0.34)
]


static func make(root: Node3D, garden: Garden) -> void:
	var k := Kit.new()
	var b := Kit.Buf.new()
	k._bufs[Garden.mat(&"", Color.WHITE, 0.0)] = b
	var start := Vector2(-1.06, Porch.GATE)
	for i in range(1, 25):
		# A mouse bounds in bursts. Its hind feet land in front of the
		# smaller, staggered forefeet. Keep each group pointing up the run.
		var t := (i + 0.26 * sin(i * 1.12)) / 24.0
		var p := start + Vector2(-0.55 * t + 0.16 * sin(PI * t), 3.34 * t)
		var ahead := Vector2(-0.55 + 0.16 * PI * cos(PI * t), 3.34)
		p.x += 0.018 * sin(i * 0.88)
		var step := Transform2D(Vector2.UP.angle_to(ahead) + 0.12 * cos(i * 0.88), p)
		var depth := 0.78 + 0.19 * sin(i * 1.7)
		for side: float in [-1.0, 1.0]:
			_press(b, garden, step, Vector2(side * 0.020, -0.022), Vector2(0.008, 0.015), depth, Mark.HIND)
			var front := Vector2(side * 0.010, 0.021 + side * 0.011 * cos(i * 0.75))
			_press(b, garden, step, front, Vector2(0.006, 0.008), depth * 0.81, Mark.FORE)

		# The neighbours plant a rear paw almost in the front print. Turn
		# each paw along the curve, independent of the left/right stagger.
		t = (i + 0.17 * sin(i * 0.83)) / 24.0
		p = start + Vector2(5.5 * t, 2.94 * sin(t * 1.48))
		ahead = Vector2(5.5, 2.94 * 1.48 * cos(t * 1.48))
		var foot := 1.0 if i % 2 == 0 else -1.0
		p += ahead.orthogonal() * (-foot * (0.026 + 0.008 * cos(i * 1.27)) / ahead.length())
		step = Transform2D(Vector2.UP.angle_to(ahead) + foot * 0.07 + 0.08 * sin(i * 1.35), p)
		depth = 1.0 + 0.18 * sin(i * 2.28)
		_press(b, garden, step, Vector2(0, 0.011), Vector2(0.016, 0.012), depth, Mark.PAD)
		for side: float in [-1.0, 1.0]:
			var toes := step.rotated_local(side * 0.09)
			_press(b, garden, toes, Vector2(side * 0.0057, -0.017 + side * foot * 0.0013), Vector2(0.006, 0.0085), depth)
			_press(b, garden, toes, Vector2(side * 0.019, -0.007), Vector2(0.0057, 0.0076), depth * 0.88)
	k.build(root, "Tracks", Kit.HERE, false)


## A compacted blue hollow surrounded by a broken lip of displaced powder.
## Sample each spoke on the actual snow triangles so the skirt can tuck
## below the crust even when a pad straddles the diagonal of a cell.
static func _press(b: Kit.Buf, garden: Garden, step: Transform2D, at: Vector2, size: Vector2, depth: float, mark := Mark.TOE) -> void:
	var p := step * at
	var centre := Vector3(p.x, garden.snow_level(p.x, p.y), p.y)
	var base := b.v.size()
	var sides := HEEL.size() if mark == Mark.PAD else 8
	# The mouse braces on its long hind feet as it bounds away.
	# Its forefeet only leave shallow dimples in the powder.
	var mouse := mark == Mark.FORE or mark == Mark.HIND
	var rings := 2 if mark == Mark.FORE else 3
	var shade := Color("c0cbd7").lerp(Color("7287a1"), minf(depth * 0.90, 1.0))
	if mark == Mark.FORE: shade = shade.darkened(0.27)
	_vertex(b, centre + Vector3.UP * 0.00065, Vector3.UP, shade)
	for i in sides:
		var a := TAU * i / sides
		var dir: Vector2 = HEEL[i] if mark == Mark.PAD else Vector2.from_angle(a)
		var lump := sin(3.0 * a + p.x * 28.0) * cos(p.y * 97.0 + a)
		var outline := dir * size * (1.0 + 0.055 * lump)
		if mouse:
			outline.x *= 1.0 - 0.26 * dir.y
		elif mark == Mark.TOE:
			# The outer toes curl in and narrow at the tip.
			outline.x *= 1.0 + 0.16 * dir.y
			outline.x -= at.x * 0.061 * maxf(-dir.y, 0.0)
		var edge := p + step.basis_xform(outline) * 1.32
		var ray := Vector3(edge.x, garden.snow_level(edge.x, edge.y), edge.y) - centre
		var across := ray.normalized()
		var crest := 0.0008 + depth * (0.0019 + 0.0012 * lump - 0.00045 * dir.y)
		var rim := Color("e5ecf5").lerp(Color("acbfd4"), 0.13 - 0.12 * lump)
		if mouse:
			crest *= 0.72
			rim = rim.lerp(shade, 0.12)
		if rings == 3:
			var bed := (0.38 if mouse else 0.49) + 0.045 * lump - 0.032 * dir.y
			_vertex(b, centre + ray * bed + Vector3.UP * 0.0008, Vector3.UP - across * 0.63, shade.darkened(0.10 - 0.06 * lump))
		_vertex(b, centre + ray * (0.76 + 0.042 * lump) + Vector3.UP * crest, Vector3.UP + across * 0.12, rim)
		_vertex(b, centre + ray - Vector3.UP * 0.0009, Vector3.UP + across * 0.38, Color("e6ecf4"))
		var j := base + 1 + i * rings
		var n := base + 1 + ((i + 1) % sides) * rings
		b.tri.append(Vector3(base, j, n))
		for r in rings - 1:
			b.tri.append(Vector3(j + r, j + r + 1, n + r + 1))
			b.tri.append(Vector3(j + r, n + r + 1, n + r))


static func _vertex(b: Kit.Buf, p: Vector3, normal: Vector3, colour: Color) -> void:
	b.v.append(p)
	b.n.append(normal.normalized())
	b.t.append(Vector4(1, 0, 0, 1))
	b.uv.append(Vector2(p.x, p.z))
	b.c.append(colour)

extends RefCounted
## Old tracks that split at the ramp. The hunter and the moving cats leave
## their own fresh prints. Both of these paths share one unshadowed surface.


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
			_press(b, garden, step, Vector2(side * 0.020, -0.022), Vector2(0.008, 0.015), depth)
			var front := Vector2(side * 0.010, 0.021 + side * 0.011 * cos(i * 0.75))
			_press(b, garden, step, front, Vector2(0.006, 0.008), depth * 0.81)

		# The neighbours plant a rear paw almost in the front print. Turn
		# each paw along the curve, independent of the left/right stagger.
		t = (i + 0.17 * sin(i * 0.83)) / 24.0
		p = start + Vector2(5.5 * t, 2.94 * sin(t * 1.48))
		ahead = Vector2(5.5, 2.94 * 1.48 * cos(t * 1.48))
		var foot := 1.0 if i % 2 == 0 else -1.0
		p += ahead.orthogonal() * (-foot * (0.026 + 0.008 * cos(i * 1.27)) / ahead.length())
		step = Transform2D(Vector2.UP.angle_to(ahead) + foot * 0.07 + 0.08 * sin(i * 1.35), p)
		depth = 1.0 + 0.18 * sin(i * 2.28)
		_press(b, garden, step, Vector2(0, 0.011), Vector2(0.016, 0.012), depth, true)
		for side: float in [-1.0, 1.0]:
			var toes := step.rotated_local(side * 0.09)
			_press(b, garden, toes, Vector2(side * 0.0057, -0.017 + side * foot * 0.0013), Vector2(0.006, 0.0085), depth)
			_press(b, garden, toes, Vector2(side * 0.019, -0.007), Vector2(0.0057, 0.0076), depth * 0.88)
	k.build(root, "Tracks", Kit.HERE, false)


## A compacted blue hollow surrounded by a broken lip of displaced powder.
## Sample each spoke on the actual snow triangles so the skirt can tuck
## below the crust even when a pad straddles the diagonal of a cell.
static func _press(b: Kit.Buf, garden: Garden, step: Transform2D, at: Vector2, size: Vector2, depth: float, pad := false) -> void:
	var p := step * at
	var centre := Vector3(p.x, garden.snow_level(p.x, p.y), p.y)
	var base := b.v.size()
	var sides := 16 if pad else 8
	var shade := Color("c0cbd7").lerp(Color("7287a1"), depth * 0.87)
	_vertex(b, centre + Vector3.UP * 0.00065, Vector3.UP, shade)
	for i in sides:
		var a := TAU * i / sides
		var dir := Vector2.from_angle(a)
		var lump := sin(3.0 * a + p.x * 28.0) * cos(p.y * 97.0 + a)
		var outline := dir * size * (1.0 + 0.07 * lump)
		if pad:
			# Taper towards the toes. Three lobes across the back of the pad.
			outline.x *= 1.0 + 0.24 * dir.y
			outline.y *= 1.0 + 0.14 * cos(8.0 * a) * maxf(dir.y, 0.0)
		var edge := p + step.basis_xform(outline) * 1.32
		var ray := Vector3(edge.x, garden.snow_level(edge.x, edge.y), edge.y) - centre
		var across := ray.normalized()
		var crest := 0.0009 + depth * (0.0020 + 0.0011 * lump)
		_vertex(b, centre + ray * 0.48 + Vector3.UP * 0.0008, Vector3.UP - across * 0.52, shade.darkened(0.08))
		_vertex(b, centre + ray * 0.76 + Vector3.UP * crest, Vector3.UP + across * 0.12, Color("e3eaf4"))
		_vertex(b, centre + ray - Vector3.UP * 0.0009, Vector3.UP + across * 0.38, Color("e6ecf4"))
		var j := base + 1 + i * 3
		var n := base + 1 + ((i + 1) % sides) * 3
		b.tri.append(Vector3(base, j, n))
		for r in 2:
			b.tri.append(Vector3(j + r, j + r + 1, n + r + 1))
			b.tri.append(Vector3(j + r, n + r + 1, n + r))


static func _vertex(b: Kit.Buf, p: Vector3, normal: Vector3, colour: Color) -> void:
	b.v.append(p)
	b.n.append(normal.normalized())
	b.t.append(Vector4(1, 0, 0, 1))
	b.uv.append(Vector2(p.x, p.z))
	b.c.append(colour)

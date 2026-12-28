extends RefCounted
## What the spire is piled up from: books, tins, reels, a ruler, pencils, a cigar box, banners of sisal, a candlestick. Everything is drawn into one Kit, so the whole heap is a handful of draw calls.
## m: the materials, asked for by Pile before the drawing begins, because the drawing happens on another core.
## Every thing stands on its place: the origin is the middle of its underside.

const Letters := preload("res://src/under/spire/letters.gd")

const BOARD := 0.055             ## thickness of a cover


## size: x along the spine, y how thick, z from the spine to the open side. The spine looks to +z.
## o: title, lines (words across the spine of a standing volume, from the top), leather (all of it, else cloth with a leather back), ribbon, page (tint of the paper)
static func book(k: Kit, m: Dictionary, at: Transform3D, size: Vector3, c: Color, o := {}) -> void:
	var save := k.frame
	k.frame = save * at
	var h := size * 0.5
	var b := minf(BOARD, size.y * 0.16)
	var hide := Color(c.r * 0.72, c.g * 0.70, c.b * 0.70) if not o.has("leather") else c
	var skin: Material = m.leather if o.has("leather") else m.cloth
	for y: float in [b * 0.5, size.y - b * 0.5]:
		k.tint = c
		k.box(Vector3(size.x, b, size.z - 0.03), Vector3(0, y, -0.015), skin, b * 0.32)
		if o.has("leather"): continue
		k.tint = hide
		k.box(Vector3(size.x + 0.006, b + 0.010, size.z * 0.17), Vector3(0, y, h.z - 0.03 - size.z * 0.085), m.leather, b * 0.32)
		for s: float in [-1.0, 1.0]:          # the corners that have saved it from the floor
			var e := minf(size.z * 0.16, 0.34)
			k.extrude([Vector2(0, 0), Vector2(-e * s, 0), Vector2(0, e)], b + 0.010, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(h.x * s + 0.003 * s, y, -h.z - 0.003)), m.leather, 0.006)
	_back(k, m, size, hide, o)
	k.tint = o.get("page", Color(1, 1, 1))
	_leaves(k, m, size, b)
	if o.has("ribbon"):
		k.tint = o.ribbon
		var x := h.x * 0.45
		var f := func(u: float, v: float) -> Vector3: return Vector3(x + (u - 0.5) * 0.07 + 0.03 * sin(v * 5.0), size.y * 0.45 - v * 0.62, -h.z + 0.05 - 0.09 * sin(minf(v * 4.0, 1.0) * PI * 0.5) - 0.02 * sin(v * 9.0))
		k.sheet(2, 12, f, Kit.HERE, m.cotton, Vector2(0.07, 0.6), 0.006)
	k.tint = Color.WHITE
	k.frame = save


## The round back with its raised bands and what is stamped on it.
static func _back(k: Kit, m: Dictionary, size: Vector3, c: Color, o: Dictionary) -> void:
	var bulge := clampf(size.y * 0.15, 0.025, 0.13)
	var hy := size.y * 0.5
	var z0 := size.z * 0.5 - 0.035
	var out := func(y: float) -> float: return z0 + bulge * (1.0 - (y / hy - 1.0) * (y / hy - 1.0))
	k.tint = c
	var f := func(u: float, v: float) -> Vector3:
		var y := (1.0 - v) * size.y
		return Vector3((u - 0.5) * (size.x - 0.012), y, out.call(y))
	k.sheet(2, 12, f, Kit.HERE, m.leather, Vector2(size.x, size.y), 0.028)
	var bands: Array = [-0.37, -0.20, 0.20, 0.37] if not o.has("lines") else [-0.40, -0.18, 0.04, 0.40]
	for s: float in bands:
		k.tint = c
		_arc(k, m.leather, s * size.x, size.y, out, 0.030, 0.0)
		k.tint = Color.WHITE
		for d: float in [-0.058, 0.058]: _arc(k, m.gilt, s * size.x + d, size.y, out, 0.0055, 0.0015)
	k.tint = Color.WHITE
	if o.has("title"):
		var words := String(o.title)
		var high := title_height(words, size)
		Letters.write(k, words, high, m.gilt, func(p: Vector2) -> Vector3: return Vector3(p.x, hy + p.y, out.call(hy + p.y) + 0.001))
		if words in ["THINGS I PUSHED", "HUMANS A GUIDE", "A SHORT NAP", "A LONG NAP"]:
			_gilt_marks(k, m.gilt, words, size, out, bulge)
	if o.has("lines"):          # it stands: x is up, y goes to the left
		var i := 0
		for words: String in o.lines:
			var high := Letters.fit(words, size.y * 0.80, 0.15)
			var x := [0.29, 0.11, -0.29][i] * size.x as float
			Letters.write(k, words, high, m.gilt, func(p: Vector2) -> Vector3: return Vector3(x + p.y, hy - p.x, out.call(hy - p.x) + 0.001))
			i += 1


## Reserve the actual width of the gold fillets and a little bare hide
## at each end, especially on narrow books.
static func title_height(words: String, size: Vector3) -> float:
	var field := size.x * 0.40 - 2.0 * (0.058 + 0.0055 + 0.033)
	return Letters.fit(words, maxf(0.04, minf(field, size.x * 0.36)), size.y * 0.34)


## One half of the heel, from the notch at the top to the middle toe
## of the lower edge. The die has two lobes above and three below.
static func _heel() -> PackedVector2Array:
	var side := PackedVector2Array([
		Vector2(0, 0.045), Vector2(0.23, 0.18), Vector2(0.27, -0.10), Vector2(0.43, -0.24),
		Vector2(0.63, -0.43), Vector2(0.48, -0.74), Vector2(0.24, -0.63),
		Vector2(0.13, -0.58), Vector2(0.12, -0.72), Vector2(0, -0.72)])
	var rim := PackedVector2Array()
	for i in [0, 3, 6]:
		for j in 7:
			rim.append(side[i].bezier_interpolate(side[i + 1], side[i + 2], side[i + 3], j / 7.0))
	rim.append(side[-1])
	for i in range(rim.size() - 2, 0, -1): rim.append(Vector2(-rim[i].x, rim[i].y))
	return rim


## Keep the brass grain and the normal of the curved back continuous
## through the whole pad. Only the narrow pressed lip catches extra light.
static func _foil_pad(k: Kit, gold: Material, centre: Vector2, rim: PackedVector2Array,
		x: float, r: float, height: float, bulge: float, stamp: Callable) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var right := k.frame.basis.x.normalized()
	var add := func(p: Vector2, bevel: Vector2) -> void:
		var q: Vector3 = stamp.call(x + r * p.x, p.y)
		var slope := 4.0 * bulge * (2.0 * q.y / height - 1.0) / height
		if bevel != Vector2.ZERO: q.z -= 0.001
		v.append(q)
		n.append(Vector3(bevel.x, slope + bevel.y, 1.0).normalized())
		t.append(Vector4(right.x, right.y, right.z, 1.0))
		uv.append(Vector2(q.x, -q.y))
	add.call(centre, Vector2.ZERO)
	for i in rim.size():
		var next := (i + 1) % rim.size()
		var along := (rim[next] - rim[i - 1]).normalized()
		add.call(rim[i].move_toward(centre, 0.022), Vector2.ZERO)
		add.call(rim[i], Vector2(-along.y, along.x) * 0.48)
		var a := 1 + 2 * i
		var b := 1 + 2 * next
		tri.append(Vector3(0, a, b))
		tri.append(Vector3(a, a + 1, b + 1))
		tri.append(Vector3(a, b + 1, b))
	k.raw(gold, k.frame, v, n, t, uv, tri)


## A printer's paw on the left, a hint of the story on the right. Lay
## the foil on the curved leather in the spaces between raised bands.
static func _gilt_marks(k: Kit, gold: Material, words: String, size: Vector3, out: Callable, bulge: float) -> void:
	var r := minf(0.132, minf(0.24 * size.y, 0.085 * size.x - 0.090))
	var x := size.x * 0.285
	var stamp := func(u: float, v: float) -> Vector3:
		var y := size.y * 0.5 + v * r
		return Vector3(u, y, out.call(y) + 0.002)
	_foil_pad(k, gold, Vector2(0, -0.33), _heel(), -x, r, size.y, bulge, stamp)
	for pad: Vector2 in [Vector2(-0.60, 0.12), Vector2(-0.21, 0.49), Vector2(0.21, 0.49), Vector2(0.60, 0.12)]:
		var ring := PackedVector2Array()
		for i in 20:
			var a := -TAU * i / 20.0
			ring.append(pad + Vector2(0.168 * cos(a), 0.236 * sin(a)).rotated(0.51 * pad.x))
		_foil_pad(k, gold, pad, ring, -x, r, size.y, bulge, stamp)
	var paths := []
	if words == "HUMANS A GUIDE":
		for s: float in [-1.0, 1.0]:
			var lens := []
			for i in 17:
				var a := TAU * i / 16.0
				lens.append(Vector2(s * 0.421 + 0.329 * cos(a), 0.339 * sin(a)))
			paths.append(lens)
			paths.append([Vector2(s * 0.744, 0.03), Vector2(s * 0.87, 0.18), Vector2(s * 0.89, 0.38)])
		paths.append([Vector2(-0.114, 0.12), Vector2(0.0, 0.185), Vector2(0.114, 0.12)])
	elif words == "THINGS I PUSHED":
		# A teacup on its way off the table.
		var mug := [Vector2(-0.55, 0.44), Vector2(-0.44, -0.31), Vector2(-0.31, -0.44),
			Vector2(0.23, -0.44), Vector2(0.36, -0.31), Vector2(0.47, 0.44), Vector2(-0.55, 0.44)]
		var handle := [Vector2(0.46, 0.28), Vector2(0.68, 0.27), Vector2(0.75, 0.14),
			Vector2(0.69, -0.08), Vector2(0.39, -0.20)]
		for p: Array in [mug, handle]:
			for i in p.size(): p[i] = (p[i] as Vector2).rotated(-0.57)
			paths.append(p)
		paths.append([Vector2(-0.88, -0.67), Vector2(-0.06, -0.67), Vector2(-0.06, -0.89)])
	else:
		var moon := []
		for i in 23:
			var a := lerpf(1.21, TAU - 1.21, i / 22.0)
			moon.append(Vector2(0.69 * cos(a), 0.69 * sin(a)))
		for i in 13:
			var a := lerpf(-1.21, 1.21, i / 12.0)
			moon.append(Vector2(0.41 - 0.61 * cos(a), 0.69 * sin(a)))
		moon.append(moon[0])
		paths.append(moon)
		paths.append([Vector2(0.54, -0.03), Vector2(0.54, 0.39)])
		paths.append([Vector2(0.35, 0.18), Vector2(0.73, 0.18)])
	for path: Array in paths:
		var line := []
		for p: Vector2 in path: line.append(stamp.call(x + p.x * r, p.y))
		k.tube(line, 0.054 * r, Kit.HERE, gold, false, 1, 6)


static func _arc(k: Kit, mat: Material, x: float, thick: float, out: Callable, r: float, proud: float) -> void:
	var p := []
	for i in 9:
		var y := thick * (0.03 + 0.94 * i / 8.0)
		p.append(Vector3(x, y, out.call(y) + proud))
	k.tube(p, r, Kit.HERE, mat, false, 1, 8)


## Three open sides. The gatherings in which it was sewn make them wavy, and the long side is hollow.
static func _leaves(k: Kit, m: Dictionary, size: Vector3, b: float) -> void:
	var t := size.y - 2.0 * b
	var x := size.x * 0.5 - 0.05
	var front := -size.z * 0.5 + 0.055
	var back := size.z * 0.5 - 0.07
	var sews := maxi(int(t / 0.075), 2)
	var rows := sews * 4
	var wave := func(v: float) -> float: return 0.010 * absf(sin(v * sews * PI)) + 0.006 * sin(v * 23.0 + size.x * 7.0)
	# The signatures bend at the fore edge. Both ends must turn the
	# same corner, down to the height of the printed leaves.
	var long_side := func(u: float, v: float) -> Vector3:
		var w: float = wave.call(v)
		var bend := (0.05 + 0.012 * sin(u * 5.0 + size.z * 9.0)) * sin(v * PI)
		return Vector3((x + w) * (1.0 - 2.0 * u), b + t * (1.0 - v), front + bend - w)
	var shift := k.shift
	k.shift = false
	k.sheet(6, rows, long_side, Kit.HERE, m.leaves, Vector2(2.0 * x, t))
	for s: float in [-1.0, 1.0]:
		var short_side := func(u: float, v: float) -> Vector3:
			var p: Vector3 = long_side.call(0.0 if s > 0.0 else 1.0, v)
			p.z = lerpf(p.z, back, 1.0 - u if s > 0.0 else u)
			return p
		k.sheet(3, rows, short_side, Kit.HERE, m.leaves, Vector2(back - front, t))
	k.shift = shift


## A round tin with a lid. o: words, second (tint of the band around its middle), lid (height of the lid)
static func tin(k: Kit, m: Dictionary, at: Transform3D, r: float, h: float, c: Color, o := {}) -> void:
	var save := k.frame
	k.frame = save * at
	var lid: float = o.get("lid", minf(0.26, h * 0.3))
	var y := h - lid
	k.tint = c
	k.lathe([[0, 0.012], [r * 0.9, 0.012], [r - 0.02, 0.0], [r, 0.02], [r, y + 0.01]], Kit.HERE, m.paint, 0.008, 72)
	k.lathe([[r + 0.004, y], [r + 0.022, y - 0.004], [r + 0.026, y + 0.012], [r + 0.022, y + 0.030], [r + 0.018, h - 0.045], [r + 0.004, h - 0.012], [r - 0.028, h], [r - 0.060, h - 0.004], [r - 0.085, h - 0.020], [r * 0.62, h - 0.018], [r * 0.60, h - 0.008], [r * 0.56, h - 0.008], [r * 0.54, h - 0.018], [0, h - 0.018]], Kit.HERE, m.paint, 0.006, 72)
	k.tint = o.get("second", Color(0.86, 0.78, 0.58))
	k.lathe([[r - 0.01, y * 0.18], [r + 0.003, y * 0.18], [r + 0.003, y * 0.82], [r - 0.01, y * 0.82]], Kit.HERE, m.paint, 0.001, 72)
	k.tint = Color.WHITE
	for q: Array in [[r + 0.004, y * 0.18], [r + 0.004, y * 0.82], [r + 0.024, y + 0.05], [r + 0.020, h - 0.055]]:
		k.lathe([[q[0] - 0.01, q[1] - 0.009], [q[0] + 0.002, q[1] - 0.009], [q[0] + 0.002, q[1] + 0.009], [q[0] - 0.01, q[1] + 0.009]], Kit.HERE, m.gilt, 0.002, 72)
	_lid_print(k, m.gilt, r, h)
	if o.get("moon", false): _full_moon(k, m.paint, m.gilt, h)
	if o.has("words"):
		var words := String(o.words)
		var high := Letters.fit(words, r * 1.9, y * 0.30)
		for side: float in [0.0, PI]:
			Letters.write(k, words, high, m.gilt, func(p: Vector2) -> Vector3:
				var a := p.x / r + side
				return Vector3(sin(a) * (r + 0.004), y * 0.5 + p.y, cos(a) * (r + 0.004)))
	k.frame = save


## A ring of gilt palmettes on the flat part of the pressed lid.
## Even the small plum tin has room here before the lip curves up.
static func _lid_print(k: Kit, gold: Material, r: float, h: float) -> void:
	var save := k.frame
	var field := h - 0.016
	k.tint = Color(0.96, 0.80, 0.49)
	for radius: float in [0.658, 0.854]:
		k.lathe([[radius * r, field], [(radius - 0.008) * r, field]], Kit.HERE, gold, 0.0, 72)
	for i in 24:
		k.frame = save * Transform3D(Basis(Vector3.UP, i * TAU / 24.0), Vector3(0, field, 0))
		var root := Vector3(0, 0, r * 0.681)
		var nose := Vector3(0, 0, r * 0.832)
		var wing := Vector3(0.029, 0, 0) * r
		var shoulder := Vector3(0, 0, 0.776) * r
		k.tint = Color(1.0, 0.93, 0.71)
		k.quad(root, shoulder + wing, nose, shoulder - wing, gold)
		for s: float in [-1.0, 1.0]:
			k.tint = Color(0.86, 0.62, 0.30)
			var tip := Vector3(0.080 * s, 0, 0.792) * r
			var mid := Vector3(0.049 * s, 0, 0.735) * r
			var vein := Vector3(0.014, 0, -0.019 * s) * r
			k.quad(root + Vector3(0.012 * s * r, 0, 0), mid + vein, tip, mid - vein, gold)
	k.frame = save
	k.tint = Color.WHITE


## The small plum tin says FULL. Its pressed centre shows a full moon.
## Keep the enamel below the rolled lip so the globe can still sit on it.
static func _full_moon(k: Kit, paint: Material, gold: Material, height: float) -> void:
	var saved := k.frame
	var orig := k.tint
	k.frame = saved * Kit.put(0, height - 0.018, 0)
	var night := Color("172738")
	var honey := Color("efa34c")
	var ivory := Color("ffe1a0")
	var ink := Color("4a2328")
	k.tint = Color.WHITE
	k.lathe([[0.356, 0.001], [0.351, 0.003], [0.341, 0.003], [0.337, 0.001]], Kit.HERE, gold, 0.0, 80)
	k.tint = night
	k.lathe([[0.343, 0.0015], [0, 0.0015]], Kit.HERE, paint, 0.0, 80)
	# A little fan at each quarter, small sparks in between.
	for i in 24:
		var angle := i * TAU / 24.0
		var along := Vector3(sin(angle), 0.0, cos(angle))
		var across := Vector3(cos(angle), 0.0, -sin(angle))
		var p := along * 0.289 + Vector3.UP * 0.0026
		k.tint = ivory if i % 2 else Color.WHITE
		if i % 3 == 0:
			_star(k, gold, p, 0.038 if i % 6 == 0 else 0.026)
		else:
			var w := across * (0.010 if i % 2 else 0.0045)
			var dy := along * (0.022 if i % 2 else 0.037)
			k.quad(p - dy, p + w, p + dy, p - w, gold)
	k.tint = Color.WHITE
	k.lathe([[0.229, 0.002], [0.225, 0.004], [0.216, 0.004], [0.212, 0.002]], Kit.HERE, gold, 0.0, 72)
	k.tint = honey
	_oval(k, paint, Vector3(0, 0.003, 0), 0.215, 0.215)
	k.tint = ivory
	_oval(k, paint, Vector3(-0.010, 0.004, -0.010), 0.198, 0.198)
	# Crescent eyelids, blushed cheeks and a few little lunar seas.
	for side: float in [-1.0, 1.0]:
		var x := 0.085 * side
		k.tint = ink
		_oval(k, paint, Vector3(x, 0.005, -0.011), 0.053, 0.030)
		k.tint = ivory
		_oval(k, paint, Vector3(x, 0.006, -0.026), 0.056, 0.030)
		k.tint = Color("df7150")
		_oval(k, paint, Vector3(x * 1.28, 0.005, 0.053), 0.039, 0.023)
		k.tint = Color("fff2cd")
		_oval(k, paint, Vector3(x * 1.28 - 0.010, 0.006, 0.047), 0.011, 0.006)
	k.tint = ink
	_oval(k, paint, Vector3(0, 0.005, 0.075), 0.053, 0.036)
	k.tint = ivory
	_oval(k, paint, Vector3(0, 0.006, 0.063), 0.056, 0.036)
	k.tint = honey
	_oval(k, paint, Vector3(-0.075, 0.005, -0.130), 0.030, 0.025)
	_oval(k, paint, Vector3(-0.126, 0.005, -0.108), 0.013, 0.010)
	_oval(k, paint, Vector3(0.048, 0.005, -0.157), 0.018, 0.013)
	k.quad(Vector3(-0.010, 0.007, -0.017), Vector3(0.014, 0.007, 0.027),
		Vector3(0.006, 0.007, 0.041), Vector3(-0.015, 0.007, 0.032), paint)
	k.frame = saved
	k.tint = orig


## A reel of cotton. It is a pillar here.
static func reel(k: Kit, m: Dictionary, at: Transform3D, r: float, h: float, c: Color) -> void:
	var save := k.frame
	k.frame = save * at
	var f := h * 0.13
	k.tint = Color(1.0, 0.92, 0.80)
	for y: float in [0.0, h - f]:
		var slope := [[0.0, y], [r * 0.96, y], [r, y + 0.02], [r, y + f * 0.6], [r * 0.80, y + f], [0.0, y + f]] if y == 0.0 else [[0.0, y], [r * 0.80, y], [r, y + f * 0.4], [r, y + f - 0.02], [r * 0.96, y + f], [0.0, y + f]]
		k.lathe(slope, Kit.HERE, m.wood, 0.01, 40)
	k.tint = c
	var p := []
	var turns := maxi(int((h - 2.0 * f) / 0.030), 4)
	for i in turns * 2 + 1:
		var v := i / float(turns * 2)
		var crest := 0.0056 + 0.0016 * sin(i * 4.5 + r * 89.0) if i % 2 else 0.0
		p.append([r * (0.80 + 0.05 * sin(v * PI)) + crest, f + v * (h - 2.0 * f)])
	const SIDES := 36
	k.lathe(p, Kit.HERE, m.spun, 0.0, SIDES)
	# Let the thread ride up over its neighbours. The last column must
	# have the height and dye of the first, with one full turn of UV.
	var cotton: Kit.Buf = k._bufs[m.spun]
	var first := cotton.c.size() - p.size() * (SIDES + 1)
	var seed_angle := at.origin.dot(Vector3(3.71, 2.33, 4.42))
	for i in p.size():
		var edge := smoothstep(0.0, 3.0, mini(i, 2 * turns - i))
		var light := (0.82 + 0.18 * edge) * (0.95 + 0.05 * sin(i * 2.37 + seed_angle))
		for j in SIDES + 1:
			var a := TAU * (j % SIDES) / SIDES
			var lift := 0.007 * sin(a * 2.0 + i * 0.34 + seed_angle) + 0.003 * sin(a * 5.0 - i * 0.81)
			var dye := light + 0.042 * sin(a * 3.0 + i * 1.72)
			var index := first + i * (SIDES + 1) + j
			cotton.v[index] += k.frame.basis.y * (lift * edge)
			cotton.uv[index] = Vector2(float(j) / SIDES, turns - 0.5 * i)
			cotton.c[index] = c * Color(dye, dye, dye)
	# The last lap runs diagonally over the winding. Bury its ends inside
	# the wood and begin the tube UV at zero for a continuous twist.
	var strand := []
	for i in 91:
		var u := float(i) / 90.0
		var a := u * TAU * 1.5 + r * 19.0
		var radius := r * (0.80 + 0.05 * sin(u * PI)) + 0.012
		radius -= 0.022 * (1.0 - smoothstep(0.0, 0.035, minf(u, 1.0 - u)))
		strand.append(Vector3(radius * cos(a), lerpf(f - 0.007, h - f + 0.007, u), radius * sin(a)))
	k.tint = c.lightened(0.08)
	spun_thread(k, m.spun, strand, 0.011, Kit.HERE, 8)
	k.tint = Color(0.63, 0.43, 0.29)
	for y: float in [f * 0.36, h - f * 0.36]:
		k.lathe([[r - 0.001, y - 0.005], [r + 0.001, y - 0.003], [r + 0.001, y + 0.003], [r - 0.001, y + 0.005]], Kit.HERE, m.wood, 0.0, 40)
	k.tint = Color.WHITE
	k.frame = save


## One turn of texture around the thread, even on a taper. Kit measures
## the circumference with the largest radius in the line.
static func spun_thread(k: Kit, mat: Material, points: Array, radius: Variant, at: Transform3D, sides: int) -> void:
	var shift := k.shift
	var dye := k.tint
	var first := 0
	if k._bufs.has(mat): first = (k._bufs[mat] as Kit.Buf).uv.size()
	k.shift = false
	k.tint = Color(dye, 0.5)
	k.tube(points, radius, at, mat, false, 0, sides)
	k.tint = dye
	k.shift = shift
	var thick := float(radius.max()) if radius is Array else float(radius)
	var yarn: Kit.Buf = k._bufs[mat]
	for j in range(first, yarn.uv.size()):
		yarn.uv[j].y /= TAU * thick


## A wooden box with a paper seal, a label and a small brass lock on its front (+z).
static func cigar_box(k: Kit, m: Dictionary, at: Transform3D, size: Vector3, words: String) -> void:
	var save := k.frame
	k.frame = save * at
	var lid := size.y * 0.26
	k.tint = Color(0.72, 0.50, 0.36)
	k.box(Vector3(size.x, size.y - lid - 0.012, size.z), Vector3(0, (size.y - lid - 0.012) * 0.5, 0), m.wood, 0.018)
	k.box(Vector3(size.x - 0.05, 0.05, size.z - 0.05), Vector3(0, size.y - lid, 0), m.wood, 0.0)
	k.box(Vector3(size.x + 0.012, lid, size.z + 0.012), Vector3(0, size.y - lid * 0.5, 0), m.wood, 0.018)
	k.tint = Color(0.90, 0.80, 0.60)
	k.box(Vector3(size.x * 0.52, (size.y - lid) * 0.72, 0.008), Vector3(0, (size.y - lid) * 0.49, size.z * 0.5 + 0.002), m.paper, 0.001)
	k.tint = Color(0.62, 0.20, 0.15)
	k.box(Vector3(0.20, size.y * 0.7, 0.006), Vector3(size.x * 0.36, size.y * 0.62, size.z * 0.5 + 0.009), m.paper, 0.001)
	k.box(Vector3(0.20, 0.006, size.z * 0.3), Vector3(size.x * 0.36, size.y + 0.002, size.z * 0.36), m.paper, 0.001)
	k.tint = Color.WHITE
	k.box(Vector3(0.14, 0.20, 0.03), Vector3(0, size.y - lid, size.z * 0.5 + 0.018), m.gilt, 0.008)
	k.sphere(0.028, Vector3(0, size.y - lid - 0.03, size.z * 0.5 + 0.035), m.gilt, 12)
	var high := Letters.fit(words, size.x * 0.46, size.y * 0.2)
	Letters.write(k, words, high, m.gilt, func(p: Vector2) -> Vector3: return Vector3(p.x, (size.y - lid) * 0.42 + p.y, size.z * 0.5 + 0.008))
	k.frame = save


## Thirty centimetres, with the zero and thirty inset from the rubbed ends.
static func ruler(k: Kit, m: Dictionary, at: Transform3D, size: Vector3) -> void:
	var save := k.frame
	k.frame = save * at
	k.tint = Color(0.88, 0.70, 0.46)
	k.box(size, Vector3(0, size.y * 0.5, 0), m.wood, 0.018)
	k.tint = Color.WHITE
	var lip := size.z * 0.5
	k.box(Vector3(size.x, size.y * 0.35, 0.014), Vector3(0, size.y * 0.55, lip), m.gilt, 0.002)
	var y := size.y + 0.001
	var edge := lip - 0.019
	var mm := (size.x - 0.176) / 300.0
	var ink := Color("281912")
	var red := Color("9a2815")
	for i in 301:
		var major := i % 10 == 0
		var five := i % 50 == 0
		var length := 0.137 if major else (0.094 if i % 5 == 0 else 0.053)
		var w := 0.0036 if major else (0.0024 if i % 5 == 0 else 0.0016)
		var x := (i - 150) * mm
		k.tint = red if five else ink
		k.quad(Vector3(x - w, y, edge - length), Vector3(x + w, y, edge - length),
			Vector3(x + w, y, edge), Vector3(x - w, y, edge), m.wood)
		if major:
			Letters.stamp(k, str(i / 10), 0.064 if five else 0.054, m.wood, Kit.put(x, y, edge - 0.193, 0, -90), 0.15)
	# A maker's mark and two fine lengthwise rules on the far edge.
	k.tint = red
	for z: float in [-0.25, -0.23]:
		var l := size.x * 0.5 - 0.072
		k.quad(Vector3(-l, y, z), Vector3(l, y, z), Vector3(l, y, z + 0.006), Vector3(-l, y, z + 0.006), m.wood)
	Letters.stamp(k, "NINE LIVES", 0.081, m.wood, Kit.put(mm * 86, y, -0.109, 0, -90), 0.17)
	k.tint = ink
	Letters.stamp(k, "30 CM", 0.063, m.wood, Kit.put(mm * 137, y, -0.109, 0, -90))
	k.tint = Color.WHITE
	k.frame = save


## From its rubber end to its point. Local +z is up. Opposite flats touch
## the books below and the tin above, one radius from the centre line.
static func pencil_frame(a: Vector3, b: Vector3) -> Transform3D:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side, along, side.cross(along)), a)


static func pencil(k: Kit, m: Dictionary, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var save := k.frame
	k.frame = save * pencil_frame(a, b)
	var far := a.distance_to(b)
	k.tint = Color(0.86, 0.46, 0.42)
	k.lathe([[0, 0], [r * 0.70, 0], [r * 0.84, r * 0.25], [r * 0.84, r * 1.2]], Kit.HERE, m.paint, 0.01, 24)
	k.tint = Color.WHITE
	var ferrule := [[r * 0.83, r * 0.91], [r, r * 0.97]]
	for j: float in [1.14, 1.45, 2.15, 2.46]:
		ferrule.append_array([[r, (j - 0.09) * r], [r * 0.954, (j - 0.03) * r],
			[r * 0.954, (j + 0.03) * r], [r, (j + 0.09) * r]])
	ferrule.append_array([[r, r * 2.62], [r * 0.83, r * 2.65]])
	k.lathe(ferrule, Kit.HERE, m.gilt, 0.0, 32)
	for i in 24:
		var where := Basis(Vector3.UP, i * TAU / 24.0)
		k.tint = Color(0.68, 0.51, 0.32)
		k.box(Vector3(r * 0.05, r * 0.34, r * 0.042),
			Transform3D(where, where * Vector3(0, r * 1.80, r * 0.986)), m.gilt, 0.001)
	# Each slice of the sharpening cone meets the actual flat of the paint.
	# Both materials use the same edge, including the six shallow scallops.
	var corners := [Vector3(1, 0, 0), Vector3(0.5, 0, -1), Vector3(-0.5, 0, -1),
		Vector3(-1, 0, 0), Vector3(-0.5, 0, 1), Vector3(0.5, 0, 1)]
	for i in 6:
		var l: Vector3 = corners[i] * r
		var h: Vector3 = corners[(i + 1) % 6] * r
		var neck := Vector3.UP * (2.56 * r)
		var barrel := Vector3.UP * (2.84 * r)
		k.tint = c
		k.quad(l * 0.81 + neck, l + barrel, h + barrel, h * 0.81 + neck, m.paint)
		for j in 4:
			var left := l.lerp(h, j * 0.25)
			var right := l.lerp(h, (j + 1) * 0.25)
			var cut_l := left + Vector3.UP * (far - 5.0 * left.length())
			var cut_r := right + Vector3.UP * (far - 5.0 * right.length())
			k.tint = c
			k.quad(left + barrel, cut_l, cut_r, right + barrel, m.paint)
			var graphite := Vector3.UP * (far - r * 1.3)
			var angle := (i * 4 + j) * TAU / 24.0
			var lead_l := graphite + Vector3.RIGHT.rotated(Vector3.UP, angle) * r * 0.26
			var lead_r := graphite + Vector3.RIGHT.rotated(Vector3.UP, angle + TAU / 24.0) * r * 0.26
			k.tint = Color(0.98, 0.80, 0.57).darkened(0.064 * sin(2.5 * i + j * 1.1))
			k.quad(cut_l, lead_l, lead_r, cut_r, m.wood)
		if i == 3 or i == 5:
			var normal := (h - l).cross(Vector3.UP).normalized()
			var forward := Vector3.UP if normal.x > 0.0 else Vector3.DOWN
			var foil := Transform3D(Basis(forward, normal.cross(forward), normal),
				(l + h) * 0.5 + normal * 0.0014 + Vector3.UP * (far - 12.4 * r))
			k.tint = Color.WHITE
			Letters.stamp(k, "NINE LIVES", r * 0.51, m.gilt, foil, 0.18)
			Letters.stamp(k, "2B" if c.b > c.r else "HB", r * 0.65, m.gilt,
				foil.translated_local(Vector3(3.65 * r, 0, 0)), 0.18)
			for d: float in [-1.0, 1.0]:
				var p := Vector3(0.89, 0.38 * d, 0) * r
				var q := Vector3.RIGHT * 3.72 * r
				var w := Vector3.UP * 0.022 * r
				k.quad(foil * (p - q + w), foil * (p + q + w), foil * (p + q - w), foil * (p - q - w), m.gilt)
	k.tint = Color(0.12, 0.12, 0.13)
	k.lathe([[r * 0.26, far - r * 1.3], [r * 0.051, far - r * 0.038],
		[r * 0.034, far - r * 0.007], [0.0, far]], Kit.HERE, m.paint, 0.0, 24)
	k.tint = Color.WHITE
	k.frame = save


const RECORD_SHIFT := 0.39
const RECORD_RADIUS := 1.269


## The open end faces +x. Folded seams hold the two sheets apart.
static func sleeve(k: Kit, m: Dictionary, record: Material, wide: float, thick: float, c: Color) -> void:
	var h := wide * 0.5
	var card := 0.017
	k.tint = c
	k.box(Vector3(wide, card, wide), Vector3(0, card * 0.5, 0), m.paper, 0.004)
	var panel := [Vector2(-h, -h), Vector2(h - 0.018, -h), Vector2(h, -h + 0.018)]
	for i in 17:
		var a := PI * i / 16.0
		panel.append(Vector2(h - 0.138 * sin(a), -0.205 * cos(a)))
	panel.append_array([Vector2(h, h - 0.018), Vector2(h - 0.018, h), Vector2(-h, h)])
	k.extrude(panel, card, Kit.put(0, thick - card * 0.5, 0, 0, -90), m.paper, 0.003)
	# The cut through the thumb notch exposes the buff core between the inks.
	k.tint = Color("c2a572")
	var last := Vector3.ZERO
	var core := Vector3.UP * 0.0034
	for i in range(2, panel.size() - 2):
		var p: Vector2 = panel[i]
		var edge := Vector3(p.x + 0.0005, thick - card * 0.5, -p.y)
		if i > 2: k.quad(last + core, edge + core, edge - core, last - core, m.paper)
		last = edge
	k.tint = c
	k.box(Vector3(card, thick - card, wide - 0.02), Vector3(-h + card * 0.5, thick * 0.5, 0), m.paper, 0.004)
	for side: float in [-1.0, 1.0]:
		k.tint = c.darkened(0.13)
		k.box(Vector3(wide - 0.026, thick - card, card), Vector3(-0.004, thick * 0.5, side * (h - card * 0.55)), m.paper, 0.004)
		# Worn paper shows at each fold.
		k.tint = Color(0.77, 0.64, 0.43)
		k.box(Vector3(wide - 0.036, 0.004, 0.003), Vector3(0, card, side * (h - 0.002)), m.paper, 0.0)
	# Catalogue and speed match the CAT 001 pressing inside.
	k.tint = Color("ffe7ab")
	var fold := h - card * 0.05 + 0.0005
	var mid := thick * 0.5 + 0.001  # half way from the worn rule to the top sheet
	Letters.stamp(k, "CAT 001", 0.025, m.paper, Kit.put(0.11, mid, fold), 0.19)
	Letters.stamp(k, "LULLABIES FOR WET FOOD", 0.027, m.paper, Kit.put(0.61, mid, fold), 0.18)
	Letters.stamp(k, "33", 0.027, m.paper, Kit.put(1.055, mid, fold), 0.18)
	for x: float in [0.26, 0.956]:
		var p := Vector3(x, mid, fold)
		k.quad(p + Vector3.LEFT * 0.012, p + Vector3.UP * 0.014,
			p + Vector3.RIGHT * 0.012, p + Vector3.DOWN * 0.014, m.paper)
	_cover(k, m.paper, thick)
	k.tint = Color.WHITE
	var r := RECORD_RADIUS
	# The raised lead-in rests on the bottom sheet, keeping the grooves clear.
	k.lathe([[0, 0.003], [r - 0.028, 0.003], [r - 0.012, 0.0], [r - 0.004, 0.002],
		[r, 0.008], [r, 0.019], [r - 0.004, 0.025], [r - 0.012, 0.027],
		[r - 0.028, 0.024], [0, 0.024]], Vector3(RECORD_SHIFT, card, 0), record, 0.0, 128)


## Flat layers of ink, all in the same paper batch. A sleeping cat beneath a crescent.
static func _cover(k: Kit, paper: Material, y: float) -> void:
	var cream := Color("ffe7ab")
	var rust := Color("b23323")
	var night := Color("102936")
	k.tint = cream
	for i in 4:
		var saved := k.frame
		k.frame = saved * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		for d: float in [1.114, 1.14]:
			var w := 0.006 if d < 1.12 else 0.015
			k.quad(Vector3(-d, y + 0.001, -d), Vector3(d, y + 0.001, -d),
				Vector3(d, y + 0.001, -d + w), Vector3(-d, y + 0.001, -d + w), paper)
		k.frame = saved
	k.tint = rust
	k.lathe([[1.033, y + 0.001], [0.951, y + 0.001]], Kit.HERE, paper, 0.0, 96)
	k.tint = cream
	k.lathe([[1.014, y + 0.002], [1.005, y + 0.002]], Kit.HERE, paper, 0.0, 96)
	k.lathe([[0.924, y + 0.001], [0, y + 0.001]], Kit.HERE, paper, 0.0, 96)
	k.tint = night
	for row: Array in [["LULLABIES", -0.275, 0.176], ["WET FOOD", 0.156, 0.178]]:
		Letters.stamp(k, row[0], row[2], paper, Kit.put(0, y + 0.003, row[1], 0, -90), 0.18)
	k.tint = rust
	Letters.stamp(k, "FOR", 0.092, paper, Kit.put(0, y + 0.003, -0.058, 0, -90), 0.17)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.43
		k.quad(Vector3(x - 0.23, y + 0.003, -0.067), Vector3(x + 0.23, y + 0.003, -0.067),
			Vector3(x + 0.23, y + 0.003, -0.049), Vector3(x - 0.23, y + 0.003, -0.049), paper)
	_oval(k, paper, Vector3(0, y + 0.002, 0.638), 0.51, 0.102)
	_oval(k, paper, Vector3(0, y + 0.002, -0.627), 0.156, 0.156)
	k.tint = cream
	_oval(k, paper, Vector3(0.064, y + 0.003, -0.673), 0.14, 0.14)
	for i in 4:
		var p := Vector3(-0.95 if i % 2 else 0.95, y + 0.002, -0.95 if i < 2 else 0.95)
		_star(k, paper, p, 0.103)
	k.tint = night
	for s: float in [-1.0, 1.0]:
		_star(k, paper, Vector3(0.288 * s, y + 0.003, -0.644), 0.063)
		_star(k, paper, Vector3(0.443 * s, y + 0.003, -0.545), 0.037)
	_oval(k, paper, Vector3(0.106, y + 0.003, 0.495), 0.316, 0.16)
	_oval(k, paper, Vector3(-0.239, y + 0.003, 0.528), 0.177, 0.131)
	for s: float in [-1.0, 1.0]:
		var x := -0.239 + s * 0.113
		k.extrude([Vector2(-0.063, 0), Vector2(s * 0.049, 0.164), Vector2(0.061, 0)],
			0.001, Kit.put(x, y + 0.004, 0.478, 0, -90), paper, 0.0)
	# Sleepy eyelids and the curl of the tail.
	k.tint = cream
	for s: float in [-1.0, 1.0]:
		var x := -0.239 + s * 0.073
		for j in 2:
			var a := Vector3(x + 0.036 * (j - 1), y + 0.005, 0.512 + j * 0.017)
			var b := Vector3(x + 0.036 * j, y + 0.005, 0.529 - j * 0.017)
			k.quad(a, b, b + Vector3.BACK * 0.016, a + Vector3.BACK * 0.016, paper)
	_oval(k, paper, Vector3(-0.239, y + 0.005, 0.57), 0.021, 0.014)
	_oval(k, paper, Vector3(0.127, y + 0.004, 0.535), 0.217, 0.053)
	k.tint = night
	_oval(k, paper, Vector3(0.116, y + 0.005, 0.512), 0.22, 0.055)


static func _oval(k: Kit, paper: Material, p: Vector3, rx: float, rz: float) -> void:
	k.lathe([[1.0, 0], [0, 0]], Transform3D(Basis.from_scale(Vector3(rx, 1, rz)), p), paper, 0.0, 32)


static func _star(k: Kit, paper: Material, p: Vector3, size: float) -> void:
	var star := []
	for i in 8:
		star.append(Vector2.from_angle(i * PI / 4.0) * size * (0.32 if i % 2 else 1.0))
	k.extrude(star, 0.0006, Kit.put(p.x, p.y, p.z, 0, -90), paper, 0.0)


## Coarse cloth to climb on. It hangs from its rod at the origin, down to -high, and looks to +z.
static func banner(k: Kit, m: Dictionary, at: Transform3D, wide: float, high: float, c: Color) -> void:
	var save := k.frame
	k.frame = save * at
	k.tint = c
	var f := func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * wide * (1.0 - 0.05 * sin(v * PI)) + 0.012 * sin(v * 13.0), -v * high, 0.018 * sin(u * 9.0 + 1.0) * v + 0.014 * sin(v * 7.0 + u * 3.0))
	k.sheet(16, 28, f, Kit.HERE, m.sisal, Vector2(wide, high), 0.034)
	k.tint = Color(c.r * 0.55, c.g * 0.35, c.b * 0.30)
	for v: float in [0.10, 0.14, 0.86, 0.90]:
		var stripe := []
		for i in 9: stripe.append((f.call(0.02 + 0.96 * i / 8.0, v) as Vector3) + Vector3(0, 0, 0.004))
		k.tube(stripe, 0.012, Kit.HERE, m.cotton, false, 1, 6)
	k.tint = c
	for i in 15:
		var top: Vector3 = f.call(0.03 + 0.94 * i / 14.0, 1.0)
		k.tube([top + Vector3(0, 0.03, -0.015), top + Vector3(0.012 * sin(i * 2.1), -0.08, 0.01 * cos(i * 1.7)), top + Vector3(0.03 * sin(i * 3.3), -0.15, 0.02 * cos(i * 2.9))], [0.020, 0.016, 0.006], Kit.HERE, m.sisal, true, 1, 6)
	k.tint = Color(0.72, 0.55, 0.42)
	k.tube([Vector3(-wide * 0.5 - 0.10, 0.01, -0.015), Vector3(wide * 0.5 + 0.10, 0.01, -0.015)], 0.034, Kit.HERE, m.wood, false, 1, 12)
	k.tint = Color.WHITE
	for s: float in [-1.0, 1.0]: k.sphere(0.055, Vector3(s * (wide * 0.5 + 0.13), 0.01, -0.015), m.gilt, 16)
	k.frame = save


## Old brass, turned on a lathe, much too thin for what stands on it.
static func candlestick(k: Kit, m: Dictionary, at: Vector3, high: float, foot: float) -> void:
	var p := []
	for q: Array in [[0.0, 0.0], [1.0, 0.0], [1.02, 0.022], [0.98, 0.045], [0.72, 0.066], [0.62, 0.074], [0.60, 0.086], [0.40, 0.108], [0.22, 0.150], [0.17, 0.205], [0.30, 0.232], [0.33, 0.250], [0.30, 0.268], [0.17, 0.292], [0.14, 0.36], [0.18, 0.47],
			[0.25, 0.545], [0.16, 0.600], [0.29, 0.625], [0.32, 0.642], [0.29, 0.659], [0.15, 0.685], [0.12, 0.76], [0.15, 0.830], [0.30, 0.872], [0.52, 0.905], [0.60, 0.925], [0.61, 0.940], [0.40, 0.945], [0.36, 0.95], [0.36, 1.0], [0.0, 1.0]]:
		p.append([q[0] * foot, q[1] * high])
	k.lathe(p, at, m.gilt, 0.012, 64)


## Draughts, dominoes and what else keeps a book from lying flat.
static func draught(k: Kit, m: Dictionary, at: Vector3, r: float, h: float, c: Color, outline := false) -> void:
	var shape := [[0, 0], [r * 0.93, 0], [r, h * 0.17], [r, h * 0.27], [r * 0.96, h * 0.36],
		[r * 0.96, h * 0.64], [r, h * 0.73], [r, h * 0.83], [r * 0.93, h]]
	if outline:
		k.lathe(shape + [[0, h]], at, m.wood, 0.0, 36)
		return
	k.tint = c
	k.lathe(shape + [[r * 0.80, h], [r * 0.76, h * 0.88], [r * 0.5, h * 0.88],
		[r * 0.46, h], [0, h]], at, m.wood, 0.004, 72)
	# Two fine bands of dark timber follow the turned lips.
	for y: float in [h * 0.22, h * 0.78]:
		k.tint = c.darkened(0.39)
		k.lathe([[r - 0.001, y - 0.002], [r + 0.0006, y - 0.0011],
			[r + 0.0006, y + 0.0011], [r - 0.001, y + 0.002]], at, m.wood, 0.0, 72)
	# The flutes swell in the middle and disappear into the turned
	# shoulders. The exposed ridges are polished from being picked up.
	for i in 44:
		var a := i * TAU / 44.0
		var wear := sin(i * 3.7 + at.x * 21.0)
		var flute := func(u: float, v: float) -> Vector3:
			var theta := a + (u - 0.5) * 0.105
			var swell := sin(PI * u) * (1.0 - pow(absf(2.0 * v - 1.0), 4.0))
			var width := r * 0.952 + (0.008 - 0.0007 * wear) * swell
			return Vector3(sin(theta) * width, h * (0.69 - 0.38 * v), cos(theta) * width)
		k.tint = c.lightened(0.043 + 0.026 * wear)
		k.sheet(6, 6, flute, at, m.wood, Vector2(0.105 * r, 0.38 * h))
	k.tint = Color.WHITE


## A playing card that somebody used as a bookmark.
static func card(k: Kit, m: Dictionary, at: Transform3D, red: bool) -> void:
	var save := k.frame
	k.frame = save * at
	k.tint = Color(0.95, 0.92, 0.84)
	k.slab(Vector3(0.62, 0.010, 0.90), 0.05, Vector3(0, 0.005, 0), m.paper, 0.002)
	k.tint = Color(0.62, 0.14, 0.12) if red else Color(0.13, 0.13, 0.15)
	for q: Vector2 in [Vector2(-0.23, -0.36), Vector2(0.23, 0.36), Vector2(0, 0)]:
		var s := 0.05 if q != Vector2.ZERO else 0.15
		k.extrude([Vector2(0, -s), Vector2(s * 0.8, 0), Vector2(0, s), Vector2(-s * 0.8, 0)], 0.003, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(q.x, 0.011, q.y)), m.paper, 0.0)
	k.tint = Color.WHITE
	k.frame = save


## Round spectacles with one arm open. The origin is the hinge of the open arm, from which they hang.
static func spectacles(k: Kit, m: Dictionary, at: Transform3D, r: float) -> void:
	var save := k.frame
	k.frame = save * at
	for s: float in [0.0, 1.0]:
		var ring := []
		for i in 25: ring.append(Vector3(cos(TAU * i / 24.0) * r, -r * (1.25 + s * 2.5) + sin(TAU * i / 24.0) * r, 0.0))
		k.tube(ring, 0.028, Kit.HERE, m.gilt, false, 0, 10)
	k.tube([Vector3(0, -r * 2.25, 0), Vector3(0.10, -r * 2.5, 0.02), Vector3(0, -r * 2.75, 0)], 0.024, Kit.HERE, m.gilt, true, 1, 8)
	k.tube([Vector3(0, -r * 0.25, 0), Vector3(0, -0.02, 0.0), Vector3(0.02, 0.03, -0.12), Vector3(0.02, 0.03, -1.4)], 0.022, Kit.HERE, m.gilt, true, 1, 8)
	k.tube([Vector3(0, -r * 4.75, 0), Vector3(0, -r * 4.9, -0.05), Vector3(0.05, -r * 2.6, -0.08), Vector3(0.10, -r * 1.2, -0.10)], 0.022, Kit.HERE, m.gilt, true, 1, 8)
	k.frame = save


## A fountain pen that marks a page. From its cap to its nib.
static func pen(k: Kit, m: Dictionary, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var save := k.frame
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var far := a.distance_to(b)
	k.frame = save * Transform3D(Basis(side, along, side.cross(along)), a)
	k.tint = c
	k.lathe([[0, 0], [r * 0.7, 0.0], [r, r * 0.9], [r * 1.06, far * 0.38], [r * 0.94, far * 0.385], [r * 0.90, far * 0.72], [r * 0.62, far * 0.86], [0, far * 0.86]], Kit.HERE, m.paint, 0.01, 32)
	k.tint = Color.WHITE
	for y: float in [0.335, 0.355]: k.lathe([[r * 1.0, far * y], [r * 1.09, far * y], [r * 1.09, far * (y + 0.010)], [r * 1.0, far * (y + 0.010)]], Kit.HERE, m.gilt, 0.003, 32)
	k.box(Vector3(r * 0.36, far * 0.30, r * 0.20), Vector3(0, far * 0.19, r * 1.18), m.gilt, 0.01)
	k.lathe([[r * 0.45, far * 0.84], [r * 0.34, far * 0.92], [0.004, far]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.4)), Vector3.ZERO), m.gilt, 0.0, 16)
	k.frame = save


static func domino(k: Kit, m: Dictionary, at: Transform3D, size: Vector3, a: int, b: int) -> void:
	var save := k.frame
	k.frame = save * at
	k.tint = Color(0.13, 0.11, 0.11)
	k.box(size, Vector3(0, size.y * 0.5, 0), m.paint, size.y * 0.15)
	k.tint = Color(0.90, 0.84, 0.70)
	k.box(Vector3(0.010, 0.004, size.z * 0.8), Vector3(0, size.y, 0), m.paint, 0.0)
	var dots := [[], [0], [1, 2], [0, 1, 2], [1, 2, 3, 4], [0, 1, 2, 3, 4], [1, 2, 3, 4, 5, 6]]
	var spots := [Vector2(0, 0), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, 0), Vector2(1, 0)]
	for half in 2:
		for d: int in dots[[a, b][half]]:
			var q: Vector2 = spots[d]
			k.lathe([[0.034, 0.0], [0.034, 0.003], [0, 0.002]], Vector3((half - 0.5) * size.x * 0.5 + q.x * size.x * 0.13, size.y, q.y * size.z * 0.27), m.paint, 0.0, 12)
	k.tint = Color.WHITE
	k.frame = save


## An old clothes-peg that lies across two cords: two jaws, the wire that holds them together, and teeth. Its upper side is y = 0.
static func peg(k: Kit, m: Dictionary, size: Vector3, c: Color, loose := false) -> void:
	var hz := size.z * 0.5
	var y := size.y * 0.5
	var turn := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	var face := Transform3D(turn, Vector3(0, -y, 0))
	# Saw the grip across the grain. The cut under the wire is shallower
	# than its diameter, so the spring sits proud of the worn timber.
	var edge := [Vector2(-hz, 0.042), Vector2(-hz + 0.009, 0.076), Vector2(-hz + 0.046, y)]
	for i in 4:
		var z := -0.679 + i * 0.064
		edge.append_array([Vector2(z - 0.018, y), Vector2(z - 0.007, y - 0.011),
			Vector2(z + 0.007, y - 0.011), Vector2(z + 0.018, y)])
	edge.append_array([Vector2(0.174, y), Vector2(0.186, y - 0.008), Vector2(0.208, y - 0.008),
		Vector2(0.22, y), Vector2(0.704, y), Vector2(hz - 0.018, 0.079), Vector2(hz, 0.025),
		Vector2(0.758, 0.010), Vector2(0.694, 0.006), Vector2(0.592, 0.008)])
	# The cord is 96 mm across, including the lay of the three strands.
	# Leave the mouth and the heel thicker than the bottom of the seat.
	for z: float in [0.535, 0.043, -0.535]:
		var r := 0.062 if z == 0.043 else 0.051
		for i in 7:
			var a := 0.22 + (PI - 0.44) * i / 6.0
			edge.append(Vector2(z + cos(a) * r, sin(a) * r + 0.003))
		if z > 0.5: edge.append_array([Vector2(0.44, 0.010), Vector2(0.143, 0.010)])
		elif z > 0.0: edge.append_array([Vector2(-0.055, 0.012), Vector2(-0.445, 0.016)])
	edge.append(Vector2(-0.641, 0.027))
	for sign_y: float in [1.0, -1.0]:
		var line := []
		for p: Vector2 in edge: line.append(Vector2(p.x, sign_y * p.y))
		k.tint = c if sign_y > 0 else c.darkened(0.09)
		k.extrude(line, size.x, face, m.wood, 0.005, true)
		k.tint = c.darkened(0.43)
		for i in 4:
			var z := -0.679 + i * 0.064
			k.box(Vector3(size.x - 0.009, 0.002, 0.014), Vector3(0, -y + sign_y * (y - 0.011), z), m.wood, 0.0)
	# One piece of wire. The extra half turn lets it hook the opposite jaw.
	var x := size.x * 0.5 + 0.013
	var wire := [Vector3(0.044, -size.y - 0.004, 0.197), Vector3(-x + 0.022, -size.y - 0.004, 0.197),
		Vector3(-x + 0.006, -size.y + 0.001, 0.192), Vector3(-x, -size.y + 0.010, 0.178),
		Vector3(-x, -y - 0.048, 0.079)]
	for i in 91:
		var a := PI + TAU * i / 12.0
		wire.append(Vector3(lerpf(-x, x, i / 90.0), -y + cos(a) * 0.048, 0.043 + sin(a) * 0.048))
	for i in range(4, -1, -1):
		var end: Vector3 = wire[i]
		wire.append(Vector3(-end.x, -size.y - end.y, end.z))
	k.tint = Color(0.63, 0.62, 0.65) if not loose else Color(0.48, 0.31, 0.21)
	k.tube(wire, 0.013, Kit.HERE, m.gilt, false, 1, 8)
	# Faded red paint survives in the cuts of the three unreliable pegs.
	if loose:
		k.tint = Color(0.55, 0.145, 0.072)
		for z: float in [-0.38, -0.34]:
			k.box(Vector3(size.x - 0.009, 0.002, 0.019), Vector3(0, 0.0001, z), m.wood, 0.0)
		k.tint = Color(0.16, 0.09, 0.043)
		k.tube([Vector3(0.05, 0, 0.71), Vector3(0.052, 0, 0.61), Vector3(0.035, 0, 0.56),
			Vector3(0.039, 0, 0.42)], [0.008, 0.005, 0.003, 0.0008], Kit.HERE, m.wood, false, 0, 5)
	k.tint = Color.WHITE


## A tomato to stick pins into: velvet, pulled in by eight threads, with a cap of green felt. pearls: the colours of the heads. All pins are in its sides, its top belongs to the paws.
static func pincushion(k: Kit, m: Dictionary, r: float, high: float, leaf: Color, pearls: Array) -> void:
	var skin := func(a: float, b: float) -> Vector3:          # a: round it, b: 0 above, PI below
		var out := pow(maxf(sin(b), 0.0), 0.62)
		var thread := pow(absf(cos(a * 4.0)), 14.0) * smoothstep(0.15, 0.7, out)
		var far := r * out * (1.0 - 0.10 * thread)
		var up := signf(cos(b)) * pow(absf(cos(b)), 0.62)
		return Vector3(cos(a) * far, high * (0.5 + 0.5 * up) - 0.035 * high * thread * up - (0.030 * exp(-far * far / 0.004) if up > 0.0 else 0.0), sin(a) * far)
	# The lower half sees the dark book. Interpolate the colour across
	# one continuous piece of velvet, including the normals at its waist.
	var base := (k._bufs[m.velvet] as Kit.Buf).v.size() if k._bufs.has(m.velvet) else 0
	k.sheet(96, 42, func(u: float, v: float) -> Vector3: return skin.call(-u * TAU, v * PI),
		Kit.HERE, m.velvet, Vector2(r * TAU, high * 2.0))
	var fabric: Kit.Buf = k._bufs[m.velvet]
	var local := k.frame.affine_inverse()
	for i in range(base, fabric.v.size()):
		var p := local * fabric.v[i]
		var light := smoothstep(0.0, 0.73, p.y / high)
		var groove := pow(absf(cos(atan2(p.z, p.x) * 4.0)), 10.0) * smoothstep(0.06, 0.25, Vector2(p.x, p.z).length())
		var c := Color(0.25, 0.20, 0.20).lerp(Color(0.90, 0.84, 0.84), light)
		fabric.c[i] = c.darkened(0.23 * groove)
	# The cords lie inside the eight grooves. Bury their ends under
	# the felt cap at the top and tuck them into the velvet below.
	for i in 8:
		var a := i * TAU / 8.0
		var line := []
		for j in 33:
			var b := PI * (0.01 + 0.95 * j / 32.0)
			var point: Vector3 = skin.call(a, b)
			var normal := Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b))
			var lift := smoothstep(0.035, 0.19, b) * smoothstep(0.17, 0.40, PI - b)
			line.append(point + normal * lerpf(-0.012, 0.003, lift))
		k.tint = Color(0.65, 0.50, 0.19) if i % 2 == 0 else Color(0.54, 0.39, 0.14)
		k.tube(line, 0.0065, Kit.HERE, m.cotton, false, 0, 7)
	# The cap follows the same stuffed lobes as the cord.
	k.tint = leaf
	var cap := func(u: float, v: float) -> Vector3:
		var a := -u * TAU
		var far := v * (0.085 + 0.215 * pow(absf(cos(a * 3.0)), 1.6))
		var b := asin(pow(minf(1.0, far / r), 1.0 / 0.62))
		var point: Vector3 = skin.call(a, b)
		return point + Vector3.UP * (0.009 + 0.005 * v * v)
	k.sheet(72, 8, cap, Kit.HERE, m.cotton, Vector2(0.6, 0.6), 0.006)
	k.tint = leaf.lightened(0.43)
	for i in 6:
		for j in 5:
			var u := i / 6.0
			var v := 0.215 + 0.14 * j
			var p: Vector3 = cap.call(u, v)
			var q: Vector3 = cap.call(u, v + 0.095)
			var lift := Vector3.UP * 0.004
			k.tube([p - lift, p.lerp(q, 0.20) + lift, p.lerp(q, 0.80) + lift, q - lift],
				0.003, Kit.HERE, m.cotton, false, 0, 6)
	k.tint = leaf.lightened(0.18)
	k.sphere(Vector3(0.043, 0.022, 0.043), Vector3(0, high - 0.012, 0), m.cotton, 18)
	for i in 6:
		var a := 0.35 + i * 0.86 + 0.25 * sin(i * 2.3)
		var in_: Vector3 = skin.call(a, 1.05 + 0.35 * sin(i * 1.7))
		var way := Vector3(cos(a + 0.25 * sin(i * 3.1)), 0.42 + 0.30 * cos(i * 1.9), sin(a + 0.25 * sin(i * 3.1))).normalized()
		var long := 0.20 + 0.07 * sin(i * 2.7)
		k.tint = Color.WHITE
		k.tube([in_ - way * 0.06, in_ + way * long], 0.007, Kit.HERE, m.gilt, false, 0, 8)
		k.tube([in_ + way * (long - 0.049), in_ + way * (long - 0.041), in_ + way * (long - 0.026)],
			[0.008, 0.015, 0.017], Kit.HERE, m.gilt, false, 0, 12)
		k.tint = pearls[i % pearls.size()]
		k.sphere(0.036, in_ + way * long, m.paint, 16)
	k.tint = Color.WHITE

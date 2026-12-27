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
		var high := Letters.fit(words, size.x * 0.36, size.y * 0.34)
		Letters.write(k, words, high, m.gilt, func(p: Vector2) -> Vector3: return Vector3(p.x, hy + p.y, out.call(hy + p.y) + 0.001))
	if o.has("lines"):          # it stands: x is up, y goes to the left
		var i := 0
		for words: String in o.lines:
			var high := Letters.fit(words, size.y * 0.80, 0.15)
			var x := [0.29, 0.11, -0.29][i] * size.x as float
			Letters.write(k, words, high, m.gilt, func(p: Vector2) -> Vector3: return Vector3(x + p.y, hy - p.x, out.call(hy - p.x) + 0.001))
			i += 1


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
	var long_side := func(u: float, v: float) -> Vector3: return Vector3(lerpf(x, -x, u), b + t * (1.0 - v), front + 0.05 * sin(v * PI) - wave.call(v) + 0.012 * sin(u * 5.0 + size.z * 9.0) * sin(v * PI))
	k.sheet(6, rows, long_side, Kit.HERE, m.leaves, Vector2(2.0 * x, t))
	for s: float in [-1.0, 1.0]:
		var short_side := func(u: float, v: float) -> Vector3: return Vector3(s * (x + wave.call(v)), b + t * (1.0 - v), lerpf(back, front, u) if s > 0.0 else lerpf(front, back, u))
		k.sheet(3, rows, short_side, Kit.HERE, m.leaves, Vector2(back - front, t))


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
	if o.has("words"):
		var words := String(o.words)
		var high := Letters.fit(words, r * 1.9, y * 0.30)
		for side: float in [0.0, PI]:
			Letters.write(k, words, high, m.gilt, func(p: Vector2) -> Vector3:
				var a := p.x / r + side
				return Vector3(sin(a) * (r + 0.004), y * 0.5 + p.y, cos(a) * (r + 0.004)))
	k.frame = save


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
		p.append([r * (0.80 + 0.05 * sin(v * PI)) + (0.010 if i % 2 == 1 else 0.0), f + v * (h - 2.0 * f)])
	k.lathe(p, Kit.HERE, m.cotton, 0.0, 36)
	k.tint = Color.WHITE
	k.frame = save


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


## Thirty centimetres, sixteen times as long. Along x, from the middle.
static func ruler(k: Kit, m: Dictionary, at: Transform3D, size: Vector3) -> void:
	var save := k.frame
	k.frame = save * at
	k.tint = Color(0.88, 0.70, 0.46)
	k.box(size, Vector3(0, size.y * 0.5, 0), m.wood, 0.018)
	k.tint = Color.WHITE
	k.box(Vector3(size.x, size.y * 0.35, 0.014), Vector3(0, size.y * 0.55, size.z * 0.5), m.gilt, 0.002)
	k.tint = Color(0.10, 0.08, 0.07)
	var cm := size.x / 30.0
	for i in 60:
		var long := 0.13 if i % 10 == 0 else (0.095 if i % 2 == 0 else 0.055)
		k.box(Vector3(0.007, 0.003, long), Vector3(-size.x * 0.5 + (i * 0.5 + 0.25) * cm, size.y + 0.0005, size.z * 0.5 - 0.02 - long * 0.5), m.paint, 0.0)
	for i in range(1, 30):
		var x := -size.x * 0.5 + (i + 0.25) * cm
		Letters.write(k, str(i), 0.075, m.paint, func(p: Vector2) -> Vector3: return Vector3(x + p.x, size.y, size.z * 0.5 - 0.20 - p.y))
	k.tint = Color.WHITE
	k.frame = save


## From its rubber end to its point.
static func pencil(k: Kit, m: Dictionary, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var save := k.frame
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	k.frame = save * Transform3D(Basis(side, along, side.cross(along)), a)
	var far := a.distance_to(b)
	var tip := r * 5.0
	k.tint = Color(0.86, 0.46, 0.42)
	k.lathe([[0, 0], [r * 0.70, 0], [r * 0.84, r * 0.25], [r * 0.84, r * 1.2]], Kit.HERE, m.paint, 0.01, 24)
	k.tint = Color.WHITE
	k.lathe([[r * 0.86, r * 0.9], [r * 0.95, r * 0.95], [r * 0.95, r * 1.5], [r * 0.88, r * 1.6], [r * 0.95, r * 1.7], [r * 0.95, r * 2.6], [r * 0.5, r * 2.65]], Kit.HERE, m.gilt, 0.004, 24)
	k.tint = c
	var six := []
	for i in 6: six.append(Vector2.from_angle(i * TAU / 6.0) * r)
	var body := far - tip - r * 2.4
	k.extrude(six, body, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, r * 2.4 + body * 0.5, 0)), m.paint, r * 0.10)
	k.tint = Color(1.0, 0.86, 0.66)
	k.lathe([[r * 0.97, far - tip - 0.01], [r * 0.26, far - tip * 0.27]], Kit.HERE, m.wood, 0.0, 24)
	k.tint = Color(0.12, 0.12, 0.13)
	k.lathe([[r * 0.26, far - tip * 0.27], [r * 0.03, far]], Kit.HERE, m.paint, 0.0, 16)
	k.tint = Color.WHITE
	k.frame = save


## A square sleeve that lies flat, and a black record that has slipped out of it towards +x.
static func sleeve(k: Kit, m: Dictionary, at: Transform3D, wide: float, thick: float, c: Color) -> void:
	var save := k.frame
	k.frame = save * at
	var h := wide * 0.5
	k.tint = c
	k.box(Vector3(wide, thick, wide), Vector3(0, thick * 0.5, 0), m.paper, 0.012)
	k.tint = Color(0.92, 0.84, 0.66)
	k.lathe([[0, thick - 0.004], [h * 0.62, thick - 0.004], [h * 0.62, thick + 0.003], [0, thick + 0.003]], Kit.HERE, m.paper, 0.0, 64)
	k.tint = Color(0.60, 0.16, 0.12)
	k.lathe([[h * 0.66, thick - 0.004], [h * 0.70, thick - 0.004], [h * 0.70, thick + 0.003], [h * 0.66, thick + 0.003]], Kit.HERE, m.paper, 0.0, 64)
	k.tint = Color.WHITE
	for row: Array in [["LULLABIES", 0.20, 0.17], ["FOR", 0.0, 0.10], ["WET FOOD", -0.20, 0.17]]:
		Letters.write(k, row[0], row[2], m.gilt, func(p: Vector2) -> Vector3: return Vector3(p.x, thick + 0.003, -(p.y + float(row[1]))))
	var r := wide * 0.485
	k.tint = Color(0.055, 0.052, 0.055)
	var disc := [[r * 0.36, thick * 0.40], [r, thick * 0.40], [r + 0.008, thick * 0.5], [r, thick * 0.60]]
	for i in 44: disc.append([r * (0.985 - 0.62 * i / 44.0), thick * 0.60 - (0.004 if i % 2 == 0 else 0.0)])
	k.lathe(disc, Vector3(wide * 0.15, 0, wide * 0.04), m.paint, 0.0, 96)
	k.tint = Color.WHITE
	k.frame = save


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
static func draught(k: Kit, m: Dictionary, at: Vector3, r: float, h: float, c: Color) -> void:
	k.tint = c
	k.lathe([[0, 0], [r * 0.93, 0], [r, h * 0.2], [r, h * 0.8], [r * 0.93, h], [r * 0.80, h], [r * 0.76, h * 0.88], [r * 0.5, h * 0.88], [r * 0.46, h], [0, h]], at, m.wood, 0.004, 40)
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
static func peg(k: Kit, m: Dictionary, size: Vector3, c: Color) -> void:
	var hz := size.z * 0.5
	var y := size.y * 0.5
	var turn := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)          # drawn from the side: x of the outline runs along the peg
	k.tint = c
	for s: float in [1.0, -1.0]:
		var line := []
		for q: Array in [[-1.0, 0.30], [-0.98, 0.94], [-0.90, 1.0], [0.92, 1.0], [0.99, 0.90], [1.0, 0.10], [0.80, 0.05], [0.755, 0.25], [0.69, 0.32], [0.625, 0.25], [0.58, 0.05], [0.20, 0.05], [0.13, 0.22], [-0.02, 0.24], [-0.10, 0.07], [-0.58, 0.16], [-0.625, 0.30], [-0.69, 0.36], [-0.755, 0.30], [-0.80, 0.20]]:
			line.append(Vector2(q[0] * hz, q[1] * y * s))
		k.extrude(line, size.x, Transform3D(turn, Vector3(0, -y, 0)), m.wood, 0.012)
	k.tint = Color(0.80, 0.80, 0.82)
	var coil := []
	for i in 41:
		var a := TAU * i / 8.0
		coil.append(Vector3(-size.x * 0.46 + size.x * 0.92 * i / 40.0, -y + cos(a) * 0.048, 0.055 * hz + sin(a) * 0.048))
	k.tube(coil, 0.013, Kit.HERE, m.gilt, false, 1, 6)
	for s: float in [-1.0, 1.0]:
		var x := s * size.x * 0.46
		k.tube([Vector3(x, -y, 0.055 * hz), Vector3(x * 1.13, -y * 0.45, 0.16 * hz), Vector3(x * 1.13, 0.004, 0.22 * hz), Vector3(x * 0.4, 0.006, 0.23 * hz)], 0.011, Kit.HERE, m.gilt, true, 1, 6)
	k.tint = Color.WHITE


## A tomato to stick pins into: velvet, pulled in by eight threads, with a cap of green felt. pearls: the colours of the heads. All pins are in its sides, its top belongs to the paws.
static func pincushion(k: Kit, m: Dictionary, r: float, high: float, leaf: Color, pearls: Array) -> void:
	var skin := func(a: float, b: float) -> Vector3:          # a: round it, b: 0 above, PI below
		var out := pow(maxf(sin(b), 0.0), 0.62)
		var thread := pow(absf(cos(a * 4.0)), 14.0) * smoothstep(0.15, 0.7, out)
		var far := r * out * (1.0 - 0.10 * thread)
		var up := signf(cos(b)) * pow(absf(cos(b)), 0.62)
		return Vector3(cos(a) * far, high * (0.5 + 0.5 * up) - 0.035 * high * thread * signf(up) - (0.030 * exp(-far * far / 0.004) if up > 0.0 else 0.0), sin(a) * far)
	k.tint = Color.WHITE
	k.sheet(96, 36, func(u: float, v: float) -> Vector3: return skin.call(-u * TAU, v * PI), Kit.HERE, m.velvet, Vector2(r * TAU, high * 2.0))
	k.tint = leaf
	k.sheet(72, 6, func(u: float, v: float) -> Vector3:
		var a := -u * TAU
		var far := v * (0.085 + 0.215 * pow(absf(cos(a * 3.0)), 1.6))
		return Vector3(cos(a) * far, high + 0.007 - 0.030 * exp(-far * far / 0.004) - 0.10 * far * far, sin(a) * far), Kit.HERE, m.cotton, Vector2(0.6, 0.6), 0.006)
	for i in 6:
		var a := 0.35 + i * 0.86 + 0.25 * sin(i * 2.3)
		var in_: Vector3 = skin.call(a, 1.05 + 0.35 * sin(i * 1.7))
		var way := Vector3(cos(a + 0.25 * sin(i * 3.1)), 0.42 + 0.30 * cos(i * 1.9), sin(a + 0.25 * sin(i * 3.1))).normalized()
		var long := 0.20 + 0.07 * sin(i * 2.7)
		k.tint = Color.WHITE
		k.tube([in_ - way * 0.06, in_ + way * long], 0.007, Kit.HERE, m.gilt, false, 0, 8)
		k.tint = pearls[i % pearls.size()]
		k.sphere(0.036, in_ + way * long, m.paint, 16)
	k.tint = Color.WHITE

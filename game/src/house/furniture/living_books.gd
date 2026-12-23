class_name LivingBooks
extends RefCounted
## The tall bookcase, full of books that nobody has sorted, with gaps where a cat fits. `at`: floor at the wall, below the middle, the front looks towards -z.
## LivingBooks.book() builds one book and can be used for books that never move. shelf_y(level) is the height of a shelf, for the things that stand there.

const WIDE := 1.02
const DEEP := 0.30
const BOARD := 0.022
const LEVELS: Array[float] = [0.36, 0.32, 0.30, 0.30, 0.29, 0.28, 0.28]           ## free heights from the bottom to the top
const FOOT := 0.085
## What stands on a shelf from the left to the right. row: books side by side, lean: they tip against their neighbour, pile: lying books, free: a place for a cat or for things
const PLAN := [
	[["row", 0.30, "tall"], ["free", 0.37], ["row", 0.29, "tall"]],
	[["row", 0.42, ""], ["lean", 0.11, ""], ["free", 0.17], ["row", 0.26, ""]],
	[["free", 0.36], ["row", 0.60, ""]],
	[["row", 0.33, ""], ["pile", 0.25, ""], ["row", 0.38, ""]],
	[["row", 0.50, "small"], ["lean", 0.10, "small"], ["free", 0.36]],
	[["free", 0.20], ["row", 0.52, ""], ["pile", 0.24, ""]],
	[["row", 0.70, ""], ["lean", 0.09, ""], ["free", 0.16]],
]
const INKS: Array[Color] = [Color(0.40, 0.12, 0.10), Color(0.13, 0.20, 0.30), Color(0.16, 0.26, 0.19), Color(0.66, 0.55, 0.34), Color(0.82, 0.77, 0.66), Color(0.24, 0.17, 0.13), Color(0.09, 0.09, 0.10),
	Color(0.55, 0.28, 0.13), Color(0.28, 0.36, 0.40), Color(0.74, 0.68, 0.58), Color(0.36, 0.20, 0.27), Color(0.60, 0.17, 0.12), Color(0.78, 0.62, 0.24), Color(0.20, 0.34, 0.36), Color(0.88, 0.86, 0.80)]

static var _mat: ShaderMaterial
static var _count := 0
static var piles := {}                    ## height of a shelf -> top of the lying books on it


static func shelf_y(level: int) -> float:
	var y := FOOT
	for i in level: y += LEVELS[i] + BOARD
	return y


static func height() -> float:
	return shelf_y(LEVELS.size()) + BOARD


static func bookcase(root: Node3D, at: Transform3D) -> void:
	var k := LivingKit.start("Bookcase")
	k.frame = at
	var wood := Mats.of("oak", Color(0.66, 0.56, 0.48))
	var h := height()
	var gi := Mats.color("oak", Color(0.66, 0.56, 0.48))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(BOARD, h, DEEP), Vector3(s * (WIDE - BOARD) * 0.5, h * 0.5, -DEEP * 0.5), wood, 0.0025)
		Kit.solid(root, Vector3(BOARD, h, DEEP), at * Kit.put(s * (WIDE - BOARD) * 0.5, h * 0.5, -DEEP * 0.5), &"wood", gi)
	k.box(Vector3(WIDE - BOARD * 2.0, h - FOOT, 0.007), Vector3(0, (h + FOOT) * 0.5, -0.006), wood, 0.0)
	k.box(Vector3(WIDE - BOARD * 2.0, FOOT - BOARD, 0.018), Vector3(0, (FOOT - BOARD) * 0.5, -DEEP + 0.030), wood)
	var inner := WIDE - BOARD * 2.0
	for i in LEVELS.size() + 1:
		var y := shelf_y(i) - BOARD * 0.5 if i < LEVELS.size() else h - BOARD * 0.5
		k.sheet(8, 1, func(u: float, v: float) -> Vector3: return Vector3((0.5 - u) * inner, y + BOARD * 0.5 - 0.0032 * sin(PI * u), -DEEP + 0.004 + (1.0 - v) * (DEEP - 0.012)), Kit.HERE, wood, Vector2(inner, DEEP), BOARD)      # shelves bend a little under the weight
		Kit.solid(root, Vector3(inner, BOARD, DEEP - 0.01), at * Kit.put(0, y, -DEEP * 0.5), &"wood", gi)
	# cornice
	var top := [Vector3(-WIDE * 0.5, h - 0.004, 0), Vector3(-WIDE * 0.5, h - 0.004, -DEEP), Vector3(WIDE * 0.5, h - 0.004, -DEEP), Vector3(WIDE * 0.5, h - 0.004, 0)]
	k.trim([[0.0, 0.0], [0.006, 0.002], [0.010, 0.012], [0.024, 0.026], [0.030, 0.030], [0.030, 0.038], [0.0, 0.038]], top, Vector3.UP, wood)
	k.box(Vector3(WIDE + 0.05, 0.010, DEEP + 0.025), Vector3(0, h + 0.030, -DEEP * 0.5 - 0.012), wood, 0.001)
	Kit.solid(root, Vector3(WIDE + 0.05, 0.035, DEEP + 0.025), at * Kit.put(0, h + 0.0175, -DEEP * 0.5 - 0.012), &"wood")
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in PLAN.size():
		var x := -inner * 0.5 + 0.003
		for part: Array in PLAN[i]:
			var w: float = part[1]
			if part[0] != "free": _fill(root, k, rng, at, part, x, shelf_y(i), LEVELS[i])
			x += w
	k.place(root)


static func _fill(root: Node3D, k: Kit, rng: RandomNumberGenerator, at: Transform3D, part: Array, x0: float, y: float, free: float) -> void:
	var w: float = part[1]
	var tall := 0.0
	var front := -DEEP + 0.028
	if part[0] == "pile":
		var yy := y
		for n in rng.randi_range(4, 6):
			var s := Vector3(rng.randf_range(0.018, 0.044), rng.randf_range(0.20, 0.235), rng.randf_range(0.145, 0.175))
			if yy + s.x > y + free - 0.05: break
			book(k, Kit.put(x0 + w * 0.5 + rng.randf_range(-0.008, 0.008), yy + s.x * 0.5, front + rng.randf_range(0.0, 0.02), rng.randf_range(-7, 7)) * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(s.y * 0.5, 0, 0)), s, INKS[rng.randi() % INKS.size()], rng.randf() < 0.75)
			yy += s.x + 0.0005
		piles[y] = yy
		Kit.solid(root, Vector3(0.22, yy - y, 0.16), at * Kit.put(x0 + w * 0.5, (yy + y) * 0.5, front + 0.09), &"paper", Color(0.35, 0.27, 0.22))
		return
	var x := x0
	var series := 0
	var s := Vector3.ZERO
	var color := Color.WHITE
	var hard := true
	var lean := 0.0
	while x < x0 + w - 0.008:
		if series == 0:
			series = 1 if rng.randf() < 0.62 else rng.randi_range(3, 7)       # some belong together
			color = INKS[rng.randi() % INKS.size()]
			hard = rng.randf() < 0.62
			match part[2]:
				"tall": s = Vector3(rng.randf_range(0.022, 0.048), rng.randf_range(0.27, 0.325), rng.randf_range(0.20, 0.235))
				"small": s = Vector3(rng.randf_range(0.012, 0.030), rng.randf_range(0.172, 0.205), rng.randf_range(0.108, 0.13))
				_: s = Vector3(rng.randf_range(0.014, 0.042), rng.randf_range(0.19, 0.262), rng.randf_range(0.13, 0.18))
			s.y = minf(s.y, free - 0.022)
		series -= 1
		var t := s.x * (rng.randf_range(0.8, 1.25) if series > 0 else 1.0)
		if x + t > x0 + w: t = maxf(x0 + w - x, 0.010)
		var c := color.lerp(Color.WHITE * color.v, 0.06 * rng.randf())
		c = Color(c.r * rng.randf_range(0.9, 1.1), c.g * rng.randf_range(0.9, 1.1), c.b * rng.randf_range(0.9, 1.1))
		var z := front + rng.randf_range(-0.004, 0.010) + (0.03 if part[2] == "small" else 0.0)
		if part[0] == "lean":
			lean = 13.0 + (x - x0) * 60.0
			book(k, Kit.put(x + t * 0.5 + 0.02, y + 0.001 + sin(deg_to_rad(lean)) * t * 0.5, z, 0, 0, lean), Vector3(t, s.y, s.z), c, hard)
			x += t / cos(deg_to_rad(lean)) + 0.001
		else:
			book(k, Kit.put(x + t * 0.5, y, z, rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.35, 0.35)), Vector3(t, s.y, s.z), c, hard)
			x += t + rng.randf_range(0.0002, 0.0012)
		tall = maxf(tall, s.y)
	Kit.solid(root, Vector3(w - 0.004, tall * 0.94, 0.16), at * Kit.put(x0 + w * 0.5, y + tall * 0.47, front + 0.085), &"paper", Color(0.35, 0.27, 0.22))


## A book that stands on `at` with its back towards -z: middle of the lower end of its back. size: thickness, height, depth.
static func book(k: Kit, at: Transform3D, size: Vector3, color: Color, hard := true) -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/house/living_book.gdshader")
		var t := TexBaker.get_set(&"linen")
		_mat.set_shader_parameter("tex_col", t.albedo)
		_mat.set_shader_parameter("tex_relief", t.relief)
	_count += 1
	var t := size.x
	var h := size.y
	var d := size.z
	var over := 0.003 if hard else 0.0
	var thick := 0.0022 if hard else 0.0005
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var tg := PackedVector4Array()
	var uv := PackedVector2Array()
	var tri := PackedVector3Array()
	var xf := k.frame * at
	var tx := (xf.basis * Vector3(-1, 0, 0)).normalized()
	var known: bool = k is LivingKit and (k as LivingKit).known
	# the round back, seen from the front from the left (+x) to the right
	var bulge := minf(t * 0.16, 0.005) if hard else 0.0004
	for i in 0 if known else 6:
		var f := i / 5.0
		var a := (f - 0.5) * 2.0
		for e in 2:
			v.append(Vector3(-a * t * 0.5, h if e == 0 else 0.0, -bulge * (1.0 - a * a)))
			n.append(Vector3(-a * bulge * 4.0 / t, 0, -1).normalized())
			uv.append(Vector2(_count + 0.01 + 0.98 * f, h / t * e))
			tg.append(Vector4(tx.x, tx.y, tx.z, 1.0))
	for i in 0 if known else 5: tri.append_array([Vector3(i * 2, i * 2 + 2, i * 2 + 3), Vector3(i * 2, i * 2 + 3, i * 2 + 1)])
	k.tint = color
	_raw(k, xf, v, n, tg, uv, tri, Vector2(h / t, 1.0 if hard else 0.0))
	# boards. Their colour is the one of the back
	var cover := Mats.of("linen") if hard else Mats.of("paper")
	k.tint = color * (1.18 if hard else 1.02)
	k.tint.a = 1.0
	for s: float in [-1.0, 1.0]: k.box(Vector3(thick, h, d), at * Kit.put(s * (t - thick) * 0.5, h * 0.5, d * 0.5 - 0.0002), cover, 0.0)
	k.tint = Color(0.97, 0.92, 0.80)
	k.box(Vector3(t - thick * 2.0, h - over * 2.0, d - over - 0.001), at * Kit.put(0, h * 0.5, d * 0.5 - over * 0.5), Mats.of("paper"), 0.0)
	k.tint = Color.WHITE


## Kit has one UV only. Height over width (up to 32) and the kind of binding are the same for all points of a back, so they travel in the alpha of its colour.
static func _raw(k: Kit, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, t: PackedVector4Array, uv: PackedVector2Array, tri: PackedVector3Array, more: Vector2) -> void:
	k.tint.a = clampf(more.x / 64.0, 0.0, 0.499) + 0.5 * more.y
	k.raw(_mat, xf, v, n, t, uv, tri)
	k.tint.a = 1.0

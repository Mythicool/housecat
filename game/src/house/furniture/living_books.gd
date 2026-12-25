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

## The first 96 rows are titles, then 32 surnames. Draw the same pen
## alphabet as the illustrated kitchen labels. One small, mipmapped mask
## serves every spine, including loose books, without a viewport or font.
const IMPRINTS := [
	"AFTER THE FROST", "THE RED ROOK", "BIRDS IN WINTER", "A SILENT ROOM", "ROAD TO FINCH", "SHORE NOTES", "THE OLD HOUSE", "RIVER STONES",
	"THE WOODLOT", "A WIDER SKY", "LAKE AT DUSK", "POCKET ATLAS", "GLASS GARDENS", "FOLK TALES", "THE LOST HAT", "PAPER BOATS",
	"ABOVE THE ELM", "HIDDEN PATHS", "WILD THYME", "THE LAST TRAM", "THE BACK STEP", "NEW MOON", "LITTLE MUSEUMS", "USING COLOUR",
	"THE ICE FERRY", "SEA MAPS", "THE OAK DOOR", "WAX AND WICK", "LINE AND WASH", "WINTER BREAD", "LEMON PEEL", "THREE SWANS",
	"THE NIGHT BUS", "SHADOW PLAY", "IN THE REEDS", "BROWN PAPER", "ROOM FOR TWO", "THE GREEN KEY", "SILVER RAIN", "A TIDAL YEAR",
	"EARLY FLOWERS", "A BRASS BELL", "LIGHT ON SNOW", "SUNDAY ROASTS", "LATE HARVEST", "CITY TREES", "FERN AND MOSS", "A QUIET TRAIL",
	"FIRST LIGHT", "RAILS TO ROME", "PINE BARRENS", "THE SMALL HOURS", "A BLUE HOUSE", "CLOUD COVER", "THE MOON DIAL", "HARBOUR LIGHTS",
	"A WARM HEARTH", "THE LOFT ROOM", "THE FIFTH CAT", "A LITTLE SALT", "PATCHWORK", "OPEN WINDOWS", "THE SPARE KEY", "TWELVE DOORS",
	"ORCHARD NOTES", "A FINE THREAD", "GARDEN PLANS", "NEXT TO HOME", "THE SNOW LINE", "AN EMPTY NEST", "NORTH OF HERE", "FIELD GUIDES",
	"A LONG WAY IN", "MOUNTAIN AIR", "THE FAR BANK", "LATE LETTERS", "NURSERY TALES", "ALL THE STARS", "THE WATCHMAKER", "FOG AT NOON",
	"GREEN HILLS", "THE RIVER PATH", "SONGS OF JUNE", "CLOTH AND DYE", "KITCHEN HERBS", "SMALL MIRACLES", "FINDING HOME", "SALTS AND OILS",
	"SOFT FOOTFALLS", "SEVEN CLOCKS", "THE SUN ROOM", "HIGH MEADOWS", "NOTES ON WOOD", "FLIGHT OF OWLS", "THE LOST HOUR", "THE FAR LIGHT",
	"WREN", "DALE", "HAYWARD", "AMES", "REID", "GREY", "LANE", "HALE",
	"LEE", "ASH", "PARK", "COVE", "AMBER", "LIU", "GLENN", "ROSS",
	"WEST", "STONE", "MILLS", "FOX", "FINCH", "VOSS", "HUME", "FORD",
	"WYNN", "REED", "HOLT", "ALGAR", "GREEN", "BLAIR", "MOSS", "KIM",
]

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
	# Leave room behind the panel for the wall skirting on the lowest shelf.
	k.box(Vector3(WIDE - BOARD * 2.0, h - FOOT, 0.007), Vector3(0, (h + FOOT) * 0.5, -0.015), wood, 0.0)
	k.box(Vector3(WIDE - BOARD * 2.0, FOOT - BOARD, 0.018), Vector3(0, (FOOT - BOARD) * 0.5, -DEEP + 0.030), wood)
	var inner := WIDE - BOARD * 2.0
	for i in LEVELS.size() + 1:
		var y := shelf_y(i) - BOARD * 0.5 if i < LEVELS.size() else h - BOARD * 0.5
		k.sheet(8, 1, func(u: float, v: float) -> Vector3: return Vector3((0.5 - u) * inner, y + BOARD * 0.5 - 0.0032 * sin(PI * u), -DEEP + 0.004 + (1.0 - v) * (DEEP - 0.012)), Kit.HERE, wood, Vector2(inner, DEEP), BOARD)      # shelves bend a little under the weight
		Kit.solid(root, Vector3(inner, BOARD, DEEP - 0.01), at * Kit.put(0, y, -DEEP * 0.5), &"wood", gi)
		if not k.known: _lipping(k, inner, y, wood)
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


## A strip of solid oak over the cut edge follows the bend of its shelf.
static func _lipping(k: LivingKit, inner: float, y: float, wood: Material) -> void:
	var edge := []
	for i in 9:
		var u := i / 8.0
		edge.append(Vector3((0.5 - u) * inner, y - 0.0032 * sin(PI * u), -DEEP + 0.004))
	k.quiet = true
	k.tint = Color(0.93, 0.89, 0.85)
	k.trim([[-0.0003, -0.010], [0.002, -0.009], [0.003, -0.007], [0.001, -0.005],
		[0.001, 0.006], [0.0026, 0.008], [0.0016, 0.010], [-0.0003, 0.0105]], edge, Vector3.UP, wood, false, 0)
	k.tint = Color.WHITE
	k.quiet = false


## The same curve as the oak board, sampled at a book's point of support.
static func _sag(x: float) -> float:
	return 0.0032 * cos(PI * x / (WIDE - 2.0 * BOARD))


static func _fill(root: Node3D, k: Kit, rng: RandomNumberGenerator, at: Transform3D, part: Array, x0: float, y: float, free: float) -> void:
	var w: float = part[1]
	var tall := 0.0
	var front := -DEEP + 0.028
	if part[0] == "pile":
		var yy := y
		for n in rng.randi_range(4, 6):
			var s := Vector3(rng.randf_range(0.018, 0.044), rng.randf_range(0.20, 0.235), rng.randf_range(0.145, 0.175))
			if yy + s.x > y + free - 0.05: break
			# Fill the gap under the first volume, keeping the top level for the pot.
			var centre := x0 + w * 0.5 + rng.randf_range(-0.008, 0.008)
			var drop := _sag(centre) if n == 0 else 0.0
			var bound := Vector3(s.x + 0.0005 + drop, s.y, s.z)
			var pose := Kit.put(centre, yy - drop + bound.x * 0.5, front + rng.randf_range(0.0, 0.02), rng.randf_range(-7, 7))
			# Face the titles upright when the books lie on their sides.
			book(k, pose * Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5), Vector3(-s.y * 0.5, 0, 0)), bound, INKS[rng.randi() % INKS.size()], rng.randf() < 0.75)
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
			var support := x + 0.02 + t * 0.5 * (1.0 - cos(deg_to_rad(lean)))
			book(k, Kit.put(x + t * 0.5 + 0.02, y - _sag(support) + sin(deg_to_rad(lean)) * t * 0.5, z, 0, 0, lean), Vector3(t, s.y, s.z), c, hard)
			x += t / cos(deg_to_rad(lean)) + 0.001
		else:
			book(k, Kit.put(x + t * 0.5, y - _sag(x + t * 0.5), z, rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.35, 0.35)), Vector3(t, s.y, s.z), c, hard)
			x += t + rng.randf_range(0.0002, 0.0012)
		tall = maxf(tall, s.y)
	Kit.solid(root, Vector3(w - 0.004, tall * 0.94, 0.16), at * Kit.put(x0 + w * 0.5, y + tall * 0.47, front + 0.085), &"paper", Color(0.35, 0.27, 0.22))


static func _letter(ch: String) -> Image:
	var img := Image.create(16, 24, false, Image.FORMAT_L8)
	for path: String in KitchenPrints.GLYPHS[ch].split("|"):
		var points := PackedVector2Array()
		for pair: String in path.split(" "):
			var xy := pair.split_floats(",")
			points.append(Vector2(2, 3) + Vector2(xy[0] * 16, xy[1] * 17))
		for i in range(1, points.size()):
			var a := points[i - 1]
			var b := points[i]
			for y in range(floori(minf(a.y, b.y)) - 1, ceili(maxf(a.y, b.y)) + 2):
				for x in range(floori(minf(a.x, b.x)) - 1, ceili(maxf(a.x, b.x)) + 2):
					var p := Vector2(x, y)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
					var value := clampf(1.45 - d, 0.0, 1.0)
					if value > img.get_pixel(x, y).r: img.set_pixel(x, y, Color(value, value, value))
	return img


static func _imprints() -> Texture2D:
	var glyphs := {}
	var atlas := Image.create(256, 24 * IMPRINTS.size(), false, Image.FORMAT_L8)
	for row in IMPRINTS.size():
		var line: String = IMPRINTS[row]
		var left := 128 - line.length() * 8
		for i in line.length():
			var ch := line[i]
			if ch == " ": continue
			if not glyphs.has(ch): glyphs[ch] = _letter(ch)
			atlas.blit_rect(glyphs[ch], Rect2i(0, 0, 16, 24), Vector2i(left + i * 16, row * 24))
	atlas.generate_mipmaps()
	return ImageTexture.create_from_image(atlas)


## A book that stands on `at` with its back towards -z: middle of the lower end of its back. size: thickness, height, depth.
static func book(k: Kit, at: Transform3D, size: Vector3, color: Color, hard := true) -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/house/living_book.gdshader")
		var t := TexBaker.get_set(&"linen")
		_mat.set_shader_parameter("tex_col", t.albedo)
		_mat.set_shader_parameter("tex_relief", t.relief)
		_mat.set_shader_parameter("imprints", _imprints())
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
	var shelf := k as LivingKit
	var fixed := shelf != null and shelf._title == "Bookcase" and not known
	if fixed:
		# Use one shadow per volume, in its own pose. Preserve every gap and
		# leaning book, without drawing each board and page block separately.
		shelf.ghost = true
		shelf.box(size, at * Kit.put(0, h * 0.5, d * 0.5 - (0.0015 if hard else 0.0002)), _mat, 0.0)
		shelf.ghost = false
		shelf.quiet = true
	# the round back, seen from the front from the left (+x) to the right
	var bulge := minf(t * 0.16, 0.005) if hard else 0.0004
	# Distance from the head, amount of curvature, and tilt of the cloth.
	# Turn the cloth under at the head and tail, closing both ends of the spine.
	var rows := [Vector3(0, 1, 0), Vector3(h, 1, 0)]
	if fixed and hard:
		rows = [Vector3(0, 0, 1.5), Vector3(0.0016, 1, 0), Vector3(h - 0.0016, 1, 0), Vector3(h, 0, -1.5)]
		# Some heavier editions are sewn over raised cords. The placement
		# follows the edition's height so a matching set lines up.
		if t > 0.024 and roundi(h * 1000.0) % 3 != 0:
			for f: float in [0.965, 0.038]:
				var j := rows.size() - 2 if f > 0.5 else 2
				var y := f * h
				rows.insert(j, Vector3(y + 0.0026, 1, -0.31))
				rows.insert(j, Vector3(y, 1.24, 0))
				rows.insert(j, Vector3(y - 0.0026, 1, 0.31))
	for i in 0 if known else 6:
		var f := i / 5.0
		var a := (f - 0.5) * 2.0
		for row: Vector3 in rows:
			var depth := bulge * row.y
			var slope := -a * depth * 4.0 / t
			v.append(Vector3(-a * t * 0.5, h - row.x, -depth * (1.0 - a * a)))
			n.append(Vector3(slope, row.z * (1.0 - a * a), -1).normalized())
			uv.append(Vector2(_count + 0.01 + 0.98 * f, row.x / t))
			var tangent := (xf.basis * Vector3(-1, 0, -slope)).normalized() if fixed else tx
			tg.append(Vector4(tangent.x, tangent.y, tangent.z, 1.0))
	var stride := rows.size()
	for i in 0 if known else 5:
		for j in stride - 1:
			var a := i * stride + j
			tri.append_array([Vector3(a, a + stride, a + stride + 1), Vector3(a, a + stride + 1, a + 1)])
	k.tint = color
	_raw(k, xf, v, n, tg, uv, tri, Vector2(h / t, 1.0 if hard else 0.0))
	# boards. Their colour is the one of the back
	var cover := Mats.of("linen") if hard else Mats.of("paper")
	k.tint = color * (1.18 if hard else 1.02)
	k.tint.a = 1.0
	for s: float in [-1.0, 1.0]: k.box(Vector3(thick, h, d), at * Kit.put(s * (t - thick) * 0.5, h * 0.5, d * 0.5 - 0.0002), cover, 0.0)
	k.tint = Color(0.97, 0.92, 0.80)
	var paper := Mats.of("paper")
	if fixed and hard: k.tint = k.tint.lerp(Color(0.78, 0.67, 0.49), 0.42 + 0.29 * sin(h * 173.0))
	k.box(Vector3(t - thick * 2.0, h - over * 2.0, d - over - 0.001), at * Kit.put(0, h * 0.5, d * 0.5 - over * 0.5), paper, 0.0)
	if fixed and rows.size() > 4:
		# A small printer's lozenge between title and author. The middle
		# facet spans a fifth of the width, at 96% of the spine's depth.
		var centre := at * Vector3(0, h * 0.245, -0.96 * bulge - 0.00012)
		var across := at.basis.x * (t * 0.086)
		var up := at.basis.y * minf(t * 0.115, h * 0.013)
		k.tint = Color(0.31, 0.16, 0.09) if color.v > 0.68 else Color(0.96, 0.77, 0.44)
		k.quad(centre + up, centre - across, centre - up, centre + across, paper)
		for side: float in [-1.0, 1.0]:
			var p := centre + at.basis.y * (h * 0.018 * side)
			var line := at.basis.y * 0.00032
			k.quad(p - across - line, p + across - line, p + across + line, p - across + line, paper)
	k.tint = Color.WHITE
	if fixed: shelf.quiet = false


## Kit has one UV only. Height over width (up to 32) and the kind of binding are the same for all points of a back, so they travel in the alpha of its colour.
static func _raw(k: Kit, xf: Transform3D, v: PackedVector3Array, n: PackedVector3Array, t: PackedVector4Array, uv: PackedVector2Array, tri: PackedVector3Array, more: Vector2) -> void:
	k.tint.a = clampf(more.x / 64.0, 0.0, 0.499) + 0.5 * more.y
	k.raw(_mat, xf, v, n, t, uv, tri)
	k.tint.a = 1.0

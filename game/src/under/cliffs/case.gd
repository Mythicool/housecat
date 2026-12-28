extends RefCounted
## The bookcase: dark walnut, six shelves, as high as a house. Old books stand at the back, some lie half pulled out above the pans of the scale, stacks of others are the stairs.
## At the north end one goes up from the shelves 1, 3 and 5, at the south end from 0 (the floor), 2 and 4. A satin ribbon hangs from 9.8 m to the floor: the quick way for claws. A key lies as a bridge to the spire.

const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Close := preload("res://src/under/close.gd")

const TOPS: Array[float] = [2.2, 4.6, 7.2, 9.8, 12.6, 15.2]
const FLOOR := 0.5
const FRONT := 44.6
const BACK := 53.7
const ROW := 47.7                              ## here the backs of the books begin
const HALF := 8.5                              ## from the middle to the inside of the outer walls
const HOLE := 5.9                              ## a shelf ends here at the side where the stairs come up
const DEEP := 46.9                             ## and is whole again behind this
const THICK := 0.30
const ROOF := 17.7
const PAN := 3.2
## Books that somebody has pulled out over the pans: shelf, z, their front edge. No upper one is above a lower one.
const BOARDS := [[1, -PAN - 0.38, 43.25], [2, -PAN + 0.38, 43.15], [3, -PAN - 0.38, 43.00], [4, -PAN + 0.38, 42.85],
	[1, PAN + 0.38, 43.25], [2, PAN - 0.38, 43.15], [3, PAN + 0.38, 43.00], [4, PAN - 0.38, 42.85], [5, PAN + 0.38, 42.75]]
const BOARD := Vector3(3.6, 0.17, 0.72)
const KEY := Transform3D(Vector3(0.9414, 0, 0.3373), Vector3(0, 1, 0), Vector3(-0.3373, 0, 0.9414), Vector3(45.0, 7.2, -0.7))          # it points at (39.7, 7.2, -2.6)
const RIBBON := Vector3(44.50, 0.0, -5.0)
const LAMPS: Array[Vector3] = [Vector3(41.7, 17.5, -3.4), Vector3(41.7, 17.5, 3.4)]
const CLOTH: Array[Color] = [Color(0.42, 0.13, 0.11), Color(0.16, 0.24, 0.20), Color(0.15, 0.19, 0.31), Color(0.45, 0.32, 0.16), Color(0.30, 0.18, 0.12), Color(0.52, 0.45, 0.33), Color(0.26, 0.12, 0.18), Color(0.20, 0.20, 0.21)]

static var _mats := {}
static var _solids: Array[Array] = []          ## [size, place, surface, dust]


## The side where the stairs from this shelf up stand: -1 north, 1 south. -1 is the floor.
static func stairs(shelf: int) -> float: return 1.0 if posmod(shelf, 2) == 1 else -1.0


static func build(zone: Node3D, under: Node3D) -> void:
	for n: Array in [["wood", "walnut", Color(0.92, 0.84, 0.78), 2.6, {"dust": 0.45, "worn": 0.7, "grime": 0.6}], ["cloth", "linen", Color(1.0, 1.0, 1.0), 1.6, {"dust": 0.38, "worn": 0.9, "grime": 0.6}],
			["satin", "velvet", Color(0.40, 0.035, 0.05), 0.5, {"dust": 0.30, "worn": 0.0, "grime": 0.35}], ["key", "brass", Color(0.80, 0.80, 0.82), 2.0, {"dust": 0.45, "worn": 0.9, "grime": 0.8}],
			["shade", "gloss", Color(0.09, 0.08, 0.07), 2.0, {"dust": 0.5, "worn": 0.4, "grime": 0.5}]]:
		_mats[n[0]] = Giant.old(n[1], n[2], n[3], n[4])
		await under.call(&"breath")
	_mats["enamel"] = Mats.plain(Color(0.95, 0.92, 0.84), 0.5)
	var binding := ShaderMaterial.new()
	binding.shader = preload("res://src/under/cliffs/binding.gdshader")
	await Giant.age(under, [binding], {"dust": 0.32, "worn": 0.75, "grime": 0.52})
	_mats["binding"] = Close.of(binding, {"dust": 0.32, "worn": 0.75, "grime": 0.52})
	var contacts := ShaderMaterial.new()
	contacts.shader = preload("res://src/under/cliffs/book_feet.gdshader")
	_mats["contacts"] = contacts
	_solids.clear()
	Work.show(zone, "Case", await Work.mesh(under, func(k: Kit) -> void:
		_boards(k)
		_walls(k)
		_key(k)
		_ribbon(k)
		_arms(k)))
	Work.show(zone, "Books", await Work.mesh(under, func(k: Kit) -> void:
		_rows(k)
		_stairs(k)
		_pulled(k)))
	for b in _solids:
		var body := Giant.block(zone, b[0], b[1], b[2], b[2] == &"velvet")
		body.set_meta(&"dust", b[3])
		await under.call(&"breath")
	_solids.clear()
	_shine(zone, under)


static func _solid(size: Vector3, at: Variant, surf: StringName, dust := 0.6) -> void: _solids.append([size, at, surf, dust])


## A board of the case with its body.
static func _board(k: Kit, a: Vector3, b: Vector3, bevel := 0.03) -> void:
	k.box(b - a, (a + b) * 0.5, _mats.wood, bevel)
	_solid(b - a, (a + b) * 0.5, &"wood")


static func _boards(k: Kit) -> void:
	for i in TOPS.size():
		var y := TOPS[i]
		var s := stairs(i - 1)          # here one comes up
		var lo := -HALF if s > 0.0 else -HOLE
		var hi := HOLE if s > 0.0 else HALF
		_board(k, Vector3(FRONT, y - THICK, lo), Vector3(DEEP, y, hi))
		_board(k, Vector3(DEEP, y - THICK, -HALF), Vector3(BACK, y, HALF))
		k.box(Vector3(0.07, THICK * 0.55, hi - lo - 0.04), Vector3(FRONT - 0.025, y - THICK * 0.45, (lo + hi) * 0.5), _mats.wood, 0.03)          # a moulding along the edge
	_board(k, Vector3(FRONT - 0.15, ROOF - 0.35, -HALF - 0.75), Vector3(BACK, ROOF, HALF + 0.75), 0.06)
	k.box(Vector3(0.30, 0.22, HALF * 2.0 + 1.2), Vector3(FRONT - 0.02, ROOF - 0.46, 0), _mats.wood, 0.09)


static func _walls(k: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		_board(k, Vector3(FRONT + 0.1, FLOOR, minf(s * HALF, s * (HALF + 0.45))), Vector3(BACK, ROOF - 0.35, maxf(s * HALF, s * (HALF + 0.45))), 0.05)
		k.box(Vector3(0.10, ROOF - 1.6, 0.26), Vector3(FRONT + 0.07, (ROOF + FLOOR) * 0.5, s * (HALF + 0.225)), _mats.wood, 0.045)
	_board(k, Vector3(BACK - 0.05, FLOOR, -HALF), Vector3(BACK + 0.12, ROOF - 0.35, HALF))
	# book ends that reach to the front, each with a hole that mice have made
	for d: Array in [[0, -1.1], [2, 1.3], [3, -1.4], [4, 0.9]]:
		var y := TOPS[d[0]]
		var high := TOPS[d[0] + 1] - THICK - y
		var z: float = d[1]
		var hole := []
		for i in 11:
			var a := PI * i / 10.0
			hole.append(Vector2(45.75 + 0.19 * cos(a), 0.15 + 0.17 * sin(a) + 0.012 * sin(i * 2.3)))
		var o := [Vector2(FRONT + 0.25, 0.0), Vector2(FRONT + 0.25, high * 0.80), Vector2(FRONT + 0.75, high), Vector2(ROW + 0.4, high), Vector2(ROW + 0.4, 0.0), Vector2(45.94, 0.0)]
		o.append_array(hole)
		o.append(Vector2(45.56, 0.0))
		k.extrude(o, 0.22, Transform3D(Basis.IDENTITY, Vector3(0, y, z)), _mats.wood, 0.018)
		_solid(Vector3(0.95 - 0.24, high * 0.8, 0.22), Vector3(FRONT + 0.25 + 0.355, y + high * 0.4, z), &"wood")
		_solid(Vector3(ROW + 0.4 - 45.94, high, 0.22), Vector3((ROW + 0.4 + 45.94) * 0.5, y + high * 0.5, z), &"wood")
		_solid(Vector3(0.40, high - 0.32, 0.22), Vector3(45.75, y + 0.32 + (high - 0.32) * 0.5, z), &"wood")


# --- books ---

## Lies flat: size x along the pages to the back, y thick, z wide. Its spine looks north or south, or to the hall when it stands.
static func book(k: Kit, size: Vector3, at: Transform3D, color: Color, rng: RandomNumberGenerator, series := -1, volume := 0, cover := -1) -> void:
	var t := k.tint
	var c := clampf(size.y * 0.09, 0.012, 0.035)
	# Keep the same two draws per book so the gaps and every leaning volume stay put.
	var title := int(rng.randf() * 8.0) % 8
	if series >= 0: title = series
	var paper := lerpf(0.78, 0.98, rng.randf())
	var grain := k.grain
	var shift := k.shift
	k.grain = 0
	k.shift = false
	k.tint = Color(paper, paper * 0.91, paper * 0.73, 1.0)
	k.box(Vector3(size.x - c * 3.0, size.y - c * 2.0, size.z - c * 3.0), at, _mats.binding, 0.004)
	for s: float in [-1.0, 1.0]:
		var stamp := s > 0.0 and cover >= 0
		k.tint = Color(color, (128 + cover * 8 + title) / 255.0) if stamp else color
		k.box(Vector3(size.x, c, size.z), at * Kit.put(0, s * (size.y - c) * 0.5, 0), _mats.binding if stamp else _mats.cloth, c * 0.4)
	# A continuous curved face for the gold tooling. Fold the cloth back over both ends.
	var back := -0.5 * size.x
	var arc := func(v: float) -> float: return back + 0.5 * c - 0.13 * size.y * sin(v * PI)
	k.tint = Color(color, (title + 8 * volume) / 255.0)
	k.sheet(1, 10, func(u: float, v: float) -> Vector3:
		return Vector3(arc.call(v), 0.5 * (size.y - 0.002) * cos(v * PI), (u - 0.5) * (size.z - 0.004)), at, _mats.binding)
	k.tint = color
	for s: float in [-1.0, 1.0]:
		k.sheet(1, 10, func(u: float, v: float) -> Vector3:
			return Vector3(lerpf(arc.call(v), back + c * 1.65, u if s > 0.0 else 1.0 - u), 0.5 * (size.y - 0.002) * cos(v * PI), s * (size.z * 0.5 - 0.002)), at, _mats.cloth, Vector2(c * 3.0, size.y))
	k.grain = grain
	k.shift = shift
	k.tint = t


## All the books share one surface of soft shade on the walnut. Clip
## the protruding books to the edge of the shelf at its first bevel.
static func _foot(k: Kit, centre: Vector3, depth: float, width: float) -> void:
	var half := Vector2(depth, width) * 0.5
	var extent := half + Vector2(0.18, 0.18)
	var x := maxf(centre.x - extent.x, FRONT + 0.032)
	var far := centre.x + extent.x
	var y := centre.y + 0.002
	var t := k.tint
	k.tint = Color(half.x * 0.5, half.y * 0.5, 0.0)
	k.quad(Vector3(x, y, centre.z - extent.y), Vector3(far, y, centre.z - extent.y),
		Vector3(far, y, centre.z + extent.y), Vector3(x, y, centre.z + extent.y),
		_mats.contacts, Vector2(x - centre.x, -extent.y))
	k.tint = t


## Books that stand at the back of every shelf, some leaning, with gaps where one is missing. One body for each group.
static func _rows(k: Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(-1, TOPS.size()):
		var y := FLOOR if i < 0 else TOPS[i]
		var room := (ROOF - 0.35 if i == TOPS.size() - 1 else TOPS[i + 1] - THICK) - y
		var z := -HALF + 0.05
		while z < HALF - 0.5:
			var from := z
			var least := 9.0
			var stop := minf(z + rng.randf_range(2.2, 4.2), HALF - 0.05)
			var color := CLOTH[rng.randi() % CLOTH.size()]
			var set_ := rng.randf() < 0.4          # volumes of one work
			var high := room * rng.randf_range(0.72, 0.93)
			var volume := 0
			while true:
				var t := 0.34 if set_ else rng.randf_range(0.20, 0.52)
				if z + t > stop: break
				var h := high if set_ else room * rng.randf_range(0.66, 0.95)
				var deep := h * 0.68
				var c := color if set_ else CLOTH[rng.randi() % CLOTH.size()]
				# x of the book is its depth, y its thickness (along z of the world), z its height
				var up := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
				if set_: volume += 1
				var base := Vector3(ROW + deep * 0.5 + rng.randf_range(0.02, 0.22), y, z + t * 0.5)
				book(k, Vector3(deep, t, h), Transform3D(up, base + Vector3.UP * (h * 0.5 + 0.002)), c * rng.randf_range(0.85, 1.1), rng, CLOTH.find(c) if set_ else -1, volume)
				if i >= 0: _foot(k, base, deep + 0.13 * t, t)
				least = minf(least, h)
				z += t + 0.012
			if z > from + 0.3:
				_solid(Vector3(1.7, least, z - from), Vector3(ROW + 0.95, y + least * 0.5, (z + from) * 0.5), &"paper", 0.8)
				if z < HALF - 1.4 and rng.randf() < 0.75:          # the last one leans
					var h := least * 0.93
					var a := 0.26
					var turn := Basis(Vector3.RIGHT, a) * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
					var at := Vector3(ROW + h * 0.34 + 0.1, y + h * 0.5 * cos(a) + 0.13 * sin(a) + 0.01, z + 0.15 + h * 0.5 * sin(a))
					book(k, Vector3(h * 0.68, 0.26, h), Transform3D(turn, at), CLOTH[rng.randi() % CLOTH.size()], rng)
					if i >= 0: _foot(k, Vector3(at.x, y, z + 0.15 + 0.13 * cos(a)), h * 0.68, 0.11)
					_solid(Vector3(h * 0.68, 0.26, h), Transform3D(turn, at), &"paper", 0.8)
					z += h * sin(a) + 0.45
			z = maxf(z, stop) + rng.randf_range(0.1, 0.5)


## Two or three volumes on each other below every hole. From the stack it is one jump up.
static func _stairs(k: Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in range(-1, TOPS.size() - 1):
		var y := FLOOR if i < 0 else TOPS[i]
		var s := stairs(i)
		var all := (TOPS[i + 1] - y) * 0.52
		var at := Vector3(45.85, y, s * 7.25)
		var n := 3
		for j in n:
			var t := all / n
			var size := Vector3(1.75 - j * 0.12, t, 1.95 - j * 0.16)
			var x := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.10, 0.10) + (PI if j % 2 else 0.0)), at + Vector3(rng.randf_range(-0.05, 0.05), t * (j + 0.5), rng.randf_range(-0.05, 0.05)))
			book(k, size, x, CLOTH[(i + 1 + j * 3) % CLOTH.size()], rng, -1, 0, j)
			_solid(size, x, &"paper", 0.5)
		# a thin one leans against the stack as a ramp, its upper end one small step below the top
		var h := all - 0.12
		var from := Vector3(45.85, y + 0.03, s * (7.25 - 1.00) - s * h * 1.30)
		var to := Vector3(45.85, y + h, s * (7.25 - 0.98))
		var way := (to - from).normalized()
		var up := Vector3.UP.slide(way).normalized()
		var ramp := Transform3D(Basis(way, up, way.cross(up)), (from + to) * 0.5 - up * 0.05)
		var size := Vector3(from.distance_to(to), 0.10, 0.80)
		book(k, size, ramp, CLOTH[(i + 5) % CLOTH.size()], rng)
		_solid(size, ramp, &"paper", 0.4)


static func _pulled(k: Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in BOARDS.size():
		var b: Array = BOARDS[i]
		var at := Transform3D(Basis.IDENTITY, Vector3(float(b[2]) + BOARD.x * 0.5, TOPS[b[0]] + BOARD.y * 0.5, b[1]))
		book(k, BOARD, at, CLOTH[(i * 3 + 2) % CLOTH.size()] * 1.1, rng, i % 8, 0, 3)
		_foot(k, at.origin - Vector3.UP * BOARD.y * 0.5, BOARD.x, BOARD.z)
		_solid(BOARD, at, &"paper", 0.3)


# --- the key, the ribbon, the lamps ---

## Its bow lies on the shelf at 7.2 m, its bit ends one jump before the tin of the spire (T1) that has the same height.
static func _key(k: Kit) -> void:
	var m: Material = _mats.key
	var side := Basis(Vector3.BACK, PI * 0.5)
	k.frame = KEY
	k.tube([Vector3(-5.6, -0.11, 0), Vector3(-0.98, -0.11, 0)], 0.11, Kit.HERE, m, false, 1, 24)
	for x: float in [-5.4, -1.62, -1.2]: k.lathe([[0.10, -0.06], [0.16, -0.05], [0.18, 0.0], [0.16, 0.05], [0.10, 0.06]], Transform3D(side, Vector3(x, -0.11, 0)), m, 0.004, 28)
	k.extrude([Vector2(-5.28, -0.18), Vector2(-5.28, -1.05), Vector2(-5.04, -1.05), Vector2(-5.04, -0.72), Vector2(-4.88, -0.72), Vector2(-4.88, -1.05), Vector2(-4.48, -1.05), Vector2(-4.48, -0.60), Vector2(-4.65, -0.60), Vector2(-4.65, -0.40), Vector2(-4.48, -0.40), Vector2(-4.48, -0.18)],
		0.12, Kit.HERE, m, 0.014)
	var ring := []
	for i in 33: ring.append(_bow(TAU * i / 32.0))
	k.tube(ring, 0.085, Kit.HERE, m, true, 0, 16)
	k.sphere(Vector3(0.2, 0.12, 0.2), Vector3(-0.98, -0.02, 0), m, 20)
	k.frame = Kit.HERE
	_solid(Vector3(4.7, 0.20, 0.30), KEY * Transform3D(Basis.IDENTITY, Vector3(-3.27, -0.10, 0)), &"metal", 0.2)
	for i in 12: _solid(Vector3(0.17, 0.12, 0.50), KEY * Transform3D(Basis(Vector3.UP, -TAU * i / 12.0), _bow(TAU * i / 12.0)), &"metal", 0.2)


static func _bow(a: float) -> Vector3:
	var r := 1.0 + 0.16 * cos(a * 3.0)
	return Vector3(cos(a) * 0.86 * r, 0.085, sin(a) * 0.78 * r)


## Satin that has hung there for years: long folds that wander, and edges that curl. The cat notices only bodies whose middle is within four metres, so it has four of them.
static func _ribbon(k: Kit) -> void:
	var top := TOPS[3]
	k.sheet(18, 110, func(u: float, v: float) -> Vector3:
		var y := lerpf(top + 0.02, 0.60, v)
		var free := smoothstep(0.0, 0.25, v)
		var fold := 0.026 * sin(u * 9.5 + 2.2 * sin(v * 5.0)) + 0.014 * sin(u * 21.0 - v * 9.0) + 0.030 * pow(absf(u - 0.5) * 2.0, 4.0)
		var narrow := 1.0 - 0.10 * free * (0.5 + 0.5 * sin(v * 8.0 + 1.0))
		return Vector3(RIBBON.x - 0.045 - fold * free + 0.02 * sin(v * 17.0) * v, y + (0.24 * absf(u - 0.5) * 2.0 - 0.24 if v > 0.995 else 0.0), RIBBON.z + (u - 0.5) * 0.62 * narrow + 0.05 * sin(v * 6.0) * v), Kit.HERE, _mats.satin, Vector2(0.62, 9.2), 0.010)
	k.box(Vector3(1.7, 0.02, 0.60), Vector3(RIBBON.x + 0.81, top + 0.012, RIBBON.z), _mats.satin, 0.008)
	var high := (top - 0.56) / 4.0
	for i in 4: _solid(Vector3(0.07, high, 0.60), Vector3(RIBBON.x + 0.01, 0.56 + high * (i + 0.5), RIBBON.z), &"velvet", 0.1)


static func _shade(at: Vector3) -> Transform3D:
	var down := (_aim(at) - at).normalized()
	var x := down.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(x, -down, x.cross(-down)), at)


static func _aim(at: Vector3) -> Vector3: return Vector3(44.4, 7.6, at.z * 0.9)


## Picture lamps on long arms, as over a painting.
static func _arms(k: Kit) -> void:
	for at in LAMPS:
		k.tube([Vector3(46.0, ROOF, at.z), Vector3(45.6, ROOF + 0.9, at.z), Vector3(44.0, ROOF + 1.35, at.z), Vector3(42.5, ROOF + 1.0, at.z), _shade(at) * Vector3(0, 0.36, 0)], 0.075, Kit.HERE, _mats.key, true, 1, 14)
		k.lathe([[0, 0], [0.34, 0], [0.36, 0.05], [0.12, 0.12], [0, 0.14]], Vector3(46.0, ROOF, at.z), _mats.key, 0.01, 32)
		var s := _shade(at)
		k.lathe([[0.56, -0.42], [0.54, -0.38], [0.40, 0.02], [0.22, 0.26], [0.10, 0.32], [0.09, 0.40], [0, 0.40]], s, _mats.shade, 0.02, 48)
		k.lathe([[0, 0.24], [0.18, 0.21], [0.37, 0.0], [0.525, -0.38], [0.56, -0.42]], s, _mats.enamel, 0.02, 48)


static func _shine(zone: Node3D, under: Node3D) -> void:
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/under/bulb.gdshader")
	for at in LAMPS:
		var bulb := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = 0.15
		b.height = 0.32
		b.material = glow
		bulb.mesh = b
		bulb.transform = _shade(at) * Kit.put(0, -0.06, 0)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(bulb)
	var air: Node = under.get("air")
	if air == null: return
	for i in 2: air.call(&"spot", [&"cliffs", &"cliffs_south"][i], LAMPS[i] + (_aim(LAMPS[i]) - LAMPS[i]).normalized() * 0.35, _aim(LAMPS[i]), Color(1.0, 0.88, 0.70), 26.0, 21.0, 46.0, i == 0)
	air.call(&"fill", &"cliffs_low", Vector3(40.5, 3.4, 0), Color(1.0, 0.80, 0.56), 3.0, 9.0)          # what floor and brass throw back

extends RefCounted
## The ground: one wide mesh with old planks and the dust on them (shaders/under/floor.gdshader), and small lost things half sunk in it. The body below it is a plain box, see shell.gd.
## Shell.dust_at(p) says how deep the dust lies: 0 on the trodden ways .. 1 in the corners.

const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Close := preload("res://src/under/close.gd")

const CELL := 0.4
const FROM := Vector2(17.8, -28.2)
const SIZE := Vector2i(91, 141)
const DEEP := 0.40                             ## metres of dust for the colour 1
const WAYS := [          ## x, z: where one walks
	[Vector2(22.6, -6.6), Vector2(25.5, -8.6), Vector2(33.0, -9.6), Vector2(41.0, -8.2), Vector2(43.4, 0.0), Vector2(42.0, 7.6), Vector2(33.0, 8.4), Vector2(25.5, 8.2), Vector2(22.6, 6.6)],
	[Vector2(27.4, -8.8), Vector2(27.9, 0.0), Vector2(27.4, 8.4)],
	[Vector2(41.0, -8.2), Vector2(46.0, -11.0), Vector2(50.5, -20.0)], [Vector2(42.0, 7.6), Vector2(47.0, 10.0), Vector2(50.0, 21.0)]]

static var _noise: FastNoiseLite


static func build(shell: Node3D, under: Node3D) -> void:
	var made: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void: made.append(_ground()))
	made[0].surface_set_material(0, _material())
	Work.show(shell, "Ground", made[0], false)
	await under.call(&"breath")
	await _lost(shell, under)


static func _ground() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for j in SIZE.y:
		for i in SIZE.x:
			var p := FROM + Vector2(i, j) * CELL
			var trod := trodden(p)
			var h := depth(p, trod)
			v.append(Vector3(p.x, 0.5 + h, p.y))
			n.append(Vector3(h - depth(p + Vector2(0.2, 0), trod), 0.2, h - depth(p + Vector2(0, 0.2), trod)).normalized())
			c.append(Color(h / DEEP, trod, 0))
			if i > 0 and j > 0:
				var a := j * SIZE.x + i
				idx.append_array([a - SIZE.x - 1, a - SIZE.x, a, a - SIZE.x - 1, a, a - 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _material() -> ShaderMaterial:
	Close.need_cracks()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/under/floor.gdshader")
	for a: Array in [["plank", Close.texture(&"floor_tex")], ["felt", Close.texture(&"tex_felt")]]:
		if (a[1] as Dictionary).is_empty(): continue
		m.set_shader_parameter(a[0] + "_col", a[1].albedo)
		m.set_shader_parameter(a[0] + "_relief", a[1].relief)
	var t := Close.texture(&"tex_close")
	if not t.is_empty(): m.set_shader_parameter("close_map", t.albedo)
	return m


## 1 where everybody walks.
static func trodden(p: Vector2) -> float:
	var near := INF
	for w: Array in WAYS:
		for i in w.size() - 1: near = minf(near, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, w[i], w[i + 1])))
	return 1.0 - smoothstep(0.35, 1.9, sqrt(near) + 1.5 * _at(p * 0.5))


## How many metres of dust lie here.
static func depth(p: Vector2, trod: float) -> float:
	var wall := minf(minf(p.x - 18.0, 54.0 - p.x), minf(p.y + 28.0, 28.0 - p.y))
	var drift := maxf(0.030 + 0.055 * _at(p * 0.35) + 0.018 * _at(p * 1.3 + Vector2(40, 0)), 0.004)
	drift += 0.30 * pow(clampf(1.0 - wall / 2.6, 0.0, 1.0), 2.0) * (0.7 + 0.5 * _at(p * 0.5 + Vector2(9, 9)))
	return drift * (1.0 - 0.92 * trod)


static func _at(p: Vector2) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 3
		_noise.frequency = 0.5
		_noise.fractal_octaves = 3
	return _noise.get_noise_2dv(p)


# --- small lost things ---

const KINDS := [[&"button", 3.0, 9.0, 34], [&"coin", 3.0, 8.0, 30], [&"dice", 3.0, 6.0, 6], [&"clothes_peg", 2.5, 5.0, 12], [&"hair_tie", 3.0, 6.0, 12], [&"lip_balm", 2.0, 4.0, 5], [&"spoon", 2.5, 4.0, 5], [&"pen", 3.0, 5.0, 6]]
const SKIN := {"dust": 0.95, "grime": 0.8}
const TINTS := [Color(0.62, 0.20, 0.16), Color(0.90, 0.84, 0.70), Color(0.20, 0.30, 0.42)]          ## only a few, because each colour is a material


static func _lost(shell: Node3D, under: Node3D) -> void:
	# one form for each kind, drawn larger and smaller: making a form is the dear part
	var high := {}
	for a: Array in KINDS:
		var times := roundf((a[1] + a[2]) * 0.5)
		high[a[0]] = PropLooks.of(a[0], {}).box.size.y
		if a[0] != &"button": await Giant.prepare(under, a[0], times, SKIN)
		else: for c: Color in TINTS: await Giant.prepare(under, a[0], times, _painted(c))
	Work.show(shell, "LostInTheDust", await Work.mesh(under, func(k: Kit) -> void: _scatter(k, high)))


static func _painted(c: Color) -> Dictionary:
	var o := SKIN.duplicate()
	o["color"] = c
	return o


static func _scatter(k: Kit, high: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for a: Array in KINDS:
		var times := roundf((a[1] + a[2]) * 0.5)
		for i in int(a[3]):
			var at := _free_place(rng)
			var o: Dictionary = SKIN if a[0] != &"button" else _painted(TINTS[rng.randi() % TINTS.size()])
			var by := rng.randf_range(a[1], a[2]) / times
			var turn := Basis.from_euler(Vector3(rng.randf_range(-0.22, 0.22), rng.randf() * TAU, rng.randf_range(-0.22, 0.22)))
			var lie: float = 0.5 + depth(at, trodden(at)) - high[a[0]] * times * by * rng.randf_range(0.05, 0.35)
			Giant.into(k, a[0], times, Transform3D(turn.scaled(Vector3.ONE * by), Vector3(at.x, lie, at.y)), o)


## Not in the zones of the others, and not on a way.
static func _free_place(rng: RandomNumberGenerator) -> Vector2:
	for i in 60:
		var p := Vector2(rng.randf_range(18.6, 53.4), rng.randf_range(-27.4, 27.4))
		var in_zone := Rect2(18.0, -6.6, 24.0, 13.2).has_point(p) and p.x < 27.0 or Rect2(29.5, -7.5, 13.0, 15.0).has_point(p) or Rect2(22, -27, 24, 19).has_point(p) and rng.randf() < 0.75 or Rect2(22, 7, 24, 20).has_point(p) and rng.randf() < 0.75
		if not in_zone and trodden(p) < 0.5: return p
	return Vector2(19.0, -20.0)

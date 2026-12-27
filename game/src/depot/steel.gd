extends RefCounted
## What several parts of the Depot are made of, apart from cardboard: painted and bare steel, rubber, concrete, stripes, clear plastic, screens, printed words. All in the light of the hall.
##   const Steel := preload("res://src/depot/steel.gd")
##   k.box(Vector3(1, 0.1, 0.4), at, Steel.paint(Color("d8620f"), 0.5))
## The same request gives the same Material, so Kit merges it. Colours cost nothing when they are a tint: k.tint = ORANGE, with Steel.paint(Color.WHITE, 0.5).
## Ask for materials on the main core, use them in depot.aside().

const DIR := "res://shaders/depot/%s"
const ORANGE := Color("d8620f")                ## the machines
const BLUE := Color("24456b")                  ## posts of the rack
const GRAY := Color("8d9296")                  ## sheet metal
const DARK := Color("2b2e31")
const YELLOW := Color("dba11c")
const SIGNS := {".": 37, "-": 38, ":": 39, "/": 40, "^": 41, " ": 0}
const LETTERS := 95

static var _made := {}
static var _has_light := false


# --- materials ---

## Painted sheet: chips where things knock, rust that begins there. worn 0..1.
static func paint(color := Color.WHITE, worn := 0.4) -> Material: return _steel(0, color, worn)

static func bare(worn := 0.3) -> Material: return _steel(1, Color.WHITE, worn)

static func rubber() -> Material: return _steel(2, Color.WHITE, 0.4)

static func concrete() -> Material: return _steel(3, Color.WHITE, 0.4)

## Yellow and black, 10 cm each, slanting.
static func stripes(worn := 0.6) -> Material: return _steel(4, Color.WHITE, worn)


## Clear plastic. The alpha of the tint makes it thicker to the eye: 0 hardly there, 1 milky.
static func acrylic(tint := Color(0.80, 0.90, 0.92, 0.10)) -> Material:
	return _once("acrylic%s" % tint, func() -> Material:
		var m := own("steel_acrylic")
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("clear", 1.0 - tint.a)
		m.resource_name = "glass"          # RoomShadows and Props leave its shadow out
		return m)


## A screen that is on and shows nothing. With words: words(text, size, color, back, glow).
static func screen(color := Color(0.25, 0.85, 1.0), power := 1.4) -> Material:
	return _once("screen%s%s" % [color, power], func() -> Material:
		var m := own("steel_screen")
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("power", power)
		return m)


## Printed letters that fill a plate of `size` metres, with the strokes of the game: A to Z, 0 to 9 and . - : / ^ (an arrow up). "\n" begins a new row. At most 95 signs.
## The mesh needs UV 0..1: QuadMesh, PlaneMesh, or sign(). back: Color.TRANSPARENT = only the letters, as paint on what is behind them (then 3 mm in front of it). glow above 0: a screen, the letters shine.
static func words(text: String, size: Vector2, color := Color(0.05, 0.05, 0.05), back := Color(0.80, 0.80, 0.77), glow := 0.0, worn := 0.3) -> Material:
	return _once("words%s|%s|%s|%s|%s|%s" % [text, size, color, back, glow, worn], func() -> Material:
		var m := own("steel_words_bare" if back.a == 0.0 else "steel_words")
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("ink", color)
		m.set_shader_parameter("back", back)
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("worn", worn)
		write(m, text)
		return m)


## Other words on a material that you keep for yourself (words(..).duplicate()): a screen that changes. Costs nothing.
static func write(m: ShaderMaterial, text: String) -> void:
	var rows := text.to_upper().split("\n")
	var signs := PackedInt32Array()
	var longest := 1
	for r in rows:
		for c in r: signs.append(_sign(c))
		signs.append(63)
		longest = maxi(longest, r.length())
	if signs.size() > LETTERS + 1: push_warning("Steel.words: \"%s\" is longer than %d signs" % [text, LETTERS])
	signs.resize(LETTERS + 1)
	var packed: Array[Vector4i] = []
	for i in range(0, LETTERS + 1, 4): packed.append(Vector4i(signs[i], signs[i + 1], signs[i + 2], signs[i + 3]))
	m.set_shader_parameter("letters", packed)
	m.set_shader_parameter("rows", Vector4i(rows.size(), longest, 0, 0))


static func _sign(c: String) -> int:
	var n := c.unicode_at(0)
	if n >= 65 and n <= 90: return n - 64
	if n >= 48 and n <= 57: return n - 21
	return SIGNS.get(c, 0)


## A plate with words as a node of its own. `at` is its middle, it faces +z of `at`. back as in words().
static func sign(parent: Node, text: String, at: Transform3D, size: Vector2, color := Color(0.05, 0.05, 0.05), back := Color(0.80, 0.80, 0.77), glow := 0.0) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	q.material = words(text, size, color, back, glow)
	i.mesh = q
	i.transform = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(i)
	return i


# --- small parts for a Kit. mat null: what is usual ---

## A square tube between two places, as of a frame or a railing.
static func rail(k: Kit, from: Vector3, to: Vector3, mat: Material = null, thick := 0.05) -> void:
	var way := to - from
	var up := Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.BACK
	k.box(Vector3(thick, thick, way.length()), Transform3D(Basis.looking_at(way, up), (from + to) * 0.5), mat if mat else paint(Color.WHITE, 0.5), minf(0.006, thick * 0.2))


## A post on a foot plate with four bolts.
static func post(k: Kit, at: Vector3, high: float, mat: Material = null, thick := 0.08) -> void:
	var m := mat if mat else paint(Color.WHITE, 0.5)
	k.box(Vector3(thick, high, thick), at + Vector3(0, high * 0.5, 0), m, 0.006)
	k.box(Vector3(thick * 2.1, 0.010, thick * 2.1), at + Vector3(0, 0.005, 0), m, 0.002)
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.8, 0.8]: bolt(k, Transform3D(Basis.IDENTITY, at + Vector3(x * thick, 0.010, z * thick)), 0.016)


## A roller lying along x of `at`, with its two black bearings.
static func roller(k: Kit, at: Transform3D, wide: float, thick := 0.05) -> void:
	var turn := at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(wide * 0.5, 0, 0))
	k.cylinder(thick * 0.5, wide, turn, bare(), 0.003)
	k.cylinder(thick * 0.28, wide + 0.05, turn * Transform3D(Basis.IDENTITY, Vector3(0, -0.025, 0)), rubber(), 0.002)


static func cable(k: Kit, points: Array, thick := 0.010) -> void: k.tube(points, thick * 0.5, Kit.HERE, rubber(), true, 1, 7)


## A bolt with six sides on a washer, standing on `at`. size: over its corners.
static func bolt(k: Kit, at: Transform3D, size := 0.02) -> void:
	k.lathe([[0, 0], [size * 0.75, 0], [size * 0.75, size * 0.10], [0, size * 0.10]], at, bare(), 0.0, 12)
	k.lathe([[0, 0], [size * 0.5, 0], [size * 0.5, size * 0.50], [0, size * 0.55]], at, bare(), 0.0, 6)


# --- shaders and textures of this place ---

## A material with a shader of shaders/depot, that has the wear of the hall in wear_map and wear_relief and the concrete in stone_col and stone_relief, when it asks for them.
static func own(file: String) -> ShaderMaterial:
	need_light()
	var m := ShaderMaterial.new()
	m.shader = load(DIR % (file + ".gdshader"))
	m.resource_name = file
	for a: Array in [["wear_map", "wear_relief", texture(&"steel_wear_tex")], ["stone_col", "stone_relief", texture(&"floor_tex")]]:
		if (a[2] as Dictionary).is_empty(): continue
		m.set_shader_parameter(a[0], a[2].albedo)
		m.set_shader_parameter(a[1], a[2].relief)
	return m


## The brightness of the hall, for every shader of the place. It has to exist before the first of them is read.
static func need_light() -> void:
	if _has_light: return
	_has_light = true
	RenderingServer.global_shader_parameter_add(&"depot_light", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(1, 0, 0, 0))


## A texture of shaders/depot, drawn by the baker of the house (as in src/under/close.gd). {} without a graphics card.
static func texture(file: StringName) -> Dictionary:
	var name := StringName("depot_" + file)
	if TexBaker._sets.has(name): return TexBaker._sets[name]
	if RenderingServer.get_rendering_device() == null: return {}
	var inc := load(DIR % (file + ".gdshaderinc")) as ShaderInclude
	if inc == null: return {}
	var src := TexBaker.HEAD + TexBaker._read("lib") + inc.code + TexBaker._read("surface")
	var s := {"albedo": Texture2DRD.new(), "relief": Texture2DRD.new(), "px": Vector2i(TexBaker._vec(src, "PX", Vector2(1024, 1024))),
		"tile": TexBaker._vec(src, "TILE", Vector2.ONE), "gain": TexBaker._vec(src, "GAIN", Vector2(2, 2)).x, "shade": TexBaker._vec(src, "SHADE", Vector2.ONE).x}
	TexBaker._sets[name] = s
	TexBaker.warm([])          # the programs that every texture needs
	TexBaker._pipes[name] = []
	TexBaker._tasks[name] = WorkerThreadPool.add_task(TexBaker._translate.bind(name, src), false, "texture " + name)
	TexBaker._queue.append(name)
	if not TexBaker._pumping: TexBaker._pump.call_deferred()
	return s


static func _steel(kind: int, color: Color, worn: float) -> Material:
	return _once("steel%d%s%s" % [kind, color, worn], func() -> Material:
		var m := own("steel")
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("worn", worn)
		return m)


static func _once(key: String, make: Callable) -> Material:
	if not _made.has(key): _made[key] = make.call()
	return _made[key]

class_name RivalMake
extends RefCounted
## Makes the meshes of the fat orange cat from the same shape as Smokey (shaders/goat/rival_shape.gdshaderinc bends it) and keeps them in user://cache under names of their own.
## It is only seen through a window or in the snow: eight layers of fur, each four times as far from the next one, half of the triangles in the skin and a third of the single hairs.
## What the two cats have in common (nose, whiskers, claws, teeth, eyes, the volumes of the fur) is not made again.

const VERSION := 1
const FAT := preload("res://shaders/goat/rival_shape.gdshaderinc")
const LAYERS := 8
const GAP := CatBodyFur.GAP * 4.0
const LOOKS := 5                 ## between two layers, see STEPS in fur.gdshader. The layers are far apart, so it has to look more often
const HAIR_CELL := 0.0036        ## one longer hair for every cell of this size
const FACE_CELL := 0.0015
const BOX := AABB(Vector3(-0.112, -0.004, -0.30), Vector3(0.224, 0.376, 0.75))
const HEAD := AABB(Vector3(-0.076, 0.220, -0.272), Vector3(0.152, 0.132, 0.096))

static var _kept := {}           ## title -> [mesh, points, times]. Two fat cats share them


## {skin, coat, shadow, hair, down: [mesh, points, times]}. Empty when there is no graphics card and nothing in the cache.
static func meshes() -> Dictionary:
	if not _kept.is_empty(): return _kept
	var key := _key()
	var makers := {"skin": _skin, "coat": _coat, "shadow": _shadow, "hair": _hair, "down": _down}
	var parts := {}
	var lock := Mutex.new()
	var put := func(title: String, v: Dictionary) -> void:
		lock.lock()
		parts[title] = v
		lock.unlock()
	var jobs: Array[int] = []
	for title: String in makers:
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			var v: Variant = SdfMesher.held("rival_" + title, key)
			if v != null: put.call(title, CatBodyFur.unfold(v)), true))
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	if parts.size() < makers.size():
		if RenderingServer.get_rendering_device() == null: return {}
		_tool = SdfMesher.new(_source(), CatBodyBones.ORDER.size(), 5)
		for title: String in makers:
			if parts.has(title) or _tool.failed: continue
			var part: Dictionary = makers[title].call()
			if _tool.failed: break
			CatBodyFur.finish(part)
			SdfMesher.hold("rival_" + title, key, part)
			parts[title] = CatBodyFur.unfold(part)
		_layer_now.clear()
		_tool.free_all()
		_tool = null
		if parts.size() < makers.size(): return {}
	for title: String in parts: _kept[title] = [CatBodyFur.mesh(parts[title]), parts[title].points, parts[title].times]
	return _kept


static func _key() -> String:
	return _source() + "%d %d %f %f %f %s %s" % [VERSION, LAYERS, GAP, HAIR_CELL, FACE_CELL, BOX, HEAD] \
		+ (load("res://src/goat/rival/rival_make.gd") as GDScript).source_code + (load("res://src/cat/cat_body_fur.gd") as GDScript).source_code


static func _source() -> String:
	return CatBodyBones.glsl() + CatBodyFace.EYE_SHAPE.code + CatBodyFace.MARKS.code + "\n#define map slim_map\n#define paint slim_paint\n" + CatBodyMake.SHAPE.code + "\n#undef map\n#undef paint\n" + FAT.code


static var _tool: SdfMesher

static func _plain(a: Array) -> Dictionary: return CatBodyFur.pack(a, 1, func() -> PackedInt32Array: return a[Mesh.ARRAY_INDEX])


static func _skin() -> Dictionary:
	return _plain(_tool.mesh({"bounds": BOX, "cell": 0.0036, "triangles": 11000, "error": 0.0004, "detail": [
		{"bounds": HEAD, "cell": 0.0011, "triangles": 13000, "error": 0.00015, "detail": [
			{"bounds": CatBodyMake.EYE_BOX, "cell": 0.00055, "triangles": 9000, "error": 0.00005},
			{"bounds": CatBodyMake.MOUTH_BOX, "cell": 0.00040, "triangles": 7000, "error": 0.00007}]},
		{"bounds": CatBodyMake.FRONT_PAWS, "cell": 0.0014, "triangles": 3500, "error": 0.0002},
		{"bounds": CatBodyMake.HIND_PAWS, "cell": 0.0014, "triangles": 3500, "error": 0.0002}]}))


static var _layer_now := []      ## one layer of the coat, for coat and shadow

static func _layer() -> Array:
	if _layer_now.is_empty(): _layer_now = _tool.mesh({"part": 1, "bounds": BOX, "cell": 0.0044, "triangles": 6000, "error": 0.0013, "detail": [
		{"bounds": HEAD, "cell": 0.0013, "triangles": 5200, "error": 0.00045, "detail": [
			{"bounds": CatBodyMake.EYE_BOX, "cell": 0.0009, "triangles": 4200, "error": 0.00005},
			{"bounds": CatBodyMake.MOUTH_BOX, "cell": 0.0007, "triangles": 1400, "error": 0.00025}]},
		{"bounds": CatBodyMake.FRONT_PAWS, "cell": 0.0019, "triangles": 1000, "error": 0.0005},
		{"bounds": CatBodyMake.HIND_PAWS, "cell": 0.0019, "triangles": 1000, "error": 0.0005}]})
	return _layer_now


static func _coat() -> Dictionary:
	var a := _layer().duplicate()
	return CatBodyFur.pack(a, LAYERS, func() -> PackedInt32Array: return _layer_ids(a), true)


static func _shadow() -> Dictionary: return _plain(_layer().duplicate())
static func _hair() -> Dictionary: return _ribbons(SdfMesher.joined(CatBodyHair.roots(_tool, BOX, HAIR_CELL), CatBodyHair.ear_tufts(_tool, 260)))
static func _down() -> Dictionary: return _ribbons(CatBodyHair.roots(_tool, HEAD, FACE_CELL, 1))


static func _ribbons(roots: Array) -> Dictionary:
	const ROWS := 3
	return CatBodyFur.pack(roots, ROWS * 2, func() -> PackedInt32Array: return CatBodyFur.ribbon_ids(roots[Mesh.ARRAY_VERTEX].size(), ROWS))


## As CatBodyFur.layer_ids, for layers that stand farther apart: the outer ones first, and over short fur the upper ones are left out. The same sum as "many" in fur.gdshader.
static func _layer_ids(a: Array) -> PackedInt32Array:
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var color: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var part: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	var n := color.size()
	var need := PackedInt32Array()
	need.resize(n)
	for i in n:
		var long := color[i].r * 0.030
		need[i] = 0 if long < 0.0002 else mini(ceili(maxf(long / (GAP * lerpf(1.0, 1.6, part[i * 4])), 5.0)) + 1, LAYERS)
	var by_need: Array[PackedInt32Array] = []
	for l in LAYERS + 1: by_need.append(PackedInt32Array())
	for i in range(0, ids.size(), 3): by_need[maxi(need[ids[i]], maxi(need[ids[i + 1]], need[ids[i + 2]]))].append_array([ids[i], ids[i + 1], ids[i + 2]])
	var many := PackedInt32Array()
	for l in LAYERS: for most in range(LAYERS - l, LAYERS + 1): for i in by_need[most]: many.append(i + l * n)
	return many


## The shader of the coat with more looks between two layers. It is made from the text of the real one, so it changes with it.
static func fur() -> Shader:
	if _fur == null:
		var s := (load("res://shaders/cat/fur.gdshader") as Shader).code
		var r := RegEx.create_from_string("#include \"([a-z_]+\\.gdshaderinc)\"")
		_fur = Shader.new()
		_fur.code = r.sub(s, "#include \"res://shaders/cat/$1\"", true).replace("const int STEPS = 2;", "const int STEPS = %d;" % LOOKS)
	return _fur
static var _fur: Shader

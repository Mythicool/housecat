class_name CatBodyMake
extends RefCounted
## Makes the meshes of the cat from its shape (shaders/cat/shape.gdshaderinc) and keeps them in user://cache.

const VERSION := 1               ## raise it when the numbers in this file change, so that old results are thrown away
const SHAPE := preload("res://shaders/cat/shape.gdshaderinc")
const LAYERS := 32               ## of the coat
const HAIR_CELL := 0.0025        ## one longer hair for every cell of this size (metres)
const FACE_CELL := 0.00100       ## on the head the hairs are short and stand closer
const HAIR_ROWS := 3             ## cross lines of a ribbon
const FACE_ROWS := 3
const VOLUMES := {"strands": [1, 128, 24], "tufts": [2, 64, 16]}        ## mode, texels along an edge, cells along an edge
const SKIN_BOX := AABB(Vector3(-0.09, -0.004, -0.30), Vector3(0.18, 0.372, 0.75))
const HEAD_BOX := AABB(Vector3(-0.066, 0.220, -0.272), Vector3(0.132, 0.132, 0.096))     ## places with small forms get a finer grid
const EYE_BOX := AABB(Vector3(-0.0315, 0.2765, -0.2500), Vector3(0.063, 0.0230, 0.0170))
const MOUTH_BOX := AABB(Vector3(-0.0180, 0.2655, -0.2652), Vector3(0.036, 0.0076, 0.0274))
const FRONT_PAWS := AABB(Vector3(-0.056, -0.003, -0.130), Vector3(0.112, 0.045, 0.072))
const HIND_PAWS := AABB(Vector3(-0.058, -0.003, 0.086), Vector3(0.116, 0.036, 0.068))

static var log_text := ""        ## how long the steps took when something had to be made


## Every mesh of the cat, unfolded (see CatBodyFur), and the two volumes for the fur as "strands" and "tufts" (list of images).
## What is in the cache is read on all cores. What is missing is made one after the other, and the triangle lists are worked out beside it.
static func parts() -> Dictionary:
	var nose_key := CatBodyFace.nose_text() + _own() + _text("res://src/cat/cat_body_face.gd")
	var makers := {"skin": [_skin, _key()], "coat": [_coat, _key()], "shadow": [_shadow, _key()], "hair": [_hair, _key()], "down": [_face_hair, _key()],
		"whiskers": [_whiskers, _key()], "nose": [_nose, nose_key], "extras": [_extras, _key() + _text("res://src/cat/cat_body_extras.gd")]}
	var out := {}
	var lock := Mutex.new()
	var put := func(title: String, v: Variant) -> void:
		lock.lock()
		out[title] = v
		lock.unlock()
	var jobs: Array[int] = []
	for title: String in makers:
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			var v: Variant = SdfMesher.held("cat_" + title, makers[title][1])
			if v != null: put.call(title, CatBodyFur.unfold(v)), true))
	for title: String in VOLUMES:
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			var v: Variant = SdfMesher.held("fur_" + title, CatBodyFur.volume_key(VOLUMES[title][1], VOLUMES[title][2]))
			if v != null: put.call(title, CatBodyFur.slices(v, VOLUMES[title][1])), true))
	_join(jobs)
	for title: String in VOLUMES:
		if out.has(title): continue
		var v: Array = VOLUMES[title]
		var data := CatBodyFur.bake(v[0], v[1], v[2])
		SdfMesher.hold("fur_" + title, CatBodyFur.volume_key(v[1], v[2]), data)
		out[title] = CatBodyFur.slices(data, v[1])
	for title: String in makers:
		if out.has(title): continue
		var part: Dictionary = makers[title][0].call()
		jobs.append(WorkerThreadPool.add_task(func() -> void:
			CatBodyFur.finish(part)
			SdfMesher.hold("cat_" + title, makers[title][1], part)
			put.call(title, CatBodyFur.unfold(part))))
	_join(jobs)
	_clean()
	return out


static func _join(jobs: Array[int]) -> void:
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	jobs.clear()


static func _text(script: String) -> String: return (load(script) as GDScript).source_code
static func _own() -> String: return "%d" % VERSION + _text("res://src/cat/cat_body_make.gd") + _text("res://src/cat/cat_body_hair.gd") + _text("res://src/cat/cat_body_fur.gd") + _text("res://src/gen/sdf_mesher.gd")
static func _key() -> String: return _source() + _own()


static func _source() -> String:
	return CatBodyBones.glsl() + CatBodyFace.EYE_SHAPE.code + CatBodyFace.MARKS.code + SHAPE.code


static var _tool: SdfMesher      ## made when something has to be built, shared by all parts so that the shape is compiled once

static func _mesher() -> SdfMesher:
	if _tool == null: _tool = SdfMesher.new(_source(), CatBodyBones.ORDER.size(), 5)
	return _tool


static func _clean() -> void:
	_arrays.clear()
	if _tool == null: return
	log_text = _tool.log_text
	_tool.free_all()
	_tool = null


static func _plain(a: Array) -> Dictionary: return CatBodyFur.pack(a, 1, func() -> PackedInt32Array: return a[Mesh.ARRAY_INDEX])


static func _skin() -> Dictionary:
	return _plain(_mesher().mesh({"bounds": SKIN_BOX, "cell": 0.0028, "triangles": 24000, "error": 0.0002, "detail": [
		{"bounds": HEAD_BOX, "cell": 0.0009, "triangles": 26000, "error": 0.00008, "detail": [
			{"bounds": EYE_BOX, "cell": 0.00045, "triangles": 16000, "error": 0.00003},
			{"bounds": MOUTH_BOX, "cell": 0.00030, "triangles": 12000, "error": 0.00004}]},
		{"bounds": FRONT_PAWS, "cell": 0.0011, "triangles": 9000, "error": 0.0001},
		{"bounds": HIND_PAWS, "cell": 0.0011, "triangles": 9000, "error": 0.0001}]}))


static var _arrays := []         ## one layer of the coat, for coat and shadow

static func _layer() -> Array:
	if _arrays.is_empty(): _arrays = _mesher().mesh({"part": 1, "bounds": SKIN_BOX, "cell": 0.0040, "triangles": 7000, "error": 0.0010, "detail": [
		{"bounds": HEAD_BOX, "cell": 0.0012, "triangles": 6500, "error": 0.00035, "detail": [
			{"bounds": EYE_BOX, "cell": 0.0008, "triangles": 7000, "error": 0.000025},      # small triangles, because the lids bend them
			{"bounds": MOUTH_BOX, "cell": 0.0006, "triangles": 1800, "error": 0.0002}]},
		{"bounds": FRONT_PAWS, "cell": 0.0017, "triangles": 1500, "error": 0.0004},
		{"bounds": HIND_PAWS, "cell": 0.0017, "triangles": 1500, "error": 0.0004}]})
	return _arrays


static func _coat() -> Dictionary: return coat(LAYERS)

## With fewer layers (web pack) they lie farther apart. Call close() after it.
static func coat(layers: int) -> Dictionary:
	var a := _layer().duplicate()
	var gap := CatBodyFur.GAP * LAYERS / layers
	var part := CatBodyFur.pack(a, layers, func() -> PackedInt32Array: return CatBodyFur.layer_ids(a, layers, gap), true)
	part.gap = gap
	return part

static func close() -> void: _clean()


## One layer of the coat alone casts the shadow.
static func _shadow() -> Dictionary: return _plain(_layer().duplicate())
static func _nose() -> Dictionary: return _plain(CatBodyFace.nose_arrays())


static func _hair() -> Dictionary:
	var m := _mesher()
	return _ribbons(SdfMesher.joined(CatBodyHair.roots(m, SKIN_BOX, HAIR_CELL), CatBodyHair.ear_tufts(m, 420)), HAIR_ROWS)


static func _face_hair() -> Dictionary: return _ribbons(CatBodyHair.roots(_mesher(), HEAD_BOX, FACE_CELL, 1), FACE_ROWS)
static func _whiskers() -> Dictionary: return _ribbons(CatBodyHair.whiskers(_mesher()), CatBodyHair.WHISKER_ROWS)


static func _ribbons(roots: Array, rows: int) -> Dictionary:
	return CatBodyFur.pack(roots, rows * 2, func() -> PackedInt32Array: return CatBodyFur.ribbon_ids(roots[Mesh.ARRAY_VERTEX].size(), rows))


static func _extras() -> Dictionary:
	var d := CatBodyExtras.make(_mesher())
	var part := _plain(d.mesh)
	d.erase("mesh")
	part.hang = d
	return part

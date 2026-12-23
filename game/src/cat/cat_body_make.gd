class_name CatBodyMake
extends RefCounted
## Makes the meshes of the cat from its shape (shaders/cat/shape.gdshaderinc) and keeps them in user://cache.

const VERSION := 1               ## raise it when the numbers in this file change, so that old results are thrown away
const SHAPE := preload("res://shaders/cat/shape.gdshaderinc")
const LAYERS := 32               ## of the coat
const HAIR_CELL := 0.0023        ## one longer hair for every cell of this size (metres)
const FACE_CELL := 0.00092       ## on the head the hairs are short and stand closer
const SKIN_BOX := AABB(Vector3(-0.09, -0.004, -0.30), Vector3(0.18, 0.372, 0.75))
const HEAD_BOX := AABB(Vector3(-0.066, 0.220, -0.272), Vector3(0.132, 0.132, 0.096))     ## places with small forms get a finer grid
const EYE_BOX := AABB(Vector3(-0.0315, 0.2765, -0.2500), Vector3(0.063, 0.0230, 0.0170))
const MOUTH_BOX := AABB(Vector3(-0.0180, 0.2655, -0.2652), Vector3(0.036, 0.0076, 0.0274))
const FRONT_PAWS := AABB(Vector3(-0.056, -0.003, -0.130), Vector3(0.112, 0.045, 0.072))
const HIND_PAWS := AABB(Vector3(-0.058, -0.003, 0.086), Vector3(0.116, 0.036, 0.068))

static var log_text := ""        ## how long the steps took when something had to be made


static func skin() -> Array: return SdfMesher.kept("cat_skin", _key(), _skin)
static func nose() -> Array: return SdfMesher.kept("cat_nose", CatBodyFace.nose_text() + _own(), CatBodyFace.nose_arrays)
static func hair() -> Array: return SdfMesher.kept("cat_hair", _key() + _text("res://src/cat/cat_body_hair.gd"), _hair)
static func whiskers() -> Array: return SdfMesher.kept("cat_whiskers", _key() + _text("res://src/cat/cat_body_hair.gd"), _whiskers)
static func face_hair() -> Array: return SdfMesher.kept("cat_down", _key() + _text("res://src/cat/cat_body_hair.gd"), _face_hair)

## Collar, claws, teeth, tongue: see CatBodyExtras.make
static func extras() -> Dictionary: return SdfMesher.kept("cat_extras", _key() + _text("res://src/cat/cat_body_extras.gd"), func() -> Dictionary: return CatBodyExtras.make(_mesher()))

## [arrays of one layer, triangles of all layers]
static func coat() -> Array: return SdfMesher.kept("cat_coat", _key(), _coat)


static func _text(script: String) -> String: return (load(script) as GDScript).source_code
static func _own() -> String: return "%d %s %s" % [VERSION, _text("res://src/cat/cat_body_make.gd"), _text("res://src/gen/sdf_mesher.gd")]
static func _key() -> String: return _source() + _own()


static func _source() -> String:
	return CatBodyBones.glsl() + CatBodyFace.EYE_SHAPE.code + CatBodyFace.MARKS.code + SHAPE.code


static var _tool: SdfMesher      ## made when something has to be built, shared by all parts so that the shape is compiled once

static func _mesher() -> SdfMesher:
	if _tool == null: _tool = SdfMesher.new(_source(), CatBodyBones.ORDER.size(), 5)
	return _tool


## Call it when all parts are made.
static func finish() -> void:
	if _tool == null: return
	log_text = _tool.log_text
	_tool.free_all()
	_tool = null


static func _skin() -> Array:
	var m := _mesher()
	return m.mesh({"bounds": SKIN_BOX, "cell": 0.0028, "triangles": 24000, "error": 0.0002, "detail": [
		{"bounds": HEAD_BOX, "cell": 0.0009, "triangles": 26000, "error": 0.00008, "detail": [
			{"bounds": EYE_BOX, "cell": 0.00045, "triangles": 16000, "error": 0.00003},
			{"bounds": MOUTH_BOX, "cell": 0.00030, "triangles": 12000, "error": 0.00004}]},
		{"bounds": FRONT_PAWS, "cell": 0.0011, "triangles": 9000, "error": 0.0001},
		{"bounds": HIND_PAWS, "cell": 0.0011, "triangles": 9000, "error": 0.0001}]})


static func _coat() -> Array:
	var m := _mesher()
	var a := m.mesh({"part": 1, "bounds": SKIN_BOX, "cell": 0.0040, "triangles": 7000, "error": 0.0010, "detail": [
		{"bounds": HEAD_BOX, "cell": 0.0012, "triangles": 6500, "error": 0.00035, "detail": [
			{"bounds": EYE_BOX, "cell": 0.0008, "triangles": 7000, "error": 0.000025},      # small triangles, because the lids bend them
			{"bounds": MOUTH_BOX, "cell": 0.0006, "triangles": 1800, "error": 0.0002}]},
		{"bounds": FRONT_PAWS, "cell": 0.0017, "triangles": 1500, "error": 0.0004},
		{"bounds": HIND_PAWS, "cell": 0.0017, "triangles": 1500, "error": 0.0004}]})
	return [a, CatBodyFur.layer_ids(a[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_VERTEX].size(), LAYERS)]


static func _hair() -> Array:
	var m := _mesher()
	var a := CatBodyHair.roots(m, SKIN_BOX, HAIR_CELL)
	a = SdfMesher.joined(a, CatBodyHair.ear_tufts(m, 420))
	return a


static func _whiskers() -> Array:
	var m := _mesher()
	var a := CatBodyHair.whiskers(m)
	return a


static func _face_hair() -> Array:
	return CatBodyHair.roots(_mesher(), HEAD_BOX, FACE_CELL, 1)

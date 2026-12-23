class_name CatBodyMake
extends RefCounted
## Makes the meshes of the cat from its shape (shaders/cat/shape.gdshaderinc) and keeps them in user://cache.

const VERSION := 1               ## raise it when the numbers in this file change, so that old results are thrown away
const SHAPE := preload("res://shaders/cat/shape.gdshaderinc")
const LAYERS := 32               ## of the coat
const HAIR_CELL := 0.0023        ## one longer hair for every cell of this size (metres)
const FACE_CELL := 0.00092       ## on the head the hairs are short and stand closer
const HAIR_ROWS := 4             ## cross lines of a ribbon
const FACE_ROWS := 3
const SKIN_BOX := AABB(Vector3(-0.09, -0.004, -0.30), Vector3(0.18, 0.372, 0.75))
const HEAD_BOX := AABB(Vector3(-0.066, 0.220, -0.272), Vector3(0.132, 0.132, 0.096))     ## places with small forms get a finer grid
const EYE_BOX := AABB(Vector3(-0.0315, 0.2765, -0.2500), Vector3(0.063, 0.0230, 0.0170))
const MOUTH_BOX := AABB(Vector3(-0.0180, 0.2655, -0.2652), Vector3(0.036, 0.0076, 0.0274))
const FRONT_PAWS := AABB(Vector3(-0.056, -0.003, -0.130), Vector3(0.112, 0.045, 0.072))
const HIND_PAWS := AABB(Vector3(-0.058, -0.003, 0.086), Vector3(0.116, 0.036, 0.068))

static var log_text := ""        ## how long the steps took when something had to be made


# Every part is one surface in the format of CatBodyFur.pack.
static func skin() -> Dictionary: return SdfMesher.kept("cat_skin", _key(), _skin)
static func coat() -> Dictionary: return SdfMesher.kept("cat_coat", _key(), _coat)
static func hair() -> Dictionary: return SdfMesher.kept("cat_hair", _key(), _hair)
static func face_hair() -> Dictionary: return SdfMesher.kept("cat_down", _key(), _face_hair)
static func whiskers() -> Dictionary: return SdfMesher.kept("cat_whiskers", _key(), _whiskers)
static func nose() -> Dictionary: return SdfMesher.kept("cat_nose", CatBodyFace.nose_text() + _own(), func() -> Dictionary: return _plain(CatBodyFace.nose_arrays()))

## Collar, claws, teeth, tongue: see CatBodyExtras.make
static func extras() -> Dictionary: return SdfMesher.kept("cat_extras", _key() + _text("res://src/cat/cat_body_extras.gd"), _extras)


static func _text(script: String) -> String: return (load(script) as GDScript).source_code
static func _own() -> String: return "%d" % VERSION + _text("res://src/cat/cat_body_make.gd") + _text("res://src/cat/cat_body_hair.gd") + _text("res://src/cat/cat_body_fur.gd") + _text("res://src/gen/sdf_mesher.gd")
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


static func _plain(a: Array) -> Dictionary: return CatBodyFur.pack(a, 1, a[Mesh.ARRAY_INDEX])


static func _skin() -> Dictionary:
	return _plain(_mesher().mesh({"bounds": SKIN_BOX, "cell": 0.0028, "triangles": 24000, "error": 0.0002, "detail": [
		{"bounds": HEAD_BOX, "cell": 0.0009, "triangles": 26000, "error": 0.00008, "detail": [
			{"bounds": EYE_BOX, "cell": 0.00045, "triangles": 16000, "error": 0.00003},
			{"bounds": MOUTH_BOX, "cell": 0.00030, "triangles": 12000, "error": 0.00004}]},
		{"bounds": FRONT_PAWS, "cell": 0.0011, "triangles": 9000, "error": 0.0001},
		{"bounds": HIND_PAWS, "cell": 0.0011, "triangles": 9000, "error": 0.0001}]}))


static func _coat() -> Dictionary:
	var a := _mesher().mesh({"part": 1, "bounds": SKIN_BOX, "cell": 0.0040, "triangles": 7000, "error": 0.0010, "detail": [
		{"bounds": HEAD_BOX, "cell": 0.0012, "triangles": 6500, "error": 0.00035, "detail": [
			{"bounds": EYE_BOX, "cell": 0.0008, "triangles": 7000, "error": 0.000025},      # small triangles, because the lids bend them
			{"bounds": MOUTH_BOX, "cell": 0.0006, "triangles": 1800, "error": 0.0002}]},
		{"bounds": FRONT_PAWS, "cell": 0.0017, "triangles": 1500, "error": 0.0004},
		{"bounds": HIND_PAWS, "cell": 0.0017, "triangles": 1500, "error": 0.0004}]})
	return CatBodyFur.pack(a, LAYERS, CatBodyFur.layer_ids(a[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_VERTEX].size(), LAYERS))


static func _hair() -> Dictionary:
	var m := _mesher()
	return _ribbons(SdfMesher.joined(CatBodyHair.roots(m, SKIN_BOX, HAIR_CELL), CatBodyHair.ear_tufts(m, 420)), HAIR_ROWS)


static func _face_hair() -> Dictionary: return _ribbons(CatBodyHair.roots(_mesher(), HEAD_BOX, FACE_CELL, 1), FACE_ROWS)
static func _whiskers() -> Dictionary: return _ribbons(CatBodyHair.whiskers(_mesher()), CatBodyHair.WHISKER_ROWS)


static func _ribbons(roots: Array, rows: int) -> Dictionary:
	return CatBodyFur.pack(roots, rows * 2, CatBodyFur.ribbon_ids(roots[Mesh.ARRAY_VERTEX].size(), rows))


static func _extras() -> Dictionary:
	var d := CatBodyExtras.make(_mesher())
	d.mesh = _plain(d.mesh)
	return d

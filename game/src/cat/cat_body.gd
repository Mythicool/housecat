class_name CatBody
extends Node3D
## The looks of the cat: skeleton, skin, coat, eyes. No movement of its own, see docs/ARCHITECTURE.md for the contract.
## Motion code turns the bones of "skel" and sets the values below every frame.

const SHAPE := preload("res://shaders/cat/shape.gdshaderinc")
const LAYERS := 32
const SKIN_BOX := AABB(Vector3(-0.09, -0.004, -0.30), Vector3(0.18, 0.372, 0.75))
const HEAD_BOX := AABB(Vector3(-0.066, 0.246, -0.272), Vector3(0.132, 0.106, 0.096))     ## places with small forms get a finer grid
const FRONT_PAWS := AABB(Vector3(-0.056, -0.003, -0.130), Vector3(0.112, 0.045, 0.072))
const HIND_PAWS := AABB(Vector3(-0.058, -0.003, 0.086), Vector3(0.116, 0.036, 0.068))

var skel: Skeleton3D
var pupil := 0.35                ## 0 thin slit .. 1 wide open circle
var lids := 0.0                  ## -0.3 wide open, 0 normal, 1 closed
var wink := Vector2.ZERO         ## added to lids: left, right
var puff := 0.0                  ## 0 calm .. 1 every hair stands up
var wet := 0.0
var breath := 0.0                ## 0 empty .. 1 full

var gaze := Vector2.ZERO         ## where the eyes look from the middle: x to the right, y up, radians
var jaw := 0.0                   ## 0 shut .. 1 a full yawn

var skin: MeshInstance3D
var coat: MeshInstance3D
var nose: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _eye_mats: Array[ShaderMaterial] = []
var log_text := ""
var _mats: Array[ShaderMaterial] = []
var _head := 0
var _head_rest := Transform3D.IDENTITY


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children(): c.free()
	_mats.clear()
	log_text = ""
	skel = CatBodyBones.build()
	add_child(skel)
	_head = skel.find_bone("head")
	_head_rest = skel.get_bone_global_rest(_head).affine_inverse()
	var key := _source()
	var skin_arrays: Array = SdfMesher.kept("cat_skin", key + str(SKIN_BOX), _make_skin)
	var base: Array = SdfMesher.kept("cat_coat", key + str(LAYERS), _make_coat)
	var points: int = base[Mesh.ARRAY_VERTEX].size() / LAYERS
	skin = _instance("Skin", skin_arrays, "res://shaders/cat/skin.gdshader")
	coat = _instance("Coat", base, "res://shaders/cat/fur.gdshader")
	coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f: ShaderMaterial = coat.material_override
	f.set_shader_parameter("points", points)
	f.set_shader_parameter("layers", float(LAYERS))
	f.set_shader_parameter("strands", CatBodyFur.volume(1, 128, 24))
	f.set_shader_parameter("tufts", CatBodyFur.volume(2, 64, 16))
	nose = _instance("Nose", SdfMesher.kept("cat_nose", CatBodyFace.nose_text(), CatBodyFace.nose_arrays), "res://shaders/cat/nose.gdshader")
	_eyes.clear()
	_eye_mats.clear()
	var ball := CatBodyFace.eyeball()
	for side in [-1.0, 1.0]:
		var holder := BoneAttachment3D.new()
		skel.add_child(holder)
		holder.bone_name = "eye_l" if side < 0.0 else "eye_r"
		var e := MeshInstance3D.new()
		e.mesh = ball
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/cat/eye.gdshader")
		m.set_shader_parameter("side", side)
		e.material_override = m
		holder.add_child(e)
		_eyes.append(e)
		_eye_mats.append(m)
	_process(0.0)


func _process(_delta: float) -> void:
	for i in 2:
		var turn := Vector2(gaze.x - 0.03 * (i * 2 - 1), gaze.y)
		_eyes[i].basis = Basis.from_euler(Vector3(turn.y, -turn.x, 0.0))
		_eye_mats[i].set_shader_parameter("pupil", clampf(pupil, 0.0, 1.0))
		_eye_mats[i].set_shader_parameter("look", turn)
		_eye_mats[i].set_shader_parameter("shut", lids + wink[i])
	var j := skel.find_bone("jaw")
	skel.set_bone_pose_rotation(j, Quaternion(Vector3.RIGHT, -jaw * 0.85))
	var now := skel.get_bone_global_pose(_head) * _head_rest
	for m in _mats:
		m.set_shader_parameter("head_now", now)
		m.set_shader_parameter("lids", Vector2(lids, lids) + wink)
		m.set_shader_parameter("breath", breath)
		m.set_shader_parameter("puff", puff)
		m.set_shader_parameter("wet", wet)


func _instance(title: String, arrays: Array, shader: String) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, SdfMesher.flags())
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	mi.material_override = m
	_mats.append(m)
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = skel.create_skin_from_rest_transforms()
	return mi


func _source() -> String:
	return CatBodyBones.glsl() + CatBodyFace.EYE_SHAPE.code + CatBodyFace.MARKS.code + SHAPE.code


func _mesher(defines := "#define PART 0") -> SdfMesher:
	return SdfMesher.new(_source(), CatBodyBones.ORDER.size(), defines)


func _make_skin() -> Array:
	var m := _mesher()
	var a := m.mesh({"bounds": SKIN_BOX, "cell": 0.0028, "triangles": 24000, "error": 0.0002, "detail": [
		{"bounds": HEAD_BOX, "cell": 0.0009, "triangles": 26000, "error": 0.00008},
		{"bounds": FRONT_PAWS, "cell": 0.0011, "triangles": 9000, "error": 0.0001},
		{"bounds": HIND_PAWS, "cell": 0.0011, "triangles": 9000, "error": 0.0001}]})
	log_text += "skin: " + m.log_text + "\n"
	m.free_all()
	return _with_jaw(a, 0.0008, 5000, 0.00008)


func _make_coat() -> Array:
	var m := _mesher()
	var a := m.mesh({"bounds": SKIN_BOX, "cell": 0.0040, "triangles": 7000, "error": 0.0010, "detail": [
		{"bounds": HEAD_BOX, "cell": 0.0012, "triangles": 6500, "error": 0.00035},
		{"bounds": FRONT_PAWS, "cell": 0.0017, "triangles": 1500, "error": 0.0004},
		{"bounds": HIND_PAWS, "cell": 0.0017, "triangles": 1500, "error": 0.0004}]})
	log_text += "coat: " + m.log_text + "\n"
	m.free_all()
	return CatBodyFur.layered(_with_jaw(a, 0.0012, 1000, 0.0003), LAYERS)


## The lower jaw is a shape of its own, so that it can open. It ends inside the cheeks.
func _with_jaw(a: Array, cell: float, triangles: int, error: float) -> Array:
	var m := _mesher("#define PART 1")
	var at := CatBodyBones.joint("eye_r") * Vector3(0, 1, 1)
	var b := m.mesh({"bounds": AABB(at + Vector3(-0.034, -0.042, -0.032), Vector3(0.068, 0.034, 0.050)), "cell": cell, "triangles": triangles, "error": error})
	log_text += "jaw: " + m.log_text + "\n"
	m.free_all()
	return SdfMesher.joined(a, b)

class_name CatBody
extends Node3D
## The looks of the cat: skeleton, skin, coat, eyes. No movement of its own, see docs/ARCHITECTURE.md for the contract.
## Motion code turns the bones of "skel" and sets the values below every frame.

const SHAPE := preload("res://shaders/cat/shape.gdshaderinc")
const EYE_SHAPE := preload("res://shaders/cat/eye_shape.gdshaderinc")
const LAYERS := 32
const SKIN_BOX := AABB(Vector3(-0.09, -0.004, -0.30), Vector3(0.18, 0.372, 0.75))

var skel: Skeleton3D
var pupil := 0.35                ## 0 thin slit .. 1 wide open circle
var lids := 0.0                  ## -0.3 wide open, 0 normal, 1 closed
var wink := Vector2.ZERO         ## added to lids: left, right
var puff := 0.0                  ## 0 calm .. 1 every hair stands up
var wet := 0.0
var breath := 0.0                ## 0 empty .. 1 full

var skin: MeshInstance3D
var coat: MeshInstance3D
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
	_process(0.0)


func _process(_delta: float) -> void:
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
	return CatBodyBones.glsl() + EYE_SHAPE.code + SHAPE.code


func _mesher(defines := "#define PART 0") -> SdfMesher:
	return SdfMesher.new(_source(), CatBodyBones.ORDER.size(), defines)


func _make_skin() -> Array:
	var m := _mesher()
	var a := m.mesh({"bounds": SKIN_BOX, "cell": 0.0025, "fine": [["z", -0.30, -0.19, 0.0010], ["y", 0.24, 0.37, 0.0010], ["y", 0.0, 0.02, 0.0014]], "triangles": 60000, "error": 0.00012})
	log_text += "skin: " + m.log_text + "\n"
	m.free_all()
	return a


func _make_coat() -> Array:
	var m := _mesher()
	var a := m.mesh({"bounds": SKIN_BOX, "cell": 0.0030, "fine": [["z", -0.30, -0.19, 0.0013], ["y", 0.24, 0.37, 0.0013]], "triangles": 15000, "error": 0.0006})
	log_text += "coat: " + m.log_text + "\n"
	m.free_all()
	return CatBodyFur.layered(a, LAYERS)

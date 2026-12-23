class_name CatBody
extends Node3D
## The looks of the cat: skeleton, skin, coat, eyes. No movement of its own, see docs/ARCHITECTURE.md for the contract.
## Motion code turns the bones of "skel" and sets the values below every frame.


var skel: Skeleton3D
var pupil := 0.45                ## 0 thin slit .. 1 wide open circle
var lids := 0.0                  ## -0.3 wide open, 0 normal, 1 closed
var wink := Vector2.ZERO         ## added to lids: left, right
var puff := 0.0                  ## 0 calm .. 1 every hair stands up
var wet := 0.0
var breath := 0.0                ## 0 empty .. 1 full

var gaze := Vector2.ZERO         ## where the eyes look from the middle: x to the right, y up, radians
var whiskers := 0.0              ## -1 flat along the cheeks, 0 at ease, 1 pushed ahead
var jaw := 0.0                   ## 0 shut .. 1 a full yawn

var skin: MeshInstance3D
var coat: MeshInstance3D
var nose: MeshInstance3D
var hairs: MeshInstance3D        ## longer hairs that make the edge of the coat soft
var down: MeshInstance3D         ## short hairs of the head
var whisker_mesh: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _eye_mats: Array[ShaderMaterial] = []
var _mats: Array[ShaderMaterial] = []
var _head := 0
var _head_rest := Transform3D.IDENTITY


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children(): c.free()
	_mats.clear()
	skel = CatBodyBones.build()
	add_child(skel)
	_head = skel.find_bone("head")
	_head_rest = skel.get_bone_global_rest(_head).affine_inverse()
	skin = _instance("Skin", CatBodyMake.skin(), "res://shaders/cat/skin.gdshader")
	var strands := CatBodyFur.volume(1, 128, 24)
	var tufts := CatBodyFur.volume(2, 64, 16)
	var one := CatBodyMake.coat()
	var layered := CatBodyFur.copies(one[0], CatBodyMake.LAYERS)
	layered[Mesh.ARRAY_INDEX] = one[1]
	coat = _instance("Coat", layered, "res://shaders/cat/fur.gdshader")
	_give(coat, {"points": one[0][Mesh.ARRAY_VERTEX].size(), "layers": float(CatBodyMake.LAYERS), "strands": strands, "tufts": tufts})
	hairs = _hairs("Hairs", CatBodyMake.hair(), 5, tufts)
	down = _hairs("Down", CatBodyMake.face_hair(), 4, tufts)
	coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var whisk := CatBodyMake.whiskers()
	whisker_mesh = _instance("Whiskers", CatBodyHair.ribbons(whisk, CatBodyHair.WHISKER_ROWS), "res://shaders/cat/whisker.gdshader")
	_give(whisker_mesh, {"points": whisk[Mesh.ARRAY_VERTEX].size(), "rows": CatBodyHair.WHISKER_ROWS})
	whisker_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nose = _instance("Nose", CatBodyMake.nose(), "res://shaders/cat/nose.gdshader")
	CatBodyMake.finish()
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
	_give(whisker_mesh, {"forward": clampf(whiskers, -1.0, 1.0)})
	var j := skel.find_bone("jaw")
	skel.set_bone_pose_rotation(j, Quaternion(Vector3.RIGHT, -jaw * 0.85))
	var now := skel.get_bone_global_pose(_head) * _head_rest
	for m in _mats:
		m.set_shader_parameter("head_now", now)
		m.set_shader_parameter("lids", Vector2(lids, lids) + wink)
		m.set_shader_parameter("breath", breath)
		m.set_shader_parameter("puff", puff)
		m.set_shader_parameter("wet", wet)


## Ribbons for single hairs. rows: cross lines of one ribbon.
func _hairs(title: String, roots: Array, rows: int, tufts: Texture3D) -> MeshInstance3D:
	var mi := _instance(title, CatBodyHair.ribbons(roots, rows), "res://shaders/cat/hair.gdshader")
	_give(mi, {"points": roots[Mesh.ARRAY_VERTEX].size(), "rows": rows, "tufts": tufts})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _give(m: MeshInstance3D, values: Dictionary) -> void:
	for k: String in values: (m.material_override as ShaderMaterial).set_shader_parameter(k, values[k])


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

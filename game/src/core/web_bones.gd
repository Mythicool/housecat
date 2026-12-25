class_name WebBones extends RefCounted
## Browser version: a mesh follows a skeleton without the engine bending it, see shaders/web_bones.gdshaderinc. One small picture for each skeleton holds its bones, all meshes on it share it.

const BIG := AABB(Vector3(-1.6, -1.6, -1.6), Vector3(3.2, 3.8, 3.2))          ## the engine does not know where the bent mesh is

var _skel: Skeleton3D
var _binds: Array[Transform3D] = []
var _rows := PackedFloat32Array()
var _image: Image
var _tex: ImageTexture


## The mesh has a ShaderMaterial as override whose shader begins vertex() with WEB_BONES.
static func follow(mi: MeshInstance3D, skel: Skeleton3D, skin: Skin) -> void:
	var w: WebBones = skel.get_meta(&"web_bones") if skel.has_meta(&"web_bones") else null
	if w == null:
		w = WebBones.new()
		w._begin(skel, skin)
		skel.set_meta(&"web_bones", w)
	mi.custom_aabb = BIG
	var m := mi.material_override as ShaderMaterial
	m.set_shader_parameter(&"bones", w._tex)
	m.set_shader_parameter(&"own_bones", 1.0)


func _begin(skel: Skeleton3D, skin: Skin) -> void:
	_skel = skel
	for i in skin.get_bind_count(): _binds.append(skin.get_bind_pose(i))          # bind i belongs to bone i, see CatBodyBones.binds and HumanBones.binds
	_rows.resize(_binds.size() * 12)
	_fill()
	_image = Image.create_from_data(_binds.size() * 3, 1, false, Image.FORMAT_RGBAF, _rows.to_byte_array())
	_tex = ImageTexture.create_from_image(_image)
	skel.skeleton_updated.connect(_write)


func _fill() -> void:
	var k := 0
	for i in _binds.size():
		var t := _skel.get_bone_global_pose(i) * _binds[i]
		var b := t.basis
		var o := t.origin
		_rows[k] = b.x.x
		_rows[k + 1] = b.y.x
		_rows[k + 2] = b.z.x
		_rows[k + 3] = o.x
		_rows[k + 4] = b.x.y
		_rows[k + 5] = b.y.y
		_rows[k + 6] = b.z.y
		_rows[k + 7] = o.y
		_rows[k + 8] = b.x.z
		_rows[k + 9] = b.y.z
		_rows[k + 10] = b.z.z
		_rows[k + 11] = o.z
		k += 12


func _write() -> void:
	_fill()
	_image.set_data(_binds.size() * 3, 1, false, Image.FORMAT_RGBAF, _rows.to_byte_array())
	_tex.update(_image)

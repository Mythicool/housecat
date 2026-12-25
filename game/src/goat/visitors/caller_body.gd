class_name CallerBody
extends HumanBody
## The looks of somebody who rang the bell: a HumanBody with meshes of its own (CallerMake). The face moves like Robin's.
##   who       &"pat" (the plumber) or &"alex" (the guest). Set it before the body enters the tree
##   coated    Alex: with the coat on            capped   Pat: the flat cap is on his head. cap_node is the cap, it can hang elsewhere
##   wet       0 .. 1 after the pipe has spoken   add_fur(at)   gray hairs of a cat on the cloth

const MOST_FUR := 24

var who: StringName = &"pat"
var coated := false: set = _set_coat
var capped := true: set = _set_cap
var wet := 0.0
var furs: Array[Vector4] = []    ## middle in the rest pose (mm), size (mm)
var cap_node: MeshInstance3D

static var _parts := {}          ## name -> ArrayMesh


## All meshes of both people. The first time on a computer it takes a while, then they come from the cache.
static func meshes() -> Dictionary:
	if _parts.is_empty():
		var p := CallerMake.parts()
		for k: String in p: _parts[k] = HumanMake.mesh(p[k])
	return _parts


func build() -> void:
	for c in get_children(): c.free()
	skel = HumanBones.build()
	add_child(skel)
	_head = HumanBones.id("head")
	var p := meshes()
	var pat := who == &"pat"
	skin = _instance("Skin", p["%s_skin" % who], "skin")
	clothes = _instance("Clothes", p["%s_wear" % who], "cloth")
	clothes.material_override = cloth_mat()
	hair = _instance("Hair", p["%s_hair" % who], "hair")
	extras = _instance("Extras", p.extras, "extras")
	eyes = _instance("Eyes", p.eyes, "eye")
	glass = _instance("Glass", p.glass, "glass")
	shade = _instance("Shade", p["%s_shade" % who], "shadow")
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if pat:
		cap_node = _instance("Cap", p.pat_cap, "cloth")
		cap_node.material_override = clothes.material_override
	var s := skin.material_override as ShaderMaterial
	var h := hair.material_override as ShaderMaterial
	if pat:
		s.set_shader_parameter("skin_tone", Color(0.83, 0.60, 0.48))
		s.set_shader_parameter("blush", Color(0.82, 0.32, 0.25))
		s.set_shader_parameter("freckles", 0.15)
		s.set_shader_parameter("hair_tone", Color(0.36, 0.32, 0.28))
		h.set_shader_parameter("dark", Color(0.190, 0.155, 0.125))
		h.set_shader_parameter("tips", Color(0.470, 0.430, 0.390))
		h.set_shader_parameter("brow_tone", Color(0.200, 0.160, 0.125))
	else:
		s.set_shader_parameter("skin_tone", Color(0.77, 0.575, 0.47))
		s.set_shader_parameter("blush", Color(0.74, 0.42, 0.36))
		s.set_shader_parameter("freckles", 0.0)
		s.set_shader_parameter("hair_tone", Color(-0.42, -0.17, -0.08))          # the skin lets 5 % of itself through its paint: brown below black hair. This takes it away
		h.set_shader_parameter("dark", Color(0.020, 0.018, 0.020))
		h.set_shader_parameter("tips", Color(0.075, 0.066, 0.068))
		h.set_shader_parameter("brow_tone", Color(0.040, 0.034, 0.034))
	_last.clear()
	_gaze = Vector2.INF
	_nails()
	for m: MeshInstance3D in [extras, glass]: _give(m, {"glasses_on": 0.0, "watch_on": 0.0})
	outfit = "work" if pat else "day"
	smile = 0.25 if pat else 0.0
	_set_coat(coated)
	_set_cap(capped)
	_show_fur()
	_process(0.0)


static func cloth_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/callers.gdshader")
	for j: String in ["upperarm", "forearm", "hand", "thigh", "shin", "foot"]: m.set_shader_parameter("j_" + j, HumanBones.joint(j + "_r") * 1000.0)
	return m


func _set_coat(v: bool) -> void:
	coated = v
	if clothes == null or who != &"alex": return
	clothes.mesh = meshes().alex_coat if v else meshes().alex_wear
	shade.mesh = meshes().alex_coat_shade if v else meshes().alex_shade


func _set_cap(v: bool) -> void:
	capped = v
	if cap_node: cap_node.visible = v


func wear(_what: String) -> void: pass
func _hard() -> void: pass


func _process(delta: float) -> void:
	super(delta)
	_give(clothes, {"wet": wet})


## at: place in the world on the cloth. Finds the point of the rest pose that is there now, by the bone.
func add_fur(at: Vector3, bone: String, size := 52.0) -> void:
	var i := HumanBones.id(bone)
	var local := (skel.global_transform * skel.get_bone_global_pose(i)).affine_inverse() * at
	put_fur((HumanBones.joint(bone) + local) * 1000.0, size)


## at: millimetres in the rest pose.
func put_fur(at: Vector3, size := 52.0) -> void:
	for k in furs.size():                         # on the same place it only gets thicker
		if Vector3(furs[k].x, furs[k].y, furs[k].z).distance_to(at) < 26.0:
			furs[k].w = minf(furs[k].w + 14.0, 96.0)
			_show_fur()
			return
	if furs.size() >= MOST_FUR: furs.pop_front()
	furs.append(Vector4(at.x, at.y, at.z, size))
	_show_fur()


func _show_fur() -> void:
	if clothes == null: return
	var list := furs.duplicate()
	while list.size() < MOST_FUR: list.append(Vector4.ZERO)
	(clothes.material_override as ShaderMaterial).set_shader_parameter("fur", list)

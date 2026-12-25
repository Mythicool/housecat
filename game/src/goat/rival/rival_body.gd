class_name RivalBody
extends CatBody
## The looks of a second cat, see SecondCat. look:
##   rival     fat, orange, with a notch in the ear and only eight layers of fur (RivalMake). It has no collar, nobody owns it
##   smokey    the cat of the player exactly as it looks at this moment, with its coat and collar. It shares all meshes, so it is there at once
## seen: the picture layer of what one sees. casts: the layer of what throws the shadow. Lamps that leave that layer out are not drawn again when this cat moves (Rivals.lamps).

const COAT := {fur_color = Color(0.700, 0.420, 0.205), fur_dark = Color(0.500, 0.235, 0.085), fur_pale = Color(0.905, 0.765, 0.585), fur_under = Color(0.840, 0.640, 0.425),
	stripes = 0.92, white = 0.0, skin = Color(0.300, 0.195, 0.180), nose = Color(0.700, 0.400, 0.350)}
const IRIS := {iris_inner = Color(0.520, 0.300, 0.075), iris_middle = Color(0.655, 0.430, 0.115), iris_outer = Color(0.415, 0.235, 0.060)}
const FAR := {"Hairs": 7.0, "Down": 3.0, "Whiskers": 4.0, "Extras": 4.0}          ## metres from which on nobody can see these

var look: StringName = &"rival"
var seen := 1
var casts := 1


## The body of the player, if there is one to copy from.
static func first() -> CatBody:
	return World.cat.get_meta("body") as CatBody if is_instance_valid(World.cat) and World.cat.has_meta("body") else null


func build() -> void:
	var from := first()
	var fat := RivalMake.meshes() if look == &"rival" else {}
	if from == null:
		super()
		if look == &"rival" and not fat.is_empty(): _fatten(fat)
	else: _copy(from, fat)
	if look == &"rival":
		for s in find_children("Sole_*", "", true, false): s.queue_free()          # its paws stand in the snow
		collar = false
		for m in _eye_mats: for k: String in IRIS: m.set_shader_parameter(k, IRIS[k])
		for title: String in FAR:
			var g := skel.get_node(title) as GeometryInstance3D
			g.visibility_range_end = FAR[title]
			g.visibility_range_end_margin = 0.3
	_dye()
	_layers()
	_process(0.0)


## The same nodes as CatBody.build makes, with the meshes and the materials of a cat that is already there.
func _copy(from: CatBody, fat: Dictionary) -> void:
	for c in get_children(): c.free()
	_mats.clear()
	skel = CatBodyBones.build()
	add_child(skel)
	for b in ["head", "jaw", "ear_l", "ear_r"]: _bone[b] = skel.find_bone(b)
	_head_rest = CatBodyBones.unbind(_bone.head)
	for title: String in ["Skin", "Coat", "Shadow", "Hairs", "Down", "Whiskers", "Nose", "Extras"]:
		var old := from.skel.get_node(title) as MeshInstance3D
		var i := MeshInstance3D.new()
		i.name = title
		i.mesh = old.mesh
		i.skin = old.skin
		i.extra_cull_margin = old.extra_cull_margin
		i.cast_shadow = old.cast_shadow
		i.material_override = _own(old.material_override)
		_mats.append(i.material_override)
		skel.add_child(i)
		i.skeleton = NodePath("..")
	skin = skel.get_node("Skin")
	coat = skel.get_node("Coat")
	hairs = skel.get_node("Hairs")
	down = skel.get_node("Down")
	whisker_mesh = skel.get_node("Whiskers")
	nose = skel.get_node("Nose")
	extras = skel.get_node("Extras")
	_hang = from._hang
	bell = MeshInstance3D.new()
	bell.name = "Bell"
	bell.mesh = from.bell.mesh
	bell.material_override = extras.material_override
	bell.top_level = true
	add_child(bell)
	_eyes.clear()
	_eye_mats.clear()
	for k in 2:
		var holder := BoneAttachment3D.new()
		skel.add_child(holder)
		holder.bone_name = "eye_l" if k == 0 else "eye_r"
		var e := MeshInstance3D.new()
		e.mesh = from._eyes[k].mesh
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.material_override = _own(from._eye_mats[k])
		holder.add_child(e)
		_eyes.append(e)
		_eye_mats.append(e.material_override as ShaderMaterial)
	if not fat.is_empty(): _fatten(fat)
	coat_name = from.coat_name
	collar = from.collar
	_wear()


## Takes over how the cat of the player looks now (coat, collar, snow in the fur). A copy that waits in the pool needs it.
func dress() -> void:
	var from := first()
	if from == null or look != &"smokey" or not is_instance_valid(skel): return
	_mats.clear()
	for title: String in ["Skin", "Coat", "Shadow", "Hairs", "Down", "Whiskers", "Nose", "Extras"]:
		var i := skel.get_node(title) as MeshInstance3D
		i.material_override = _own((from.skel.get_node(title) as MeshInstance3D).material_override)
		_mats.append(i.material_override)
	for k in 2:
		_eyes[k].material_override = _own(from._eye_mats[k])
		_eye_mats[k] = _eyes[k].material_override
	bell.material_override = extras.material_override
	coat_name = from.coat_name
	collar = from.collar


## A material of its own. What the player's cat is going through at this moment (a gap under a door, the eye of the camera close by) does not come along.
static func _own(m: Material) -> ShaderMaterial:
	var n := m.duplicate() as ShaderMaterial
	for k: String in ["flat_gap", "arm"]: n.set_shader_parameter(k, Vector4.ZERO)
	n.set_shader_parameter("lens_a", Vector3(0.0, -90.0, 0.0))
	n.set_shader_parameter("lens_b", Vector3(0.0, -90.0, 0.1))
	return n


func _fatten(fat: Dictionary) -> void:
	for t: Array in [["Skin", "skin"], ["Coat", "coat"], ["Shadow", "shadow"], ["Hairs", "hair"], ["Down", "down"]]:
		var i := skel.get_node(NodePath(t[0])) as MeshInstance3D
		var part: Array = fat[t[1]]
		i.mesh = part[0]
		if t[1] == "hair" or t[1] == "down": _give(i, {"points": part[1], "rows": int(part[2]) / 2})
	var c := coat.material_override as ShaderMaterial
	c.shader = RivalMake.fur()
	_give(coat, {"points": fat.coat[1], "layers": float(RivalMake.LAYERS), "gap": RivalMake.GAP})


func _dye() -> void:
	if look != &"rival":
		if first() == null: super()
		return
	for m in _mats: for k: String in COAT: m.set_shader_parameter(k, COAT[k])
	_give(skin, {"skin_dark": COAT.skin, "skin_ear": Color(0.62, 0.44, 0.40)})
	_give(nose, {"color": COAT.nose, "rim": (COAT.nose as Color).darkened(0.42)})


func _layers() -> void:
	for g: Node in find_children("*", "VisualInstance3D", true, false): (g as VisualInstance3D).layers = casts if g.name == &"Shadow" else seen


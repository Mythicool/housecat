class_name RivalBody
extends CatBody
## The looks of a second cat, see SecondCat. It shares all meshes with the cat of the player and has materials of its own, so it is there at once. look:
##   smokey      exactly as the cat of the player looks at this moment, with its coat and collar (dress)
##   any other   the same to begin with. Whoever makes it paints it. COAT and IRIS are the colours of Maple, FAR is good for every cat that is not the first one (GardenRivals.make)
## seen: the picture layer of what one sees. casts: the layer of what throws the shadow.

const COAT := {fur_color = Color(0.700, 0.420, 0.205), fur_dark = Color(0.500, 0.235, 0.085), fur_pale = Color(0.905, 0.765, 0.585), fur_under = Color(0.840, 0.640, 0.425),
	stripes = 0.92, white = 0.0, skin = Color(0.300, 0.195, 0.180), nose = Color(0.700, 0.400, 0.350)}
const IRIS := {iris_inner = Color(0.520, 0.300, 0.075), iris_middle = Color(0.655, 0.430, 0.115), iris_outer = Color(0.415, 0.235, 0.060)}
const FAR := {"Hairs": 7.0, "Down": 3.0, "Whiskers": 4.0, "Extras": 4.0}          ## metres from which on nobody can see these
const SKINNED := ["Skin", "Coat", "Shadow", "Hairs", "Down", "Whiskers", "Nose", "Extras"]

var look: StringName = &"smokey"
var seen := 1
var casts := 1
var _hat: BoneAttachment3D
var _pendants: CharmPendants


## The body of the player, if there is one to copy from.
static func first() -> CatBody:
	return World.cat.get_meta("body") as CatBody if is_instance_valid(World.cat) and World.cat.has_meta("body") else null


func build() -> void:
	var from := first()
	if from == null: super()
	else: _copy(from)
	_layers()
	_process(0.0)


## A hidden mesh still holds its own deformed vertices (22 MiB per cat).
## Detach only the skeleton, keeping the meshes, skin binds and pose ready.
func bind_meshes(on: bool) -> void:
	var path := ^".." if on else NodePath()
	if _binding == path: return
	_binding = path
	if not is_instance_valid(skel): return
	for title: String in SKINNED:
		(skel.get_node(title) as MeshInstance3D).skeleton = path


## The same nodes as CatBody.build makes, with the meshes and the materials of a cat that is already there.
func _copy(from: CatBody) -> void:
	for c in get_children(): c.free()
	_mats.clear()
	_geometry = from._geometry
	skel = CatBodyBones.build()
	add_child(skel)
	for b in ["head", "jaw", "ear_l", "ear_r"]: _bone[b] = skel.find_bone(b)
	_head_rest = CatBodyBones.unbind(_bone.head)
	for title: String in SKINNED:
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
		i.skeleton = _binding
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
	coat_name = from.coat_name
	collar = from.collar
	_wear()


## Takes over how the cat of the player looks now (coat, collar, snow in the fur). A copy that waits in the pool needs it.
func dress() -> void:
	var from := first()
	if from == null or look != &"smokey" or not is_instance_valid(skel): return
	_mats.clear()
	for title: String in SKINNED:
		var i := skel.get_node(title) as MeshInstance3D
		i.material_override = _own((from.skel.get_node(title) as MeshInstance3D).material_override)
		_mats.append(i.material_override)
	for k in 2:
		_eyes[k].material_override = _own(from._eye_mats[k])
		_eye_mats[k] = _eyes[k].material_override
	bell.material_override = extras.material_override
	coat_name = from.coat_name
	collar = from.collar
	# Copies wear their own attachments so the player's clothes stay with the player.
	if is_instance_valid(_hat): _hat.free()
	_hat = null
	if is_instance_valid(Gifts._worn):
		_hat = Gifts._worn.duplicate() as BoneAttachment3D
		skel.add_child(_hat)
		_hat.bone_name = "head"
	if is_instance_valid(_pendants):
		for m in _pendants._hung: if is_instance_valid(m): m.free()
		_pendants.free()
	_pendants = null
	if is_instance_valid(Charms.me) and not Charms.me.worn.is_empty():
		_pendants = CharmPendants.new()
		add_child(_pendants)
		_pendants._body = self
		for id: StringName in Charms.me.worn:
			var m := MeshInstance3D.new()
			m.mesh = CharmShapes.charm(id)
			m.top_level = true
			add_child(m)
			_pendants._hung.append(m)
			_pendants._bob.append(Vector3.INF)
			_pendants._speed.append(Vector3.ZERO)
		_pendants.set_process(true)
	_layers()


## A material of its own. What the player's cat is going through at this moment (a gap under a door, the eye of the camera close by) does not come along.
static func _own(m: Material) -> ShaderMaterial:
	var n := m.duplicate() as ShaderMaterial
	for k: String in ["flat_gap", "arm"]: n.set_shader_parameter(k, Vector4.ZERO)
	n.set_shader_parameter("lens_a", Vector3(0.0, -90.0, 0.0))
	n.set_shader_parameter("lens_b", Vector3(0.0, -90.0, 0.1))
	return n


## A copy has its colours from the materials it was made of.
func _dye() -> void:
	if first() == null: super()


func _layers() -> void:
	for g: Node in find_children("*", "VisualInstance3D", true, false): (g as VisualInstance3D).layers = casts if g.name == &"Shadow" else seen


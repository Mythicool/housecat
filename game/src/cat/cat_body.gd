class_name CatBody
extends Node3D
## The looks of the cat: skeleton, skin, coat, eyes, whiskers, collar. It has no movement of its own except what hangs loose
## (bell and whiskers). Motion code turns the bones of "skel" and sets the values below every frame, see docs/ARCHITECTURE.md.
## Bones: see CatBodyBones. The bones eye_*, ear_* and jaw belong to this class: use gaze, ear_l, ear_r and jaw instead.

signal jingled(strength: float)  ## the bell was shaken, 0..1

## Colours of other cats. Every key is a value of shaders/cat/coat.gdshaderinc, "skin" and "nose" are the bare places.
const COATS := {
	&"gray": {fur_color = Color(0.488, 0.515, 0.565), fur_dark = Color(0.300, 0.321, 0.364), fur_pale = Color(0.675, 0.713, 0.778), fur_under = Color(0.592, 0.632, 0.698),
		stripes = 0.50, white = 0.0, skin = Color(0.17, 0.155, 0.165), nose = Color(0.455, 0.375, 0.385)},
	&"solid": {fur_color = Color(0.345, 0.362, 0.400), fur_dark = Color(0.30, 0.315, 0.35), fur_pale = Color(0.42, 0.43, 0.455), fur_under = Color(0.42, 0.425, 0.44),
		stripes = 0.12, white = 0.0, skin = Color(0.15, 0.14, 0.15), nose = Color(0.27, 0.25, 0.27)},
	&"tabby": {fur_color = Color(0.50, 0.415, 0.315), fur_dark = Color(0.115, 0.092, 0.072), fur_pale = Color(0.72, 0.65, 0.55), fur_under = Color(0.52, 0.45, 0.37),
		stripes = 0.95, white = 0.0, skin = Color(0.12, 0.10, 0.10), nose = Color(0.60, 0.37, 0.33)},
	&"tuxedo": {fur_color = Color(0.115, 0.111, 0.117), fur_dark = Color(0.07, 0.067, 0.073), fur_pale = Color(0.20, 0.195, 0.197), fur_under = Color(0.21, 0.205, 0.208),
		stripes = 0.3, white = 1.0, skin = Color(0.30, 0.22, 0.22), nose = Color(0.60, 0.42, 0.42)},
}

## Keep only the finished resources while any body uses them, including when
## there is no player to copy. Never keep the unfolded buffers or image slices.
class Geometry:
	var parts := CatBodyMake.parts()
	var ball := CatBodyFace.eyeball()
	var bell := CatBodyExtras.bell()

	func _init() -> void:
		for title: String in parts:
			if title in CatBodyMake.VOLUMES:
				parts[title] = CatBodyFur.volume(parts[title])
			else:
				var part: Dictionary = parts[title]
				part.mesh = CatBodyFur.mesh(part)
				part.erase("surface")


static var _shared: WeakRef
var _geometry: Geometry
var _binding := ^".."
var skel: Skeleton3D
var pupil := 0.45                ## 0 thin slit in the sun .. 0.45 wide oval in a room .. 1 circle in the dark
var lids := 0.0                  ## -0.3 wide open, 0 normal, 1 closed
var wink := Vector2.ZERO         ## added to lids: left, right
var gaze := Vector2.ZERO         ## where the eyes look from the middle: x to the right, y up, radians
var focus_distance := 0.642      ## metres ahead of the midpoint of the eyes
var jaw := 0.0                   ## 0 shut .. 1 a full yawn
var tongue := 0.0                ## 0 in the mouth .. 1 far out
var ear_l := Vector2.ZERO        ## x: -1 turned back .. 1 turned ahead, y: -1 flat on the head .. 1 pricked up
var ear_r := Vector2.ZERO
var whiskers := 0.0              ## -1 flat along the cheeks, 0 at ease, 1 pushed ahead
var claws := 0.0                 ## 0 hidden .. 1 out
var puff := 0.0                  ## 0 calm .. 1 every hair stands up
var wet := 0.0                   ## 0 dry .. 1 soaked
var powder := 0.0                ## 0 .. 1 snow in the coat
var breath := 0.0                ## 0 empty .. 1 full
var coat_name := &"gray":        ## one of COATS
	set(v):
		coat_name = v
		if not _mats.is_empty(): _dye()
var collar := true:              ## with or without collar and bell
	set(v):
		collar = v
		if not _mats.is_empty(): _wear()

var skin: MeshInstance3D
var coat: MeshInstance3D
var nose: MeshInstance3D
var hairs: MeshInstance3D        ## longer hairs that make the edge of the coat soft
var down: MeshInstance3D         ## short hairs of the head
var whisker_mesh: MeshInstance3D
var extras: MeshInstance3D       ## collar, claws, teeth, tongue
var bell: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _half_span := CatBodyBones.joint("eye_r").x * CatBodyBones.HEAD_BIG
var _eye_mats: Array[ShaderMaterial] = []
var _mats: Array[ShaderMaterial] = []
var _bone := {}                  ## name -> number
var _head_rest := Transform3D.IDENTITY
var _hang := {}                  ## where the bell hangs, see CatBodyExtras.make
var _bob := Vector3.INF          ## the middle of the bell, world
var _bob_speed := Vector3.ZERO
var _lag := Vector3.INF          ## a point before the nose that follows the head on a spring, world
var _lag_speed := Vector3.ZERO


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children(): c.free()
	_mats.clear()
	skel = CatBodyBones.build()
	add_child(skel)
	for b in ["head", "jaw", "ear_l", "ear_r"]: _bone[b] = skel.find_bone(b)
	_head_rest = CatBodyBones.unbind(_bone.head)
	_geometry = _shared.get_ref() if _shared else null
	if _geometry == null:
		_geometry = Geometry.new()
		_shared = weakref(_geometry)
	var parts := _geometry.parts
	skin = _instance("Skin", parts.skin, "res://shaders/cat/skin.gdshader")
	coat = _instance("Coat", parts.coat, "res://shaders/cat/fur.gdshader")
	_give(coat, {"points": parts.coat.points, "layers": float(CatBodyMake.LAYERS), "gap": CatBodyFur.GAP, "strands": parts.strands, "tufts": parts.tufts})
	_instance("Shadow", parts.shadow, "res://shaders/cat/shadow.gdshader").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	hairs = _hairs("Hairs", parts.hair, "res://shaders/cat/hair.gdshader")
	down = _hairs("Down", parts.down, "res://shaders/cat/hair.gdshader")
	for h in [hairs, down]: _give(h, {"tufts": parts.tufts})
	whisker_mesh = _hairs("Whiskers", parts.whiskers, "res://shaders/cat/whisker.gdshader")
	nose = _instance("Nose", parts.nose, "res://shaders/cat/nose.gdshader")
	extras = _instance("Extras", parts.extras, "res://shaders/cat/extras.gdshader")
	_hang = parts.extras.hang.duplicate()
	_hang.from = []
	for i in 4: _hang.from.append(CatBodyBones.unbind(_hang.bones[i]))
	bell = MeshInstance3D.new()
	bell.name = "Bell"
	bell.mesh = _geometry.bell
	bell.material_override = extras.material_override
	bell.top_level = true
	add_child(bell)
	_make_eyes()
	_contact_shadows()
	_dye()
	_wear()
	_process(0.0)


## Soft contact under each pad. The small projection follows the last bone
## and fades to zero once the sole is 22 mm from a receiving surface.
func _contact_shadows() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.23, 0.44, 0.68, 1.0])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0.82), Color(0, 0, 0, 0.72),
			Color(0, 0, 0, 0.54), Color(0, 0, 0, 0.15), Color(0, 0, 0, 0)])
	var spot := GradientTexture2D.new()
	spot.gradient = gradient
	spot.width = 64
	spot.height = 64
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	for bone: String in ["toes_l", "toes_r", "foot_l", "foot_r"]:
		var anchor := BoneAttachment3D.new()
		skel.add_child(anchor)
		anchor.bone_name = bone
		anchor.name = "Sole_" + bone
		var shade := Decal.new()
		shade.texture_albedo = spot
		shade.size = Vector3(0.090, 0.044, 0.104)
		shade.cull_mask = 0xFFFFF & ~(World.SEE_CAT | World.SEE_HUMAN)
		shade.normal_fade = 0.65
		shade.position = Vector3(0.0, -0.013, -0.007)
		shade.distance_fade_enabled = true
		shade.distance_fade_begin = 2.5
		anchor.add_child(shade)


func _make_eyes() -> void:
	_eyes.clear()
	_eye_mats.clear()
	for side in [-1.0, 1.0]:
		var holder := BoneAttachment3D.new()
		skel.add_child(holder)
		holder.bone_name = "eye_l" if side < 0.0 else "eye_r"
		var e := MeshInstance3D.new()
		e.mesh = _geometry.ball
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/cat/eye.gdshader")
		m.set_shader_parameter("side", side)
		e.material_override = m
		holder.add_child(e)
		_eyes.append(e)
		_eye_mats.append(m)


func _process(delta: float) -> void:
	# Aim both corneas at one point. A nearby toy turns both eyes
	# slightly towards the bridge. Across a room the sight lines are nearly parallel.
	var direction := Basis.from_euler(Vector3(gaze.y, -gaze.x, 0.0)) * Vector3.FORWARD
	var target := direction * maxf(focus_distance, 0.23)
	var shut := Vector2(lids, lids) + wink
	for i in 2:
		var ray := target - Vector3.RIGHT * (_half_span * (i * 2 - 1))
		var turn := Vector2(atan2(ray.x, -ray.z), atan2(ray.y, Vector2(ray.x, ray.z).length()))
		# The upper lid follows the gaze, yielding completely to a blink.
		shut[i] = clampf(shut[i] - 0.34 * turn.y * (1.0 - clampf(shut[i], 0.0, 1.0)), -0.3, 1.0)
		_eyes[i].basis = Basis.from_euler(Vector3(turn.y, -turn.x, 0.0)) * CatBodyFace.EYE_BIG
		_eye_mats[i].set_shader_parameter("pupil", clampf(pupil, 0.0, 1.0))
		_eye_mats[i].set_shader_parameter("look", turn)
		_eye_mats[i].set_shader_parameter("shut", shut[i])
	skel.set_bone_pose_rotation(_bone.jaw, Quaternion(Vector3.RIGHT, -jaw * 0.85))
	skel.set_bone_pose_rotation(_bone.ear_l, _ear(ear_l, -1.0))
	skel.set_bone_pose_rotation(_bone.ear_r, _ear(ear_r, 1.0))
	var now := skel.get_bone_global_pose(_bone.head) * _head_rest
	for m in _mats:
		m.set_shader_parameter("head_now", now)
		m.set_shader_parameter("lids", shut)
		m.set_shader_parameter("breath", breath)
		m.set_shader_parameter("jaw_open", clampf(jaw, 0.0, 1.0))
		m.set_shader_parameter("puff", puff)
		m.set_shader_parameter("wet", wet)
		m.set_shader_parameter("powder", powder)
	var gape := smoothstep(0.0, 0.12, maxf(jaw, tongue))
	_give(skin, {"mouth_open": gape})
	_give(extras, {"mouth_open": gape, "claws": clampf(claws, 0.0, 1.0), "tongue": clampf(tongue, 0.0, 1.0),
		"jaw_up": skel.get_bone_global_pose(_bone.jaw).basis.y})
	_give(whisker_mesh, {"forward": clampf(whiskers, -1.0, 1.0), "sway": _whisker_sway(delta)})
	if collar: _swing_bell(delta)


## Turn of an ear from its rest pose. side: 1 right, -1 left.
func _ear(e: Vector2, side: float) -> Quaternion:
	var up := Vector3(0.47 * side, 0.88, 0.02).normalized()              # the long axis of the ear, see ear_axes() in marks.gdshaderinc
	var swivel := Quaternion(up, side * clampf(e.x, -1.0, 1.0) * (0.45 if e.x > 0.0 else 1.35))
	var to := (Vector3(0.86 * side, 0.22, 0.46) if e.y < 0.0 else Vector3(0.24 * side, 0.97, -0.06)).normalized()
	var lay := Quaternion(up.cross(to).normalized(), up.angle_to(to) * clampf(absf(e.y), 0.0, 1.0))
	return lay * swivel


## The tips of the whiskers lag behind when the head moves. Returns metres in the space of the skeleton.
func _whisker_sway(delta: float) -> Vector3:
	var at := global_transform * (skel.get_bone_global_pose(_bone.head) * Vector3(0.0, 0.0, -0.08))
	if not _lag.is_finite() or _lag.distance_to(at) > 0.25 or delta <= 0.0:
		_lag = at
		_lag_speed = Vector3.ZERO
		return Vector3.ZERO
	var h := minf(delta, 0.05) / 3.0
	for i in 3:
		_lag_speed += ((at - _lag) * 2400.0 - _lag_speed * 20.0) * h
		_lag += _lag_speed * h
	return (global_basis.inverse() * (_lag - at)).limit_length(0.02) * 0.8


## A small pendulum: the bell hangs from the ring of the collar and lies against the fur of the chest.
func _swing_bell(delta: float) -> void:
	var pivot := Vector3.ZERO
	var out := Vector3.ZERO
	for i in 4:
		var m: Transform3D = skel.get_bone_global_pose(_hang.bones[i]) * _hang.from[i]
		pivot += m * (_hang.pivot as Vector3) * _hang.weights[i]
		out += m.basis * (_hang.out as Vector3) * _hang.weights[i]
	pivot = global_transform * pivot
	out = (global_basis * out).normalized()
	const ROPE := CatBodyExtras.ROPE * 0.001
	if not _bob.is_finite() or _bob.distance_to(pivot) > 0.2 or delta <= 0.0:
		_bob = pivot + (Vector3.DOWN + out * 0.3).normalized() * ROPE
		_bob_speed = Vector3.ZERO
	else:
		var h := minf(delta, 0.05) / 3.0
		var before := _bob_speed
		for i in 3:
			_bob_speed = (_bob_speed + Vector3.DOWN * 9.8 * h) * exp(-3.0 * h)
			var from := _bob
			_bob += _bob_speed * h
			var way := (_bob - pivot).normalized()
			var into := way.dot(out)
			if into < 0.12: way = (way + out * (0.12 - into)).normalized()
			_bob = pivot + way * ROPE
			_bob_speed = (_bob - from) / h
		var hit := (_bob_speed - before).length()
		if hit > 0.35: jingled.emit(clampf(hit / 2.5, 0.0, 1.0))
	var up := (pivot - _bob).normalized()
	var ahead := global_basis * skel.get_bone_global_pose(_bone.head).basis.z
	var x := up.cross(ahead).normalized() if absf(up.dot(ahead.normalized())) < 0.98 else global_basis.x.normalized()
	bell.global_transform = Transform3D(Basis(x, up, x.cross(up)), _bob)


func _dye() -> void:
	var c: Dictionary = COATS[coat_name]
	for m in _mats:
		for k: String in c: m.set_shader_parameter(k, c[k])
	_give(skin, {"skin_dark": c.skin})
	_give(nose, {"color": c.nose, "rim": (c.nose as Color).darkened(0.42)})


func _wear() -> void:
	bell.visible = collar
	_give(extras, {"collar_on": 1.0 if collar else 0.0})
	for m in _mats: m.set_shader_parameter("collar", Vector4(CatBodyExtras.COLLAR_AXIS.x, CatBodyExtras.COLLAR_AXIS.y, CatBodyExtras.COLLAR_AXIS.z, 1.0 if collar else 0.0))
	for m in _mats: m.set_shader_parameter("collar_at", CatBodyExtras.COLLAR_AT)


## Ribbons: every hair has two corners in each row.
func _hairs(title: String, part: Dictionary, shader: String) -> MeshInstance3D:
	var mi := _instance(title, part, shader)
	_give(mi, {"points": part.points, "rows": part.times / 2})
	return mi


func _give(m: MeshInstance3D, values: Dictionary) -> void:
	for k: String in values: (m.material_override as ShaderMaterial).set_shader_parameter(k, values[k])


func _instance(title: String, part: Dictionary, shader: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = part.mesh
	mi.extra_cull_margin = 0.05          # hairs and layers stand out of the box of the skin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF          # the mesh "Shadow" does it for all
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	mi.material_override = m
	_mats.append(m)
	skel.add_child(mi)
	mi.skin = CatBodyBones.binds()
	mi.skeleton = _binding
	return mi

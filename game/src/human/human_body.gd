class_name HumanBody
extends Node3D
## The looks of Robin: skeleton, skin, clothes, hair, eyes, glasses, watch. It has no movement of its own except what hangs loose.
## Motion code turns the bones of "skel" and sets the values below every frame. wear("day" | "pyjama" | "robe") changes the clothes at once.

const LAG := 0.018               ## how far loose ends stay behind, metres at 1 m/s

var skel: Skeleton3D
var lids := Vector2.ZERO         ## left, right: -0.4 wide open, 0 normal, 1 shut
var brow_up := Vector2.ZERO      ## left, right: -1 down .. 1 up
var brow_in := 0.0               ## 0 .. 1 worried or angry
var smile := 0.2                 ## -1 .. 1
var pucker := 0.0                ## 0 .. 1 round lips
var part := 0.0                  ## 0 .. 1 teeth show
var pupil := 0.35
var gaze := Vector2.ZERO         ## where the eyes look from the middle: x to the right, y up, radians
var breath := 0.0                ## 0 empty .. 1 full
var bends := Vector4.ZERO        ## elbow left, right, knee left, right, radians
var clock := 13.0                ## the hour on the watch

var outfit := "day"
var glasses := true:
	set(v):
		glasses = v
		_hard()
var skin: MeshInstance3D
var clothes: MeshInstance3D
var eyes: MeshInstance3D
var hair: MeshInstance3D         ## with brows and lashes
var extras: MeshInstance3D       ## glasses, watch, teeth, tongue
var glass: MeshInstance3D
var shade: MeshInstance3D        ## throws the shadow of everything
var _head := 0
var _wear := {}                  ## outfit -> [mesh of the clothes, mesh of the shadow]
var _last := {}                  ## the values that the materials have now
var _was := Vector3.INF
var _gaze := Vector2.INF
var _sway := Vector3.ZERO
var _speed := Vector3.ZERO


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children(): c.free()
	skel = HumanBones.build()
	add_child(skel)
	_head = HumanBones.id("head")
	var parts := HumanMake.parts()
	for o: String in HumanMake.OUTFITS: _wear[o] = [HumanMake.mesh(parts["wear_" + o]), HumanMake.mesh(parts["shadow_" + o])]
	skin = _instance("Skin", HumanMake.mesh(parts.skin), "skin")
	clothes = _instance("Clothes", _wear.day[0], "cloth")
	hair = _instance("Hair", HumanMake.mesh(parts.hair), "hair")
	extras = _instance("Extras", HumanMake.mesh(parts.extras), "extras")
	eyes = _instance("Eyes", HumanMake.mesh(parts.eyes), "eye")
	glass = _instance("Glass", HumanMake.mesh(parts.glass), "glass")
	shade = _instance("Shade", _wear.day[1], "shadow")
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_last.clear()
	_gaze = Vector2.INF
	_threads()
	wear(outfit)
	_process(0.0)


## Changes the clothes: "day", "pyjama" or "robe". The watch comes off at night.
func wear(what: String) -> void:
	if not _wear.has(what): return
	outfit = what
	clothes.mesh = _wear[what][0]
	shade.mesh = _wear[what][1]
	_hard()


## Gives the clothes their threads.
func _threads() -> void:
	var m := clothes.material_override as ShaderMaterial
	for j: String in ["upperarm", "forearm", "hand", "thigh", "shin", "foot"]: m.set_shader_parameter("j_" + j, HumanBones.joint(j + "_r") * 1000.0)
	_nails()
	_cloth("knit", &"knit")
	_cloth("pile", &"terry")


## Tells the skin where the nails lie, from the same table that shapes the fingers.
func _nails() -> void:
	var at: Array[Vector3] = []
	var sides: Array[Vector3] = []
	var ways: Array[Vector3] = []
	var wide: Array[float] = []
	for f in HumanBones.FINGERS:
		var p := HumanBones.finger(f)
		var r: float = (HumanBones.THUMB_THICK if f == "thumb" else HumanBones.FINGER[f][3])[3]
		var way := (p[3] - p[2]).normalized()
		var side := (Vector3(0.35, 1, 0) if f == "thumb" else Vector3.UP).cross(way).normalized()
		at.append(p[3] - way * (r + 0.4) + way.cross(side) * r * 0.86)
		sides.append(side)
		ways.append(way)
		wide.append(r)
	var m := skin.material_override as ShaderMaterial
	for v: Array in [["hand_axes", HumanBones.hand_axes()], ["hand_at", HumanBones.joint("hand_r") * 1000.0], ["nail_at", at], ["nail_side", sides], ["nail_way", ways], ["nail_r", wide]]:
		m.set_shader_parameter(v[0], v[1])


func _cloth(slot: String, texture: StringName) -> void:
	var m := clothes.material_override as ShaderMaterial
	var s := TexBaker.get_set(texture)
	if s.is_empty(): return
	m.set_shader_parameter(slot + "_col", s.albedo)
	m.set_shader_parameter(slot + "_relief", s.relief)
	m.set_shader_parameter(slot + "_gain", s.gain)
	if slot != "knit": m.set_shader_parameter(slot + "_tile", s.tile)


func _hard() -> void:
	if extras == null: return
	_cloth("cloth", &"corduroy" if outfit == "day" else &"cotton")
	for m: MeshInstance3D in [extras, glass]: _give(m, {"glasses_on": float(glasses), "watch_on": float(outfit == "day")})


func _process(delta: float) -> void:
	if gaze != _gaze:            # a bone that turns makes the lamps near Robin draw all their shadows again, so none is touched without need
		_gaze = gaze
		for i in 2: skel.set_bone_pose_rotation(HumanBones.id("eye_l" if i == 0 else "eye_r"), Quaternion.from_euler(Vector3(gaze.y, -gaze.x + 0.02 * (i * 2 - 1), 0.0)))
	var now := skel.get_bone_global_pose(_head) * Transform3D(Basis.IDENTITY, -HumanBones.joint("head"))
	_hang(now, delta)
	var face := {"head_now": now, "lids": lids, "brow_up": brow_up, "brow_in": brow_in, "smile": smile, "pucker": pucker, "part": part}
	_give(skin, face)
	_give(hair, face)
	_give(hair, {"sway": _sway})
	_give(eyes, {"lids": lids, "pupil": pupil, "look": Vector4(-gaze.x, gaze.y, -gaze.x, gaze.y)})
	_give(clothes, {"breath": breath, "bends": bends, "sway": _sway * 0.6})
	_give(extras, {"clock": clock, "mouth_light": clampf(0.25 + 0.4 * part + 2.4 * skel.get_bone_pose_rotation(HumanBones.id("jaw")).get_angle(), 0.0, 1.0)})


## Hair and hems follow late, like a weight on a soft spring.
func _hang(now: Transform3D, delta: float) -> void:
	var at := skel.global_transform * now * HumanBones.joint("head")
	if delta <= 0.0 or not _was.is_finite() or at.distance_to(_was) > 0.5:
		_was = at
		_sway = Vector3.ZERO
		_speed = Vector3.ZERO
		return
	var v := (at - _was) / delta
	_was = at
	var goal := skel.global_basis.inverse() * -v * LAG
	var dt := minf(delta, 0.033)
	_speed += ((goal - _sway) * 160.0 - _speed * 13.0) * dt
	_sway = (_sway + _speed * dt).limit_length(0.03)


## Sets the values of a material, but only those that have changed.
func _give(m: MeshInstance3D, values: Dictionary) -> void:
	var old: Dictionary = _last.get_or_add(m, {})
	for k: String in values:
		if old.get(k) == values[k]: continue
		old[k] = values[k]
		(m.material_override as ShaderMaterial).set_shader_parameter(k, values[k])


func _instance(title: String, what: ArrayMesh, shader: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = what
	mi.extra_cull_margin = 0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/human/%s.gdshader" % shader)
	mi.material_override = m
	skel.add_child(mi)
	if World.web: WebBones.follow(mi, skel, HumanBones.binds())
	else:
		mi.skeleton = NodePath("..")
		mi.skin = HumanBones.binds()
	return mi

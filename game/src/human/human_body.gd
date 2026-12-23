class_name HumanBody
extends Node3D
## The looks of Robin: skeleton, skin, clothes, hair, eyes, glasses. It has no movement of its own except what hangs loose.
## Motion code turns the bones of "skel" and sets the values below every frame.

var skel: Skeleton3D
var lids := Vector2.ZERO         ## left, right: -0.4 wide open, 0 normal, 1 shut
var brow_up := Vector2.ZERO      ## left, right: -1 down .. 1 up
var brow_in := 0.0               ## 0 .. 1 worried or angry
var smile := 0.15                ## -1 .. 1
var pucker := 0.0                ## 0 .. 1 round lips
var part := 0.0                  ## 0 .. 1 teeth show
var pupil := 0.35
var gaze := Vector2.ZERO         ## where the eyes look from the middle: x to the right, y up, radians
var breath := 0.0                ## 0 empty .. 1 full
var bends := Vector4.ZERO        ## elbow left, right, knee left, right, radians

var skin: MeshInstance3D
var clothes: MeshInstance3D
var eyes: MeshInstance3D
var _head := 0


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children(): c.free()
	skel = HumanBones.build()
	add_child(skel)
	_head = HumanBones.id("head")
	skin = _instance("Skin", HumanMake.pack(HumanMake.arrays(["head", "hand_r", "hand_l"])), "skin")
	clothes = _instance("Clothes", HumanMake.pack(HumanMake.arrays(["sweater", "trousers", "sock_r", "sock_l"])), "cloth")
	HumanMake.close()
	eyes = _instance("Eyes", HumanMake.pack(HumanFace.eyes()), "eye")
	dress()
	_process(0.0)


## Gives the clothes their threads.
func dress() -> void:
	var m := clothes.material_override as ShaderMaterial
	for j: String in ["upperarm", "forearm", "hand", "thigh", "shin", "foot"]: m.set_shader_parameter("j_" + j, HumanBones.joint(j + "_r") * 1000.0)
	for t: Array in [["knit", &"knit"], ["cloth", &"corduroy"]]:
		var s := TexBaker.get_set(t[1])
		if s.is_empty(): continue
		m.set_shader_parameter(t[0] + "_col", s.albedo)
		m.set_shader_parameter(t[0] + "_relief", s.relief)
		m.set_shader_parameter(t[0] + "_gain", s.gain)
		if t[0] == "cloth": m.set_shader_parameter("cloth_tile", s.tile)


func _process(_delta: float) -> void:
	for i in 2: skel.set_bone_pose_rotation(HumanBones.id("eye_l" if i == 0 else "eye_r"), Quaternion.from_euler(Vector3(gaze.y, -gaze.x + 0.02 * (i * 2 - 1), 0.0)))
	var now := skel.get_bone_global_pose(_head) * Transform3D(Basis.IDENTITY, -HumanBones.joint("head"))
	_give(skin, {"head_now": now, "lids": lids, "brow_up": brow_up, "brow_in": brow_in, "smile": smile, "pucker": pucker, "part": part})
	_give(eyes, {"lids": lids, "pupil": pupil, "look": Vector4(-gaze.x, gaze.y, -gaze.x, gaze.y)})
	_give(clothes, {"breath": breath, "bends": bends})


func _give(m: MeshInstance3D, values: Dictionary) -> void:
	for k: String in values: (m.material_override as ShaderMaterial).set_shader_parameter(k, values[k])


func _instance(title: String, surface: Dictionary, shader: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = HumanMake.mesh(surface)
	mi.extra_cull_margin = 0.05
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/human/%s.gdshader" % shader)
	mi.material_override = m
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = HumanBones.binds()
	return mi

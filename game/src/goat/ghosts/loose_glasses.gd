class_name LooseGlasses
extends Node3D
## Robin's glasses when they are not on the nose: the same frame and the same panes, held at one arm, while a small cloth in the other hand rubs them.
## It moves two marks, and the arms of Robin follow them. how: wipe (before the belly), light (held up against a lamp, as everybody does who has just wiped them), nose (on the way back).

const EYES := HumanExtras.MID * 0.001            ## the middle between the eyes: there the frame is in its mesh
const HELD := Vector3(0.063, 0.006, 0.004)       ## metres from there to the fingers
const CLOTH := &"lens_cloth"
const WAYS := {&"wipe": [Vector3(0.095, -0.47, -0.29), 0.80], &"light": [Vector3(0.075, 0.08, -0.31), 0.20], &"nose": [Vector3(0.072, -0.01, -0.075), 0.0]}          ## from the head to the hand, and how far the front is turned up, radians

static var _looks: Array[ArrayMesh] = []

var how: StringName = &"wipe"
var right := Node3D.new()
var left := Node3D.new()
var _human: Human
var _at: Vector3 = WAYS[&"nose"][0]
var _up := 0.0
var _t := 0.0
var _rub := 0.3


func _init(of: Human) -> void:
	name = "LooseGlasses"
	top_level = true
	process_priority = -3                        # after the motion
	_human = of
	var from: Array[MeshInstance3D] = [of.body.extras, of.body.glass]
	if _looks.is_empty(): _looks = [_cut(from[0].mesh), _cut(from[1].mesh)]
	for i in 2:
		var m := MeshInstance3D.new()
		var mat := from[i].material_override.duplicate() as ShaderMaterial
		mat.set_shader_parameter("glasses_on", 1.0)
		mat.set_shader_parameter("lens_a", Vector3(0.0, -90.0, 0.0))
		mat.set_shader_parameter("lens_b", Vector3(0.0, -90.0, 0.1))
		m.mesh = _looks[i]
		m.material_override = mat
		m.position = -EYES
		m.layers = World.SEE_HUMAN
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	for n: Node3D in [right, left]:
		n.top_level = true
		add_child(n)


## Only what sits on the nose. The watch, the teeth and the tongue are in the same mesh.
static func _cut(from: Mesh) -> ArrayMesh:
	var a := from.surface_get_arrays(0)
	var what: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var ids := PackedInt32Array()
	for i: int in a[Mesh.ARRAY_INDEX]:
		var kind := int(what[i * 4 + 3] + 0.5)
		if what[i * 4 + 1] > 1.54 and kind in [HumanExtras.HORN, HumanExtras.METAL, HumanExtras.LENS]: ids.append(i)
	a[Mesh.ARRAY_INDEX] = ids
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## Both hands take it.
func hold() -> void:
	_human.body.add_child(self)
	_process(0.0)
	_human.mind.things.give(CLOTH, 0)
	_human.reach("r", right, &"side")
	_human.reach("l", left, &"down")
	_human.grip("r", 0.85)
	_human.grip("l", 0.40)


## The hands are free again, if they are not already busy with something else.
func put_away() -> void:
	var arms := _human.motion.arms
	for i in 2:
		if arms.job[i] != HumanMotionArms.REACH or not is_same(arms.target[i], [left, right][i]): continue
		_human.let_go("l" if i == 0 else "r")
		_human.grip("l" if i == 0 else "r", -1.0)
	if _human.mind.things.holds(0) == CLOTH: _human.mind.things.give(&"", 0)
	queue_free()


func _process(dt: float) -> void:
	_t += dt
	var x := _human.get_global_transform_interpolated()
	var goal: Array = WAYS[how]
	var k := 1.0 - exp(-6.5 * dt)
	_at = _at.lerp(goal[0], k)
	_up = lerpf(_up, goal[1], k)
	right.global_position = _human.motion.head_at() + x.basis * (_at + Vector3(0.0, 0.004 * sin(_t * 8.0) * float(how == &"wipe"), 0.0))
	global_basis = x.basis * Basis(Vector3.RIGHT, _up)
	global_position = _human.motion.hand_at(1) - global_basis * HELD
	var round_ := Vector3(-0.030 + 0.014 * cos(_t * 8.0), -0.002 + 0.012 * sin(_t * 8.0), -0.048)
	left.global_position = global_transform * round_ if how == &"wipe" else x * Vector3(-0.16, 1.02, -0.24)
	_rub -= dt
	if how == &"wipe" and _rub < 0.0:
		_rub = randf_range(0.36, 0.44)
		Sfx.play(&"cloth", global_position, -13.0, 1.5)

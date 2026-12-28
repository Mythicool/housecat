class_name LooseGlasses
extends Node3D
## Robin's glasses when they are not on the nose: the same frame and the same panes, held at one arm, while the other hand rubs a lens between the fingers, with a small cloth.
## It moves two marks, and the arms of Robin follow them. how: wipe (before the belly), light (held up against a lamp, as everybody does who has just wiped them), nose (on the way back).

const EYES := HumanExtras.MID * 0.001            ## the middle between the eyes: there the frame is in its mesh
const HELD := Vector3(0.063, 0.006, 0.004)       ## metres from there to the fingers
const WAYS := {&"wipe": [Vector3(0.085, -0.44, -0.30), 0.40], &"light": [Vector3(0.100, 0.03, -0.34), 0.15], &"nose": [Vector3(0.072, -0.01, -0.075), 0.0]}          ## from the head to the hand, and how far the front is turned up, radians

static var _looks: Array[ArrayMesh] = []         ## frame, panes
static var _rag: Mesh

var how: StringName = &"wipe"
var right := Node3D.new()
var left := Node3D.new()
var _human: Human
var _at: Vector3 = WAYS[&"nose"][0]
var _up := 0.0
var _t := 0.0
var _rub := 0.3
var _cloth := MeshInstance3D.new()
var _done := 0.0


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
	if _rag == null: _rag = _make_rag()
	_cloth.mesh = _rag
	_cloth.layers = World.SEE_HUMAN
	_cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: Node3D in [right, left, _cloth]:
		n.top_level = true
		add_child(n)


## A limp piece of cotton that somebody holds in the middle: most of it hangs out of the fist below, a corner looks out above.
static func _make_rag() -> Mesh:
	var k := Kit.new()
	var hang := func(u: float, v: float, long: float, folds: float) -> Vector3:
		var p := Vector2(u - 0.5, v - 0.5) * 2.0
		var r := p.length()
		var a := p.angle()
		var wide := (0.010 + 0.020 * r + 0.009 * r * sin(a * folds + long * 40.0)) * minf(r * 3.0, 1.0)
		return Vector3(cos(a) * wide, -long * r * (1.0 + 0.14 * sin(a * 3.0 + 0.6)), sin(a) * wide)
	for half: Array in [[0.066, 5.0], [-0.030, 4.0]]:
		k.sheet(20, 20, func(u: float, v: float) -> Vector3: return hang.call(u, v, half[0], half[1]), Vector3.ZERO, Mats.of("cotton", Color(0.74, 0.83, 0.92)), Vector2(0.14, 0.14), 0.0012)
	return k.mesh()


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
	_human.reach("r", right, &"side")
	_human.reach("l", left, &"side")
	_human.grip("r", 0.85)
	_human.grip("l", 0.62)


## The hands are free again, if they are not already busy with something else.
func put_away() -> void:
	if is_instance_valid(_human):
		var arms := _human.motion.arms
		for i in 2:
			var side := "l" if i == 0 else "r"
			if arms.job[i] == HumanMotionArms.REACH and is_same(arms.target[i], [left, right][i]): _human.let_go(side)
			# A new arm job can still carry the grip left by the glasses.
			if not _human.hands.holds(i): _human.grip(side, -1.0)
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
	var rubs := float(how == &"wipe")
	var round_ := Vector2.from_angle(_t * 8.0) * rubs
	left.global_position = global_transform * Vector3(-0.043 + 0.009 * round_.x, -0.004 + 0.011 * round_.y, -0.030) if rubs > 0.0 else x * (Vector3(-0.19, 0.93, -0.12) if how == &"nose" else Vector3(-0.17, 1.02, -0.24))
	_cloth.global_transform = Transform3D(x.basis * Basis.from_euler(Vector3(0.16 * round_.y, 0.0, 0.20 * round_.x)), _human.motion.hand_at(0) + Vector3.UP * 0.012)
	if how == &"nose": _done += dt
	_cloth.visible = _done < 0.35                # into the pocket
	_rub -= dt
	if how == &"wipe" and _rub < 0.0:
		_rub = randf_range(0.36, 0.44)
		Sfx.play(&"cloth", global_position, -13.0, 1.5)

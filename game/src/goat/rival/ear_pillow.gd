class_name EarPillow
extends Node3D
## The pillow that Robin presses round both ears while the neighbourhood sings. Both hands hold it. Afterwards it falls to the floor and lies there as long as somebody looks at it.
##   put_on(scene)   take_off()     It also comes off when the scene of Robin is broken off

const ROUND := deg_to_rad(112.0) ## it reaches from the top of the head down to the jaw
const INNER := 0.102             ## metres from the middle of the head
const PLUMP := 0.075
const DEEP := Vector2(-0.075, 0.150)
const MIDDLE := Vector3(0.0, 0.060, 0.008)       ## of the head, seen from its bone
const TILT := deg_to_rad(38.0)   ## it lies round the back of the head, not on top

static var _mesh: ArrayMesh
var _scene: MindScene
var _human: Human
var _hold: BoneAttachment3D
var _look := MeshInstance3D.new()
var _hands: Array[Node3D] = []
var _down := 0.0


func _init() -> void:
	name = "EarPillow"
	process_priority = 5
	if _mesh == null:
		var k := Kit.new()
		k.sheet(48, 14, func(u: float, v: float) -> Vector3:
			var out := u < 0.5
			var a := lerpf(-ROUND, ROUND, u * 2.0) if out else lerpf(ROUND, -ROUND, u * 2.0 - 1.0)
			var e := absf(a / ROUND)
			var z := v * 2.0 - 1.0
			var fat := PLUMP * pow(maxf(1.0 - pow(e, 5.0), 0.0), 0.55) * pow(maxf(1.0 - pow(absf(z), 3.4), 0.0), 0.55)
			fat *= 1.0 - 0.18 * exp(-pow((absf(a) - 1.15) * 3.2, 2.0)) + 0.05 * sin(a * 9.0 + z * 4.0)          # the hands press it in
			var r := INNER + (fat if out else -0.12 * fat)
			return MIDDLE + Basis(Vector3.RIGHT, TILT) * Vector3(sin(a) * r, cos(a) * r, lerpf(DEEP.x, DEEP.y, v)), Kit.HERE, Mats.of("linen", Color(0.80, 0.88, 0.96)), Vector2(0.62, 0.30))
		_mesh = k.mesh()
	_look.mesh = _mesh
	add_child(_look)


func put_on(s: MindScene) -> void:
	_scene = s
	_human = s.human
	_hold = BoneAttachment3D.new()
	_human.body.skel.add_child(_hold)
	_hold.bone_name = "head"
	_hold.add_child(self)
	for side: float in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = MIDDLE + Vector3(side * (INNER + PLUMP + 0.012), -0.035, 0.035)
		add_child(n)
		_hands.append(n)
	for i in 2:
		var which := "l" if _human.motion.rig.SIDE[0] * _hands[i].position.x > 0.0 else "r"
		_human.reach(which, _hands[i], &"side")
		_human.grip(which, 0.1)


func take_off() -> void:
	if _scene == null: return
	_scene = null
	if is_instance_valid(_human):
		var arms := _human.motion.arms
		# A new scene may already have taken the arms before the pillow falls.
		for i in 2:
			var side := "l" if i == 0 else "r"
			if arms.job[i] == HumanMotionArms.REACH and (is_same(arms.target[i], _hands[0]) or is_same(arms.target[i], _hands[1])): _human.let_go(side)
			if not _human.hands.holds(i): _human.grip(side, -1.0)
	if not is_inside_tree() or World.stage == null:
		queue_free()
		return
	var at := global_transform
	reparent(World.stage)
	if is_instance_valid(_hold): _hold.queue_free()
	global_transform = at
	var floor_ := Vector3(at.origin.x, 0.03, at.origin.z) + at.basis.z * 0.25
	var t := create_tween()
	t.tween_property(self, "global_position", floor_ - at.basis.orthonormalized() * MIDDLE + Vector3.UP * 0.10, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void: Sfx.play(&"thud_fabric", floor_, -4.0, 0.8))
	_down = 2.0


func _process(dt: float) -> void:
	if _scene and _scene.over: take_off()
	if _down <= 0.0: return
	_down -= dt
	if _down > 0.0: return
	_down = 1.0
	var eye := get_viewport().get_camera_3d()
	if eye == null or not eye.is_position_in_frustum(global_position) or eye.global_position.distance_to(global_position) > 7.0: queue_free()

class_name CatMouth
extends Node3D
## The mouth of the cat (node "Mouth"). Key "mouth": picks up a small thing in front of the nose, and puts it down again. A thing next to a human's feet is a gift.

signal took(what: Prop)
signal dropped(what: Prop, at: Vector3)

const REACH := 0.21

var cat: Cat
var motion: CatMotion
var near: Prop                   ## what it would take now, for the prompts
var _hold := Transform3D.IDENTITY
var _layer := 0
var _mask := 0
var _wait := 0.0

## Bends down for a moment, like a short bite. CatActs walks to spot, then calls begin, tick and end.
class Bite extends Node3D:
	var spot := Transform3D.IDENTITY
	var pose: StringName = &"eat"
	var mouth := Vector3.ZERO        ## where the nose goes
	var work: Callable
	var time := 0.0
	var done := false

	func begin(_cat: Node) -> void: time = 0.0

	func tick(_cat: Node, dt: float) -> bool:
		time += dt
		if time > 0.26 and not done:
			done = true
			work.call()
		return time < 0.40

	func end(_cat: Node) -> void: queue_free()


func _init(of: Cat) -> void:
	cat = of
	name = "Mouth"


func _ready() -> void:
	motion = cat.get_node_or_null("Motion") as CatMotion


func _physics_process(dt: float) -> void:
	_wait -= dt
	var free := cat.mode == Cat.Mode.GROUND and not cat.locked and not cat.is_busy()
	near = null
	if cat.holding == null and free: near = _find()
	if Input.is_action_just_pressed(&"mouth") and World.state == &"playing" and _wait <= 0.0:
		_wait = 0.25
		if cat.holding: drop()
		elif near: take(near)


func _process(_delta: float) -> void:
	var p := cat.holding as Prop
	if p == null: return
	if not is_instance_valid(p) or p.is_broken: cat.holding = null
	else: p.global_transform = _at_mouth() * _hold


func _at_mouth() -> Transform3D:
	return motion.mouth() if motion else cat.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.20, -0.27))


func _find() -> Prop:
	var nose := cat.global_transform * Vector3(0, 0.10, -0.24)
	for p in Props.near(nose, REACH):
		if p.can_carry and not p.is_broken and not p.carried and (p.center() - cat.global_position).dot(-cat.global_basis.z) > 0.05: return p
	return null


func take(p: Prop) -> void:
	var b := Bite.new()
	World.stage.add_child(b)
	b.spot = cat.global_transform
	b.mouth = p.center()
	b.global_position = p.center()
	b.work = func() -> void: _grab(p)
	cat.do_verb(&"pick", b)


func _grab(p: Prop) -> void:
	if not is_instance_valid(p) or p.is_broken or p.center().distance_to(cat.global_position) > 0.6: return
	p.touch(&"cat")
	p.carried = true
	p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	p.freeze = true
	_layer = p.collision_layer
	_mask = p.collision_mask
	p.collision_layer = 0
	p.collision_mask = 0
	# the longest side hangs across the mouth
	var b := p.look.box
	var turn := Basis.IDENTITY
	if b.size.max_axis_index() == 2: turn = Basis(Vector3.UP, PI * 0.5)
	elif b.size.max_axis_index() == 1: turn = Basis(Vector3(0, 0, 1), PI * 0.5)
	_hold = Transform3D(turn, turn * -b.get_center() + Vector3(0, -minf(b.size[b.size.min_axis_index()] * 0.3, 0.02), 0))
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cat.holding = p
	Bus.cat_did.emit(&"carry", p)
	took.emit(p)


## Puts it down in front of the paws, or lets it fall when there is nothing below.
func drop(push := Vector3.ZERO) -> void:
	var p := cat.holding as Prop
	cat.holding = null
	if p == null or not is_instance_valid(p): return
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	p.collision_layer = _layer
	p.collision_mask = _mask
	p.carried = false
	p.freeze = false
	p.reset_physics_interpolation()
	p.linear_velocity = cat.velocity * 0.7 + push
	p.touch(&"cat")
	p.add_collision_exception_with(cat)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(p): p.remove_collision_exception_with(cat))
	Bus.cat_did.emit(&"drop", p)
	dropped.emit(p, p.global_position)
	if World.human and World.human.global_position.distance_to(p.global_position) < 1.3: Bus.cute.emit(&"gift", p.global_position, 0.6)

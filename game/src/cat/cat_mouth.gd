class_name CatMouth
extends Node3D
## The mouth of the cat (node "Mouth"). A tap on the key "mouth" (held: CatBite): picks up a small thing in front of the nose, and puts it down again. A thing next to a human's feet is a gift.

signal took(what: Prop)
signal dropped(what: Prop, at: Vector3)

const REACH := 0.21

var cat: Cat
var motion: CatMotion
var near: Prop                   ## what it would take now, for the prompts
var _hold := Transform3D.IDENTITY
var _wait := 0.0
var _tie := -1.0                 ## seconds that the key is down with yarn in the mouth, see Bungee
var _look := 0                   ## ticks until it looks for a thing again
var _key := -1.0                 ## seconds that the key is down with nothing in the mouth, -1 = up. Longer than CatBite.HOLD is a bite
var _q := PhysicsShapeQueryParameters3D.new()

## Bends down for a moment, like a short bite. CatActs walks to spot, then calls begin, tick and end.
class Bite extends Node3D:
	var spot := Transform3D.IDENTITY
	var pose: StringName = &"eat"
	var mouth := Vector3.ZERO        ## where the nose goes
	var work: Callable
	var thing: Variant               ## the Prop, it may be gone before the bite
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

	func cancel(_cat: Node) -> void: queue_free()


func _init(of: Cat) -> void:
	cat = of
	name = "Mouth"
	var s := SphereShape3D.new()
	s.radius = REACH
	_q.shape = s
	_q.collision_mask = World.L_PROPS


func _ready() -> void:
	motion = cat.get_node_or_null("Motion") as CatMotion


func _physics_process(dt: float) -> void:
	_wait -= dt
	var free := cat.mode == Cat.Mode.GROUND and not cat.locked and not cat.is_busy()
	var press := Input.is_action_just_pressed(&"mouth") and World.state == &"playing" and _wait <= 0.0
	_look -= 1
	if cat.holding != null or not free: near = null
	elif press or _look <= 0:                        # ten times a second is enough for the prompt, the key looks again
		_look = 6
		near = _find()
	elif not is_instance_valid(near): near = null
	if is_instance_valid(cat.holding) and cat.holding is Prop: Props.follow_room(cat.holding)
	_keys(dt, press)


## With something in the mouth the key drops it at once. Else a tap takes, and a long press bites, or takes when there is nothing to bite.
func _keys(dt: float, press: bool) -> void:
	if _tie >= 0.0:                                  # yarn in the mouth beside something: held long enough it is tied, else it falls
		_tie += dt
		var where := Bungee.can_tie(cat)
		if Input.is_action_pressed(&"mouth") and not where.is_empty() and _tie < Bungee.TIE: return
		_wait = 0.25
		if _tie >= Bungee.TIE and not where.is_empty(): Bungee.tie(cat, where)
		elif cat.holding: drop(_swing())
		_tie = -1.0
		return
	if press:
		if cat.holding and not Bungee.can_tie(cat).is_empty():
			_tie = 0.0
			return
		if cat.holding:
			_wait = 0.25
			drop(_swing())
			return
		_key = 0.0
	if _key < 0.0 or cat.bite.on:
		if cat.bite.on: _key = -1.0
		return
	_key += dt
	if Input.is_action_pressed(&"mouth") and _key <= CatBite.HOLD + 0.03: return
	_key = -1.0
	_wait = 0.25
	if is_instance_valid(near) and cat.listening(): take(near)


## Dropped out of a fast turn or a run it flies a little.
func _swing() -> Vector3:
	var fast := absf(cat.turn)
	if fast < 5.0: return Vector3.ZERO
	return cat.global_basis.x * -signf(cat.turn) * fast * 0.45 + Vector3.UP * 1.2


func _process(_delta: float) -> void:
	if not is_instance_valid(cat.holding):
		cat.holding = null
		return
	var p := cat.holding as Prop
	if p == null: return
	if p.is_broken: cat.holding = null
	else: p.global_transform = _at_mouth() * _hold


func _at_mouth() -> Transform3D:
	return motion.mouth() if motion else cat.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.20, -0.27))


func _find() -> Prop:
	var nose := cat.global_transform * Vector3(0, 0.10, -0.24)
	var best: Prop = null
	var least := REACH
	_q.transform.origin = nose
	for h: Dictionary in cat.space.intersect_shape(_q, 24):
		var p := h.collider as Prop
		if p == null or not p.can_carry or p.is_broken or p.carried: continue
		var far := p.center().distance_to(nose)
		if far >= least or (p.center() - cat.global_position).dot(-cat.global_basis.z) <= 0.05 or not _is_open(p): continue
		least = far
		best = p
	return best


## Can the head get to it? Straight, or with a raised head over the rim of a bowl or a box. Not through a door or the front of a drawer.
func _is_open(p: Prop) -> bool:
	var low := cat.global_transform * Vector3(0, 0.12, -0.12)
	var high := cat.global_transform * Vector3(0, 0.26, -0.16)
	var mid := p.center()
	var top := Vector3(mid.x, (p.global_transform * p.look.box).end.y - 0.003, mid.z)
	if cat.ray(low, mid).is_empty() or cat.ray(low, top).is_empty(): return true
	return cat.ray(low, high).is_empty() and (cat.ray(high, mid).is_empty() or cat.ray(high, top).is_empty())


func take(p: Prop) -> void:
	var b := Bite.new()
	World.stage.add_child(b)
	b.spot = cat.global_transform
	b.mouth = p.center()
	b.global_position = p.center()
	b.thing = p
	b.work = func() -> void:
		if is_instance_valid(b.thing): _grab(b.thing)
	if not cat.do_verb(&"pick", b): b.queue_free()


func _grab(p: Prop) -> void:
	if not is_instance_valid(p) or p.is_broken or p.carried or p.center().distance_to(cat.global_position) > 0.6 or not _is_open(p): return
	p.touch(&"cat")
	if not p.claim(&"mouth"): return
	p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	p.freeze = true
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
	var p: Prop = cat.holding as Prop if is_instance_valid(cat.holding) else null
	cat.holding = null
	if p == null: return
	p.unclaim(&"mouth")
	p.freeze = false
	p.linear_velocity = cat.velocity * 0.7 + push
	p.touch(&"cat")
	p.add_collision_exception_with(cat)
	var id := p.get_instance_id()                    # it may break and be gone within this time
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		var q := instance_from_id(id) as Prop
		if q: q.remove_collision_exception_with(cat))
	Bus.cat_did.emit(&"drop", p)
	dropped.emit(p, p.global_position)
	if World.human and World.human.global_position.distance_to(p.global_position) < 1.3: Bus.cute.emit(&"gift", p.global_position, 0.6)

class_name Plunger
extends Node
## The plunger beside the toilet. Hit hard enough, it sticks to what it meets: the floor, a wall, the refrigerator, the robot. A paw, a tooth or a hand gets it off again, with the noise that it makes.
##   Plunger.now   prop (a Prop like every other one), stuck (what it sticks to or null), take(), hold_at(p), put_down(p), let_go()

const PLACE := Vector3(2.76, 0.0, -2.57)          ## in the corner by the door. Beside the toilet it stood between the cat and the paper
const STICKS := 1.9              ## metres per second with the rubber ahead
const TALL := 0.46

static var now: Plunger

var prop: Prop
var stuck: Node3D
var sticks := 0                  ## for the tests
var _at := Transform3D.IDENTITY  ## its place in the space of what it sticks to
var _free := 0.0                 ## seconds until it can stick again
var _swing := 0.0
var _swing_v := 0.0
var _taken := false
var _was := Vector3.ZERO         ## its speed one tick ago


static func steps() -> Array:
	return [{"at": 730, "name": "Hoping that nobody needs a plunger", "run": func() -> void:
		if World.props == null or World.house == null: return
		World.stage.add_child(Plunger.new())}]


func _init() -> void:
	now = self
	name = "Plunger"


func _exit_tree() -> void:
	if now == self: now = null


func _ready() -> void:
	prop = Props.make(&"plunger", Transform3D(Basis(Vector3.UP, 0.4), PLACE))
	prop.home = prop.global_transform
	prop.body_entered.connect(_meets)
	prop.sleeping_state_changed.connect(func() -> void: if not prop.sleeping: set_physics_process(true))
	var paw := World.cat.get_node_or_null("Paw") as CatPaw if World.cat else null
	if paw: paw.swatted.connect(func(what: Node, at: Vector3) -> void: if stuck and (what == prop or what != stuck and at.distance_to(prop.center()) < 0.2): let_go((prop.center() - World.cat.global_position).normalized() * 1.5))
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": put_down(PLACE))
	Bus.morning.connect(func(_d: int) -> void: if stuck and not Toys.is_seen(prop.center()): put_down(PLACE))


func _meets(what: Node) -> void:
	if stuck or _taken or prop.carried or Props.now() < _free or not what is Node3D or what is Cat or what is Prop and (what as Prop).mass < 0.6: return
	var fast := _was.length()
	var down := -prop.global_basis.y
	if fast < STICKS or _was.normalized().dot(down) < 0.15: return
	var from := prop.global_transform * Vector3(0, 0.10, 0)
	var space := prop.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + down * 0.22, World.SOLID | World.L_PROPS | World.L_HUMAN, [prop.get_rid()])
	var h := space.intersect_ray(q)
	if h.is_empty(): 
		q.to = from + _was.normalized() * 0.22
		h = space.intersect_ray(q)
	if h.is_empty() or h.collider is Cat: return
	stick.call_deferred(h.collider, h.position, h.normal)


func stick(what: Node3D, at: Vector3, normal: Vector3) -> void:
	if stuck or not is_instance_valid(what) or not is_instance_valid(prop) or prop.carried: return
	stuck = what
	sticks += 1
	var x := normal.cross(Vector3.UP)
	if x.length() < 0.1: x = prop.global_basis.x.slide(normal)
	x = x.normalized()
	_robot_knows(true)
	prop.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	prop.freeze = true
	prop.global_transform = Transform3D(Basis(x, normal, x.cross(normal)), at)
	_at = what.global_transform.affine_inverse() * prop.global_transform
	_swing = 0.0
	_swing_v = 9.0
	Sfx.play(&"plunger", at, 3.0, 0.75)
	World.noise(at, 0.4, &"plunger", prop)
	if prop.who == &"cat": Toys.trick(&"plunger", "It stays", 35, at)
	set_physics_process(true)


## The robot does not bump into what stands on its own back.
func _robot_knows(yes: bool) -> void:
	var q := stuck.get("_q") as PhysicsShapeQueryParameters3D if stuck is RobotVac else null
	if q == null: return
	var l := q.exclude
	l.erase(prop.get_rid())
	if yes: l.append(prop.get_rid())
	q.exclude = l


func let_go(push := Vector3.ZERO) -> void:
	if stuck == null: return
	_robot_knows(false)
	stuck = null
	_free = Props.now() + 0.5
	if not is_instance_valid(prop): return
	prop.freeze = false
	prop.linear_velocity = push + prop.global_basis.y * 1.2 + Vector3.UP * 0.5
	prop.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 6.0
	Sfx.play(&"plunger", prop.center(), 3.0, 1.15)


## It goes along with what it sticks to, and its handle swings for a while.
func _physics_process(dt: float) -> void:
	if not is_instance_valid(prop):
		set_physics_process(false)
		return
	if stuck == null:
		_was = prop.linear_velocity                      # a hit is told only when the speed is gone
		if prop.sleeping or prop.freeze: set_physics_process(false)
		return
	if not is_instance_valid(stuck) or not stuck.is_inside_tree() or prop.carried:
		if is_instance_valid(stuck): _robot_knows(false)
		stuck = null
		if not prop.carried: prop.freeze = false
		return
	_swing_v += (-_swing * 900.0 - _swing_v * 4.0) * dt
	_swing += _swing_v * dt
	var t := (stuck.global_transform * _at).orthonormalized()
	prop.global_transform = t * Transform3D(Basis(Vector3.RIGHT, clampf(_swing, -0.3, 0.3)), Vector3.ZERO)
	if not prop.freeze:
		if stuck is RobotVac: prop.freeze = true         # the robot bumps into what stands on its own back, a paw tells us itself (swatted)
		else: let_go()
	Props.follow_room(prop)


# =====================================================================  a hand

func take() -> bool:
	if not is_instance_valid(prop) or prop.carried and not _taken: return false
	if stuck: let_go()
	if not _taken and not prop.claim(&"plunger"): return false
	_taken = true
	prop.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	prop.freeze = true
	return true


## The rubber stands here.
func hold_at(p: Vector3) -> void: if _taken and is_instance_valid(prop): prop.global_transform = Transform3D(Basis(Vector3.UP, 0.4), p)


## Where the hand holds it: a node that goes along.
func grip() -> Node3D:
	var g := prop.get_node_or_null(^"Grip") as Node3D
	if g: return g
	g = Node3D.new()
	g.name = "Grip"
	g.position.y = TALL - 0.05
	prop.add_child(g)
	return g


func put_down(p: Vector3) -> void:
	if not is_instance_valid(prop): return
	_robot_knows(false)
	stuck = null
	if _taken:
		_taken = false
		prop.unclaim(&"plunger")
	elif prop.carried: return
	prop.freeze = true
	prop.global_transform = Transform3D(Basis(Vector3.UP, 0.4), p)
	prop.reset_physics_interpolation()
	prop.start_again()
	prop.freeze = false
	set_physics_process(true)
	Props.follow_room(prop)

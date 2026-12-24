class_name ToyBody
extends RigidBody3D
## A piece of furniture that the cat can set in motion: the office chair, a box, a basket, a bowl. At rest it is as fixed as any other furniture and costs nothing:
## the body is frozen and has no layer, and `solids` (a StaticBody3D beside it, also seen by Robin's map) holds its shapes. wake() makes a real body of it, and when it lies still again it goes back to sleep there.
## It does not slide on its shapes but on `feet`: rays that hold it a little above the floor. So no edge of a rug and no gap between two floors stops it, and it tips over an edge by itself.
##
## A toy gives: feet, and overrides _roll(state, dt) for its own forces and _hit(what, at, speed, normal) for collisions.
## Shapes: solid(size, at, surf, gi) adds one to the resting body, core(shape, at) one to the moving body.

const LIFT := 0.03               ## the moving shapes should begin this much above the floor
const PROBE := 0.14              ## a ray begins this much above its foot
const DOWN := 0.05               ## and ends this much below it
const PUSHES := 6.0              ## seconds that it may take to get out of a doorway
const STILL := 0.45              ## seconds without motion until it rests

class Solids extends StaticBody3D:
	var toy: ToyBody
	func shove(at: Vector3, impulse: Vector3) -> void: toy.shove(at, impulse)

static var cost_usec := 0       ## time spent for all toys that move, for the tests

var title := "toy"               ## the name in the saved life
var room: StringName = &""
var home := Transform3D.IDENTITY
var awake := false
var solids := Solids.new()
var feet := PackedVector3Array()
var wide := 0.3                  ## radius of the free space that it needs
var floor_surf: StringName = &"wood"
var grounded := 0                ## feet that stand
var trips := 0                   ## how often it went to rest, for the tests
var _still := 0.0
var _seen_at := Vector3.INF
var _good := Transform3D.IDENTITY          ## the last place where it could stay
var _sunk := 0.0
var _long := 0.0
var _long_at := Vector3.INF
var _hush := 0.0
var _was := Vector3.ZERO
var _learned := Vector3.INF
var _ray := PhysicsRayQueryParameters3D.new()
var _room_wait := 0.0
var _push := Vector3.ZERO        ## it stands in a doorway: out of there
var _pushed := 0.0


func _init() -> void:
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 6
	continuous_cd = true
	var skin := PhysicsMaterial.new()
	skin.friction = 0.12
	skin.bounce = 0.35
	physics_material_override = skin
	solids.toy = self
	solids.name = "Solids"
	solids.collision_layer = World.L_FURNITURE
	solids.collision_mask = 0
	add_child(solids)


func _ready() -> void:
	_ray.collision_mask = World.SOLID
	_ray.exclude = [get_rid(), solids.get_rid()]
	set_physics_process(false)


## One box of the resting body. The light of the room knows it, too.
func solid(size: Vector3, at: Transform3D, surf: StringName, gi: Color, parent: Node3D = solids) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.transform = at
	parent.add_child(c)
	if not solids.has_meta("surf"): solids.set_meta("surf", surf)
	var n := Node3D.new()
	n.transform = at
	parent.add_child(n)
	Kit.mark(n, surf, gi, size)


func core(shape: Shape3D, at: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = at
	add_child(c)


## It is not part of a room any more, but it is shown and hidden with the room where it is. Before step 600: Robin's map finds it there.
func move_in() -> void:
	var at := global_transform
	if get_parent() != World.stage: reparent(World.stage)
	home = at
	_good = at
	_learned = at.origin
	room = Props.room_of(at.origin)
	if World.house and World.house.get("view"): World.house.view.attach(room, self)


func keep_in_life() -> void:
	if World.sim: (World.sim as Sim).keepers[title] = self
	Bus.day_started.connect(func(_day: int) -> void: go_home())


func pack() -> Dictionary:
	if awake or _good.is_equal_approx(home): return {}
	return {"at": [_good.origin.x, _good.origin.y, _good.origin.z, _good.basis.get_euler().y]}


func unpack(d: Dictionary) -> void:
	var a: Array = d.get("at", [])
	_put(Transform3D(Basis(Vector3.UP, float(a[3])), Vector3(a[0], a[1], a[2])) if a.size() == 4 else home)


func is_home() -> bool: return not awake and global_position.distance_to(home.origin) < 0.02


## Overnight somebody has tidied up. Only when nobody looks, and never with a cat on it.
func go_home() -> void:
	if is_home() or Toys.is_seen(global_position) or Toys.is_seen(home.origin): return
	if World.cat and World.cat.global_position.distance_to(global_position) < 0.7: return
	_put(home)


func _put(at: Transform3D) -> void:
	if awake: _sleep()
	global_transform = at
	reset_physics_interpolation()
	_good = at
	_rested()


# =====================================================================  motion

## Paws, heads and flying things. impulse: newton seconds.
func shove(at: Vector3, impulse: Vector3) -> void:
	wake()
	apply_impulse(impulse, at - global_position)


func wake() -> void:
	_still = 0.0
	if awake: return
	awake = true
	solids.collision_layer = 0
	collision_layer = World.L_PROPS                      # not furniture: the eye of the player must not get stuck at the wall of a box in which the cat sits
	collision_mask = World.L_WORLD | World.L_FURNITURE | World.L_PROPS | World.L_CAT | World.L_HUMAN | World.L_DEBRIS
	freeze = false
	sleeping = false
	_was = Vector3.ZERO
	set_physics_process(true)
	_woke()


func _sleep() -> void:
	awake = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = true
	collision_layer = 0
	collision_mask = 0
	_rests()
	solids.collision_layer = World.L_PROPS if _is_watched() else World.L_FURNITURE
	set_physics_process(_is_watched())


func _woke() -> void: pass
func _rests() -> void: pass
func _roll(_s: PhysicsDirectBodyState3D, _dt: float) -> void: pass
func _hit(_what: Object, _at: Vector3, _speed: float, _normal: Vector3) -> void: pass
func _may_rest() -> bool: return true


## A cat is in it. A hand may take it out, and nobody tells the toy.
func _is_watched() -> bool: return false
func _look_after() -> void: pass


func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if not awake: return
	var t0 := Time.get_ticks_usec()
	_forces(s, s.step)
	cost_usec += Time.get_ticks_usec() - t0


func _forces(s: PhysicsDirectBodyState3D, dt: float) -> void:
	_hush -= dt
	for i in (s.get_contact_count() if _hush <= 0.0 else 0):
		var n := s.get_contact_local_normal(i)
		var b := s.get_contact_collider_object(i)
		if b == null or n.y > 0.6: continue
		var hit := -(_was - s.get_contact_collider_velocity_at_position(i)).dot(n)
		if hit > 0.35:
			_hush = 0.12
			_hit(b, s.get_contact_collider_position(i), hit, n)
			break
	_stand(s, dt)
	_roll(s, dt)
	if s.linear_velocity.length() > 9.0: s.linear_velocity = s.linear_velocity.limit_length(9.0)
	_was = s.linear_velocity


## Every foot is held at its height above the floor. A foot over an edge finds nothing, and the thing tips.
func _stand(s: PhysicsDirectBodyState3D, dt: float) -> void:
	grounded = 0
	_sunk = 0.0
	var x := s.transform
	var space := s.get_space_state()
	var share := mass / maxf(feet.size(), 1.0)
	for f in feet:
		var p := x * f
		_ray.from = p + x.basis.y * PROBE
		_ray.to = p - x.basis.y * DOWN
		var h := space.intersect_ray(_ray)
		if h.is_empty() or (h.normal as Vector3).y < 0.7: continue
		grounded += 1
		if grounded == 1 and h.collider: floor_surf = World.surface(h.collider)
		var off := ((h.position as Vector3) - p).y
		_sunk += off
		var v := (s.linear_velocity + s.angular_velocity.cross(p - x.origin)).y
		var want := clampf(off * 18.0, -0.6, 2.4)
		var j := (want - v + 9.8 * gravity_scale * dt) * share
		if off < -0.012: continue                        # in the air: only gravity
		if j > 0.0: s.apply_impulse(Vector3.UP * minf(j, share * 3.0), p - x.origin)


func _physics_process(dt: float) -> void:
	if not awake:                                        # it lies still with a cat in it
		_look_after()
		if not _is_watched():
			solids.collision_layer = World.L_FURNITURE
			set_physics_process(false)
			_learned = Vector3.INF
			_rested()
		return
	var t0 := Time.get_ticks_usec()
	_move(dt)
	cost_usec += Time.get_ticks_usec() - t0


func _move(dt: float) -> void:
	_room_wait -= dt
	if _room_wait <= 0.0:
		_room_wait = 0.25
		_follow_room()
		if global_position.y < -0.6 or not Props.INSIDE.grow(0.3).has_point(global_position):
			_lose()
			return
	if _push != Vector3.ZERO: _drift(dt)
	var moved := global_position.distance_to(_seen_at)                   # the speed itself holds one tick of gravity
	_seen_at = global_position
	_still = _still + dt if moved < 0.0008 and angular_velocity.length() < 0.15 and _may_rest() else 0.0
	_long += dt
	if _long > 2.0:                                      # it trembles between two things and gets nowhere
		_long = 0.0
		if global_position.distance_to(_long_at) < 0.03 and _may_rest(): _still = 4.0
		_long_at = global_position
	if _still < STILL: return
	if grounded == 0 and global_basis.y.y > 0.7 and _still < 3.0: return
	var out := way_out(global_position, wide)
	if out != Vector3.ZERO and _pushed < PUSHES:             # it stands in a doorway: it goes on a little, or the door and Robin cannot pass
		_push = out
		_still = 0.0
		return
	_push = Vector3.ZERO
	_pushed = 0.0
	if is_stuck() or out != Vector3.ZERO and way_out(_good.origin, wide) == Vector3.ZERO and not Toys.is_seen(global_position): _put(_good)
	else:
		if grounded > 0 and global_basis.y.y > 0.97: global_position.y += clampf(_sunk / grounded, -0.05, 0.05)          # a cat in it presses it down
		_good = Transform3D(Basis(Vector3.UP, global_basis.get_euler().y), global_position) if global_basis.y.y > 0.97 else global_transform
		_sleep()
		_rested()


func _drift(dt: float) -> void:
	if _pushed < 2.5 and _pushed + dt >= 2.5: _push = -_push           # a door leaf is in the way here: then through to the other side
	_pushed += dt
	if way_out(global_position, wide + 0.06) == Vector3.ZERO or _pushed > PUSHES:
		_push = Vector3.ZERO
		return
	var v := linear_velocity
	if v.dot(_push) < 0.55: linear_velocity = Vector3(move_toward(v.x, _push.x * 0.55, dt * 9.0), v.y, move_toward(v.z, _push.z * 0.55, dt * 9.0))


func _rested() -> void:
	trips += 1
	_follow_room()
	if global_position.distance_to(_learned) > 0.08:
		_learned = global_position
		if World.human and World.human.has_method(&"learn_house") and World.is_booted: World.human.call(&"learn_house")


func _follow_room() -> void:
	var r := Props.room_of(global_position)
	if r == room or r == &"outside": return
	if World.house and World.house.get("view"): World.house.view.move(self, room, r)
	room = r


## Out of the world. That must never happen, but then it is simply back.
func _lose() -> void:
	push_warning("%s was lost at %s" % [title, global_position])
	_throw_off()
	_put(_good)


func _throw_off() -> void: pass


## Has it come to rest inside of something?
func is_stuck() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = World.L_WORLD
	q.exclude = [get_rid(), solids.get_rid()]
	var b := SphereShape3D.new()
	b.radius = 0.06
	q.shape = b
	q.transform.origin = global_position + Vector3.UP * 0.14
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## The way out of a door or an arch for a thing with this radius, or ZERO when it is not in the way.
static func way_out(p: Vector3, r: float) -> Vector3:
	for o: Dictionary in Plan.OPENINGS.values():
		if o.kind == "window" or p.y > 0.5 or float(o.to - o.from) > 1.6: continue           # beside a thing in a wide arch there is room enough
		var along := p.x if o.run == "x" else p.z
		var off := (p.z if o.run == "x" else p.x) - float(o.at)
		var side := signf(off) if off != 0.0 else 1.0
		var deep := r + 0.22                                                 # nobody can walk round it when it is nearer
		var normal := Vector3(0, 0, 1) if o.run == "x" else Vector3(1, 0, 0)
		var into := -1.0
		if o.kind == "door":
			var mid := Vector3((o.from + o.to) * 0.5, 0, o.at) if o.run == "x" else Vector3(o.at, 0, (o.from + o.to) * 0.5)
			if Plan.room_at(mid + normal * 0.3 * side) == o.get("into", &""): deep = r + float(o.to - o.from) + 0.05         # here the leaf swings
		if along < o.from - r - 0.02 or along > o.to + r + 0.02 or absf(off) > deep: continue
		into = side
		return normal * into
	return Vector3.ZERO

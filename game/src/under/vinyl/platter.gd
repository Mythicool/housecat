extends AnimatableBody3D
## One record, as big as a dance floor. Its origin is the middle of its upper side. It turns in the physics tick only, a little warped, so that the rim rises and sinks.
## The law of the turning floor for all that is not the cat: slow records carry things along, above 40 turns a minute the outermost slide away, and they leave the rim along the tangent.
## The cat has the same law in dancer.gd.

const HOLDS := 40.0                    ## turns a minute at which nothing stays at the rim of the largest record any more
const FLIES := 60.0                    ## and at which it is thrown off
const RIM := 4.2                       ## metres from the middle where these two numbers count. Further in it takes more
const THICK := 0.07
const FASTEST := 9.0                   ## metres per second of what leaves the rim
const STICKS := 0.3                    ## metres per second over the floor: what is slower than that lies still on it
const LOOK_AGAIN := 0.12               ## seconds between two looks for things that lie on it
const DEBRIS := 1 << 7                 ## the layer of the loose coins
const MANY := 64                       ## things that one record carries at the same time

var number := 0
var radius := 4.5
var gear := 1.0                        ## turns for each turn of the first record. Negative: the other way round
var warp := 0.010                      ## radians
var speed := 0.0                       ## radians per second now, positive = to the left, seen from above
var angle := 0.0
var of: Node                           ## the part (parts/vinyl.gd)
var things: Array[RigidBody3D] = []    ## what lies on it
var _look := 0.0
var _at := Vector3.ZERO
var _feel := PhysicsShapeQueryParameters3D.new()


func setup(part: Node, i: int, at: Vector3, r: float, geared: float, warped: float) -> void:
	of = part
	number = i
	radius = r
	gear = geared
	warp = warped
	_at = at
	name = "Record%d" % (i + 1)
	sync_to_physics = false
	collision_layer = World.L_FURNITURE
	collision_mask = 0
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = THICK
	c.shape = s
	c.position.y = -THICK * 0.5
	add_child(c)
	Kit.mark(self, &"plastic")
	set_meta(&"dust", 0.35)
	add_to_group(&"under_blow")
	transform = place_at(0.0)
	var room := CylinderShape3D.new()
	room.radius = r + 0.8
	room.height = 1.45
	_feel.shape = room
	_feel.transform.origin = at + Vector3.UP * 0.475
	_feel.collision_mask = World.L_PROPS | DEBRIS
	_look = LOOK_AGAIN * i / 3.0          # the three do not look in the same tick


func place_at(a: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, warp), _at)


## The part has worked out how fast all of them turn now.
func turn(w: float, dt: float) -> void:
	speed = w * gear
	angle = wrapf(angle + speed * dt, -PI, PI)
	transform = place_at(angle)


func rest() -> void:
	speed = 0.0
	angle = 0.0
	things.clear()
	transform = place_at(0.0)
	reset_physics_interpolation()


## Turns a minute.
func rpm() -> float: return absf(speed) * 60.0 / TAU


## The speed of the floor below a point.
func flow(p: Vector3) -> Vector3:
	return Vector3(p.z - _at.z, 0.0, _at.x - p.x) * speed


## The speed that brings a point in one tick exactly to where the floor below it will be.
func _next(p: Vector3, dt: float) -> Vector3:
	var arm := Vector3(p.x - _at.x, 0.0, p.z - _at.z)
	return (arm.rotated(Vector3.UP, speed * dt) - arm) / dt


func from_middle(p: Vector3) -> float: return Vector2(p.x - _at.x, p.z - _at.z).length()


## How hard it is to stay at this distance from the middle, in turns a minute at the rim of the largest record.
func pull(r: float, w := speed) -> float: return absf(w) * 60.0 / TAU * sqrt(r / RIM)


func is_over(p: Vector3, more := 0.0) -> bool:
	return from_middle(p) < radius + more and p.y > _at.y - 0.25 and p.y < _at.y + 1.2


# --- loose things ---

func carry(dt: float) -> void:
	_look -= dt
	if _look <= 0.0:
		_look = LOOK_AGAIN
		_find()
	if absf(speed) < 0.02: return
	for b in things:
		if not is_instance_valid(b) or b.freeze or b is Prop and (b as Prop).carried: continue
		_carry_one(b, dt)


## The engine knows who is near. To ask all loose things of the hall for their place took 1.3 ms on a good computer, and three records did it in the same tick.
func _find() -> void:
	things.clear()
	for hit in get_world_3d().direct_space_state.intersect_shape(_feel, MANY):
		var b := hit.collider as RigidBody3D
		if b and is_over(b.global_position, 0.8): things.append(b)


func _carry_one(b: RigidBody3D, dt: float) -> void:
	var p := b.global_position
	var r := from_middle(p)
	var out := Vector3(p.x - _at.x, 0.0, p.z - _at.z) / maxf(r, 0.01)
	var hard := pull(r)
	var v := Vector3(b.linear_velocity.x, 0.0, b.linear_velocity.z)
	if (r > radius or hard >= HOLDS) and v.length() > FASTEST:          # along the tangent, but not through the wall of the hall
		v = v.normalized() * FASTEST
		b.linear_velocity = v + Vector3.UP * b.linear_velocity.y
	if r > radius: return
	b.sleeping = false
	if absf(b.linear_velocity.y) > 0.7 or hard < 9.0: return          # in the air, or so slow that friction alone is enough
	var goal := _next(p, dt)
	var want := (goal - v) * 9.0
	if hard < HOLDS and want.length() < STICKS * 9.0:          # it rides along to the millimetre, as a sitting cat does. With forces alone a die crept over the record until it pushed the cat away
		b.linear_velocity = goal + Vector3.UP * b.linear_velocity.y
		b.angular_velocity.y = speed
		return
	if hard < HOLDS: want -= out * v.length_squared() / maxf(r, 0.2)          # as much as its own speed needs: with that of the floor a slow thing was pulled inwards
	else: want = want.limit_length(16.0) + out * 5.0 * clampf(hard / HOLDS - 1.0, 0.0, 1.0)
	b.apply_central_force(want.limit_length(90.0) * b.mass)
	if hard < HOLDS: b.angular_velocity.y = lerpf(b.angular_velocity.y, speed, 1.0 - exp(-8.0 * dt))


## The needle scratches: everything on it jumps.
func hop(up: float) -> void:
	for b in things:
		if not is_instance_valid(b) or b.freeze: continue
		b.sleeping = false
		b.linear_velocity.y = up * randf_range(0.75, 1.25)
		b.angular_velocity += Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * up * 1.6


## A sneeze or a wind. Only the nearest record answers, the others follow by their belts.
func blown(from: Vector3, way: Vector3, power: float) -> void: of.call(&"blast", self, from, way, power)

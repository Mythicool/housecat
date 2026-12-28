extends AnimatableBody3D
## Origin at floor level. One body is the platform, the label target, and the cat's seat.

const SIZE := Vector3(0.70, 0.28, 0.90)
const SEAT := Transform3D(Basis.IDENTITY, Vector3(0, 0.282, 0))
const MASS := 9.0

var body: AnimatableBody3D:
	get: return self
var dot: Node3D
var mood: StringName = &"work"
var load: Prop
var number: int
var index: int
var velocity := Vector3.ZERO
var odometer := 0.0
var brakes := 0.0
var caught := 0
var rides := 0.0
var love := false
var patience := 0.0
var wait_for := 0.0
var called := Vector3.INF
var slip := 0.0
var recoil := Vector3.ZERO
var booked := false
var target := Vector3.INF
var speed := 0.0
var orders := {}
var _hit := KinematicCollision3D.new()


func make(parent: Node3D, i: int) -> void:
	number = i
	name = "Mover%02d" % (i + 1)
	sync_to_physics = false
	collision_layer = World.L_FURNITURE
	collision_mask = World.SOLID
	add_to_group(&"depot_mover")
	set_meta(&"mover", self)
	set_meta(&"mass", MASS)
	Kit.mark(self, &"metal")
	var shape := BoxShape3D.new()
	shape.size = SIZE - Vector3.UP * 0.035
	var collision := CollisionShape3D.new()
	collision.position.y = SIZE.y - shape.size.y * 0.5
	collision.shape = shape
	add_child(collision)
	parent.add_child(self)
	dot = Node3D.new()
	dot.name = "Dot%02d" % (i + 1)
	parent.add_child(dot)


func reset(at: Vector3, next: Vector3, cell: int) -> void:
	index = cell
	look_at_from_position(at, next)
	mood = &"work"
	target = next
	dot.position = at - basis.z * 1.5 + Vector3.UP * 0.009
	velocity = Vector3.ZERO
	brakes = 0.0
	caught = 0
	rides = 0.0
	love = false
	patience = 0.0
	wait_for = 0.0
	called = Vector3.INF
	slip = 0.0
	recoil = Vector3.ZERO
	booked = false
	orders.clear()
	reset_physics_interpolation()


func ride_words() -> String: return "Jump off"


func get_off(cat: Cat) -> Vector3:
	# A straight jump lands on the same plate. Add a spring in the direction of the gaze.
	brakes = 0.6
	var aim := cat.view_dir()
	aim.y = 0.0
	return velocity + aim.normalized() * 2.2


func take(parcel: Prop) -> bool:
	if is_instance_valid(load) or not parcel.claim(&"movers"): return false
	load = parcel
	parcel.freeze = true
	parcel.collision_mask = 0
	parcel.collision_layer = 0
	parcel.global_transform = global_transform * SEAT
	parcel.visible = true
	parcel.reset_physics_interpolation()
	return true


func unload(v: Vector3, cause: StringName = &"mover") -> Prop:
	var cargo := load
	load = null
	if not is_instance_valid(cargo): return null
	cargo.unclaim(&"movers")
	cargo.touch(cause)
	cargo.linear_velocity = v
	return cargo


func drive(goal: Vector3, pace: float, state: StringName) -> void:
	target = Vector3(goal.x, 0.0, goal.z)
	speed = pace
	mood = state


func roll(dt: float, power: float) -> void:
	brakes = maxf(0.0, brakes - dt)
	slip = maxf(0.0, slip - dt)
	var offset := target - position
	offset.y = 0.0
	var dir := offset.normalized()
	var desired := Vector3.ZERO
	if dir != Vector3.ZERO and speed > 0.0:
		var yaw := atan2(-dir.x, -dir.z)
		rotation.y = rotate_toward(rotation.y, yaw, dt * 5.2 * minf(1.4, power))
		# Stop and turn on a square, except when playing or in a hurry.
		if -basis.z.dot(dir) > (0.995 if mood == &"work" else 0.5):
			desired = dir * minf(speed * power, offset.length() / dt)
	if brakes > 0.0:
		velocity = velocity.move_toward(Vector3.ZERO, dt * 3.5)
	elif slip > 0.0:
		velocity = velocity.move_toward(desired, dt * 1.25)
	else:
		velocity = desired
	if power < 0.001: velocity = Vector3.ZERO
	var motion := (velocity + recoil * minf(1.0, power)) * dt
	recoil = recoil.move_toward(Vector3.ZERO, dt * 6.0)
	# Grid points are known to be clear. Off the grid, a driver can find a stair,
	# a belt foot or a wall. Slide along the obstruction instead of walking through.
	if mood not in [&"work", &"retracing"] and motion != Vector3.ZERO and test_move(transform, motion, _hit):
		motion = motion.slide(_hit.get_normal())
		if test_move(transform, motion): motion = Vector3.ZERO
	var before := position
	var south := 22.2 if mood == &"van" else maxf(19.7, before.z)
	position = (before + motion).clamp(Vector3(-56.35, 0, -19.7), Vector3(-21.65, 0, south))
	odometer += position.distance_to(before)
	if is_instance_valid(load): load.global_transform = global_transform * SEAT

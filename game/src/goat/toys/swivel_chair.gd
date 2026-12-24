class_name SwivelChair
extends ToyBody
## The office chair. A swat, a jump onto it or a run into it, and it turns and rolls. The cat on the seat is taken along: the stick to one side pushes off for more speed, the stick ahead lets it roll,
## and the jump key lets go: the cat flies off to where its nose points at that moment.
## The lower part (this body) rolls, the seat (Seat) turns by itself. OfficeChair builds its looks.

const FASTEST := 18.0            ## radians per second
const KICK := 7.5                ## what the paw adds, radians per second in a second
const ARM := 0.39                ## metres from the middle to the cat that lets go
const TOP := 0.487               ## height of the seat
const ROLL := 2.2                ## metres per second, the fastest that a paw can push it
const HEAVY := 11.0

static var now: SwivelChair

class Seat extends AnimatableBody3D:
	var chair: SwivelChair
	func _init() -> void:
		sync_to_physics = false
		collision_layer = World.L_FURNITURE
		collision_mask = 0
		set_meta("surf", &"fabric")
	func shove(at: Vector3, impulse: Vector3) -> void: chair.swat(at, impulse)
	func steer(cat: Cat, stick: Vector2, dt: float) -> void: chair.steer(cat, stick, dt)
	func get_off(cat: Cat) -> Vector3: return chair.let_go(cat)
	func ride_words() -> String: return "Let go"


## The key "use": up on it, and the first push. From behind, where the back is in the way, a paw turns it first.
class Board extends Interact:
	var chair: SwivelChair
	var _up := true
	func can(cat: Cat) -> bool:
		if chair.rider or absf(chair.spin) > 6.0: return false
		var p := chair.seat.global_transform * Vector3(0, SwivelChair.TOP - 0.42, -0.02)
		var d := p - cat.global_position
		_up = absf(d.y) < 0.09 or cat.finder.on_top(cat.global_position, p, null, Vector3(d.x, 0, d.z).normalized(), true, true) != null
		if not _up and (Vector2(d.x, d.z).length() > 0.62 or d.y < 0.2): return false
		spot = Transform3D(Basis(Vector3.UP, cat.yaw), p) if _up else Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), cat.global_position)
		prompt = "Spin the chair" if _up else "Turn the chair"
		pose = &"" if _up else &"swat"
		return true
	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		if _up:
			chair.mount.call_deferred(cat, 5.0)
			return false
		if time < 0.2: return true
		chair.swat(cat.global_position + cat.ahead() * 0.3, (cat.ahead() * 0.6 + cat.global_basis.x) * 0.35)
		return false

var seat := Seat.new()
var spin := 0.0                  ## radians per second, + = to the left
var angle := 0.0
var rider: Cat
var rode := 0.0                  ## seconds of this ride with some speed
var _told := false
var _idle := 0.0
var _hum := -1
var _creak := 0.0
var _kick := 0.0
var _clash := PhysicsShapeQueryParameters3D.new()
var _knock := 0.0
var _robin := Timer.new()
var _glide := -1.0
var _from := Transform3D.IDENTITY


func _init() -> void:
	super()
	name = "SwivelChair"
	title = "chair"
	wide = 0.32
	mass = HEAVY
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	seat.name = "ChairUpper"
	seat.chair = self
	add_child(seat)
	for i in 3:                                          # it cannot tip, so three of the five are enough
		var a := TAU * i / 3.0 + 0.18
		feet.append(Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24))
	var star := CylinderShape3D.new()
	star.radius = 0.285
	star.height = 0.08
	core(star, Kit.put(0, 0.075, 0))
	var pan := CylinderShape3D.new()
	pan.radius = 0.255
	pan.height = 0.06
	core(pan, Kit.put(0, 0.43, 0))
	var back := BoxShape3D.new()
	back.size = Vector3(0.44, 0.34, 0.06)
	_clash.shape = back
	_clash.collision_mask = World.SOLID


static func steps() -> Array:
	return [
		{"at": 580, "name": "Oiling the office chair", "run": func() -> void:
			if is_instance_valid(now): now.move_in()},
		{"at": 724, "name": "Testing the office chair", "run": func() -> void:
			if is_instance_valid(now): now.begin()},
	]


func _ready() -> void:
	super()
	now = self
	angle = seat.rotation.y
	_clash.exclude = [get_rid(), solids.get_rid(), seat.get_rid()]
	add_collision_exception_with(seat)


func _exit_tree() -> void:
	if now == self and is_queued_for_deletion(): now = null


func begin() -> void:
	keep_in_life()
	var cat := World.cat as Cat
	if cat == null: return
	Toys.on_landing(_landed)
	var paw := cat.get_node_or_null("Paw") as CatPaw
	if paw: paw.swatted.connect(_pawed)
	var b := Board.new()
	b.chair = self
	b.verb = &"sit"
	b.rank = 1.2
	b.put_on(seat, Vector3(0, -0.10, 0), 0.32)
	_robin.wait_time = 0.3
	_robin.timeout.connect(_ask_robin)
	add_child(_robin)


# =====================================================================  the cat

## A jump onto the edge of the seat turns it, a jump into the back rolls it.
func _landed(on: Node, v: Vector3) -> void:
	var cat := World.cat as Cat
	if on != seat or rider or cat.acts.is_busy(): return
	var r := cat.global_position - global_position
	var turn := Vector3(r.x, 0, r.z).cross(v).y
	wake()
	linear_velocity += Vector3(v.x, 0, v.z) * 0.30
	if absf(turn) > 0.05: spin = clampf(spin + turn * 16.0, -FASTEST, FASTEST)
	elif v.length() > 1.2: spin += v.length() * 1.4 * (1.0 if randf() < 0.5 else -1.0)


## The cat remembers its last floor also when it is somewhere else.
func _is_on(cat: Cat) -> bool:
	var d := cat.global_position - global_position
	return Vector2(d.x, d.z).length() < 0.45 and absf(d.y - TOP) < 0.12


## push: radians per second for the start.
func mount(cat: Cat, push := 0.0) -> void:
	if rider or cat.mode == Cat.Mode.CARRIED: return
	wake()
	if push != 0.0:
		spin += push * (signf(spin) if absf(spin) > 0.3 else 1.0)
		_scratch_off(cat)
	var here := seat.global_transform.affine_inverse() * cat.global_transform
	var yaw := here.basis.get_euler().y
	if not cat.ride(seat, Transform3D(Basis(Vector3.UP, yaw), Vector3(0, TOP - 0.42, 0)), &"loaf"): return
	rider = cat
	seat.collision_layer = World.L_PROPS                 # the eye looks through the back that turns
	rode = 0.0
	_told = false
	_idle = 0.0
	add_collision_exception_with(cat)
	if _hum < 0: _hum = Toys.hum(&"chair_whirr", &"", self, -12.0)


func steer(cat: Cat, stick: Vector2, dt: float) -> void:
	_kick -= dt
	var fast := absf(spin)
	var m := Toys.motion()
	if m:                                              # flat, ears back, and it enjoys it
		m.mood_scared = move_toward(m.mood_scared, clampf((fast - 5.0) / 14.0, 0.0, 0.75), dt * 2.0)
		m.mood_playful = 0.7
	# it is pressed outwards, flatter and flatter, with its claws in the cushion
	var pressed := smoothstep(6.0, FASTEST, fast)
	cat.stunt.how = &"slide" if fast > (9.5 if cat.stunt.how == &"slide" else 11.0) else &"loaf"
	var seat_at := cat.stunt.at.basis
	cat.stunt.at.origin = Vector3(0, TOP - 0.42, 0) + seat_at.z * 0.10 * pressed + Vector3(0, 0, -0.03 * pressed)
	if absf(stick.x) > 0.3:
		spin = clampf(spin - stick.x * KICK * dt, -FASTEST, FASTEST)
		if _kick <= 0.0: _scratch_off(cat)
	if absf(stick.y) > 0.3 and cat.wish.length() > 0.2:
		var way := cat.wish.normalized()
		if linear_velocity.dot(way) < ROLL: linear_velocity += way * 3.2 * dt
		if _kick <= 0.0: _scratch_off(cat)
	if fast > 5.0: rode += dt
	if rode > 5.0 and not _told:
		_told = true
		Toys.trick(&"ride", "Office carousel", 40, cat.global_position)
	_idle = 0.0 if fast > 0.9 or stick.length() > 0.3 or linear_velocity.length() > 0.4 else _idle + dt
	if _idle > 0.6: _drop(cat, Vector3.ZERO, &"")


## One push of the paw against the floor, the desk, or whatever comes by.
func _scratch_off(cat: Cat) -> void:
	_kick = 0.38
	Toys.sound(&"chair_kick", &"claw_wood", cat.global_position, -4.0, 1.2)
	World.noise(global_position, 0.12, &"chair", self)


## The jump key.
func let_go(cat: Cat) -> Vector3:
	var fast := absf(spin)
	var v := cat.ahead() * clampf(fast * ARM, 0.0, 7.0) + linear_velocity
	linear_velocity -= Vector3(v.x, 0, v.z) * (Cat.MASS / HEAVY) * 0.7
	var thrown := fast * ARM > 2.6
	_drop(cat, v + Vector3.UP * (CatStunt.HOP_OFF + fast * 0.07), &"chair" if thrown else &"")
	if thrown:
		Toys.trick(&"chair", "Swivel chair", 50, cat.global_position)
		Bus.moment.emit(clampf(fast / 30.0, 0.0, 0.6), cat.global_position)
	return Vector3.ZERO


func _drop(cat: Cat, v: Vector3, by: StringName) -> void:
	rider = null
	if v == Vector3.ZERO: cat.get_off()
	else:
		cat.add_collision_exception_with(seat)              # over the back and the arms
		cat.launch(v, by)
	_left(cat)


func _left(cat: Cat) -> void:
	rider = null
	seat.collision_layer = World.L_FURNITURE
	var m := Toys.motion()
	if m:
		m.mood_scared = 0.0
		m.mood_playful = 0.0
	get_tree().create_timer(0.35, true, true).timeout.connect(func() -> void:
		if not is_instance_valid(cat): return
		cat.remove_collision_exception_with(seat)
		if rider == null: remove_collision_exception_with(cat))


func _throw_off() -> void:
	if rider: _drop(rider, Vector3.UP * 2.0, &"")


# =====================================================================  the chair

## A paw against the seat, the back or an arm: that turns it. impulse: a swat of the cat has 0.35, a run into it much more.
func swat(at: Vector3, impulse: Vector3) -> void:
	wake()
	var r := at - global_position
	r.y = 0.0
	var turn := r.cross(impulse).y
	if absf(turn) < 0.015: turn = 0.03 * (1.0 if randf() < 0.5 else -1.0)
	spin = clampf(spin + clampf(turn * 55.0, -4.5, 4.5), -FASTEST, FASTEST)
	var flat := Vector3(impulse.x, 0, impulse.z)
	if flat.length() > 0.02:                            # a run into it takes it along, however often it is called
		var way := flat.normalized()
		var want := minf(flat.length() * 0.8, 3.0)
		var has := linear_velocity.dot(way)
		if has < want: linear_velocity += way * (want - has)
	if impulse.length() > 0.3: Sfx.play(&"floor_creak", global_position, 2.0, 1.5)


func shove(at: Vector3, impulse: Vector3) -> void: swat(at, impulse)


## A paw that hits nothing else reaches up to the edge of the seat.
func _pawed(what: Node, at: Vector3) -> void:
	var cat := World.cat as Cat
	if rider or what is Prop or what == seat or what == solids: return
	var to := global_position - cat.global_position
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() > 0.66 or to.y > 0.15 or to.y < -0.5 or flat.normalized().dot(cat.ahead()) < 0.5: return
	var side := signf((cat.global_transform.affine_inverse() * at).x + 0.001)
	swat(cat.global_position + cat.ahead() * 0.25, (cat.ahead() * 0.3 - cat.global_basis.x * side) * 0.4)


func _woke() -> void:
	seat.collision_layer = World.L_FURNITURE
	if _robin.is_inside_tree() and _robin.is_stopped(): _robin.start()


func _may_rest() -> bool: return absf(spin) < 0.05 and rider == null and _glide < 0.0


func _rests() -> void:
	if rider: _throw_off()
	spin = 0.0
	Sfx.stop(_hum)
	_hum = -1


func _roll(s: PhysicsDirectBodyState3D, dt: float) -> void:
	if rider and rider.mode != Cat.Mode.RIDE: _left(rider)                     # a hand has taken it
	var v := s.linear_velocity
	var flat := Vector3(v.x, 0, v.z)
	var brake := 0.55 if floor_surf != &"carpet" else 1.5
	if grounded > 0:
		flat = flat.move_toward(Vector3.ZERO, brake * dt)
		if absf(spin) > 5.0: flat += Vector3(sin(angle * 0.055), 0, cos(angle * 0.055)) * (brake + 1.1) * dt * absf(spin) / FASTEST          # no chair turns on the spot
		s.linear_velocity = Vector3(flat.x, v.y, flat.z)
	s.angular_velocity.y = move_toward(s.angular_velocity.y, 0.0, 4.0 * dt)


func _move(dt: float) -> void:
	if _glide >= 0.0:
		_be_pushed(dt)
		return
	_knock -= dt
	spin = move_toward(spin, 0.0, (0.35 + absf(spin) * 0.17) * dt)
	angle += spin * dt
	seat.rotation.y = angle
	if Engine.get_physics_frames() % 2 == 0 and (absf(spin) > 0.3 or linear_velocity.length() > 0.1): _feel_back()
	_creak -= dt * absf(spin)
	if _creak <= 0.0 and absf(spin) > 0.8:
		_creak = TAU
		Sfx.play(&"floor_creak", global_position + Vector3.UP * 0.4, -10.0 + absf(spin) * 0.5, 1.3 + absf(spin) * 0.03)
	if _hum >= 0: Sfx.tune(_hum, lerpf(-24.0, -4.0, absf(spin) / FASTEST), 0.6 + absf(spin) / FASTEST)
	var cat := World.cat as Cat
	if rider == null and cat and absf(spin) > 1.6 and cat.mode == Cat.Mode.GROUND and cat.floor_body == seat and _is_on(cat): mount(cat)
	super(dt)


## The back is wider than the wheels. Where it meets the desk or a wall, the chair pushes itself off.
func _feel_back() -> void:
	_clash.transform = seat.global_transform * Kit.put(0, 0.30, 0.255, 0, 10)
	var h := get_world_3d().direct_space_state.get_rest_info(_clash)
	if h.is_empty(): return
	var n: Vector3 = h.normal
	n.y = 0.0
	if n.length() < 0.2: n = global_position - (h.point as Vector3)
	n.y = 0.0
	n = n.normalized()
	if n.dot(global_position - (h.point as Vector3)) < 0.0: n = -n
	var out := linear_velocity.dot(n)
	var least := clampf(absf(spin) * 0.1, 0.25, 0.9)
	if out < least: linear_velocity += n * (least - out)
	if _knock > 0.0: return
	_knock = 0.25
	spin *= 0.86
	if absf(spin) < 0.5 and out > -0.3: return
	Sfx.impact(&"plastic", World.surface(instance_from_id(h.collider_id)), clampf(absf(spin) * 0.22, 0.5, 3.5), h.point, 0.4)
	World.noise(h.point, clampf(absf(spin) * 0.03, 0.1, 0.5), &"bump", self)


func _hit(what: Object, at: Vector3, speed: float, _normal: Vector3) -> void:
	Sfx.impact(&"plastic", World.surface(what), speed, at, 0.5)
	World.noise(at, clampf(speed * 0.14, 0.1, 0.55), &"bump", self)
	if what is Prop: (what as Prop).touch(&"cat")
	elif what is CollisionObject3D and (what as CollisionObject3D).collision_layer & World.L_HUMAN:
		if speed > 1.3 and World.human.has_method(&"slip"): World.human.call(&"slip", &"chair", _was)
	elif what.has_method(&"shove"): what.call(&"shove", at, _was * HEAVY * 0.35)
	if rider and rider.camera: rider.camera.kick(clampf(speed * 0.08, 0.0, 0.3))


func _rested() -> void:
	super()
	if is_home(): _robin.stop()
	elif _robin.is_inside_tree() and _robin.is_stopped(): _robin.start()


func _put(at: Transform3D) -> void:
	super(at)
	angle = deg_to_rad(-9.0) if at.is_equal_approx(home) else angle
	spin = 0.0
	seat.rotation.y = angle


# =====================================================================  Robin wants to sit down

## While it does not stand in its place: is somebody on their way to it?
func _ask_robin() -> void:
	var h := World.human
	if h == null or _glide >= 0.0 or is_home() or not Plan.stations.has(&"desk"): return
	if h.get("order") != &"sit" or Plan.room_at(h.global_position) != &"office": return
	var before: Vector3 = h.call(&"stand_place", &"desk")[0] if h.has_method(&"stand_place") else home.origin
	if before.distance_to(h.global_position) > 1.9: return
	_throw_off()
	if absf(spin) > 3.0 and h.has_method(&"say"): h.call(&"say", "Whoa.")
	_glide = 0.0
	_from = global_transform
	if not awake: wake()
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	Toys.sound(&"chair_roll", &"skid_wood", global_position, -8.0, 0.8)


## A hand rolls it back to the desk.
func _be_pushed(dt: float) -> void:
	_glide += dt / clampf(_from.origin.distance_to(home.origin) / 1.6, 0.35, 1.6)
	var u := smoothstep(0.0, 1.0, minf(_glide, 1.0))
	global_transform = _from.interpolate_with(home, u)
	angle = lerp_angle(angle, deg_to_rad(-9.0), 1.0 - exp(-6.0 * dt))
	seat.rotation.y = angle
	if _glide < 1.0: return
	_glide = -1.0
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	_put(home)

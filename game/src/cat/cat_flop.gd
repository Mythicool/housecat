class_name CatFlop
extends RigidBody3D
## The cat without bones, for the physics: one real body for the trunk with the whole weight of the cat. Legs, head and tail are only drawn (CatMotionFlop).
## It is made once and sleeps outside of everything until CatStunt calls start(). The CharacterBody of the cat follows it without a collision of its own.
## What it hits gets the true push. It bounces up again from soft furniture, see CatBounce.

const THICK := 0.06              ## radius. A lying cat is as high as this above the floor, measured at its middle
const LONG := 0.34
const CORE := Vector3(0.0, 0.185, 0.045)         ## the middle of the trunk of a standing cat
const PULL := 1.633              ## the cat falls with 16 m/s², see CatArc.G
const SLIP := 0.34               ## friction on wood
const DEEP := 4.4                ## falls faster than this (0.6 m) make a limp cat bounce
const HARD := 6.5

signal crashed(speed: float, on: Object)         ## a hit harder than HARD, metres per second, also on things that break. What springs does not count (CatBounce). See NineLives

var cat: Cat
var struck := {}                 ## things that it has knocked over since start(), by their number
var on_floor := false
var lies := 0.0                  ## seconds of lying still
var bounces := 0
var fell_at := 0.0               ## hardest hit in this flop, metres per second
var _skin := PhysicsMaterial.new()
var _v := Vector3.ZERO
var _quiet := 0.0
var _over := Vector3.INF         ## the last place that was surely above the floor
var _rng := RandomNumberGenerator.new()


func _init(of: Cat) -> void:
	cat = of
	name = "Limp"
	top_level = true
	mass = Cat.MASS
	gravity_scale = PULL
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 8
	can_sleep = true
	angular_damp = 0.6
	linear_damp = 0.02
	freeze = true
	freeze_mode = FREEZE_MODE_STATIC
	collision_layer = 0
	collision_mask = 0
	_skin.friction = SLIP
	_skin.bounce = 0.12
	physics_material_override = _skin
	set_meta("surf", &"fur")
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = THICK
	s.height = LONG
	c.shape = s
	c.rotation.x = PI * 0.5
	add_child(c)


func start(at: Transform3D, v: Vector3, w: Vector3) -> void:
	struck.clear()
	bounces = 0
	lies = 0.0
	fell_at = 0.0
	on_floor = false
	_quiet = 0.0
	at = _room_for(at.orthonormalized())
	freeze = false
	collision_layer = World.L_CAT
	collision_mask = World.SOLID | World.L_PROPS | World.L_HUMAN
	global_transform = at
	reset_physics_interpolation()
	_over = Vector3.INF
	_v = v.limit_length(CatStunt.FASTEST)
	linear_velocity = _v
	angular_velocity = w.limit_length(14.0)
	sleeping = false


func halt() -> void:
	freeze = true
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


## A long body needs more room than the ball of a standing cat: the free place next to it, never inside of something.
func _room_for(at: Transform3D) -> Transform3D:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = THICK - 0.008
	s.height = LONG - 0.016
	q.shape = s
	q.collision_mask = World.SOLID
	var lying := Transform3D(Basis(Vector3.UP, cat.yaw), cat.global_position + cat.global_basis.y * 0.066)
	for t: Transform3D in [at, at.translated(Vector3.UP * 0.03), Transform3D(Basis(Vector3.UP, cat.yaw), at.origin), lying]:
		for d: float in [0.0, 0.06, -0.06, 0.12]:
			var u := t.translated(Basis(Vector3.UP, cat.yaw).z * d)
			q.transform = u * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
			if cat.space.intersect_shape(q, 1).is_empty() and cat.ray(cat.global_position + cat.global_basis.y * 0.07, u.origin).is_empty(): return u
	for k in 6:                      # squeezed in: any direction in which it fits
		var u := Transform3D(Basis(Vector3.UP, cat.yaw + (k + 1) * PI / 7.0), lying.origin)
		q.transform = u * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		if cat.space.intersect_shape(q, 1).is_empty(): return u
	return lying


## In every tick while the cat is limp.
func tick(dt: float) -> void:
	_quiet -= dt
	_stay_above()
	gravity_scale = PULL * lerpf(1.0, 0.45, clampf(cat.light_bones, 0.0, 1.0))
	_skin.friction = lerpf(SLIP, 0.02, clampf(cat.slick, 0.0, 1.0))
	_skin.bounce = lerpf(0.12, 0.85, clampf(cat.rubber, 0.0, 1.0))
	var v := linear_velocity
	if v.length() < 0.06 and on_floor: lies += dt
	else: lies = 0.0
	if v.length() < 0.8 or Engine.get_physics_frames() & 1 == 1: return             # it asks all things of the house, so every second tick
	for p in Props.near(global_position + v * 0.07, 0.36):           # what stands frozen in its way must be awake when it comes
		if p.freeze and not p.carried and (p.center() - global_position).dot(v) > 0.0: p.touch(&"cat")


## Pulled or squeezed hard a body can be pressed through a floor. Between two ticks it never goes through one that carries it.
func _stay_above() -> void:
	var p := global_position
	if _over != Vector3.INF and _over.distance_to(p) < 0.5:
		var h := cat.ray(_over, p + Vector3.DOWN * 0.012, World.SOLID)
		if not h.is_empty() and h.normal.y > 0.8 and h.position.y < _over.y:
			p.y = h.position.y + THICK
			global_position = p
			linear_velocity.y = maxf(linear_velocity.y, 0.0)
	_over = p


func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if freeze: return
	var worst := 0.0
	var which := -1
	var up := 0.0
	on_floor = false
	for i in s.get_contact_count():
		var n := s.get_contact_local_normal(i)
		var o := s.get_contact_collider_object(i)
		var hit := -(_v - s.get_contact_collider_velocity_at_position(i)).dot(n)
		if hit > HARD and CatBounce.of(o) <= 0.0: crashed.emit.call_deferred(hit, o)
		if n.y > 0.5: on_floor = true
		elif n.y > -0.5 and CatStunt.is_wall(o): cat.stunt.meet_wall(n, hit)
		if o is Prop:
			(o as Prop).touch(&"cat")
			if hit > 0.6 or (o as Prop).linear_velocity.length() > 0.6: struck[o.get_instance_id()] = o
		elif hit > worst:
			worst = hit
			which = i
		if n.y > 0.65 and up == 0.0 and CatBounce.of(o) > 0.0:
			var from := -_v.y
			if from > (DEEP if bounces == 0 else 3.0) and bounces < 5: up = _spring_up(from, CatBounce.of(o), o, s)
	if up > 0.0:
		s.linear_velocity = Vector3(_v.x * 0.9, up, _v.z * 0.9)
		s.angular_velocity += Vector3(_rng.randf_range(-5, 5), _rng.randf_range(-2, 2), _rng.randf_range(-5, 5))
	elif worst > 0.9 and _quiet <= 0.0:
		_quiet = 0.12
		fell_at = maxf(fell_at, worst)
		_thud.call_deferred(worst, s.get_contact_collider_object(which), s.get_contact_local_position(which))
	if on_floor:
		# a sack does not roll like a pen, and carpets hold fur
		var along := s.transform.basis.z
		var w := s.angular_velocity
		if w.length_squared() > 0.004: s.angular_velocity = (w - along * w.dot(along) * minf(5.0 * s.step, 1.0)) * exp(-1.6 * s.step)
		if lies > 0.35 and not s.sleeping:           # it would roll on for ever, a millimetre at a time
			s.linear_velocity = Vector3.ZERO
			s.angular_velocity = Vector3.ZERO
			s.sleeping = true
		if cat.slick < 0.3 and which >= 0 and World.surface(s.get_contact_collider_object(which)) in [&"carpet", &"fabric"]:
			s.linear_velocity = s.linear_velocity.move_toward(Vector3(0, s.linear_velocity.y, 0), 6.0 * s.step)
	if s.linear_velocity.length() > CatStunt.FASTEST: s.linear_velocity = s.linear_velocity.limit_length(CatStunt.FASTEST)
	if s.angular_velocity.length() > 22.0: s.angular_velocity = s.angular_velocity.limit_length(22.0)      # who writes a speed in every tick keeps it awake forever
	_v = s.linear_velocity


func _spring_up(from: float, much: float, what: Object, s: PhysicsDirectBodyState3D) -> float:
	bounces += 1
	_quiet = 0.15
	var up := CatBounce.up(from, much, 0) * pow(0.84, bounces - 1)          # nobody jumps, so it gets less and ends
	cat.stunt.bounced.call_deferred(what, up, s.get_contact_local_position(0))
	return up


func _thud(speed: float, what: Object, at: Vector3) -> void:
	if cat.mode != Cat.Mode.FLOP: return
	Sfx.impact(&"fur", World.surface(what), speed, at, 0.7)
	World.noise(at, clampf(speed * 0.06, 0.05, 0.5), &"land", cat)
	if cat.camera and speed > 2.5: cat.camera.kick(clampf(speed * 0.045, 0.0, 0.45))
	cat.bumped.emit(what, at, speed)

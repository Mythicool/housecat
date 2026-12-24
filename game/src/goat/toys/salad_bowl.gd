class_name SaladBowl
extends ToyBody
## Cats are liquid. A big wooden salad bowl on the kitchen counter and one on the coffee table: the cat pours itself in and fills it like soup.
## The stick rocks the bowl. With patience it wanders to the edge, falls, and rolls through the room with the cat in it. Wood and fur break nothing. The jump key pours the cat out.

const WIDE := 0.204              ## radius of the rim
const HIGH := 0.143
const BIG := 1.12                ## all numbers of the looks below are for a bowl of 36 cm
const ROCK := 85.0               ## radians per second², what the weight of the cat can do
const WITH_CAT := 5.4

static var all: Array[SaladBowl] = []

var rider: Cat
var _calm := 0.0
var _settled := false
var _from := 0.0                 ## height at which the ride began
var _fell := false
var _full := 0.0                 ## 0 .. 1: how far the cat has flowed in
var _way := 0.0
var _clatter := 0.0
var _beat := 0.0
var _over := 0.0


class Pour extends Interact:
	var bowl: SaladBowl
	func can(cat: Cat) -> bool:
		if bowl.rider or bowl.awake or bowl.global_basis.y.y < 0.9: return false
		spot = bowl.global_transform * Transform3D(Basis(Vector3.UP, cat.yaw - bowl.global_rotation.y), Vector3(0, 0.02, 0))
		var d := spot.origin - cat.global_position
		return cat.finder.on_top(cat.global_position, spot.origin, null, Vector3(d.x, 0, d.z).normalized(), true, true) != null
	func tick(cat: Cat, _dt: float) -> bool:
		bowl.mount.call_deferred(cat)
		return false


static func steps() -> Array:
	return [
		{"at": 584, "name": "Dressing the salad", "run": func() -> void:
			if World.house == null: return
			var on := []
			if World.house.get_node_or_null("Kitchen"): on.append([Vector3(-4.79, KitchenParts.TOP, -4.655), "kitchen"])
			if World.house.get_node_or_null("Living"): on.append([LivingRoomTable, "living"])
			for p: Array in on: place(p[0], p[1])},
		{"at": 728, "name": "Turning cats into soup", "run": func() -> void:
			for b in all: if is_instance_valid(b): b.begin()},
	]
const LivingRoomTable := Vector3(-1.47, 0.0, 1.28)             ## between the mug, the books and the candle


static func place(at: Vector3, named: String) -> void:
	var h := World.ray(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.3) if at.y > 0.5 else World.ray(at + Vector3.UP * 0.75, at)
	var b := SaladBowl.new()
	b.name = "SaladBowl"
	b.title = "salad bowl " + named
	World.stage.add_child(b)
	b.global_position = h.position if not h.is_empty() else at
	b.move_in()


func _init() -> void:
	super()
	wide = WIDE
	mass = 1.1
	gravity_scale = 1.3
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.045, 0)
	physics_material_override.friction = 0.42
	physics_material_override.bounce = 0.28
	all.append(self)
	var k := Kit.new()
	var wood := KitchenParts.m(k, &"walnut", Color(1.25, 1.05, 0.85))
	k.lathe([[0.0, 0.006], [0.060, 0.006], [0.064, 0.0], [0.074, 0.0], [0.078, 0.010], [0.128, 0.040], [0.162, 0.080], [0.1815, 0.124], [0.1800, 0.128], [0.1735, 0.127], [0.153, 0.084], [0.120, 0.047], [0.075, 0.020], [0.0, 0.016]], Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3.ZERO), wood, 0.004, 56)
	k.build(self, "Bowl")
	var tone := Mats.color(&"walnut")
	solid(Vector3(0.15, 0.016, 0.15), Kit.put(0, 0.008, 0), &"wood", tone)
	for i in 10:
		var a := i * TAU / 10.0
		solid(Vector3(0.105, 0.012, 0.115) * BIG, Kit.put(sin(a) * 0.128 * BIG, 0.068 * BIG, cos(a) * 0.128 * BIG, rad_to_deg(a)) * Kit.put(0, 0, 0, 0, -52), &"wood", tone)
	var points := PackedVector3Array()
	for ring: Array in [[0.074, 0.0], [0.130, 0.041], [0.164, 0.082], [0.182, 0.128]]:
		for i in 16: points.append(Vector3(cos(i * TAU / 16.0) * float(ring[0]), ring[1], sin(i * TAU / 16.0) * float(ring[0])) * BIG)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	core(hull, Transform3D.IDENTITY)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE: all.erase(self)


func begin() -> void:
	keep_in_life()
	if World.cat == null: return
	var p := Pour.new()
	p.bowl = self
	p.verb = &"nap"          # only for a nap the cat goes into something so narrow
	p.pose = &"loaf"
	p.prompt = "Pour yourself in"
	p.rank = 1.35
	p.put_on(self, Vector3(0, 0.08, 0), 0.24)


# =====================================================================  the cat

func mount(cat: Cat) -> void:
	if rider or cat.mode == Cat.Mode.CARRIED: return
	var yaw := (global_basis.inverse() * Basis(Vector3.UP, cat.yaw)).get_euler().y
	if not cat.ride(self, Transform3D(Basis(Vector3.UP, yaw), Vector3(0, 0.030, 0)), &"loaf"): return
	rider = cat
	_way = yaw
	_calm = 0.0
	_full = 0.0
	_fell = false
	_settled = false
	_from = global_position.y
	mass = WITH_CAT
	add_collision_exception_with(cat)
	cat.add_collision_exception_with(solids)
	Toys.sound(&"bowl_pour", &"cloth", global_position, -2.0, 0.8)


func ride_words() -> String: return "Pour out"


func steer(cat: Cat, stick: Vector2, dt: float) -> void:
	_full = minf(_full + dt * 1.6, 1.0)
	_squeeze(smoothstep(0.0, 1.0, _full))
	var turn := Basis(Vector3.UP, _way)
	cat.stunt.at = Transform3D(turn, Vector3(0, 0.030, 0) + turn * Vector3(0, 0, lerpf(0.0, 0.042, _full)))
	var rocks := stick.length() > 0.3 and cat.wish.length() > 0.2
	if rocks and not awake: wake()
	_calm = 0.0 if rocks or linear_velocity.length() > 0.35 or angular_velocity.length() > 0.5 else _calm + dt
	if _full >= 1.0 and not _settled:
		_settled = true
		Toys.trick(&"bowl", "Liquid", 30, global_position)
		Bus.cute.emit(&"bowl", global_position, 0.6)
	if not _fell and global_position.y < _from - 0.25:
		_fell = true
		Toys.trick(&"bowl", "Rolled out", 60, global_position)
		Bus.moment.emit(0.5, global_position)


## The trunk gets short and round, head and neck stay as they are.
func _squeeze(much: float) -> void:
	var body: CatBody = World.cat.get_meta("body") if World.cat and World.cat.has_meta("body") else null
	if body == null: return
	var s := Vector3(1.0 + 0.10 * much, 1.0 - 0.04 * much, 1.0 - 0.32 * much)
	var skel := body.skel
	skel.set_bone_pose_scale(skel.find_bone("hips"), s)
	skel.set_bone_pose_scale(skel.find_bone("neck1"), Vector3.ONE / s)


func get_off(cat: Cat) -> Vector3:
	_part(cat)
	var v := linear_velocity
	cat.launch(Vector3(v.x, 0, v.z) + cat.ahead() * 0.9 + Vector3.UP * 3.4, &"")
	return Vector3.ZERO


func _part(cat: Cat) -> void:
	rider = null
	mass = 1.1
	_squeeze(0.0)
	get_tree().create_timer(0.4, true, true).timeout.connect(func() -> void:
		if not is_instance_valid(cat) or rider: return
		remove_collision_exception_with(cat)
		cat.remove_collision_exception_with(solids))


func _throw_off() -> void:
	if rider: get_off(rider)


# =====================================================================  the bowl

func _is_watched() -> bool: return rider != null


func _look_after() -> void:
	if rider and rider.mode != Cat.Mode.RIDE: _part(rider)


func _may_rest() -> bool: return global_basis.y.y > 0.0 and (rider == null or _calm > 0.6)


func _roll(s: PhysicsDirectBodyState3D, dt: float) -> void:
	if rider and rider.mode != Cat.Mode.RIDE: _part(rider)
	var w := s.angular_velocity
	var up := s.transform.basis.y
	if rider and rider.wish.length() > 0.2:
		_beat += dt * 6.5                              # it throws its weight ahead again and again
		w += Vector3.UP.cross(rider.wish) * ROCK * (0.75 + 0.5 * sin(_beat)) * dt * (1.0 if w.length() < 7.0 else 0.0)
		if s.get_contact_count() > 0 and s.linear_velocity.dot(rider.wish) < (0.5 if not _fell else 1.8): s.linear_velocity += rider.wish * 11.0 * dt
	elif up.y < 0.97 and s.linear_velocity.length() < 1.0: w += up.cross(Vector3.UP) * 60.0 * dt           # round below, so it comes back
	_over = _over + dt if up.y < -0.6 and s.linear_velocity.length() < 0.5 and (rider == null or rider.wish.length() < 0.2) else 0.0
	if _over > 0.6:                                         # upside down. A shake, a hop, and it is a bowl again
		_over = 0.0
		s.linear_velocity.y = 2.3
		w = s.transform.basis.x * 9.0
	w *= exp(-1.4 * dt)
	s.angular_velocity = w.limit_length(12.0)
	_clatter -= dt
	if _clatter <= 0.0 and s.get_contact_count() > 0 and w.length() > 2.0:
		_clatter = 0.9 / w.length()
		Sfx.impact(&"wood", World.surface(s.get_contact_collider_object(0)), 0.5 + w.length() * 0.10, s.transform.origin, 0.3)


func _hit(what: Object, at: Vector3, speed: float, _normal: Vector3) -> void:
	Sfx.impact(&"wood", World.surface(what), speed, at, 0.35)
	World.noise(at, clampf(speed * 0.14, 0.1, 0.6), &"bump", self)
	if what is Prop: (what as Prop).touch(&"cat")
	elif what is CollisionObject3D and (what as CollisionObject3D).collision_layer & World.L_HUMAN:
		if speed > 1.3 and World.human.has_method(&"slip"): World.human.call(&"slip", &"bowl", _was)
	elif what.has_method(&"shove"): what.call(&"shove", at, _was * mass * 0.4)
	if rider and rider.camera: rider.camera.kick(clampf(speed * 0.07, 0.0, 0.35))

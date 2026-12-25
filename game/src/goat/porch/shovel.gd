class_name Shovel
extends ToyBody
## The snow shovel. It leans at the wall and waits for somebody who does not come. At the first touch it falls over, and the snow keeps its shape.

const RED := Color(0.62, 0.075, 0.055)
const PARTS := [[Vector3(0.44, 0.34, 0.075), Vector3(0.0, 0.17, -0.032)], [Vector3(0.036, 0.98, 0.036), Vector3(0.0, 0.81, 0.004)], [Vector3(0.135, 0.050, 0.030), Vector3(0.0, 1.32, 0.004)]]

var falls := 0                   ## for the tests


func _init() -> void:
	super()
	name = "Shovel"
	title = "snow_shovel"
	mass = 1.7
	wide = 0.12
	physics_material_override.friction = 0.55
	physics_material_override.bounce = 0.12
	for p: Array in PARTS:
		var b := BoxShape3D.new()
		b.size = p[0]
		core(b, Transform3D(Basis.IDENTITY, p[1]))
		solid(p[0], Transform3D(Basis.IDENTITY, p[1]), &"plastic", RED)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.42, -0.01)


func _ready() -> void:
	super()
	PorchMake.shovel_looks(self)
	Bus.day_started.connect(func(_day: int) -> void: go_home())


## Called by Porch while a cat is near: a shoulder is enough, or a paw in a jump.
func watch(cat: Cat) -> void:
	if awake or not is_home(): return
	var to := global_position - cat.global_position
	if absf(to.x) > 0.44 or absf(to.z) > 0.42 or absf(to.y) > 0.9: return
	var fast := Vector3(cat.velocity.x, 0.0, cat.velocity.z)
	if cat.mode == Cat.Mode.FLOP: fast = cat.stunt.limp.linear_velocity
	if fast.length() > 0.55 or cat.mode in [Cat.Mode.FALL, Cat.Mode.LEAP]: shove(global_position + Vector3(0.0, 0.25, 0.0), fast.limit_length(2.0) * 0.5)


func _woke() -> void:
	falls += 1
	# away from the wall: that is where the room is
	if is_home() or global_basis.y.y > 0.9: angular_velocity += Vector3(1.1, 0.0, randf_range(-0.9, 0.9))


func _hit(what: Object, at: Vector3, speed: float, _normal: Vector3) -> void:
	Sfx.impact(&"plastic", World.surface(what), speed, at, 0.5)
	if speed > 1.2: World.noise(at, 0.35, &"clatter", self)


func _roll(s: PhysicsDirectBodyState3D, _dt: float) -> void:
	if Engine.get_physics_frames() % 2 == 1 and not WebPage.here or Porch.now == null or not Porch.now.field.has(s.transform.origin): return
	var fast := s.linear_velocity.length() + s.angular_velocity.length() * 0.6
	for h: float in [0.02, 0.17, 0.32, 0.56, 0.80, 1.04, 1.32]:
		var p := s.transform * Vector3(0.0, h, 0.0)
		var deep := Porch.now.field.top_at(p) - p.y
		if deep < 0.01: continue
		if deep > 0.08 and fast > 1.2: SnowCat.puff(p, 2, 0.7)
		Porch.now.field.press(p, 0.11 if h < 0.35 else 0.030, p.y - 0.03, 0.6)
	if fast > 0.2 and s.transform.origin.y < Porch.now.field.top_at(s.transform.origin): s.angular_velocity *= 0.96

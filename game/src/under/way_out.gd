extends Node3D
## The way home: a bellows of canvas, brass and leather beside the place of arrival. It breathes slowly and blows lint. A cat that jumps on it presses it flat, and it shoots her up into a crack of the sky.
## Under.leave calls fly() before the dark and slide_out() after it. stop() breaks off whatever goes on.

const Travel := preload("res://src/under/travel.gd")
const Away := preload("res://src/under/away.gd")

const AT := Vector3(24.2, 2.4, -2.35)         ## on the cushion, left of the first look to the east: whoever arrives sees how to get home
const R := 0.38
const LOW := 0.055                             ## the board that lies on the ground
const HIGH := 0.42                             ## the top of the lid, when it has breathed out half way
const LID := 0.050
const FOLDS := 5
const BREATH := 3.4                            ## seconds
const PRESS := 0.15
const SHOT := 0.5
const TOP := 23.4
const UNDER_SOFA := 2.60                       ## z where the cat appears below the sofa
const OUT := 2.8                               ## metres per second

var travel: Travel
var body: StaticBody3D
var _look: Node3D
var _folds: Node3D
var _lid: Node3D
var _lint: CPUParticles3D
var _high := HIGH
var _time := 0.0
var _pressed := false


func build(under: Node3D) -> void:
	travel = under.way_in.travel
	position = AT
	_look = Node3D.new()
	_look.name = "Bellows"
	add_child(_look)
	_make_foot()
	await under.breath()
	_make_lid()
	await under.breath()
	_make_folds()
	await under.breath()
	_make_lint()
	await under.breath()
	body = StaticBody3D.new()
	body.name = "Lid"
	body.collision_layer = World.L_FURNITURE
	body.set_meta(&"surf", &"fabric")
	var c := CollisionShape3D.new()
	var form := CylinderShape3D.new()
	form.radius = R
	form.height = HIGH
	c.shape = form
	c.position.y = HIGH * 0.5
	body.add_child(c)
	add_child(body)
	(World.cat as Cat).landed.connect(_landed)
	_stand(HIGH)
	if under.air and under.air.has_method(&"fill"): under.air.fill(&"bellows", AT + Vector3(0.0, HIGH + 0.45, 0.0), Color(1.0, 0.72, 0.42), 0.35, 2.2)          # the air that comes out is warm


func stop() -> void:
	_pressed = false
	_high = HIGH
	if body: _stand(HIGH)
	if travel:
		travel.stop()
		(World.cat as Cat).look(&"bellows", {})


# --- how it looks ---

func _wood() -> Material: return Mats.of("walnut", Color(1.1, 0.95, 0.85))


func _make_foot() -> void:
	var k := Kit.new()
	var wood := _wood()
	k.lathe([[0, 0], [R - 0.006, 0], [R + 0.012, 0.010], [R + 0.012, LOW - 0.012], [R - 0.004, LOW], [0, LOW]], Kit.HERE, wood)
	# the mouth of the bellows looks at the wall, with a brass pipe
	k.lathe([[0.050, 0], [0.056, 0.006], [0.050, 0.014], [0.034, 0.050], [0.026, 0.150], [0.034, 0.168], [0.030, 0.172], [0.022, 0.166], [0.020, 0.10]], Kit.put(-R + 0.01, LOW * 0.5 + 0.004, 0.0, 0.0, 0.0, 90.0), "brass")
	for i in 10:
		var a := i * TAU / 10.0 + 0.3
		k.sphere(Vector3(0.0075, 0.0035, 0.0075), Vector3(cos(a) * (R - 0.022), LOW + 0.001, sin(a) * (R - 0.022)), "brass")
	k.build(_look, "Foot")


func _make_lid() -> void:
	var wood := _wood()
	_lid = Node3D.new()
	_look.add_child(_lid)
	var l := Kit.new()
	l.lathe([[0, -LID], [R - 0.004, -LID], [R + 0.012, -LID + 0.012], [R + 0.012, -0.012], [R - 0.004, 0.0], [R - 0.05, 0.001]], Kit.HERE, wood)
	# worn leather with a rolled edge, and in its middle the brass grille where the air comes out
	l.lathe([[R - 0.03, 0.0], [R - 0.036, 0.008], [R - 0.06, 0.011], [0.135, 0.007], [0.128, 0.001]], Kit.HERE, Mats.of("leather", Color(0.58, 0.34, 0.22)))
	l.lathe([[0.142, 0.004], [0.138, 0.012], [0.120, 0.013], [0.114, 0.004]], Kit.HERE, "brass")
	l.lathe([[0.0, -0.010], [0.118, -0.010]], Kit.HERE, "black_metal")
	for i in 9:
		var x := (i - 4) * 0.026
		var half := sqrt(maxf(0.118 * 0.118 - x * x, 0.0))
		l.rod(Vector3(x, 0.004, -half), Vector3(x, 0.004, half), 0.0042, "brass")
	for i in 14:
		var a := i * TAU / 14.0
		l.sphere(Vector3(0.0085, 0.0045, 0.0085), Vector3(cos(a) * (R - 0.043), 0.010, sin(a) * (R - 0.043)), "brass")
	for s: float in [-1.0, 1.0]:                # two loops of leather to lift it with
		var loop := []
		for i in 9:
			var u := i / 8.0 * PI
			loop.append(Vector3(cos(u) * 0.055, -0.020 - sin(u) * 0.045, s * (R + 0.013 + sin(u) * 0.012)))
		l.tube(loop, 0.007, Kit.HERE, Mats.of("leather", Color(0.40, 0.24, 0.16)))
	l.build(_lid, "Lid")


## The canvas between the two boards, one metre high. It is squeezed by its scale, so the folds become sharper the flatter it is.
func _make_folds() -> void:
	_folds = Node3D.new()
	_folds.position.y = LOW
	_look.add_child(_folds)
	var k := Kit.new()
	var canvas := Mats.of("linen", Color(0.80, 0.70, 0.54))
	var line := []
	for i in FOLDS * 2 + 1:
		var y := i / float(FOLDS * 2)
		var out := i % 2 == 1
		line.append([R - 0.012 if out else R - 0.075, y])
	k.lathe(line, Kit.HERE, canvas, 0.004, 48)
	k.build(_folds, "Canvas")
	for i in FOLDS:                             # a strip of leather over every fold, it wears there first
		var strip := Kit.new()
		strip.lathe([[R - 0.020, -0.007], [R - 0.008, -0.002], [R - 0.008, 0.002], [R - 0.020, 0.007]], Kit.HERE, Mats.of("leather", Color(0.45, 0.28, 0.19)))
		var m := strip.build(_look, "Strip%d" % i)
		m.set_meta(&"share", (i * 2 + 1) / float(FOLDS * 2))


func _make_lint() -> void:
	_lint = CPUParticles3D.new()
	_lint.name = "Lint"
	_lint.amount = 26
	_lint.lifetime = 5.0
	_lint.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_lint.emission_sphere_radius = 0.09
	_lint.direction = Vector3.UP
	_lint.spread = 16.0
	_lint.gravity = Vector3(0.0, 0.10, 0.0)
	_lint.initial_velocity_min = 0.25
	_lint.initial_velocity_max = 0.7
	_lint.damping_min = 0.10
	_lint.damping_max = 0.22
	_lint.angular_velocity_min = -40.0
	_lint.angular_velocity_max = 40.0
	_lint.scale_amount_min = 0.5
	_lint.scale_amount_max = 1.3
	var k := Kit.new()          # three crossed hairs, so small that nobody counts them
	for a: Array in [[Vector3(-0.007, 0, 0), Vector3(0, 0.003, 0.001), Vector3(0.007, 0.001, 0)], [Vector3(0, -0.002, -0.006), Vector3(0.001, 0.002, 0), Vector3(0, 0, 0.006)], [Vector3(-0.003, -0.004, 0.002), Vector3(0, 0, 0), Vector3(0.004, 0.005, -0.002)]]:
		k.tube(a, 0.00045, Kit.HERE, Mats.plain(Color(0.72, 0.69, 0.62), 0.95), true, 0, 3)
	_lint.mesh = k.mesh()
	_lint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lint)


func _stand(high: float) -> void:
	_lid.position.y = high
	_folds.scale.y = maxf(high - LID - LOW, 0.004)
	for n in _look.get_children():
		if n.has_meta(&"share"): (n as Node3D).position.y = LOW + (high - LID - LOW) * float(n.get_meta(&"share"))
	_lint.position.y = high


func _process(dt: float) -> void:
	if body == null or _pressed: return
	_time += dt
	_high = lerpf(_high, HIGH + 0.012 * sin(_time * TAU / BREATH), 1.0 - exp(-dt * 6.0))
	_stand(_high)


# --- up ---

func _landed(_fall: float, _height: float) -> void:
	var under := get_parent().get_parent()
	if not under.inside or under.is_travelling: return
	var off := (World.cat as Cat).global_position - global_position
	if Vector2(off.x, off.z).length() < R and off.y > HIGH - 0.08 and off.y < HIGH + 0.15: under.leave(&"bellows")


## Flat, and up into the crack. Afterwards the eyes are shut.
func fly() -> void:
	var cat := World.cat as Cat
	travel.take(Cat.Mode.GROUND, &"land")
	_pressed = true
	Sfx.play(&"ball_hiss", global_position, 2.0, 0.8)
	Sfx.play(&"land_fabric", global_position, 2.0, 0.7)
	var from := cat.global_position
	var t := 0.0
	while t < PRESS:
		var dt: float = await travel.tick()
		if not travel.on: return
		t += dt
		var k := smoothstep(0.0, 1.0, t / PRESS)
		_stand(lerpf(_high, LOW + LID + 0.02, k))
		travel.put(Transform3D(Basis(Vector3.UP, cat.yaw), Vector3(lerpf(from.x, global_position.x, k), global_position.y + _lid.position.y + 0.008, lerpf(from.z, global_position.z, k))), Vector3.ZERO, dt)
	Sfx.play(&"boing_big", global_position, 3.0, 0.9)
	Sfx.play(&"whoosh_flip", global_position, 3.0, 0.7)
	Grains.burst(&"fluff", global_position + Vector3.UP * 0.4, 14, 1.4, Color(0.72, 0.69, 0.62))
	Bus.cat_launched.emit(&"bellows", Vector3.UP * (TOP - AT.y) / SHOT)
	travel.show_as(&"slide")          # all four paws away from the body, and the nose to the sky
	cat.look(&"bellows", {"puff": 0.7, "pupil": 1.0})
	from = cat.global_position
	t = 0.0
	var shut := false
	while t < SHOT:
		var dt: float = await travel.tick()
		if not travel.on: return
		t += dt
		var k := minf(t / SHOT, 1.0)
		var y := lerpf(from.y, TOP, 1.0 - pow(1.0 - k, 1.35))
		_stand(lerpf(LOW + LID + 0.02, HIGH + 0.06, 1.0 - exp(-t * 14.0) * cos(t * 40.0)))
		travel.put(Transform3D(Basis(Vector3.UP, cat.yaw + k * 1.2) * Basis(Vector3.RIGHT, 1.35 * smoothstep(0.0, 0.16, k)), Vector3(from.x, y, from.z)), Vector3.UP * (TOP - from.y) / SHOT, dt)
		if not shut and k > 0.68:
			shut = true
			travel.eyes.shut(SHOT * 0.28)
	travel.eyes.half(1.0)
	_pressed = false


# --- and out from under the sofa ---

func slide_out() -> void:
	var cat := World.cat as Cat
	travel.take(Cat.Mode.GROUND, &"slide")
	cat.yaw = 0.0
	var y := travel.floor_at(Vector3(Away.DOOR.x, 0.0, UNDER_SOFA), 0.1, 0.5, 0.0)
	travel.put(Transform3D(Basis.IDENTITY, Vector3(Away.DOOR.x, y, UNDER_SOFA)), Vector3.ZERO, 0.0)
	cat.reset_physics_interpolation()
	travel.eyes.open(0.22)
	Sfx.play(&"cork_plop", cat.global_position, 0.0, 1.1)
	Sfx.play(&"cloth", cat.global_position, 0.0, 1.2)
	var z := UNDER_SOFA
	while z > Away.DOOR.z:
		var dt: float = await travel.tick()
		if not travel.on: return
		z = maxf(z - OUT * dt, Away.DOOR.z)
		y = travel.floor_at(Vector3(Away.DOOR.x, y, z), 0.1, 0.5, y)
		travel.put(Transform3D(Basis.IDENTITY, Vector3(Away.DOOR.x, y, z)), Vector3(0.0, 0.0, -OUT), dt)
	travel.give(Vector3(0.0, 0.0, -OUT))
	cat.look(&"bellows", {})
	Sfx.play(&"bell", cat.global_position, 0.0, 1.05)
	Grains.burst(&"fluff", cat.global_position + Vector3(0.0, 0.10, 0.25), 6, 0.9, Color(0.72, 0.69, 0.62))
	Bus.trick.emit(&"under_home", "Back from nowhere", 15, cat.global_position)
	if randf() < 0.4: get_tree().create_timer(0.7).timeout.connect(func() -> void: Sfx.play(&"sneeze", World.cat.global_position + Vector3.UP * 0.15))

extends Node3D
## The way in: a brown box beside the front door, RETURN TO SENDER. A cat that sits down in it is posted. This node stays awake in the house, so it is cheap.
## Depot.enter calls shut() while the house is awake, ride() while it sleeps (the hall is built meanwhile), and come_out() in the hall. After the way home it calls arrive(). stop() breaks off whatever goes on.

const Travel := preload("res://src/under/travel.gd")
const Box := preload("res://src/depot/way_box.gd")
const Under := preload("res://src/under/under.gd")

const AT := Vector3(2.10, 0.012, 4.10)         ## between the umbrella stand and the small parcel, out of the way of the door leaf and of Robin
const WORDS := "RETURN\nTO SENDER"
const SOON := 3.0                              ## seconds after the start: then the hall begins to be built, a little in each picture
const STILL := 0.8                             ## so long a cat has to be quiet in the box
const LID := 0.45                              ## seconds until the flaps begin to move
const SHUTS := 1.45                            ## and so long they take: two seconds to jump out
const FIRST := 6.0                             ## seconds in the dark at least, the first time
const LATER := 3.0
const WAITS := 3.0                             ## then the lid opens by itself
const HATCH := Vector3(-39.0, 2.0, 19.4)       ## where the box stands when the van has gone, and where the belt begins to carry it
const ENDS := 16.0                             ## z where it stands still as long as nobody has built the belt
const LENS := Vector3(0.150, 0.300, 0.235)     ## in the box: over the shoulder of the cat, it sees the ears and the hand hole
const SEES := Vector3(-0.045, 0.150, -0.30)
const WIDE := 88.0
const RISES := 1.1                             ## seconds until the eye of the game has it again
const OVER := Vector3(0.05, 1.05, 0.10)        ## it rises over this place, or it would go through the flaps
const DIM := 0.28                              ## the light in the box between two lamps of the street, 1 = as in the hall
const LAMP := 0.62                             ## and so much more under a lamp
const DULL := 1100.0                           ## hertz: more does not come through cardboard

var travel: Travel
var home_box: Node3D
var hall_box: Node3D
var cost_usec := 0
var _still := 0.0
var _armed := true                             ## the cat has been outside of the box since the last ride
var _runs := 0.0
var _began := false
var _burst := false                            ## the jump key was pressed under a shut lid
var _lid_shut := false
var _rolls := false                            ## the belt carries the box
var _seen_box: Node3D                          ## the eye is in this one
var _eye_out := 0.0                            ## 0 = in the box .. 1 = the eye of the game
var _others := Callable()
var _was_eyes := false
var _lamp: SpotLight3D
var _night: MeshInstance3D                     ## the street around the box
var _street := 0.0
var _drives := false
var _motor := 0
var _filters: Array = []


func _ready() -> void:
	travel = Travel.new(self)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -5              # before the cat, which would jump out through a shut lid
	if World.house == null: return
	home_box = Box.new()
	home_box.name = "HomeBox"
	add_child(home_box)
	home_box.setup(WORDS, true)
	home_box.position = AT
	home_box.flaps(Box.OPEN_AT_HOME)
	if World.house.view: World.house.view.attach(&"entry", home_box)
	var nest := Uses.Nest.new()
	nest.prompt = "Sit in the box"
	nest.put_on(home_box, Vector3(0.0, 0.10, 0.0), 0.30)
	nest.spot = home_box.global_transform * Box.seat()
	if World.human and World.human.has_method(&"learn_house"): World.human.learn_house()


func _exit_tree() -> void:
	_muffle(false)
	Sfx.stop(_motor)


# --- does the cat sit down? ---

func _physics_process(dt: float) -> void:
	var depot := get_parent()
	if not _began and World.is_booted and World.state in [&"title", &"playing"]:
		_runs += dt
		if _runs > SOON and (not is_instance_valid(Under.now) or Under.now.is_built):
			_began = true
			depot.build()
	if _lid_shut: _knock()
	if hall_box: _roll(dt)
	if _drives: _pass_lamps(dt)
	if home_box == null or depot.inside or depot.is_travelling or World.state != &"playing" or World.cat == null: return
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	if cat.mode == Cat.Mode.GROUND and home_box.holds(cat):
		_still = _still + dt if cat.wish.length() < 0.1 and absf(cat.speed) < 0.15 and _armed else 0.0
		if _still > STILL: depot.enter(&"box")
	else:
		_still = 0.0
		if cat.global_position.distance_to(AT) > 0.5: _armed = true
	cost_usec = Time.get_ticks_usec() - t0


## The jump key under a shut lid: a bump of the head, or later the lid flies open.
func _knock() -> void:
	var cat := World.cat as Cat
	if cat.mode != Cat.Mode.RIDE and _seen_box: _seen_box.take(cat)          # nothing else takes it out of a shut box
	if cat._jump_wait <= 0.0: return
	cat.jump_is_used()
	if not _burst and _seen_box:
		_seen_box.bump(0.55)
		Sfx.play(&"thud_paper", _seen_box.global_position, 0.0, 1.1)
	_burst = true


# --- the way ---

## The flaps close. False: it has jumped out in time.
func shut() -> bool:
	var cat := World.cat as Cat
	_still = 0.0
	_armed = false
	home_box.take(cat, true)
	Bus.cat_did.emit(&"box", home_box)
	var t := 0.0
	var pushed := 0.0
	while t < LID + SHUTS:
		var dt: float = await travel.tick()
		if home_box.rider == null: return false
		t += dt
		if t - dt <= LID and t > LID: Sfx.play(&"depot_lid_shut", home_box.global_position)
		home_box.flaps(Box.OPEN_AT_HOME * (1.0 - smoothstep(0.0, 1.0, (t - LID) / SHUTS)))
		pushed = pushed + dt if cat.wish.length() > 0.5 else 0.0
		if pushed > 0.25: cat.get_off(cat.wish.normalized() * 1.1 + Vector3.UP * CatStunt.HOP_OFF)
		if cat.mode != Cat.Mode.RIDE:
			home_box.let_go()
			Sfx.play(&"thud_paper", home_box.global_position, -4.0, 1.3)
			home_box.swing(Box.OPEN_AT_HOME, 0.25)
			return false
		if t > LID + SHUTS - 0.18 and not travel.eyes.visible: travel.eyes.shut(0.16)
	Sfx.play(&"thud_paper", home_box.global_position, 2.0, 0.8)
	home_box.let_go()
	return true


## In the dark. It ends when the hall is built, and not before one has had fun with it.
func ride() -> void:
	var depot := get_parent()
	var cat := World.cat as Cat
	make_hall_box().visible = true
	hall_box.process_mode = Node.PROCESS_MODE_INHERIT
	hall_box.basis = Basis.IDENTITY
	hall_box.position = HATCH
	hall_box.flaps(0.0)
	hall_box.say(WORDS)
	_rolls = false
	if depot.light: depot.light.on()
	hall_box.take(cat)
	hall_box.leans = true
	things_come_along()
	_burst = false
	_lid_shut = true
	look_inside(hall_box)
	drive(true)
	depot.build()
	await travel.tick()
	if _seen_box == null: return
	travel.eyes.open(0.35)
	var least := FIRST if depot.visits == 0 else LATER
	var t := 0.0
	var next := 1.1
	while t < least or not depot.is_built:
		t += await travel.tick()
		if _seen_box == null: return
		if t > next:
			next = t + randf_range(0.9, 2.4)
			hall_box.bump(randf_range(0.45, 1.05))
	drive(false)
	hall_box.bump(1.2)
	Sfx.play(&"depot_van_stops", hall_box.global_position)
	Sfx.play(&"thud_wood", hall_box.global_position, 4.0, 0.6)
	t = 0.0
	while t < 0.55:
		t += await travel.tick()
		if _seen_box == null: return
	if get_parent().light: RenderingServer.global_shader_parameter_set(&"depot_light", Vector4(DIM, 0.0, 0.0, 0.0))


## The thing in the mouth is on this side now.
func things_come_along() -> void:
	var cat := World.cat as Cat
	if is_instance_valid(cat.holding): get_parent().things.follow(cat.holding as Prop)


## The hall is awake. The belt starts, light goes by, and then the lid opens and the hall lies there. This returns when the player has the keys.
func come_out() -> void:
	var cat := World.cat as Cat
	hall_box.take(cat)
	cat.reset_physics_interpolation()
	_burst = false
	for i in 3:                                # the first pictures of the hall take long, and it is dark in here anyway
		await get_tree().process_frame
		if _seen_box == null: return
	Sfx.play(&"depot_belt_starts", hall_box.global_position)
	Sfx.play(&"robot_start", hall_box.global_position, -4.0, 0.6)
	_rolls = true
	var t := 0.0
	while t < WAITS and not _burst:
		t += await travel.tick()
		if _seen_box == null: return
	_lid_shut = false
	hall_box.leans = false
	_muffle(false)
	Sfx.play(&"depot_lid_burst", hall_box.global_position)
	Sfx.play(&"thud_paper", hall_box.global_position, 5.0, 1.25)
	Grains.burst(&"fluff", hall_box.global_position + Vector3(0.0, 0.36, 0.0), 10, 0.9, Color(0.62, 0.52, 0.40))
	World.cam.kick(0.12)
	hall_box.bump(0.5)
	hall_box.swing(1.0, 0.16 if _burst else 0.5)
	cat.look(&"depot_box", {"pupil": 0.9})
	get_tree().create_timer(2.5, false).timeout.connect(func() -> void: if is_instance_valid(cat): cat.look(&"depot_box", {}))
	_look_out(0.0)


## At home again: the doorbell, the lid, and it sits in the box beside the front door.
func arrive() -> void:
	var cat := World.cat as Cat
	_armed = false
	_still = 0.0
	home_box.flaps(0.0)
	home_box.take(cat)
	cat.reset_physics_interpolation()
	travel.look_flat()
	Sfx.play(&"doorbell", AT + Vector3(-0.4, 1.4, 0.8))
	var t := 0.0
	while t < 0.7:
		t += await travel.tick()
		if home_box.rider == null: return
	travel.eyes.open(0.3)
	Sfx.play(&"depot_lid_burst", home_box.global_position, -6.0)
	Sfx.play(&"thud_paper", home_box.global_position, 0.0, 1.2)
	await home_box.swing(Box.OPEN_AT_HOME, 0.35)
	if home_box.rider == null: return
	home_box.let_go()
	cat.get_off(Vector3.ZERO)
	Bus.trick.emit(&"depot_home", "Returned to sender", 15, cat.global_position)


func stop() -> void:
	_lid_shut = false
	_rolls = false
	_drives = false
	_still = 0.0
	drive(false)
	_look_away()
	for b: Node3D in [home_box, hall_box]:
		if b == null: continue
		b.let_go()
	if home_box: home_box.flaps(Box.OPEN_AT_HOME)
	put_away()
	travel.stop()


# --- the box in the hall ---

func make_hall_box() -> Node3D:
	if hall_box: return hall_box
	hall_box = Box.new()
	hall_box.name = "HallBox"
	add_child(hall_box)
	hall_box.setup(WORDS, false)
	put_away()
	return hall_box


## The hall sleeps, and so does its box.
func put_away() -> void:
	_rolls = false
	if hall_box:
		hall_box.visible = false
		hall_box.process_mode = Node.PROCESS_MODE_DISABLED


## The belt carries it along the hall, as far as somebody has built one. When the cat has left it, an ordinary parcel takes its place, and it waits in the van.
func _roll(dt: float) -> void:
	var depot := get_parent()
	if not _rolls or not depot.inside: return
	var cat := World.cat as Cat
	var belts: Node = depot.part(&"belts")
	var pace: float = absf(depot.pulse.speed)
	if belts and belts.has_method(&"point") and belts.has_method(&"near"):
		var s: float = belts.near(hall_box.global_position)
		var to: Transform3D = belts.point(s + (belts.speed_at(s) if belts.has_method(&"speed_at") else pace) * dt)
		hall_box.global_transform = Transform3D(hall_box.global_basis.slerp(to.basis.orthonormalized(), 1.0 - exp(-dt * 8.0)), to.origin)
	else: hall_box.position.z = maxf(hall_box.position.z - pace * dt, get_parent().at(0.0, 0.0, ENDS).z)
	if hall_box.rider and cat.mode == Cat.Mode.RIDE and cat.stunt.on == hall_box: return
	if hall_box.rider: hall_box.let_go()
	if cat.global_position.distance_to(hall_box.global_position) < 3.5: return
	_rolls = false
	if belts and belts.has_method(&"drop") and belts.has_method(&"near"): belts.drop(&"large", belts.near(hall_box.global_position))
	depot.way_out.receive(hall_box)


# --- what one sees and hears in a box ---

## The eye goes into the box and stays there, also for a player who has switched the shaking off: there is nothing else to see.
func look_inside(box: Node3D) -> void:
	var eye := World.cam as CatCamera
	_seen_box = box
	_eye_out = -1.0
	_muffle(true)
	if eye == null: return
	if eye.guide != _guide:
		_others = eye.guide
		eye.guide = _guide
		_was_eyes = eye.eyes
	eye.eyes = false


## The eye rises out of the box and goes to its place behind the cat.
func _look_out(yaw: float) -> void:
	var eye := World.cam as CatCamera
	_eye_out = 0.0
	if eye == null: return
	eye.snap()
	eye.yaw = yaw
	eye.pitch = Box.STEEP
	eye._climb = CatCamera.steep_of(Box.STEEP)


func _look_away() -> void:
	_seen_box = null
	_muffle(false)
	var eye := World.cam as CatCamera
	if eye == null or eye.guide != _guide: return
	eye.guide = _others
	eye._told = Vector3.INF
	if _was_eyes: eye.look_through(true)
	_was_eyes = false


func _guide(dt: float) -> bool:
	var eye := World.cam as CatCamera
	if _seen_box == null: return false
	var own := eye.global_transform
	var x := _seen_box.get_global_transform_interpolated()
	var roll := Basis(Vector3.BACK, -_seen_box._lean * 0.05)
	var there := x * Transform3D(roll * Basis.looking_at(SEES - LENS), LENS)
	var k := 0.0
	if _eye_out >= 0.0:
		_eye_out = minf(_eye_out + dt / RISES, 1.0)
		k = smoothstep(0.0, 1.0, _eye_out)
		if _eye_out >= 1.0:
			_look_away()
			return true
	var over := x * OVER
	eye.global_transform = Transform3D(Basis(there.basis.get_rotation_quaternion().slerp(own.basis.get_rotation_quaternion(), k)), there.origin.lerp(over, k).lerp(over.lerp(own.origin, k), k))
	eye.fov = lerpf(WIDE, eye.fov, k)
	eye._show_cat(true)
	eye._told = Vector3.INF
	for m: ShaderMaterial in eye._coats:       # the fur near the lens must not dissolve in here
		m.set_shader_parameter(&"lens_a", Vector3(0.0, -90.0, 0.0))
		m.set_shader_parameter(&"lens_b", Vector3(0.0, -90.0, 0.1))
	return true


## The van drives: a motor below, and the lamps of the street go by and shine through the hand hole.
func drive(on: bool) -> void:
	_drives = on
	if on and _motor == 0: _motor = Sfx.loop_at(&"depot_van", HATCH, -6.0)
	if not on and _motor:
		Sfx.stop(_motor, 0.4)
		_motor = 0
	if _lamp == null and on: _make_street()
	if _lamp:
		_lamp.visible = on
		_night.visible = on
	if on: _pass_lamps(0.0)
	var light: Node = get_parent().light
	if get_parent().inside and light:          # the way home begins in the hall: its lamps stay behind
		light.dim(DIM if on else 1.0, 0.5)
		light.power(&"yard_lamp", 0.04 if on else 1.0)


func _make_street() -> void:
	_lamp = SpotLight3D.new()
	_lamp.name = "StreetLamp"
	_lamp.spot_range = 4.0
	_lamp.spot_angle = 24.0
	_lamp.spot_attenuation = 0.5
	_lamp.light_color = Color(1.0, 0.66, 0.34)
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.01
	_lamp.shadow_blur = 0.6
	add_child(_lamp)
	_night = MeshInstance3D.new()
	_night.name = "Street"
	var ball := SphereMesh.new()
	ball.radius = 2.4
	ball.height = 4.8
	ball.material = ShaderMaterial.new()
	(ball.material as ShaderMaterial).shader = load("res://shaders/depot/way_street.gdshader")
	_night.mesh = ball
	_night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_night)


## A lamp goes by: a patch of light runs over the cardboard and the fur, and for a moment it is lighter in the whole box.
func _pass_lamps(dt: float) -> void:
	_street += dt * 0.62
	var k := fposmod(_street, 1.0)
	var box := _seen_box if _seen_box else hall_box
	if box == null or _lamp == null: return
	var near := smoothstep(0.0, 0.3, k) * smoothstep(1.0, 0.7, k)
	_lamp.global_position = box.global_transform * Vector3(lerpf(-1.5, 1.5, k), 0.52 + 0.18 * sin(k * PI), -1.25)
	_lamp.look_at(box.global_transform * Vector3(0.0, 0.25, -0.28))
	_lamp.light_energy = 4.0 * near
	_night.global_position = box.global_position
	(_night.mesh as SphereMesh).material.set_shader_parameter(&"gone", _street)
	var much := DIM + LAMP * near
	RenderingServer.global_shader_parameter_set(&"depot_light", Vector4(much, 0.0, 0.0, 0.0))
	var light: Node = get_parent().light
	var at := box.global_position + Vector3.UP * 0.15
	RenderingServer.global_shader_parameter_set(&"sky_up", light.light_at(at, Vector3.UP, much) * 0.6)
	RenderingServer.global_shader_parameter_set(&"sky_side", light.light_at(at, Vector3.FORWARD, much) * 0.8)
	RenderingServer.global_shader_parameter_set(&"sky_down", light.light_at(at, Vector3.DOWN, much) * 0.6)


## Cardboard lets only the low tones through.
func _muffle(on: bool) -> void:
	if on == not _filters.is_empty(): return
	for f: Array in _filters:
		var i := AudioServer.get_bus_index(f[0])
		for k in range(AudioServer.get_bus_effect_count(i) - 1, -1, -1): if AudioServer.get_bus_effect(i, k) == f[1]: AudioServer.remove_bus_effect(i, k)
	_filters.clear()
	if not on: return
	for bus: StringName in [&"Voice", &"Effects"]:
		var i := AudioServer.get_bus_index(bus)
		if i < 0: continue
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = DULL
		AudioServer.add_bus_effect(i, low)
		_filters.append([bus, low])

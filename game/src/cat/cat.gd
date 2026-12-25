class_name Cat
extends CharacterBody3D
## The cat of the player. It holds the state that everybody may read, reads the keys, and lets one helper at a time move the body:
## CatGround (walk, run, skid, steps, edges), CatLeap (jump, fall, land, pull up), CatClimb (curtains, posts), CatActs (rest, groom, stalk, things to do), CatStunt (thrown, limp, riding).
## The origin is on the floor between the paws and -Z points to the nose. On a climbed surface that surface is the floor: +Y points away from it.

signal stepped(beat: int, strength: float)                 ## a paw comes down. beat 0..3 inside one stride
signal landed(fall_speed: float, height: float)            ## the paws are back on a floor
signal clawed(body: Object, at: Vector3, strength: float)  ## the claws pull on a climbed surface
signal bumped(body: Object, at: Vector3, bump_speed: float) ## the cat ran into something
signal hit_wall(normal: Vector3, speed: float)             ## in the air or limp, once for every new wall. normal: flat, away from it. Sent after the cat has moved, so launch may be called

enum Mode { GROUND, LEAP, FALL, GLIDE, CLIMB, CARRIED, FLOP, RIDE, FLOAT, SQUEEZE }     ## GLIDE: pulls itself up at an edge, or steps off a climbed surface. FLOP: without bones, RIDE: on something that moves, see CatStunt. FLOAT: see CatFloat. SQUEEZE: under a shut door, see CatSqueeze

const MASS := 4.2                ## of a real cat. What it weighs now is weight
const RADIUS := 0.075            ## of the round collision shape. Twice the radius is the flattest cat
const TALL := 0.30               ## free height that a standing cat needs
const FLAT := 0.155              ## free height that a crawling cat needs
const NOSE := 0.25               ## from the origin to the nose
const RUMP := 0.18               ## from the origin to the root of the tail
const BUFFER := 0.12             ## a jump key that comes this much too early still counts

# --- what the cat does. Everybody may read this. The list is in docs/ARCHITECTURE.md ---
var mode := Mode.GROUND
var pose: StringName = &"stand"
var pose_time := 0.0             ## seconds since this pose began
var speed := 0.0                 ## metres per second along the body, negative = backwards
var side := 0.0                  ## metres per second to the right of the body, only while the paws slide
var turn := 0.0                  ## radians per second, positive = to the left
var skid := 0.0                  ## 0 the paws hold .. 1 they only slide
var crouch := 0.0                ## 0 upright .. 1 flat, as under a sofa
var stride := 0.0                ## 0..1 place in the step cycle, driven by the way travelled, so paws do not slide
var tilt := 0.0                  ## slope of the floor along the body in radians, positive = nose up
var lift := 0.0                  ## the body is drawn this much above the origin. Small steps are softened with it
var ground := Vector3.UP         ## normal under the cat
var floor_surf: StringName = &"wood"
var floor_body: Node3D
var roof := 9.0                  ## free height above the floor here
var nose_free := 1.0             ## metres from the origin to the thing in front of the nose, 1 = nothing near
var at_edge := false             ## the front paws stand at an edge that is too high to step down
var jump := {}                   ## {} or {kind, from, to, t, height, time, ready}, see CatLeap
var climbing := {}               ## {} or {normal, up, side, reach, surf, body}, see CatClimb
var air_left := 0.0              ## seconds until the paws touch down, while in the air
var recover := 0.0               ## 1 right after a landing .. 0
var wiggle := 0.0                ## 0..1 while stalking: hips and tail before the pounce
var look_target: Variant = null  ## Vector3 or null: what the head should follow
var holding: Node3D              ## thing in the mouth
var gesture: StringName = &""    ## "swat" or "push", set by the paw module. It becomes the pose while the cat stands

# --- the same, smooth at every frame rate (updated in _process). For drawing ---
var draw_lift := 0.0
var draw_stride := 0.0
var draw_crouch := 0.0
var draw_tilt := 0.0

# --- values that other modules may set ---
var pace := 1.0                  ## all speeds are multiplied by this (needs, a heavy thing in the mouth)
var energy_burst := 0.0          ## at 1 the zoomies are ready. Without the sim module it fills by itself in a minute
var locked := false              ## true = the keys do nothing (scenes, menus)
var driver := Callable()         ## func(cat) -> void: called after the keys were read, may change wish, running and sneaking (a bag on the head)
var attention: Variant = null    ## Vector3 or Node3D that wins over the look_target of the cat itself
var slick := 0.0                 ## 0 .. 1: nothing holds the paws (soap)
var light_bones := 0.0           ## 0 .. 1: falls slowly, as on the moon (a charm)
var rubber := 0.0                ## 0 .. 1: bounces off everything (a charm)
var weight := MASS: set = _weigh ## kilograms, for all that it pushes, for the limp body and for the landing. Who changes it gives MASS back

var stick := Vector2.ZERO        ## the raw wish, x right, y forward
var wish := Vector3.ZERO         ## the wish in the world, flat, length 0..1
var yaw := 0.0
var running := false
var sneaking := false
var stalking := false
var zooming := false
var zoom_left := 0.0

var space: PhysicsDirectSpaceState3D
var camera: CatCamera
var ground_move: CatGround
var leap: CatLeap
var climb: CatClimb
var acts: CatActs
var finder: CatFinder
var stunt: CatStunt
var floating: CatFloat
var bite: CatBite
var squeeze: CatSqueeze
var cost_usec := 0               ## time spent in the last tick, for the tests
var rescues := 0                 ## how often the cat had to be put back, because it was lost or stuck inside of something
var _jump_wait := 0.0
var _q := PhysicsRayQueryParameters3D.new()
var _was := [0.0, 0.0, 0.0, 0.0]
var _safe: Array[Transform3D] = []
var _safe_wait := 0.0
var _buried := 0
var _core := PhysicsShapeQueryParameters3D.new()
var _zoom_shown := 0.0
var _paces := {}                 ## who -> factor, see pace_by
var _slowed := 1.0
var _looks := {}                 ## who -> {puff, pupil}, see look


func _init() -> void:
	name = "Cat"
	collision_layer = World.L_CAT
	collision_mask = World.SOLID | World.L_PROPS | World.L_HUMAN
	floor_max_angle = deg_to_rad(60.0)       # steep, because a round shape on an edge has a slanted contact too. So it walks over gaps of 12 cm
	floor_snap_length = 0.08
	process_priority = -10       # its smooth values must be ready before the body and the camera use them
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = RADIUS
	shape.shape = ball
	shape.position.y = RADIUS
	add_child(shape)
	var core := SphereShape3D.new()
	core.radius = 0.045
	_core.shape = core
	_core.collision_mask = World.SOLID
	climb = CatClimb.new(self)
	leap = CatLeap.new(self)
	ground_move = CatGround.new(self)
	acts = CatActs.new(self)
	finder = CatFinder.new(self)
	stunt = CatStunt.new(self)
	floating = CatFloat.new(self)
	bite = CatBite.new(self)
	add_child(bite)
	squeeze = CatSqueeze.new(self)
	add_child(squeeze)
	Bus.spells_end.connect(func(_why: StringName) -> void: float_off())


func _ready() -> void:
	space = get_world_3d().direct_space_state
	yaw = rotation.y
	_safe.append(global_transform)


# --- for other modules ---

func is_busy() -> bool:
	return mode != Mode.GROUND or acts.is_busy()


## Under furniture or in a box: people do not see the cat easily.
func is_hidden() -> bool:
	return mode == Mode.GROUND and roof < 0.45


func is_warm() -> bool:
	return is_instance_valid(floor_body) and Interact.marked(floor_body, &"warm") != null or is_instance_valid(acts.what) and acts.what.has_meta("warm")


## Starts an action such as eat or drink. what: an Interact, or null for something done on the spot. The cat walks to what.spot first.
func do_verb(verb: StringName, what: Node = null) -> bool:
	return acts.begin(verb, what)


func teleport(pos: Vector3, to_yaw := 0.0) -> void:
	bite.let_go(&"gone")
	stunt.stop()
	acts.stop()
	climb.let_go()
	mode = Mode.GROUND
	jump = {}
	global_transform = Transform3D(Basis(Vector3.UP, to_yaw), pos)
	yaw = to_yaw
	ground_move.halt()
	leap.reset()
	finder.forget()
	reset_physics_interpolation()
	if camera: camera.snap()


## A human picks the cat up. at: place of the cat in the space of by.
func carry(by: Node3D, at := Transform3D.IDENTITY) -> void:
	bite.let_go(&"spell")
	stunt.stop()
	acts.stop()
	climb.let_go()
	jump = {}
	mode = Mode.CARRIED
	set_meta("carrier", by)
	set_meta("carry_at", at)
	floating.check()
	Bus.spells_end.emit(&"carried")


func release(push := Vector3.ZERO) -> void:
	if mode == Mode.CARRIED: leap.fall(push, push.y)


## Something throws the cat: a spring, a toaster, a swinging lamp. It ends whatever the cat does. v: metres per second. by: what it was, for the names of the tricks.
## spin: turns that it gets for nothing, radians per second. x: over the nose (+ = backwards), y: around its long axis.
func launch(v: Vector3, by: StringName = &"", spin := Vector2.ZERO) -> void: stunt.launch(v, by, spin)


## Lets go of all bones and keeps its speed.
func flop() -> void: stunt.flop()


## Sits down in or on a thing that moves, until the player jumps off or the thing calls get_off. at: the place of the paws in the space of the thing, -Z is the nose. how: the pose.
func ride(on: Node3D, at := Transform3D.IDENTITY, how: StringName = &"loaf") -> bool: return stunt.ride(on, at, how)


## v: the speed with which the cat leaves the ride. by: a name when the ride has thrown it.
func get_off(v := Vector3.ZERO, by: StringName = &"") -> void: stunt.get_off(v, by)


## Takes the weight away. how: {kind, height, speed, roll, on_key, on_end ...}, all in the header of CatFloat. False while somebody carries the cat.
func float_on(how := {}) -> bool: return floating.start(how)


## The weight is back. v: the speed that the cat takes along.
func float_off(v := Vector3.ZERO) -> void: floating.stop(v)


## All speeds are multiplied by factor for as long as who wants it (0.6 with a chicken in the mouth). Several multiply. 1.0 takes it away. The variable pace belongs to the needs.
func pace_by(who: StringName, factor: float) -> void:
	if is_equal_approx(factor, 1.0): _paces.erase(who)
	else: _paces[who] = factor
	_slowed = 1.0
	for f: float in _paces.values(): _slowed *= f


func full_pace() -> float: return pace * _slowed


## Holds values of the face that the motion writes anew in every picture: {"puff": 0 .. 1, "pupil": 0 .. 1}. The highest puff and the widest pupil of all win. {} takes it away.
func look(who: StringName, values: Dictionary) -> void:
	if values.is_empty(): _looks.erase(who)
	else: _looks[who] = values


## What somebody wants of the face, or -1 when nobody does.
func wanted_look(what: String) -> float:
	var most := -1.0
	for v: Dictionary in _looks.values(): most = maxf(most, float(v.get(what, -1.0)))
	return most


## How much heavier than a cat it is: 1 for a real one.
func heaviness() -> float: return weight / MASS


func _weigh(kilograms: float) -> void:
	weight = maxf(kilograms, 0.1)
	stunt.limp.mass = weight


func start_zoomies() -> void:
	if zooming or energy_burst < 1.0 or mode == Mode.CARRIED: return
	energy_burst = 0.0
	zooming = true
	zoom_left = 15.0
	acts.stop()
	Bus.zoomies_changed.emit(true)


func meow(kind: StringName = &"ask") -> void:
	Bus.cat_meowed.emit(kind, global_position + Vector3.UP * 0.22)
	Sfx.play(&"meow_" + kind, global_position + Vector3.UP * 0.22)
	World.noise(global_position, 0.35, &"meow", self)


## Straight line test. Cheaper than World.ray because it keeps its query.
func ray(from: Vector3, to: Vector3, mask := World.SOLID) -> Dictionary:
	_q.from = from
	_q.to = to
	_q.collision_mask = mask
	return space.intersect_ray(_q)


func ahead() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


# --- the eye of the player ---

func view_dir() -> Vector3:
	return camera.aim_dir() if camera else ahead()


func view_from() -> Vector3:
	return camera.aim_from() if camera else global_position + Vector3.UP * 0.4 - ahead()


func listening() -> bool:
	return World.state == &"playing" and not locked


# --- keys ---

func _unhandled_input(e: InputEvent) -> void:
	if not listening(): return
	if e.is_pressed() and not e.is_echo(): acts.stir()
	if e.is_action_pressed(&"jump"): _jump_wait = BUFFER
	if e.is_action_pressed(&"sneak"): ground_move.slide_key()
	if e.is_action_pressed(&"rest"): acts.rest_key(true)
	if e.is_action_released(&"rest"): acts.rest_key(false)
	if e.is_action_pressed(&"groom"): acts.groom()
	if e.is_action_pressed(&"zoomies"): start_zoomies()
	if e.is_action_pressed(&"flop"): stunt.flop_key()
	if e.is_action_pressed(&"meow"): meow()


func _read_keys() -> void:
	var on := listening()
	stick = Vector2.ZERO
	if on:
		var s := Input.get_vector(&"left", &"right", &"back", &"forward")
		stick = s
	wish = Vector3(stick.x, 0.0, -stick.y).rotated(Vector3.UP, camera.yaw if camera else yaw)
	running = on and Input.is_action_pressed(&"run")
	sneaking = on and Input.is_action_pressed(&"sneak")
	if driver.is_valid(): driver.call(self)


# --- the tick ---

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_was = [lift, stride, crouch, tilt]
	_read_keys()
	floating.check()
	squeeze.check(dt)
	acts.tick(dt)
	if _jump_wait > 0.0:
		_jump_wait -= dt
		if stunt.takes_jump(): _jump_wait = 0.0
		elif may_jump():
			_jump_wait = 0.0
			acts.stop()
			leap.start()
	stunt.before(dt)
	match mode:
		Mode.GROUND: ground_move.tick(dt)
		Mode.LEAP, Mode.FALL, Mode.GLIDE: leap.tick(dt)
		Mode.CLIMB: climb.tick(dt)
		Mode.CARRIED: _ride()
		Mode.FLOP: stunt.tick(dt)
		Mode.RIDE: stunt.tick_ride(dt)
		Mode.FLOAT: floating.tick(dt)
		Mode.SQUEEZE: squeeze.tick(dt)
	if may_jump() and absf(speed) < 2.4 and not acts.is_still(): finder.tick()
	else: finder.forget()
	_burst(dt)
	_choose_pose(dt)
	_look_around()
	_stay_safe(dt)
	stunt.tell_walls()
	cost_usec = Time.get_ticks_usec() - t0


## The jump key is down, or was a moment ago.
func wants_jump() -> bool:
	return listening() and (_jump_wait > 0.0 or Input.is_action_pressed(&"jump"))


func jump_is_used() -> void: _jump_wait = 0.0


## A jump key that came shortly before the landing waits until the legs can jump again.
func keep_jump_key(seconds: float) -> void:
	if _jump_wait > 0.0: _jump_wait = maxf(_jump_wait, seconds)


func may_jump() -> bool:
	match mode:
		Mode.GROUND: return recover < 0.45
		Mode.FALL: return leap.coyote > 0.0
		Mode.CLIMB: return true
	return false


func _process(dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	draw_lift = lerpf(_was[0], lift, f)
	draw_stride = fposmod(lerpf(_was[1], stride if stride >= _was[1] - 0.5 else stride + 1.0, f), 1.0)
	draw_crouch = lerpf(_was[2], crouch, f)
	draw_tilt = lerpf(_was[3], tilt, f)
	var z := move_toward(_zoom_shown, 1.0 if zooming else 0.0, dt * 2.0)
	if z != _zoom_shown:
		_zoom_shown = z
		RenderingServer.global_shader_parameter_set(&"zoomies", z)


func _ride() -> void:
	var by: Node3D = get_meta("carrier")
	if not is_instance_valid(by):
		leap.fall(Vector3.ZERO, 0.0)
		return
	global_transform = (by.global_transform * (get_meta("carry_at") as Transform3D)).orthonormalized()
	yaw = global_basis.get_euler().y
	speed = 0.0
	turn = 0.0


func _burst(dt: float) -> void:
	if World.sim == null and not zooming: energy_burst = minf(energy_burst + dt / 60.0, 1.0)
	if not zooming: return
	zoom_left -= dt
	if zoom_left > 0.0: return
	zooming = false
	Bus.zoomies_changed.emit(false)


func _choose_pose(dt: float) -> void:
	var p := pose
	match mode:
		Mode.GROUND: p = _ground_pose()
		Mode.LEAP: p = &"pounce" if leap.kind == &"pounce" else &"jump"
		Mode.FALL: p = &"jump" if not jump.is_empty() and float(jump.t) < 1.0 else &"fall"
		Mode.GLIDE, Mode.CLIMB: p = &"climb"
		Mode.CARRIED: p = &"carried"
		Mode.FLOP: p = &"flop"
		Mode.RIDE: p = stunt.how
		Mode.FLOAT: p = floating.pose
		Mode.SQUEEZE: p = &"flow"
	pose_time += dt
	if p != pose:
		pose = p
		pose_time = 0.0
		if p == &"sleep": Bus.spells_end.emit(p)


func _ground_pose() -> StringName:
	if ground_move.slides: return &"slide"
	var a := acts.pose()
	if a != &"": return a
	var v := absf(speed)
	if recover > 0.0 and v < 1.2: return &"land"
	if skid > 0.35 and Vector2(speed, side).length() > 1.0: return &"skid"
	if stalking: return &"stalk"
	if bite.braces() and (bite.strain > 0.35 or bite.spinning > 0.2): return &"skid"
	if v < 0.06 and absf(turn) < 0.5: return gesture if gesture != &"" else &"stand"
	if sneaking or crouch > 0.6: return &"sneak"
	# a small overlap, so the pose does not flicker between two gaits
	if v > (2.7 if pose == &"run" else 3.0): return &"run"
	if v > (1.05 if pose == &"trot" or pose == &"run" else 1.25): return &"trot"
	return &"walk"


func _look_around() -> void:
	if attention is Node3D: look_target = (attention as Node3D).global_position if is_instance_valid(attention) else null
	elif attention is Vector3: look_target = attention
	elif mode == Mode.SQUEEZE: look_target = squeeze.looks_at()
	elif mode != Mode.GROUND: look_target = jump.to if not jump.is_empty() else null
	elif stalking: look_target = acts.prey
	elif finder.spot and not finder.spot.is_floor() and absf(speed) < 0.5: look_target = finder.spot.at
	elif absf(speed) < 0.3 and acts.pose() != &"sleep":
		var v := view_dir()
		look_target = global_position + Vector3.UP * 0.2 + v * 3.0 if v.dot(ahead()) > 0.1 else null
	else: look_target = null


# --- a cat never gets lost ---

func _stay_safe(dt: float) -> void:
	_safe_wait -= dt
	if _safe_wait > 0.0 or mode == Mode.CARRIED or mode == Mode.RIDE or mode == Mode.SQUEEZE: return          # on the arm of a person or in a box it may touch a door frame, and a liquid may be inside of a door
	_safe_wait = 0.25
	_core.transform.origin = global_position + global_basis.y * RADIUS
	_core.exclude = [(bite.what as CollisionObject3D).get_rid()] if bite.on and bite.what is CollisionObject3D and is_instance_valid(bite.what) else []
	var inside := not space.intersect_shape(_core, 1).is_empty()
	_buried = _buried + 1 if inside else 0
	var p := global_position
	if p.y < -1.0 or absf(p.x) > 60.0 or absf(p.z) > 60.0 or p.y > 30.0 or _buried > (9 if mode == Mode.FLOP else 3):        # a real body finds its own way out
		var back := _safe[0]
		push_warning("The cat was lost at %s and is back at %s" % [p, back.origin])
		_buried = 0
		rescues += 1
		teleport(back.origin, back.basis.get_euler().y)
	elif mode == Mode.GROUND and not inside and is_on_floor():
		_safe.append(global_transform)
		if _safe.size() > 6: _safe.pop_front()

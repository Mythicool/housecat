extends RefCounted
## What both ways need: it takes the body of the cat out of the hands of the player for a moment, moves it along a line, and gives it back. Also the blink of an eye between the two worlds.
## Whoever has called take() has to call give(), or stop() when something breaks it off.

const HURRY := 0.30                            ## seconds: so soon a player who moves has the eye of the game again
const FLAT_EYE := -0.12                        ## the pitch of that eye after an arrival. The usual one looks at the floor, this one keeps the hall in the picture
const FAR := 2.4                               ## metres: a cat that has run so far from a waiting lens takes it along

var on := false
var eyes := Eyelids.new()
var _was_locked := false
var _lens_from := Transform3D.IDENTITY
var _filming := false
var _screen := CanvasLayer.new()
var _place := Callable()                       ## who leads the eye, see lead()
var _led := 0.0                                ## 1 = the eye is where they want it .. 0 = it is the one of the game
var _stays := INF                              ## seconds until it goes back
var _glide := 1.0                              ## seconds for the way back
var _held := Vector2.ZERO                      ## the stick when the cat got its keys: held since before the slide it is no wish to run
var _others := Callable()                      ## who had the guide of the camera before
var _inside := false                           ## the player had the view through the eyes of the cat
var _mark: Node                                ## the paw print where a jump would end. It is made for the eye of the game


func _init(owner: Node) -> void:
	_screen.name = "Blink"
	_screen.layer = 40
	_screen.add_child(eyes)
	owner.add_child(_screen)
	Bus.state_changed.connect(_on_state)


## The pause menu lies below the lids. Whoever stops the game in the dark has to see it.
func _on_state(s: StringName) -> void: if is_instance_valid(_screen): _screen.visible = s != &"paused"


func cat() -> Cat: return World.cat as Cat


## The keys and the physics of the cat rest. pose: how it looks until give().
func take(mode: Cat.Mode, pose: StringName) -> void:
	var c := cat()
	_end_lead()
	if not on: _was_locked = c.locked
	on = true
	c.acts.stop()
	c.finder.forget()
	c.ground_move.end_slide()
	c.ground_move.halt()
	c.jump = {}
	c.climbing = {}
	c.locked = true
	c.set_physics_process(false)
	c.mode = mode
	show_as(pose)


func show_as(pose: StringName) -> void:
	var c := cat()
	if c.pose == pose: return
	c.pose = pose
	c.pose_time = 0.0


## One tick of the way. v: metres per second, for the paws and the fur.
func put(at: Transform3D, v: Vector3, dt: float) -> void:
	var c := cat()
	c.global_transform = at
	c.velocity = v
	c.speed = v.length()
	c.pose_time += dt


## The player has the cat again, and it keeps its speed along the floor. rolls: the speed runs out by friction, as after a slide, and the legs do not brake it.
func give(v := Vector3.ZERO, rolls := false) -> void:
	if not on: return
	on = false
	var c := cat()
	c.mode = Cat.Mode.GROUND
	c.global_basis = Basis(Vector3.UP, c.yaw)
	c.locked = _was_locked
	c.set_physics_process(true)
	c.ground_move.start_with(v, rolls)


func stop() -> void:
	_end_lead()
	unfilm()
	give()
	unflat()
	if eyes._tween: eyes._tween.kill()          # lids that were just closing would go on, and it would stay dark until the next trip
	eyes.half(0.0)


## Waits for the next tick of the game, not of a menu. Returns its length.
func tick() -> float:
	var tree := World.stage.get_tree()
	await tree.physics_frame
	while tree.paused: await tree.physics_frame
	return 1.0 / Engine.physics_ticks_per_second


## The cat is a liquid: flat before and behind the gap. much 0 .. 1, gap: metres from its middle, negative is ahead. The same numbers as below a door, see CatSqueeze.
func flat(much: float, gap: float) -> void:
	var s := cat().squeeze
	s.reacher = _still
	s.press = smoothstep(0.0, 0.5, much)
	s.behind = much
	s.beyond = much
	s.gap_at = gap
	s.longer = 0.05 * much
	s.show()


func _still(_goal: PackedVector3Array, _free: PackedByteArray, _dt: float) -> void: pass


## Round again, with the spring of CatSqueeze.
func unflat() -> void:
	var s := cat().squeeze
	if s.reacher == _still: s.reacher = Callable()


## The height of what lies below this place, or the fallback.
func floor_at(p: Vector3, up := 0.25, down := 4.0, fallback := 0.0) -> float:
	var hit := World.ray(p + Vector3.UP * up, p + Vector3.DOWN * down)
	return float(hit.position.y) if not hit.is_empty() else fallback


# --- the eye of the player ---

## The camera of the game stands still and does as we say. In a gap of 17 cm it would look for a better place in every picture, and the fur close to it would dissolve.
func film() -> void:
	var eye := World.cam as CatCamera
	if eye == null: return
	_filming = true
	_lens_from = eye.global_transform
	eye.set_process(false)
	eye._show_cat(true)
	for m: ShaderMaterial in eye._coats:
		m.set_shader_parameter(&"lens_a", Vector3(0.0, -90.0, 0.0))
		m.set_shader_parameter(&"lens_b", Vector3(0.0, -90.0, 0.1))


## share 0 .. 1 of the way from where the eye was to this place.
func film_to(from: Vector3, to: Vector3, share: float) -> void:
	if not _filming or not is_instance_valid(World.cam): return
	World.cam.global_transform = _lens_from.interpolate_with(Transform3D(Basis.looking_at(to - from), from), smoothstep(0.0, 1.0, share))


func unfilm() -> void:
	if not _filming: return
	_filming = false
	var eye := World.cam as CatCamera
	if eye == null: return
	eye._told = Vector3.INF          # it has to tell the fur anew where the lens is
	eye.set_process(true)
	eye.snap()


# --- an eye that is led, and gives itself back ---

## From now on place(dt) says in every picture where the eye is: [Transform3D, field of view]. The camera of the game works on behind it, so "forward" stays right and the keys may be free the whole time.
## Whoever has switched the shaking of the camera off gets the eye of the game at once.
func lead(place: Callable) -> void:
	var eye := World.cam as CatCamera
	if eye == null or float(Cfg.v("video/shake")) <= 0.0: return
	if eye.guide != _guide:
		_others = eye.guide
		eye.guide = _guide
	_inside = eye.eyes or _inside
	eye.eyes = false
	_place = place
	_led = 1.0
	_stays = INF
	_mark = World.stage.get_node_or_null(^"PawMark")
	if _mark:
		_mark.set(&"visible", false)
		_mark.process_mode = Node.PROCESS_MODE_DISABLED


## The eye stays for so many seconds more and glides back then. A hand on the keys or on the mouse ends both within HURRY.
func let_go(stays: float, glide: float) -> void:
	_stays = stays
	_glide = glide
	_held = _stick()
	look_flat()


## The eye of the game goes to its place behind the cat and looks along the floor.
func look_flat() -> void:
	var eye := World.cam as CatCamera
	if eye == null: return
	eye.snap()
	eye.pitch = FLAT_EYE
	eye._climb = CatCamera.steep_of(FLAT_EYE)


func is_leading() -> bool: return _led > 0.0


func is_going_back() -> bool: return _led > 0.0 and _stays <= 0.0


func _stick() -> Vector2: return Input.get_vector(&"left", &"right", &"back", &"forward")


## Does the player want to go? A key that has been held since the way down does not count, the run key does.
func _wants_to_go(eye: CatCamera) -> bool:
	var c := cat()
	if eye._quiet < 0.1 or c.running and c.wish.length() > 0.2 or c.mode != Cat.Mode.GROUND: return true
	var stick := _stick()
	if stick.length() < 0.2: _held = Vector2.ZERO
	return stick.length() > 0.2 and (_held == Vector2.ZERO or absf(stick.angle_to(_held)) > 0.5)


## The camera asks this in every picture, after it has put itself where it wants to be.
func _guide(dt: float) -> bool:
	if _led <= 0.0: return _others.is_valid() and _others.call(dt)
	var eye := World.cam as CatCamera
	var own := eye.global_transform
	var to: Array = _place.call(dt)
	var there: Transform3D = to[0]
	if _stays != INF:
		if _stays > 0.0 or _glide > HURRY:
			if _wants_to_go(eye):
				_stays = 0.0
				_glide = HURRY
			elif cat().global_position.distance_to(there.origin) > FAR: _stays = 0.0
		if _stays > 0.0:
			_stays -= dt
			if _stays <= 0.0 and cat().velocity.length() < 0.2: look_flat()          # nobody has touched anything: from the slide it may still have looked for a way round the bolster
		else: _led = maxf(_led - dt / _glide, 0.0)
	if _led <= 0.0:
		_end_lead()
		return true
	var k := smoothstep(0.0, 1.0, _led)
	eye.global_transform = Transform3D(Basis(own.basis.get_rotation_quaternion().slerp(there.basis.get_rotation_quaternion(), k)), own.origin.lerp(there.origin, k))
	eye.fov = lerpf(eye.fov, to[1], k)
	eye._fade_cat()
	return true


func _end_lead() -> void:
	_led = 0.0
	_place = Callable()
	if is_instance_valid(_mark): _mark.process_mode = Node.PROCESS_MODE_INHERIT
	_mark = null
	var eye := World.cam as CatCamera
	if eye == null: return
	if eye.guide == _guide: eye.guide = _others
	if _inside: eye.look_through(true)
	_inside = false

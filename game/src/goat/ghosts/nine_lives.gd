class_name NineLives
extends Node3D
## A cat has nine lives, and nobody has ever seen how that works. After a hit that no cat survives, Smokey stays lying there. The eye rises, moves on, and Smokey comes walking out from behind the sofa
## as if nothing had happened, and that is the one the player has now. The first one lies there for some seconds, gets up, washes a paw, goes round a corner and is gone (SpareCat).
## A hit: limp into something with more than 6.5 m/s (CatFlop.crashed), or from the top of a cupboard onto the head (CatStunt.landed_badly).
##
## World.cat stays the cat of the player: it is moved, and a SecondCat takes over its pose and lies there in its place. So a run goes on ("Spare cat"), and what is in the mouth or in the fur comes along.
## Robin who sees two cats takes off the glasses, wipes them and sees nothing for a quarter of a minute (LifeRobin).
## In the saved life: how many lives are used. After the ninth nobody is counting.
## Tests: off, because old tests throw the cat at walls to see it lie there. "--lives" or on = true switches it on.

signal changed(from: Vector3, to: Vector3)

enum { NONE, LIES, FLIES }

const LIVES := 9
const REST := 40.0               ## seconds
const MOST := 2                  ## others at a time
const HEAD := Vector3(6.5, 1.5, 1.05)        ## metres per second, metres, radians: a fall that ends on the head
const STILL := 0.75              ## seconds that it lies there before the eye moves on
const LONGEST := 1.7             ## a body that still slides is not waited for longer
const FLIGHT := 1.15             ## seconds of the eye. The run needs the next trick 2.6 s after "Spare cat"
const LAYER := 1 << 15
const TRIES := 7                 ## places that it looks at in one tick

var on := false
var used := 0
var rest := 0.0
var spares: Array[SpareCat] = []
var _coming: SpareCat            ## the next of them, made while Smokey falls
var stage := NONE
var cost_usec := 0
var _t := 0.0
var _tries := 0
var _best := {}                  ## {from, to, good}: behind something, and where it comes out
var _to := Vector3.ZERO
var _body := Vector3.ZERO        ## where the other one lies
var _old_view := Transform3D.IDENTITY
var _old_fov := 60.0
var _arch := -1.0                ## how high the eye rises on its way, metres. Not known yet: -1
var _guide_before := Callable()
var _driver_before := Callable()


func _init() -> void:
	name = "NineLives"
	on = not World.is_test or World.args.has("lives")


func _ready() -> void:
	var c := World.cat as Cat
	if c == null: return
	c.stunt.limp.crashed.connect(func(_speed: float, what: Object) -> void: if not (is_instance_valid(what) and what is CollisionObject3D and (what as CollisionObject3D).collision_layer & World.L_HUMAN != 0): _hit())
	c.stunt.landed_badly.connect(func(speed: float, height: float, off: float) -> void: if speed > HEAD.x and height > HEAD.y and off > HEAD.z: _hit())


func can() -> bool:
	# Rubber bones makes these wall hits part of a harmless flight.
	return on and stage == NONE and rest <= 0.0 and (World.cat as Cat).rubber <= 0.0 and Ghosts.me.mirror.stage == MirrorCat.OFF and spares.size() < MOST and World.state == &"playing" and Plan.room_at(World.cat.global_position) != &"outside" and (World.sim == null or not (World.sim as Sim).director.is_on(&"vet"))


func _hit() -> void: if can(): begin()


## The cat has not survived this. It lies there, and somewhere near there is room for the next one.
func begin() -> void:
	var c := World.cat as Cat
	stage = LIES
	_t = 0.0
	_tries = 0
	_best = {}
	c.locked = true
	_coming = SpareCat.new()
	Sfx.note(&"vibes", 58, c.global_position, 1.0)
	Ghosts.me.walls.signs.later(0.22, func() -> void: if stage == LIES: Sfx.note(&"vibes", 51, c.global_position, 2.0))


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	if World.state != &"playing" or World.cat == null: return
	rest = maxf(rest - dt, 0.0)
	_t += dt
	match stage:
		LIES: _wait_for_it()
		FLIES: _walk_out()
	for i in range(spares.size() - 1, -1, -1):
		spares[i].tick(dt)
		if not spares[i].is_gone: continue
		spares.remove_at(i)
		if not spares.is_empty(): SpareCat.to_lamps(spares[0].body)
	LifeRobin.tick(dt, spares)
	cost_usec = Time.get_ticks_usec() - t0


func _wait_for_it() -> void:
	var c := World.cat as Cat
	if _t > 0.1 and c.mode != Cat.Mode.FLOP: return _call_off()          # a hand has it, or something has caught it
	for i in TRIES: _look_for_a_place(c)
	if _t < STILL or _t < LONGEST and c.stunt.limp.linear_velocity.length() > 0.5: return
	if _best.is_empty(): _call_off()
	else: _change(c)


func _call_off() -> void:
	stage = NONE
	if _coming: _coming.leave()
	_coming = null
	rest = 5.0
	(World.cat as Cat).locked = false


# =====================================================================  where the next one comes from

## One try: a place on the floor of this room that the eye does not see, and another one beside it that it does. Best behind a piece of furniture, two metres away.
func _look_for_a_place(c: Cat) -> void:
	_tries += 1
	var middle := c.global_position
	var a := _tries * 2.39996
	var far := lerpf(1.1, 4.2, fposmod(_tries * 0.618, 1.0))
	var from := Vector3(middle.x + cos(a) * far, 0.0, middle.z + sin(a) * far)
	if WallRing.of(Plan.room_at(from)) != WallRing.of(Plan.room_at(middle)) or not _stands(c, from): return
	var covered := _is_unseen(c, from)
	if covered < 0: return
	var hidden := covered > 0
	for k in 8:
		var way := Vector3(cos(TAU * k / 8.0), 0.0, sin(TAU * k / 8.0))
		var to := from + way * (0.75 if k % 2 == 0 else 1.05)
		if to.distance_to(middle) < 0.6 or not c.ray(middle + Vector3.UP * 0.25, to + Vector3.UP * 0.18, World.SOLID).is_empty(): continue
		if not _stands(c, to) or not _stands(c, from.lerp(to, 0.5)) or not _stands(c, from.lerp(to, 0.25)) or not _stands(c, from.lerp(to, 0.75)): continue
		var good := (1.5 if hidden else 0.0) - absf(far - 1.9) - (0.6 if c.ray(to + Vector3.UP * 0.3, from + Vector3.UP * 0.3, World.SOLID).is_empty() else 1.2)
		if _best.is_empty() or good > float(_best.good): _best = {"from": from, "to": to, "good": good}


## A whole cat there: -1 = the eye would see some of it, 0 = it is outside of the picture, 1 = there is something before it. A lamp post hides nobody.
func _is_unseen(c: Cat, at: Vector3) -> int:
	var cam := World.cam
	var side := cam.global_basis.x * 0.26
	var behind := 0
	for off: Vector3 in [Vector3.UP * 0.06, Vector3.UP * 0.30, side + Vector3.UP * 0.18, -side + Vector3.UP * 0.18]:
		if not cam.is_position_in_frustum(at + off): continue
		if c.ray(cam.global_position, at + off, World.SOLID).is_empty(): return -1
		behind += 1
	return 1 if behind > 0 else 0


func _stands(c: Cat, at: Vector3) -> bool:
	if c.finder.is_blocked(at): return false
	var h := c.ray(at + Vector3.UP * 0.2, at + Vector3.DOWN * 0.05)
	return not h.is_empty() and (h.position as Vector3).y < 0.05


# =====================================================================  the change

func _change(c: Cat) -> void:
	var was := c.global_transform
	_body = c.global_position
	_coming.lie(SecondCat.snapshot(c.get_meta("body")))
	spares.append(_coming)
	_coming = null
	_old_view = World.cam.global_transform
	_old_fov = World.cam.fov
	var from: Vector3 = _best.from
	_to = _best.to
	var way := _to - from
	c.teleport(from + Vector3.UP * 0.003, atan2(-way.x, -way.z))
	if Hours.me: Hours.me.can._bring(was, c.global_transform)          # what is in the mouth and in the fur
	var look := _body - _to
	c.camera.yaw = atan2(-look.x, -look.z) + _aside(c, atan2(-look.x, -look.z))
	c.camera.pitch = -0.22
	stage = FLIES
	_t = 0.0
	rest = REST
	used += 1
	_driver_before = c.driver
	c.driver = _steer
	_arch = -1.0
	_guide_before = c.camera.guide
	c.camera.guide = _fly
	Bus.trick.emit(&"life", "Spare cat", 60, _body)
	Ghosts.me.walls.signs.later(0.2, _count)
	changed.emit(_body, from)


## The eye stops a little to the side, so that one sees both of them, and not one behind the other.
func _aside(c: Cat, straight: float) -> float:
	for a: float in [0.42, -0.42]:
		var eye := _to + Basis(Vector3.UP, straight + a) * Vector3(0.0, 0.5, 1.1)
		if c.ray(eye, _body + Vector3.UP * 0.15, World.SOLID).is_empty() and c.ray(eye, _to + Vector3.UP * 0.3, World.SOLID).is_empty(): return a
	return 0.0


## The new one walks by itself until the eye has arrived. Who pushes the stick has it earlier.
func _steer(c: Cat) -> void:
	var d := (_to - c.global_position).slide(Vector3.UP)
	c.wish = d.normalized() * 0.9 if d.length() > 0.12 else Vector3.ZERO


func _walk_out() -> void:
	var c := World.cat as Cat
	if _t > FLIGHT or _t > FLIGHT * 0.6 and Input.get_vector(&"left", &"right", &"back", &"forward").length() > 0.3 or c.mode == Cat.Mode.CARRIED: _hand_over()


func _hand_over() -> void:
	var c := World.cat as Cat
	stage = NONE
	c.locked = false
	if c.driver == _steer: c.driver = _driver_before
	if _t >= FLIGHT and c.camera and c.camera.guide == _fly: c.camera.guide = _guide_before


## The eye rises from the one who lies there and goes over to the one who comes.
func _fly(_dt: float) -> bool:
	var cam := (World.cat as Cat).camera
	# Use the scaled tick length so the eye also moves between ticks in slow motion.
	var k := smoothstep(0.0, 1.0, (_t + Engine.get_physics_interpolation_fraction() * get_physics_process_delta_time()) / FLIGHT)
	if k >= 1.0 and stage == NONE:               # the hand may have had the cat for a while already
		if cam.guide == _fly: cam.guide = _guide_before
		return false
	var own := cam.global_transform
	if _arch < 0.0: _arch = _free_arch(own.origin)
	cam.global_transform = Transform3D(Basis(_old_view.basis.get_rotation_quaternion().slerp(own.basis.get_rotation_quaternion(), k)), _on_the_way(own.origin, k, _arch))
	cam.fov = lerpf(_old_fov, cam.fov, k)
	return true


func _on_the_way(to: Vector3, k: float, arch: float) -> Vector3: return _old_view.origin.lerp(to, k) + Vector3.UP * arch * sin(PI * minf(k * 1.15, 1.0))


## A way on which the eye does not fly through anything. It stays at about a metre when it can: lampshades hang higher, and they are not in the physics.
func _free_arch(to: Vector3) -> float:
	var ask := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.13
	ask.shape = ball
	ask.collision_mask = World.SOLID | World.L_CAMERA | World.L_PROPS | World.L_HUMAN
	var space := get_world_3d().direct_space_state
	var best := 0.3
	var least := 99
	for arch: float in [0.3, 0.15, 0.45, 0.0, 0.65]:
		var hits := 0
		for i in range(1, 12):
			ask.transform.origin = _on_the_way(to, i / 12.0, arch)
			hits += int(not space.intersect_shape(ask, 1).is_empty())
		if hits == 0: return arch
		if hits < least:
			least = hits
			best = arch
	return best


func _count() -> void:
	if World.state != &"playing": return
	if used <= LIVES and World.ui and (World.ui as Ui).hud.visible: (World.ui as Ui).hud.add_child(LifeSlip.new(LIVES - used + 1))
	if used == 1: Ghosts.me.think("life", ["That was ONE. You have EIGHT more."])
	elif used >= LIVES: Ghosts.me.think("counting", ["Nobody is COUNTING."])


# =====================================================================  the end of it

## At once: a save, a hand, sleep. Whoever is on the way is there.
func stop() -> void:
	if stage != NONE: _t = FLIGHT
	if stage == LIES: _call_off()
	elif stage == FLIES: _hand_over()
	for s in spares: s.leave()
	spares.clear()
	LifeRobin.give_eyes_back()

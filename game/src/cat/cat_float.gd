class_name CatFloat
extends RefCounted
## A cat that does not fall (Cat.Mode.FLOAT). Its owner decides why: toast on the back, catnip, a balloon.
##   cat.float_on({"who": &"toast", "kind": &"hover", "roll": 4.0, "on_key": func(key: StringName) -> bool: ..., "on_end": func() -> void: ...})
##   cat.float_off(v)
## kind:
##   hover   stays height above whatever is below (floor, table, bed), the stick glides
##   free    no weight at all. The stick swims to where the player looks, walls throw it back softly
##   hang    pulled up by a string to height above the floor it came from, it drifts and swings. sink(by) lets it down one step
## All of the numbers can be changed while it floats: cat.floating.how.height = 0.5
##   who      a name, it becomes stunt.by when the cat falls again        pose     any pose of the cat, "fall" = legs in the air
##   height   metres        speed   metres per second along the floor      rise     at most so fast up and down
##   grip     1 / seconds: how quickly it obeys the stick                 roll     radians per second round its long axis, only drawn
##   on_key   gets "flop" or "jump" before anybody else, true = used up. Without it jump leaves the float and flop lets go of the bones
##   on_end   called once when it is over, whatever has ended it: float_off, a launch, a ride, a hand, a teleport, Bus.spells_end
## Every way is swept: walls, tables and doors stop it, loose things are pushed. The rescue of a fall (CatLeap) does not run here.

const KINDS := {
	&"hover": {"who": &"", "height": 0.30, "speed": 2.6, "rise": 2.4, "grip": 4.5, "roll": 0.0, "pose": &"fall"},
	&"free": {"who": &"", "height": 0.0, "speed": 2.2, "rise": 2.2, "grip": 1.8, "roll": 0.0, "pose": &"fall"},
	&"hang": {"who": &"", "height": 1.2, "speed": 1.1, "rise": 0.9, "grip": 1.3, "roll": 0.0, "pose": &"carried"},
}
const DEEP := 6.0                ## it feels the floor this far below

var cat: Cat
var how := {}                    ## {} = it does not float
var kind: StringName = &""
var pose: StringName:
	get: return how.get("pose", &"fall")
var time := 0.0                  ## seconds since float_on
var v := Vector3.ZERO
var _base := 0.0                 ## height of the floor from which a string pulls
var _lean := Vector2.ZERO


func _init(of: Cat) -> void:
	cat = of


func start(wanted: Dictionary) -> bool:
	if cat.mode == Cat.Mode.CARRIED: return false
	cat.squeeze.let_go()
	v = cat.velocity if cat.mode != Cat.Mode.GROUND else cat.ground_move.vel
	if not how.is_empty(): _over()
	kind = wanted.get("kind", &"hover")
	how = (KINDS[kind] as Dictionary).merged(wanted, true)
	time = 0.0
	_lean = Vector2.ZERO
	cat.stunt.stop()
	cat.acts.stop()
	cat.climb.let_go()
	cat.jump = {}
	cat.climbing = {}
	cat.leap.coyote = 0.0
	cat.ground_move.halt()
	cat.finder.forget()
	cat.lift = 0.0
	cat.skid = 0.0
	cat.at_edge = false
	cat.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	cat.mode = Cat.Mode.FLOAT
	var low := _floor_below()
	_base = low if low > -INF else cat.global_position.y
	Bus.cat_did.emit(&"float", null)
	return true


## The weight is back, and the cat falls from where it is.
func stop(with: Vector3) -> void:
	if cat.mode != Cat.Mode.FLOAT or how.is_empty(): return
	var who: StringName = how.who
	with = with.limit_length(CatStunt.FASTEST)
	_over()
	if cat.mode != Cat.Mode.FLOAT: return        # the owner has thrown it
	cat.leap.fall(Vector3(with.x, 0.0, with.z), with.y)
	cat.stunt.by = who


## The jump key, when the owner did not want it.
func hop_off() -> void: stop(Vector3(v.x, maxf(v.y, 0.0) + (CatStunt.HOP_OFF if kind == &"hover" else 0.0), v.z))


## One balloon less.
func sink(by: float) -> void: if not how.is_empty(): how.height = maxf(float(how.height) - by, 0.0)


## A key while it floats. True: the owner has used it.
func takes(key: StringName) -> bool:
	var ask: Callable = how.get("on_key", Callable())
	return ask.is_valid() and ask.call(key) == true


## Somebody else moves the cat now: the owner hears of it in the next tick at the latest.
func check() -> void:
	if not how.is_empty() and cat.mode != Cat.Mode.FLOAT: _over()


func _over() -> void:
	var tell: Callable = how.get("on_end", Callable())
	how = {}
	cat.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	if cat.stunt.spin.pace <= 0.0: cat.stunt.spin.let_go()       # a launch has given it a new spin already
	if tell.is_valid(): tell.call()


func _floor_below() -> float:
	var p := cat.global_position
	var h := cat.ray(p + Vector3.UP * 0.07, p + Vector3.DOWN * DEEP, World.SOLID | World.L_PROPS)
	return -INF if h.is_empty() else float(h.position.y)


func tick(dt: float) -> void:
	time += dt
	var most: float = how.speed
	var grip: float = how.grip
	var rise: float = how.rise
	if kind == &"free":
		var ahead := cat.view_dir()
		var right := ahead.cross(Vector3.UP).normalized()
		var to := (ahead * cat.stick.y + right * cat.stick.x) * most
		v = v.lerp(to, 1.0 - exp(-dt * (grip if to != Vector3.ZERO else grip * 0.3)))
		if v.length() > most: v = v.lerp(v.limit_length(most), 1.0 - exp(-dt * 3.0))
	else:
		var flat := Vector3(v.x, 0.0, v.z).lerp(cat.wish * most, 1.0 - exp(-dt * grip))
		var low := _base if kind == &"hang" else _floor_below()
		var goal := low + float(how.height) if low > -INF else cat.global_position.y
		var up := clampf((goal - cat.global_position.y) * 7.0, -rise, rise) + 0.045 * sin(time * 2.6)
		v = Vector3(flat.x, lerpf(v.y, up, 1.0 - exp(-dt * 9.0)), flat.z)
	_move(dt)
	if cat.mode != Cat.Mode.FLOAT: return
	_turn(dt)
	cat.stunt.spin.turn_slowly(float(how.roll) * dt)
	cat.velocity = v
	cat.speed = 0.0
	cat.side = 0.0
	cat.turn = 0.0
	cat.air_left = 1.0
	cat.crouch = move_toward(cat.crouch, 0.0, dt * 5.0)


func _move(dt: float) -> void:
	var coming := v
	cat.velocity = v
	cat.move_and_slide()
	v = cat.velocity
	cat.stunt.feel_walls(coming)
	for i in cat.get_slide_collision_count():
		var c := cat.get_slide_collision(i)
		var n := c.get_normal()
		var hard := -coming.dot(n)
		if hard <= 0.0: continue
		cat.ground_move.give_way(c.get_collider(), c.get_position(), n, hard, dt)
		if kind == &"free" and hard > 0.3: v = coming.bounce(n) * 0.55


## The nose goes where the way goes, and the body leans into it. A cat without weight points up and down too.
func _turn(dt: float) -> void:
	var flat := Vector3(v.x, 0.0, v.z)
	var fast := flat.length()
	if fast > 0.25 and (cat.wish != Vector3.ZERO or kind == &"free"): cat.yaw = rotate_toward(cat.yaw, atan2(-v.x, -v.z), minf(fast * 3.0, 4.5) * dt)
	var along := flat.dot(cat.ahead())
	var aside := flat.dot(Vector3(-cat.ahead().z, 0.0, cat.ahead().x))
	var want := Vector2(-along * 0.10, -aside * 0.16)
	if kind == &"free": want.x = clampf(atan2(v.y, maxf(fast, 0.4)), -1.1, 1.1) * 0.35 * smoothstep(0.1, 0.8, v.length())       # the pose does the rest (CatMotionAir)
	elif kind == &"hang": want = Vector2(along * 0.22 + 0.07 * sin(time * 1.9), aside * 0.22 + 0.08 * sin(time * 1.4))          # it hangs behind the string
	_lean = _lean.lerp(want, 1.0 - exp(-dt * 4.0))
	cat.global_basis = Basis(Vector3.UP, cat.yaw) * Basis(Vector3.RIGHT, _lean.x) * Basis(Vector3.BACK, _lean.y)

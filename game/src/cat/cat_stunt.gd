class_name CatStunt
extends RefCounted
## Everything a sensible cat would not do: it is thrown, lets go of all its bones, turns over in the air, and rides on things that move.
##   cat.launch(v, by, spin)          a spring, a toaster or a swinging lamp throws it
##   cat.flop()                       no bones (Cat.Mode.FLOP). The same key or the jump key puts it back on its feet
##   cat.ride(on, at, how)            it sits in or on a thing that moves (Cat.Mode.RIDE) until the jump key, or until the thing calls cat.get_off(v, by)
##
## A thing that can be ridden is any Node3D. All of these are optional:
##   steer(cat, stick, dt)            in every tick, stick: x right, y ahead
##   get_off(cat) -> Vector3          the jump key: the speed that the cat takes along, a jump upwards is added
##   ride_words() -> String           what the screen says for the jump key

const FASTEST := 11.0            ## metres per second. Faster than that a small ball goes through a thin wall
const HOP_OFF := 2.9             ## speed upwards of a cat that jumps off a ride

var cat: Cat
var by: StringName = &""         ## what threw the cat last, until its paws are down again
var on: Node3D                   ## what it rides on
var at := Transform3D.IDENTITY   ## the place of the paws, in the space of on
var how: StringName = &"loaf"    ## the pose while it rides
var spin: CatSpin                ## turning over in the air
var _was := Vector3.INF


func _init(of: Cat) -> void:
	cat = of
	spin = CatSpin.new(of)


## Somebody else moves the cat now: a hand, a teleport.
func stop() -> void:
	on = null
	by = &""
	spin.reset()


## In every tick, before the body moves.
func before(dt: float) -> void:
	spin.tick(dt)


## The paws are about to touch a floor. True: something else happens instead of a landing.
func lands(_fall_speed: float, _height: float, _what: Object) -> bool:
	if rad_to_deg(spin.off()) > CatSpin.CLEAN:
		Bus.trick.emit(&"splat", "Splat", 15, cat.global_position)
	by = &""
	return false


# --- thrown ---

func launch(v: Vector3, who: StringName, turns: Vector2) -> void:
	v = v.limit_length(FASTEST)
	cat.acts.stop()
	cat.climb.let_go()
	on = null
	cat.leap.fall(Vector3(v.x, 0.0, v.z), v.y)
	by = who
	spin.give(turns)
	if cat.camera: cat.camera.kick(clampf(v.length() * 0.03, 0.05, 0.3))
	Bus.cat_launched.emit(who, v)


# --- without bones ---

func flop() -> void: pass


func flop_key() -> void: flop()


## The jump key, before the jump itself asks for it. True: it was used up here.
func takes_jump() -> bool:
	if cat.mode != Cat.Mode.RIDE: return false
	var v := Vector3.ZERO
	if is_instance_valid(on) and on.has_method(&"get_off"): v = on.call(&"get_off", cat)
	get_off(v + Vector3.UP * HOP_OFF, &"")
	return true


func tick(_dt: float) -> void:
	cat.leap.fall(Vector3.ZERO, 0.0)


# --- on something that moves ---

func ride(what: Node3D, place: Transform3D, pose: StringName) -> bool:
	if cat.mode == Cat.Mode.CARRIED or not is_instance_valid(what): return false
	cat.acts.stop()
	cat.climb.let_go()
	cat.jump = {}
	cat.ground_move.halt()
	on = what
	at = place
	how = pose
	_was = Vector3.INF
	cat.mode = Cat.Mode.RIDE
	Bus.cat_did.emit(&"ride", what)
	return true


func get_off(v: Vector3, who: StringName) -> void:
	if cat.mode != Cat.Mode.RIDE: return
	var up := cat.global_position
	cat.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), up)
	if v == Vector3.ZERO:
		on = null
		cat.leap.fall(Vector3.ZERO, 0.0)
	else: launch(v, who, Vector2.ZERO)


func tick_ride(dt: float) -> void:
	if not is_instance_valid(on) or not on.is_inside_tree():
		get_off(Vector3.ZERO, &"")
		return
	if on.has_method(&"steer"): on.call(&"steer", cat, cat.stick, dt)
	if cat.mode != Cat.Mode.RIDE or not is_instance_valid(on): return                  # it threw the cat off
	cat.global_transform = (on.global_transform * at).orthonormalized()
	cat.yaw = cat.global_basis.get_euler().y
	var p := cat.global_position
	cat.velocity = Vector3.ZERO if _was == Vector3.INF else (p - _was) / dt
	_was = p
	cat.speed = 0.0
	cat.side = 0.0
	cat.turn = 0.0
	cat.skid = 0.0
	cat.crouch = move_toward(cat.crouch, 0.0, dt * 5.0)

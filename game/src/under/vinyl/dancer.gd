extends Node
## The cat on a turning record. It ticks after the cat (the part itself ticks before it).
##   who runs against the turn stays where it is and pushes the floor away below itself: that is what makes the record fast. The nearer to the middle, the faster it can get
##   who sits still is carried round and stays on its spot to the millimetre
##   who sits too far out slides, slips over the rim and is thrown along the tangent

const Platter := preload("res://src/under/vinyl/platter.gd")
const PUSH := 1.75                     ## radians per second² of the first record for a cat at full gallop
const FAST_CAT := 7.0
const LEAST := 0.55                    ## metres from the middle. Nearer it is a cat that turns on the spot
const COUNTS := 3.0                    ## metres per second over the floor below which leaving the record is no throw
const UP := Vector2(2.0, 4.9)          ## metres per second upwards at a weak and at a full throw. In the soft air of the place that is 0.9 s and 8 m, long enough to steer

var of: Node
var on: Platter                        ## the record below its paws, or null
var slides := false
var flown := 0.0                       ## metres of the last throw, for the tests
var _spot := Vector3.INF               ## where a sitting cat sits, in the space of the record
var _greased := false                  ## the slick of the cat is ours
var _from := Vector3.INF               ## where it was thrown off
var _off: Platter                      ## and from which record
var _far := 0.0
var _lands := 0                        ## ticks in which a cat that has just come down may still learn that the floor runs away
var _scrape := 0.0


func _init(part: Node) -> void:
	of = part
	name = "Dancer"
	process_physics_priority = 12


## Before the cat moves. Returns the speed that the first record gets from its paws, radians per second.
func before(w: float, dt: float) -> float:
	var cat := World.cat as Cat
	if on == null or cat == null or cat.mode != Cat.Mode.GROUND: return w
	if cat.wish.length() > 0.1 and not cat.ground_move.slides: cat.yaw = wrapf(cat.yaw - on.speed * dt, -PI, PI)          # its paws step against the turn, so it keeps looking where it wants to go
	var out := cat.global_position - on.global_position
	out.y = 0.0
	var r := maxf(out.length(), LEAST)
	var along := cat.ground_move.vel.dot(Vector3(out.z, 0.0, -out.x) / maxf(out.length(), 0.01))
	if absf(along) < 0.4 or slides: return w
	var goal := -along / r / on.gear
	if signf(goal) == signf(w) and absf(w) >= absf(goal): return w          # it only keeps up
	var force := PUSH * clampf(absf(along) / FAST_CAT, 0.0, 1.0)
	return move_toward(w, goal, force * dt)


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if cat == null: return
	var was := on
	_scrape -= dt
	_lands = 4 if cat.mode == Cat.Mode.FALL else _lands - 1
	var crouches: bool = cat.mode == Cat.Mode.LEAP and not cat.jump.is_empty() and float(cat.jump.ready) < 1.0          # before a jump, the paws are still down
	on = of.call(&"below", cat) if cat.mode == Cat.Mode.GROUND or crouches and was else null
	if on: cat.platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING          # the engine would add the whole speed of the floor once more
	elif cat.mode == Cat.Mode.GROUND: cat.platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_ADD_VELOCITY
	if cat.mode == Cat.Mode.GROUND:
		if _from != Vector3.INF: _count_throw(cat)
		if on and _lands > 0: _land(cat)
		if on: _dance(cat, dt)
		elif was and not was.is_over(cat.global_position): _leave(cat, was)
	elif was and cat.mode == Cat.Mode.FALL: _leave(cat, was)
	elif cat.mode == Cat.Mode.FLOP and _from != Vector3.INF and cat.stunt.limp.lies > 0.3: _count_throw(cat)
	if _from != Vector3.INF: _far = maxf(_far, _flat(cat.global_position - _from).length())
	if on == null:
		_spot = Vector3.INF
		_hold_again(cat)


static func _flat(v: Vector3) -> Vector3: return Vector3(v.x, 0.0, v.z)


## Out of the air onto a floor that runs away: its speed over the floor is the difference, and it runs out as on ice.
func _land(cat: Cat) -> void:
	_lands = 0
	var v := cat.ground_move.vel - on.flow(cat.global_position)
	if on.pull(on.from_middle(cat.global_position)) < 5.0: return
	cat.ground_move.vel = v.limit_length(9.0)
	cat.ground_move.free = v.length() > 0.5


func _dance(cat: Cat, dt: float) -> void:
	var out := _flat(cat.global_position - on.global_position)
	var r := maxf(out.length(), 0.01)
	out /= r
	var vel := cat.ground_move.vel
	var real := on.flow(cat.global_position) + vel                    # over the ground of the hall
	var turning := Vector3.UP * on.speed
	# What pulls it outwards. A cat that runs against the turn stands still in the hall, and nothing pulls it
	var outward := -turning.cross(real).dot(out)
	var hard := sqrt(maxf(outward, 0.0) / Platter.RIM) * 60.0 / TAU
	if hard > Platter.FLIES:
		_throw(cat, on, 1.0)
		return
	slides = hard > Platter.HOLDS or slides and hard > Platter.HOLDS * 0.86
	if slides:
		_spot = Vector3.INF
		cat.slick = 0.75
		_greased = true
		cat.ground_move.vel += out * (4.5 + 16.0 * clampf(hard / Platter.HOLDS - 1.0, 0.0, 1.0)) * dt
		cat.skid = 1.0
		if _scrape <= 0.0:
			_scrape = 0.22
			Sfx.play(&"skid_tile", cat.global_position, -4.0, 1.25)
		return
	_hold_again(cat)
	if vel.length() > 0.03:
		_spot = Vector3.INF
		_nudge(cat, turning.cross(real) * dt * dt * 0.5)              # the engine moves it along the tangent, a circle is a little further in
		return
	if _spot == Vector3.INF: _spot = on.global_transform.affine_inverse() * cat.global_position
	var off := _flat(on.global_transform * _spot - cat.global_position)
	if off.length() > 0.3 or not _nudge(cat, off): _spot = Vector3.INF          # something holds it back: an arm, a die


func _nudge(cat: Cat, by: Vector3) -> bool:
	if by.length_squared() < 1e-10: return true
	if by.length() > 0.004 and cat.test_move(cat.global_transform.translated(Vector3.UP * 0.02), by): return false
	cat.global_position += by
	return true


func _hold_again(cat: Cat) -> void:
	slides = false
	if not _greased: return
	_greased = false
	if is_equal_approx(cat.slick, 0.75): cat.slick = 0.0


## A needle has scratched over the record: whoever sits on it jumps up.
func hop(p: Platter) -> void:
	var cat := World.cat as Cat
	if on != p or cat == null or cat.mode != Cat.Mode.GROUND: return
	var v := (p.flow(cat.global_position) + cat.ground_move.vel).limit_length(6.0)
	_hold_again(cat)
	on = null
	if v.length() > COUNTS:          # on a fast one the jump ends beside it, and that is a throw as well
		_from = cat.global_position
		_off = p
		_far = 0.0
	cat.leap.fall(v, 1.9)


## Off the rim, or up with a jump: the turning goes along.
func _leave(cat: Cat, off: Platter) -> void:
	var v := off.flow(cat.global_position)
	if off.is_over(cat.global_position, -0.1):          # a jump, not the rim
		cat.leap.push(v.limit_length(6.0))
		return
	if v.length() > COUNTS and (v + cat.ground_move.vel).length() > COUNTS: _throw(cat, off, clampf(v.length() / 12.0, 0.25, 1.0))
	elif cat.mode == Cat.Mode.FALL: cat.leap.push(v)


func _throw(cat: Cat, off: Platter, hard: float) -> void:
	var out := _flat(cat.global_position - off.global_position).normalized()
	var v := (off.flow(cat.global_position) + out * 1.0).limit_length(Platter.FASTEST)
	_hold_again(cat)
	_from = cat.global_position
	_off = off
	_far = 0.0
	on = null
	Sfx.play(&"whoosh_flip", cat.global_position, 2.0, 0.8)
	World.noise(cat.global_position, 0.3, &"thrown", cat)
	cat.launch(v + Vector3.UP * lerpf(UP.x, UP.y, hard), &"vinyl", Vector2(0.0, -signf(off.speed) * 5.0 * hard))


## The paws are down again, or the sack lies still.
func _count_throw(cat: Cat) -> void:
	if on == _off:          # it has only hopped
		_from = Vector3.INF
		return
	flown = maxf(_far, _flat(cat.global_position - _from).length())
	_from = Vector3.INF
	if flown < 2.0: return
	Bus.trick.emit(&"vinyl_flung", "Off the record, %d m" % roundi(flown), clampi(25 + roundi((flown - 2.0) * 3.5), 25, 60), cat.global_position)


## The cat goes home, or the part is put to sleep.
func stop() -> void:
	if World.cat:
		_hold_again(World.cat as Cat)
		(World.cat as Cat).platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_ADD_VELOCITY
	on = null
	_spot = Vector3.INF
	_from = Vector3.INF
	_lands = 0

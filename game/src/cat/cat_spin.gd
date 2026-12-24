class_name CatSpin
extends RefCounted
## Turning over in the air: the key "stalk" is held, the stick says how. Back = backflip, ahead = front flip, aside = barrel roll, both = corkscrew. Without a stick it is a backflip.
## It is only drawn (CatMotion.root_x turns the bone "root" around the middle of the body), so the way through the air stays exact.
## Everything counts in physics ticks. So a full turn is a full turn at every number of pictures per second.

const PACE := 12.6               ## radians per second: a turn in half a second
const HURRY := 22.0              ## at most, when the floor comes too soon for a calm turn
const START := 420.0             ## radians per second²: at full speed after two ticks
const FLOAT := 0.7               ## a rolled up cat falls this much slower, so an ordinary hop is enough for a turn
const CLEAN := 40.0              ## degrees. With less than that the paws are down
const RIGHT := 0.15              ## seconds until the cat is upright again after the key

const WORDS := {&"flip": ["Backflip", "Double backflip", "Triple backflip"], &"front": ["Front flip", "Double front flip", "Triple front flip"],
	&"roll": ["Barrel roll", "Double barrel roll", "Triple barrel roll"], &"corkscrew": ["Corkscrew", "Double corkscrew", "Triple corkscrew"]}
const POINTS := {&"flip": [40, 60, 90], &"front": [40, 60, 90], &"roll": [35, 55, 80], &"corkscrew": [60, 90, 130]}

var cat: Cat
var q := Quaternion.IDENTITY     ## how the body is turned against the cat, in the space of the cat
var q_was := Quaternion.IDENTITY ## the same one tick ago
var on := false                  ## the player turns the cat now
var kind: StringName = &""       ## flip front roll corkscrew
var axis := Vector3.RIGHT
var pace := 0.0                  ## radians per second now
var turned := 0.0                ## radians of the turn that is not finished yet
var done := 0                    ## full turns in this flight
var total := 0                   ## full turns in this life
var _held := false
var _armed := false              ## the key belongs to the flight, not to a stalk that ended with a pounce
var _right := 0.0


func _init(of: Cat) -> void:
	cat = of


func reset() -> void:
	q = Quaternion.IDENTITY
	q_was = q
	stop()
	done = 0


func stop() -> void:
	on = false
	pace = 0.0
	turned = 0.0
	_right = 0.0


## Is the stick busy with turning the cat?
func steers() -> bool: return on


## Radians away from being upright.
func off() -> float: return 2.0 * acos(clampf(absf(q.w), 0.0, 1.0))


## Radians per second in the world, for a body that goes limp now.
func whirl() -> Vector3: return cat.global_basis.orthonormalized() * (axis * pace) if on or pace > 0.0 else Vector3.ZERO


## Something else turns the cat over: a launch with a spin. x: over the nose (+ = backwards), y: around the long axis.
func give(spin: Vector2) -> void:
	if spin.length() < 0.5: return
	_begin(Vector3(spin.x, 0.0, spin.y).normalized(), &"corkscrew" if absf(spin.x) > 1.0 and absf(spin.y) > 1.0 else (&"roll" if absf(spin.y) > absf(spin.x) else (&"flip" if spin.x > 0.0 else &"front")))
	pace = spin.length()
	on = false


## A floating cat turns round its long axis like a chicken on a spit. by: radians in this tick.
func turn_slowly(by: float) -> void:
	q = (q * Quaternion(Vector3.BACK, by)).normalized()


## Whatever turned the cat has let go: back onto the paws by the shortest way.
func let_go() -> void: _calm()


## In every tick of the cat, before it moves.
func tick(dt: float) -> void:
	q_was = q
	if cat.mode == Cat.Mode.FLOAT: return
	var held := cat.listening() and Input.is_action_pressed(&"stalk")
	var flies := cat.mode == Cat.Mode.FALL or cat.mode == Cat.Mode.LEAP and not cat.jump.is_empty() and float(cat.jump.ready) >= 1.0
	if held and not _held: _armed = true
	if not held: _armed = false
	elif flies and not _held: _armed = true
	elif cat.mode == Cat.Mode.LEAP and cat.leap.kind == &"pounce" and _held: _armed = false
	elif cat.mode == Cat.Mode.GROUND and cat.stalking: _armed = true
	_held = held
	if not flies:
		if cat.mode != Cat.Mode.GROUND or done > 0 or on: _calm()
		done = 0
		_rest(dt, 0.07)
		return
	var catches := cat.mode == Cat.Mode.LEAP and cat.leap.spot != null and cat.leap.spot.kind != &"land" and cat.air_left < 0.17
	if held and _armed and not catches:
		cat.acts.key_is_used()
		_choose()
		on = true
		_right = 0.0
		pace = move_toward(pace, _wanted(), START * dt)
		_turn(pace * dt)
	else:
		if on: _calm()
		if pace > 0.0 and _right <= 0.0 and not catches: _drift(dt)
		else: _rest(dt, RIGHT)


## A turn that somebody has given to the cat ends by itself after whole turns, or before the floor.
func _drift(dt: float) -> void:
	_turn(pace * dt)
	pace *= exp(-0.5 * dt)
	if cat.air_left < 0.2 or pace < 5.0:
		pace = 0.0
		_right = off()


func _calm() -> void:
	on = false
	turned = 0.0
	pace = 0.0
	_right = off()


## By the shortest way back onto the paws, in so many seconds.
func _rest(dt: float, seconds: float) -> void:
	var a := off()
	if a < 0.002:
		q = Quaternion.IDENTITY
		_right = 0.0
		return
	var step := maxf(_right, 0.5) / seconds * dt
	q = q.slerp(Quaternion.IDENTITY, minf(step / a, 1.0)).normalized()


func _choose() -> void:
	var s := cat.stick
	var a := axis
	var k := kind
	if s.length() > 0.35:
		var x := -s.y if absf(s.y) > 0.38 * s.length() else 0.0
		var z := -s.x if absf(s.x) > 0.38 * s.length() else 0.0
		a = Vector3(x, 0.0, z).normalized()
		k = &"corkscrew" if x != 0.0 and z != 0.0 else (&"roll" if z != 0.0 else (&"flip" if x > 0.0 else &"front"))
	elif not on:
		a = Vector3.RIGHT
		k = &"flip"
	if not on or k != kind or a.dot(axis) < 0.7: _begin(a, k)
	else: axis = a


## A new way to turn. Two keys never come down in the same moment, so the first part of a turn is taken along.
func _begin(a: Vector3, k: StringName) -> void:
	turned = turned * maxf(a.dot(axis), 0.0) if turned < 1.0 else 0.0
	axis = a
	kind = k


## Half a second for a turn, faster when it would not be finished before the floor.
func _wanted() -> float:
	var need := (TAU - turned) / maxf(cat.air_left - 0.035, 0.02)
	return clampf(need, PACE, HURRY) if need < HURRY * 1.35 else PACE


func _turn(by: float) -> void:
	q = (q * Quaternion(axis, by)).normalized()
	turned += by
	if turned < TAU - 0.0001: return
	turned -= TAU
	var n := mini(done, 2)
	done += 1
	total += 1
	Bus.trick.emit(&"flip" if kind == &"front" else kind, WORDS[kind][n], POINTS[kind][n], cat.global_position)
	Sfx.play(&"whoosh_flip", cat.global_position, -4.0)

extends Node
## The cat on the weight. It ticks after the cat.
##   the jump key, looking at the weight: a jump that meets it where it will be. Claws hold from 0.6 m away
##   stick ahead and back: the weight slides down (faster) and up (slower)
##   the jump key again: off, with the speed of the swing. Right in the middle of the swing it is by far the most, at the ends nearly nothing
##   four beats of Presto: the claws slip

const Swing := preload("res://src/under/metronome/swing.gd")
const Case := preload("res://src/under/metronome/case.gd")

const HOLD := 0.60                         ## metres around the weight in which the claws find it
const SLIDE := 1.35                        ## metres per second of the weight on its rod
const PRESTO := 2.05                       ## beats a second from which on it counts as Presto
const NERVES := 4                          ## beats of it
const FAR := 9.1                           ## metres per second along the floor in the best moment
const UP := 3.5                            ## and upwards, on top of the jump
const SOFT := 0.60                         ## light bones while it flies through time
const TRAVEL := 14.0                       ## metres from which on it is time travel
const AGAIN := 0.8                         ## seconds before the claws hold once more
const HUG := Vector3(0.0, -0.06, 0.182)    ## where the paws are, in the space of the weight

var swing: Swing
var rider: Cat
var flown := 0.0                           ## metres of the last sling
var rides := 0
var _seat := Seat.new()
var _start := Transform3D.IDENTITY
var _held := 0.0
var _beats := 0
var _fast := 0
var _slips := false
var _said := 0                             ## tricks of this ride that are paid
var _push := 0.0
var _notch := 0
var _left := 9.0
var _coming := 0.0                         ## seconds until the jump meets the weight
var _from := Vector3.INF
var _bones := 0.0
var _view := [Vector3.ZERO, Vector3.ZERO]


class Seat extends Node3D:
	var of: Node
	func steer(_cat: Cat, stick: Vector2, dt: float) -> void: of.call(&"_carry", stick, dt)
	func get_off(cat: Cat) -> Vector3: return of.call(&"_let_go", cat)
	func ride_words() -> String: return "Let go"
	func look_here() -> Vector3: return of.call(&"_calm_place")


func _init(s: Swing) -> void:
	swing = s
	name = "Rider"
	process_physics_priority = 12
	_seat.of = self
	_seat.name = "Seat"
	swing.bob.add_child(_seat)
	swing.ticked.connect(_beat)


static func hug() -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), HUG)          # belly to the brass, nose up


# --- getting on ---

## For CatStunt.catchers: the speed that brings the cat to the weight at the moment when it is there, or ZERO.
func aimed(cat: Cat) -> Vector3:
	if rider != null or not swing.is_visible_in_tree() or World.cam == null or not World.cam.has_method(&"aim_dir"): return Vector3.ZERO
	var feet := cat.global_position
	if feet.distance_to(swing.weight_at()) > 7.0: return Vector3.ZERO
	var eye: Vector3 = World.cam.call(&"aim_from")
	var look: Vector3 = World.cam.call(&"aim_dir")
	var t := 0.24
	while t < 0.95:
		var p := _paws_at(t)
		var v := _way(feet, p, t, cat.leap.pull())
		if v != Vector3.ZERO and (p - eye).angle_to(look) < 0.55 and cat.ray(feet + Vector3.UP * 0.2, p + swing.out() * 0.2).is_empty():
			_coming = t
			return v
		t += 0.03
	return Vector3.ZERO


## A little before its front, where the claws come out.
func _paws_at(later: float) -> Vector3: return swing.weight_at(later) + swing.out() * 0.25 + Vector3.DOWN * 0.15


static func _way(from: Vector3, to: Vector3, t: float, pull: float) -> Vector3:
	var d := to - from
	var v := Vector3(d.x / t, d.y / t + 0.5 * pull * t, d.z / t)
	if Vector2(v.x, v.z).length() > 6.2 or v.y > 8.0 or v.y < 0.8: return Vector3.ZERO
	return v


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if cat == null: return
	_left += dt
	_coming = maxf(_coming - dt, 0.0)
	if rider and (rider.mode != Cat.Mode.RIDE or rider.stunt.on != _seat): _part()          # a hand, a flop key
	if rider: return
	if _from != Vector3.INF: _fly(cat)
	if _left < AGAIN: return
	var c := cat.global_position + cat.global_basis.y * 0.12
	var off := swing.bob.global_transform.affine_inverse() * c
	var half := Case.BOB * 0.5
	var gap := (off.abs() - half).max(Vector3.ZERO)
	if cat.mode == Cat.Mode.FALL:
		if _coming > 0.04: _home_in(cat, dt)
		if gap.length() < HOLD and off.z > -0.1: _grab(cat)
	elif cat.mode in [Cat.Mode.GROUND, Cat.Mode.CLIMB, Cat.Mode.GLIDE, Cat.Mode.FLOP] and gap.length() < 0.16: _sweep(cat)


## The jump was meant for the weight, so a hand on the stick does not spoil it.
func _home_in(cat: Cat, dt: float) -> void:
	var v := _way(cat.global_position, _paws_at(_coming), _coming, cat.leap.pull())
	if v == Vector3.ZERO: return
	var by := (v - cat.velocity).limit_length(40.0 * dt)
	cat.leap.tug(by)


func _grab(cat: Cat) -> void:
	var v := cat.velocity
	_seat.transform = swing.bob.global_transform.affine_inverse() * cat.global_transform.orthonormalized()
	_seat.reset_physics_interpolation()
	if not cat.ride(_seat, Transform3D.IDENTITY, &"slide"): return
	rider = cat
	rides += 1
	_start = _seat.transform
	_held = 0.0
	_beats = 0
	_fast = 0
	_said = 0
	_slips = false
	_push = 0.0
	_from = Vector3.INF
	_notch = roundi(swing.far / Case.NOTCH)
	cat.set_meta(&"taste", Vector2(0.85, 0.20))
	swing.rock(v.z * 0.25)
	_view.fill(_middle())
	Sfx.impact(&"skin", &"metal", 2.6, swing.weight_at(), 0.5)
	Sfx.play(&"claw_fabric", swing.weight_at(), 2.0, 1.3)
	World.noise(swing.weight_at(), 0.3, &"ride", cat)
	Bus.cat_did.emit(&"metronome", swing)


# --- on it ---

## Before the cat follows, in each of its ticks.
func _carry(stick: Vector2, dt: float) -> void:
	_held += dt
	var k := smoothstep(0.0, 0.16, _held)
	_seat.transform = _start.interpolate_with(_grip(), k)
	_push = lerpf(_push, -stick.y if absf(stick.y) > 0.15 else 0.0, 1.0 - exp(-9.0 * dt))
	swing.far = clampf(swing.far + _push * SLIDE * dt, Swing.LEAST, Swing.MOST)
	var n := roundi(swing.far / Case.NOTCH)
	if n != _notch:
		_notch = n
		Sfx.impact(&"metal", &"metal", 0.7, swing.weight_at(), 0.12)
	_view[0] = _view[1]
	_view[1] = (_view[1] as Vector3).lerp(_middle(), 1.0 - exp(-16.0 * dt))
	rider.attention = _lands_at()
	if _slips and absf(sin(swing.phase)) > 0.93 and sin(swing.phase) * cos(swing.phase) > 0.0: _slip()


## From beat to beat of Presto the claws lose a little.
func _grip() -> Transform3D:
	var h := hug()
	if _fast == 0: return h
	h.origin += Vector3(0.02 * sin(_held * 47.0), -0.05, 0.0) * _fast * 0.5
	h.basis = h.basis * Basis(Vector3.UP, 0.10 * _fast * -sin(swing.phase))
	return h


## The camera looks at the machine more than at the cat, so the hall stands still and the cat swings in the picture.
func _middle() -> Vector3:
	var p := swing.weight_at()
	return Vector3(p.x - 0.3, Swing.PLACE.y + 0.8 + swing.far * 0.90, p.z * 0.70)


func _calm_place() -> Vector3: return (_view[0] as Vector3).lerp(_view[1], Engine.get_physics_interpolation_fraction())


## Where it would come down after letting go in the best moment of this swing. Only the eyes of the cat tell it.
func _lands_at() -> Vector3:
	var p := swing.weight_at()
	return Vector3(p.x, 1.2, p.z + (15.0 if cos(swing.phase) >= 0.0 else -15.0))


func _beat(side: int) -> void:
	if rider == null: return
	_beats += 1
	_fast = _fast + 1 if swing.beat() >= PRESTO else 0
	if _beats >= 2 and _said < 1:
		_said = 1
		Bus.trick.emit(&"metronome_ride", "In time", 35, rider.global_position)
	if _fast >= 2 and _said < 2:
		_said = 2
		Bus.trick.emit(&"metronome_ride", "Presto", 60, rider.global_position)
	if _fast > 0: Sfx.play(&"claw_fabric", rider.global_position, -8.0 + 3.0 * _fast, 1.5 + 0.1 * side)
	_slips = _fast >= NERVES


# --- off it ---

## The jump key.
func _let_go(cat: Cat) -> Vector3:
	var c := cos(swing.phase)
	var good := smoothstep(0.35, 0.80, absf(c)) * smoothstep(0.05, 1.2, swing.speed_of_weight().length())
	var side := signf(c) if good > 0.0 else (signf(sin(swing.phase)) if sin(swing.phase) != 0.0 else 1.0)
	var a := 0.0
	if cat.camera: a = (Basis(Vector3.UP, cat.camera.yaw).x * cat.stick.x).x * 0.38 * good          # the stick to the side bends the way a little
	var v := Vector3(sin(a), 0.0, side * cos(a)) * lerpf(2.2, FAR, good) + swing.out() * 0.3 * (1.0 - good) + Vector3.UP * UP * good
	cat.yaw = atan2(-v.x, -v.z)
	_part()
	if good > 0.5:
		_from = cat.global_position
		flown = 0.0
		_bones = cat.light_bones
		cat.light_bones = maxf(SOFT, _bones)
		swing.rock(-side * 1.2)
		Sfx.play(&"whoosh_flip", cat.global_position, 3.0, 0.8)
		World.noise(cat.global_position, 0.3, &"thrown", cat)
	return v


func _slip() -> void:
	var cat := rider
	var side := signf(sin(swing.phase))
	_part()
	cat.get_off()
	cat.flop()
	cat.launch(Vector3(-1.3, 1.4, side * 6.8), &"metronome", Vector2(0.0, -side * 3.0))
	Sfx.play(&"claw_fabric", cat.global_position, 5.0, 0.8)
	World.noise(cat.global_position, 0.35, &"thrown", cat)
	Bus.trick.emit(&"off_beat", "Off beat", 20, cat.global_position)


func _part() -> void:
	var cat := rider
	rider = null
	_left = 0.0
	_fast = 0
	_slips = false
	if cat == null: return
	cat.remove_meta(&"taste")
	cat.attention = null


func _fly(cat: Cat) -> void:
	flown = maxf(flown, Vector2(cat.global_position.x - _from.x, cat.global_position.z - _from.z).length())
	if cat.mode == Cat.Mode.FALL:
		cat.stunt.by = &"metronome"          # so that the paws let the speed run out
		return
	if cat.mode == Cat.Mode.FLOP and not cat.stunt.limp.on_floor: return
	_end_flight(cat)
	if flown >= TRAVEL: Bus.trick.emit(&"metronome_sling", "Time travel", 75, cat.global_position)


func _end_flight(cat: Cat) -> void:
	_from = Vector3.INF
	if is_equal_approx(cat.light_bones, SOFT): cat.light_bones = _bones


## Who stands in its way is pushed off, softly.
func _sweep(cat: Cat) -> void:
	var v := swing.speed_of_weight()
	if v.length() < 0.8: return
	_left = 0.0
	var side := signf(v.z)
	Sfx.impact(&"fur", &"metal", 2.5, swing.weight_at(), 0.6)
	cat.launch(Vector3(-0.9, 2.4, side * 2.3), &"metronome", Vector2.ZERO)


func stop() -> void:
	var cat := World.cat as Cat
	var was := rider
	_part()
	if was: was.get_off()
	if _from != Vector3.INF and cat: _end_flight(cat)
	_coming = 0.0
	_left = 9.0

extends Node3D
## The clockwork: where the rod is now and how fast it swings. It stands on the plinth, everything that one sees hangs on it.
## The angle is amp * sin(phase), so the weight may slide while it swings and nothing jumps. A real one gets faster when its weight slides down: that is pace().
## Angles and speeds count to the south (+z).

signal ticked(side: int)                   ## the rod passes the middle: 1 on its way south, -1 north

const Case := preload("res://src/under/metronome/case.gd")

const PLACE := Vector3(33.2, 3.2, 0.0)
const LEAST := 1.5                         ## metres from the pin to the weight: Presto
const MOST := 4.7                          ## Largo
const HOME := 4.1
const CALM := 0.60                         ## radians to each side, when nobody disturbs it
const WIDEST := 0.78
const SPRING := 420.0                      ## seconds until it has to be wound again

var amp := CALM
var phase := 0.0
var far := HOME                            ## the weight, metres from the pin
var spring := SPRING
var rod := Node3D.new()
var bob := Node3D.new()
var key := Node3D.new()
var _front := Transform3D.IDENTITY


func _init() -> void:
	name = "Metronome"
	position = PLACE
	var f := Case.front()
	_front = Transform3D(f.basis, PLACE + f * Case.PIN)
	rod.name = "Rod"
	bob.name = "Bob"
	key.name = "Key"
	add_child(rod)
	rod.add_child(bob)
	add_child(key)
	key.position = Vector3(0.0, Case.KEY_Y, lerpf(Case.FOOT.y, Case.HEAD.y, (Case.KEY_Y - Case.LOW) / (Case.HIGH - Case.LOW)) - 0.02)
	set_meta(&"blow_box", AABB(PLACE + Vector3(-1.9, 0.6, -3.4), Vector3(1.4, 5.8, 6.8)))
	add_to_group(&"under_blow")
	place()


# --- the law of it ---

## Radians per second of the phase, for a weight this far from the pin.
static func pace(d: float) -> float: return sqrt(13.0 * (14.55 - d) / (1.0 + d * d))


## Beats a second, for a weight this far from the pin.
static func beats(d: float) -> float: return pace(d) / PI


## And the other way: where the weight has to be for so many beats.
static func height_of(beat: float) -> float:
	var a := 0.5
	var b := 6.0
	for i in 24:
		var mid := (a + b) * 0.5
		if beats(mid) > beat: a = mid
		else: b = mid
	return (a + b) * 0.5


func beat() -> float: return beats(far) if amp > 0.05 else 0.0


func angle(later := 0.0) -> float: return amp * sin(phase + pace(far) * later)


## The middle of the weight in the world, now or in some seconds.
func weight_at(later := 0.0) -> Vector3:
	var a := angle(later)
	return _front * (Vector3(sin(a), cos(a), 0.0) * far)


## How fast the weight moves, metres per second in the world.
func speed_of_weight() -> Vector3:
	var a := angle()
	return _front.basis * (Vector3(cos(a), -sin(a), 0.0) * far * amp * pace(far) * cos(phase))


## The way out of its front, to the west.
func out() -> Vector3: return _front.basis.z


# --- what happens to it ---

func tick(dt: float) -> void:
	spring = maxf(spring - dt, 0.0)
	var goal := CALM if spring > 0.0 and amp > 0.05 else 0.0
	amp = move_toward(amp, goal, (0.10 if spring > 0.0 else 0.035) * dt)
	if amp <= 0.05 and goal == 0.0: amp = move_toward(amp, 0.0, 0.05 * dt)
	var before := sin(phase)
	phase = fposmod(phase + pace(far) * dt, TAU)
	var now := sin(phase)
	if amp > 0.05:
		key.rotation.z -= dt * 0.12
		if before < 0.0 and now >= 0.0: ticked.emit(1)
		elif before > 0.0 and now <= 0.0: ticked.emit(-1)
	place()


func place() -> void:
	rod.transform = Transform3D(Case.front().basis * Basis(Vector3.BACK, -angle()), Case.front() * Case.PIN)
	bob.position.y = far


## A blow against the weight, metres per second to the south. One that stood still goes again.
func rock(v: float) -> void:
	spring = maxf(spring, SPRING * 0.5)
	var x := amp * sin(phase)
	var y := amp * cos(phase) + v / (far * pace(far))
	amp = clampf(Vector2(x, y).length(), 0.0, WIDEST)
	phase = fposmod(atan2(x, y), TAU)


## From the sneeze, and from everything that makes wind.
func blown(_from: Vector3, way: Vector3, power: float) -> void:
	var side := way.z if absf(way.z) > 0.35 else (0.35 if cos(phase) >= 0.0 else -0.35)
	rock(side * power * 6.0)
	Sfx.play(&"lamp_creak", weight_at(), -2.0, 0.6)


## The key: a full spring.
func wind() -> void:
	spring = SPRING
	if amp < CALM * 0.5: rock(2.5 if cos(phase) >= 0.0 else -2.5)


func rest() -> void:
	amp = CALM
	far = HOME
	spring = SPRING
	phase = 0.0
	place()

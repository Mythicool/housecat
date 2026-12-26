extends Interact
## Digging in a drift: the dust flies out behind, most of it into the nose.

const Drift := preload("res://src/under/sneeze/drift.gd")

const LONG := 3.2

var _drift: Drift
var _next := 0.0


func _init(drift: Drift = null) -> void:
	super()
	_drift = drift
	verb = &"dig"
	prompt = "Dig"
	rank = 2.4                   ## its middle may be a metre away


func can(cat: Cat) -> bool:
	if not _drift.has(cat.global_position) or cat.global_position.y > 0.75 or _drift.deep_at(cat.global_position + cat.ahead() * 0.25) < 0.05: return false
	spot = Transform3D(Basis(Vector3.UP, cat.yaw), cat.global_position)
	return true


func begin(cat: Cat) -> void:
	super(cat)
	_next = 0.2


func tick(cat: Cat, dt: float) -> bool:
	time += dt
	_next -= dt
	if _next <= 0.0:
		_next = 0.19
		var p := cat.global_position + cat.ahead() * 0.22
		_drift.press(p, 0.08 + 0.02 * time, p.y + 0.01)
		Grains.toss(&"fluff", p + Vector3.UP * 0.06, -cat.ahead() * 1.8 + Vector3.UP * 1.3, 5, 0.6, Color(0.62, 0.58, 0.53))
		Sfx.play(&"step_snow", p, 0.0, 0.7)
	return time < LONG

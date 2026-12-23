class_name CatBench
extends Bench
## Base of the tests that play the cat with keys.
## Windows releases every key of a program when another window comes to the front, and on this PC other tests start all the time. So a key that a test holds is pressed again.

var _down := {}                  ## action -> [strength, tick of the last press]


## Twice as many ticks per second, and every tick still counts as 1/60 s for the game. So nothing changes but the time that the test takes.
func fast(on: bool) -> void:
	Engine.physics_ticks_per_second = 120 if on else 60
	Engine.time_scale = 2.0 if on else 1.0


func hold(action: String, strength := 1.0) -> void:
	_down[action] = [strength, Engine.get_physics_frames()]
	super.hold(action, strength)


func release(action: String) -> void:
	_down.erase(action)
	super.release(action)


func _physics_process(_dt: float) -> void:
	var now := Engine.get_physics_frames()
	for a: String in _down:
		if Input.is_action_pressed(a) or now - int(_down[a][1]) < 8: continue
		_down[a][1] = now
		super.hold(a, _down[a][0])

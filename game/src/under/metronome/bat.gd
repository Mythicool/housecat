extends RefCounted
## Everything loose that flies or stands in the way of the weight is batted, along with the swing. A jar from the scale in the east, for example.

const Swing := preload("res://src/under/metronome/swing.gd")
const Case := preload("res://src/under/metronome/case.gd")
const SLOW := 6.0
const FAST := 9.0
const WAKES := 1.2                         ## metres per second of the weight from which on it is a blow
const AGAIN := 0.5

var hits := 0
var _swing: Swing
var _ask := PhysicsShapeQueryParameters3D.new()
var _box := BoxShape3D.new()
var _just := {}                            ## number of the thing -> seconds until it can be hit again


func _init(s: Swing) -> void:
	_swing = s
	_box.size = Case.BOB + Vector3(0.25, 0.10, 0.12)
	_ask.shape = _box
	_ask.collision_mask = World.L_PROPS


func tick(dt: float) -> void:
	for n: int in _just.keys():
		_just[n] -= dt
		if _just[n] <= 0.0: _just.erase(n)
	var v := _swing.speed_of_weight()
	if v.length() < WAKES: return
	_ask.transform = _swing.bob.global_transform.orthonormalized()
	for h: Dictionary in _swing.get_world_3d().direct_space_state.intersect_shape(_ask, 6):
		var p := h.collider as Prop
		if p == null or p.carried or _just.has(p.get_instance_id()): continue
		_just[p.get_instance_id()] = AGAIN
		_hit(p, v)


func _hit(p: Prop, v: Vector3) -> void:
	hits += 1
	var want := v.normalized() * lerpf(SLOW, FAST, clampf(v.length() / 7.0, 0.0, 1.0)) + Vector3.UP * 0.9
	var at := p.center()
	p.shove(at + Vector3(randf_range(-0.03, 0.03), 0.04, 0.0), (want - p.linear_velocity) * p.mass, &"metronome")
	Sfx.impact(&"metal", p.surf, 4.0, at, 0.7)
	World.noise(at, 0.4, &"hit", _swing)

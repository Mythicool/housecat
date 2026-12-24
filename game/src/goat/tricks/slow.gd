class_name SlowTime
extends Node
## Slow motion for the great moments, and only for them: at most every 25 s, only in the picture and near, short and soft. The one place in the game that touches Engine.time_scale.
## It listens to Bus.moment(weight, pos) and finds three things itself: something worth 15 that breaks while the cat flies, a slip of Robin, a third turn in the air.
## It counts in real time. The scale is 1 again at once when the state is not "playing", and at the end. Never in a test without --slow.

const REST := 25.0
const NEAR := 6.0
const LEAST := 0.3               ## smaller moments are none
const IN := 0.06
const OUT := 0.15
const WORTH := 15

var count := 0
var on := false
var free := false                ## a test: no rest between two
var _from := 0                   ## microseconds
var _long := 0.0
var _low := 1.0
var _last := -1e9                ## seconds


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Bus.moment.connect(moment)
	Bus.prop_broke.connect(func(p: Node, at: Vector3, by_cat: bool) -> void:
		if by_cat and p is Prop and (p as Prop).worth >= WORTH and _flies(): moment(0.7, at))
	Bus.human_slipped.connect(func(_c: StringName, _d: Array, at: Vector3) -> void: moment(0.8, at + Vector3.UP * 0.6))
	Bus.trick.connect(func(id: StringName, _w: String, points: int, at: Vector3) -> void:
		if id in [&"flip", &"roll", &"corkscrew"] and points >= 85: moment(0.9, at))
	Bus.state_changed.connect(func(s: StringName) -> void: if s != &"playing": stop())
	Cfg.changed.connect(func(k: String) -> void: if k == "game/slow_motion" and not Cfg.v(k): stop())


func _exit_tree() -> void: stop()


static func _flies() -> bool:
	var c := World.cat as Cat
	return c != null and c.mode in [Cat.Mode.LEAP, Cat.Mode.FALL, Cat.Mode.FLOP, Cat.Mode.FLOAT]


func moment(weight: float, pos: Vector3) -> void:
	if on or weight < LEAST or World.state != &"playing" or not Cfg.v("game/slow_motion") or World.is_test and not World.args.has("slow"): return
	var now := Time.get_ticks_msec() / 1000.0
	if not free and now - _last < REST: return
	var cam := World.cam
	if cam and (not cam.is_position_in_frustum(pos) or cam.global_position.distance_to(pos) > NEAR or not World.ray(cam.global_position, pos, World.L_WORLD).is_empty()): return
	_last = now
	count += 1
	on = true
	_from = Time.get_ticks_usec()
	_low = lerpf(0.45, 0.30, clampf(weight, 0.0, 1.0))
	_long = lerpf(0.35, 0.70, clampf(weight, 0.0, 1.0))


func _process(_dt: float) -> void:
	if not on: return
	var t := (Time.get_ticks_usec() - _from) / 1e6
	if t >= IN + _long + OUT:
		stop()
		return
	var s := lerpf(1.0, _low, smoothstep(0.0, IN, t)) if t < IN + _long else lerpf(_low, 1.0, smoothstep(0.0, OUT, t - IN - _long))
	Engine.time_scale = s
	AudioServer.playback_speed_scale = lerpf(1.0, s, 0.55)          # everything that sounds gets deeper, not as deep as it would be


func stop() -> void:
	if not on: return
	on = false
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0

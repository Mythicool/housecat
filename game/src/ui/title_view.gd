class_name TitleView
extends Camera3D
## Behind the title: the house at the hour of the real clock, the cat on the window seat, and a camera that moves so slowly that you only notice it later.

## [from, to, looks at, angle, seconds]
const SHOTS := [
	[Vector3(-0.35, 0.72, 3.15), Vector3(-1.05, 0.66, 3.05), Vector3(-1.75, 0.66, 4.80), 46.0, 26.0],
	[Vector3(-2.05, 0.95, 3.75), Vector3(-1.80, 0.72, 3.80), Vector3(-1.45, 0.58, 4.80), 40.0, 22.0],
	[Vector3(-5.6, 0.40, 3.9), Vector3(-4.6, 0.55, 3.9), Vector3(-2.6, 0.85, 0.6), 58.0, 24.0],
]
var _shot := -1
var _time := 0.0
var _long := 0.0


func _init() -> void:
	near = 0.03
	far = 300.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	if World.cam and World.cam.attributes: attributes = World.cam.attributes
	var now := Time.get_time_dict_from_system()
	if World.clock and not World.args.has("hour"):
		World.clock.set_time(now.hour + now.minute / 60.0)
		World.clock.speed = 1.0 / 60.0
		World.clock.running = true
	settle_cat()
	make_current()
	_next()


## The cat sits on the window seat and looks out, until somebody plays with it.
static func settle_cat() -> void:
	var cat := World.cat as Cat
	if cat == null: return
	for n in Plan.nests:
		if (n.words as String).contains("window"):
			cat.teleport((n.at as Transform3D).origin + Vector3.UP * 0.05, PI - 0.5)
	cat.attention = Vector3(-1.9, 1.0, 9.0)
	await cat.get_tree().create_timer(0.4).timeout
	if World.state == &"title": cat.acts.rest = &"sit"


func _next() -> void:
	_shot = (_shot + 1) % SHOTS.size()
	_time = 0.0
	_long = SHOTS[_shot][4]
	_process(0.0)


func _process(dt: float) -> void:
	_time += dt
	if _time > _long:
		_next()
		return
	var s: Array = SHOTS[_shot]
	var u := _time / _long
	fov = s[3]
	look_at_from_position((s[0] as Vector3).lerp(s[1], u), s[2])


## Flies to the camera of the game and goes away.
func leave() -> void:
	set_process(false)
	if World.cat: World.cat.attention = null
	if World.cam == null:
		queue_free()
		return
	var from := global_transform
	var wide := fov
	var t := create_tween()
	t.tween_method(func(u: float) -> void:
		global_transform = from.interpolate_with(World.cam.global_transform, u)
		fov = lerpf(wide, World.cam.fov, u), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		World.cam.make_current()
		queue_free())

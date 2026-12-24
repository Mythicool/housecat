class_name TitleView
extends Camera3D
## Behind the title: the house at the hour of the real clock, the cat on the window seat, and a camera that moves so slowly that you only notice it later.

## [from, to, looks at, angle, seconds]
const SHOTS := [
	[Vector3(-2.38, 0.86, 3.62), Vector3(-2.08, 0.76, 3.48), Vector3(-0.75, 0.74, 4.70), 44.0, 26.0],
	[Vector3(-3.05, 0.58, 2.88), Vector3(-2.72, 0.74, 3.08), Vector3(-0.90, 0.78, 4.30), 46.0, 24.0],
	[Vector3(-2.00, 0.64, 4.22), Vector3(-2.12, 0.72, 4.00), Vector3(-0.62, 0.74, 4.85), 40.0, 24.0],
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
	cat.teleport(Vector3(-0.95, 0.47, 4.70), PI - 0.6)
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
	if World.cat: World.cat.acts.stir()          # or it would lie down after a while
	if _time > _long:
		_next()
		return
	var s: Array = SHOTS[_shot]
	var u := _time / _long
	fov = s[3]
	look_at_from_position((s[0] as Vector3).lerp(s[1], u), s[2])


func leave() -> void:
	if World.cat: World.cat.attention = null
	if World.cam: World.cam.make_current()
	queue_free()

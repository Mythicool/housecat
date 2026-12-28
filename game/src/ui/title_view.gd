class_name TitleView
extends Camera3D
## The Last Inch. Local coordinates on the rug look toward +Z, with +X on screen left.
## Everything on the low table belongs to this camera, never to the save or physics.

const Mug := preload("res://src/ui/title_mug.gd")
const Living := preload("res://src/house/rooms/living.gd")
const Table := preload("res://src/ui/title_table.gd")
const START := 0.091
const EDGE := 0.009
const STEPS := 5
const PUSH_TIME := 0.42
const CATCH_TIME := 0.75

var _set := Node3D.new()
var _table: Node3D
var _mug: Node3D
var _shadow: MeshInstance3D
var _hidden: Array[Node3D] = []
var _motion: CatMotion
var _step := 0
var _phase := 1.0
var _from := START
var inset := START              ## distance from the centre of the foot to the near edge
var _tilt := 0.0
var _lift := 0.0


func _init() -> void:
	near = 0.025
	far = 300.0
	process_priority = -6            # move the cup before the animator reaches for it
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	if World.clock and not World.args.has("hour"):
		World.clock.running = false
		World.clock.set_time(15.38)
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 0.91
	lens.dof_blur_far_transition = 2.2
	lens.dof_blur_amount = 0.075
	lens.exposure_multiplier = 0.46
	attributes = lens
	_set.name = "OnTheRug"
	add_child(_set)
	_set.top_level = true
	_set.transform = Kit.put(-2.17, 0.0, 0.444, 19.0)
	if World.cat: _motion = World.cat.get_node_or_null(^"Motion") as CatMotion
	get_viewport().size_changed.connect(_frame)
	_frame()
	make_current()
	if not World.house: return
	_clear_table()
	_table = Node3D.new()
	_table.name = "LowTable"
	_set.add_child(_table)
	_table.transform = Kit.put(-0.046, 0.110, 0.025, -15.0)
	_shadow = Table.build(_table)
	_mug = Mug.new()
	_table.add_child(_mug)
	_window_light()
	var cat := World.cat as Cat
	if cat:
		cat.teleport(_set.to_global(Vector3(-0.266, LivingRug.TOP + 0.002, 0.235)), _set.rotation.y - 0.832)
		cat.acts.rest = &""
		cat.look(&"title", {"pupil": 0.49})
	_pose()


func _frame() -> void:
	var screen := get_viewport().get_visible_rect().size
	var aspect := screen.x / maxf(screen.y, 1.0)
	var narrow := clampf((16.0 / 9.0 - aspect) / 0.53, 0.0, 1.0)
	var x := -0.012 - 0.018 * narrow
	fov = 50.0 + 10.0 * narrow
	look_at_from_position(_set.to_global(Vector3(x, 0.295, -0.375)), _set.to_global(Vector3(x, 0.204, 0.19)))
	if _motion: _motion.title_gaze = global_position + Vector3(0.02, -0.092, -0.03)


func _window_light() -> void:
	# A soft pool of late sun over the rug and the porcelain, plus a little reflected light.
	var key := SpotLight3D.new()
	_set.add_child(key)
	key.position = Vector3(-0.54, 0.7, 0.96)
	key.look_at(_set.to_global(Vector3(-0.074, 0.16, 0.18)))
	key.light_energy = 8.3
	key.light_size = 0.05
	key.light_color = Color("#ffba69")
	key.spot_range = 2.45
	key.spot_attenuation = 1.12
	key.spot_angle = 37.0
	key.spot_angle_attenuation = 0.62
	key.shadow_enabled = true
	key.shadow_bias = 0.022
	key.shadow_normal_bias = 0.55
	key.shadow_blur = 1.1
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.02, 0.46, -0.15)
	fill.light_color = Color("#ffe0b5")
	fill.light_energy = 0.265
	fill.omni_range = 1.2
	fill.omni_attenuation = 0.65
	_set.add_child(fill)
	if World.light: World.light.keep_lit(&"title", [&"fir"])


## Hide only the regular tabletop and its things. Their bodies and transforms stay put.
func _clear_table() -> void:
	var coffee := World.house.get_node_or_null(^"Living/CoffeeTable") as Node3D
	if not coffee: return
	if coffee.visible: _hidden.append(coffee)
	var local := Living.place(&"coffee").affine_inverse()
	var area := AABB(Vector3(-0.59, 0.13, -0.32), Vector3(1.18, 0.42, 0.64))
	for p in Props.all:
		if p.visible and area.has_point(local * p.global_position): _hidden.append(p)
	# Toys like the salad bowl live directly on the stage, outside the prop registry.
	for body in World.stage.get_children():
		if body is RigidBody3D and not body is Prop and body.visible and area.has_point(local * body.global_position):
			_hidden.append(body)
	for thing in _hidden: thing.hide()


## Only actual changes on the main page count. The sixth move hooks the cup back to safety.
func nudge(_index: int) -> void:
	_from = inset
	_step = (_step + 1) % (STEPS + 1)
	_phase = 0.0


func _process(dt: float) -> void:
	if not _mug: return
	if World.cat: World.cat.acts.stir()
	if _phase >= 1.0: return
	var catching := _step == 0
	_phase = minf(1.0, _phase + dt / (CATCH_TIME if catching else PUSH_TIME))
	var t := _phase
	var goal := lerpf(START, EDGE, float(_step) / STEPS)
	inset = lerpf(_from, goal, smoothstep(0.18, 0.78 if catching else 0.63, t))
	_lift = sin(PI * clampf(t / 0.32, 0.0, 1.0))
	var rock := sin(PI * smoothstep(0.23, 0.95, t))
	_tilt = rock * (-0.044 if catching else lerpf(0.095, 0.16, float(_step) / STEPS))
	_pose()


func _pose() -> void:
	# The paw holds a little more weight on the rim with each tap. Keep the pivot
	# on the part of the foot that still has wood beneath it, even at the last stop.
	var progress := inverse_lerp(START, EDGE, inset)
	var contact := Vector3(0.077 + 0.014 * progress, 0, inset)
	var direction := Basis(Vector3.UP, PI + 0.29 - 0.06 * progress)
	var roll := Basis(Vector3(-0.21, 0, -0.978).normalized(), 0.047 + 0.105 * progress + _tilt)
	var pivot := Vector3(0.0371, 0, -0.008)
	_mug.transform = Transform3D(roll * direction, contact + pivot - roll * pivot)
	_shadow.position = contact + Vector3.UP * 0.00045
	_shadow.set_instance_shader_parameter(&"edge", inset)
	if _motion:
		var pad := Vector3(-Mug.RADIUS * 0.94, Mug.HEIGHT * 0.40, Mug.RADIUS * 0.30)
		pad += Vector3(-0.013, 0.013, 0.008) * _lift
		_motion.title_paw = _table.to_global(_mug.position + roll * pad)


func leave() -> void:
	if World.light: World.light.keep_lit(&"title")
	set_process(false)
	if _motion: _motion.title_paw = null
	if World.cat: World.cat.look(&"title", {})
	for thing in _hidden:
		if is_instance_valid(thing) and not (thing is Prop and thing.is_broken): thing.show()
	if World.cam: World.cam.make_current()
	queue_free()

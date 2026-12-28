extends Node3D
## The big red mushroom. After three stops the lid shuts. A warm place to sit.

const Steel := preload("res://src/depot/steel.gd")

var depot: Node3D
var presses := 0
var shut := false
var _was_on := false
var _was_sitting := false
var _down := 0.0
var _lockout := 0.0
var _restart := 0.0
var _seat: StaticBody3D
var _cap: MeshInstance3D
var _lid: Node3D
var _red: ShaderMaterial
const HINGE := Vector3(0, 0.985, -0.28)
const OPEN := 1.72
var _angle := OPEN


func build() -> void:
	var dark := Steel.paint(Steel.DARK)
	var steel := Steel.bare()
	var yellow := Steel.paint(Steel.YELLOW)
	var k := Kit.new()
	k.cylinder(0.275, 0.031, Vector3.ZERO, dark)
	k.cylinder(0.14, 0.77, Vector3.UP * 0.03, yellow)
	k.cylinder(0.149, 0.11, Vector3.UP * 0.055, Steel.stripes())
	k.cylinder(0.155, 0.055, Vector3.UP * 0.68, steel)
	k.lathe([[0.145, 0.71], [0.29, 0.77], [0.29, 0.90], [0, 0.90]], Vector3.ZERO, yellow, 0.008, 32)
	k.cylinder(0.282, 0.021, Vector3.UP * 0.899, dark)
	# A flat enamel plate needs a backing against the curved housing.
	k.box(Vector3(0.36, 0.124, 0.085), Vector3(0, 0.832, 0.261), dark, 0.009)
	k.box(Vector3(0.346, 0.112, 0.006), Vector3(0, 0.832, 0.303), steel, 0.002)
	for side: float in [-1, 1]:
		Steel.bolt(k, Kit.put(0.161 * side, 0.832, 0.306, 0, 90), 0.011)
		# The fixed hinge leaves are above and behind the travel of the head.
		var x := 0.167 * side
		k.box(Vector3(0.048, 0.073, 0.132), Vector3(x, 0.860, -0.244), dark, 0.006)
		k.box(Vector3(0.039, 0.120, 0.037), Vector3(x, 0.925, -0.28), dark, 0.004)
		k.rod(Vector3(x - 0.024, HINGE.y, HINGE.z), Vector3(x + 0.024, HINGE.y, HINGE.z), 0.027, dark)
		Steel.bolt(k, Kit.put(side * 0.191, HINGE.y, HINGE.z, 0, 0, -90 * side), 0.024)
	k.rod(HINGE + Vector3.LEFT * 0.19, HINGE + Vector3.RIGHT * 0.19, 0.015, steel)
	# A gasket and a machined retaining ring surround the moving plunger.
	k.lathe([[0.161, 0.92], [0.186, 0.92], [0.183, 0.929], [0.161, 0.929]], Vector3.ZERO, steel, 0.001, 40)
	for i in 8:
		var a := (i + 0.5) * TAU / 8
		Steel.bolt(k, Kit.put(0.265 * cos(a), 0.920, 0.265 * sin(a)), 0.014)
	for i in 6:
		var a := TAU * i / 6.0
		Steel.bolt(k, Kit.put(0.23 * cos(a), 0.031, 0.23 * sin(a)), 0.034)
	k.build(self, "SafetyPost")
	Steel.sign(self, "STOP", Kit.put(0, 0.832, 0.307), Vector2(0.30, 0.097), Color.WHITE, Color("ab170f"))
	Kit.solid(self, Vector3(0.28, 0.73, 0.28), Vector3.UP * 0.365, &"metal")
	_seat = Kit.solid(self, Vector3(0.51, 0.26, 0.51), Vector3.UP * 0.87, &"plastic")
	_red = Steel.screen(Color("ff0b03"), 1.5).duplicate()
	k = Kit.new()
	k.cylinder(0.159, 0.09, Vector3.UP * 0.88, steel)
	# Solid cap and lens share an edge. Overlapping cylinders used to cut
	# bright triangles through the paint when viewed across the belt.
	var red := Steel.paint(Color("bf1a0d"), 0.15)
	k.lathe([[0, 0.94], [0.232, 0.94], [0.248, 0.948], [0.248, 0.954], [0.239, 0.954]], Vector3.ZERO, red, 0.002, 64)
	k.lathe([[0.243, 0.954], [0.243, 0.966]], Vector3.ZERO, _red, 0.0, 64)
	k.lathe([[0.239, 0.966], [0.249, 0.966], [0.249, 0.974], [0.241, 0.987], [0.219, 0.996],
			[0.202, 0.996], [0.198, 0.993], [0.193, 0.993], [0.188, 1], [0, 1]], Vector3.ZERO, red, 0.0015, 64)
	_cap = k.build(self, "Mushroom")
	Steel.sign(_cap, "STOP", Kit.put(0, 1.001, 0, 0, -90), Vector2(0.31, 0.108), Color.WHITE, Color.TRANSPARENT)
	_lid = Node3D.new()
	_lid.position = HINGE
	_lid.rotation.x = OPEN
	add_child(_lid)
	k = Kit.new()
	k.slab(Vector3(0.554, 0.029, 0.56), 0.048, Vector3(0, 0, 0.28), yellow)
	for i in 3:
		var x := (i - 1) * 0.095
		k.rod(Vector3(x - 0.044, 0, 0), Vector3(x + 0.044, 0, 0), 0.027, dark)
	for i in [-1, 1]:
		k.box(Vector3(0.05, 0.036, 0.45), Vector3(0.206 * i, 0, 0.28), Steel.stripes())
	k.build(_lid, "Guard")
	Steel.sign(_lid, "STOP", Kit.put(0, 0.018, 0.28, 0, -90), Vector2(0.32, 0.116), Steel.DARK, Color.TRANSPARENT)
	depot.light.fill(&"mushroom", global_position + Vector3.UP * 0.914, Color("ff311c"), 0.31, 1.3)


func wake() -> void:
	var paw := World.cat.get_node_or_null("Paw")
	if paw: paw.connect(&"swatted", _swatted)
	depot.pulse.stopped.connect(_stopped)


func _swatted(what: Node, at: Vector3) -> void:
	if shut: return
	if what == _seat or at.distance_squared_to(global_position + Vector3.UP) < 0.105: press()


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	_lockout -= dt
	_down -= dt
	if _restart > 0.0:
		_restart -= dt
		if _restart <= 0.0: depot.pulse.release(&"motors")
	var on := cat.mode == Cat.Mode.GROUND and cat.floor_body == _seat
	var sits := on and cat.pose in [&"sit", &"loaf", &"sleep", &"lie"]
	if (on and not _was_on and not shut) or (sits and not _was_sitting and shut): press()
	_was_on = on
	_was_sitting = sits
	if presses >= 3 and not on and not shut and _down < 0.0:
		shut = true
		_seat.set_meta(&"warm", true)
	# Latch the head down so the closed guard sits at the walking surface.
	# Swing around the back and over the top, never through the pedestal.
	_cap.position.y = move_toward(_cap.position.y, -0.04 if _down > 0.0 or shut else 0.0, dt * 0.63)
	var to := TAU if shut else OPEN
	if _angle != to:
		_angle = move_toward(_angle, to, 8.5 * dt)
		_lid.rotation.x = _angle


func press() -> void:
	if _lockout > 0.0 or depot.pulse.is_stopped(): return
	presses += 1
	_lockout = 0.6
	_down = 0.48
	# A fast load coasts past its stop. The printers owe it four tickets.
	var labels: Node = depot.part(&"labels")
	var full: bool = depot.pulse.speed >= 2.4 and is_instance_valid(labels) and labels.has_method(&"full_stop")
	depot.pulse.stop()
	if full: labels.full_stop()
	Bus.trick.emit(&"depot_stop", "Full stop!" if full else "STOP", 40, global_position + Vector3.UP)
	Sfx.play(&"depot_stop", global_position)
	Sfx.impact(&"metal", &"metal", 1.8, global_position, 0.32)
	if World.cam: World.cam.kick(0.14)


func _stopped(on: bool) -> void:
	depot.light.dim(0.16 if on else 1.0, 0.24 if on else 0.8)
	_red.set_shader_parameter("power", 4.0 if on else 1.5)
	if on:
		depot.pulse.release(&"motors")
		_restart = 0.0
	else:
		# A brief surge as the starters catch. Leave desk overrides alone.
		var normal: float = depot.pulse.SPEEDS[depot.pulse.step]
		if normal < 2.4 and depot.pulse.goal_speed() == normal:
			depot.pulse.hold(&"motors", 1.2 if normal < 1.2 else 2.4)
			_restart = 2.4
		Sfx.play(&"depot_belt_starts", global_position)
		Sfx.play(&"robot_start", global_position, -2.0, 0.65)


func sleep() -> void:
	var paw := World.cat.get_node_or_null("Paw")
	if paw and paw.is_connected(&"swatted", _swatted): paw.disconnect(&"swatted", _swatted)
	if depot.pulse.stopped.is_connected(_stopped): depot.pulse.stopped.disconnect(_stopped)
	if _seat.has_meta(&"warm"): _seat.remove_meta(&"warm")
	_red.set_shader_parameter("power", 1.5)
	_angle = OPEN
	_lid.rotation.x = OPEN
	_cap.position.y = 0.0
	presses = 0
	_lockout = 0.0
	_restart = 0.0
	_down = 0.0
	_was_on = false
	_was_sitting = false
	shut = false

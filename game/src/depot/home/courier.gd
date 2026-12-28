extends Node3D
## A toy from the orange fleet. Borrow one loose thing, back away with it,
## then roll up and set it down in its own tiny carton.
const Fleet := preload("res://src/depot/movers/looks.gd")
const OWNER := &"depot_courier"
const REACH := 0.186
const RADIUS := 1.35
var cargo: Prop
var dot: MeshInstance3D
var catches := 0
var deliveries := 0
var _body: Prop
var _wheels: Array[MeshInstance3D] = []
var _box: MeshInstance3D
var _target: Prop
var _wrapped: Prop
var _pickup := Transform3D.IDENTITY
var _tray := Transform3D.IDENTITY
var _seat := Vector3.ZERO
var _dock := Vector3.ZERO
var _away := Vector3.ZERO
var _home := Vector3.ZERO
var _turn := 0.0
var _age := 0.0
var _seek := 0.0
var _trip := 0.0
var _unload := 0.0
var _rest := 0.0
var _brake := 0.0
var _packed := false


func setup(body: Prop) -> void:
	_body = body
	# As on the swivel chair, a sideways push can turn it but cannot leave
	# the motor stranded upside-down with the wheels in the air.
	_body.axis_lock_angular_x = true
	_body.axis_lock_angular_z = true
	_build()
	_body.carried_changed.connect(_carried)
	# Away hides loose things before the Depot wakes its parts. Return a
	# borrowed toy first, or it would be left awake in the empty house.
	Bus.spells_end.connect(_end)
	var paw := World.cat.get_node_or_null(^"Paw")
	if paw: paw.connect(&"swatted", _swat)
	activate()


func activate() -> void:
	_home = _body.global_position
	if not _body.carried: _level()
	if not is_instance_valid(cargo): _box.visible = false
	_seek = 0.0
	_rest = 0.0
	_brake = 0.0
	set_physics_process(true)


func stop() -> void:
	_end(&"")
	set_physics_process(false)


func _exit_tree() -> void:
	_release()


func _end(_why: StringName) -> void:
	_target = null
	_release()
	_box.visible = false
	dot.visible = false
	if not _body.carried and not _body.sleeping:
		_body.linear_velocity *= Vector3.UP
		_body.angular_velocity = Vector3.ZERO


func _carried() -> void:
	if _body.carried: _end(&"")
	else:
		_home = _body.global_position
		_level()


func _level() -> void:
	if _body.global_basis.y.y < 0.999:
		_body.global_basis = Basis(Vector3.UP, _body.global_rotation.y)
		_body.reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if World.state != &"playing": return
	var cat := World.cat as Cat
	if _body.carried or not is_visible_in_tree() or not Props.INSIDE.has_point(global_position) or cat.global_position.distance_squared_to(global_position) > 16.0:
		if dot.visible or is_instance_valid(cargo) or _box.visible: _end(&"")
		return
	_age += dt
	_brake -= dt
	_rest -= dt
	_seek -= dt
	# The wheels engage on level ground. Leave a jump, a swat or a fall to physics.
	if absf(_body.linear_velocity.y) > 0.25 or _body.global_basis.y.y < 0.88 or global_position.y > 0.09:
		dot.visible = false
		if is_instance_valid(cargo): _end(&"")
		return
	if is_instance_valid(cargo) and (cargo.claimed_by != OWNER or cargo.is_queued_for_deletion()):
		_end(&"")
		return
	if _brake <= 0.0:
		_aim(cat)
		if _brake <= 0.0: _work(dt)
	if _brake > 0.0:
		_drive(Vector3.ZERO)
		dot.visible = false
	if is_instance_valid(cargo):
		var drop := smoothstep(0.0, 0.24, _unload)
		var lift := Vector3.UP * (0.034 * sin(PI * drop))
		cargo.global_transform = global_transform.translated_local(_seat).interpolate_with(_pickup, drop).translated(lift)
		if _packed:
			_box.global_transform = global_transform.translated_local(Vector3.UP * 0.056).interpolate_with(_tray, drop).translated(lift)
			if not _box.visible:
				_box.visible = true
				_box.reset_physics_interpolation()
	elif _box.visible and (_rest <= 0.0 or not is_instance_valid(_wrapped) or _wrapped.carried or _wrapped.global_position.distance_to(_pickup.origin) > 0.045):
		_box.visible = false
	_turn += _body.linear_velocity.dot(global_basis.z) * dt / 0.0152
	for i in _wheels.size():
		_wheels[i].basis = Basis(Vector3.RIGHT, _turn) * Basis(Vector3.BACK, PI * (0.5 if i < 2 else -0.5))


func _work(dt: float) -> void:
	if is_instance_valid(cargo):
		_trip += dt
		if not _packed and (_trip > 1.05 or global_position.distance_to(_away) < 0.038):
			_packed = true
			Sfx.play(&"crinkle_paper", global_position, -8.0, 1.3)
		if _packed and (_unload > 0.0 or _trip > 3.0 or global_position.distance_to(_dock) < 0.045):
			_drive(Vector3.ZERO)
			_unload += dt
			if _unload >= 0.24: _deliver()
			return
		_drive((_dock if _packed else _away) - global_position)
		return
	if _rest > 0.0:
		_drive(Vector3.ZERO)
		return
	if _seek <= 0.0:
		_seek = 0.65
		_target = _find()
	if is_instance_valid(_target) and _fits(_target):
		var to := _target.center() - global_position
		if to.length() <= REACH and _clear(_target.center()):
			_collect(_target)
			_target = null
		else: _drive(to)
		return
	# A lazy figure of eight keeps the spot moving even with no toys nearby.
	if global_position.distance_to(_home) > 1.2: _home = global_position
	var patrol := _home + Vector3(sin(_age * 0.9), 0, sin(_age * 1.8) * 0.48) * 0.52
	_drive(patrol - global_position)


func _drive(to: Vector3) -> void:
	to.y = 0.0
	var distance := to.length()
	var velocity := Vector3.ZERO
	var turn := 0.0
	if distance > 0.02:
		if _body.sleeping: _body.sleeping = false
		var dir := to / distance
		var angle := (-global_basis.z).signed_angle_to(dir, Vector3.UP)
		turn = clampf(angle * 12.0, -6.5, 6.5)
		if absf(angle) < 0.75: velocity = dir * minf(0.56, distance * 5.0)
	velocity.y = _body.linear_velocity.y
	_body.linear_velocity = velocity
	_body.angular_velocity = Vector3.UP * turn


func _find() -> Prop:
	for p in Props.near(global_position, RADIUS):
		if _fits(p) and _clear(p.center()): return p
	return null


func _fits(p: Prop) -> bool:
	if p == _body or p.has_meta(&"surprise") or p.has_meta(&"depot_gift"): return false
	if not p.can_carry or p.carried or p.is_broken or p.is_queued_for_deletion() or not p.visible: return false
	if p.breaks_at > 0.0 or p.freeze or p.holds != "" or p.mass > 0.09 or p.look.box.get_longest_axis_size() > 0.113: return false
	return p.linear_velocity.length_squared() < 0.09 and absf(p.center().y - global_position.y) < 0.073 and Props.INSIDE.has_point(p.global_position)


func _clear(to: Vector3) -> bool:
	var from := global_position + Vector3.UP * 0.036
	return World.ray(from, to).is_empty()


func _collect(p: Prop) -> void:
	# An overturned ball has its local origin at the top. Find the real floor
	# under the centre before borrowing it, so its carton won't float.
	var mid := p.center()
	var ground := World.ray(mid + Vector3.UP * 0.01, mid + Vector3.DOWN * 0.115)
	if ground.is_empty() or (ground.normal as Vector3).y < 0.95: return
	if not p.claim(OWNER): return
	_pickup = p.global_transform
	_tray = Transform3D(Basis.IDENTITY, ground.position)
	_seat = Vector3.UP * (0.059 + p.look.box.size.y * 0.5) - p.look.box.get_center()
	cargo = p
	p.freeze = true
	p.collision_layer = 0
	p.collision_mask = 0
	p.global_transform = global_transform.translated_local(_seat)
	p.reset_physics_interpolation()
	_dock = global_position
	_away = _dock + ((_dock - _tray.origin) * Vector3(1, 0, 1)).normalized() * 0.38
	_trip = 0.0
	_unload = 0.0
	_packed = false
	_drive(Vector3.ZERO)
	Sfx.play(&"robot_beep", global_position, -9.0, 1.42)


func _release() -> void:
	var p := cargo
	cargo = null
	if not is_instance_valid(p) or not p.is_inside_tree() or p.claimed_by != OWNER: return
	p.global_transform = _pickup
	p.linear_velocity = Vector3.ZERO
	p.angular_velocity = Vector3.ZERO
	p.start_again()
	p.unclaim(OWNER)


func _deliver() -> void:
	_wrapped = cargo
	_release()
	_box.global_transform = _tray
	deliveries += 1
	_rest = 7.0
	Sfx.play(&"robot_chime", _pickup.origin, -8.0, 1.34)


func _aim(cat: Cat) -> void:
	var angle := sin(_age * 3.6) * 0.68 + (0.9 if catches % 2 else -0.9)
	var point := global_position - global_basis.z.rotated(Vector3.UP, angle) * (0.43 + 0.12 * sin(_age * 2.3))
	var floor_hit := World.ray(point + Vector3.UP * 0.09, point - Vector3.UP * 0.09)
	dot.visible = not floor_hit.is_empty() and _clear(point + Vector3.UP * 0.036)
	if not dot.visible: return
	dot.global_position = floor_hit.position + Vector3.UP * 0.004
	if cat.mode == Cat.Mode.GROUND and cat.global_position.distance_to(dot.global_position) < 0.155:
		_catch()


func _swat(what: Node, at: Vector3) -> void:
	if what != _body and dot.visible and at.distance_to(dot.global_position) < 0.19: _catch()


func _catch() -> void:
	if _brake > 0.0: return
	catches += 1
	_brake = 1.35
	dot.visible = false
	Bus.trick.emit(&"depot_dot", "Got it", 15, dot.global_position)
	var purr := Sfx.bank != null and Sfx.bank.takes.has(&"depot_mover_purr")
	Sfx.play(&"depot_mover_purr" if purr else &"robot_chime", dot.global_position, -7.0, 1.25)


func _build() -> void:
	# The same pressings as the big machines at 1:5 scale. House materials
	# are available even when a saved life starts before the Depot is built.
	var skin := Mats.of(&"gloss")
	var metal := Mats.of(&"brushed_metal")
	var rubber := Mats.of(&"rubber", Color("302f30"))
	var frame := Node3D.new()
	add_child(frame)
	frame.scale = Vector3.ONE * 0.2
	var shell := MeshInstance3D.new()
	shell.mesh = Fleet._chassis(skin, metal, rubber, _lamp(Color("ff2416")), _lamp(Color("ffe7a4")))
	frame.add_child(shell)
	var tread := Fleet._tyre(skin, metal, rubber)
	for i in 4:
		var wheel := MeshInstance3D.new()
		wheel.mesh = tread
		wheel.position = Vector3(-0.305 if i < 2 else 0.305, 0.076, 0.25 if i % 2 else -0.25)
		wheel.rotation.z = PI * (0.5 if i < 2 else -0.5)
		frame.add_child(wheel)
		_wheels.append(wheel)
	dot = MeshInstance3D.new()
	dot.name = "Laser"
	dot.mesh = Fleet._plane(Vector2(0.245, 0.245), true)
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dot.visible = false
	add_child(dot)
	dot.top_level = true
	dot.global_basis = Basis.IDENTITY
	var k := Kit.new()
	var card := Mats.of(&"cardboard")
	k.box(Vector3(0.126, 0.003, 0.126), Vector3.UP * 0.0015, card)
	for side: float in [-1, 1]:
		k.box(Vector3(0.126, 0.034, 0.003), Vector3(0, 0.020, 0.0615 * side), card)
		k.box(Vector3(0.003, 0.034, 0.120), Vector3(0.0615 * side, 0.020, 0), card)
		k.box(Vector3(0.126, 0.002, 0.034), Kit.put(0, 0.043, 0.078 * side, 0, -side * 23), card)
	k.box(Vector3(0.061, 0.018, 0.0008), Vector3(0.010, 0.020, 0.063), Mats.of(&"paper"))
	for i in 12:
		k.box(Vector3(0.001 + 0.001 * (i % 3), 0.012, 0.0005), Vector3(-0.014 + i * 0.004, 0.020, 0.0635), rubber)
	_box = k.build(self, "ReturnPost")
	_box.top_level = true
	_box.visible = false


static func _lamp(color: Color) -> Material:
	var glass := StandardMaterial3D.new()
	glass.emission_enabled = true
	glass.emission = color
	glass.emission_energy_multiplier = 2.5
	return glass

extends Node3D
## Pneumatic post. The carriage follows the same rounded bends as the pipe.
## The jump key can leave the pipe early, or fire the cannon at the mouth.

const Depot := preload("res://src/depot/depot.gd")
const Carton := preload("res://src/depot/carton.gd")
const Steel := preload("res://src/depot/steel.gd")
const Works := preload("res://src/depot/tube/works.gd")
const ORDER := 32
const ENTRY := Vector3(2.4, 1.6, 12)
const MUZZLE := Vector3(0, 9, -11)
const AIM := Vector3(-12.5, 0, 2)
const TRIP := 3.72
const BORE := 10.3
const OWNER := &"depot_tube"
const CROSSING := 1.68

var depot: Node3D
var mouth := Transform3D(Basis.looking_at(AIM), Depot.MIDDLE + MUZZLE)
var is_plugged := false
var load_body: Node3D
var path: Curve3D
var _from := Vector3.ZERO
var _clock := 0.0
var _next := 9.0
var _touch := 0.0
var _cool := 0.0
var _flight := 0.0
var _bones := 0.0
var _aim := 0.0
var _stock: Array[Prop] = []
var _flying: Array[Prop] = []
var _stock_i := 0
var _automatic := false
var _active := false
var _player_plug := false
var _shot: Prop
var _target := Vector3.ZERO
var _air_time := 0.0
var _rings: Array[MeshInstance3D] = []


func build(of: Node3D) -> void:
	depot = of
	path = await Works.new().build(depot, ENTRY, MUZZLE)
	# The supports belong to the hall. The carriage itself moves with the mail.
	for i in 3:
		var k := Kit.new()
		var at := Depot.MIDDLE + ENTRY + Vector3.UP * (0.20 + 0.23 * i)
		var amber := Steel.screen(Color("ffae23") if i < 2 else Color("ff4922"), 3.4)
		k.lathe([[0.352, 0], [0.38, 0], [0.38, 0.056], [0.352, 0.056]], at, amber, 0.005, 28)
		var ring := k.build(depot.zone(&"roof"), "Pressure%d" % i, Kit.HERE, false)
		ring.hide()
		_rings.append(ring)
	process_physics_priority = -3


func wake() -> void:
	_cool = 0.0
	_touch = 0.0
	_active = true
	Bus.cat_meowed.connect(_horn)


func _horn(_kind: StringName, p: Vector3) -> void:
	if p.distance_to(Depot.MIDDLE + ENTRY) > 1.9: return
	Sfx.play(&"depot_horn", mouth.origin)
	Sfx.play(&"robot_start", mouth.origin, 4.0, 0.55)
	World.noise(mouth.origin, 1.0, &"meow", self)
	depot.pulse.add(4, &"horn")
	Bus.trick.emit(&"depot_horn", "Announcement", 25, p)
	for m in get_tree().get_nodes_in_group(&"depot_mover"):
		var away: Vector3 = m.global_position - p
		away.y = 0.0
		m.recoil = away.normalized() * 4.0


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if _flight > 0.0:
		_flight -= dt
		if _flight <= 0.0 or cat.mode != Cat.Mode.FALL: _restore_fall()
	_cool -= dt
	for i in range(_flying.size() - 1, -1, -1):
		var p := _flying[i]
		if not is_instance_valid(p) or p.carried or p.sleeping:
			_flying.remove_at(i)
		elif p.global_position.y < 1.28:
			_flying.remove_at(i)
			var pool: Node = depot.part(&"pool")
			if pool and pool.has_method(&"is_in") and pool.has_method(&"splash") and pool.is_in(p.global_position):
				pool.splash(p.global_position, 0.61)
	if is_instance_valid(load_body) and load_body == cat and (cat.mode != Cat.Mode.RIDE or cat.stunt.on != self):
		_clear()
	# A stopped dispatch still ticks the wheel brakes. Keep the plug seated
	# until the whistle has had three running seconds.
	if is_plugged:
		if not is_instance_valid(load_body): _clear()
		else: load_body.brakes = maxf(load_body.brakes, 0.1)
	if depot.pulse.is_stopped() or depot.is_travelling: return
	if is_instance_valid(_shot): _cross(dt)
	_next -= dt
	_touch -= dt
	if _touch <= 0.0 and (_automatic or not is_instance_valid(load_body)):
		_touch = 0.067
		_check_inlet(cat)
	if is_instance_valid(load_body):
		_transport(dt)
	elif _next <= 0.0:
		_next = 9.0
		_post()


func _check_inlet(cat: Cat) -> void:
	var inlet := Depot.MIDDLE + ENTRY
	if _cool <= 0.0 and cat.mode in [Cat.Mode.GROUND, Cat.Mode.FALL, Cat.Mode.LEAP]:
		var d := cat.global_position + Vector3.UP * 0.16 - inlet
		var under := Vector2(d.x, d.z).length() < 0.38 and absf(d.y) < 1.50
		if under or d.length() < (1.5 if depot.tags.has(cat, &"express") else 0.54):
			if swallow(cat): return
	for p in Props.near(inlet, 1.72):
		if p.carried or p.is_broken: continue
		if p.center().distance_to(inlet) <= (1.5 if depot.tags.has(p, &"express") else 0.44):
			if swallow(p): return


func _room_for_mail() -> bool:
	# Keep the number of house Props bounded. A parcel the cat has claimed stays put.
	if _stock.size() < 3: return true
	for i in _stock.size():
		var index := _stock_i
		var old := _stock[index]
		_stock_i = (_stock_i + 1) % _stock.size()
		if is_instance_valid(old):
			if old.carried or old.by_cat() or _flying.has(old) or depot.tags.of(old) != &"": continue
			if old.global_position.distance_to(World.cat.global_position) < 4.0: continue
			old.queue_free()
		_stock.remove_at(index)
		return true
	return false


func _post() -> void:
	if not _room_for_mail(): return
	var p := Carton.loose(Transform3D(Basis.IDENTITY, Depot.MIDDLE + ENTRY - Vector3.UP * 0.25), &"small", {"seed": 7})
	_stock.append(p)
	_automatic = swallow(p)


func swallow(body: Node3D) -> bool:
	if not _active or not is_instance_valid(body) or depot.is_travelling: return false
	if is_instance_valid(load_body) and (not _automatic or load_body == body): return false
	var mover := body.is_in_group(&"depot_mover")
	if body == World.cat:
		if not (body as Cat).ride(self, Transform3D.IDENTITY, &"loaf"): return false
	elif body is Prop:
		if not (body as Prop).claim(OWNER): return false
		body.freeze = true
		body.collision_mask = 0
		body.collision_layer = 0
	elif not mover: return false
	# Only the unattended trip yields. A parcel posted again by the player
	# gets the full ride even if it originally came from our stock.
	if is_instance_valid(load_body): fire(load_body)
	_automatic = false
	if mover:
		is_plugged = true
		# Remember who sent it before removing the ticket. Even a label
		# passed by a bump retains its original sender.
		_player_plug = depot.tags.by_cat(body, &"express")
		body.brakes = 3.0
		depot.pulse.add(10, &"cork")
		Sfx.play(&"depot_whistle", body.global_position)
	load_body = body
	_from = body.global_position
	global_transform = Transform3D(body.global_basis, _from)
	reset_physics_interpolation()
	_clock = 0.0
	_aim = 0.0
	depot.tags.off(body, &"posted", &"express")
	Sfx.play(&"depot_vacuum", _from)
	return true


func _transport(dt: float) -> void:
	_clock += dt
	if is_plugged:
		for i in _rings.size():
			if _rings[i].visible or _clock < 0.45 + i * 0.93: continue
			_rings[i].show()
			Sfx.play(&"robot_beep", _from, -6.0, 0.81 + i * 0.22)
		if _clock >= 3.0:
			load_body.brakes = 0.0
			load_body.recoil = Vector3(0.9, 0, -1).normalized() * 15.5
			Sfx.play(&"depot_pop", load_body.global_position)
			if _player_plug:
				Bus.trick.emit(&"depot_cork", "Does not fit", 70, load_body.global_position)
				_pressure_shot()
			_clear()
		return
	var cat := World.cat as Cat
	var f := clampf((_clock - 0.21) / (TRIP - 0.21), 0.0, 1.0)
	var along := f * path.get_baked_length()
	var p := path.sample_baked(along, true) + Depot.MIDDLE
	var d := path.sample_baked(along + 0.08, true) - path.sample_baked(along - 0.08, true)
	if d.length_squared() < 0.0001: d = AIM
	var up := Vector3.FORWARD if absf(d.normalized().y) > 0.95 else Vector3.UP
	var frame := Basis.looking_at(d, up)
	# A cat can stay level as the lift rises, so the view doesn't roll over.
	if load_body == cat:
		if absf(d.normalized().y) > 0.95: frame = Basis.IDENTITY
		if f > 0.83:
			frame = mouth.basis
			if cat.camera and _clock < TRIP:
				cat.camera.yaw = lerp_angle(cat.camera.yaw, frame.get_euler().y, 1.0 - exp(-11.0 * dt))
				cat.camera.pitch = lerpf(cat.camera.pitch, 0.42, 1.0 - exp(-10.0 * dt))
		if cat.camera and _clock >= TRIP:
			_aim = clampf(angle_difference(mouth.basis.get_euler().y, cat.camera.yaw), -PI / 9.0, PI / 9.0)
	global_position = _from.lerp(p - frame.y * 0.115, smoothstep(0, 0.21, _clock))
	global_basis = global_basis.slerp(frame, 1.0 - exp(-20.0 * dt)).orthonormalized()
	if load_body != cat: load_body.global_transform = global_transform
	if _clock >= TRIP + (1.5 if load_body == cat else 0.0): fire(load_body)


## The mover stays on the floor. The overpressure sends a banded carton over
## the stairs to the far end of the row. The pipe is free for the next rider.
func _pressure_shot() -> void:
	var city: Node = depot.part(&"city")
	if not city or is_instance_valid(_shot) or not _room_for_mail(): return
	_target = city.stacks[0].base + Vector3.UP * 3.02
	_shot = Carton.loose(mouth, &"middle", {"seed": 19, "label": &"fragile", "tint": Color(1.4, 1.14, 0.68)})
	_stock.append(_shot)
	var k := Kit.new()
	k.box(Vector3(0.115, 0.305, 0.355), Vector3.UP * 0.15, Steel.stripes())
	for side: float in [-0.061, 0.061]:
		k.box(Vector3(0.012, 0.306, 0.356), Vector3(side, 0.15, 0), Steel.screen(Color("ffb12a"), 3.0))
	k.build(_shot, "PressureBand")
	_shot.claim(OWNER)
	_shot.freeze = true
	_shot.collision_layer = 0
	_shot.collision_mask = 0
	_air_time = 0.0
	Sfx.play(&"depot_cannon", mouth.origin, 2.0, 0.84)
	depot.stare(_shot, CROSSING)


func _cross(dt: float) -> void:
	_air_time += dt
	var u := minf(_air_time / CROSSING, 1.0)
	var at := mouth.origin.lerp(_target, u) + Vector3.UP * (14.0 * u * (1.0 - u))
	_shot.global_transform = Transform3D(Basis(Vector3.RIGHT, -TAU * u), at)
	if u < 1.0: return
	var city: Node = depot.part(&"city")
	if city: city.knock(0, false, true)
	_shot.unclaim(OWNER)
	_shot.touch(OWNER)
	_shot.linear_velocity = Vector3(-1.4, 1.15, 1.3)
	_shot.angular_velocity = Vector3(2.9, 1.2, 0)
	_shot = null
	Sfx.play(&"thud_paper", at, 3.0, 0.68)


func _launch_cat(cat: Cat) -> Vector3:
	_bones = cat.light_bones
	# Game gravity is 16 m/s². Ease it to 10.4 for a level 12.5 m shot.
	cat.light_bones = 0.64
	_flight = 1.75
	Bus.trick.emit(&"depot_shot", "Posted", 30, mouth.origin)
	Sfx.play(&"depot_cannon", mouth.origin)
	_clear()
	return AIM.normalized().rotated(Vector3.UP, _aim) * BORE


func get_off(cat: Cat) -> Vector3:
	if _clock >= TRIP: return _launch_cat(cat) - Vector3.UP * CatStunt.HOP_OFF
	_clear()
	return cat.wish * 2.5


func fire(body: Node3D) -> void:
	if body == null and _active and not is_instance_valid(load_body) and not depot.is_travelling:
		_post()
		body = load_body
	if not is_instance_valid(body) or not _active or is_plugged: return
	if body != World.cat and not body is Prop: return
	if load_body != body:
		if not swallow(body): return
	if body == World.cat:
		var cat := body as Cat
		cat.global_position = mouth.origin
		cat.get_off(_launch_cat(cat), OWNER)
	else:
		var p := body as Prop
		p.global_transform = mouth
		p.unclaim(OWNER)
		p.touch(OWNER)
		p.linear_velocity = AIM.normalized() * BORE
		if not _flying.has(p): _flying.append(p)
		Sfx.play(&"depot_cannon", mouth.origin)
		_clear()


func _restore_fall() -> void:
	var cat := World.cat as Cat
	if is_equal_approx(cat.light_bones, 0.64): cat.light_bones = _bones
	_flight = 0.0


func _clear() -> void:
	if load_body == World.cat: _cool = 0.7
	if is_plugged:
		for ring in _rings: ring.hide()
	_automatic = false
	load_body = null
	is_plugged = false
	_player_plug = false


func sleep() -> void:
	_active = false
	if Bus.cat_meowed.is_connected(_horn): Bus.cat_meowed.disconnect(_horn)
	if _flight > 0.0: _restore_fall()
	if load_body == World.cat and World.cat.mode == Cat.Mode.RIDE and World.cat.stunt.on == self: World.cat.get_off()
	if is_instance_valid(load_body) and load_body is Prop: (load_body as Prop).unclaim(OWNER)
	if is_instance_valid(_shot): _shot.unclaim(OWNER)
	_shot = null
	_clear()
	for p in _stock:
		if not is_instance_valid(p) or p.carried: continue
		# Unclaim notifies the house shadows via CONNECT_DEFERRED. On a
		# departure during the sort, keep that argument alive for the flush.
		p.hide()
		p.process_mode = Node.PROCESS_MODE_DISABLED
		p.queue_free.call_deferred()
	_stock.clear()
	_flying.clear()
	_stock_i = 0
	_next = 9.0

extends Node3D
## A one-way circuit through all 84 squares. Leave it to follow a dot, then
## pick it up again at the nearest unoccupied square.

const ORDER := 35
const Depot := preload("res://src/depot/depot.gd")
const Motor := preload("res://src/depot/movers/motor.gd")
const Looks := preload("res://src/depot/movers/looks.gd")
const Dispatch := preload("res://src/depot/movers/dispatch.gd")
const Carton := preload("res://src/depot/carton.gd")
const N := 8
const STEP := 1.5
const WALK := 1.2
const RIDE := 2.5
const LINE := 1.24

var all: Array[Motor] = []
var depot: Node3D
var cat: Cat
var driver: Motor
var route: Array[Vector3] = []
var dispatch: Dispatch
var _looks := Looks.new()
var _stare_at: Variant
var _stare_left := 0.0
var _timer := 0.0
var _turn := 0
var _queue: Array[Motor] = []
var _trail: Array[Vector3] = []
var _parcels: Array[Prop] = []
var _occupied := {}
var _awake := false


func build(place: Node3D) -> void:
	depot = place
	cat = World.cat as Cat
	process_physics_priority = -5
	add_to_group(&"depot_look")
	add_to_group(&"depot_tidy")
	# Keep the western column free for the return journey.
	for row in 12:
		for col in 6:
			route.append(Depot.at(6.75 + (1 + col if row % 2 == 0 else 6 - col) * STEP, 0, -8.25 + row * STEP))
	for row in 12: route.append(Depot.at(6.75, 0, 8.25 - row * STEP))
	var grid: Node3D = depot.zone(&"grid")
	for i in N:
		var m := Motor.new()
		m.make(grid, i)
		m.position = route[i * 10]
		all.append(m)
		# One reusable real carton per machine. No spawning on the physics tick.
		var box := Carton.loose(Transform3D(Basis.IDENTITY, route[i * 10]), &"middle", {"seed": 53 + i})
		_parcels.append(box)
		m.take(box)
		await depot.breath()
	await _looks.make(depot, grid, all)
	dispatch = Dispatch.new(self)
	Bus.cute.connect(_cute)
	Bus.cat_did.connect(_did)
	var paw := cat.get_node_or_null("Paw")
	if paw and paw.has_signal(&"swatted"): paw.connect(&"swatted", _swat)


func wake() -> void:
	_awake = true
	_timer = 0.0
	_turn = 0
	for m in all:
		var i := (m.number * 10 + 3) % route.size()
		m.reset(route[i], route[i + 1], i + 1)
		var parcel := _parcels[m.number]
		if is_instance_valid(parcel) and Depot.is_in(parcel.global_position):
			if m.load == null and not parcel.carried: m.take(parcel)
			if m.load:
				m.load.visible = true
				m.load.global_transform = m.global_transform * Motor.SEAT
				m.load.reset_physics_interpolation()
	# The next physics tick updates every instance, including after a
	# render-frame arrival. Never write interpolated meshes in wake().
	_trail.assign([cat.global_position])


func sleep() -> void:
	_awake = false
	dispatch.cancel()
	if driver and cat.mode == Cat.Mode.RIDE and cat.stunt.on == driver: cat.get_off()
	driver = null
	_queue.clear()
	_stare_left = 0.0
	_stare_at = null
	for m in all:
		if m.load: m.unload(Vector3.ZERO)
		m.booked = false


func tidy(_seconds: float) -> void:
	for m in all:
		if m == driver: continue
		m.called = Vector3.INF
		m.love = false
		m.caught = 0
		m.rides = 0.0
	_queue.clear()


func nearest(p: Vector3, free := true) -> Motor:
	var best: Motor
	var least := INF
	for m in all:
		if free and (m == driver or m.booked or m.called != Vector3.INF or m.love or not m.orders.is_empty()): continue
		var gap := m.position.distance_squared_to(p)
		if gap < least:
			best = m
			least = gap
	return best


func call_to(p: Vector3, count: int) -> Array:
	var list: Array[Motor] = []
	for i in mini(count, N):
		var m := nearest(p)
		if m == null: break
		list.append(m)
		m.called = p + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / count) * (1.6 if count > 1 else 0.0)
		m.wait_for = 15.0
	return list


func carry(bearer: Node3D, to: Vector3) -> bool: return dispatch.begin(bearer, to)


func file() -> int: return _queue.size()


func stare(at: Variant, seconds: float) -> void:
	_stare_at = at
	_stare_left = seconds


func _did(verb: StringName, what: Node) -> void:
	if not _awake or depot.is_travelling: return
	if verb == &"sit" and what is Motor and cat.mode == Cat.Mode.GROUND:
		_board(what)
	elif verb == &"rub" and what is Motor:
		_friend(what)
	elif verb == &"groom":
		# The house's cheek-rub module sleeps here. Use the same nearby face as D2.
		var start := cat.global_position + Vector3.UP * 0.14
		var hit := World.ray(start, start + cat.ahead() * 0.39, World.SOLID | World.L_PROPS)
		if hit.get("collider") is Motor: _friend(hit.collider)


func _cute(verb: StringName, p: Vector3, _amount: float) -> void:
	if not _awake or verb != &"rub": return
	var m := nearest(p, false)
	if m and m.position.distance_to(p) < 0.8: _friend(m)


func _swat(what: Node, at: Vector3) -> void:
	if not _awake: return
	if what is Motor:
		_brake(what)
	else:
		for m in all:
			if m.dot.position.distance_to(at) < 0.24: _catch(m)


func _board(m: Motor) -> void:
	if driver or m.booked or m.position.distance_to(cat.global_position) > 0.70: return
	if not cat.ride(m, Motor.SEAT, &"sit"): return
	dispatch.cancel_delivery(m)
	driver = m
	_queue.erase(m)
	m.brakes = 0.0
	if m.load: m.unload(m.basis.x * 2.6 + Vector3.UP * 0.4, &"cat")
	Bus.trick.emit(&"depot_mover", "Passenger", 20, m.position)
	Sfx.play(&"robot_chime", m.position, -5)


func _friend(m: Motor) -> void:
	if m.love or m.booked: return
	m.love = true
	Sfx.play(&"depot_mover_purr", m.position)
	if driver != m: _join(m)


func _join(m: Motor) -> void:
	if _queue.has(m): return
	_queue.append(m)
	Bus.trick.emit(&"depot_file", "Ducklings", 15, m.position)
	Sfx.play(&"robot_chime", m.position, -9, 0.95 + 0.06 * file())


func _brake(m: Motor) -> void:
	if m.brakes > 0.0 or m == driver or m.booked: return
	m.brakes = 1.25
	if m.load:
		m.unload(-m.basis.z * 3.4 + Vector3.UP * 0.55, &"cat")
	Sfx.play(&"robot_bump", m.position, -4)
	depot.pulse.add(2, &"brake")


func _catch(m: Motor) -> void:
	if m.brakes > 0.0 or m == driver or m.booked or _stare_left > 0.0: return
	_brake(m)
	m.caught += 1
	Bus.trick.emit(&"depot_dot", "Got it", 15, m.dot.position)
	if m.caught >= 3: _friend(m)


func _physics_process(dt: float) -> void:
	if not _awake: return
	_timer += dt
	_turn += 1
	_stare_left -= dt
	if driver and (cat.mode != Cat.Mode.RIDE or cat.stunt.on != driver):
		if driver.love: _join(driver)
		driver = null
	var power := absf(depot.pulse.speed) / 0.8
	var p := cat.global_position
	p.y = 0
	if p.distance_to(_trail[0]) > 0.09:
		_trail.push_front(p)
		if _trail.size() > 120: _trail.pop_back()
	_occupied.clear()
	for m in all:
		# A delivery siding is single track. Keep the departure square until
		# the returning courier is fully back on the circuit.
		if m.mood == &"work" or dispatch.on_delivery(m): _occupied[m.index] = m
		if not depot.is_travelling and cat.mode == Cat.Mode.GROUND and cat.floor_body == m:
			if cat.acts.rest == &"sit": _board(m)
			elif cat.global_position.y > 0.23: _brake(m)
	dispatch.tick(dt, _turn)
	for m in all:
		if dispatch.lifted and m == dispatch.cargo: continue
		_choose(m, dt)
		_traffic(m, dt)
		m.roll(dt, power)
		_watch(m)
		if Engine.is_in_physics_frame(): _looks.show(m)
	if dispatch.lifted and dispatch.cargo is Motor:
		var passenger := dispatch.cargo as Motor
		passenger.transform = dispatch.crew[0].transform * Motor.SEAT
		passenger.odometer += dt * 3.6 * power
		_watch(passenger)
		if Engine.is_in_physics_frame(): _looks.show(passenger)
	if _turn == 1 and Engine.is_in_physics_frame(): reset_physics_interpolation()


func _choose(m: Motor, dt: float) -> void:
	if m == driver:
		m.rides += dt
		if m.rides >= 10.0: _friend(m)
		var gaze := cat.view_dir()
		gaze.y = 0
		m.drive(m.position + gaze.normalized() * 1.5, RIDE, &"pilot")
		return
	if dispatch.order(m, dt): return
	if m.called != Vector3.INF:
		m.wait_for -= dt
		if m.wait_for > 0.0:
			m.drive(m.called, 2.4, &"called")
			return
		m.called = Vector3.INF
	if m.love:
		var rank := _queue.find(m)
		if rank >= 0:
			var left := (rank + 1) * LINE
			var follow := _trail[0]
			for j in range(1, _trail.size()):
				left -= _trail[j - 1].distance_to(_trail[j])
				follow = _trail[j]
				if left <= 0: break
			if left > 0.0: follow += cat.basis.z * left
			m.drive(follow, 3.2, &"friend")
			return
	_work(m)


func _work(m: Motor) -> void:
	if m.mood != &"work":
		var best := INF
		for i in route.size():
			if _occupied.has(i): continue
			var d := route[i].distance_squared_to(m.position)
			if d < best:
				m.index = i
				best = d
		if m.position.distance_to(route[m.index]) > 0.02:
			m.drive(route[m.index], 2.0, &"back")
			return
	if m.position.distance_to(route[m.index]) < 0.015:
		var step := 1 if depot.pulse.speed >= 0 else -1
		var next := posmod(m.index + step, route.size())
		if _occupied.has(next) and _occupied[next] != m:
			m.drive(route[m.index], 0, &"work")
			return
		if m.index == 1 and m.load and m.number % 2 == 0:
			if dispatch.deliver(m, Depot.at(9, 0, -10.8)): return
		if m.index == 72 and m.load and m.number % 2 == 1:
			if dispatch.deliver(m, Depot.at(-5.8, 0, 6.85)): return
		if m.index >= 74: _reload(m)
		_occupied.erase(m.index)
		m.index = next
		_occupied[next] = m
	m.drive(route[m.index], WALK * float(m.orders.get("pace", 1.0)), &"work")


## A parcel accepted by the arm has a new owner. Never take it back from
## the rollers, even on a later visit when it is asleep and far from the cat.
func handed_over(m: Motor, box: Prop) -> void:
	if _parcels[m.number] == box: _parcels[m.number] = null


func _reload(m: Motor) -> void:
	var parcel := _parcels[m.number]
	if m.load or not is_instance_valid(parcel) or not parcel.rests(): return
	if not Depot.is_in(parcel.global_position) or parcel.global_position.distance_to(cat.global_position) < 9.0: return
	if depot.tags.of(parcel) == &"": m.take(parcel)


func _watch(m: Motor) -> void:
	var spot := m.position - m.basis.z * 1.5
	var to := cat.global_position - m.position
	if _stare_left > 0.0:
		if _stare_at is Vector3: spot = _stare_at
		elif is_instance_valid(_stare_at): spot = _stare_at.global_position
	elif driver == m:
		spot = m.position + Vector3(cat.view_dir().x, 0, cat.view_dir().z).normalized() * 1.5
		for other in all:
			if other != m and other.position.distance_to(spot) < 0.64: _friend(other)
	elif m.patience > 0.2:
		spot = cat.global_position + cat.ahead() * 0.24
		spot += Vector3(sin(_timer * 45.0), 0, cos(_timer * 37.0)) * 0.038
	elif m.love and to.length() < 3.0:
		spot = cat.global_position + Vector3.FORWARD.rotated(Vector3.UP, _timer * 2.8 + m.number) * 0.68
	elif m.brakes > 0.0:
		spot += m.basis.x * sin(_timer * 13.0) * 0.64
	spot.y = 0.009
	m.dot.position = spot
	if not depot.is_travelling and cat.mode == Cat.Mode.GROUND and m.patience < 0.2:
		if cat.global_position.distance_to(spot) < 0.215: _catch(m)


func _traffic(m: Motor, dt: float) -> void:
	var path := (m.target - m.position).normalized()
	var to := cat.global_position - m.position
	var gap := to.length()
	if m != driver and not m.booked and gap < 0.98 and to.dot(path) > 0.28 and to.y < 0.24:
		var before := m.patience
		m.patience += dt
		if before < 2.0 and int(before * 2) != int(m.patience * 2) and before < 1.5:
			Sfx.play(&"robot_chime", m.position, -8, 1.24 - 0.14 * before)
		if m.patience < 3.0: m.speed = 0
		elif cat.mode == Cat.Mode.GROUND:
			cat.ground_move.start_with(path * 2.4, true)
			m.patience = 0.0
	else:
		m.patience = 0.0
	for other in all:
		if other == m: continue
		# The six drivers must close around their passenger. Docking is
		# intentional contact, so keep both tickets on the seventh mover.
		if m.booked and other.booked: continue
		var d := other.position - m.position
		if d.length_squared() > 1.15 or path.dot(d) < 0.05: continue
		# A courier yields before crossing a moving lane. Otherwise the
		# warning distance alone transfers the ticket without a collision.
		if m.mood == &"express" and other.mood == &"work" and m.recoil.is_zero_approx():
			m.speed = 0.0
			continue
		var impact := (m.velocity - other.velocity).dot(d.normalized())
		if impact > 1.0 and m.brakes <= 0.0 and other.brakes <= 0.0:
			dispatch.bump(m, other, impact)
			if m.love or driver == m:
				other.recoil = d.normalized() * 1.7
				m.brakes = 0.42
				Sfx.play(&"robot_bump", m.position, -7)
		if not m.booked and driver != m and d.length_squared() < 0.97:
			m.speed = 0
			if m.mood == &"work" and other.patience > 0: m.patience = other.patience

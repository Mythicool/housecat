extends RefCounted
## Jobs arrive through the same label rules as the rest of the hall. Only one
## heavy lift can run at a time. Ordinary deliveries use the remaining machines.

const Depot := preload("res://src/depot/depot.gd")
const Motor := preload("res://src/depot/movers/motor.gd")
const CREW := [Vector3.ZERO, Vector3(1.06, 0, 0), Vector3(0, 0, 1.06),
	Vector3(1.06, 0, 1.06), Vector3(0, 0, -1.06), Vector3(1.06, 0, -1.06)]
var fleet: Node
var depot: Node3D
var cat: Cat
var crew: Array[Motor] = []
var cargo: Node3D
var lifted := false
var _goal := Vector3.ZERO
var _offset := Vector3.ZERO
var _heading := Vector3.ZERO
var _aisle: Array[Vector3] = []
var _tag: StringName
var _timer := 0.0
var _cool := 0.0
var _jobs := {}
var _skip := {}
var _danger: Array[Node3D] = []
var _plague := {}
var _protected: Array[Node3D] = []
var _pool: Node
var _marked := false
var _cargo_layer := 0
var _boxed := false
var _delivered_box := false
var _at_van := false


func _init(part: Node) -> void:
	fleet = part
	depot = fleet.depot
	cat = fleet.cat
	_pool = depot.part(&"pool")


func cancel() -> void:
	if not crew.is_empty(): _finish(false)
	_jobs.clear()
	_skip.clear()
	_plague.clear()
	_cool = 0.0
	_delivered_box = false


func on_delivery(m: Motor) -> bool: return _jobs.has(m)


func cancel_delivery(m: Motor) -> void: _jobs.erase(m)


func deliver(m: Motor, to: Vector3) -> bool:
	if _skip.erase(m): return false
	if _jobs.size() >= 2 or m.booked: return false
	var arm: Node = depot.part(&"arm")
	if to.z < 0 and arm and arm.has_method(&"is_busy") and arm.is_busy(): return false
	for job: Dictionary in _jobs.values():
		if job.at == to: return false
	_jobs[m] = {"at": to, "time": 13.0, "path": [m.position], "back": false}
	m.drive(to, 1.6, &"deliver")
	return true


func _delivery(m: Motor, dt: float) -> void:
	var job: Dictionary = _jobs[m]
	var path: Array = job.path
	if not job.back:
		if not depot.pulse.is_stopped(): job.time -= dt
		if m.position.distance_to(path.back()) > 0.32: path.append(m.position)
		if not m.load or job.time <= 0:
			job.back = true
		elif m.position.distance_to(job.at) < 0.18:
			var arm: Node = depot.part(&"arm")
			if job.at.z < 0 and arm and arm.has_method(&"give"):
				# It may have picked up a job since we left the grid. Keep
				# the carton aboard unless the gripper actually accepts it.
				if not arm.has_method(&"is_busy") or not arm.is_busy():
					var box := m.unload(Vector3.ZERO)
					if arm.give(box): fleet.handed_over(m, box)
					else: m.take(box)
			else: m.unload(-m.basis.z * 2.5)
			job.back = true
		else:
			m.drive(job.at, 1.6, &"deliver")
			return
	# Retrace the path that cleared the belt posts on the outward leg. Do
	# not choose a new address while another mover is waiting at the junction.
	while path.size() > 1 and m.position.distance_to(path.back()) < 0.075: path.pop_back()
	if path.size() == 1 and m.position.distance_to(path[0]) < 0.015:
		_jobs.erase(m)
		_skip[m] = true
		m.drive(path[0], 0.0, &"work")
	else:
		m.drive(path.back(), 2.0, &"retracing")


func begin(bearer: Node3D, to: Vector3) -> bool:
	if not crew.is_empty() or not is_instance_valid(bearer): return false
	if not (bearer is Motor or bearer is Cat or bearer is Prop): return false
	if bearer is Prop and bearer.carried or bearer == fleet.driver: return false
	var order: Dictionary = depot.tags.orders(bearer)
	var count := maxi(1, order.get("crew", 1))
	if bearer is Motor: bearer.booked = true
	for i in count:
		var m: Motor = fleet.nearest(bearer.global_position)
		if not m: break
		m.booked = true
		crew.append(m)
	if crew.size() != count:
		for m in crew: m.booked = false
		if bearer is Motor: bearer.booked = false
		crew.clear()
		return false
	for m in crew:
		_jobs.erase(m)
		if m.load: m.unload(m.basis.x * 2.1)
	cargo = bearer
	_tag = &"heavy" if cargo is Motor and count == 6 else depot.tags.of(cargo)
	_goal = to
	_aisle.clear()
	_at_van = false
	_offset = Vector3(0.53, 0, 0) if count > 1 else Vector3.ZERO
	_timer = 0.0
	return true


func _finish(success: bool) -> void:
	var first := crew[0]
	if lifted and cargo == cat and cat.mode == Cat.Mode.RIDE and cat.stunt.on == first:
		cat.get_off(first.velocity)
	if lifted and is_instance_valid(cargo) and cargo is Prop and first.load == cargo:
		first.unload(-first.basis.z * 2.1)
	if is_instance_valid(cargo):
		if _boxed and success: _delivered_box = true
		if cargo is Motor:
			cargo.booked = false
			if lifted:
				cargo.position = first.position + first.basis.x * 1.2
				cargo.collision_layer = _cargo_layer
		if _tag != &"" and _tag != &"return" and not _boxed and (success or lifted):
			# A second address on the seventh mover is its next job.
			depot.tags.off(cargo, &"done", _tag if cargo is Motor else &"")
	_boxed = false
	for m in crew: m.booked = false
	crew.clear()
	cargo = null
	lifted = false
	_cool = 3.5


func tick(dt: float, turn: int) -> void:
	_cool -= dt
	if depot.disguise != &"box":
		_delivered_box = false
		if _boxed: _finish(false)
	if turn % 6 == 1:
		_danger.assign(depot.tags.bearers(&"dangerous"))
		_protected.assign(depot.tags.bearers(&"fragile"))
		if depot.tags.has(cat, &"cat"): _protected.append(cat)
		for m: Motor in fleet.all:
			m.orders = depot.tags.orders(m)
			if _pool and _pool.has_method(&"is_in") and _pool.is_in(m.position): m.slip = 1.2
		if _danger.is_empty():
			_plague.clear()
			_marked = false
		if crew.is_empty() and _cool <= 0 and not depot.is_travelling:
			_next_job()
	if crew.is_empty(): return
	_timer += dt
	if not is_instance_valid(cargo) or depot.is_travelling or _timer > 34.0:
		_finish(false)
		return
	if _tag != &"" and not depot.tags.has(cargo, _tag):
		_finish(false)
		return
	var lead := crew[0]
	if lifted:
		if not _aisle.is_empty() and lead.position.distance_to(_aisle[0]) < 0.18: _aisle.pop_front()
		if cargo == cat and (cat.mode != Cat.Mode.RIDE or cat.stunt.on != lead):
			_finish(false)
		elif lead.position.distance_to(_goal) < 0.35:
			# The doorway and the RETURN trigger are several metres apart.
			var van: Node3D = depot.way_out.box
			if _tag == &"return" and not _at_van and is_instance_valid(van) and van.visible:
				_at_van = true
				_goal = Vector3(van.global_position.x, 0, van.global_position.z - 0.86)
			else:
				_finish(true)
		return
	var centre := cargo.global_position
	centre.y = 0
	if cargo.global_position.y > 0.62: return
	if cargo is Motor and crew.size() == 6:
		# The black printer blocks one side of the bay. Gather all six,
		# then let the nearest docked driver facing the exit lead the lift.
		_heading = centre.direction_to(_goal)
		var front := -1
		for i in crew.size():
			var d := crew[i].position - centre
			if d.length() > 2.3: return
			if d.length() > 1.52: continue
			if front < 0 or d.dot(_heading) > (crew[front].position - centre).dot(_heading): front = i
		if front < 0: return
		lead = crew[front]
		crew[front] = crew[0]
		crew[0] = lead
		# Cross between the two pairs of legs on the sloping belt. Going
		# straight from the printer to the scale runs into the east post.
		if centre.distance_to(Depot.at(6.95, 0, -4)) < 1.2 and _goal.is_equal_approx(Depot.at(3.2, 0, 7.8)):
			_aisle.assign([Depot.at(6.25, 0, -0.35), Depot.at(3.05, 0, -0.35)])
	else:
		if lead.position.distance_to(centre - _offset) > 0.63: return
		for i in range(1, crew.size()):
			if crew[i].position.distance_to(centre + CREW[i] - _offset) > 1.15: return
	if cargo == cat:
		if cat.mode != Cat.Mode.GROUND or not cat.ride(lead, Motor.SEAT, &"sit"): return
	elif cargo is Motor:
		if cargo.load: cargo.unload(cargo.basis.x * 2.1)
		_cargo_layer = cargo.collision_layer
		cargo.collision_layer = 0
	elif cargo is Prop and not lead.take(cargo):
		_finish(false)
		return
	lifted = true
	_timer = 0.0
	if crew.size() == 6: Bus.trick.emit(&"depot_heavy", "State funeral", 60, centre)


func _next_job() -> void:
	for bearer: Node3D in depot.tags.bearers():
		if bearer is Prop and bearer.carried: continue
		if bearer.global_position.y > 0.65: continue
		var order: Dictionary = depot.tags.orders(bearer)
		if order.crew == 6:
			if begin(bearer, Depot.at(3.2, 0, 7.8)): return
		elif bearer is Prop and order.goal == &"tube":
			if begin(bearer, Depot.at(2.4, 0, 12)): return
		elif bearer is Prop and order.goal == &"box":
			if begin(bearer, Depot.at(1.8, 0, 7.5)): return
		elif bearer == cat and order.goal == &"van":
			if begin(cat, Depot.at(-14, 0, 19.4)): return
	if not _delivered_box and depot.disguise == &"box" and cat.mode == Cat.Mode.GROUND and cat.global_position.y < 0.4:
		_boxed = begin(cat, Depot.at(9.0, 0, -10.8))


func order(m: Motor, dt: float) -> bool:
	if m.love or m.called != Vector3.INF or not m.orders.is_empty(): cancel_delivery(m)
	if m.booked:
		var i := crew.find(m)
		if i < 0:
			m.drive(m.position, 0.0, &"heavy")
			return true
		var where := cargo.global_position - _offset
		if lifted and i > 0 and cargo is Motor:
			# Form two files behind the lead so nobody blocks its next step.
			where = crew[0].position + (Vector3.UP.cross(_heading) * (i % 2) - _heading * floori(i * 0.5)) * 1.12
		elif lifted and i == 0: where = _goal if _aisle.is_empty() else _aisle[0]
		elif lifted: where = crew[0].position + CREW[i]
		else: where += CREW[i]
		var pace := 2.4
		if lifted:
			pace = 1.25 if crew.size() == 6 else 3.0
			if i > 0: pace *= 1.6
		m.drive(where, pace, &"van" if _at_van else &"carry")
		return true
	for bearer in _danger:
		if not is_instance_valid(bearer): continue
		var away := m.position - bearer.global_position
		if bearer == m:
			m.drive(m.position - m.basis.z * 1.1 + m.basis.x * 0.6, 3.1, &"panic")
			return true
		if away.length() < 4.0:
			m.drive(m.position + away.normalized() * 2.2, 2.1, &"flee")
			return true
	for bearer in _protected:
		if not is_instance_valid(bearer) or m == bearer: continue
		var away := m.position - bearer.global_position
		if away.length() < 1.65:
			m.drive(m.position + away.normalized(), 0.55, &"careful")
			return true
	if m.orders.get("goal") == &"tube":
		var mouth := Depot.at(2.4, 0, 12)
		var approach := mouth
		# Enter from the grid through the open end of the incline.
		if m.position.x > Depot.MIDDLE.x + 5.65 and m.position.z < 9.12:
			approach = Depot.at(6.85, 0, 9.3)
		elif m.position.x > Depot.MIDDLE.x + 2.85:
			approach = Depot.at(2.4, 0, 9.3)
		m.drive(approach, 1.25 * m.orders.pace, &"express")
		if m.position.distance_to(mouth) < 0.62:
			var tube: Node = depot.part(&"tube")
			if tube and tube.has_method(&"swallow"):
				# Keep the address until the current rider or parcel clears.
				if not tube.swallow(m): return true
				m.velocity = Vector3.ZERO
				m.recoil = Vector3.ZERO
			else:
				m.recoil = m.basis.z * 6.8
				Sfx.play(&"robot_bump", m.position)
			depot.tags.off(m, &"done", &"express")
			m.orders.clear()
		return true
	if m.orders.get("goal") == &"box" and m.load:
		m.unload(m.basis.x * 1.9)
		depot.tags.off(m, &"done", &"cat")
	if _jobs.has(m):
		_delivery(m, dt)
		return true
	return false


func bump(a: Motor, b: Motor, speed: float) -> void:
	var infected: bool = depot.tags.has(a, &"dangerous") or depot.tags.has(b, &"dangerous")
	depot.tags.bump(a, b, speed)
	if not infected: return
	for m: Motor in [a, b]:
		if not depot.tags.has(m, &"dangerous"): depot.tags.put(m, &"dangerous")
		_plague[m] = true
	if not _marked and _plague.size() >= 3:
		_marked = true
		Bus.trick.emit(&"depot_plague", "Everybody out", 50, a.position)

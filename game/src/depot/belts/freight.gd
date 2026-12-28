extends Node3D
## Distant freight is a set of distances on the loop. Within paw range it
## becomes ordinary cardboard with mass, friction, labels and a mouth hook.

const Course := preload("res://src/depot/belts/course.gd")
const Carton := preload("res://src/depot/carton.gd")
const SIZES := [&"middle", &"small", &"flat", &"large"]
const CAP := 16
const STOCK := 20

signal passed(prop: Prop, where: StringName)
signal shoved()

class Parcel:
	var slot: int
	var kind: StringName
	var s: float
	var seed_: int
	var batch: Node3D
	var body: Prop
	var age := 0.0
	var ejected := false
	var loose := false
	var enabled := true
	var redraw := false
	var inertia := 0.0

var course: Course
var depot: Node3D
var all: Array[Parcel] = []
var real := 0
var _time := 0.0
var _turn := 0
var _return := 0.0
var _serial := 0


func build() -> void:
	for kind: StringName in SIZES:
		var batch := Carton.many(self, kind, 8)
		for i in 8:
			var item := Parcel.new()
			item.batch = batch
			item.slot = i
			item.kind = kind
			item.enabled = false
			all.append(item)
		await depot.breath()
	add_to_group(&"depot_tidy")


func wake() -> void:
	for i in STOCK:
		drop(SIZES[(i * 3 + floori(i / 5.0)) % 4], course.length * (i + 0.5) / STOCK)
	_time = 3.4


func drop(kind: StringName, s: float) -> void:
	for item in all:
		if item.kind != kind or item.enabled: continue
		item.enabled = true
		item.loose = false
		item.s = course.on_line(s)
		item.age = 0.0
		item.ejected = false
		item.inertia = 0.0
		_serial += 1
		item.seed_ = (_serial * 17) % 24
		# Entry, exit and the desk can change stock between physics ticks.
		# Paint the final state once, before this carton advances again.
		item.redraw = true
		return


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	var speed: float = depot.pulse.speed
	_time -= dt * absf(speed)
	if speed != 0.0: _return -= dt
	var count := 0
	for item in all:
		if item.redraw:
			if item.enabled: item.batch.set_one(item.slot, course.point(item.s), {"seed": item.seed_})
			else: item.batch.hide_one(item.slot)
			item.batch.multimesh.reset_instance_physics_interpolation(item.slot)
			item.redraw = false
		if not item.enabled: continue
		count += 1
		if is_instance_valid(item.body):
			_body(item, speed, dt, cat)
		elif item.loose:
			_retire(item)
		else:
			_advance(item, speed, dt, cat)
	if count < STOCK + 2 and _time <= 0.0 and speed > 0.1:
		_time = 3.6
		_turn += 1
		drop(SIZES[_turn % SIZES.size()], Course.HATCH + 0.55)


func _advance(item: Parcel, speed: float, dt: float, cat: Cat) -> void:
	var v := speed * course.gear(item.s)
	item.inertia = move_toward(item.inertia, v, 4.5 * dt)
	var next := item.s + item.inertia * dt
	if next < 0.0 and item.s >= 0.0: next += course.length
	if next <= Course.HATCH:
		_retire(item)
		return
	var divert := _on_pad(item.s, next, speed)
	var scan := item.s < -2.0 and next >= -2.0
	item.s = course.on_line(next)
	var at := course.point(item.s)
	var to := cat.global_position - at.origin
	if real < CAP and (divert or (to.length_squared() < 16.0 and to.length_squared() > 0.23)):
		_make(item, at)
		if divert: _eject(item)
	else:
		item.batch.move_one(item.slot, at)
		if scan: passed.emit(null, &"scanner")


func _make(item: Parcel, at: Transform3D) -> void:
	item.batch.hide_one(item.slot)
	item.body = Carton.loose(at.translated_local(Vector3.UP * 0.007), item.kind, {"seed": item.seed_})
	item.body.touch(&"depot_belt")
	item.body.linear_velocity = -at.basis.z * item.inertia
	real += 1
	item.loose = true


func _body(item: Parcel, speed: float, dt: float, cat: Cat) -> void:
	var p := item.body
	if p.carried: return
	var far := p.global_position.distance_squared_to(cat.global_position) > 27.0
	var free: bool = not p.by_cat() and depot.tags.of(p) == &""
	# The first few physics steps of a shove are still above the tread.
	# Do not snap the box back into line just because the cat is far away.
	if item.ejected:
		item.age += dt
		if far and free and item.age >= 12.0: _retire(item)
		return
	var s := course.near(p.global_position)
	var at := course.point(s)
	var local := at.basis.transposed() * (p.global_position - at.origin)
	if absf(local.y) > 0.14 or absf(local.x) > 0.54 or absf(local.z) > 0.25:
		item.age += dt
		if far and free and item.age >= 12.0: _retire(item)
		return
	item.age = 0.0
	if _on_pad(item.s, s, speed):
		_eject(item)
		item.s = s
		return
	item.s = s
	if far and free:
		p.queue_free()
		item.body = null
		item.loose = false
		item.inertia = speed * course.gear(s)
		real -= 1
		item.batch.move_one(item.slot, at)
		return
	if not free: return
	# The sorter banks its load into the turn. A swat interrupts this immediately.
	var goal := -at.basis.z * speed * course.gear(s) - at.basis.x * local.x * 4.0
	if p.sleeping and goal.length_squared() < 0.01: return
	p.sleeping = false
	p.linear_velocity = p.linear_velocity.move_toward(goal, 7.0 * dt)


func _on_pad(before: float, now: float, speed: float) -> bool:
	# A parcel can still be under the paddle when it finishes returning.
	return speed > 0.0 and _return <= 0.0 and now >= course.push_at and now < course.push_at + 0.32 and absf(now - before) < 0.35


func _eject(item: Parcel) -> void:
	_return = Course.PUSH_CYCLE
	item.ejected = true
	item.age = 0.0
	var p := item.body
	# The shoe arrests the 2.5 m/s down-line motion and kicks across the
	# gap. Without that brake a carton slips a metre past the city wall.
	var launch := Vector3(-5.6, 0.55, clampf((7.1 - p.global_position.z) * 3.0, -1.0, 1.0))
	p.shove(p.center(), (launch - p.linear_velocity) * p.mass, &"depot_pusher")
	Sfx.play(&"depot_pusher", p.global_position)
	Sfx.play(&"thud_paper", p.global_position, -5.0, 0.72)
	passed.emit(p, &"city")
	shoved.emit()


func _retire(item: Parcel) -> void:
	if item.loose: real -= 1
	if is_instance_valid(item.body) and not item.body.carried: item.body.queue_free()
	item.body = null
	item.redraw = true
	item.enabled = false
	item.loose = false


func tidy(seconds: float) -> void:
	for item in all:
		if item.age > 0.0: item.age = 12.0 - seconds * float(item.slot + 1) / 8.0


func sleep() -> void:
	for item in all:
		if item.enabled: _retire(item)
	_return = 0.0
	_turn = 0

extends Node3D
## The cat's paws stick to a spot on a moving tread while idle.
## Walking and jumping are the ordinary Cat controller. Only the chute is a ride.

const Course := preload("res://src/depot/belts/course.gd")

var course: Course
var pulse: Node
var place := INF
var loops := 0
var _side := 0.0
var _last := INF
var _travel := 0.0
var _treadmill := 0.0
var _cool := 0.0
var _riding := false


func _ready() -> void:
	process_physics_priority = 12


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	_cool -= dt
	if cat.mode == Cat.Mode.RIDE and cat.stunt.on == self:
		_follow_camera(cat, dt)
		_count(place, cat)
		return
	if _riding: reset()
	if cat.mode != Cat.Mode.GROUND or not is_instance_valid(cat.floor_body) or not cat.floor_body.has_meta(&"tread"):
		place = INF
		_treadmill = 0.0
		if cat.mode == Cat.Mode.GROUND and cat.global_position.y < 0.25: _clear_trip()
		return
	var p := cat.global_position
	var s := course.near(p)
	var at := course.point(s)
	var tangent := -at.basis.z
	var speed: float = pulse.speed * course.gear(s)
	if s >= course.top and s < course.foot and _cool <= 0.0:
		_start(cat, s, at)
		return
	var v := cat.ground_move.vel
	if v.length() > 0.03 or cat.wish.length() > 0.01:
		place = INF
		# The cat's stick sets its pace. Match the belt when walking directly against it.
		var against := -v.dot(tangent) * signf(speed)
		if against > 0.1 and absf(against - absf(speed)) < 0.12 and v.cross(tangent).length() < 0.25:
			_treadmill += dt
			if _treadmill >= 10.0:
				Bus.trick.emit(&"depot_treadmill", "Going nowhere", 25, p)
				_treadmill = 0.0
		else: _treadmill = 0.0
	else:
		_treadmill = 0.0
		_pin(cat, s, at, dt)
	_count(s, cat)


func _pin(cat: Cat, s: float, at: Transform3D, dt: float) -> void:
	var p := cat.global_position
	if place == INF or p.distance_to(course.point(place).origin) > 0.68:
		place = s
		_side = (p - at.origin).dot(at.basis.x)
		return
	var before := course.point(place)
	var step: float = pulse.speed * course.gear(place) * dt
	var next := place + step
	if place >= 0.0 and next < 0.0: next += course.length
	place = course.on_line(next)
	var target := course.point(place)
	# Guide idle paws toward the middle over the metre before a turn.
	# Dropping the offset all at once can exceed the safe step at a corner.
	if not is_zero_approx(_side):
		var ahead := course.point(place + signf(step))
		if before.basis.z.dot(ahead.basis.z) < 0.9:
			_side = move_toward(_side, 0.0, absf(step) * 0.54)
	var goal := target.origin + target.basis.x * _side
	var diff := goal - p
	if diff.length() > 0.19:
		place = INF
		return
	# A label printer, a box or a paw may actually block this spot.
	if diff.length_squared() > 0.00009 and cat.test_move(cat.global_transform.translated(Vector3.UP * 0.045), diff):
		place = INF
		return
	cat.global_position = goal
	if place >= course.top and place < course.foot and _cool <= 0.0:
		_start(cat, place, target)


func _start(cat: Cat, s: float, at: Transform3D) -> void:
	place = s
	_side = clampf((cat.global_position - at.origin).dot(at.basis.x), -0.29, 0.29)
	global_transform = at.translated_local(Vector3(_side, 0.014, 0))
	_riding = cat.ride(self, Transform3D.IDENTITY, &"lie")
	if _riding:
		Sfx.play(&"depot_chute", at.origin)
		Sfx.play(&"skid_tile", at.origin, -4.0, 0.75)
		Bus.trick.emit(&"depot_chute", "Express lane", 20, at.origin)


func steer(cat: Cat, stick: Vector2, dt: float) -> void:
	var v := clampf(pulse.speed * Course.SLIDE, -7.5, 7.5)
	place += v * dt
	_side = move_toward(_side, stick.x * 0.27, 1.2 * dt)
	global_transform = course.point(place).translated_local(Vector3(_side, 0.014, 0))
	if place >= course.foot or place < course.top:
		cat.global_position = global_position
		cat.get_off()
		_riding = false
		_cool = 0.4
		place = INF


func _follow_camera(cat: Cat, dt: float) -> void:
	if not cat.camera: return
	# The turn is faster than normal idle camera tracking. Lead it by about a shoulder length.
	var ahead := course.point(clampf(place + 0.36 * signf(pulse.speed), course.top, course.foot - 0.01))
	var yaw := ahead.basis.get_euler().y
	cat.camera.yaw = lerp_angle(cat.camera.yaw, yaw, 1.0 - exp(-13.0 * dt))


func get_off(_cat: Cat) -> Vector3:
	_cool = 0.7
	_riding = false
	place = INF
	return -global_basis.z * clampf(pulse.speed * Course.SLIDE, -5.0, 5.0)


func _count(s: float, cat: Cat) -> void:
	if _last != INF:
		var d := wrapf(s - _last, -course.length * 0.5, course.length * 0.5)
		if absf(d) < 1.5: _travel += d
		else: _travel = 0.0
		if absf(_travel) >= course.length:
			_travel -= signf(_travel) * course.length
			loops += 1
			Bus.trick.emit(&"depot_loop", "Round trip", 50, cat.global_position)
	_last = s


func _clear_trip() -> void:
	_last = INF
	_travel = 0.0


func reset() -> void:
	var cat := World.cat as Cat
	if cat.mode == Cat.Mode.RIDE and cat.stunt.on == self: cat.get_off()
	_riding = false
	_cool = 0.0
	place = INF
	_treadmill = 0.0
	_clear_trip()

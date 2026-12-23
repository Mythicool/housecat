class_name CatWatch
extends Node
## Watches the cat and the eye while a bot plays: is the eye inside of something, has the cat left the world, does its speed jump, and what do both cost?

var on := false
var home := AABB(Vector3(-20, -0.05, -20), Vector3(40, 3, 40))      ## the cat must stay in here
var _cat: Cat
var _cam: CatCamera
var _tick_cost := PackedFloat32Array()
var _view_cost := PackedFloat32Array()
var _inside: Array[String] = []
var _bad := 0
var _lost: Array[String] = []
var _jumps: Array[String] = []
var _pops := 0
var _where: Array[String] = []
var _was_speed := 0.0
var _was_mode := 0
var _was_far := 0.0
var _probe := PhysicsShapeQueryParameters3D.new()


func _init() -> void:
	_cat = World.cat
	_cam = World.cam
	process_priority = 20                               # after the eye has moved
	var s := SphereShape3D.new()
	s.radius = 0.045                                    # as far as the corners of the near plane
	_probe.shape = s
	_probe.collision_mask = World.SOLID


func _process(_dt: float) -> void:
	if not on: return
	_view_cost.append(_cam.cost_usec)
	_probe.transform.origin = _cam.global_position
	var hit := _cat.space.intersect_shape(_probe, 1)
	if not hit.is_empty():
		_bad += 1
		if _inside.size() < 10: _inside.append("eye %s, cat %s %s, in %s at %s" % [v(_cam.global_position), v(_cat.global_position), _cat.pose, (hit[0].collider as Node).name, v((hit[0].collider as Node3D).global_position)])
	var far := _cam.global_position.distance_to(_cat.get_global_transform_interpolated().origin)
	if absf(far - _was_far) > 0.2:
		_pops += 1
		if _pops < 20: _where.append("%.2f to %.2f, eye %s, cat %s %s, view turns %.1f" % [_was_far, far, v(_cam.global_position), v(_cat.global_position), _cat.pose, _cam._turning])
	_was_far = far


func _physics_process(_dt: float) -> void:
	if not on: return
	_tick_cost.append(_cat.cost_usec)
	var p := _cat.global_position
	if not home.has_point(p) and _lost.size() < 10: _lost.append("%s %s" % [v(p), _cat.pose])
	# the speed on the floor changes smoothly: less than 0.9 metres per second in one tick, except at a wall
	var s := Vector2(_cat.speed, _cat.side).length()
	if _cat.mode == Cat.Mode.GROUND and _was_mode == Cat.Mode.GROUND and absf(s - _was_speed) > 0.9 and _cat.ground_move.touch_age > 0.1 and _jumps.size() < 8:
		_jumps.append("%.2f to %.2f at %s, %s" % [_was_speed, s, v(p), _cat.pose])
	_was_speed = s
	_was_mode = _cat.mode


static func v(p: Vector3) -> String:
	return "(%.2f %.2f %.2f)" % [p.x, p.y, p.z]


static func share(list: PackedFloat32Array, part: float) -> float:
	if list.is_empty(): return 0.0
	var l := list.duplicate()
	l.sort()
	return l[mini(int(l.size() * part), l.size() - 1)]


static func mean(list: PackedFloat32Array) -> float:
	var s := 0.0
	for x in list: s += x
	return s / maxf(list.size(), 1.0)


func report(t: Bench) -> void:
	print("-- all the time, %d pictures, %d ticks" % [_view_cost.size(), _tick_cost.size()])
	t.expect(_lost.is_empty(), "the cat never left the world")
	for s in _lost: print("        ", s)
	t.expect(_cat.rescues == 0, "the cat was never stuck inside of something (%d times)" % _cat.rescues)
	t.expect(_bad == 0, "the eye was never inside of something (%d pictures)" % _bad)
	for s in _inside: print("        ", s)
	t.expect(_jumps.is_empty(), "the speed on the floor has no jumps")
	for s in _jumps: print("        ", s)
	var a := mean(_tick_cost) / 1000.0
	var b := mean(_view_cost) / 1000.0
	print("        the eye came closer in one step (more than 20 cm) %d times" % _pops)
	if World.args.has("pops"):
		for s in _where: print("          ", s)
	print("        cat   mean %.3f ms, 95 of 100 below %.3f, longest %.2f" % [a, share(_tick_cost, 0.95) / 1000.0, share(_tick_cost, 1.0) / 1000.0])
	print("        eye   mean %.3f ms, 95 of 100 below %.3f, longest %.2f" % [b, share(_view_cost, 0.95) / 1000.0, share(_view_cost, 1.0) / 1000.0])
	t.expect(a + b < 1.0, "cat and eye together cost %.2f ms per picture (less than 1)" % (a + b))

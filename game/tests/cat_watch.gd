class_name CatWatch
extends Node
## Watches the cat and the eye while a bot plays: is the eye inside of something, has the cat left the world or gone through something, does its speed jump, and what do both cost?

var on := false
var home := AABB(Vector3(-20, -0.05, -20), Vector3(40, 3, 40))      ## the cat must stay in here
var _cat: Cat
var _cam: CatCamera
var _tick_cost := PackedFloat32Array()
var _view_cost := PackedFloat32Array()
var _inside: Array[String] = []
var _bad := 0
var _lost: Array[String] = []
var _through: Array[String] = []
var _mid := Vector3.INF          ## the middle of the cat one tick ago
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
	# no wall lies between the middle of the cat now and one tick ago. More than 40 cm: somebody put it there
	var mid := p + _cat.global_basis.y * 0.1
	var put := _mid.distance_to(mid) > 0.4
	if not put:
		var h := _cat.ray(_mid, mid)
		if not h.is_empty() and _through.size() < 10: _through.append("%s to %s %s, through %s" % [v(_mid), v(mid), _cat.pose, _name(h.collider)])
	_mid = mid
	# the speed on the floor changes smoothly: less than 0.9 metres per second in one tick, except at a wall
	var s := Vector2(_cat.speed, _cat.side).length()
	if not put and _cat.mode == Cat.Mode.GROUND and _was_mode == Cat.Mode.GROUND and absf(s - _was_speed) > 0.9 and _cat.ground_move.touch_age > 0.1 and _jumps.size() < 8:
		_jumps.append("%.2f to %.2f at %s, %s" % [_was_speed, s, v(p), _cat.pose])
	_was_speed = s
	_was_mode = _cat.mode


## Stands the cat on many random places, takes every jump that the finder calls possible there, and follows its way in steps of 3 cm: does one go through something?
func check_ways(t: Bench, places: int, seed_no: int) -> void:
	var was_on := on
	on = false
	var r := RandomNumberGenerator.new()
	r.seed = seed_no
	var f := _cat.finder
	var stood := 0
	var ways := 0
	var bad: Array[String] = []
	var tries := places * 40
	while stood < places and tries > 0:
		tries -= 1
		var from := Vector3(r.randf_range(home.position.x, home.end.x), r.randf_range(0.15, 2.3), r.randf_range(home.position.z, home.end.z))
		var h := _cat.ray(from, Vector3(from.x, -0.1, from.z))
		if h.is_empty() or h.normal.y < 0.82 or not f._room_at(h.position + Vector3.UP * 0.005): continue
		stood += 1
		_cat.teleport(h.position, r.randf_range(-PI, PI))
		_cam.pitch = r.randf_range(-0.8, 0.6)
		await get_tree().process_frame
		await get_tree().physics_frame
		f.look_now(_cat.global_position)
		for s: CatFinder.Spot in f._list.duplicate():
			if not f._fits(s) or not f._way(s): continue
			ways += 1
			var wall := _wall_in(s)
			if wall != "" and bad.size() < 12: bad.append("%s from %s to %s, rise %.2f: %s" % [s.kind, v(s.arc.from), v(s.now()), s.rise, wall])
	_mid = Vector3.INF
	on = was_on
	t.expect(bad.is_empty() and ways > places, "%d jumps from %d places, none goes through something" % [ways, stood])
	for b in bad: print("        ", b)


## The name of the thing that the middle of the cat would go through on this way, or "".
func _wall_in(s: CatFinder.Spot) -> String:
	var up := Vector3.UP * CatArc.BALL_UP
	var points: Array[Vector3] = []
	var n := maxi(8, ceili(s.arc.time * 240.0))
	for i in n + 1: points.append(s.arc.at(s.arc.time * i / n) + up)
	if s.kind == &"catch":
		points.append(CatLeap.edge_of(s) + s.normal * 0.06 + up)
		points.append(s.now() + up)
	for i in range(1, points.size()):
		var h := _cat.ray(points[i - 1], points[i])
		if not h.is_empty() and not (s.kind == &"cling" and h.collider == s.body): return "%s at %s" % [_name(h.collider), v(h.position)]
	return ""


static func _name(o: Object) -> String:
	var n := o as Node
	return "%s/%s" % [n.get_parent().name, n.name] if n else "?"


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
	t.expect(_through.is_empty(), "the cat never went through something")
	for s in _through: print("        ", s)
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
	if not World.args.has("side"): t.expect(a + b < 1.0,          # side by side with other programs the time says nothing
		 "cat and eye together cost %.2f ms per picture (less than 1)" % (a + b))

class_name CatFinder
extends RefCounted
## Chooses the place where the next jump ends: flat, with room for the cat, and with a free way through the air.
## It does a small part of the work in every physics tick, so the paw mark is always up to date. The jump key uses exactly the place that the mark shows.
##
## How it looks: rays go down along seven directions beside the wish. Every ray goes on below a surface that it has hit, so a chair under a table is seen too.
## Where a new surface begins there is an edge, and just behind the edge the cat could stand. The place under the middle of the view is always tried as well.

const CLEAN := 1.72              ## highest place that the cat reaches with all four paws, above its feet
const CATCH := 2.02              ## up to here the front paws take the edge and the cat pulls itself up
const DOWN := 2.4                ## deepest jump down
const FAR := 2.2
const FAN: Array[float] = [0.0, 0.14, -0.14, 0.31, -0.31, 0.54, -0.54]                   ## radians beside the wish
const STEPS: Array[float] = [0.2, 0.34, 0.5, 0.68, 0.88, 1.1, 1.33, 1.57, 1.81, 2.05]        ## metres from the cat. The gaps are smaller than a shelf is deep
const INSET := 0.13              ## the cat stands this far behind an edge
const CLIMB_REACH := 1.3
const STRAIGHT := 0.22           ## radians beside the middle of the view, on a trampoline


## A place where a jump can end.
class Spot:
	var kind: StringName = &"land"       ## land: four paws on it. catch: the front paws take the edge. cling: claws in a climbable surface
	var at := Vector3.ZERO               ## where the paws stand in the end
	var normal := Vector3.UP             ## of the surface. For catch: away from the wall below the edge
	var yaw := 0.0                       ## where the nose points in the end
	var body: Node3D:                     ## null when it is gone: a search and a jump take many ticks, and things break in the meantime
		get: return body if is_instance_valid(body) else null
	var surf: StringName = &"wood"
	var rise := 0.0                      ## height above the feet of the cat, when it was chosen
	var score := 0.0                     ## smaller is better
	var arc: CatArc
	var _local := Vector3.ZERO

	func hold(b: Variant, p: Vector3) -> void:
		body = b as Node3D if is_instance_valid(b) else null
		at = p
		if body: _local = body.global_transform.affine_inverse() * p
		surf = World.surface(body)

	## The place now, also when the thing has moved in the meantime.
	func now() -> Vector3:
		return body.global_transform * _local if is_instance_valid(body) else at

	func is_floor() -> bool:
		return kind == &"land" and at.y < 0.03


var cat: Cat
var spot: Spot                   ## the chosen place, or null
var _list: Array[Spot] = []
var _part := 0
var _feet := Vector3.ZERO
var _aim := Vector3.FORWARD      ## flat direction of the wish
var _eye := Vector3.ZERO
var _look := Vector3.FORWARD
var _strict := false             ## the cat stands on a trampoline
var _view_far := 0.0             ## flat distance of the point under the middle of the view
var _idle := 0                   ## ticks to wait, because nothing has changed since the last answer
var _q := PhysicsRayQueryParameters3D.new()
var _down := RayCast3D.new()     ## looks down from above. As a node it costs less than half of a query
var _ball := PhysicsShapeQueryParameters3D.new()
var _thin := PhysicsShapeQueryParameters3D.new()
var _core := PhysicsShapeQueryParameters3D.new()


func _init(of: Cat) -> void:
	cat = of
	var s := SphereShape3D.new()
	s.radius = CatArc.BALL
	_ball.shape = s
	_ball.collision_mask = World.SOLID
	var t := SphereShape3D.new()
	t.radius = 0.045
	_thin.shape = t
	_thin.collision_mask = World.SOLID
	var c := SphereShape3D.new()
	c.radius = 0.02
	_core.shape = c
	_core.collision_mask = World.SOLID
	_q.collision_mask = World.SOLID | World.L_PROPS
	_down.enabled = false
	_down.top_level = true
	_down.collision_mask = World.SOLID | World.L_PROPS
	_down.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cat.add_child(_down)


## A small part of the work. Call it once per physics tick while the cat could jump.
func tick() -> void:
	if _part == 0:
		var feet := cat.climb.foothold() if cat.mode == Cat.Mode.CLIMB else cat.global_position
		if _idle > 0:
			_idle -= 1
			if feet.distance_squared_to(_feet) < 0.0001 and _same_wish(0.9999): return
		_begin(feet)
	if _part < FAN.size():
		_sweep(FAN[_part])
		_part += 1
		return
	spot = _best()
	_part = 0
	_idle = 20


func forget() -> void:
	spot = null
	_part = 0
	_idle = 0


## The place for a jump that starts now, from feet. Looks everywhere at once when there is no recent answer.
func choose(feet: Vector3) -> Spot:
	if spot and spot.at.distance_to(spot.now()) < 0.02 and feet.distance_to(_feet) < 0.12 and _same_wish(0.997):
		_feet = feet
		if _way(spot): return spot
	return look_now(feet)


func look_now(feet: Vector3) -> Spot:
	_begin(feet)
	for a in FAN: _sweep(a)
	spot = _best()
	_part = 0
	return spot


## The best place to jump down to over an edge in this direction, or null.
func below(feet: Vector3, dir: Vector3) -> Spot:
	_begin(feet)
	_aim = dir
	_view_far = 0.0
	_list.clear()
	for a in [0.0, 0.31, -0.31]: _sweep(a)
	var low: Array[Spot] = []
	for s in _list:
		if s.rise < -0.1: low.append(s)
	_list = low
	return _best()


## A place that somebody else chose, such as the top of a low box. Null when the cat cannot stand there or cannot get there. narrow: a basin or a basket, in which it curls up anyway.
func on_top(feet: Vector3, p: Vector3, body: Object, dir: Vector3, need_way := true, narrow := false) -> Spot:
	_feet = feet
	var s := Spot.new()
	s.hold(body, p)
	s.rise = p.y - feet.y
	s.yaw = atan2(-dir.x, -dir.z)
	s.normal = -dir
	return s if (_room_at(p) if narrow else _fits(s)) and (not need_way or _way(s)) else null


## The place for a pounce onto a point. The thing that lies there does not matter, only the floor below it.
func on_floor(feet: Vector3, p: Vector3) -> Spot:
	var h := cat.ray(p + Vector3.UP * 0.12, p + Vector3.DOWN * 0.7)
	if h.is_empty() or h.normal.y < 0.82: return null
	var dir := Vector3(p.x - feet.x, 0.0, p.z - feet.z)
	return on_top(feet, h.position, h.collider, dir.normalized() if dir.length() > 0.05 else cat.ahead(), false)


## Looks for the way to a chosen place again, from where the cat stands now. flat: a pounce instead of a jump.
func way_from(s: Spot, feet: Vector3, flat := false) -> bool:
	_feet = feet
	return _way(s, flat)


## but: bodies that may be touched.
func is_blocked(p: Vector3, but: Array[RID] = []) -> bool:
	_thin.transform.origin = p + Vector3.UP * CatArc.BALL_UP
	_thin.exclude = but
	return not cat.space.intersect_shape(_thin, 1).is_empty()


## What stands there, after is_blocked() was true: {collider_id, normal, point ..}, or {}.
func blocker() -> Dictionary: return cat.space.get_rest_info(_thin)


## Is something solid in the middle of the body? For the pull over an edge, where the cat is close to everything.
func is_run_through(middle: Vector3, but: Array[RID]) -> bool:
	_core.transform.origin = middle
	_core.exclude = but
	return not cat.space.intersect_shape(_core, 1).is_empty()


## Does the player still want what the last search began with? limit: cosine of the angle that may be between.
func _same_wish(limit: float) -> bool:
	var aim := _aim
	var look := _look
	var eye := _eye
	_read_wish()
	var same := aim.dot(_aim) > limit and look.dot(_look) > limit
	_aim = aim                       # the comparison must stay with the last search, else a slow turn is never noticed
	_look = look
	_eye = eye
	return same


func _read_wish() -> void:
	_look = cat.view_dir()
	_eye = cat.view_from()
	var flat := Vector3(_look.x, 0.0, _look.z)
	if cat.wish.length() > 0.3: flat = cat.wish
	if flat.length() < 0.01: flat = -cat.global_basis.z
	_aim = flat.normalized()


func _begin(feet: Vector3) -> void:
	_feet = feet
	_read_wish()
	_list.clear()
	_strict = cat.mode == Cat.Mode.GROUND and CatBounce.of(cat.floor_body) >= CatBounce.FUN
	_under_view()
	_climbable()


# --- where could it be ---

## Follows one direction and notes every place where a new surface begins.
func _sweep(beside: float) -> void:
	var dir := _aim.rotated(Vector3.UP, beside)
	var before: Array[float] = [_feet.y]
	var was := 0.0
	for d in STEPS:
		var now: Array[float] = []
		var top := _feet.y + CATCH + 0.04
		var end := maxf(_feet.y - DOWN, -0.05)
		var x := _feet.x + dir.x * d
		var z := _feet.z + dir.z * d
		for layer in 4:
			if not _look_down(x, z, top, end): break
			var y := _down.get_collision_point().y
			if _down.get_collision_normal().y > 0.82:
				now.append(y)
				if not _known(before, y): _edge(_down.get_collider(), y, dir, was, d)
			top = y - Cat.FLAT                      # nearer below this surface there is no room for a cat
			if y < 0.02 or top <= end: break
		before = now
		was = d


func _known(heights: Array[float], y: float) -> bool:
	for h in heights:
		if absf(h - y) < 0.045: return true
	return false


func _look_down(x: float, z: float, top: float, end: float) -> bool:
	_down.global_position = Vector3(x, top, z)
	_down.target_position = Vector3(0.0, end - top, 0.0)
	_down.force_raycast_update()
	return _down.is_colliding()


## A surface at this height begins between lo and hi. Finds the edge and notes the place behind it.
func _edge(body: Object, y: float, dir: Vector3, lo: float, hi: float) -> void:
	var rise := y - _feet.y
	if hi - lo > 0.02 and lo > 0.0:
		for i in 4:
			var mid := (lo + hi) * 0.5
			if _look_down(_feet.x + dir.x * mid, _feet.z + dir.z * mid, y + 0.05, y - 0.04): hi = mid
			else: lo = mid
	var inset := INSET
	if rise < -0.1:                     # down: not right under the edge, and where the eye looks if it can be
		inset = 0.18 + 0.2 * minf(-rise, 1.6)
		if _view_far > hi + inset and _view_far < FAR: inset = _view_far - hi
	var at := _feet + dir * (hi + inset)
	var s := _note(body, Vector3(at.x, y, at.z), dir, &"land" if rise <= CLEAN else &"catch")
	if s == null or s.kind != &"catch": return
	# the cat hangs straight on the wall, also when it comes from the side
	var low := _feet + dir * hi
	low.y = y - 0.012
	var wall := cat.ray(low - dir * 0.15, low + dir * 0.06)
	if wall.is_empty() or absf(wall.normal.y) > 0.4: return
	s.normal = Vector3(wall.normal.x, 0.0, wall.normal.z).normalized()
	s.yaw = atan2(s.normal.x, s.normal.z)
	s.hold(body, Vector3(wall.position.x, y, wall.position.z) - s.normal * INSET)


## The point under the middle of the view: on a surface, or on top of the thing that the cat looks at.
func _under_view() -> void:
	_view_far = 0.0
	if Vector3(_look.x, 0.0, _look.z).normalized().dot(_aim) < 0.75: return
	var start := _eye + _look * maxf((_feet - _eye).dot(_aim) / maxf(_look.dot(_aim), 0.2), 0.0)
	_q.from = start
	_q.to = start + _look * 3.2
	var h := cat.space.intersect_ray(_q)
	if h.is_empty(): return
	var flat := Vector3(h.position.x - _feet.x, 0.0, h.position.z - _feet.z)
	if flat.length() > FAR + 0.15: return
	var dir := flat.normalized() if flat.length() > 0.1 else _aim
	if h.normal.y > 0.82:
		_view_far = flat.length()
		if absf(h.position.y - _feet.y) > 0.1: _note(h.collider, h.position, dir, &"land")
	elif absf(h.normal.y) < 0.4:
		var inward := -Vector3(h.normal.x, 0.0, h.normal.z).normalized()
		var p: Vector3 = h.position + inward * INSET
		var seen: float = h.position.y
		_q.from = Vector3(p.x, _feet.y + CATCH + 0.04, p.z)
		_q.to = Vector3(p.x, seen - 0.02, p.z)
		var best := {}
		for layer in 4:                      # the lowest top above the point that is seen
			var t := cat.space.intersect_ray(_q)
			if t.is_empty(): break
			if t.normal.y > 0.82: best = t
			_q.from.y = t.position.y - 0.03
			if _q.from.y <= _q.to.y: break
		if best.is_empty(): return
		var up: float = best.position.y - _feet.y
		if up > 0.1: _note(best.collider, best.position, inward, &"land" if up <= CLEAN else &"catch")


## Curtains, posts, trees: things in the group "climbable".
func _climbable() -> void:
	if cat.mode == Cat.Mode.CLIMB: return
	var chest := _feet + Vector3.UP * 0.2
	var ways: Array[Vector3] = [_aim]
	for n: Node3D in cat.climb.known():
		var d := n.global_position - chest
		d.y = 0.0
		if d.length() > 0.05 and d.length() < CLIMB_REACH + 0.4 and d.normalized().dot(_aim) > 0.86: ways.append(d.normalized())
	if cat.climb.known().is_empty(): return
	for w in ways:
		var eye_far := (_feet - _eye).dot(_aim) + 0.5
		var want := _eye.y + _look.y / maxf(Vector2(_look.x, _look.z).length(), 0.1) * eye_far        # as high as the eye looks
		var y := clampf(want, _feet.y + 0.4, _feet.y + 1.1)
		while y > _feet.y + 0.3:
			var from := Vector3(chest.x, y, chest.z)
			var t: Dictionary = cat.climb.feel(from, from + w * CLIMB_REACH)
			if not t.is_empty() and absf(t.normal.y) < 0.7:
				var s := _note(t.collider, t.position, w, &"cling")
				if s: s.normal = t.normal
				break
			y -= 0.2


func _note(b: Object, p: Vector3, dir: Vector3, kind: StringName) -> Spot:
	var rise := p.y - _feet.y
	var d := Vector3(p.x - _feet.x, 0.0, p.z - _feet.z)
	var far := d.length()
	if far > FAR + 0.02 or rise > CATCH or rise < -DOWN: return null
	var s := Spot.new()
	s.kind = kind
	s.hold(b, p)
	s.rise = rise
	s.yaw = atan2(-dir.x, -dir.z)
	if kind == &"catch": s.normal = -dir
	var yaw := absf(_aim.signed_angle_to(d, Vector3.UP)) if far > 0.12 else 0.0
	var e := p - _eye
	var pitch := absf(asin(clampf(e.y / maxf(e.length(), 0.01), -1.0, 1.0)) - asin(clampf(_look.y, -1.0, 1.0)))
	if yaw > 0.75 or pitch > 1.1 or _strict and (yaw > STRAIGHT or pitch > STRAIGHT): return null
	s.score = yaw * 1.5 + pitch + maxf(far - 0.9, 0.0) * 0.12 + maxf(rise, 0.0) * 0.1
	if rise < -0.1: s.score += 0.14
	if kind == &"catch": s.score += 0.12
	if kind == &"cling": s.score += 0.05
	if spot and spot.body == b and spot.now().distance_to(p) < 0.12: s.score -= 0.07       # stay with the last choice
	if b is Toaster and (b as Toaster).left > 0.0: s.score -= 0.6                                    # it ticks: nobody who has pushed the lever wants to jump past it
	_list.append(s)
	return s


# --- is it good ---

## Five places are looked at closely. Those behind a wall come last: the shelves in a shut wardrobe are often nearer to the middle of the view than its top, and then there was no mark at all.
func _best() -> Spot:
	_list.sort_custom(func(a: Spot, b: Spot) -> bool: return a.score < b.score)
	var tried := 0
	var shut: Array[Spot] = []
	for s in _list:
		if tried >= 5: return null
		if _is_shut_in(s):
			shut.append(s)
			continue
		tried += 1
		if _fits(s) and _way(s): return s
	for s in shut.slice(0, 5 - tried): if _fits(s) and _way(s): return s
	return null


## Can the cat come in neither from the side nor from above? A shelf in a shut cupboard, but not an open drawer or a box: their front is only an edge to jump over.
func _is_shut_in(s: Spot) -> bool:
	if s.kind != &"land": return false
	var low := s.at + Vector3.UP * CatArc.BALL_UP
	if _open_to(low): return false
	var high := s.at + Vector3.UP * 0.6
	return not cat.ray(low, high).is_empty() or not _open_to(high)


## Is the air free from here to above the cat?
func _open_to(from: Vector3) -> bool:
	return cat.ray(from, Vector3(_feet.x, maxf(from.y, _feet.y + CatArc.BALL_UP), _feet.z)).is_empty()


func _solid_under(p: Vector3) -> bool:
	return _look_down(p.x, p.z, p.y + 0.05, p.y - 0.045)


## Is there a floor on both sides of the place, along this line? When one side is missing the place moves to the other one. Returns 0 to 2.
func _both_sides(s: Spot, way: Vector3) -> int:
	var one := _solid_under(s.at + way * 0.06)
	var two := _solid_under(s.at - way * 0.06)
	if one == two: return 2 if one else 0
	var back := way * (0.055 if one else -0.055)
	if not _solid_under(s.at + back * 2.0) or not _room_at(s.at + back): return 1
	s.hold(s.body, s.at + back)
	return 2


func _room_at(p: Vector3) -> bool:
	_ball.transform.origin = p + Vector3.UP * CatArc.BALL_UP
	return cat.space.intersect_shape(_ball, 1).is_empty()


## Is there a floor for the paws and room for the body? Turns the cat sideways on a narrow board.
func _fits(s: Spot) -> bool:
	if s.kind == &"cling": return true
	var dir := Vector3(-sin(s.yaw), 0.0, -cos(s.yaw))
	if not _solid_under(s.at) or not _room_at(s.at):
		s.hold(s.body, s.at - dir * 0.05)       # a narrow board: closer to the edge
		if not _solid_under(s.at) or not _room_at(s.at): return false
	var across := Vector3(-dir.z, 0.0, dir.x)
	var along := _both_sides(s, dir)
	var beside := _both_sides(s, across)
	if along + beside < 3 and along < 2 and beside < 2: return false
	var h := s.at + Vector3.UP * 0.16
	if cat.ray(h, h + dir * (Cat.NOSE + 0.02)).is_empty(): return true
	var l := cat.ray(h, h - across * 0.6)
	var r := cat.ray(h, h + across * 0.6)
	var left := 0.6 if l.is_empty() else h.distance_to(l.position)
	var right := 0.6 if r.is_empty() else h.distance_to(r.position)
	if maxf(left, right) < 0.2: return beside == 2 or along == 2
	var turn_left := left > right + 0.05 or (absf(left - right) <= 0.05 and across.dot(_look) < 0.0)
	s.yaw += PI * 0.5 if turn_left else -PI * 0.5
	return true


## Is the way from the cat over an edge to the place behind it free? Without this it would pull itself through the thin side of a cupboard onto the floor inside of it.
## centre: the middle of the cat now. hangs: it goes below the edge first.
func over_edge(s: Spot, centre: Vector3, hangs: bool) -> bool:
	var e := CatLeap.edge_of(s)
	var up := Vector3.UP * CatArc.BALL_UP
	var over := e + s.normal * 0.06
	var way: Array[Vector3] = [centre]
	if hangs: way.append(e + s.normal * 0.115 + Vector3.DOWN * CatLeap.HANG)
	way.append(over + up)
	way.append(s.now() + up)
	for i in range(1, way.size()):
		if not cat.ray(way[i - 1], way[i]).is_empty(): return false
	return cat.ray(over + up * 0.5, s.now() + up * 0.5).is_empty()


## Finds a free way through the air. Close to a wall the cat rises first and crosses later.
func _way(s: Spot, flat := false) -> bool:
	var end := s.now()
	if s.kind == &"catch":
		end = cat.leap.hang_point(s)
		s.arc = null
		if not _room_at(end) or not over_edge(s, end + Vector3.UP * CatArc.BALL_UP, true): return false
	elif s.kind == &"cling": end += s.normal * 0.01
	var far := Vector2(end.x - _feet.x, end.z - _feet.z).length()
	var up := end.y - _feet.y
	var skip: Array[RID] = []
	if s.kind == &"cling" and s.body is CollisionObject3D: skip.append((s.body as CollisionObject3D).get_rid())
	skip.append_array(cat.climb.held())
	_ball.exclude = skip
	var clear := 0.07 + 0.05 * far
	if absf(up) <= 0.1: clear = 0.09 + 0.09 * far
	elif up < 0.0: clear = 0.04 + 0.04 * far
	var tries := [[clear, 1.0], [clear, 1.7], [clear, 2.7], [clear + 0.12, 1.6], [clear + 0.05, 4.2]] if up > 0.1 else [[clear, 1.0], [clear + 0.15, 1.0], [clear + 0.35, 1.0]]
	if s.kind == &"cling": tries = [[0.05, 1.0], [0.05, 1.7]]
	if flat: tries = [[0.05 + 0.045 * far, 1.0], [0.2, 1.0], [0.35, 1.0]]
	s.arc = null
	for t: Array in tries:
		var a := CatArc.make(_feet, end, t[0], t[1])
		if a.is_free(cat.space, _ball):
			s.arc = a
			break
	_ball.exclude = []
	return s.arc != null

class_name HumanMap
extends RefCounted
## The free floor as a grid, made once at the start from all solid shapes of the house. It finds a way between two places and pulls it straight like a string.
##   way(from, to, blocks) -> Route or null       blocks: [[place, radius], ...] for what is no part of the house, such as the cat
##   search(from, to, blocks) -> Search           the same in small pieces: call work(1500) once in every tick until it is true, then read route
##   gates(from, to) -> [[opening, place], ...]   the arches and doors between two places
##   room(p)   metres from a place to the nearest thing         near(p, most)   the nearest place on which Robin can stand, or Vector3.INF
## In the way is everything solid between 6 cm and 1.75 m. Inner doors count as open: their leaf stands at 88 degrees.

const CELL := 0.06
const LOW := 0.06
const HIGH := 1.75
const LEAST := 0.19              ## less room than this is too narrow for Robin
const EASY := 0.36               ## more room is no better
const KEEP := 0.27               ## so far a straight line or a round corner stays away from things, when the way itself did
const EAGER := 0.45              ## less than 1: the search runs to the goal and looks at fewer cells beside. The string is pulled afterwards anyway
const OPEN := 1.536              ## radians, 88 degrees
const ROUNDS: Array[float] = [0.50, 0.40, 0.30, 0.22, 0.14, 0.07]

class Route extends RefCounted:
	var points := PackedVector3Array()
	var rounds := PackedFloat32Array()       ## how early each corner is cut, metres
	var length := 0.0
	var missing := 0.0                       ## metres between its end and the place that was asked for

var cost_ms := 0.0               ## how long it took to make the map
var look_ms := 0.0               ## the longest piece of it that needs the main thread
var _todo: Array = []
var shapes := 0
var _found: Array = []           ## [corners, place] of everything solid, until work() is done
var _start := Vector3.ZERO
var free_cells := 0
var _w := 0
var _h := 0
var _from := Vector2.ZERO
var _solid := PackedByteArray()
var _room := PackedFloat32Array()
var _grid := AStarGrid2D.new()
var _blocks: Array = []
var _links: Array = []           ## [space, space, the opening between them (a row of Plan.OPENINGS)]


## start: a place on the floor that Robin can reach. Free floor without a way to it does not count.
## later: call look(1500) once in every tick until it is true, then work(). That touches no node, so another thread can do it while the game goes on.
func _init(root: Node, start: Vector3, later := false) -> void:
	var t0 := Time.get_ticks_usec()
	_from = Plan.BOUNDS.position
	_w = ceili(Plan.BOUNDS.size.x / CELL)
	_h = ceili(Plan.BOUNDS.size.y / CELL)
	_solid.resize(_w * _h)
	_start = start
	_todo = root.find_children("*", "CollisionShape3D", true, false)
	for o: Dictionary in Plan.OPENINGS.values():
		if o.kind == "arch" or o.kind == "door": _links.append([_space(_in_opening(o, INF, -0.4)), _space(_in_opening(o, INF, 0.4)), o])
	look_ms = (Time.get_ticks_usec() - t0) / 1000.0
	if later: return
	look(INF)
	work()
	cost_ms = (Time.get_ticks_usec() - t0) / 1000.0


## Looks at the shapes for this many microseconds. True when all are seen.
func look(most: float) -> bool:
	var t0 := Time.get_ticks_usec()
	while not _todo.is_empty() and Time.get_ticks_usec() - t0 < most:
		var n: Variant = _todo.pop_back()
		var c := n as CollisionShape3D if is_instance_valid(n) else null
		var body := c.get_parent() as CollisionObject3D if c and c.is_inside_tree() else null
		if body == null or c.disabled or c.shape == null or body is RigidBody3D or body is Area3D or not (body.collision_layer & World.SOLID) or body.has_meta("human"): continue
		var door := body as Door
		_found.append([_corners(c.shape), (door.pose_at(OPEN) if door and not door.locked else body.global_transform) * c.transform])
	look_ms = maxf(look_ms, (Time.get_ticks_usec() - t0) / 1000.0)
	return _todo.is_empty()


func work() -> void:
	for f: Array in _found: _add(f[0], f[1])
	_found.clear()
	_measure()
	_fill_grid(_start)


# --- making it ---

static func _corners(shape: Shape3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	if shape is ConvexPolygonShape3D: points = (shape as ConvexPolygonShape3D).points
	elif shape is ConcavePolygonShape3D: points = (shape as ConcavePolygonShape3D).get_faces()
	else:
		var s := Vector3.ONE
		if shape is BoxShape3D: s = (shape as BoxShape3D).size
		elif shape is SphereShape3D: s = Vector3.ONE * (shape as SphereShape3D).radius * 2.0
		elif shape is CylinderShape3D: s = Vector3((shape as CylinderShape3D).radius * 2.0, (shape as CylinderShape3D).height, (shape as CylinderShape3D).radius * 2.0)
		elif shape is CapsuleShape3D: s = Vector3((shape as CapsuleShape3D).radius * 2.0, (shape as CapsuleShape3D).height, (shape as CapsuleShape3D).radius * 2.0)
		else: return points
		for i in 8: points.append(s * (Vector3(i & 1, (i >> 1) & 1, i >> 2) - Vector3.ONE * 0.5))
	return points


func _add(points: PackedVector3Array, at: Transform3D) -> void:
	if points.is_empty(): return
	var flat := PackedVector2Array()
	var low := INF
	var high := -INF
	for p in points:
		var q := at * p
		low = minf(low, q.y)
		high = maxf(high, q.y)
		flat.append((Vector2(q.x, q.z) - _from) / CELL)
	if high < LOW or low > HIGH: return
	shapes += 1
	_fill(Geometry2D.convex_hull(flat))


## Every cell that the outline touches, so that thin boards do not slip through.
func _fill(hull: PackedVector2Array) -> void:
	var low := INF
	var high := -INF
	for p in hull:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	for y in range(maxi(floori(low), 0), mini(floori(high), _h - 1) + 1):
		var a := INF
		var b := -INF
		var top := maxf(low, y)
		var end := minf(high, y + 1.0)
		for k in hull.size() - 1:
			var p := hull[k]
			var q := hull[k + 1]
			if maxf(p.y, q.y) < top or minf(p.y, q.y) > end: continue
			var u0 := 0.0
			var u1 := 1.0
			if absf(q.y - p.y) > 0.00001:
				u0 = clampf((top - p.y) / (q.y - p.y), 0.0, 1.0)
				u1 = clampf((end - p.y) / (q.y - p.y), 0.0, 1.0)
			var x0 := lerpf(p.x, q.x, u0)
			var x1 := lerpf(p.x, q.x, u1)
			a = minf(a, minf(x0, x1))
			b = maxf(b, maxf(x0, x1))
		for x in range(maxi(floori(a), 0), mini(floori(b), _w - 1) + 1): _solid[y * _w + x] = 1


## How far every cell is from the nearest solid one: two sweeps over the grid.
func _measure() -> void:
	const A := 0.955 * CELL
	const B := 1.369 * CELL
	var d := PackedFloat32Array()
	d.resize(_w * _h)
	for y in _h:
		for x in _w:
			var i := y * _w + x
			d[i] = 0.0 if _solid[i] == 1 or x == 0 or y == 0 or x == _w - 1 or y == _h - 1 else 9.0
	for y in range(1, _h - 1):
		for i in range(y * _w + 1, y * _w + _w - 1):
			if d[i] > 0.0: d[i] = minf(minf(d[i], d[i - 1] + A), minf(d[i - _w] + A, minf(d[i - _w - 1], d[i - _w + 1]) + B))
	for y in range(_h - 2, 0, -1):
		for i in range(y * _w + _w - 2, y * _w, -1):
			if d[i] > 0.0: d[i] = minf(minf(d[i], d[i + 1] + A), minf(d[i + _w] + A, minf(d[i + _w + 1], d[i + _w - 1]) + B))
	_room = d


func _fill_grid(start: Vector3) -> void:
	_grid.region = Rect2i(0, 0, _w, _h)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = _from + Vector2(CELL, CELL) * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_grid.fill_solid_region(_grid.region)
	var list := _reach(start)
	if list.size() * CELL * CELL < 4.0:                      # Robin sits on a chair, and the floor cannot be reached from the middle of it
		var other := _reach(Vector3(0.6, 0.0, -1.7))         # the hall, every room opens to it
		if other.size() > list.size(): list = other
	for i in list:
		var r := _room[i]
		if r < LEAST: continue
		var id := Vector2i(i % _w, i / _w)
		_grid.set_point_solid(id, false)
		var narrow := maxf(EASY - r, 0.0) / (EASY - LEAST)
		_grid.set_point_weight_scale(id, EAGER * (1.0 + 3.0 * narrow * narrow))
	free_cells = list.size()


## All cells that one can walk to from here.
func _reach(start: Vector3) -> PackedInt32Array:
	var seen := PackedByteArray()
	seen.resize(_w * _h)
	var c := _cell(start)
	var list := PackedInt32Array([c.y * _w + c.x])
	seen[list[0]] = 1
	var k := 0
	while k < list.size():
		var i := list[k]
		k += 1
		if _room[i] < LEAST and k > 1: continue
		for n: int in [i - 1, i + 1, i - _w, i + _w]:
			if seen[n] == 0:
				seen[n] = 1
				if _room[n] >= LEAST: list.append(n)
	return list


# --- asking it ---

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int((p.x - _from.x) / CELL), 1, _w - 2), clampi(int((p.z - _from.y) / CELL), 1, _h - 2))


func _cell2(p: Vector2) -> Vector2i: return _cell(Vector3(p.x, 0.0, p.y))


func room(p: Vector3) -> float: return _free(Vector2(p.x, p.z))


func _free(p: Vector2) -> float:
	var x := int((p.x - _from.x) / CELL)
	var y := int((p.y - _from.y) / CELL)
	if x < 0 or y < 0 or x >= _w or y >= _h: return 0.0
	var r := _room[y * _w + x]
	for b: Array in _blocks: r = minf(r, LEAST + p.distance_to(b[0]) - b[1])
	return r


func can_stand(p: Vector3) -> bool: return not _grid.is_point_solid(_cell(p))


func near(p: Vector3, most := 1.2) -> Vector3:
	var c := _cell(p)
	if not _grid.is_point_solid(c): return Vector3(p.x, 0.0, p.z)
	var best := Vector3.INF
	var least := most
	var rings := ceili(most / CELL)
	for ring in range(1, rings + 1):
		if (ring - 1) * CELL > least: break
		for k in range(-ring, ring + 1):
			for id: Vector2i in [c + Vector2i(k, -ring), c + Vector2i(k, ring), c + Vector2i(-ring, k), c + Vector2i(ring, k)]:
				if id.x < 1 or id.y < 1 or id.x > _w - 2 or id.y > _h - 2 or _grid.is_point_solid(id): continue
				var q := _grid.get_point_position(id)
				var far := Vector2(p.x, p.z).distance_to(q)
				if far < least:
					least = far
					best = Vector3(q.x, 0.0, q.y)
	return best


func way(from: Vector3, to: Vector3, blocks := []) -> Route:
	var s := search(from, to, blocks)
	s.work()
	return s.route


func search(from: Vector3, to: Vector3, blocks := []) -> Search:
	var s := Search.new()
	s.map = self
	s.from = from
	s.to = to
	s.a = near(from)
	s.b = near(to)
	s.blocks = blocks
	return s


## One question to the map. It may be worked out in pieces, a whole way through the house would hold up a picture for too long.
class Search extends RefCounted:
	var map: HumanMap
	var route: Route                         ## the answer. null when there is none
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var a := Vector3.INF
	var b := Vector3.INF
	var blocks: Array = []
	var worst := 0                           ## the longest piece of work, microseconds
	var _step := 0
	var _stops := PackedVector2Array()
	var _leg := 1
	var _line := PackedVector2Array()
	var _own := PackedFloat32Array()
	var _out := PackedVector2Array()
	var _i := 0

	## Goes on for about this many microseconds. True when it is done.
	func work(usec := 1 << 30) -> bool:
		var t0 := Time.get_ticks_usec()
		if a == Vector3.INF or b == Vector3.INF: return true
		var shut := map._shut(blocks, a, b)
		var done := false
		while not done and Time.get_ticks_usec() - t0 < usec: done = _piece()
		map._open_again(shut)
		worst = maxi(worst, Time.get_ticks_usec() - t0)
		return done

	func _piece() -> bool:
		match _step:
			0:
				_stops.append(Vector2(a.x, a.z))
				for g: Array in map.gates(a, b): _stops.append(g[1])
				_stops.append(Vector2(b.x, b.z))
				_step = 1
			1:                                   # from opening to opening, that is much quicker than one search through the whole house
				var part := map._grid.get_point_path(map._cell2(_stops[_leg - 1]), map._cell2(_stops[_leg]))
				if part.is_empty() and _stops.size() > 2:               # something stands in an opening: search everywhere
					_stops = PackedVector2Array([_stops[0], _stops[-1]])
					_line.clear()
					_leg = 1
					return false
				if part.is_empty(): return true
				if not _line.is_empty(): part.remove_at(0)
				_line.append_array(part)
				_leg += 1
				if _leg < _stops.size(): return false
				_line[0] = _stops[0]
				if _line.size() > 1: _line[-1] = _stops[-1]
				_out.append(_line[0])
				_step = 2
			2:
				var n := mini(_own.size() + 60, _line.size())
				for k in range(_own.size(), n): _own.append(map._free(_line[k]))
				if n == _line.size(): _step = 3
			3:                                   # pulls the string from corner to corner
				if _i < _line.size() - 1:
					_i = map._pull(_line, _own, _i)
					_out.append(_line[_i])
				else: _step = 4
			4:
				route = map._route(_out, from, to)
				return true
		return false


## The blocks count as solid for as long as a search works. What touches the start or the goal gets smaller.
func _shut(blocks: Array, a: Vector3, b: Vector3) -> Array[Vector2i]:
	_blocks.clear()
	var shut: Array[Vector2i] = []
	for one: Array in blocks:
		var at := Vector2(one[0].x, one[0].z)
		var wide := minf(one[1], minf(at.distance_to(Vector2(a.x, a.z)), at.distance_to(Vector2(b.x, b.z))) - CELL)
		if wide <= CELL: continue
		_blocks.append([at, wide])
		var c := _cell(one[0])
		var n := ceili(wide / CELL)
		for y in range(maxi(c.y - n, 0), mini(c.y + n, _h - 1) + 1):
			for x in range(maxi(c.x - n, 0), mini(c.x + n, _w - 1) + 1):
				var id := Vector2i(x, y)
				if not _grid.is_point_solid(id) and _grid.get_point_position(id).distance_to(at) < wide:
					_grid.set_point_solid(id)
					shut.append(id)
	return shut


func _open_again(shut: Array[Vector2i]) -> void:
	for id in shut: _grid.set_point_solid(id, false)
	_blocks.clear()


# --- from room to room ---

## Hall and entry are one space.
static func _space(p: Vector2) -> StringName:
	var r := Plan.room_at(Vector3(p.x, 0.0, p.y))
	return &"hall" if r == &"entry" else r


## A place in an opening: near "along" as far as the opening is wide enough, else in its middle. off: metres to one side of the wall.
static func _in_opening(o: Dictionary, along: float, off := 0.0) -> Vector2:
	var u: float = (o.from + o.to) * 0.5 if o.to - o.from < 1.0 or along == INF else clampf(along, o.from + 0.42, o.to - 0.42)
	return Vector2(u, o.at + off) if o.run == "x" else Vector2(o.at + off, u)


## The openings between two places: [[a row of Plan.OPENINGS, the place in it], ...]
func gates(a: Vector3, b: Vector3) -> Array:
	var best := [INF, []]
	var from := Vector2(a.x, a.z)
	var to := Vector2(b.x, b.z)
	_links_to(_space(from), _space(to), from, to, 0.0, [], [_space(from)], best)
	return best[1]


## All ways from space to space, there are only a few. The shortest one stays in best.
func _links_to(space: StringName, goal: StringName, at: Vector2, end: Vector2, gone: float, stops: Array, seen: Array, best: Array) -> void:
	if gone + at.distance_to(end) >= best[0]: return
	if space == goal:
		best[0] = gone + at.distance_to(end)
		best[1] = stops
		return
	for l: Array in _links:
		var next: StringName = l[1] if l[0] == space else (l[0] if l[1] == space else &"")
		if next == &"" or seen.has(next): continue
		var o: Dictionary = l[2]
		var a := at if o.run == "x" else Vector2(at.y, at.x)                 # x along the wall, y across it
		var b := end if o.run == "x" else Vector2(end.y, end.x)
		var u := clampf((o.at - a.y) / (b.y - a.y), 0.0, 1.0) if absf(b.y - a.y) > 0.1 else 0.5
		var p := _in_opening(o, lerpf(a.x, b.x, u))
		_links_to(next, goal, p, end, gone + at.distance_to(p), stops + [[o, p]], seen + [next], best)


func _route(corners: PackedVector2Array, from: Vector3, to: Vector3) -> Route:
	var r := Route.new()
	for p in corners: r.points.append(Vector3(p.x, from.y, p.y))
	if r.points[0].distance_to(from) > 0.03: r.points.insert(0, from)              # out of a narrow place first
	r.rounds.resize(r.points.size())
	for i in r.points.size():
		if i > 0: r.length += r.points[i].distance_to(r.points[i - 1])
		r.rounds[i] = _round(r.points, i) if i > 0 and i < r.points.size() - 1 else 0.0
	r.missing = Vector2(to.x - r.points[-1].x, to.z - r.points[-1].z).length()
	return r


## From corner i straight to the farthest place of the way that can be reached without coming nearer to things than the way itself does.
func _pull(line: PackedVector2Array, own: PackedFloat32Array, i: int) -> int:
	var n := line.size()
	var soft := ceili(0.35 / CELL)           # near the start and the end it may be as narrow as it has to be
	var good := i + 1
	var least := KEEP
	var leap := 8
	while good < n - 1 and leap >= 3:        # farther and farther, and in smaller leaps where something is in the way
		var next := mini(good + leap, n - 1)
		var there := least
		for m in range(maxi(good, soft + 1), mini(next, n - soft - 1) + 1): there = minf(there, own[m])
		if _straight(line[i], line[next], there, line[0], line[-1]):
			good = next
			least = there
			leap *= 2
		else: leap = leap / 2
	return good


func _straight(a: Vector2, b: Vector2, need: float, start: Vector2, end: Vector2) -> bool:
	var long := a.distance_to(b)
	var ahead := (b - a) / maxf(long, 0.001)
	var s := CELL
	while s < long:
		var p := a + ahead * s
		var r := _free(p)
		if r < need - 0.012 and (r < LEAST - 0.02 or p.distance_squared_to(start) > 0.12 and p.distance_squared_to(end) > 0.12): return false
		s += maxf(CELL, (r - need) * 0.9)        # so far there can be nothing in the way
	return true


## The roundest cut of a corner that still keeps away from things.
func _round(points: PackedVector3Array, i: int) -> float:
	var p := Vector2(points[i].x, points[i].z)
	var a := Vector2(points[i - 1].x, points[i - 1].z) - p
	var b := Vector2(points[i + 1].x, points[i + 1].z) - p
	var most := minf(a.length(), b.length()) * 0.48
	var need := minf(KEEP, _free(p)) - 0.02
	for r in ROUNDS:
		var c := minf(r, most)
		var from := p + a.normalized() * c
		var to := p + b.normalized() * c
		var ok := true
		for u: float in [0.25, 0.5, 0.75]: ok = ok and _free(from.lerp(p, u).lerp(p.lerp(to, u), u)) >= need
		if ok: return c
	return ROUNDS[-1]


## For the eye: a picture of the map, one pixel for each cell. Dark = solid, brighter = more room.
func picture() -> Image:
	var i := Image.create(_w, _h, false, Image.FORMAT_RGB8)
	for y in _h:
		for x in _w:
			var r := _room[y * _w + x]
			var stand := not _grid.is_point_solid(Vector2i(x, y))
			i.set_pixel(x, y, Color(0.12, 0.12, 0.14) if r == 0.0 else (Color(0.3, 0.55 + minf(r, 0.6) * 0.6, 0.4) if stand else Color(0.55, 0.3, 0.25)))
	return i

class_name WallRing
extends RefCounted
## The walls of one space as a long strip, so that something can run on them with two numbers, a Vector2:
##   x   metres along the walls, once around, with the room on the right hand side. It may be below 0 or above `long`, the strip has no end
##   y   height on the wall. Above the edge of the ceiling it goes on over the ceiling, away from the wall
## Hall and entry are one space without a wall between them.

const OUT := 0.035               ## how far from the wall something runs: skirting and mouldings stand out so much

static var _all := {}            ## space -> WallRing

var space: StringName
var long := 0.0
var holes: Array = []            ## [from, to, sill, head, is it glass, name of the opening], sorted along the strip
var _corners := PackedVector2Array()
var _starts := PackedFloat32Array()          ## x of every corner


static func of(room: StringName) -> WallRing:
	var name := &"hall" if room == &"entry" else room
	if not Plan.ROOMS.has(name): return null
	if not _all.has(name): _all[name] = WallRing.new(name)
	return _all[name]


func _init(name: StringName) -> void:
	space = name
	if name == &"hall": _corners = _hall()
	else:
		var q := Shell.inner_rect(name)
		_corners = PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)])
	for i in _corners.size():
		var a := _corners[i]
		var b := _corners[(i + 1) % _corners.size()]
		_starts.append(long)
		for h: Array in Shell.holes(a, b):
			var o: Dictionary = h[2]
			holes.append([long + maxf(h[0], 0.0), long + minf(h[1], a.distance_to(b)), o.sill, o.head, o.kind in ["window", "slider"], h[3]])
		long += a.distance_to(b)


## The corners of the hall with the entry, as Shell builds them.
static func _hall() -> PackedVector2Array:
	var h := Shell.inner_rect(&"hall")
	var e := Shell.inner_rect(&"entry")
	return PackedVector2Array([h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(e.end.x, h.end.y), e.end, Vector2(e.position.x, e.end.y), Vector2(e.position.x, h.end.y), Vector2(h.position.x, h.end.y)])


func _side(x: float) -> int:
	var w := fposmod(x, long)
	for i in range(_starts.size() - 1, -1, -1): if w >= _starts[i]: return i
	return 0


## The way along the wall there, in the world.
func along(x: float) -> Vector3:
	var i := _side(x)
	var d := (_corners[(i + 1) % _corners.size()] - _corners[i]).normalized()
	return Vector3(d.x, 0.0, d.y)


## Out of the wall, into the room.
func out(x: float) -> Vector3:
	var d := along(x)
	return Vector3(-d.z, 0.0, d.x)


## Away from the surface there: out of the wall, or down from the ceiling.
func normal(p: Vector2) -> Vector3: return Vector3.DOWN if p.y > Plan.CEIL else out(p.x)


## The place in the world, a little before the surface.
func place(p: Vector2) -> Vector3:
	var i := _side(p.x)
	var foot := Vector3(_corners[i].x, 0.0, _corners[i].y) + along(p.x) * (fposmod(p.x, long) - _starts[i])
	if p.y > Plan.CEIL: return foot + out(p.x) * maxf(p.y - Plan.CEIL, OUT) + Vector3.UP * (Plan.CEIL - OUT)
	return foot + out(p.x) * OUT + Vector3.UP * p.y


## The x of the wall that is nearest to a place in the world.
func nearest(at: Vector3) -> float:
	var p := Vector2(at.x, at.z)
	var best := 0.0
	var least := INF
	for i in _corners.size():
		var a := _corners[i]
		var q := Geometry2D.get_closest_point_to_segment(p, a, _corners[(i + 1) % _corners.size()])
		if q.distance_squared_to(p) >= least: continue
		least = q.distance_squared_to(p)
		best = _starts[i] + a.distance_to(q)
	return best


## The way along the strip from one x to another, the shorter one. Negative: to the left.
func way(from: float, to: float) -> float: return wrapf(to - from, -long * 0.5, long * 0.5)


## The opening at this place of the wall, or [] when there is a wall.
func hole(p: Vector2) -> Array:
	var w := fposmod(p.x, long)
	for h: Array in holes: if w > h[0] and w < h[1] and p.y > h[2] and p.y < h[3]: return h
	return []


## Something can hold on there: a wall, a ceiling, a window. A doorway has only air. On the floor of a doorway one can run.
func holds(p: Vector2) -> bool:
	if p.y < 0.1: return true
	var h := hole(p)
	return h.is_empty() or h[4]


## How far it gets on this height before a doorway comes. to: where it wants to go.
func run_to(from: Vector2, to: float) -> float:
	var step := 0.08 * signf(to - from.x)
	var x := from.x
	while absf(to - x) > 0.08 and holds(Vector2(x + step * 1.5, from.y)): x += step
	return to if absf(to - x) <= 0.08 else x


## One can go up and down between these heights there.
func climbs(x: float, y0: float, y1: float) -> bool:
	for i in 6: if not holds(Vector2(x, lerpf(maxf(minf(y0, y1), 0.12), maxf(y0, y1), i / 5.0))): return false
	return true

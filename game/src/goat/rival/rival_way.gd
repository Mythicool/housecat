class_name RivalWay
extends RefCounted
## Where the other cat goes: a lane through the snow round the whole house, and from there to five windows. Places are in the house (metres), y is the snow with the paws a little in it.
##   RivalWay.spot(&"office_east")            Transform3D: it sits outside before the glass, the nose to the room
##   RivalWay.foot(&"office_east")            in the snow below, from where it jumps up
##   RivalWay.between(&"living_south", &"bedroom_south")      from foot to foot, the shorter way round
##   RivalWay.from_fence(&"living_south")     from the top of the fence to the foot

const WINDOWS: Array[StringName] = [&"living_south", &"bedroom_south", &"office_east", &"kitchen_west", &"living_west"]
const DEEP := 0.035              ## so far the paws sink in
const OUT := 0.44                ## from the inner face of the wall to the middle of a cat that sits outside. The glass stands at 0.165
const AWAY := 1.62               ## and to the place where it jumps
## The lane. It stays between bushes, trees, bird feeder and fence, and goes round the porch (Garden._bushes, BARE_SPOTS, FEEDER, Porch.X0 .. Z1).
const RING: Array[Vector2] = [Vector2(-1.0, 7.75), Vector2(8.9, 7.75), Vector2(9.15, 6.6), Vector2(9.15, -6.6), Vector2(8.4, -7.9), Vector2(-8.4, -7.9), Vector2(-9.2, -6.9), Vector2(-9.2, 8.9), Vector2(-8.5, 9.7), Vector2(-0.9, 9.7)]
## Across the window: where it stands. The bush at the bedroom and the rail of the porch leave only a part of the width.
const ASIDE := {&"living_south": -1.35, &"bedroom_south": 4.75, &"office_east": -2.95, &"kitchen_west": -2.75, &"living_west": 0.85}
## Where it comes over the fence.
const FENCE := {&"living_south": Vector2(0.9, 15.5), &"bedroom_south": Vector2(5.2, 15.5), &"office_east": Vector2(13.5, -3.2), &"kitchen_west": Vector2(-13.0, -3.4), &"living_west": Vector2(-13.0, 0.6)}


static func snow(x: float, z: float) -> float: return Garden.height(x, z) - DEEP
static func on_snow(p: Vector2) -> Vector3: return Vector3(p.x, snow(p.x, p.y), p.y)


## A place before a window: far metres outside of the inner face of the wall, at this height.
static func _before(window: StringName, far: float, y: float) -> Vector3:
	var o: Dictionary = Plan.OPENINGS[window]
	var out := -Shell.frame(o).basis.z
	return (Vector3(ASIDE[window], y, o.at) if o.run == "x" else Vector3(o.at, y, ASIDE[window])) + out * far


static func spot(window: StringName) -> Transform3D:
	var into := Shell.frame(Plan.OPENINGS[window]).basis.z
	return Transform3D(Basis(Vector3.UP, atan2(-into.x, -into.z)), _before(window, OUT, float(Plan.OPENINGS[window].sill) + 0.02))


static func foot(window: StringName) -> Vector3:
	var p := _before(window, AWAY, 0.0)
	return on_snow(Vector2(p.x, p.z))


## The nearest place of the lane: [place, metres along it].
static func _onto(p: Vector2) -> Array:
	var best := [Vector2.ZERO, 0.0]
	var near := INF
	var along := 0.0
	for i in RING.size():
		var a := RING[i]
		var b := RING[(i + 1) % RING.size()]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) < near:
			near = q.distance_to(p)
			best = [q, along + a.distance_to(q)]
		along += a.distance_to(b)
	return best


static func _round() -> float:
	var sum := 0.0
	for i in RING.size(): sum += RING[i].distance_to(RING[(i + 1) % RING.size()])
	return sum


static func between(a: StringName, b: StringName) -> Array[Vector3]:
	var way: Array[Vector3] = [foot(a)]
	var from := _onto(Vector2(way[0].x, way[0].z))
	var end := foot(b)
	var to := _onto(Vector2(end.x, end.z))
	var all := _round()
	var ahead := fposmod(float(to[1]) - float(from[1]), all)
	var forward := ahead <= all * 0.5
	var corners := []                                  # [metres from the start, corner]
	var along := 0.0
	for i in RING.size():
		var d := fposmod(along - float(from[1]), all)
		if not forward: d = fposmod(-d, all)
		if d < (ahead if forward else all - ahead): corners.append([d, RING[i]])
		along += RING[i].distance_to(RING[(i + 1) % RING.size()])
	corners.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	way.append(on_snow(from[0]))
	for c: Array in corners: way.append(on_snow(c[1]))
	way.append(on_snow(to[0]))
	way.append(end)
	return way


static func from_fence(window: StringName) -> Array[Vector3]:
	var end := foot(window)
	var p: Vector2 = FENCE[window]
	return [on_snow(p), on_snow(_onto(Vector2(end.x, end.z))[0]), end]


static func length(way: Array[Vector3]) -> float:
	var sum := 0.0
	for i in range(1, way.size()): sum += Vector2(way[i].x - way[i - 1].x, way[i].z - way[i - 1].z).length()
	return sum

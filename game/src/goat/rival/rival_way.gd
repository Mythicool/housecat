class_name RivalWay
extends RefCounted
## Where Maple goes when it comes to the windows: a lane through the snow round the whole house, over the side fences, and up to five windows. Places are metres in the house.
##   RivalWay.spot(&"office_east", x)       Transform3D: it sits outside on the window box, the nose to the room. x: metres from the middle of the window
##   RivalWay.from_fence(w)   between(a, b)   to_fence(w)   home(place)      legs [{to: Vector3, hop: bool}]: walk there, or jump. The first leg of from_fence is where it begins
##   RivalWay.is_at(w, p)                   is this place inside of the house right at the window, as high as its sill?
##   RivalWay.sees(eye, p)                  can an eye in the house see this place in the garden through any pane?

const WINDOWS: Array[StringName] = [&"living_south", &"bedroom_south", &"office_east", &"kitchen_west", &"living_west"]          ## in the order in which one runs through them
const DEEP := 0.03               ## so far the paws sink into the snow
const OUT := 0.43                ## from the inner face of the wall to the middle of a cat that sits outside. The glass stands at 0.165
const LEDGE := 0.64              ## the front of the window box
const POST := 0.17               ## a window has a post in its middle, nobody sits behind it
const AWAY := 1.60               ## and the place in the snow from where it jumps
const FENCE_TOP := 1.07          ## above the snow
const NEAR_HOUSE := Rect2(-7.4, -5.8, 14.8, 11.6)
## The lane. It stays between bushes, trees, bird feeder and fence, and goes round porch and doorstep (Garden._bushes, BARE_SPOTS, FEEDER, Porch, BackGarden).
const RING: Array[Vector2] = [Vector2(-0.9, 7.75), Vector2(8.9, 7.75), Vector2(9.15, 6.6), Vector2(9.15, -6.6), Vector2(8.4, -7.9), Vector2(-8.4, -7.9), Vector2(-9.2, -6.9), Vector2(-9.2, 8.9), Vector2(-8.5, 9.7), Vector2(-0.9, 9.7)]
## Where it stands across the window. Bushes and the ramp of the porch leave only a part of the width.
const ASIDE := {&"living_south": -0.98, &"bedroom_south": 4.75, &"office_east": -2.95, &"kitchen_west": -2.75, &"living_west": 0.85}
## Where it comes over the fence of the garden.
const FENCE := {&"living_south": Vector2(0.9, 15.5), &"bedroom_south": Vector2(5.2, 15.5), &"office_east": Vector2(13.5, -3.2), &"kitchen_west": Vector2(-13.0, -3.4), &"living_west": Vector2(-13.0, 0.6)}

static var _ledges: Array = []   ## [Rect2, height] of the window boxes


static func snow(x: float, z: float) -> float: return World.house.garden.snow_level(x, z) - DEEP
static func on_snow(p: Vector2) -> Vector3: return Vector3(p.x, snow(p.x, p.y), p.y)


## The floor for its paws: window boxes, the tops of the fences, else the snow. Asked many times in every picture.
static func floor_at(x: float, z: float) -> float:
	if _ledges.is_empty():
		for w in WINDOWS:
			var o: Dictionary = Plan.OPENINGS[w]
			var f := Shell.frame(o)
			var half := Shell.width(o) * 0.5
			var a := f * Vector3(-half, 0.0, -0.17)
			var e := f * Vector3(half, 0.0, -LEDGE - 0.02)
			_ledges.append([Rect2(Vector2(a.x, a.z), Vector2(e.x - a.x, e.z - a.z)).abs(), sill(w)])
	var p := Vector2(x, z)
	if NEAR_HOUSE.has_point(p):
		for l: Array in _ledges: if (l[0] as Rect2).has_point(p): return l[1]
	var side := absf(z - Porch.Z0) < 0.1 and absf(x) > Plan.BOUNDS.end.x + Plan.OUTER
	var f := Garden.FENCE
	return snow(x, z) + (FENCE_TOP if side or absf(z - f.end.y) < 0.1 or absf(x - f.position.x) < 0.1 or absf(x - f.end.x) < 0.1 else 0.0)


static func sill(w: StringName) -> float: return float(Plan.OPENINGS[w].sill) + 0.012
## In the frame of the window: x along the wall, z into the room, 0 = the inner face of the wall.
static func local(w: StringName, p: Vector3) -> Vector3: return Shell.frame(Plan.OPENINGS[w]).affine_inverse() * p


## So far outside of the inner face of the wall (or inside, when far is negative), at this height, in the line of the place where it sits.
static func before(w: StringName, far: float, y: float) -> Vector3:
	var o: Dictionary = Plan.OPENINGS[w]
	# The choir also calls Robin to windows outside Maple's route.
	var a: float = ASIDE.get(w, (float(o.from) + float(o.to)) * 0.5)
	return (Vector3(a, y, o.at) if o.run == "x" else Vector3(o.at, y, a)) - Shell.frame(o).basis.z * far


static func spot(w: StringName, x := NAN) -> Transform3D:
	var f := Shell.frame(Plan.OPENINGS[w])
	return Transform3D(Basis(Vector3.UP, atan2(-f.basis.z.x, -f.basis.z.z)), f * Vector3(seat(w) if is_nan(x) else x, sill(w), -OUT))


## Where it sits when nobody is inside: in the middle of the half that is nearer to the lane. The post in the middle of a window hides a cat.
static func seat(w: StringName) -> float:
	var half := Shell.width(Plan.OPENINGS[w]) * 0.5
	return half * 0.5 * (1.0 if local(w, before(w, 0.0, 0.0)).x >= 0.0 else -1.0)


## The best seat to be seen by this eye beside a cat that sits inside at p. has: the seat now, it does not move for a trifle.
static func beside(w: StringName, p: Vector3, eye: Vector3, has: float) -> float:
	var half := Shell.width(Plan.OPENINGS[w]) * 0.5 - 0.19
	var q := local(w, p)
	var e := local(w, eye)
	var hidden := q.x + (q.x - e.x) * (OUT + q.z) / maxf(e.z - q.z, 0.45)          # the cat inside covers this place of the box
	var best := has
	var least := 9.0
	for x: float in [has, hidden - 0.22, hidden + 0.22, q.x - 0.24, q.x + 0.24]:
		var at := clampf(x, -half, half)
		if absf(at) < POST: at = POST * (signf(at) if at != 0.0 else 1.0)
		var bad := maxf(0.19 - absf(at - hidden), 0.0) * 6.0 + maxf(absf(at - q.x) - 0.30, 0.0) * 2.0 + absf(at - has) * 0.35
		if bad < least - 0.02:
			least = bad
			best = at
	return best


static func glass(w: StringName, x := NAN) -> Vector3: return spot(w, x) * Vector3(0.0, 0.24, -OUT + 0.165)


static func is_at(w: StringName, p: Vector3) -> bool:
	var q := local(w, p)
	var o: Dictionary = Plan.OPENINGS[w]
	return absf(q.x) < Shell.width(o) * 0.5 + 0.2 and q.z > -0.16 and q.z < 0.75 and q.y > float(o.sill) - 0.32 and q.y < float(o.sill) + 0.7


## The window of the five at which this place is, or "".
static func at_any(p: Vector3) -> StringName:
	for w in WINDOWS: if is_at(w, p): return w
	return &""


static func foot(w: StringName) -> Vector3:
	var p := before(w, AWAY, 0.0)
	return on_snow(Vector2(p.x, p.z))


## The nearest place of the lane: [place, metres along it].
static func _onto(p: Vector3) -> Array:
	var best := [Vector2.ZERO, 0.0]
	var near := INF
	var along := 0.0
	for i in RING.size():
		var a := RING[i]
		var b := RING[(i + 1) % RING.size()]
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b)
		var d := q.distance_to(Vector2(p.x, p.z))
		if d < near:
			near = d
			best = [q, along + a.distance_to(q)]
		along += a.distance_to(b)
	return best


## The places of the lane between two places in the snow, the shorter way round.
static func _along(a: Vector3, b: Vector3) -> Array[Vector2]:
	var from := _onto(a)
	var to := _onto(b)
	var all := 0.0
	var starts := []
	for i in RING.size():
		starts.append(all)
		all += RING[i].distance_to(RING[(i + 1) % RING.size()])
	var ahead := fposmod(float(to[1]) - float(from[1]), all)
	var way := 1.0 if ahead <= all * 0.5 else -1.0
	var far := ahead if way > 0.0 else all - ahead
	var corners := []
	for i in RING.size():
		var d := fposmod((float(starts[i]) - float(from[1])) * way, all)
		if d < far: corners.append([d, RING[i]])
	corners.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var list: Array[Vector2] = [from[0]]
	for c: Array in corners: list.append(c[1])
	list.append(to[0])
	return list


static func _walk(legs: Array[Dictionary], p: Vector2) -> void:
	# the side fences stand in one line with the south wall. It jumps on top, and down on the other side
	var last: Vector3 = legs[-1].to
	if (last.z - Porch.Z0) * (p.y - Porch.Z0) < 0.0:
		var x := lerpf(last.x, p.x, (Porch.Z0 - last.z) / (p.y - last.z))
		var way := signf(p.y - last.z)
		legs.append({"to": on_snow(Vector2(x, Porch.Z0 - way * 0.55)), "hop": false})
		legs.append({"to": Vector3(x, floor_at(x, Porch.Z0), Porch.Z0), "hop": true})
		legs.append({"to": on_snow(Vector2(x, Porch.Z0 + way * 0.65)), "hop": true})
	legs.append({"to": on_snow(p), "hop": false})


static func from_fence(w: StringName) -> Array[Dictionary]:
	var p: Vector2 = FENCE[w]
	var end := foot(w)
	var lane: Vector2 = _onto(end)[0]
	var legs: Array[Dictionary] = [{"to": Vector3(p.x, floor_at(p.x, p.y), p.y), "hop": true}, {"to": on_snow(p + (lane - p).normalized() * 0.75), "hop": true}]
	_walk(legs, lane)
	legs.append({"to": end, "hop": false})
	legs.append({"to": spot(w).origin, "hop": true})
	return legs


static func to_fence(w: StringName) -> Array[Dictionary]:
	var legs := from_fence(w)
	legs.pop_back()
	legs.reverse()
	legs[0].hop = true
	return legs


## From anywhere in the snow over the nearest fence.
static func home(p: Vector3) -> Array[Dictionary]:
	var best := WINDOWS[0]
	for w in WINDOWS: if p.distance_to(foot(w)) < p.distance_to(foot(best)): best = w
	var legs: Array[Dictionary] = [{"to": p, "hop": false}]
	for q in _along(p, foot(best)): _walk(legs, q)
	var out := to_fence(best)
	for i in range(1, out.size()): legs.append(out[i])
	return legs


static func between(a: StringName, b: StringName) -> Array[Dictionary]:
	var legs: Array[Dictionary] = [{"to": foot(a), "hop": true}]
	for p in _along(foot(a), foot(b)): _walk(legs, p)
	legs.append({"to": foot(b), "hop": false})
	legs.append({"to": spot(b).origin, "hop": true})
	return legs


static func length(legs: Array[Dictionary]) -> float:
	var sum := 0.0
	for i in range(1, legs.size()): sum += (legs[i].to as Vector3).distance_to(legs[i - 1].to)
	return sum


static func sees(eye: Vector3, p: Vector3) -> bool:
	var b := Plan.BOUNDS
	if not b.has_point(Vector2(eye.x, eye.z)): return true
	var d := p - eye
	var tx := ((b.end.x if d.x > 0.0 else b.position.x) - eye.x) / d.x if absf(d.x) > 0.001 else INF
	var tz := ((b.end.y if d.z > 0.0 else b.position.y) - eye.z) / d.z if absf(d.z) > 0.001 else INF
	var q := eye + d * minf(tx, tz)
	for w: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[w]
		if not Shell.is_outer(o) or o.kind == "front" or w == &"bath_north" or (o.run == "x") != (tz < tx) or signf(o.at) != signf(q.z if tz < tx else q.x): continue
		var a := q.x if tz < tx else q.z
		if a > float(o.from) - 0.25 and a < float(o.to) + 0.25 and q.y > float(o.sill) - 0.3 and q.y < float(o.head) + 0.25: return true
	return false


## Boxes for flowers, now full of snow, outside of the five windows. A cat fits on top.
static func boxes(under: Node3D) -> void:
	var k := Kit.new()
	var wood := Garden.mat(&"oak", PorchMake.WOOD, 0.14)
	var dark := Garden.mat(&"oak", PorchMake.DARK, 0.35)
	var white := PorchMake.snow()
	for w in WINDOWS:
		var o: Dictionary = Plan.OPENINGS[w]
		var wide := Shell.width(o) - 0.06
		var y := float(o.sill) - 0.012
		k.frame = Shell.frame(o)
		const BACK := -0.352
		var deep := LEDGE + BACK
		# The visible boards must also hold a cat that jumps from the garden.
		Kit.solid(under, Vector3(wide, 0.17, deep), k.frame * Kit.put(0, y - 0.09, BACK - deep * 0.5), &"wood", null, World.L_WORLD)
		for i in 2: k.box(Vector3(wide, 0.082, 0.022), Vector3(0, y - 0.045 - 0.086 * i, -LEDGE + 0.011), wood, 0.003)
		for s: float in [-1.0, 1.0]: k.box(Vector3(0.022, 0.168, deep), Vector3(s * (wide * 0.5 - 0.011), y - 0.088, BACK - deep * 0.5), wood, 0.003)
		k.box(Vector3(wide - 0.04, 0.02, deep - 0.02), Vector3(0, y - 0.160, BACK - deep * 0.5), dark, 0.002)
		var n := maxi(2, roundi(wide / 0.7))
		for i in n:
			var x := wide * ((i + 0.5) / n - 0.5)
			k.rod(Vector3(x, y - 0.172, -LEDGE + 0.05), Vector3(x, y - 0.41, -0.305), 0.011, dark)
			k.box(Vector3(0.03, 0.018, LEDGE - 0.32), Vector3(x, y - 0.178, -(LEDGE + 0.29) * 0.5), dark, 0.002)
		PorchMake.cushion(k, Vector3(wide - 0.03, 0.045, deep + 0.03), Kit.put(0, y - 0.022, BACK - deep * 0.5 + 0.006), white, wide * 7.0)
	k.build(under, "WindowBoxes", Kit.HERE, false)

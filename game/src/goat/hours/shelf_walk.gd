class_name ShelfWalk
extends RefCounted
## Loose things on a board that hop towards its edge with every hoof, until they fall without a touch.
##   walk.beat(cat, seconds since the last one)      walk.look()  once in a tick

const REACH := 1.4
const HOP := Vector2(0.40, 0.36) ## metres per second towards the edge, and up: about three centimetres
const MOST := 12
const FAR := 0.44                ## an edge that is farther away is no edge

var fallen := 0
var hops := 0
var _ways := {}                  ## id of a prop -> [place where it was measured, direction (ZERO = none)]
var _walked := {}                ## id -> true: it moves because of the hoofs
var _near: Array[Prop] = []
var _next := 0.0


func forget() -> void:
	_ways.clear()
	_walked.clear()
	_near.clear()


## The things on boards near the cat. Not through a wall, not the floor, nothing that somebody holds.
func _find(cat: Cat) -> void:
	_near.clear()
	var c := cat.global_position
	var room := Plan.room_at(c)
	for p in Props.all:
		if not is_instance_valid(p): continue
		var d := p.global_position - c
		if d.x * d.x + d.z * d.z > REACH * REACH or d.y < 0.22 or d.y > 2.5: continue
		if p.room != room or p.carried or p.is_broken or p.freeze or p.mass > 3.0: continue
		_near.append(p)
		if _near.size() >= 30: break


## Measures one new thing, so no tick has much to do.
func look(cat: Cat) -> void:
	for p in _near:
		if not is_instance_valid(p): continue
		var w: Array = _ways.get(p.get_instance_id(), [])
		if not w.is_empty() and (w[0] as Vector3).distance_squared_to(p.global_position) < 0.02: continue
		_ways[p.get_instance_id()] = [p.global_position, _edge(cat, p)]
		return


## The way to the nearest edge with free air behind it.
func _edge(cat: Cat, p: Prop) -> Vector3:
	var b := p.global_position + Vector3.UP * 0.03
	var least := FAR
	var best := Vector3.ZERO
	for i in 8:
		var way := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		var d := 0.06
		while d < least:
			var q := b + way * d
			if cat.ray(q, q + Vector3.DOWN * 0.12).is_empty(): break
			d += 0.06
		if d >= least or not cat.ray(b + Vector3.UP * 0.01, b + Vector3.UP * 0.01 + way * (d + 0.12)).is_empty(): continue
		least = d
		best = way
	return best


## One hoof comes down.
func beat(cat: Cat, now: float) -> void:
	if now > _next:
		_next = now + 0.2
		_find(cat)
	var n := 0
	for p in _near:
		if not is_instance_valid(p) or p.is_broken or p.carried or p.linear_velocity.length_squared() > 0.03: continue
		var w: Array = _ways.get(p.get_instance_id(), [])
		if w.is_empty() or w[1] == Vector3.ZERO: continue
		p.touch(&"cat")
		p.linear_velocity = (w[1] as Vector3) * HOP.x * randf_range(0.7, 1.2) + Vector3.UP * HOP.y * randf_range(0.8, 1.1)
		p.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1)) * 0.6
		_walked[p.get_instance_id()] = true
		hops += 1
		n += 1
		if n >= MOST: return


## True once for each thing that has walked over its edge.
func fell(p: Node) -> bool:
	if not _walked.erase(p.get_instance_id()): return false
	fallen += 1
	return true

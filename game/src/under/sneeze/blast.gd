extends RefCounted
## Who flies when a cat sneezes, and how fast. Everything in a cone ahead of the nose: loose things by their weight and by how much wind they catch, and the group "under_blow", which does what it likes with it.

const HALF := 35.0               ## degrees to each side
const REACH := Vector2(2.5, 7.0) ## metres, for the smallest and for the greatest
const FASTEST := 9.0             ## metres per second of a thing that weighs nothing
const WIND := 170.0              ## newton seconds for each square metre right before the nose
const LEAST_UP := 0.42           ## radians: from the floor the cat always gets a little upwards, or it would only slide
const MOST := 40                 ## things in one go
const AFAR := 2.5                ## metres from which on a machine was started from afar
const AGAIN := 20.0              ## seconds until the same machine counts again


# --- where the nose points ---

## The cat points it, and the player who looks down lowers it. A limp cat points wherever it points.
static func nose_of(cat: Cat) -> Vector3:
	match cat.mode:
		Cat.Mode.FLOP: return -cat.stunt.limp.global_basis.z.normalized()
		Cat.Mode.CLIMB, Cat.Mode.GLIDE, Cat.Mode.RIDE: return -cat.global_basis.z.normalized()
	var down := lowered(cat.camera.pitch if cat.camera else CatCamera.RESTING)
	return (cat.ahead() * cos(down) + Vector3.DOWN * sin(down)).normalized()


## Radians that the nose points down. In the usual view it points straight ahead, and the lowest view is not quite the floor between the paws.
static func lowered(pitch: float) -> float:
	if pitch > CatCamera.RESTING: return remap(pitch, CatCamera.RESTING, CatCamera.LOWEST, 0.0, 1.40)
	return remap(pitch, CatCamera.HIGHEST, CatCamera.RESTING, -0.75, 0.0)


## And there goes the cat: exactly the other way. On a floor never flatter than LEAST_UP, from a wall away from it.
static func back_of(cat: Cat, nose: Vector3) -> Vector3:
	if cat.mode == Cat.Mode.CLIMB and not cat.climbing.is_empty(): return ((cat.climbing.normal as Vector3) + Vector3.UP * 0.45).normalized()
	var stands := cat.mode in [Cat.Mode.GROUND, Cat.Mode.RIDE] or cat.mode == Cat.Mode.FLOP and cat.stunt.limp.on_floor or cat.mode == Cat.Mode.LEAP and float(cat.jump.get("ready", 1.0)) < 1.0
	if not stands: return -nose
	var up := maxf(asin(clampf(-nose.y, -1.0, 1.0)), LEAST_UP)
	var flat := Vector3(-nose.x, 0.0, -nose.z)
	flat = flat.normalized() if flat.length() > 0.02 else -cat.ahead()
	return flat * cos(up) + Vector3.UP * sin(up)


static func mouth_of(cat: Cat) -> Vector3:
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	return m.mouth().origin if m else cat.global_position + Vector3.UP * 0.2 + cat.ahead() * 0.2


# --- the blast ---

## Returns {reach, things, machines, afar, afar_at}.
static func go(cat: Cat, from: Vector3, way: Vector3, power: float) -> Dictionary:
	var r := {"reach": lerpf(REACH.x, REACH.y, clampf((power - 0.25) / 0.75, 0.0, 1.0)), "things": 0, "machines": 0, "afar": false, "afar_at": from}
	if is_instance_valid(cat.holding):
		var mouth := cat.get_node_or_null(^"Mouth") as CatMouth
		if mouth: mouth.drop(way * 3.0 * power)
	for p in Props.near(from, r.reach + 0.8):
		if r.things >= MOST: break
		if p.carried or p.is_broken: continue
		var dv := speed_of(cat, p, from, way, power, r.reach)
		if dv.length() < 0.12: continue
		var size := p.look.box.size
		var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * size.length() * 0.10
		p.shove(p.center() + off, dv * p.mass, &"cat")
		r.things += 1
	for n: Node in cat.get_tree().get_nodes_in_group(&"under_blow"):
		if not n is Node3D or not n.has_method(&"blown") or not (n as Node3D).is_visible_in_tree(): continue
		var at: Variant = reached(_box_of(n), from, way, r.reach)
		if at == null or _hidden(cat, from, at, n): continue
		var far := from.distance_to(at)
		n.call(&"blown", from, way, power * weaker(far, r.reach))
		r.machines += 1
		var now := Time.get_ticks_msec() / 1000.0
		if far > AFAR and not r.afar and now - float(n.get_meta(&"sneezed_at", -1e9)) > AGAIN:
			n.set_meta(&"sneezed_at", now)
			r.afar = true
			r.afar_at = at
	return r


static func weaker(far: float, reach: float) -> float: return lerpf(1.0, 0.30, clampf(far / reach, 0.0, 1.0))


## The speed that a thing gets, ZERO when it is not in the cone or something stands before it.
static func speed_of(cat: Cat, p: Prop, from: Vector3, way: Vector3, power: float, reach: float) -> Vector3:
	var box := p.global_transform * p.look.box
	var at: Variant = reached(box, from, way, reach)
	if at == null or _hidden(cat, from, p.center(), p): return Vector3.ZERO
	var out := p.center() - from
	out = (out.normalized() * 0.6 + way * 0.4).normalized() if out.length() > 0.02 else way
	out.y = maxf(out.y, 0.22)                             # it lies on something: the wind gets below it
	var s := p.look.box.size
	var side := (p.global_basis.orthonormalized().inverse() * out).abs()
	var area := s.y * s.z * side.x + s.x * s.z * side.y + s.x * s.y * side.z
	var wind := power * weaker(from.distance_to(at), reach)
	var v := minf(WIND * area / maxf(p.mass, 0.001), FASTEST / (1.0 + 0.45 * p.mass))
	v = maxf(v, 3.5 if p.mass < 0.15 else 3.0 / (1.0 + 0.45 * p.mass))          # flat things lie low, but they are light, and heavy ones at least move
	return out.normalized() * v * wind


## The nearest place of a box that the cone meets, or null.
static func reached(box: AABB, from: Vector3, way: Vector3, reach: float) -> Variant:
	if box.has_point(from): return from
	var most := cos(deg_to_rad(HALF))
	var d := 0.05
	while d < reach + 0.3:
		var q := (from + way * d).clamp(box.position, box.end)
		var to := q - from
		var far := to.length()
		if far <= reach and (far < 0.10 or to.dot(way) / far > most): return q
		d += 0.30
	return null


static func _hidden(cat: Cat, from: Vector3, at: Vector3, who: Node) -> bool:
	var h := cat.ray(from, from.lerp(at, 0.97))
	if h.is_empty(): return false
	var c := h.collider as Node
	return not (c == who or who.is_ancestor_of(c) or c.is_ancestor_of(who) or who.get_parent() == c.get_parent() and who.get_parent().is_in_group(&"under_blow"))


## All that belongs to a machine. It may tell its own box: metadata "blow_box", an AABB in the world, or it is small and a point is enough.
static func _box_of(n: Node3D) -> AABB:
	if n.has_meta(&"blow_box"): return n.get_meta(&"blow_box")
	var all := AABB(n.global_position, Vector3.ZERO)
	var first := true
	var list: Array[Node] = [n]
	list.append_array(n.find_children("*", "VisualInstance3D", true, false).slice(0, 24))
	for v in list:
		if not v is VisualInstance3D or v is Light3D or v is Decal: continue
		var b := (v as VisualInstance3D).global_transform * (v as VisualInstance3D).get_aabb()
		all = b if first else all.merge(b)
		first = false
	return all

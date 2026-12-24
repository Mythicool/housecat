class_name CatClimb
extends RefCounted
## Holds on to a surface with the claws: curtains, posts of a cat tree, the fir tree, the leg of a person.
##
## How to make a thing climbable: put its body (StaticBody3D, AnimatableBody3D ... on the layers world, furniture, props or human)
## or an Area3D (on the layer interact) into the group "climbable". The metadata "surf" chooses the sound of the claws.
## An Area3D can be walked through and still be climbed, which is right for a curtain. The thing may move, the cat goes with it.
## The signal Cat.clawed tells the thing how hard the claws pull.
##
## cat.climbing for the animation: normal, up and side (metres per second), reach (0..1 inside one pull of the paws), surf, body.

const UP := 0.62                 ## metres per second
const DOWN := 0.85
const SIDE := 0.4
const PULLS := 2.7               ## pulls of the paws per second
const SLIP := 0.045              ## a cat that hangs still slides down slowly
const BODY_MASK := World.SOLID | World.L_PROPS | World.L_HUMAN

var cat: Cat
var on: CollisionObject3D
var _p := Vector3.ZERO           ## place on the thing, in its own space
var _n := Vector3.BACK           ## normal, in its own space
var _reach := 0.0
var _still := 0.0
var _known: Array[Node3D] = []
var _has_areas := false
var _known_at := -9999
var _body_ray := PhysicsRayQueryParameters3D.new()
var _area_ray := PhysicsRayQueryParameters3D.new()


func _init(of: Cat) -> void:
	cat = of
	_body_ray.collision_mask = BODY_MASK
	_area_ray.collision_mask = World.L_INTERACT | World.SOLID
	_area_ray.collide_with_bodies = false
	_area_ray.collide_with_areas = true


## All climbable things that stand near enough to matter. The list is made again twice a second.
func known() -> Array[Node3D]:
	var now := Engine.get_physics_frames()
	if now - _known_at < 30: return _known
	_known_at = now
	_known.clear()
	_has_areas = false
	for n in cat.get_tree().get_nodes_in_group(&"climbable"):
		if not n is Node3D: continue
		if n is Area3D: _has_areas = true
		if (n as Node3D).global_position.distance_squared_to(cat.global_position) < 16.0: _known.append(n)
	return _known


static func is_climbable(b: Object) -> bool:
	return b is Node and ((b as Node).is_in_group(&"climbable") or (b as Node).get_parent() != null and (b as Node).get_parent().is_in_group(&"climbable"))


## A line test that only answers when the first thing on the line can be climbed.
func feel(a: Vector3, b: Vector3) -> Dictionary:
	_body_ray.from = a
	_body_ray.to = b
	var h := cat.space.intersect_ray(_body_ray)
	if not h.is_empty() and is_climbable(h.collider): return h
	known()
	if not _has_areas: return {}
	_area_ray.from = a
	_area_ray.to = b if h.is_empty() else (h.position as Vector3)
	var skip: Array[RID] = []
	for i in 4:
		_area_ray.exclude = skip
		var t := cat.space.intersect_ray(_area_ray)
		if t.is_empty(): return {}
		if is_climbable(t.collider): return t
		skip.append(t.rid)
	return {}


## The things that the cat holds. Jumps may touch them.
func held() -> Array[RID]:
	var list: Array[RID] = []
	if cat.mode == Cat.Mode.CLIMB and is_instance_valid(on): list.append(on.get_rid())
	return list


## Where a jump from the wall starts: a little away from it, so the body is free.
func foothold() -> Vector3:
	return cat.global_position + cat.global_basis.y * 0.08


func let_go() -> void:
	on = null
	cat.climbing = {}


func grab(s: CatFinder.Spot) -> void:
	on = s.body as CollisionObject3D
	if on == null or not on.is_inside_tree():        # it broke or was taken away while the cat was on its way
		_fall_off()
		return
	var t := on.global_transform.affine_inverse()
	_p = t * s.now()
	_n = (t.basis * s.normal).normalized()
	_reach = 0.0
	_still = 0.0
	cat.mode = Cat.Mode.CLIMB
	cat.ground_move.halt()
	_pull(0.8)
	Bus.cat_did.emit(&"climb", on)
	tick(0.0)


func tick(dt: float) -> void:
	if not is_instance_valid(on) or not on.is_inside_tree():
		_fall_off()
		return
	var x := on.global_transform
	var p := x * _p
	var n := (x.basis * _n).normalized()
	if n.y > 0.75:                                   # it has fallen over: now it is a floor
		cat.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), p)
		let_go()
		cat.mode = Cat.Mode.GROUND
		return
	var b := CatLeap.on_wall(n)
	var up := -b.z
	var right := b.x
	var w := cat.stick
	var move := Vector2.ZERO
	if w.length() > 0.15:
		_still = 0.0
		var was := int(_reach * 2.0)
		_reach = fposmod(_reach + PULLS * 0.5 * clampf(w.length(), 0.4, 1.0) * (1.25 if cat.running else 1.0) * dt, 1.0)
		if int(_reach * 2.0) != was: _pull(0.4 + 0.5 * maxf(w.y, 0.0))
		var beat := 0.35 + 1.3 * pow(sin(fposmod(_reach * 2.0, 1.0) * PI), 2.0)          # the body moves in pulls, the mean is 1
		var hurry := (0.5 if cat.sneaking else 1.35 if cat.zooming else 1.2 if cat.running else 1.0) * cat.full_pace()
		move = Vector2(w.x * SIDE, w.y * (UP if w.y > 0.0 else DOWN)) * beat * hurry
	else:
		_still += dt
		move.y = -SLIP * smoothstep(0.3, 1.2, _still)
	if move.y < 0.0 and _reach_floor(p, n):
		if cat.mode != Cat.Mode.CLIMB: return
		move.y = 0.0                                 # no room to step off
	if move.y > 0.0 and _over_the_top(p, n, up): return
	var q := p + (right * move.x + up * move.y) * dt
	var h := _hold_at(q, n, (right * move.x + up * move.y).normalized())
	if h.is_empty():
		h = _hold_at(p + right * move.x * dt, n, right * signf(move.x)) if absf(move.x) > 0.01 else {}
		if h.is_empty(): h = _hold_at(p, n, Vector3.ZERO)
		move = Vector2.ZERO
		if h.is_empty():
			_fall_off()
			return
	elif absf(h.normal.y) < 0.75 and _head_room(h.position, h.normal, up) < 0.0:
		h = {"position": p, "normal": n, "collider": on}
		move = Vector2.ZERO
	on = h.collider
	var t := on.global_transform.affine_inverse()
	_p = t * (h.position as Vector3)
	_n = (t.basis * (h.normal as Vector3)).normalized()          # only the drawn body turns softly, see below
	n = (on.global_basis * _n).normalized()
	b = CatLeap.on_wall(n)
	# the head leans a little to where the cat goes
	var lean := Basis(n, -clampf(w.x, -1.0, 1.0) * 0.45 * (1.0 - 0.5 * absf(w.y)))
	cat.global_transform = Transform3D(cat.global_basis.orthonormalized().slerp(lean * b, 1.0 - exp(-14.0 * dt)) if dt > 0.0 else b, h.position)
	cat.yaw = atan2(n.x, n.z)
	cat.speed = move.y
	cat.side = move.x
	cat.turn = 0.0
	cat.ground = n
	cat.floor_surf = World.surface(on, &"fabric")
	cat.climbing = {"normal": n, "up": move.y, "side": move.x, "reach": _reach, "surf": cat.floor_surf, "body": on}


## The climbable surface at a place, also around the corner of a square post.
func _hold_at(q: Vector3, n: Vector3, way: Vector3) -> Dictionary:
	var h := feel(q + n * 0.1, q - n * 0.12)
	if not h.is_empty() or way == Vector3.ZERO: return h
	var over := q + way * 0.03 - n * 0.02
	return feel(over, over - way * 0.12)


## How much space the head has above. Negative: it touches something.
func _head_room(p: Vector3, n: Vector3, up: Vector3) -> float:
	var a := p + n * 0.06
	var h := cat.ray(a, a + up * 0.24)
	return 1.0 if h.is_empty() or is_climbable(h.collider) else a.distance_to(h.position) - 0.23


## Is the floor just below? Then the cat steps off, unless something stands close in front of the wall. The jump key works there too.
func _reach_floor(p: Vector3, n: Vector3) -> bool:
	var a := p + n * 0.12
	var h := cat.ray(a, a + Vector3.DOWN * 0.16, World.SOLID | World.L_PROPS)
	if h.is_empty() or h.normal.y < 0.8: return false
	var flat := Vector3(n.x, 0.0, n.z).normalized()
	var mid := Vector3(p.x, h.position.y + CatArc.BALL_UP, p.z) + flat * 0.1
	if not cat.ray(mid, mid + flat * 0.17).is_empty(): return true
	let_go()
	cat.leap.step_off(Transform3D(Basis(Vector3.UP, atan2(flat.x, flat.z)), Vector3(p.x, h.position.y, p.z) + flat * 0.2), 0.22)
	return true


## At the upper end the cat pulls itself onto what is there: a shelf, the platform of a cat tree, even when it sticks out.
func _over_the_top(p: Vector3, n: Vector3, up: Vector3) -> bool:
	var flat := Vector3(n.x, 0.0, n.z).normalized()
	var a := p + n * 0.05
	var lid := cat.ray(a, a + up * 0.3)
	var ends := feel(p + up * 0.13 + n * 0.1, p + up * 0.13 - n * 0.12).is_empty()
	if lid.is_empty() and not ends: return false
	var inside := p - flat * (CatFinder.INSET if lid.is_empty() else -0.02)
	var top := cat.ray(inside + Vector3.UP * 0.62, inside + Vector3.UP * 0.02, World.SOLID | World.L_PROPS)
	if top.is_empty() or top.normal.y < 0.82: return false
	var y: float = top.position.y
	var edge := 0.0
	if not lid.is_empty():                           # it sticks out over the cat: look for its edge
		while edge < 0.5 and not cat.ray(Vector3(p.x, y + 0.04, p.z) + flat * (edge + 0.03), Vector3(p.x, y - 0.03, p.z) + flat * (edge + 0.03)).is_empty(): edge += 0.03
		if edge >= 0.5: return false
	var at := Vector3(p.x, y, p.z) + flat * (edge - CatFinder.INSET)
	var s := cat.finder.on_top(p, at, top.collider, -flat, false)
	if s == null: return false
	s.kind = &"catch"
	s.normal = flat
	if not cat.finder.over_edge(s, p + n * CatArc.BALL_UP, edge > 0.05): return false
	let_go()
	cat.leap.hang(s, 0.1 if edge > 0.05 else 0.0, 0.34)
	return true


## The jump key while climbing. Forward: a leap up the surface. Else away from it, to a place in the view if there is one.
func jump_off() -> void:
	var n := cat.global_basis.y
	var flat := Vector3(n.x, 0.0, n.z).normalized()
	var p := cat.global_position
	var look := cat.view_dir()
	var s: CatFinder.Spot = cat.finder.choose(foothold()) if cat.stick.y > -0.3 else null
	if s:
		cat.leap.leave_wall(s)
		return
	if cat.stick.y > 0.3:
		_pull(1.0)
		var q := p + (-cat.global_basis.z) * 0.32
		var h := feel(q + n * 0.12, q - n * 0.15)
		var free := cat.ray(p + n * CatArc.BALL_UP, q + n * CatArc.BALL_UP).is_empty()          # no board between here and there
		if free and not h.is_empty() and _head_room(h.position, h.normal, -cat.global_basis.z) >= 0.0:
			var to := Transform3D(CatLeap.on_wall(h.normal), h.position)
			cat.leap.scramble(to, h.collider, h.normal)
			return
	let_go()
	var away := Vector3(look.x, 0.0, look.z).normalized()
	if cat.stick.length() > 0.3: away = (flat * maxf(-cat.stick.y, 0.35) + cat.global_basis.x * cat.stick.x).normalized()
	if away.dot(flat) < 0.2: away = (away + flat * (0.5 - away.dot(flat))).normalized()
	cat.global_position = p + n * 0.06
	cat.yaw = atan2(-away.x, -away.z)
	cat.leap.fall(away * 2.3, 3.0)
	cat.yaw = atan2(-away.x, -away.z)
	Bus.cat_did.emit(&"jump", null)


func _fall_off() -> void:
	var n := cat.global_basis.y
	let_go()
	cat.leap.fall(Vector3(n.x, 0.0, n.z) * 0.6, 0.0)


func _pull(strength: float) -> void:
	var at := cat.global_position - cat.global_basis.z * 0.13
	cat.clawed.emit(on, at, strength)
	Sfx.play(&"claw_" + World.surface(on, &"fabric"), at, linear_to_db(clampf(strength, 0.1, 1.0)))
	World.noise(at, 0.05 + 0.06 * strength, &"claws", cat)

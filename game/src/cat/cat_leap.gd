class_name CatLeap
extends RefCounted
## Everything without a floor: the crouch before a jump, the way through the air, falls, landings, and pulling up at an edge.
##
## cat.jump tells the animation what goes on:
##   kind    up, down, level (to a chosen place), hop (free), pounce, catch (front paws take an edge), cling (claws in a curtain or a post),
##           kick (the paws push off from a wall: only in the zoomies, or when a hop meets a wall)
##   ready   0..1 the crouch before the jump. For "down" the front paws slide down the edge in this time
##   t       0..1 the way through the air (0 while it still crouches)
##   from, to, height (highest point above from), time (seconds in the air)
## A fall without a jump has an empty cat.jump and the pose "fall". cat.air_left tells when the paws touch down.

const HOP := 0.32                ## height of a free hop, metres
const HANG := 0.2                ## the origin hangs this far below an edge that the front paws hold
const TERMINAL := 11.0
const TAP := 0.15                ## seconds: who holds the jump key longer than this on a bed wants to bounce
const KICK_FROM := 2.4           ## speed into a wall that is enough to kick off from it, metres per second

var cat: Cat
var arc: CatArc
var spot: CatFinder.Spot
var kind: StringName = &""
var coyote := 0.0                ## a jump is still allowed for this long after the cat ran over an edge
var recover_time := 0.15
var _in_air := false
var _wait := 0.0
var _wait_all := 0.1
var _t := 0.0
var _basis := Basis.IDENTITY     ## how the cat was turned when it left the floor or the wall
var _shift := Vector3.ZERO       ## from the start of the arc to the paws. Not zero when the cat leaves a wall
var _v := Vector3.ZERO           ## flat speed of a free fall
var _vy := 0.0
var _top := 0.0                  ## highest point since the paws left the floor
var _floor_y := 0.0              ## where they left it
var _still := 0.0                ## seconds of a fall in which nothing moved
var _prey: Node
var _let: Array[RID] = []        ## the thing that the cat has just let go, it may touch the paws on the way
var _hold := 0.0                 ## GLIDE: seconds of hanging before the pull
var _pull := 0.3
var _start := Transform3D.IDENTITY
var _hang := Transform3D.IDENTITY
var _via := Vector3.ZERO
var _end := Transform3D.IDENTITY


func _init(of: Cat) -> void:
	cat = of


func reset() -> void:
	coyote = 0.0
	_v = Vector3.ZERO
	_vy = 0.0
	_top = cat.global_position.y
	cat.recover = 0.0
	cat.air_left = 0.0


func tick(dt: float) -> void:
	match cat.mode:
		Cat.Mode.LEAP:
			if _in_air: _fly(dt)
			else: _gather(dt)
		Cat.Mode.FALL: _fall(dt)
		Cat.Mode.GLIDE: _slide_over(dt)


# --- starting ---

## The jump key.
func start() -> void:
	if cat.mode == Cat.Mode.CLIMB:
		cat.climb.jump_off()
		return
	var from_air := cat.mode == Cat.Mode.FALL
	var flat := _v if from_air else cat.ground_move.vel
	var s := cat.finder.choose(cat.global_position + flat * 0.05)
	if s: go(s)
	else: hop()
	if from_air: _launch()


func is_hopping() -> bool:
	return cat.mode == Cat.Mode.LEAP and kind == &"hop"


## Jumps to a chosen place.
func go(s: CatFinder.Spot, as_kind: StringName = &"") -> void:
	spot = s
	kind = as_kind
	if kind == &"":
		if s.kind != &"land": kind = s.kind
		elif s.rise > 0.1: kind = &"up"
		elif s.rise < -0.1: kind = &"down"
		else: kind = &"level"
	var w := 0.08 + 0.07 * clampf(s.rise, 0.0, 1.72)
	if kind == &"down": w = 0.1 + 0.1 * minf(-s.rise, 1.5)
	if cat.ground_move.vel.length() > 2.4: w *= 0.65
	_prepare(w)


## A jump without a place to go: up and along the motion.
func hop() -> void:
	spot = null
	kind = &"hop"
	_prepare(0.06)


## Onto a low thing right in front. False when there is no room.
func onto(p: Vector3, body: Object, dir: Vector3) -> bool:
	var s := cat.finder.on_top(cat.global_position, p + dir * 0.05, body, dir)
	if s == null: return false
	go(s)
	return true


## Down from an edge: first the front paws slide down, then the cat lets go.
func climb_down(dir: Vector3) -> void:
	var s := cat.finder.below(cat.global_position, dir)
	if s: go(s, &"down")
	else: fall(dir * 1.3, 0.5)


## The jump at the end of a stalk: fast and flat.
func pounce(p: Vector3, prey: Node) -> bool:
	var s := cat.finder.on_floor(cat.global_position, p)
	if s == null: return false
	_prey = prey
	spot = s
	kind = &"pounce"
	_prepare(0.05)
	return true


func _prepare(w: float) -> void:
	if spot and kind != &"pounce" and _on_spring(): w = maxf(w, TAP)
	_wait = w
	_wait_all = w
	_in_air = false
	_let = []
	coyote = 0.0
	cat.mode = Cat.Mode.LEAP
	var to := spot.now() if spot else cat.global_position + cat.ground_move.vel * 0.35
	cat.jump = {"kind": kind, "from": cat.global_position, "to": to, "t": 0.0, "height": 0.0, "time": 0.0, "ready": 0.0}


func _gather(dt: float) -> void:
	_wait -= dt
	var face := cat.wish if spot == null else spot.now() - cat.global_position
	face.y = 0.0
	if face.length() < 0.06: face = Vector3.ZERO
	cat.ground_move.glide(dt, face, 0.0 if spot == null else 8.0)
	if cat.mode != Cat.Mode.LEAP: return
	cat.jump.ready = clampf(1.0 - _wait / _wait_all, 0.0, 1.0)
	cat.crouch = move_toward(cat.crouch, maxf(cat.crouch, 0.55), dt * 9.0)
	if _wait > 0.0: return
	if spot and _on_spring() and cat.listening() and Input.is_action_pressed(&"jump"):          # on a bed the key is held to bounce, and tapped to jump to the mark
		spot = null
		kind = &"hop"
	_launch()


func _on_spring() -> bool: return CatBounce.of(cat.floor_body) >= CatBounce.FUN


func _launch() -> void:
	var feet := cat.global_position
	_t = 0.0
	_top = feet.y
	cat.skid = 0.0
	cat.jump.ready = 1.0
	if spot and not cat.finder.way_from(spot, feet, kind == &"pounce"):
		spot = cat.finder.look_now(feet) if kind != &"pounce" else null
		if spot == null: kind = &"hop"
	Bus.cat_did.emit(&"pounce" if kind == &"pounce" else &"jump", spot.body if spot else null)
	Sfx.play(&"jump", feet, linear_to_db(clampf(0.3 + 0.3 * (spot.rise if spot else 0.2), 0.2, 1.0)))
	if spot == null: _launch_hop(feet)
	else: _take_off(feet)


func _take_off(feet: Vector3) -> void:
	arc = spot.arc
	_t = 0.0
	_top = feet.y
	_shift = feet - arc.from
	_in_air = true
	_basis = cat.global_basis.orthonormalized()
	cat.air_left = arc.time
	cat.mode = Cat.Mode.LEAP
	cat.jump.merge({"kind": kind, "from": feet, "to": arc.to, "height": arc.height, "time": arc.time}, true)


func _launch_hop(feet: Vector3) -> void:
	var flat := cat.ground_move.vel if cat.mode != Cat.Mode.FALL else _v
	if cat.wish.length() > 0.2 and flat.length() < 1.2: flat = cat.wish * 1.2
	var up := sqrt(2.0 * CatArc.G * (HOP + 0.02 * flat.length()))
	var time := 2.0 * up / CatArc.G
	fall(flat, up)
	kind = &"hop"
	cat.jump = {"kind": kind, "from": feet, "to": feet + flat * time, "t": 0.0, "height": HOP, "time": time, "ready": 1.0}


# --- on the way to a place ---

func _fly(dt: float) -> void:
	_t += dt
	var goal := hang_point(spot) if spot.kind == &"catch" else spot.now()
	var p := arc.at(minf(_t, arc.time)) + (goal - arc.to) * arc.share(_t)
	_top = maxf(_top, p.y)
	if _something_at(p):
		var v := arc.velocity(_t)
		var hit := cat.finder.blocker()
		if not hit.is_empty() and absf(hit.normal.y) < 0.5 and CatStunt.is_wall(instance_from_id(hit.collider_id)): cat.stunt.meet_wall(hit.normal, -v.dot(hit.normal))
		fall(Vector3(v.x, 0.0, v.z) * -0.15, minf(v.y, 0.0))
		return
	if _t >= arc.time:
		_arrive(goal)
		return
	var u := _t / arc.time
	p += _shift * (1.0 - smoothstep(0.0, 0.3, u))
	var way := arc.to - arc.from
	var face := atan2(-way.x, -way.z) if u < 0.5 and Vector2(way.x, way.z).length() > 0.1 else spot.yaw
	cat.yaw = rotate_toward(cat.yaw, face, 15.0 * dt)
	var b := Basis(Vector3.UP, cat.yaw)
	if _basis.y.y < 0.95: b = _basis.slerp(b, smoothstep(0.0, 0.4, u))
	if spot.kind != &"land": b = b.slerp(on_wall(spot.normal), smoothstep(0.55, 1.0, u))
	cat.global_transform = Transform3D(b, p)
	cat.velocity = arc.velocity(_t)
	cat.speed = Vector2(cat.velocity.x, cat.velocity.z).length()
	cat.side = 0.0
	cat.jump.t = u
	cat.jump.to = goal
	cat.air_left = arc.time - _t


## Something came into the way after the jump was chosen: a door, a person.
func _something_at(p: Vector3) -> bool:
	var but := _let.duplicate()
	if spot.kind == &"cling" and spot.body is CollisionObject3D: but.append((spot.body as CollisionObject3D).get_rid())
	return cat.finder.is_blocked(p, but)


func _arrive(goal: Vector3) -> void:
	var v := arc.velocity(arc.time)
	match spot.kind:
		&"cling":
			cat.climb.grab(spot)
			cat.jump = {}
		&"catch": hang(spot, 0.14, 0.36)
		_:
			cat.global_position = goal
			var flat := Vector3(v.x, 0.0, v.z)
			var keep := cat.wish.length() > 0.3 and cat.wish.normalized().dot(flat.normalized()) > 0.5
			var most := 3.6 if absf(spot.rise) < 0.25 and (cat.running or cat.zooming) else 0.6      # a running cat runs on over low things
			cat.ground_move.start_with((flat * 0.9).limit_length(most) if keep else Vector3.ZERO)
			if kind == &"pounce": Bus.cat_did.emit(&"pounce_hit", _prey if is_instance_valid(_prey) else null)
			touch_down(-v.y, _top - goal.y, spot.body)
	_prey = null


# --- falling ---

## The cat has walked or slid over an edge.
func slip_off(flat: Vector3, sink: float) -> void:
	var up := 0.9 if (cat.running or cat.zooming) and flat.length() > 2.2 else 0.0      # a running cat jumps off, it does not tumble
	fall(flat, up - sink)
	coyote = 0.1


func fall(flat: Vector3, up: float) -> void:
	cat.mode = Cat.Mode.FALL
	cat.jump = {}
	kind = &"fall"
	spot = null
	coyote = 0.0
	_v = Vector3(flat.x, 0.0, flat.z)
	_vy = up
	_t = 0.0
	_still = 0.0
	_top = cat.global_position.y
	_floor_y = _top
	cat.air_left = maxf(2.0 * up / CatArc.G, 0.15)       # a first guess, _fall knows it better in the next tick
	cat.lift = 0.0
	cat.skid = 0.0
	cat.at_edge = false
	cat.yaw = cat.global_basis.get_euler().y if absf(cat.global_basis.z.y) < 0.9 else cat.yaw


## Gravity in a free fall. A charm makes it weaker, and so does turning over.
func pull() -> float:
	return CatArc.G * lerpf(1.0, 0.45, clampf(cat.light_bones, 0.0, 1.0)) * (CatSpin.FLOAT if cat.stunt.spin.on else 1.0)


func _fall(dt: float) -> void:
	_t += dt
	coyote -= dt
	if kind == &"hop" and _vy > 1.0 and _t > 0.05 and _t < 0.14 and not Input.is_action_pressed(&"jump"): _vy *= 0.82      # a short press makes a small hop
	_vy = maxf(_vy - pull() * dt, -TERMINAL)
	if cat.wish.length() > 0.2 and not cat.stunt.spin.steers():
		var most := maxf(_v.length(), 1.3)
		_v = (_v + cat.wish * 5.0 * dt).limit_length(most)
		cat.yaw = rotate_toward(cat.yaw, atan2(-cat.wish.x, -cat.wish.z), 3.0 * dt)
	# a cat always turns to its feet
	var now := cat.global_basis.orthonormalized()
	cat.global_basis = now.slerp(Basis(Vector3.UP, cat.yaw), 1.0 - exp(-13.0 * dt)).orthonormalized()
	cat.velocity = _v + Vector3.UP * _vy
	var into := _v
	var before := cat.global_position
	cat.move_and_slide()
	cat.stunt.feel_walls(into)
	var p := cat.global_position
	_still = _still + dt if _t > 0.1 and p.distance_squared_to(before) < 0.000002 else 0.0
	_top = maxf(_top, p.y)
	_v = Vector3(cat.velocity.x, 0.0, cat.velocity.z)
	if cat.is_on_wall() and (_vy > -2.0 and p.y > _floor_y + 0.05 if kind == &"hop" else _vy > -5.0 and _t > 0.03) and cat.stunt.spin.off() < 2.0:
		var n := cat.get_wall_normal()
		n = Vector3(n.x, 0.0, n.z).normalized()
		if -into.dot(n) > KICK_FROM and kick_off(n, into): return
	if cat.is_on_ceiling():
		if _vy > 1.5: Sfx.impact(&"fur", &"wood", _vy * 0.6, p + Vector3.UP * 0.15, 0.4)
		_vy = minf(_vy, -0.2)
	cat.speed = _v.dot(cat.ahead())
	cat.turn = 0.0
	cat.crouch = move_toward(cat.crouch, 0.0, dt * 4.0)
	var under := cat.ray(p + Vector3.UP * 0.05, p + Vector3.DOWN * 4.0, World.SOLID | World.L_PROPS)
	var deep := 4.0 if under.is_empty() else p.y - float(under.position.y)
	cat.air_left = (_vy + sqrt(_vy * _vy + 2.0 * pull() * maxf(deep, 0.0))) / pull()
	if not cat.jump.is_empty():
		cat.jump.t = minf(_t / float(cat.jump.time), 1.0)
		if not under.is_empty(): cat.jump.to = under.position
	if cat.is_on_floor() and _vy <= 0.0:
		var hit := -_vy
		var free := kind == &"pop" or cat.stunt.by != &""               # speed from outside runs out slowly
		cat.ground_move.start_with(_v * (0.97 if free else (0.85 if cat.wish.length() > 0.2 else 0.35)), free)
		touch_down(hit, _top - p.y, under.collider if not under.is_empty() else null)
	elif _still > 0.2:
		# wedged, as behind a leaning cushion: what does not fall any more has landed. Over a gap it goes back to the last good place
		_still = 0.0
		if deep < 0.15: touch_down(0.5, 0.0, under.collider)
		else: cat.teleport(cat._safe[-1].origin, cat.yaw)
	elif _vy < 1.5 and _t > 0.04 and cat.stunt.spin.off() < 0.6: _try_edge()
	if _t > 4.0: cat.teleport(cat.global_position + Vector3.UP * 0.1, cat.yaw)


## A limp cat has its bones again: a tiny hop onto its paws, with all its speed.
func pop(flat: Vector3) -> void:
	fall(flat, 1.25)
	kind = &"pop"
	coyote = 0.2


## The teeth pull a falling cat.
func tug(dv: Vector3) -> void:
	_v += Vector3(dv.x, 0.0, dv.z)
	_vy += dv.y


## Seconds since the paws had something to push against.
func flight() -> float: return _t


## The speed over the floor that the cat has in the air now.
func flat_speed() -> Vector3:
	if cat.mode == Cat.Mode.FALL: return _v
	return Vector3(cat.velocity.x, 0.0, cat.velocity.z)


## The speed over the floor at the end of the way, also when a jump has just arrived: for what the cat lands on.
func landing_speed() -> Vector3:
	var v := arc.velocity(arc.time) if spot and arc else _v
	return Vector3(v.x, 0.0, v.z)


## Something helps or hinders the cat in a free fall: metres per second more.
func push(v: Vector3) -> void:
	if cat.mode != Cat.Mode.FALL: return
	_v += Vector3(v.x, 0.0, v.z)
	_vy += v.y


## Almost made it: the front paws catch the edge in front of the cat.
func _try_edge() -> void:
	var fwd := cat.ahead()
	if cat.wish.dot(fwd) < 0.2 and _v.dot(fwd) < 0.25: return
	var p := cat.global_position
	var a := p + fwd * 0.17
	var h := cat.ray(a + Vector3.UP * 0.36, a + Vector3.UP * 0.05)
	if h.is_empty() or h.normal.y < 0.82: return
	var y: float = h.position.y
	var low := Vector3(p.x, y - 0.012, p.z)
	var face := cat.ray(low, low + fwd * 0.3)
	if face.is_empty() or absf(face.normal.y) > 0.4: return
	var n := Vector3(face.normal.x, 0.0, face.normal.z).normalized()
	var s := cat.finder.on_top(p, Vector3(face.position.x, y, face.position.z) - n * CatFinder.INSET, h.collider, -n, false)
	if s == null: return
	s.normal = n
	s.kind = &"catch"
	var near := y - p.y < 0.14
	if not cat.finder.over_edge(s, p + Vector3.UP * CatArc.BALL_UP, not near): return
	hang(s, 0.0 if near else 0.08, 0.2 if near else 0.32)


## The paws push off from a wall. into: flat speed of the cat towards the wall. False when there is no wall for the paws.
func kick_off(n: Vector3, into: Vector3) -> bool:
	if not cat.stunt.may_kick(n): return false
	var p := cat.global_position
	for y: float in [0.12, 0.45]:
		if cat.ray(p + Vector3.UP * y, p + Vector3.UP * y - n * (Cat.NOSE + 0.12)).is_empty(): return false
	if not cat.ray(p + Vector3.UP * 0.1, p + Vector3.UP * 0.8).is_empty(): return false
	var out := into.bounce(n)
	if cat.wish.dot(n) > 0.3: out = cat.wish * into.length()
	var speed := clampf(into.length() * 0.8, 2.9, 4.6)
	fall(out.normalized() * speed, 3.3 + 0.35 * cat.stunt.kicks)          # from wall to wall it gets higher
	cat.stunt.kicked(n)
	kind = &"kick"
	_basis = Basis(Vector3.UP, cat.yaw)
	var time := 2.0 * _vy / CatArc.G
	cat.jump = {"kind": kind, "from": p, "to": p + _v * time, "t": 0.0, "height": 0.35, "time": time, "ready": 1.0}
	cat.global_basis = cat.global_basis.slerp(on_wall(n), 0.6).orthonormalized()
	cat.yaw = atan2(-out.x, -out.z)
	World.noise(p, 0.2, &"kick", cat)
	Sfx.play(&"kick_wall", p)
	if cat.camera: cat.camera.kick(0.15)
	Bus.cat_did.emit(&"wall_kick", null)
	return true


## Paws on a floor again. fall_speed: metres per second downwards. height: how far the cat came down.
func touch_down(fall_speed: float, height: float, on: Object = null) -> void:
	if cat.stunt.lands(fall_speed, height, on): return
	cat.mode = Cat.Mode.GROUND
	cat.basis = Basis(Vector3.UP, cat.yaw)
	cat.ground_move.arrive()
	cat.jump = {}
	cat.air_left = 0.0
	cat.velocity = Vector3.ZERO
	cat.recover = 1.0
	recover_time = clampf(0.09 + 0.032 * fall_speed, 0.12, 0.36) if kind != &"pop" else 0.08
	cat.keep_jump_key(recover_time)
	var surf := World.surface(on, cat.floor_surf)
	cat.floor_surf = surf
	var soft := 0.4 if surf == &"carpet" or surf == &"fabric" else 1.0
	var heavy := clampf(sqrt(cat.heaviness()), 0.5, 3.0)
	var loud := clampf((0.02 + 0.17 * maxf(height, 0.0)) * heavy, 0.02, 0.5 * maxf(heavy, 1.0)) * soft
	World.noise(cat.global_position, loud, &"land", cat)
	Sfx.play(&"land_" + surf, cat.global_position, linear_to_db(clampf(loud * 2.0, 0.05, 1.0)))
	if cat.camera and fall_speed * heavy > 3.8: cat.camera.kick(clampf((fall_speed * heavy - 3.8) * 0.09, 0.0, 0.5) * soft)
	cat.landed.emit(fall_speed, height)
	Bus.cat_did.emit(&"land", on as Node)


# --- pulling up at an edge, and other short ways that are not a jump ---

## Basis of a cat on a wall: the back points away from the wall, the nose up.
static func on_wall(n: Vector3) -> Basis:
	var up := (Vector3.UP - n * n.y)
	up = up.normalized() if up.length() > 0.05 else Vector3.FORWARD
	return Basis(up.cross(n), n, -up).orthonormalized()


static func edge_of(s: CatFinder.Spot) -> Vector3:
	return s.now() + s.normal * CatFinder.INSET


## Where a jump to a high edge ends: in front of the wall, with the paws at the edge.
static func hang_point(s: CatFinder.Spot) -> Vector3:
	return edge_of(s) + s.normal * 0.09 + Vector3.DOWN * HANG


## The front paws hold the edge of s for some time, then the cat pulls itself up.
func hang(s: CatFinder.Spot, hold: float, pull: float) -> void:
	spot = s
	kind = &"catch"
	cat.mode = Cat.Mode.GLIDE
	cat.jump = {}
	cat.ground_move.halt()
	_t = 0.0
	_hold = hold
	_pull = pull
	_start = cat.global_transform
	var e := edge_of(s)
	_hang = Transform3D(on_wall(s.normal), e + s.normal * 0.015 + Vector3.DOWN * HANG)
	if hold <= 0.0: _hang = _start
	_via = e + s.normal * 0.03 + Vector3.UP * 0.06
	_end = Transform3D(Basis(Vector3.UP, atan2(s.normal.x, s.normal.z)), s.now())
	Sfx.play(&"claw_" + s.surf, e)
	World.noise(e, 0.08, &"claws", cat)
	cat.clawed.emit(s.body, e, 0.6)


## From a climbed surface to a floor.
func step_off(to: Transform3D, time: float) -> void:
	spot = null
	kind = &"off"
	cat.mode = Cat.Mode.GLIDE
	_t = 0.0
	_hold = 0.0
	_pull = time
	_start = cat.global_transform
	_hang = _start
	_via = (_start.origin + to.origin) * 0.5
	_end = to


## A quick leap up along a climbed surface.
func scramble(to: Transform3D, body: Object, n: Vector3) -> void:
	step_off(to, 0.2)
	kind = &"scramble"
	_via += n * 0.05
	spot = CatFinder.Spot.new()
	spot.kind = &"cling"
	spot.hold(body, to.origin)
	spot.normal = n


## From a climbed surface through the air to a place.
func leave_wall(s: CatFinder.Spot) -> void:
	var held := cat.climb.held()
	go(s)
	_let = held
	cat.climb.let_go()
	_take_off(cat.global_position)


func _slide_over(dt: float) -> void:
	_t += dt
	if spot: _end.origin = spot.now()
	if _t < _hold:
		cat.global_transform = _start.interpolate_with(_hang, smoothstep(0.0, 1.0, minf(_t / 0.09, 1.0)))
		cat.climbing = {"normal": _hang.basis.y, "up": 0.0, "side": 0.0, "reach": 0.0, "surf": spot.surf, "body": spot.body}
		if cat.stick.y < -0.5 or cat.sneaking and cat.stick.y < 0.1:
			cat.climbing = {}
			fall(_hang.basis.y * 0.8, 0.0)              # the player lets go
		return
	var u := clampf((_t - _hold) / _pull, 0.0, 1.0)
	var s := smoothstep(0.0, 1.0, u)
	var a := _hang.origin.lerp(_via, s)
	var b := _via.lerp(_end.origin, s)
	var basis := _hang.basis.orthonormalized().slerp(_end.basis, smoothstep(0.3, 1.0, u))
	var at := a.lerp(b, s)
	var but: Array[RID] = []
	if spot and spot.body is CollisionObject3D: but.append((spot.body as CollisionObject3D).get_rid())
	if cat.finder.is_run_through(at + basis.y * CatArc.BALL_UP, but):        # a door or a person came into the way
		cat.climbing = {}
		fall(_hang.basis.y * 0.8, 0.0)
		return
	cat.global_transform = Transform3D(basis, at)
	cat.climbing = {"normal": basis.y, "up": 1.0, "side": 0.0, "reach": u, "surf": spot.surf if spot else cat.floor_surf, "body": spot.body if spot else null}
	if u < 1.0: return
	cat.climbing = {}
	if kind == &"scramble":
		cat.climb.grab(spot)
		return
	cat.yaw = _end.basis.get_euler().y
	cat.ground_move.halt()
	touch_down(0.6, 0.0, spot.body if spot else null)

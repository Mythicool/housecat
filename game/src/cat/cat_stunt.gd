class_name CatStunt
extends RefCounted
## Everything a sensible cat would not do: it is thrown, lets go of all its bones, turns over in the air, and rides on things that move.
##   cat.launch(v, by, spin)          a spring, a toaster or a swinging lamp throws it
##   cat.flop()                       no bones (Cat.Mode.FLOP). The same key or the jump key puts it back on its feet
##   cat.ride(on, at, how)            it sits in or on a thing that moves (Cat.Mode.RIDE) until the jump key, or until the thing calls cat.get_off(v, by)
##
## A thing that can be ridden is any Node3D. All of these are optional:
##   steer(cat, stick, dt)            in every tick, stick: x right, y ahead
##   get_off(cat) -> Vector3          the jump key: the speed that the cat takes along, a jump upwards is added
##   ride_words() -> String           what the screen says for the jump key

const FASTEST := 11.0            ## metres per second. Faster than that a small ball goes through a thin wall
const HOP_OFF := 2.9             ## speed upwards of a cat that jumps off a ride
const SAME_WALL := 0.15          ## seconds without a touch after which a wall is a new one
const SOFTEST := 0.8             ## metres per second into a wall that count as a hit

signal landed_badly(fall_speed: float, height: float, off: float)          ## not on the paws, on something hard. off: how far the cat was turned over, radians. See NineLives

## Things that hang in the air and can be jumped at. Each is asked with the jump key: func(cat) -> Vector3, the speed that brings the cat there, or ZERO.
static var catchers: Array[Callable] = []

var cat: Cat
var by: StringName = &""         ## what threw the cat last, until its paws are down again
var on: Node3D                   ## what it rides on
var at := Transform3D.IDENTITY   ## the place of the paws, in the space of on
var how: StringName = &"loaf"    ## the pose while it rides
var spin: CatSpin                ## turning over in the air
var limp: CatFlop                ## the real body of a cat without bones
var _was := Vector3.INF
var _squirm := 0.0               ## seconds until a limp cat may wriggle again
var _bowled := 0
var kicks := 0                   ## walls in this flight
var row := 0                     ## bounces without a floor in between
var _wall := Vector3.ZERO        ## the last of them
var _rng := RandomNumberGenerator.new()
var _touched: Array = []         ## [normal, seconds since the last touch] of the walls that the flying or limp cat has just met
var _hits: Array = []            ## [normal, speed] that nobody has heard of yet


func _init(of: Cat) -> void:
	cat = of
	spin = CatSpin.new(of)
	limp = CatFlop.new(of)
	cat.add_child(limp)


## Somebody else moves the cat now: a hand, a teleport.
func stop() -> void:
	on = null
	by = &""
	spin.reset()
	_get_real()


## Out of the limp body, whatever comes now.
func _get_real() -> void:
	if limp.freeze: return
	limp.halt()
	cat.collision_layer = World.L_CAT


## In every tick, before the body moves.
func before(dt: float) -> void:
	for i in range(_touched.size() - 1, -1, -1):
		_touched[i][1] += dt
		if _touched[i][1] > SAME_WALL: _touched.remove_at(i)
	spin.tick(dt)
	if cat.mode == Cat.Mode.GROUND:
		by = &""
		if kicks > 0 or row > 0: _new_flight()
	elif cat.ground_move.slides: cat.ground_move.end_slide()


## The paws are about to touch a floor. True: something else happens instead of a landing.
func lands(fall_speed: float, height: float, what: Object) -> bool:
	var soft := CatBounce.of(what)
	var clean := spin.off() <= deg_to_rad(CatSpin.CLEAN)
	var first := soft > CatBounce.FUN and fall_speed > 1.0 and cat.has_meta(&"first_bounce")          # so that everybody finds out what a sofa can do (Hud)
	if first: cat.remove_meta(&"first_bounce")
	if soft > 0.0 and clean and (first or fall_speed > 1.2 and cat.wants_jump()):
		_bounce(what, soft, fall_speed, 0.12 if first else 0.95)          # the first one goes straight up, so that the cat comes down on the sofa again
		return true
	if clean:
		_new_flight()
		return false
	if soft <= 0.0: landed_badly.emit(fall_speed, height, spin.off())
	var v := cat.leap.flat_speed() * 0.8
	Bus.trick.emit(&"splat", "Splat", 15, cat.global_position)
	World.noise(cat.global_position, clampf(0.1 + fall_speed * 0.05, 0.1, 0.5), &"land", cat)
	_go_limp(v + (Vector3.DOWN * fall_speed if soft > 0.0 else Vector3.UP * minf(fall_speed * 0.22, 1.3)), spin.whirl() * 0.4)
	return true


# --- thrown ---

func launch(v: Vector3, who: StringName, turns: Vector2) -> void:
	cat.squeeze.let_go()
	v = v.limit_length(FASTEST)
	if cat.mode == Cat.Mode.FLOP:            # a sack flies like a sack
		by = who
		limp.linear_velocity = v
		limp.angular_velocity += cat.global_basis * Vector3(turns.x, 0.0, turns.y) + cat.global_basis.x * 4.0
		limp.sleeping = false
		limp.lies = 0.0                          # or the next tick takes the speed away again, because it lay still
		if cat.camera: cat.camera.kick(clampf(v.length() * 0.03, 0.05, 0.3))
		Bus.cat_launched.emit(who, v)
		return
	cat.acts.stop()
	cat.climb.let_go()
	on = null
	cat.leap.fall(Vector3(v.x, 0.0, v.z), v.y)
	by = who
	spin.give(turns)
	if cat.camera: cat.camera.kick(clampf(v.length() * 0.03, 0.05, 0.3))
	Bus.cat_launched.emit(who, v)


# --- without bones ---

func flop_key() -> void:
	if cat.mode == Cat.Mode.SQUEEZE:
		cat.squeeze.out(&"flop")
		return
	if cat.mode == Cat.Mode.FLOAT and cat.floating.takes(&"flop"): return
	if cat.mode == Cat.Mode.FLOP: rise()
	else: flop()


func flop() -> void:
	if cat.mode == Cat.Mode.FLOP or cat.mode == Cat.Mode.CARRIED: return
	var v := cat.velocity
	match cat.mode:
		Cat.Mode.GROUND: v = cat.ground_move.vel
		Cat.Mode.CLIMB, Cat.Mode.GLIDE: v = cat.global_basis.y * 0.9
		Cat.Mode.LEAP: if cat.jump.is_empty() or float(cat.jump.ready) < 1.0: v = cat.ground_move.vel
	var w := spin.whirl() * 0.7
	var flat := Vector3(v.x, 0.0, v.z)
	var fast := flat.length()
	if fast > 0.3: w += Vector3.UP.cross(flat / fast) * minf(fast * 1.5, 8.0)      # head over heels
	if fast > 1.5: w += Vector3.UP * _rng.randf_range(4.0, 8.0) * (1.0 if _rng.randf() < 0.5 else -1.0)      # and round like a curling stone
	if cat.mode == Cat.Mode.GROUND:
		if fast > 1.5: v.y = minf(0.35 * fast, 1.7)
		else: w += cat.global_basis.z * _rng.randf_range(6.0, 9.0) * (1.0 if _rng.randf() < 0.5 else -1.0)       # it keels over
	else: w += cat.global_basis.z * _rng.randf_range(-2.0, 2.0)
	_go_limp(v, w)


func _go_limp(v: Vector3, w: Vector3) -> void:
	cat.squeeze.let_go()
	var at := _trunk()
	cat.acts.stop()
	cat.climb.let_go()
	on = null
	cat.jump = {}
	cat.climbing = {}
	cat.leap.coyote = 0.0
	cat.ground_move.halt()
	cat.finder.forget()
	spin.reset()
	cat.mode = Cat.Mode.FLOP
	cat.collision_layer = 0
	_bowled = 0
	kicks = 0
	limp.start(at, v, w)
	_follow()
	cat.reset_physics_interpolation()
	Sfx.play(&"flop", cat.global_position)
	Bus.cat_did.emit(&"flop", null)


## The cat hangs on its teeth (CatBite): the bones go, the speed stays.
func hang_on(v: Vector3) -> void:
	if cat.mode != Cat.Mode.FLOP and cat.mode != Cat.Mode.CARRIED: _go_limp(v, Vector3.ZERO)


## Middle and turn of the trunk, as it is drawn now.
func _trunk() -> Transform3D:
	var x := cat.global_transform.orthonormalized() * Transform3D(Basis(spin.q), CatMotionAir.MID - spin.q * CatMotionAir.MID)
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	if m == null: return x * Transform3D(Basis.IDENTITY, CatFlop.CORE)
	var q := m.rig.hips.slerp(m.rig.chest, 0.5)
	return x * Transform3D(Basis(q), (m.rig.hips_at + m.rig.chest_at) * 0.5 + q * (CatFlop.CORE - CatMotionAir.MID))


func tick(dt: float) -> void:
	_wriggle(dt)
	limp.tick(dt)
	_follow()
	cat.velocity = limp.linear_velocity
	cat.speed = cat.velocity.dot(cat.ahead())
	cat.side = 0.0
	cat.turn = 0.0
	cat.skid = 0.0
	cat.crouch = move_toward(cat.crouch, 0.0, dt * 5.0)
	_count_bowled(limp.struck, limp.lies > 0.4)


## The stick moves a limp cat a little, like a caterpillar that does not want to: small hops, and it rolls about.
func _wriggle(dt: float) -> void:
	_squirm -= dt
	if _squirm > 0.0 or cat.wish.length() < 0.3 or not limp.on_floor or limp.linear_velocity.length() > 1.0: return
	_squirm = _rng.randf_range(0.30, 0.42)
	limp.sleeping = false
	limp.lies = 0.0
	limp.linear_velocity += cat.wish * 0.95 + Vector3.UP * 0.95
	limp.angular_velocity += Vector3.UP.cross(cat.wish) * 2.4 + limp.global_basis.z * _rng.randf_range(-3.0, 3.0) + Vector3.UP * _rng.randf_range(-1.2, 1.2)
	Sfx.play(&"land_fabric", cat.global_position, -14.0, 1.4)


## The cat is where its limp body is: the floor is one radius below.
func _follow() -> void:
	var nose := -limp.global_basis.z
	if Vector2(nose.x, nose.z).length() > 0.4: cat.yaw = atan2(-nose.x, -nose.z)
	cat.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), limp.global_position + Vector3.DOWN * CatFlop.THICK)


## Bones back. On a floor a small hop puts it on its paws and it goes on as fast as it was, in the air it falls like any cat.
func rise() -> void:
	if cat.mode != Cat.Mode.FLOP: return
	var c := limp.global_position
	var v := limp.linear_velocity
	var flat := Vector3(v.x, 0.0, v.z)
	_count_bowled(limp.struck, true)
	limp.halt()
	cat.collision_layer = World.L_CAT
	if flat.length() > 1.2: cat.yaw = atan2(-flat.x, -flat.z)
	var floor_here := cat.ray(c, c + Vector3.DOWN * 0.26, World.SOLID | World.L_PROPS)
	var at := _room_at(c, c.y - Cat.RADIUS if floor_here.is_empty() else float(floor_here.position.y))
	cat.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), at)
	cat.reset_physics_interpolation()
	if floor_here.is_empty():
		cat.leap.fall(flat, v.y)
		return
	var roof := cat.ray(at + Vector3.UP * 0.05, at + Vector3.UP * (Cat.TALL + 0.1))
	if roof.is_empty(): cat.leap.pop(flat)
	else:
		cat.mode = Cat.Mode.GROUND
		cat.crouch = 1.0
		cat.ground_move.start_with(flat, true)
	Bus.cat_did.emit(&"pop", null)


## Where the ball of a standing cat fits, as near as possible. c: the middle of the limp body, which is never inside of something. y: height of the floor.
func _room_at(c: Vector3, y: float) -> Vector3:
	var ball := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = Cat.RADIUS - 0.006
	ball.shape = s
	ball.collision_mask = World.SOLID
	for far: float in [0.0, 0.05, 0.1, 0.16]:
		for k in (1 if far == 0.0 else 8):
			var p := Vector3(c.x + cos(k * PI / 4.0) * far, y, c.z + sin(k * PI / 4.0) * far)
			ball.transform.origin = p + Vector3.UP * (Cat.RADIUS + 0.002)
			if cat.space.intersect_shape(ball, 1).is_empty() and cat.ray(c, ball.transform.origin).is_empty(): return p
	return c + Vector3.DOWN * CatFlop.THICK


## After a belly slide.
func bowl(list: Dictionary) -> void:
	_bowled = 0
	_count_bowled(list, true)


## Three things or more in one go.
func _count_bowled(list: Dictionary, over: bool) -> void:
	if not over or list.size() <= _bowled: return
	if list.size() >= 3: Bus.trick.emit(&"bowling", "Bowled over %d" % list.size(), 12 * (list.size() - _bowled), cat.global_position)
	_bowled = list.size()


# --- trampolines ---

## The jump key is held, and what the paws touch is soft.
func _bounce(what: Object, soft: float, fall_speed: float, keep := 0.95) -> void:
	var v := CatBounce.up(fall_speed, soft, row)
	var flat := cat.leap.flat_speed() * keep
	if keep > 0.5 and cat.wish.length() > 0.2 and not spin.on: flat = flat.lerp(cat.wish * maxf(flat.length(), 1.7), 0.7)
	cat.jump_is_used()
	_new_flight(row + 1)
	cat.leap.fall(flat, v)
	cat.leap.kind = &"bounce"
	var m := cat.get_node_or_null(^"Motion") as CatMotion
	if m: m.squash(fall_speed)
	bounced(what, v, cat.global_position)


## The spring of a bed has thrown the cat up again, on its paws or limp.
func bounced(what: Object, v: float, at: Vector3) -> void:
	var soft := CatBounce.of(what)
	by = CatBounce.name_of(soft)
	if cat.mode == Cat.Mode.FLOP: row += 1
	CatBounce.shake(at, v)
	World.noise(at, clampf(v * 0.08, 0.2, 0.55), &"bounce", cat)
	Sfx.play(&"boing_big" if v > 5.4 else &"boing_soft", at)
	Sfx.play(&"land_fabric", at)
	if cat.camera: cat.camera.kick(0.1)
	Bus.cat_launched.emit(by, Vector3(cat.velocity.x, v, cat.velocity.z))
	Bus.trick.emit(&"bounce", {&"bed": "Bed", &"sofa": "Sofa", &"cushion": "Cushion"}[by], CatBounce.POINTS[clampi(row - 1, 0, 2)], at)


# --- walls ---

## Walls, doors and furniture. Loose things and people are none.
static func is_wall(o: Object) -> bool:
	return o is CollisionObject3D and not o is Prop and (o as CollisionObject3D).collision_layer & World.L_HUMAN == 0


## After a move through the air. coming: the speed before it.
func feel_walls(coming: Vector3) -> void:
	for i in cat.get_slide_collision_count():
		var c := cat.get_slide_collision(i)
		for j in c.get_collision_count():
			if absf(c.get_normal(j).y) < 0.5 and is_wall(c.get_collider(j)): meet_wall(c.get_normal(j), -coming.dot(c.get_normal(j)))


## The body touches a wall now. It counts once, for as long as the touch lasts.
func meet_wall(n: Vector3, hard: float) -> void:
	n = Vector3(n.x, 0.0, n.z).normalized()
	for t: Array in _touched:
		if n.dot(t[0]) < 0.7: continue
		t[1] = 0.0
		return
	_touched.append([n, 0.0])
	if hard > SOFTEST: _hits.append([n, hard])


## At the end of a tick, when a listener may do with the cat what it wants.
func tell_walls() -> void:
	if _hits.is_empty(): return
	var list := _hits
	_hits = []
	for h: Array in list: cat.hit_wall.emit(h[0], h[1])


## The paws may push off from another wall, or from the same one after a moment, four times in one flight.
func may_kick(n: Vector3) -> bool:
	return kicks < 4 and (kicks == 0 or n.dot(_wall) < 0.7 or cat.leap.flight() > 0.18)


func kicked(n: Vector3) -> void:
	_wall = n
	kicks += 1
	Bus.trick.emit(&"wall_kick", ["Wall kick", "Two walls", "Three walls", "Four walls"][kicks - 1], [25, 40, 60, 90][kicks - 1], cat.global_position)


## The jump key in the air: with a wall beside it the cat pushes off, however slow it is.
func _kick_key() -> bool:
	if cat.mode != Cat.Mode.FALL or cat.leap.coyote > 0.0 or cat.air_left < 0.12: return false
	var p := cat.global_position + Vector3.UP * 0.12
	var flat := cat.leap.flat_speed()
	for d: Vector3 in [cat.wish, flat, cat.ahead(), -cat.ahead(), cat.global_basis.x, -cat.global_basis.x]:
		if d.length() < 0.2: continue
		var h := cat.ray(p, p + d.normalized() * 0.26)
		if h.is_empty() or absf(h.normal.y) > 0.3: continue
		var n := Vector3(h.normal.x, 0.0, h.normal.z).normalized()
		if may_kick(n) and cat.leap.kick_off(n, (flat - n * flat.dot(n)) - n * maxf(-flat.dot(n), 3.4)): return true
	return false


## The paws were on something: walls and turns count from the beginning.
func _new_flight(of_row := 0) -> void:
	kicks = 0
	row = of_row
	spin.done = 0


# --- on something that moves ---

## The jump key, before the jump itself asks for it. True: it was used up here.
func takes_jump() -> bool:
	if cat.mode == Cat.Mode.SQUEEZE:
		cat.squeeze.out(&"jump")
		return true
	if cat.mode == Cat.Mode.FLOP:
		rise()
		return true
	if cat.mode == Cat.Mode.FLOAT:
		if not cat.floating.takes(&"jump"): cat.floating.hop_off()
		return true
	if _kick_key(): return true
	if cat.mode == Cat.Mode.GROUND and cat.may_jump() and _jump_at(): return true
	if cat.mode != Cat.Mode.RIDE: return false
	var v := Vector3.ZERO
	if is_instance_valid(on) and on.has_method(&"get_off"): v = on.call(&"get_off", cat)
	get_off(v + Vector3.UP * HOP_OFF, &"")
	return true


## The player looks at something that hangs there, near enough: the cat jumps at it.
func _jump_at() -> bool:
	for c in catchers:
		if not c.is_valid(): continue
		var v: Vector3 = c.call(cat)
		if v == Vector3.ZERO: continue
		cat.acts.stop()
		cat.yaw = atan2(-v.x, -v.z)
		cat.basis = Basis(Vector3.UP, cat.yaw)
		cat.leap.fall(v, v.y)
		Bus.cat_did.emit(&"jump", null)
		Sfx.play(&"jump", cat.global_position)
		return true
	return false


func ride(what: Node3D, place: Transform3D, pose: StringName) -> bool:
	if cat.mode == Cat.Mode.CARRIED or not is_instance_valid(what): return false
	cat.squeeze.let_go()
	cat.acts.stop()
	cat.climb.let_go()
	cat.jump = {}
	cat.ground_move.halt()
	spin.reset()
	_get_real()
	on = what
	at = place
	how = pose
	_was = Vector3.INF
	cat.mode = Cat.Mode.RIDE
	Bus.cat_did.emit(&"ride", what)
	return true


func get_off(v: Vector3, who: StringName) -> void:
	if cat.mode != Cat.Mode.RIDE: return
	var up := cat.global_position
	cat.global_transform = Transform3D(Basis(Vector3.UP, cat.yaw), up)
	if v == Vector3.ZERO:
		on = null
		cat.leap.fall(Vector3.ZERO, 0.0)
	else: launch(v, who, Vector2.ZERO)


func tick_ride(dt: float) -> void:
	if not is_instance_valid(on) or not on.is_inside_tree():
		get_off(Vector3.ZERO, &"")
		return
	if on.has_method(&"steer"): on.call(&"steer", cat, cat.stick, dt)
	if cat.mode != Cat.Mode.RIDE or not is_instance_valid(on): return                  # it threw the cat off
	cat.global_transform = (on.global_transform * at).orthonormalized()
	cat.yaw = cat.global_basis.get_euler().y
	var p := cat.global_position
	cat.velocity = Vector3.ZERO if _was == Vector3.INF else (p - _was) / dt
	_was = p
	cat.speed = 0.0
	cat.side = 0.0
	cat.turn = 0.0
	cat.skid = 0.0
	cat.crouch = move_toward(cat.crouch, 0.0, dt * 5.0)

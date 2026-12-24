class_name CatGround
extends RefCounted
## Everything on four paws: start, stop, turns that get wider with speed, slides on smooth floors, small steps, low roofs, walls and edges.
##
## The body turns first and the motion follows as far as the paws hold. On carpet they hold almost everything. On wood a running cat slides around the corner.

const SNEAK := 0.35              ## metres per second
const TROT := 1.8
const RUN := 5.0
const ZOOM := 7.0
const CRAWL := 1.2               ## under a low roof, 2.4 with the run key
const STEP := 0.072              ## edges up to this height are stepped over
const HOP := 0.21                ## things up to this height are hopped onto when the cat keeps pushing against them
const HEAD := 0.14               ## at this height the head meets a low board
const EDGE_PAUSE := 0.17         ## seconds at an edge before the cat goes down
const EDGE_ARRIVED := 0.6        ## the same, while the stick is still held from the way up. Else the cat would run straight over a small shelf
const SLIDE_FROM := 3.0          ## a belly slide needs this speed
const SLIDE_FAR := 4.0           ## and goes this many metres
const LEAN := 26.0               ## newtons of a cat that leans against a door

## How much the paws hold on each floor while the cat runs, metres per second².
const GRIP := {&"wood": 13.0, &"tile": 11.0, &"stone": 11.5, &"metal": 9.5, &"glass": 9.0, &"ceramic": 10.0, &"plastic": 11.5, &"paper": 8.5,
	&"carpet": 34.0, &"fabric": 32.0, &"plant": 24.0, &"skin": 28.0}

## A cat that is faster than its legs (thrown, back on its paws after a flop, at the end of a slide) loses this much speed, metres per second².
const ROLL_OUT := {&"wood": 4.2, &"tile": 3.6, &"stone": 4.0, &"metal": 3.4, &"glass": 3.2, &"ceramic": 3.6, &"plastic": 4.0, &"paper": 3.4,
	&"carpet": 8.0, &"fabric": 8.0, &"plant": 7.0, &"skin": 7.0}

## [speed, radians per second]
const TURNS := [[0.0, 11.5], [0.7, 11.0], [1.8, 9.0], [5.0, 6.2], [7.0, 5.4]]

var cat: Cat
var free := false                ## the speed came from outside. It runs out by friction, the legs do not brake it
var slides := false              ## flat on the belly
var slid := 0.0                  ## metres of this slide
var struck := {}                 ## things that were hit in it
var _brake := 3.0
var _key := 0.0
var vel := Vector3.ZERO          ## flat speed over the floor. A moving floor comes on top
var wall := Vector3.ZERO         ## normal of the thing that stopped the cat a moment ago
var blocked := 0.0               ## seconds of pushing straight against something
var touch_age := 9.0             ## seconds since the cat last ran into something, also when it gave way
var _wall_age := 9.0
var _wall_high := 0.09           ## where it was touched, above the paws. A low board is only there at the height of the head
var _face := Vector3.ZERO        ## where the body wants to point
var _go := 0.0                   ## 0..1, how much of the speed is wanted
var _edge := false
var _edge_drop := 0.0
var _edge_out := Vector3.ZERO
var _edge_wait := 0.0
var _just_up := false            ## the cat has come up here, and the stick has been held since then
var _sink := 0.0                 ## falling speed onto a floor that is only a little lower
var _on_step := false
var _beat := 0
var _hit := KinematicCollision3D.new()
var _nose := PhysicsShapeQueryParameters3D.new()
var _probed: Object              ## what the last probe has touched, and where
var _probed_at := Vector3.ZERO


func _init(of: Cat) -> void:
	cat = of
	var s := SphereShape3D.new()
	s.radius = 0.05
	_nose.shape = s
	_nose.collision_mask = World.SOLID


func halt() -> void:
	vel = Vector3.ZERO
	free = false
	wall = Vector3.ZERO
	_sink = 0.0
	_edge = false
	_edge_wait = 0.0
	blocked = 0.0
	cat.speed = 0.0
	cat.side = 0.0
	cat.turn = 0.0
	cat.skid = 0.0
	cat.lift = 0.0


## The cat has just come up or down to this place.
func arrive() -> void:
	_just_up = cat.wish.length() > 0.2


## The cat comes onto the floor with some speed. outside: not from its own legs.
func start_with(v: Vector3, outside := false) -> void:
	halt()
	free = outside
	vel = Vector3(v.x, 0.0, v.z)
	var fwd := cat.ahead()
	cat.speed = vel.dot(fwd)
	cat.side = vel.dot(Vector3(-fwd.z, 0.0, fwd.x))


func tick(dt: float) -> void:
	_key -= dt
	if not slides and cat.sneaking and (_key > 0.0 or cat.recover > 0.8) and vel.length() > SLIDE_FROM: _begin_slide()
	if slides:
		_slide(dt)
		return
	if cat.bite.braces(): _tug(dt)
	else:
		_intend(dt)
		if cat.mode != Cat.Mode.GROUND: return      # it went over an edge or hopped up
		_turn(dt)
		_drive(dt)
	if not _travel(dt): return                  # no floor any more
	_sense(dt)
	if not cat.acts.is_placed(): _keep_out(dt)
	if cat.mode == Cat.Mode.GROUND: _report(dt)


## The teeth hold something heavy: the face stays with it, and the legs push into any direction, mostly backwards. Without a wish the paws only hold as much as they can, and the thing drags the cat along.
func _tug(dt: float) -> void:
	_go = 0.0
	blocked = 0.0
	var to := cat.bite.anchor() - cat.global_position
	_face = Vector3(to.x, 0.0, to.z).normalized()
	var whirl := cat.bite.whirl_speed()
	if whirl != 0.0:
		cat.turn = move_toward(cat.turn, whirl, 40.0 * dt)
		cat.yaw = wrapf(cat.yaw + cat.turn * dt, -PI, PI)
		cat.basis = Basis(Vector3.UP, cat.yaw)
		vel = vel.move_toward(Vector3.ZERO, 14.0 * dt)
		cat.skid = move_toward(cat.skid, 0.5, dt * 6.0)
		return
	_turn(dt, 8.0)
	var goal := cat.wish * (3.2 if cat.running or cat.zooming else 1.5) * cat.full_pace()
	if cat.sneaking: goal *= 0.3
	var hold := 6.2 if goal != Vector3.ZERO else 4.2                 # newtons for each kilogram: less than the teeth hold, or the cat would tear itself off
	hold = lerpf(hold, 1.3, clampf(cat.slick, 0.0, 1.0))
	vel = vel.move_toward(goal, hold * dt)
	cat.skid = move_toward(cat.skid, 0.6 * cat.bite.strain, dt * 6.0)


# --- flat on the belly ---

func slide_key() -> void: _key = 0.12


func _begin_slide() -> void:
	if cat.is_busy() or not float(GRIP.get(cat.floor_surf, 14.0)) < 14.0: return
	slides = true
	slid = 0.0
	free = false
	struck.clear()
	cat.recover = 0.0
	var v := vel.length()
	_brake = v * v / (2.0 * SLIDE_FAR)
	vel *= 1.06
	Sfx.play(&"flop", cat.global_position, -6.0)
	Bus.cat_did.emit(&"slide", null)


## Legs apart, chin ahead. The stick steers a little, a wall, a carpet or the end of the speed stops it.
func _slide(dt: float) -> void:
	var v := vel.length()
	var smooth: float = GRIP.get(cat.floor_surf, 14.0)
	if v < 0.7 or slid > SLIDE_FAR * (1.6 + 0.7 * clampf(cat.slick, 0.0, 1.0)) or cat.acts.is_busy():
		end_slide()
		return
	var hold := (_brake if smooth < 14.0 else 14.0) * (1.0 - 0.8 * clampf(cat.slick, 0.0, 1.0))
	var dir := vel / v
	if cat.wish.length() > 0.2: dir = dir.rotated(Vector3.UP, clampf(dir.signed_angle_to(cat.wish.normalized(), Vector3.UP), -1.0, 1.0) * 1.5 * dt)
	vel = dir * maxf(v - hold * dt, 0.0)
	var yaw := rotate_toward(cat.yaw, atan2(-dir.x, -dir.z), 9.0 * dt)
	cat.turn = wrapf(yaw - cat.yaw, -PI, PI) / dt
	cat.yaw = yaw
	cat.basis = Basis(Vector3.UP, cat.yaw)
	cat.crouch = 1.0
	cat.skid = 1.0
	_go = 0.0
	var from := cat.global_position
	if not _travel(dt):
		end_slide()
		return
	slid += from.distance_to(cat.global_position)
	_sense(dt)
	cat.crouch = 1.0
	_keep_out(dt)
	cat.speed = vel.dot(cat.ahead())
	cat.side = 0.0


func end_slide() -> void:
	if not slides: return
	slides = false
	if cat.mode == Cat.Mode.GROUND: free = vel.length() > SNEAK
	var m := int(slid + 0.05)
	if m >= 1: Bus.trick.emit(&"slide", "Belly slide", 10 * m, cat.global_position)
	cat.stunt.bowl(struck)


## Turns the body and lets it roll out, without a wish. For the short crouch before a jump.
func glide(dt: float, face: Vector3, hold: float) -> void:
	_face = face
	_go = 0.0
	_turn(dt, 18.0)
	vel *= exp(-hold * dt)
	if not _travel(dt): return
	_sense(dt)
	_keep_out(dt)
	cat.speed = vel.dot(cat.ahead())


# --- what the cat wants, after walls and edges have had their say ---

func _intend(dt: float) -> void:
	var w := cat.acts.led_wish() if cat.acts.is_leading() else cat.wish
	_wall_age += dt
	touch_age += dt
	if cat.acts.is_still(): w = Vector3.ZERO
	_go = minf(w.length(), 1.0)
	_face = w
	if _go < 0.05:
		_go = 0.0
		_just_up = false
		blocked = 0.0
		_edge_wait = 0.0
		if cat.stalking: _face = cat.acts.stalk_face()
		return
	if vel.length() > 1.4 and _run_onto(): return
	w = _beside_wall(w, dt)
	if cat.mode != Cat.Mode.GROUND: return
	w = _beside_edge(w, dt)
	if cat.stalking: _face = cat.acts.stalk_face()


## A wall takes away the part of the wish that goes into it. So the cat turns and walks along instead of pressing its nose on it.
func _beside_wall(w: Vector3, dt: float) -> Vector3:
	if wall == Vector3.ZERO: return w
	if _wall_age > 0.1:
		var side := cat.global_position + Vector3.UP * _wall_high
		if w.dot(wall) >= 0.0 or cat.ray(side, side - wall * (Cat.RADIUS + 0.07)).is_empty() and _wall_age > 0.25:
			wall = Vector3.ZERO
			return w
	var into := -w.dot(wall)
	if into <= 0.0: return w
	var along := w + wall * into
	if along.length() > 0.4 * w.length():
		blocked = 0.0
		_go = along.length()
		_face = along
		return along
	var way := _way_round(w)
	if way != Vector3.ZERO:
		blocked = 0.0
		_face = way
		return way
	blocked += dt
	_go = 0.0
	if blocked > 0.13 and cat.wish.length() > 0.6 and not cat.sneaking and not cat.acts.is_leading() and _hop_up(w.normalized()): blocked = 0.0
	return w


## Something narrow is in the way, such as a chair leg or a corner: go past it on the free side.
func _way_round(w: Vector3) -> Vector3:
	var dir := w.normalized()
	var across := Vector3(-dir.z, 0.0, dir.x)
	var p := cat.global_position + Vector3.UP * _wall_high
	var best := Vector3.ZERO
	for s: float in ([1.0, -1.0] if cat.ahead().dot(across) >= 0.0 else [-1.0, 1.0]):
		var a := p + across * (s * 0.135)
		if not cat.ray(p, a).is_empty() or not cat.ray(a, a + dir * 0.3).is_empty(): continue
		best = (dir * 0.45 + across * s).normalized() * w.length()
		break
	return best


## A fast cat does not stop at a low thing. It hops onto it in time and runs on.
func _run_onto() -> bool:
	if cat.crouch > 0.3 or cat.recover > 0.2 or cat.sneaking or cat.stalking: return false
	var v := vel.length()
	var dir := vel / v
	var from := cat.global_position + Vector3.UP * (STEP + 0.02)
	var h := cat.ray(from, from + dir * (0.2 + v * 0.15), World.SOLID | World.L_PROPS)
	if h.is_empty():                 # the board of a low table is higher than that
		from.y = cat.global_position.y + HEAD
		h = cat.ray(from, from + dir * (0.2 + v * 0.15), World.SOLID | World.L_PROPS)
	if h.is_empty() or absf(h.normal.y) > 0.3 or dir.dot(h.normal) > -0.6 or h.collider is RigidBody3D or h.collider.has_method(&"shove"): return false
	var far := from.distance_to(h.position)
	var before := cat.global_position + dir * (far - 0.05)       # stairs begin with a small step. The paws walk up there
	if not cat.ray(before + Vector3.UP * 0.12, before + Vector3.UP * 0.02, World.SOLID | World.L_PROPS).is_empty(): return false
	return _hop_up(dir, far + 0.05)


## A thick book, the robot vacuum, a low box: up without a key.
func _hop_up(dir: Vector3, far := Cat.NOSE + 0.05) -> bool:
	var p := cat.global_position + dir * far
	var h := cat.ray(p + Vector3.UP * (HOP + 0.05), p + Vector3.UP * 0.04, World.SOLID | World.L_PROPS)
	if h.is_empty() or h.normal.y < 0.82 or h.position.y - cat.global_position.y > HOP: return false
	return cat.leap.onto(h.position, h.collider, dir)


## A slow cat stops with its paws at the edge. It walks along the edge, or goes down when the player keeps on.
func _beside_edge(w: Vector3, dt: float) -> Vector3:
	cat.at_edge = _edge and _edge_drop > 0.28
	if not cat.at_edge:
		_edge_wait = 0.0
		return w
	var out := w.dot(_edge_out)
	if out <= 0.0: return w
	if cat.running or cat.zooming: return w                 # over it in full run
	var along := w - _edge_out * out
	if along.length() > 0.6 * w.length():
		_edge_wait = 0.0
		_go = along.length()
		_face = along
		return along
	_go = 0.0
	if cat.sneaking or cat.stalking or cat.acts.is_leading(): return w      # a careful cat never goes over by itself
	if vel.length() < 0.5: _edge_wait += dt
	if _edge_wait > (EDGE_ARRIVED if _just_up else EDGE_PAUSE):
		_edge_wait = 0.0
		cat.leap.climb_down(w.normalized())
	return w


# --- motion ---

static func _table(t: Array, x: float) -> float:
	for i in range(1, t.size()):
		if x <= t[i][0]: return remap(maxf(x, t[i - 1][0]), t[i - 1][0], t[i][0], t[i - 1][1], t[i][1])
	return t[-1][1]


func top_speed(amount: float) -> float:
	var s := 0.25 + 0.9 * amount + 0.65 * amount * amount         # a third of the stick walks, the whole stick trots
	if cat.zooming: s = lerpf(s, ZOOM, amount)
	elif cat.running: s = lerpf(s, RUN, amount * amount * (3.0 - 2.0 * amount))
	if cat.crouch > 0.4: s = minf(s, lerpf(TROT, CRAWL, cat.crouch) * (2.0 if cat.running or cat.zooming else 1.0))
	if cat.sneaking or cat.stalking: s = SNEAK * lerpf(0.4, 1.0, amount)
	return s * cat.full_pace() * (1.0 - 0.7 * cat.recover)


func _turn(dt: float, most := 0.0) -> void:
	var goal := 0.0
	if _face.length_squared() > 0.0025:
		var off := wrapf(atan2(-_face.x, -_face.z) - cat.yaw, -PI, PI)
		var rate := maxf(_table(TURNS, vel.length()), most)
		goal = clampf(off * 14.0, -rate, rate)
	cat.turn = move_toward(cat.turn, goal, 170.0 * dt)
	cat.yaw = wrapf(cat.yaw + cat.turn * dt, -PI, PI)
	cat.basis = Basis(Vector3.UP, cat.yaw)


## The legs work along the body, the paws hold as much as the floor allows.
func _drive(dt: float) -> void:
	var fwd := cat.ahead()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var u := vel.dot(fwd)
	var w := vel.dot(right)
	var v := vel.length()
	var goal := 0.0
	if _go > 0.0:
		var c := fwd.dot(_face.normalized())
		if cat.stalking: c = 1.0
		var k := lerpf(-0.1, 0.5, smoothstep(0.2, 1.4, v))        # a standing cat turns first, a fast one brakes into the curve
		goal = top_speed(_go) * clampf((c + k) / (k + 0.75), 0.0, 1.0)
	if free and _run_out(v, goal, dt): return
	var push := clampf((goal - u) * 18.0, -lerpf(12.0, 36.0, smoothstep(1.8, 3.6, v)), 12.0 if v < 2.2 else 13.5)
	var hold := -w * 24.0
	var grip: float = GRIP.get(cat.floor_surf, 14.0)
	if cat.zooming: grip *= 0.8
	var most := lerpf(lerpf(48.0, grip, smoothstep(1.9, 3.2, v)), 1.3, clampf(cat.slick, 0.0, 1.0))
	var wanted := Vector2(push, hold)
	var slip := clampf((wanted.length() - most) / 22.0, 0.0, 1.0) * smoothstep(1.2, 2.4, v)
	if goal > u and absf(w) < 0.5: slip *= 0.3                     # speeding up looks like running, not like sliding
	wanted = wanted.limit_length(most)
	vel = fwd * (u + wanted.x * dt) + right * (w + wanted.y * dt)
	if vel.length_squared() < 0.0004 and _go == 0.0: vel = Vector3.ZERO
	cat.skid = move_toward(cat.skid, slip, dt * (12.0 if slip > cat.skid else 6.0))


## Speed from outside: it gets less by friction, and the paws only steer. False when the legs can do it alone again.
func _run_out(v: float, goal: float, dt: float) -> bool:
	if v < maxf(goal, SNEAK) + 0.1 or _go > 0.0 and vel.dot(_face) < -0.3 * v * _face.length():
		free = false
		return false
	var hold: float = ROLL_OUT.get(cat.floor_surf, 4.5)
	hold *= 1.0 - 0.85 * clampf(cat.slick, 0.0, 1.0)
	var dir := vel / v
	if _go > 0.0:
		var off := dir.signed_angle_to(_face.normalized(), Vector3.UP)
		dir = dir.rotated(Vector3.UP, clampf(off, -1.0, 1.0) * minf(hold * 2.6 / maxf(v, 1.0), 5.0) * dt)
	vel = dir * maxf(v - hold * dt, 0.0)
	cat.skid = move_toward(cat.skid, 0.0 if _go > 0.0 and dir.dot(cat.ahead()) > 0.8 else 0.8, dt * 8.0)
	return true


## Moves the body. False when the cat has left the floor.
func _travel(dt: float) -> bool:
	var before := cat.global_transform
	var want := vel
	cat.velocity = vel + Vector3.DOWN * _sink
	cat.move_and_slide()
	cat.yaw += cat.get_platform_angular_velocity().y * dt if cat.is_on_floor() else 0.0
	var got := Vector3(cat.velocity.x, 0.0, cat.velocity.z)
	var into := Vector3.ZERO
	for i in cat.get_slide_collision_count():
		var c := cat.get_slide_collision(i)
		for j in c.get_collision_count():
			var n := c.get_normal(j)
			var b := c.get_collider(j)
			var toy := b is RigidBody3D and (b as RigidBody3D).mass < 1.0       # a small ball is kicked, not stepped on
			if n.y > (0.93 if toy else 0.61) or n.y < -0.97: continue        # a floor or a ceiling
			var high := clampf(c.get_position(j).y - cat.global_position.y + 0.007, 0.09, 0.16) if n.y < -0.1 else 0.09
			n = Vector3(n.x, 0.0, n.z).normalized()
			var hard := -want.dot(n)
			if hard <= 0.0: continue
			var keep := give_way(b, c.get_position(j), n, hard, dt)
			if keep > 0.0: got -= n * hard * keep
			else:
				into = n
				_wall_high = high
	_on_step = false
	if into != Vector3.ZERO and want.length_squared() > 0.0004:
		if _step(before, want * dt):
			got = want
			_on_step = true
		else:
			_touch(into, want)
			if cat.mode == Cat.Mode.FALL: return false      # it kicked off from the wall
	vel = got.limit_length(want.length())
	if cat.is_on_floor() or _on_step:
		_sink = 0.0
	else:
		_sink += CatArc.G * dt
		var under := cat.ray(cat.global_position + Vector3.UP * 0.05, cat.global_position + Vector3.DOWN * 0.19, World.SOLID | World.L_PROPS)
		if under.is_empty():
			cat.leap.slip_off(vel, _sink)
			return false
	# small steps are drawn softly: the body follows the floor a little later
	var climb := cat.global_position.y - before.origin.y
	var n := cat.ground
	climb += (n.x * got.x + n.z * got.z) / maxf(n.y, 0.5) * dt     # a slope is not a step
	if absf(climb) < 0.12: cat.lift -= climb
	cat.lift = clampf(cat.lift * exp(-15.0 * dt), -0.1, 0.1)
	return true


## Up onto a low edge.
func _step(before: Transform3D, motion: Vector3) -> bool:
	var dir := motion.normalized()
	var far := 0.045 + maxf((cat.global_position - before.origin).dot(dir), 0.0)        # counted from where the paws met the edge, which can be late in a tick
	var up := STEP
	if cat.test_move(before, Vector3.UP * STEP, _hit): up = _hit.get_travel().y - 0.002
	if up < 0.012: return false
	var high := before.translated(Vector3.UP * up)
	if cat.test_move(high, dir * far): return false              # still blocked: this is a wall
	if not cat.test_move(high.translated(dir * far), Vector3.DOWN * (up + 0.02), _hit) or _hit.get_normal().y < 0.6: return false
	var over := high.translated(motion)
	cat.test_move(over, Vector3.DOWN * (up + 0.02), _hit)
	var y := over.origin.y + _hit.get_travel().y
	if y < before.origin.y + 0.0005: return false
	cat.global_position = Vector3(over.origin.x, y, over.origin.z)
	return true


## Pushes a loose thing (RigidBody3D) or anything with a function shove(at, impulse), such as a door. hard: speed of the cat into it.
## Returns the share of this speed that the cat keeps. 0 = it does not give way.
func give_way(b: Object, at: Vector3, n: Vector3, hard: float, dt: float) -> float:
	touch_age = 0.0
	if b is Prop: (b as Prop).touch(&"cat")          # it may be frozen until now
	if b is RigidBody3D and not (b as RigidBody3D).freeze:
		var r := b as RigidBody3D
		var share := cat.weight / (cat.weight + r.mass)
		var push := hard * share * 1.2
		if r is Sled and not cat.zooming: push = minf(push, maxf(1.8 - r.linear_velocity.dot(-n), 0.0))          # an empty box weighs nothing, but it should not leave the room before the cat can get in
		r.apply_impulse(-n * push * r.mass, at - r.global_position)
		cat.bumped.emit(b, at, hard)
		if slides: struck[r.get_instance_id()] = r
		return share
	if b and b.has_method(&"shove") and not b.get("locked"):
		if b.get_parent() is Sled and not cat.zooming: hard = minf(hard, 1.5)
		b.call(&"shove", at, -n * (hard * 0.7 + LEAN * _go * dt) * minf(cat.heaviness(), 5.0))
		return 0.4
	return 0.0


## n: away from the wall. coming: speed of the cat before it ran into it.
func _touch(n: Vector3, coming: Vector3) -> void:
	var hit_speed := -coming.dot(n)
	wall = n
	_wall_age = 0.0
	if hit_speed > CatLeap.KICK_FROM and (cat.zooming or cat.leap.is_hopping()) and cat.leap.kick_off(n, coming): return
	if hit_speed < 2.6: return
	cat.bumped.emit(null, cat.global_position - n * Cat.RADIUS, hit_speed)
	World.noise(cat.global_position, clampf(hit_speed * 0.05, 0.1, 0.35), &"bump", cat)
	Sfx.impact(&"fur", &"wood", hit_speed, cat.global_position, 0.4)
	if cat.camera: cat.camera.kick(hit_speed * 0.05)


# --- feeling the room ---

func _sense(dt: float) -> void:
	var p := cat.global_position
	var fwd := cat.ahead()
	var mask := World.SOLID | World.L_PROPS
	var under := cat.ray(p + Vector3.UP * 0.06, p + Vector3.DOWN * 0.1, mask)
	if not under.is_empty():
		cat.ground = under.normal
		cat.floor_body = under.collider
		cat.floor_surf = World.surface(under.collider)
	else: cat.ground = Vector3.UP
	var a := cat.ray(p + fwd * 0.11 + Vector3.UP * 0.1, p + fwd * 0.11 + Vector3.DOWN * 0.12, mask)
	var b := cat.ray(p - fwd * 0.11 + Vector3.UP * 0.1, p - fwd * 0.11 + Vector3.DOWN * 0.12, mask)
	var front: float = p.y if a.is_empty() else a.position.y
	var back: float = p.y if b.is_empty() else b.position.y
	cat.tilt = lerpf(cat.tilt, atan2(front - back, 0.22), 1.0 - exp(-14.0 * dt))
	_feel_edge(p, mask)
	_feel_roof(p, fwd, dt)


func _feel_edge(p: Vector3, mask: int) -> void:
	var v := vel.length()
	var dir := vel / v if v > 0.12 else _face.normalized()
	if dir == Vector3.ZERO:
		cat.at_edge = _edge and _edge_drop > 0.28
		return
	var e := p + dir * (0.085 + v * 0.06)
	if not cat.ray(e + Vector3.UP * 0.12, e + Vector3.DOWN * 0.2, mask).is_empty():
		_edge = false
		return
	if _over_gap(e, dir, mask):
		_edge = false
		return
	var deep := cat.ray(e, e + Vector3.DOWN * 3.0, mask)
	_edge = true
	_edge_drop = 3.0 if deep.is_empty() else p.y - float(deep.position.y)
	var held := Vector3.ZERO
	for i in 8:
		var d := Vector3(cos(i * PI / 4.0), 0.0, sin(i * PI / 4.0))
		if not cat.ray(p + d * 0.12 + Vector3.UP * 0.05, p + d * 0.12 + Vector3.DOWN * 0.12, mask).is_empty(): held += d
	_edge_out = -held.normalized() if held.length() > 0.5 else dir


## The floor goes on behind a gap: a narrow one is walked over, a wider one is hopped over. e: the first place without a floor.
func _over_gap(e: Vector3, dir: Vector3, mask: int) -> bool:
	for d: float in [0.12, 0.24]:
		var p := e + dir * d
		var h := cat.ray(p + Vector3.UP * 0.09, p + Vector3.DOWN * 0.09, mask)
		if h.is_empty() or h.normal.y < 0.82: continue
		if d < 0.2: return true
		return _go > 0.3 and cat.mode == Cat.Mode.GROUND and not cat.sneaking and not cat.stalking and dir.dot(_face.normalized()) > 0.8 and cat.leap.onto(h.position, h.collider, dir)
	return false


## The free height over the nose, the back and the tail. The cat makes itself flat in time and cannot stand up below a sofa.
func _feel_roof(p: Vector3, fwd: Vector3, dt: float) -> void:
	var free := 9.0
	for d: float in [0.17 + absf(cat.speed) * 0.09, 0.0, -0.14]:
		var a := p + fwd * d + Vector3.UP * 0.07
		var h := cat.ray(a, a + Vector3.UP * 0.6)
		if not h.is_empty(): free = minf(free, 0.07 + a.distance_to(h.position))
	cat.roof = free
	var need := clampf((Cat.TALL - free) / (Cat.TALL - Cat.FLAT), 0.0, 1.0)
	if cat.sneaking: need = maxf(need, 0.5)
	if cat.stalking: need = maxf(need, 0.72)
	cat.crouch = move_toward(cat.crouch, need, dt * (13.0 if need > cat.crouch else 5.0))


## Nose and rump stay out of walls: they push the body away.
func _keep_out(dt: float) -> void:
	var h := lerpf(0.21, 0.085, cat.crouch)
	var a := _probe(Cat.NOSE, 0.05, h, true) if not cat.bite.on else Vector3.ZERO          # the nose is where the teeth are
	var thing: Object = _probed
	var at := _probed_at
	if a != Vector3.ZERO and cat.crouch < 0.9 and _probe(Cat.NOSE, 0.05, 0.085, false) == Vector3.ZERO:
		cat.crouch = minf(cat.crouch + 0.25, 1.0)                    # it fits lower: duck instead
		a = Vector3.ZERO
	var b := _probe(-Cat.RUMP, 0.05, minf(h, 0.16), false)
	var push := a + b
	if a.dot(b) < 0.0 and push.length() < 0.6 * maxf(a.length(), b.length()): return      # squeezed in between: the cat bends
	if push.length_squared() < 0.000001: return
	var p := cat.global_position + push
	if cat.ray(p + Vector3.UP * 0.05, p + Vector3.DOWN * 0.12, World.SOLID | World.L_PROPS).is_empty(): return     # not over an edge
	cat.move_and_collide(push)
	var n := push.normalized()
	var into := -vel.dot(n)
	if into <= 0.0: return
	touch_age = 0.0
	var keep := give_way(thing, at, n, into, dt) if a != Vector3.ZERO else 0.0       # the nose opens a door that stands ajar
	var coming := vel
	vel += n * into * (1.0 - keep)
	if a != Vector3.ZERO and keep <= 0.0: _touch(n, coming)


## reach: to the nose (positive) or to the rump (negative). Returns how far the body has to move.
func _probe(reach: float, radius: float, h: float, is_nose: bool) -> Vector3:
	var from := cat.global_position + Vector3.UP * h
	var dir := cat.ahead() * signf(reach)
	var far := absf(reach)
	var hit := cat.ray(from, from + dir * (far + 0.35 if is_nose else far))
	if is_nose: cat.nose_free = 1.0 if hit.is_empty() else from.distance_to(hit.position)
	if not hit.is_empty() and absf(hit.normal.y) < 0.6:
		var over := far - from.distance_to(hit.position)
		if over > 0.0:
			var n := Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
			_probed = hit.collider
			_probed_at = hit.position
			return n * over * maxf(-dir.dot(n), 0.0)
	_nose.transform.origin = from + dir * (far - radius)
	var r := cat.space.get_rest_info(_nose)
	if r.is_empty() or absf(r.normal.y) > 0.6: return Vector3.ZERO
	_probed = instance_from_id(r.collider_id)
	_probed_at = r.point
	var away: Vector3 = _nose.transform.origin - r.point
	return Vector3(r.normal.x, 0.0, r.normal.z).normalized() * maxf(radius - away.length(), 0.0)


# --- telling ---

func _report(dt: float) -> void:
	var fwd := cat.ahead()
	cat.speed = vel.dot(fwd)
	cat.side = vel.dot(Vector3(-fwd.z, 0.0, fwd.x))
	if cat.recover > 0.0: cat.recover = maxf(cat.recover - dt / cat.leap.recover_time, 0.0)
	var way := absf(cat.speed) + absf(cat.turn) * 0.045               # paws also step when the cat turns on the spot
	if cat.bite.braces() and cat.wish != Vector3.ZERO: way += 0.9 * cat.bite.strain                # and scrape when something does not come
	if way < 0.05: return
	var v := absf(cat.speed)
	cat.stride = fposmod(cat.stride + way * dt / stride_length(v), 1.0)
	var beat := int(cat.stride * 4.0)
	if beat == _beat: return
	_beat = beat
	var soft := 0.35 if cat.floor_surf == &"carpet" or cat.floor_surf == &"fabric" else 1.0
	var strength := clampf(v / RUN, 0.05, 1.2) * soft * (0.25 if cat.sneaking or cat.stalking else 1.0)
	cat.stepped.emit(beat, strength)
	if v > 2.5: World.noise(cat.global_position, 0.16 * strength, &"steps", cat)


## Metres that the cat travels while every paw steps once.
static func stride_length(v: float) -> float:
	return _table([[0.0, 0.2], [0.35, 0.28], [0.7, 0.44], [1.8, 0.72], [5.0, 1.3], [7.0, 1.65]], v)

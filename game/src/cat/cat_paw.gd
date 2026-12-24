class_name CatPaw
extends Node3D
## The paw at work (node "Paw" of the cat). Key "paw": a tap swats, holding pushes slowly, and letting go stops the thing right at the edge.
## It chooses the thing in front of the cat that the player looks at. target and point tell others (the prompts) what it would touch.
## In a run, in the air, on a ride, and whenever something flies past, the key hits at once: see "in the air" below.
## The paw is a real moving ball: pushed at the bottom a glass slides, pushed at the top it tips over. The camera chooses: looking up at a thing means its top.

signal swatted(what: Node, at: Vector3)
signal pushing(what: Node, seconds: float)
signal batted(what: Prop, count: int)            ## a hit in the air or in a run. count: hits in a row before it lay still

const REACH := 0.31              ## from the shoulder to the nearest side of a thing, metres
const HOLD := 0.20               ## a key that is down longer than this pushes
const SLOW := 0.052              ## metres per second of the slow push
const STROKE := 0.125            ## one push of the paw, then it is taken back and set down again
enum { NONE, SWAT, PUSH, BACK }
const AIR_REACH := 0.62          ## the paw in the air helps the player: the best thing within this and CONE
const CONE := 0.12               ## cosine of the angle to the view or to the nose
const GRACE := 0.22              ## seconds that a paw that has hit nothing goes on looking
const BAT := Vector2(5.0, 8.0)   ## metres per second of a thing that is hit in flight: heavy, light
const MORE := 1.5                ## and so much more for every hit before it lies still
const FASTEST := 12.0
const BEND := 0.26               ## radians that a rally bends towards Robin or a glass

var cat: Cat
var motion: CatMotion
var target: Node3D               ## Prop, or anything with shove(at, impulse)
var point := Vector3.ZERO
var mode := NONE

var _ball: AnimatableBody3D
var _key := -1.0                 ## seconds that the key is down, -1 = up
var _time := 0.0
var _at := Vector3.ZERO          ## where the paw is while it pushes
var _dir := Vector3.FORWARD
var _way := 0.0
var _held := 0.0                 ## seconds of this slow push
var _fresh := 0                  ## ticks until the ball may touch things: it jumps to its start, and a jump would hit like a hammer
var _marked: Prop
var _glow := 0.0
var _shape := SphereShape3D.new()
var _look_air := 0.0             ## seconds that are left of GRACE
var _used := false               ## the key has done its work in the air already
var _rest_air := 0.0             ## seconds until the paw can hit again
var rally: Prop                  ## the thing that is played with
var hits := 0
var _rally_still := 0.0

static var _hint: ShaderMaterial


func _init(of: Cat) -> void:
	cat = of
	name = "Paw"
	_shape.radius = 0.34
	if _hint == null:
		_hint = ShaderMaterial.new()
		_hint.shader = load("res://shaders/props/hint.gdshader")


func _ready() -> void:
	motion = cat.get_node_or_null("Motion") as CatMotion
	if motion: motion.struck.connect(_struck)
	_ball = AnimatableBody3D.new()
	_ball.top_level = true
	_ball.collision_layer = 0
	_ball.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.0135
	c.shape = s
	_ball.add_child(c)
	add_child(_ball)


func is_working() -> bool:
	return mode != NONE


## Swats at a thing now, for tests and for a playful cat.
func swat(at: Node3D = target) -> void:
	cat.acts.free_paw()
	target = at
	if at is Prop: point = _touch_point(at)
	mode = SWAT
	_time = 0.0
	cat.gesture = &"swat"
	if motion:
		motion.paw_target = point if at else cat.global_transform * Vector3(0.02, 0.13, -0.27)
		motion.paw_side = _side(motion.paw_target)
	else: get_tree().create_timer(0.17).timeout.connect(func() -> void: _struck(1, point))


func _physics_process(dt: float) -> void:
	_time += dt
	var free := cat.mode == Cat.Mode.GROUND and not cat.locked and not cat.is_busy() and not cat.stalking
	if mode != NONE and not free: _end()                 # the cat has begun something else
	if mode == NONE: _choose(free and absf(cat.speed) < 1.2)
	_air(dt, free and absf(cat.speed) < 1.2)
	_keys(dt, free)
	match mode:
		SWAT:
			if _time > 0.40: _end()
		PUSH: _push(dt)
		BACK:
			_at = _at.lerp(cat.global_transform * Vector3(0.03 * motion.paw_side if motion else 0.03, 0.07, -0.20), 1.0 - exp(-dt * 14.0))
			if motion: motion.paw_target = _at
			if _time > 0.24:
				if _key >= 0.0 and is_instance_valid(target) and _in_reach(target): _start_push()
				else: _end()
	_glow = move_toward(_glow, 1.0 if _marked and mode == NONE else 0.0, dt * 5.0)


func _keys(dt: float, free: bool) -> void:
	var down := Input.is_action_pressed(&"paw") and World.state == &"playing"
	if down:
		if _key < 0.0:
			_key = 0.0
			_held = 0.0
			_used = _taken                           # _air has just used this press: no swat when the key comes up
		else: _key += dt
		if _key > HOLD and not _used and mode == NONE and free and is_instance_valid(target) and target is Prop: _start_push()
	else:
		var tap := Input.is_action_just_pressed(&"paw") and World.state == &"playing"          # pressed and let go inside of one slow picture
		if ((_key >= 0.0 and _key <= HOLD) or (_key < 0.0 and tap)) and not _used and mode == NONE and free: swat()
		_key = -1.0
		if mode == PUSH: _end()


# --- choosing ---

func _shoulder() -> Vector3:
	return cat.global_transform * Vector3(0.0, 0.165, -0.10)


func _side(at: Vector3) -> int:
	return 1 if (cat.global_transform.affine_inverse() * at).x >= -0.004 else -1


## The nearest point of the thing, seen from the shoulder.
func _touch_point(p: Prop) -> Vector3:
	var inv := p.global_transform.affine_inverse()
	var b := p.look.box
	return p.global_transform * (inv * _shoulder()).clamp(b.position, b.end)


func _in_reach(what: Node3D) -> bool:
	return what is Prop and _touch_point(what).distance_to(_shoulder()) < REACH + 0.03


func _choose(can: bool) -> void:
	var best: Prop = null
	var top := 0.0
	if can:
		var ahead := -cat.global_basis.z
		var from := _shoulder()
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _shape
		q.transform = Transform3D(Basis.IDENTITY, from + ahead * 0.14)
		q.collision_mask = World.L_PROPS
		var aim: Vector3 = World.cam.aim_dir() if World.cam and World.cam.has_method(&"aim_dir") else ahead
		var eye: Vector3 = World.cam.aim_from() if World.cam and World.cam.has_method(&"aim_from") else from
		for h: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 24):
			var p := h.collider as Prop
			if p == null or p.carried or p.is_broken: continue
			var near := _touch_point(p)
			var to := near - from
			var far := to.length()
			var flat := Vector3(to.x, 0, to.z)
			var front := flat.normalized().dot(ahead) if flat.length() > 0.02 else 1.0
			if far > REACH or front < 0.45: continue
			var score := 1.0 + front * 0.7 + (p.center() - eye).normalized().dot(aim) * 2.2 - far * 1.5 + (0.25 if p == _marked else 0.0)
			if score > top:
				top = score
				best = p
		if best and not cat.ray(cat.global_transform * Vector3(0, 0.22, -0.16), best.center() + Vector3.UP * best.look.box.size.y * 0.3).is_empty(): best = null       # behind a wall or below the table
	target = best
	if best: point = _touch_point(best)
	if best != _marked:
		_mark(_marked, null)
		_marked = best
		_mark(best, _hint)


func _mark(p: Variant, m: Material) -> void:
	if not is_instance_valid(p): return
	for c in (p as Node).get_children():
		if c is MeshInstance3D: (c as MeshInstance3D).material_overlay = m


func _process(_delta: float) -> void:
	if is_instance_valid(_marked):
		var eye: float = World.light.exposure if World.light else 1.0          # in a dark room the eye opens, and the rim of a big box would be a white box
		for c in _marked.get_children():
			if c is MeshInstance3D: (c as MeshInstance3D).set_instance_shader_parameter(&"hint", _glow * minf(1.0, 1.5 / maxf(eye, 0.1)))


# --- swat ---

## The paw is at its target: right to left for the right paw, a little up and away.
func _struck(side: int, at: Vector3) -> void:
	if mode != SWAT: return
	var ahead := -cat.global_basis.z
	var way := (ahead * 0.62 - cat.global_basis.x * side * 0.62 + Vector3.UP * 0.30).normalized()
	if is_instance_valid(target) and target is Prop:
		var p := target as Prop
		if _touch_point(p).distance_to(_shoulder()) > REACH + 0.10: return
		var fast := 2.3 / (1.0 + p.mass / 0.28) * (1.25 if p.is_toy else 1.0) * (1.3 if cat.zooming else 1.0)
		p.shove(_touch_point(p), way * p.mass * fast)
		p.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * p.mass * 0.004)
		Sfx.impact(&"skin", p.surf, 1.2, at, 0.1)
		swatted.emit(p, at)
		return
	var hit := cat.ray(cat.global_transform * Vector3(0, 0.15, -0.05), cat.global_transform * Vector3(0, 0.14, -0.42), World.SOLID | World.L_HUMAN | World.L_INTERACT)
	if hit.is_empty(): hit = _low_thing()
	if not hit.is_empty() and hit.collider.has_method(&"shove"): hit.collider.call(&"shove", hit.position, way * 0.35)
	swatted.emit(hit.get("collider"), at)


## Something low that feels a paw, a little beside the middle too: the robot.
func _low_thing() -> Dictionary:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.15
	q.shape = s
	q.transform.origin = cat.global_transform * Vector3(0, 0.10, -0.34)
	q.collision_mask = World.SOLID | World.L_INTERACT
	for h: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if h.collider is RobotVac: return {"collider": h.collider, "position": q.transform.origin}
	return cat.ray(cat.global_transform * Vector3(0, 0.16, -0.05), cat.global_transform * Vector3(0, 0.045, -0.44), World.SOLID | World.L_HUMAN | World.L_INTERACT)


# --- in the air, in a run, and at things that fly ---

var _taken := false

func _air(dt: float, calm: bool) -> void:
	_rest_air -= dt
	_taken = false
	_watch_rally(dt)
	var press := Input.is_action_just_pressed(&"paw") and cat.listening()
	if press and mode in [SWAT, BACK] and _rest_air <= 0.0 and _flying_near(): _end()          # the ball comes back faster than the paw
	if press and _rest_air <= 0.0 and mode == NONE:
		if not _may_bat(): return
		if calm and _flying_near() == null and not _comes(): return                 # the quiet paw of before
		_look_air = GRACE
		_used = true
		_taken = true
		_rest_air = 0.20
		if motion: motion.bat(null, _side(cat.global_transform * Vector3(0.02 * (1 if randf() < 0.5 else -1), 0.1, -0.3)))
		Sfx.play(&"swat", cat.global_position + Vector3.UP * 0.2, -8.0, 1.2)
	if _look_air <= 0.0: return
	_look_air -= dt
	if not cat.listening() or not _may_bat():                      # limp or on an arm since the key went down
		_look_air = 0.0
		return
	var p := _best_in_air()
	if p == null: return
	_look_air = 0.0
	_bat(p)


func _may_bat() -> bool:
	if cat.locked or cat.stalking: return false
	match cat.mode:
		Cat.Mode.GROUND: return not cat.acts.is_busy() and not cat.ground_move.slides
		Cat.Mode.FALL, Cat.Mode.LEAP, Cat.Mode.RIDE, Cat.Mode.FLOAT: return true
	return false


static func flies(p: Prop) -> bool:
	return not p.freeze and not p.sleeping and p._air > 0.05 and p.linear_velocity.length() > 0.7


## The best thing for a paw that goes out now: what flies first, then what the player looks at, then what is near.
func _best_in_air(only_flying := false) -> Prop:
	var from := cat.global_transform * Vector3(0.0, 0.17, -0.10)
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = AIR_REACH + 0.10
	q.shape = s
	q.transform.origin = from
	q.collision_mask = World.L_PROPS
	var ahead := cat.ahead()
	var view := cat.view_dir()
	var best: Prop = null
	var top := -INF
	for h: Dictionary in cat.space.intersect_shape(q, 24):
		var p := h.collider as Prop
		if p == null or p.carried or p.is_broken or p == cat.holding or cat.bite.what == p: continue
		var up := flies(p)
		if only_flying and not up: continue
		var near := _touch_point(p)
		var soon := (p.center() + (p.linear_velocity - cat.velocity) * 0.05 - from)
		var far := near.distance_to(from)
		if far > (AIR_REACH if up else 0.42): continue
		var way := maxf(soon.normalized().dot(ahead), soon.normalized().dot(view))
		if way < (CONE if up else 0.25) and far > 0.16: continue
		var score := way - far * 1.4 + (1.6 if up else 0.0) + (0.8 if p == rally else 0.0)
		if score <= top or not cat.ray(from, p.center()).is_empty(): continue
		top = score
		best = p
	return best


## Something flies at the cat and will be here within GRACE: the hand was only early.
func _comes() -> bool:
	var from := cat.global_transform * Vector3(0.0, 0.17, -0.10)
	for p in Props.near(from, 1.8):
		if p.carried or p.is_broken or not flies(p): continue
		if (p.center() + (p.linear_velocity - cat.velocity) * GRACE * 0.9).distance_to(from) < AIR_REACH: return true
	return false


func _flying_near() -> Prop: return _best_in_air(true)


func _bat(p: Prop) -> void:
	var up := flies(p)
	var at := _touch_point(p)
	var side := _side(at)
	if motion: motion.bat(at, side)
	if p != rally:
		rally = p
		hits = 0
	hits += 1
	_rally_still = 0.0
	var light := 1.0 / (1.0 + p.mass / 0.7)
	var wild := 1.5 if cat.zooming else 1.0
	var to := cat.view_dir()
	var v := 0.0
	if up:
		v = lerpf(BAT.x, BAT.y, light) * (1.0 + 0.25 * (wild - 1.0)) + MORE * (hits - 1)
		to = (to + Vector3.UP * 0.16).normalized()
	else:                                                # it stands somewhere and the cat comes past: the calm swat, two or three times as strong
		var run := smoothstep(1.2, 3.6, absf(cat.speed)) if cat.mode == Cat.Mode.GROUND else 0.6
		v = 2.3 / (1.0 + p.mass / 0.28) * (1.25 if p.is_toy else 1.0) * (3.0 if cat.zooming else 1.0 + run) + maxf(cat.velocity.dot(to), 0.0) * 0.4
		to = (Vector3(to.x, 0.0, to.z).normalized() * 0.8 - cat.global_basis.x * side * 0.25 + Vector3.UP * 0.35).normalized()
	v = minf(v, FASTEST)
	if hits > 1: to = _bend(at, to)
	p.touch(&"cat")
	p.apply_impulse((to * v - p.linear_velocity) * p.mass, Vector3.ZERO)
	p.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * p.mass * 0.012)
	Sfx.impact(&"skin", p.surf, 3.0, at, 0.1)
	Sfx.play(&"swat", at, 0.0, pow(2.0, mini(hits - 1, 7) * 2.0 / 12.0))
	World.noise(at, 0.25, &"swat", cat)
	swatted.emit(p, at)
	batted.emit(p, hits)
	if up: _tell(p, at)
	elif absf(cat.speed) > 2.5 or cat.mode != Cat.Mode.GROUND: Bus.trick.emit(&"drive_by", "Drive-by", 20, at)


## A ball that has been hit before flies a little to where it hurts: Robin, or a glass, when nothing is in between.
func _bend(from: Vector3, to: Vector3) -> Vector3:
	var goals := []
	if World.human: goals.append(World.human.global_position + Vector3.UP * 1.2)
	for p in Props.near(from, 4.0):
		if p != rally and not p.is_broken and not p.carried and p.breaks_at > 0.0 and p.surf == &"glass": goals.append(p.center())
	var best := to
	var least := deg_to_rad(50.0)
	for g: Vector3 in goals:
		var d := g - from
		if d.length() > 4.0 or d.length() < 0.5: continue
		var a := to.angle_to(d)
		if a >= least or not cat.ray(from, from + d * 0.9).is_empty(): continue
		least = a
		best = to.slerp(d.normalized(), minf(BEND / maxf(a, 0.001), 1.0))
	return best.normalized()


func _tell(p: Prop, at: Vector3) -> void:
	var words := "Air mail"
	var worth := 60
	var human: Variant = World.human
	var dropped: Array = human.fall.last.get("dropped", []) if human and human.get(&"fall") else []
	if hits == 1 and p in dropped:
		words = "Caught the coffee" if p.kind == &"mug" else "Caught in flight"
		worth = 90
	elif hits > 1:
		words = "Rally x%d" % hits
		worth = 60 + 15 * (hits - 1)
	Bus.trick.emit(&"midair_bat", words, worth, at)
	Bus.moment.emit(0.7, at)
	if hits == 3: _duck()


## Three hits in a row: Robin takes cover, and what they had in their hands is on its own.
func _duck() -> void:
	var human: Variant = World.human
	if human == null or human.get(&"hands") == null or human.global_position.distance_to(cat.global_position) > 6.0: return
	if human.motion.posture != &"stand" or human.motion.face.asleep: return
	human.play(&"flinch")
	Sfx.play(&"gasp", human.motion.head_at(), 1.0)
	for i in 2:
		var p := human.hands.held[i] as Prop
		if p == null: continue
		human.hands.let_fall(i, Vector3(randf_range(-0.6, 0.6), 2.4, randf_range(-0.6, 0.6)))
		p.touch(&"cat")


## The game ends when the thing lies still, is carried or broken.
func _watch_rally(dt: float) -> void:
	if rally == null: return
	if not is_instance_valid(rally) or rally.is_broken or rally.carried: _rally_still = 9.0
	elif rally.sleeping or rally.freeze or rally._air < 0.02 and rally.linear_velocity.length() < 0.25: _rally_still += dt
	else: _rally_still = 0.0
	if _rally_still < 0.25: return
	rally = null
	hits = 0


# --- slow push ---

func _start_push() -> void:
	cat.acts.free_paw()
	var p := target as Prop
	var b := p.look.box
	var from := _shoulder()
	var mid := p.center()
	_dir = mid - from
	_dir.y = 0.0
	_dir = _dir.normalized()
	# looking down at a thing means its foot, looking up means its top
	var pitch: float = World.cam.pitch if World.cam and "pitch" in World.cam else 0.0
	var share := clampf(0.36 + pitch * 0.45, 0.18, 0.88)
	var low := p.global_transform * b.position
	var side_at := _touch_point(p)
	_at = Vector3(side_at.x, minf(low.y, side_at.y) + maxf(b.size.y * share, 0.010), side_at.z) - _dir * 0.030
	_way = 0.0
	mode = PUSH
	_time = 0.0
	cat.gesture = &"push"
	if motion:
		motion.paw_target = _at
		motion.paw_side = _side(_at)
	_ball.collision_layer = 0
	_ball.global_position = _at
	_ball.reset_physics_interpolation()
	_fresh = 3


func _push(dt: float) -> void:
	if not is_instance_valid(target) or (target as Prop).is_broken or absf(cat.speed) > 0.35 or cat.mode != Cat.Mode.GROUND:
		_end()
		return
	var p := target as Prop
	var fast := SLOW if _way > 0.022 else 0.16            # the last bit of air before it touches
	_way += fast * dt
	_held += dt
	_at += _dir * fast * dt
	_ball.global_position = _at
	_fresh -= 1
	if _fresh == 0: _ball.collision_layer = World.L_PAW
	if motion: motion.paw_target = _at
	if _way > 0.016: p.touch(&"cat", true)
	pushing.emit(p, _held)
	if _way > STROKE or _at.distance_to(_shoulder()) > REACH + 0.02 or not _in_reach(p):
		_ball.collision_layer = 0
		mode = BACK
		_time = 0.0


func _end() -> void:
	mode = NONE
	_ball.collision_layer = 0
	cat.gesture = &""
	if motion:
		motion.paw_target = null
		motion.paw_side = 0

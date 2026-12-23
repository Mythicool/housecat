class_name CatPaw
extends Node3D
## The paw at work (node "Paw" of the cat). Key "paw": a tap swats, holding pushes slowly, and letting go stops the thing right at the edge.
## It chooses the thing in front of the cat that the player looks at. target and point tell others (the prompts) what it would touch.
## The paw is a real moving ball: pushed at the bottom a glass slides, pushed at the top it tips over. The camera chooses: looking up at a thing means its top.

signal swatted(what: Node, at: Vector3)
signal pushing(what: Node, seconds: float)

const REACH := 0.31              ## from the shoulder to the nearest side of a thing, metres
const HOLD := 0.20               ## a key that is down longer than this pushes
const SLOW := 0.052              ## metres per second of the slow push
const STROKE := 0.125            ## one push of the paw, then it is taken back and set down again
enum { NONE, SWAT, PUSH, BACK }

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
		else: _key += dt
		if _key > HOLD and mode == NONE and free and is_instance_valid(target) and target is Prop: _start_push()
	else:
		var tap := Input.is_action_just_pressed(&"paw") and World.state == &"playing"          # pressed and let go inside of one slow picture
		if ((_key >= 0.0 and _key <= HOLD) or (_key < 0.0 and tap)) and mode == NONE and free: swat()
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
		for c in _marked.get_children():
			if c is MeshInstance3D: (c as MeshInstance3D).set_instance_shader_parameter(&"hint", _glow)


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
	if not hit.is_empty() and hit.collider.has_method(&"shove"): hit.collider.call(&"shove", hit.position, way * 0.35)
	swatted.emit(hit.get("collider"), at)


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

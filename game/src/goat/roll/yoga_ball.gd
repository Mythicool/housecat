class_name YogaBall
extends ToyBody
## The exercise ball in the bedroom. "This week I start." It has never been used by a person.
##   on top     a jump onto it, or the key "use" beside it: the ball rolls forward, and the cat runs backwards on it like in a circus. The stick steers, the jump key leaves it with a good bounce.
##              Against a wall at speed: the ball comes back, and the cat too, through the air.
##   heavy      forty kilograms make a pancake of it. When the weight goes, it shoots up.
##   claws in   hold the paw, three times: it hisses, and then it flies through the house like a balloon that nobody has tied up, with the cat on it. What is left hangs over the lamp until Robin pumps it up again.
## The body never turns. Only its skin does (_skin), so the cat on it stays upright and nothing has to be worked out backwards. The origin is the middle of the ball.
##   YogaBall.now   rider, state (FULL JET SKIN PUMP), size (0 .. 1, how much air), flat (0 .. 1, how much of a pancake), mount(cat), hop_on(cat), prick(at), jet(), pump(), fill()

enum { FULL, JET, SKIN, PUMP }

const R := 0.31
const AT := Vector3(6.17, R, 2.14)          ## in the bedroom, below the window
const PUMP_AT := Vector3(6.30, 0.0, 1.62)
const FAST := 2.7                ## metres per second with a cat on it
const RUN := 4.1                 ## with the key "run"
const PULL := 6.5
const THROWS := 1.9              ## a wall at this speed throws the cat
const BOUNCE := 0.66
const HOLD := 0.36               ## seconds that the claws need, each time
const PRICKS := 3
const LONG := 4.0                ## seconds until it is empty
const JET_SPEED := 6.2
const TIDY := 70.0               ## seconds until Robin thinks of the pump
const STROKE := 0.5              ## seconds of one stroke of the pump
const STRIDE := 0.21             ## metres of one cycle of the paws on it
const TEAL := Color(0.10, 0.42, 0.45)
const SAYS := [["This week I start.", &"calm"], ["This week I start. Again.", &"sigh"], ["I have seen that. I have SEEN that.", &"calm"], ["It was guaranteed up to a hundred and fifty kilos.", &"sigh"], ["You are ahead of me, you know. Core and all.", &"calm"]]
const SEES := ["Are you... in a circus?", "How are you better at this than me?", "I have not even sat on it yet.", "Backwards. Of course."]

static var now: YogaBall

var state := FULL
var size := 1.0
var flat := 0.0
var rider: Cat
var gone := 0.0                  ## metres of this ride
var rides := 0                   ## for the tests
var pricks := 0
var jets := 0
var perch := Perch.new()
var near := Near.new()
var rag := Node3D.new()          ## what is left of it
var pump_stroke := 0.0           ## 0 the handle is up .. 1 down
var _press := Node3D.new()       ## pressed together, always upright
var _skin := Node3D.new()        ## turns
var _ball := SphereShape3D.new()
var _still_ball := SphereShape3D.new()
var _seat := SphereShape3D.new() ## the cat on it needs room, too
var _seat_shape := CollisionShape3D.new()
var _handle := Node3D.new()
var _plume := MeshInstance3D.new()          ## the air that comes out
var _q := Quaternion.IDENTITY
var _w := Vector3.ZERO
var _yaw := 0.0                  ## where the nose of the cat points
var _phase := 0.0
var _lean := Vector3.ZERO        ## how far the cat stands from the highest point
var _lean_v := Vector3.ZERO
var _flat_v := Vector3.ZERO      ## speed over the floor in the tick before
var _wob := 0.0                  ## the ball is a spring: 0 at rest, + = pressed flat
var _wob_v := 0.0
var _jam := 0.0
var _jams := 0
var _guide := Vector3.ZERO
var _look_for_door := 0.0
var _t := 0.0
var _wait := 0.0                 ## seconds until a cat can stand on it again
var _heavy := false
var _air := -1                   ## the sound of the jet
var _way := Vector3.FORWARD
var _goal := Vector3.INF
var _stuck_at := Vector3.INF
var _stuck := 0.0
var _pricked := -99.0            ## when the claws were in it
var _tidy := 0.0
var _said := -99.0
var _rag_from := Transform3D.IDENTITY
var _rag_fly := -1.0
var _lamp: Node3D
var _work := -1.0                ## seconds that Robin pumps, -1 = not
var _off := false                ## it is put away while it lies as a skin somewhere


## Where the cat stands. It goes along with the ball and never turns.
class Perch extends Node3D:
	var ball: YogaBall
	func steer(cat: Cat, stick: Vector2, dt: float) -> void: ball.steer(cat, stick, dt)
	func get_off(cat: Cat) -> Vector3: return ball.let_go(cat)
	func ride_words() -> String: return "Jump off"
	func pose_rider(goal: PackedVector3Array, _dt: float) -> void: ball._paws(goal)


## A cat is near: only then somebody looks whether it stands on the ball or has its claws in it.
class Near extends Area3D:
	var ball: YogaBall
	var hold := 0.0
	func _init() -> void:
		collision_layer = 0
		collision_mask = World.L_CAT
		monitorable = false
	func _ready() -> void:
		set_physics_process(false)
		body_entered.connect(func(b: Node3D) -> void: if b is Cat: set_physics_process(true))
	func _physics_process(dt: float) -> void:
		var cat := World.cat as Cat
		if cat == null or ball.rider == null and cat.global_position.distance_to(global_position) > 1.4 and ball.state != YogaBall.JET:
			set_physics_process(false)
			ball._wait = 0.0
			return
		ball._feel_cat(cat, dt)


class Climb extends Interact:
	var ball: YogaBall
	func can(cat: Cat) -> bool:
		if ball.rider or ball.state != YogaBall.FULL or cat.weight > 20.0: return false
		var d := ball.global_position - cat.global_position
		if Vector2(d.x, d.z).length() > 0.85 or d.y < -0.1 or d.y > 0.75: return false
		prompt = "Onto the ball"
		pose = &""
		spot = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), cat.global_position)
		return true
	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		if time < 0.05: return true
		ball.hop_on.call_deferred(cat)
		return false


# =====================================================================  how it is made

static func steps() -> Array:
	return [
		{"at": 586, "name": "Buying an exercise ball", "run": func() -> void:
			if World.house == null or World.stage == null: return
			var b := YogaBall.new()
			World.stage.add_child(b)
			b.global_position = AT
			b._make_pump()
			b.move_in()},
		{"at": 730, "name": "Not using it", "run": func() -> void:
			if is_instance_valid(now): now.begin()},
	]


func _init() -> void:
	super()
	name = "YogaBall"
	title = "yoga_ball"
	wide = 0.33
	mass = 1.5
	lock_rotation = true
	physics_material_override.friction = 0.0
	physics_material_override.bounce = BOUNCE
	_ball.radius = R
	core(_ball, Transform3D.IDENTITY)
	_seat.radius = 0.12
	_seat_shape.shape = _seat
	_seat_shape.position.y = R + 0.16
	_seat_shape.disabled = true
	add_child(_seat_shape)
	_still_ball.radius = R
	var c := CollisionShape3D.new()
	c.shape = _still_ball
	solids.add_child(c)
	solids.set_meta("surf", &"plastic")
	Kit.mark(solids, &"plastic", TEAL, Vector3.ONE * R * 1.6)
	set_meta("surf", &"plastic")
	add_child(_press)
	_press.add_child(_skin)
	perch.name = "Perch"
	perch.ball = self
	add_child(perch)
	perch.position.y = R
	near.ball = self
	var s := SphereShape3D.new()
	s.radius = 0.75
	var n := CollisionShape3D.new()
	n.shape = s
	near.add_child(n)
	add_child(near)


func _ready() -> void:
	super()
	now = self
	var k := Kit.new()
	k.lathe(_outline_of(), Kit.put(0, 0, 0, 0, 0, 90), Mats.plain(TEAL, 0.62), 0.0, 72)
	k.cylinder(0.011, 0.004, Kit.put(-R + 0.001, 0, 0, 0, 0, 90), Mats.plain(Color(0.90, 0.90, 0.86), 0.5), 0.001)
	# the name of the maker, printed twice round the middle, as if somebody would read it
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var a := (i - 4) * 0.115 + (PI if side > 0.0 else 0.0)
			var long: float = [0.012, 0.022, 0.017, 0.022, 0.010, 0.019, 0.022, 0.013, 0.020][i]
			var lat := 0.86 * side
			var at := Vector3(sin(lat), cos(lat) * cos(a), cos(lat) * sin(a)) * (R + 0.0004)
			var up := at.normalized()
			var x := Vector3.RIGHT.slide(up).normalized()
			k.box(Vector3(long, 0.0006, 0.013), Transform3D(Basis(x, up, x.cross(up)), at), Mats.plain(Color(0.82, 0.90, 0.88), 0.6), 0.0)
	k.build(_skin, "Skin")
	_plume.mesh = ShowerBox.cones([[0.010, 0.085, 0.0, 0.62, 0.0], [0.004, 0.045, 0.0, 0.75, 0.0]])
	var air := ShaderMaterial.new()
	air.shader = load("res://shaders/goat/shower_rain.gdshader")
	air.set_shader_parameter("on", 1.0)
	_plume.material_override = air
	_plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plume.visible = false
	add_child(_plume)
	_q = Quaternion(Vector3(0.3, 1, 0.1).normalized(), 0.7)
	_skin.quaternion = _q
	_make_rag()


## Fine rings in the rubber, and none where the ends are.
static func _outline_of() -> Array:
	var l := []
	for i in 121:
		var a := -PI * 0.5 + PI * i / 120.0
		var ring := smoothstep(0.55, 0.8, sin(a * 46.0)) * smoothstep(1.25, 1.10, absf(a)) * smoothstep(0.02, 0.10, absf(absf(a) - 0.86) - 0.02)
		var r := R + 0.0022 * ring
		l.append([maxf(cos(a) * r, 0.0), sin(a) * r])
	return l


## Empty rubber over a lamp: a dome that has given up, with folds that hang down.
func _make_rag() -> void:
	var k := Kit.new()
	k.sheet(64, 14, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var fold := sin(a * 7.0) * 0.5 + sin(a * 4.0 + 1.3) * 0.35 + sin(a * 11.0 + 0.4) * 0.2
		var out := lerpf(0.0, 0.200, minf(v * 1.7, 1.0)) + maxf(v - 0.55, 0.0) * (0.045 + 0.075 * fold)
		var down := 0.13 * pow(v, 2.1) + maxf(v - 0.5, 0.0) * (0.20 + 0.16 * sin(a * 3.0 + 0.7) + 0.05 * fold)
		return Vector3(cos(a) * out, 0.012 * sin(v * 20.0 + a * 2.0) * v - down, sin(a) * out), Kit.HERE, Mats.plain(TEAL.lightened(0.05), 0.55), Vector2.ONE, 0.002)
	k.build(rag, "Rag")
	rag.name = "BallSkin"
	rag.visible = false


## A hand pump that is as new as on the first day.
func _make_pump() -> void:
	var at := Kit.put(PUMP_AT.x, 0, PUMP_AT.z, -62)
	var p := Node3D.new()
	p.name = "BallPump"
	World.stage.add_child(p)
	p.global_transform = at
	var red := Mats.plain(Color(0.80, 0.17, 0.10), 0.38)
	var black := Mats.plain(Color(0.055, 0.055, 0.06), 0.55)
	var k := Kit.new()
	k.slab(Vector3(0.17, 0.014, 0.075), 0.03, Vector3(0, 0.007, 0), black, 0.003)
	k.lathe([[0, 0.012], [0.031, 0.012], [0.031, 0.026], [0.026, 0.030], [0.026, 0.232], [0.030, 0.236], [0.030, 0.252], [0.010, 0.256], [0, 0.256]], Kit.HERE, red, 0.0015, 28)
	k.tube([Vector3(0.026, 0.035, 0), Vector3(0.07, 0.032, 0.01), Vector3(0.12, 0.010, 0.05), Vector3(0.10, 0.007, 0.13), Vector3(0.02, 0.007, 0.15), Vector3(-0.05, 0.007, 0.11)], 0.0055, Kit.HERE, black, true, 1, 8)
	k.cylinder(0.004, 0.022, Kit.put(-0.052, 0.008, 0.108, 0, 0, 90), Mats.plain(Color(0.9, 0.9, 0.86), 0.5), 0.0005)
	k.build(p, "Pump")
	k = Kit.new()
	k.rod(Vector3(0, -0.16, 0), Vector3(0, 0.052, 0), 0.006, Mats.plain(Color(0.7, 0.7, 0.72), 0.3, 1.0))
	k.rod(Vector3(-0.062, 0.058, 0), Vector3(0.062, 0.058, 0), 0.0115, black, 2)
	k.build(_handle, "Handle")
	p.add_child(_handle)
	var g := Node3D.new()                                # Robin's hand
	g.name = "Grip"
	g.position.y = 0.07
	_handle.add_child(g)
	_handle.position.y = 0.256
	Kit.solid(p, Vector3(0.07, 0.31, 0.07), Kit.put(0, 0.155, 0), &"plastic", Color(0.8, 0.17, 0.10))
	if World.house and World.house.get("view"): World.house.view.attach(Props.room_of(at.origin), p)


func begin() -> void:
	keep_in_life()
	var c := Climb.new()
	c.ball = self
	c.verb = &"sit"
	c.rank = 1.15
	c.put_on(self, Vector3(0, -0.12, 0), 0.40)
	HumanMind.add_scene(&"ball_pump", _pump_scene)
	Bus.spells_end.connect(func(_why: StringName) -> void: if state == JET: _empty())
	Bus.morning.connect(func(_day: int) -> void: if state != FULL and not Toys.is_seen(home.origin): fill())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title":
			fill()
			_put(home))
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_second)
	add_child(t)


func _exit_tree() -> void:
	if now == self and is_queued_for_deletion(): now = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(rag) and rag.get_parent() == null: rag.free()          # nobody else has it


func pack() -> Dictionary: return super() if state == FULL else {}


func unpack(d: Dictionary) -> void:
	fill()
	super(d)


static func _now() -> float: return Time.get_ticks_msec() * 0.001


func radius() -> float: return R * size * (1.0 - 0.74 * flat)


## Its skin does not turn the map of Robin.
func _outline() -> Transform3D: return Transform3D(Basis.IDENTITY, global_position)


# =====================================================================  the cat

## Called while a cat is near.
func _feel_cat(cat: Cat, dt: float) -> void:
	_wait -= dt
	if rider == null and state == FULL and _wait <= 0.0 and cat.mode in [Cat.Mode.GROUND, Cat.Mode.FALL, Cat.Mode.LEAP] and not cat.acts.is_busy() and not cat.bite.on:
		var d := cat.global_position - global_position
		var r := radius()
		if d.y > r * 0.62 and d.length() < r + (0.035 if cat.mode == Cat.Mode.GROUND else 0.085) and cat.velocity.y < 0.6 and (cat.jump.is_empty() or float(cat.jump.t) > 0.5): _comes_down(cat)
	_claws(cat, dt)


## From high above it is a trampoline, else the cat stands on it.
func _comes_down(cat: Cat) -> void:
	var fall := maxf(-cat.velocity.y, 0.0)
	_squeeze(fall)
	if fall > 5.4 and cat.weight < 20.0:
		_boing(0.0, 0.9)
		_wait = 0.35
		add_collision_exception_with(cat)
		get_tree().create_timer(0.35, true, true).timeout.connect(func() -> void: if is_instance_valid(cat) and rider == null: remove_collision_exception_with(cat))
		cat.launch(Vector3(cat.velocity.x, 0, cat.velocity.z) * 0.8 + cat.wish * 0.6 + Vector3.UP * minf(fall * 0.98, 8.0), &"ball")
		return
	mount(cat)


## A jump that ends on top, wherever the ball rolls meanwhile.
func hop_on(cat: Cat) -> void:
	if rider or state != FULL or cat.mode != Cat.Mode.GROUND: return
	var top := global_position + Vector3.UP * (radius() + 0.01)
	var arc := CatArc.make(cat.global_position, top, 0.13)
	top += _flat_v * arc.time * 0.8
	var v := (top - cat.global_position) * Vector3(1, 0, 1) / arc.time + Vector3.UP * arc.rise
	cat.acts.stop()
	cat.yaw = atan2(-v.x, -v.z)
	cat.basis = Basis(Vector3.UP, cat.yaw)
	add_collision_exception_with(cat)                    # not against its side on the way up
	_wait = arc.rise / CatArc.G
	cat.leap.fall(v, v.y)
	Sfx.play(&"jump", cat.global_position)
	Bus.cat_did.emit(&"jump", null)
	get_tree().create_timer(arc.time + 0.3, true, true).timeout.connect(func() -> void: if is_instance_valid(cat) and rider == null: remove_collision_exception_with(cat))
	near.set_physics_process(true)


func mount(cat: Cat) -> void:
	if rider or cat.mode == Cat.Mode.CARRIED or state == SKIN or state == PUMP: return
	var v := cat.velocity
	wake()
	_yaw = cat.yaw
	_lean = Vector3.ZERO
	_lean_v = Vector3(v.x, 0, v.z) * 0.06
	if not cat.ride(perch, _stand_at(), &"stand"): return
	rider = cat
	rides += 1
	gone = 0.0
	_jam = 0.0
	_phase = 0.0
	physics_material_override.bounce = 0.42
	add_collision_exception_with(cat)
	cat.add_collision_exception_with(solids)
	_seat_shape.set_deferred(&"disabled", false)
	near.set_physics_process(true)
	linear_velocity += Vector3(v.x, 0, v.z) * 0.6
	_boing(-7.0, 1.25)


## The highest point of the ball, a little beside it, and the cat leans with it.
func _stand_at() -> Transform3D:
	var r := maxf(radius(), 0.05)
	var up := sqrt(maxf(r * r - _lean.length_squared(), 0.0))
	var tip := Basis(Quaternion(Vector3.UP, (Vector3(_lean.x, r * 1.3, _lean.z)).normalized()))
	return Transform3D(tip * Basis(Vector3.UP, _yaw), Vector3(_lean.x, up - r - _wob * R * 0.5, _lean.z))


func steer(cat: Cat, stick: Vector2, dt: float) -> void:
	perch.position.y = radius()
	var wish := cat.wish
	var want := wish if wish.length() > 0.25 else (_flat_v if _flat_v.length() > 0.5 and state != JET else Vector3.ZERO)
	if state == JET: want = _flat_v
	if want.length() > 0.1: _yaw = rotate_toward(_yaw, atan2(-want.x, -want.z), (8.0 if state == JET else 6.5) * dt * clampf(want.length(), 0.4, 1.0))
	# it balances: pushed back when the ball starts, forward when it stops, and never quite still
	var ahead := Basis(Vector3.UP, _yaw) * Vector3.FORWARD
	var push := (linear_velocity * Vector3(1, 0, 1) - _flat_v) / dt
	var wob := Vector3(sin(_t * 3.1) + 0.6 * sin(_t * 7.3), 0, sin(_t * 2.3 + 1.0)) * 0.10 * clampf(_flat_v.length(), 0.25, 2.0)
	_lean_v += (-push.limit_length(16.0) * 0.055 + wob - _lean * 60.0 - _lean_v * 8.5) * dt
	_lean = (_lean + _lean_v * dt).limit_length(0.11 * size)
	cat.stunt.at = _stand_at()
	var along := _flat_v.dot(ahead)
	_phase = fposmod(_phase + along * dt / STRIDE, 1.0)
	var m := Toys.motion()
	if m:
		m.mood_playful = 0.8 if state != JET else 0.0
		m.mood_scared = move_toward(m.mood_scared, 0.9 if state == JET else clampf((_flat_v.length() - 2.0) * 0.25, 0.0, 0.45), dt * 3.0)
	if state == JET: cat.stunt.how = &"slide"
	elif flat > 0.45: cat.stunt.how = &"sit"
	else: cat.stunt.how = &"trot" if absf(along) > 0.22 or stick.length() > 0.25 else &"stand"
	if state == FULL and _flat_v.length() < 0.15 and stick.length() > 0.4 and flat < 0.4:
		_jam += dt
		if _jam > 0.45:                                  # wedged: ball and cat jump out of it
			_jam = 0.0
			_jams = mini(_jams + 1, 3)                       # higher each time, until it is over the thing
			linear_velocity = wish.normalized() * 1.7 + Vector3.UP * (1.5 + 0.9 * _jams)
			_boing(-6.0, 1.1)
	else:
		_jam = 0.0
		if _flat_v.length() > 1.8: _jams = 0
	if state == FULL: gone += _flat_v.length() * dt


## The paws of a cat that runs backwards on a ball: on the rubber they are carried forward, in the air they go back.
func _paws(goal: PackedVector3Array) -> void:
	if state == JET or flat > 0.45: return
	const P := preload("res://src/cat/cat_motion_poses.gd")
	var v := clampf(_flat_v.length() / FAST, 0.0, 1.3)
	var go := smoothstep(0.08, 0.5, _flat_v.length())
	var r := maxf(radius(), 0.1)
	var step := lerpf(0.030, 0.052, minf(v, 1.0))
	for i in 4:
		var u := fposmod(_phase + (0.0 if i == 0 or i == 3 else 0.5), 1.0)
		var at := goal[P.PAW + i]
		var down := u < 0.55
		var s := lerpf(1.0, -1.0, u / 0.55) if down else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (u - 0.55) / 0.45))          # + = behind
		at.z = at.z * 0.86 + s * step * go
		at.x *= 0.9
		var high := 0.0 if down else sin((u - 0.55) / 0.45 * PI) * (0.022 + 0.030 * v) * go
		var q := Vector2(at.x + _lean.x, at.z + _lean.z).length()
		at.y += sqrt(maxf(r * r - q * q, 0.0)) - r + high
		goal[P.PAW + i] = at
	var beat := sin(_phase * TAU * 2.0) * 0.007 * go
	goal[P.HIPS].y += beat - 0.018
	goal[P.HIPS].z += 0.012
	goal[P.HIGH].x -= 0.10
	goal[P.LOW].x -= 0.10                                # the back is round, everything has to stay over the middle
	goal[P.HEAD].x -= 0.10
	# the tail is the pole of the tightrope walker
	goal[P.TAIL_UP] = goal[P.TAIL_UP].lerp(Vector3(0.75, 0.95, 0.5), 0.8)
	goal[P.TAIL_SIDE] += Vector3(0.20, 0.45, 0.55) * clampf(sin(_t * 3.1 + 0.8) * 0.7 - (_lean * Basis(Vector3.UP, _yaw)).x * 14.0, -1.3, 1.3)


## The jump key: the ball is a trampoline that rolls on.
func let_go(cat: Cat) -> Vector3:
	var v := _flat_v * 0.85 + cat.wish * 0.7
	if cat.wish.length() < 0.25: v += Basis(Vector3.UP, _yaw) * Vector3.FORWARD * maxf(1.5 - _flat_v.length(), 0.6)          # without the stick it gets off, and does not come down on the ball again
	var up := 5.7 if state != JET else 3.4
	_drop(cat, v + Vector3.UP * up, &"")
	_squeeze(4.0)
	linear_velocity.y = minf(linear_velocity.y, -1.0)
	_boing(-1.0, 1.0)
	return Vector3.ZERO


func _drop(cat: Cat, v: Vector3, by: StringName, spin := Vector2.ZERO) -> void:
	_part(cat)
	if v == Vector3.ZERO: cat.get_off()
	else: cat.launch(v, by, spin)


func _part(cat: Cat) -> void:
	rider = null
	cat.look(&"ball", {})
	_wait = 0.45
	physics_material_override.bounce = BOUNCE
	_seat_shape.set_deferred(&"disabled", true)
	var m := Toys.motion()
	if m:
		m.mood_playful = 0.0
		m.mood_scared = 0.0
	if gone >= 1.0: Toys.trick(&"circus", "Circus %d m" % int(gone), mini(int(gone) * 10, 150), global_position)
	gone = 0.0
	get_tree().create_timer(0.45, true, true).timeout.connect(func() -> void:
		if not is_instance_valid(cat) or rider: return
		remove_collision_exception_with(cat)
		cat.remove_collision_exception_with(solids))


func _throw_off() -> void:
	if rider: _drop(rider, Vector3.UP * 2.0, &"")


# =====================================================================  claws

## The key is held: the claws go in. Three times, or three times as long.
func _claws(cat: Cat, dt: float) -> void:
	if _now() - _pricked > 7.0: pricks = 0
	if state != FULL or not cat.listening() or not Input.is_action_pressed(&"paw") or cat.bite.on: 
		near.hold = 0.0
		return
	var d := global_position - cat.global_position
	if rider != cat and (cat.mode != Cat.Mode.GROUND or d.length() > radius() + 0.42 or Vector3(d.x, 0, d.z).normalized().dot(cat.ahead()) < 0.35): return
	near.hold += dt
	if rider == null:                                    # it hangs on the claws and does not roll away
		if awake: linear_velocity *= Vector3(exp(-9.0 * dt), 1.0, exp(-9.0 * dt))
	if near.hold < HOLD: return
	near.hold = 0.0
	var way := (d.normalized() * -1.0) if rider == null else (Basis(Vector3.UP, _yaw) * Vector3(0.45, 0.55, -0.70)).normalized()
	prick(global_position + way * radius())


func prick(at: Vector3) -> void:
	if state != FULL: return
	wake()
	pricks += 1
	_pricked = _now()
	size = 1.0 - 0.035 * pricks
	_wob_v += 2.2
	Sfx.play(&"claw_fabric", at, 2.0, 1.25)
	Sfx.play(&"ball_hiss", at, 2.0 + pricks * 2.0, 0.9 + 0.12 * pricks)
	Grains.burst(&"clay_dust", at, 26, 0.6, Color(1.15, 1.2, 1.25))                  # the powder that is in every new ball
	World.noise(at, 0.3, &"hiss", self)
	if pricks < PRICKS: return
	var cat := World.cat as Cat
	if rider == null and cat and cat.mode == Cat.Mode.GROUND and cat.global_position.distance_to(global_position) < 0.95: mount(cat)
	jet()


# =====================================================================  the jet

func jet() -> void:
	if state != FULL: return
	wake()
	state = JET
	jets += 1
	pricks = 0
	_t = 0.0
	_said = -99.0
	flat = 0.0
	gravity_scale = 0.0
	physics_material_override.bounce = 0.9
	if gone >= 1.0: Toys.trick(&"circus", "Circus %d m" % int(gone), mini(int(gone) * 10, 150), global_position)
	gone = 0.0
	_way = Basis(Vector3.UP, _yaw) * Vector3(0, 0.35, -1)
	linear_velocity = _way.normalized() * 2.0 + Vector3.UP * 3.0
	_goal = Vector3.INF
	_stuck_at = Vector3.INF
	if _air < 0: _air = Toys.hum(&"ball_jet", &"", self, 2.0)
	Bus.moment.emit(0.45, global_position)
	World.noise(global_position, 0.9, &"jet", self)
	if rider: rider.look(&"ball", {"puff": 1.0, "pupil": 1.0})
	var h := World.human
	if h and h.get("mind") and Plan.room_at(h.global_position) == Plan.room_at(global_position): h.call(&"say", "%s! WHAT have you DONE?" % Cfg.v("game/cat_name"), &"surprised")


## Where to: through one doorway after the other, the ones that the player steers for first.
func _next_goal() -> void:
	var here := Plan.room_at(global_position)
	var best := -INF
	var wish := rider.wish if rider else Vector3.ZERO
	for id: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[id]
		if not o.kind in ["arch", "door"]: continue
		var mid := Vector3(float(o.from + o.to) * 0.5, 0, o.at) if o.run == "x" else Vector3(o.at, 0, float(o.from + o.to) * 0.5)
		var n := Vector3(0, 0, 1) if o.run == "x" else Vector3(1, 0, 0)
		var a := Plan.room_at(mid + n * 0.3)
		var b := Plan.room_at(mid - n * 0.3)
		if here != a and here != b: continue
		if here == b: n = -n                             # n points back into this room
		var to := (mid - global_position) * Vector3(1, 0, 1)
		var score := randf() - to.length() * 0.05 + (to.normalized().dot(wish) * 2.0 if wish.length() > 0.3 else 0.0)
		if o.kind == "door":
			var d: Door = (World.house.get("doors") as Dictionary).get(id)
			if d == null or d.locked or d.angle < 0.2: continue
			score -= 0.2
		if to.length() < 0.5 or -n.dot(_way) < -0.6: score -= 1.0
		if score > best:
			best = score
			_goal = mid - n * 0.9 + Vector3.UP * 1.15


func _fly(s: PhysicsDirectBodyState3D, dt: float) -> void:
	var u := clampf(_t / LONG, 0.0, 1.0)
	size = lerpf(0.93, 0.30, pow(u, 0.8))
	if _goal == Vector3.INF or (_goal - global_position).length() < 0.6: _next_goal()
	var to := _goal - global_position if _goal != Vector3.INF else _way
	var want := (to * Vector3(1, 0, 1)).normalized() * 1.1
	if rider: want += rider.wish * 0.9
	var gate := smoothstep(1.7, 0.7, Vector2(to.x, to.z).length())         # in front of a doorway it means it
	want = want.rotated(Vector3.UP, (sin(_t * 8.0) * 0.95 + sin(_t * 13.7 + 1.0) * 0.5) * (1.0 - 0.75 * gate))
	var high := lerpf(1.0 + 0.55 * sin(_t * 5.1), 1.15, gate)
	want.y = clampf((high - global_position.y) * 1.8, -0.9, 0.9) + sin(_t * 17.0) * 0.25
	_way = _way.slerp(want.normalized(), 1.0 - exp(-7.0 * dt)) if _way.normalized().dot(want.normalized()) > -0.98 else want
	_way = _way.normalized()
	var fast := JET_SPEED * lerpf(1.0, 0.75, u) * clampf(_t / 0.35, 0.35, 1.0)
	s.linear_velocity = s.linear_velocity.lerp(_way * fast, 1.0 - exp(-8.0 * dt))
	_stuck += dt
	if _stuck > 0.16:
		if s.transform.origin.distance_to(_stuck_at) < 0.10:
			_way = Vector3(randf() - 0.5, randf() * 0.7 - 0.1, randf() - 0.5).normalized()
			s.linear_velocity = _way * fast
			_next_goal()
		_stuck = 0.0
		_stuck_at = s.transform.origin


## Four seconds are over, or somebody ends it.
func _empty() -> void:
	if state != JET: return
	Sfx.stop(_air, 0.12)
	_air = -1
	gravity_scale = 1.0
	var at := global_position
	var cat := rider
	if cat:
		cat.look(&"ball", {})
		if cat.mode == Cat.Mode.RIDE: _drop(cat, _flat_v * 0.35 + Vector3.UP * 2.6, &"ball")
		else: _part(cat)
		Toys.trick(&"jet", "Out of breath", 80, at)
	state = SKIN
	_tidy = 0.0
	_to_lamp(at)
	_put_away()


## The body waits at home, unseen. The skin is all that there is.
func _put_away() -> void:
	_off = true
	size = 1.0
	_press.visible = false
	_plume.visible = false
	_put(home)


func _rested() -> void:
	super()
	if _off: solids.collision_layer = 0


## Over the lamp of this room, or on the floor where there is none.
func _to_lamp(from: Vector3) -> void:
	_lamp = null
	var l: LampSwing = LampSwing.all.get(Plan.room_at(from))
	if is_instance_valid(l) and l.rider == null: _lamp = l.shade
	if rag.get_parent(): rag.get_parent().remove_child(rag)
	World.stage.add_child(rag)
	rag.visible = true
	_rag_from = Transform3D(Basis.IDENTITY, from)
	rag.global_transform = _rag_from
	rag.reset_physics_interpolation()
	_rag_fly = 0.0
	set_process(true)


func _rag_goal() -> Transform3D:
	if is_instance_valid(_lamp):
		var l := _lamp.get_parent() as LampSwing
		return _lamp.global_transform * Transform3D(Basis.from_euler(Vector3(0.10, 0.7, -0.16)), Vector3(0.02, -l.deep + l.wide * 0.62, 0.0))
	var h := World.ray(_rag_from.origin + Vector3.UP * 0.05, _rag_from.origin + Vector3.DOWN * 3.0)
	var p: Vector3 = h.position if not h.is_empty() else _rag_from.origin * Vector3(1, 0, 1)
	return Transform3D(Basis.IDENTITY.scaled(Vector3(1.15, 0.13, 1.15)), p + Vector3.UP * 0.035)


func _process(dt: float) -> void:
	if _work >= 0.0 and state == PUMP:
		var was := fposmod(_work / STROKE, 1.0)
		_work += dt
		var k := fposmod(_work / STROKE, 1.0)
		pump_stroke = sin(minf(k / 0.45, 1.0) * PI * 0.5) if k < 0.45 else 0.5 + 0.5 * cos((k - 0.45) / 0.55 * PI)
		_handle.position.y = 0.256 - 0.15 * pump_stroke
		if was < 0.15 and k >= 0.15: pump()
	if _rag_fly < 0.0:
		if _work < 0.0 or state != PUMP: set_process(false)
		return
	_rag_fly += dt / 0.55
	var u := minf(_rag_fly, 1.0)
	var to := _rag_goal()
	var p := _rag_from.origin.lerp(to.origin, u) + Vector3.UP * sin(u * PI) * 0.25 + Vector3(sin(u * 19.0), 0, cos(u * 15.0)) * 0.10 * (1.0 - u)
	rag.global_transform = Transform3D(Basis.from_euler(Vector3(u * 9.0, u * 13.0, 0) * (1.0 - u)) * to.basis, p)
	if u < 1.0: return
	_rag_fly = -1.0
	if is_instance_valid(_lamp):
		rag.reparent(_lamp)
		(_lamp.get_parent() as LampSwing).push(Vector3(randf() - 0.5, 0, randf() - 0.5).normalized() * 0.5)
	Sfx.play(&"ball_skin", p, 4.0)


# =====================================================================  Robin

func _second() -> void:
	if state == FULL:
		if rider and World.human and World.human.get("mind") and gone > 1.0 and _t - _said > 45.0 and World.human.mind.senses.seen and World.human.motion.posture == &"stand" and not World.human.fall.holds():
			_said = _t
			World.human.say(SEES[randi() % SEES.size()], &"surprised")
		return
	if state == JET or World.human == null or World.human.get("mind") == null: return
	_tidy += 1.0
	if _tidy > TIDY and World.human.mind.scene != null and World.human.mind.scene.id != &"ball_pump":
		_tidy = TIDY - 25.0
		World.human.mind.want(&"ball_pump", HumanMind.CHORE, self, 20.0)
	if _tidy > TIDY - 24.0 and pump_stroke == 0.0 and jets > 0 and World.human.mind.scene and World.human.mind.scene.id == &"sleep" and not Toys.is_seen(home.origin): fill()


## Down it comes, and a long look at the cat, and then pumping. A person needs eleven strokes.
static func _pump_scene(s: MindScene) -> void:
	var b := s.thing() as YogaBall
	if b == null or b.state not in [SKIN, PUMP]: return
	s.most = 50.0
	if not await s.empty_hands() or s.over: return
	if b.state == SKIN:
		var at := b.rag.global_position
		if not await s.near(at * Vector3(1, 0, 1), 0.55): return
		s.look(at)
		s.mood(&"oh")
		await s.wait(0.9)
		s.human.reach("r", at if at.y > 0.5 else at + Vector3.UP * 0.1)
		if at.y < 0.6: await s.order(s.human.crouch.bind(38.0, 0.9), 3.0)
		await s.wait(0.6)
		if s.over or b.state != SKIN: return
		Sfx.play(&"ball_skin", at, 0.0, 1.2)
		b.rag.visible = false
		b.state = PUMP
		b.size = 0.22
		s.human.let_go("r")
		if at.y < 0.6: await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)
		s.look(World.cat)
		await s.wait(1.3)
	if not await s.near(PUMP_AT, 0.42) or s.over: return
	b._lie_at_home()
	await s.order(s.human.crouch.bind(30.0, 0.85), 3.0)
	s.human.reach("r", b._handle.get_node(^"Grip"), &"down")
	s.look(b.global_position)
	b._work = 0.0
	b.set_process(true)
	await s.until(func() -> bool: return b._work < 0.0 or b.state != PUMP or b.size > 0.985, 12.0)
	b._rest_pump()
	s.human.let_go("r")
	if s.over: return
	b.fill()
	await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)
	s.look(b.global_position)
	await s.wait(0.6)
	s.look(World.cat)
	var line: Array = SAYS[randi() % SAYS.size()]
	await s.wait(s.human.say(line[0], line[1]) + 0.5)
	s.tell(&"clean")


## Small and flat beside the pump.
func _lie_at_home() -> void:
	_off = false
	_press.visible = true
	var s := size
	_put(home)
	size = s
	_shape_up()
	global_position.y = home.origin.y - R + radius()


func _rest_pump() -> void:
	_work = -1.0
	pump_stroke = 0.0
	_handle.position.y = 0.256


## One stroke.
func pump() -> void:
	size = minf(size + 0.075, 1.0)
	_wob_v += 1.4
	Sfx.play(&"ball_pump", PUMP_AT + Vector3.UP * 0.2, 0.0, 0.85 + size * 0.3)
	_shape_up()
	global_position.y = home.origin.y - R + radius()


## Round and good again, at home, whatever it was.
func fill() -> void:
	if rider: _throw_off()
	if _air >= 0: Sfx.stop(_air)
	_air = -1
	var away := state != FULL
	state = FULL
	_off = false
	gravity_scale = 1.0
	size = 1.0
	flat = 0.0
	pricks = 0
	_rag_fly = -1.0
	rag.visible = false
	_press.visible = true
	_shape_up()
	if away: _put(home)


# =====================================================================  the ball

func _is_watched() -> bool: return rider != null


func _look_after() -> void:
	if rider and rider.mode != Cat.Mode.RIDE: _part(rider)


func _may_rest() -> bool: return rider == null and state != JET and flat < 0.02 and _now() - _pricked > 0.5


func _woke() -> void: _flat_v = Vector3.ZERO


func _rests() -> void:
	_flat_v = Vector3.ZERO
	_wob = 0.0
	_shape_up()


## Paws and noses. A ball of this size does not mind where it is hit.
func shove(at: Vector3, impulse: Vector3) -> void:
	if state == SKIN or state == PUMP: return
	wake()
	var way := Vector3(impulse.x, 0, impulse.z)
	var hard := way.length()
	if hard < 0.001: return
	way /= hard
	var want := clampf(hard * 3.6, 0.25, 3.4)
	var has := linear_velocity.dot(way)
	if has < want: linear_velocity += way * (want - has)
	if hard > 0.25:
		_wob_v += 1.2
		_boing(-9.0, 1.2)


## A light ball with a spring in it: only the ball itself is a sphere that rolls, its feet are one point.
func _stand(s: PhysicsDirectBodyState3D, _dt: float) -> void:
	grounded = 0
	_sunk = 0.0
	var c := s.transform.origin
	_ray.from = c
	_ray.to = c + Vector3.DOWN * (radius() + 0.035)
	var h := s.get_space_state().intersect_ray(_ray)
	if h.is_empty() or (h.normal as Vector3).y < 0.6: return
	grounded = 1
	if h.collider:
		floor_surf = World.surface(h.collider)
		_bed = CatBounce.of(h.collider)
var _bed := 0.0


func _roll(s: PhysicsDirectBodyState3D, dt: float) -> void:
	_t += dt
	var v := s.linear_velocity
	if rider and rider.mode != Cat.Mode.RIDE:
		var c := rider
		c.look(&"ball", {})
		_part(c)
	if state == JET:
		_fly(s, dt)
		v = s.linear_velocity
		_flat_v = Vector3(v.x, 0, v.z)
		_w = Vector3(sin(_t * 3.0), cos(_t * 2.0), sin(_t * 5.0 + 1.0)) * 9.0
		if _t > LONG: _empty.call_deferred()
		return
	# the floor throws it up again, a bed more than anything else
	if _was.y < -0.7 and v.y > _was.y + 0.5 and grounded > 0:
		var fall := -_was.y
		_squeeze(fall)
		_boing(clampf(fall * 3.0 - 14.0, -16.0, 1.0), clampf(1.15 - fall * 0.04, 0.8, 1.15))
		if _bed > 0.8 and rider == null: v.y = minf(maxf(v.y, fall * 1.02), 6.4)
	var f := Vector3(v.x, 0, v.z)
	if grounded > 0:
		var soft := floor_surf in [&"carpet", &"fabric"]
		var wish := rider.wish if rider and flat < 0.5 else Vector3.ZERO
		if wish.length() > 0.2:
			var most := (RUN if rider.running else FAST) * minf(wish.length(), 1.0) * (0.85 if soft else 1.0)
			var rate := PULL if f.dot(wish) > 0.0 or f.length() < 0.6 else PULL * 1.25
			f = f.move_toward(wish.normalized() * most, rate * dt) + _guide * dt
		else: f = f.move_toward(Vector3.ZERO, ((0.75 if soft else 0.34) + (0.35 if rider else 0.0) + flat * 14.0) * dt)
		_w = Vector3.UP.cross(f) / maxf(radius(), 0.08)
	elif rider: f = f.move_toward(rider.wish * f.length(), 1.5 * dt)
	if v.y > 7.5: v.y = 7.5
	s.linear_velocity = Vector3(f.x, v.y, f.z)
	_flat_v = f


func _squeeze(fall: float) -> void: _wob_v = maxf(_wob_v, minf(fall, 7.0) * 1.25)


func _boing(db: float, pitch: float) -> void:
	if _t - _last_boing < 0.09 and _t >= _last_boing: return
	_last_boing = _t
	Toys.sound(&"ball_boing", &"boing_big", global_position, db, pitch)
	World.noise(global_position, clampf(0.35 + db * 0.02, 0.08, 0.5), &"bump", self)
var _last_boing := -1.0


func _move(dt: float) -> void:
	# a spring of rubber
	for i in 2:
		_wob_v += (-_wob * 620.0 - _wob_v * 13.0) * dt * 0.5
		_wob = clampf(_wob + _wob_v * dt * 0.5, -0.16, 0.30)
	_weigh(dt)
	_q = (Quaternion(_w.normalized(), _w.length() * dt) * _q).normalized() if _w.length() > 0.01 else _q
	if grounded == 0: _w *= exp(-0.4 * dt)
	_shape_up()
	if _air >= 0: Sfx.tune(_air, 2.0 - 5.0 * _t / LONG, 0.85 + 0.75 * _t / LONG)
	_look_for_door -= dt
	if _look_for_door <= 0.0 and (_flat_v.length() > 0.4 or rider):
		_look_for_door = 0.15
		_through_door()
	if rider == null: _guide = Vector3.ZERO
	elif Engine.get_physics_frames() % 3 == 0: _guide = _to_middle(rider.wish)
	if state != JET: super(dt)
	else:
		_room_wait -= dt
		if _room_wait <= 0.0:
			_room_wait = 0.2
			_follow_room()
		if not Props.INSIDE.has_point(global_position):
			global_position = global_position.clamp(Props.INSIDE.position + Vector3.ONE * 0.4, Props.INSIDE.end - Vector3.ONE * 0.4)
			linear_velocity = (Plan.center(Plan.room_at(global_position)) + Vector3.UP * 1.2 - global_position).normalized() * 3.0


## Forty kilograms, and what comes after them.
func _weigh(dt: float) -> void:
	var press := rider != null and rider.weight > 20.0 and state == FULL
	if press:
		if not _heavy:
			_heavy = true
			_boing(3.0, 0.6)
			Sfx.play(&"ball_hiss", global_position, -6.0, 0.6)
		flat = move_toward(flat, 1.0, dt * 6.0)
		return
	if not _heavy: return
	_heavy = false
	flat = 0.0
	_wob_v = -9.0
	Toys.sound(&"boing_big", &"boing_big", global_position, 5.0, 0.8)
	linear_velocity = Vector3(linear_velocity.x, 7.0, linear_velocity.z)
	if rider == null: return
	Toys.trick(&"ricochet", "Forty kilograms less", 60, global_position)          # the weight went while the cat was on it: up they go
	_drop(rider, _flat_v * 0.5 + Vector3.UP * 8.6, &"ball", Vector2(-7.0, 0.0))


## How it looks and what it touches with, from size, flat and the spring.
func _shape_up() -> void:
	var r := radius()
	if not is_equal_approx(_ball.radius, r):
		if r > _ball.radius and awake and grounded > 0: global_position.y += r - _ball.radius
		_ball.radius = r
		_still_ball.radius = r
		_seat_shape.position.y = r + 0.16
		perch.position.y = r
	var y := size * (1.0 - 0.74 * flat) * (1.0 - _wob)
	var x := size * sqrt((1.0 - 0.74 * flat) / maxf((1.0 - 0.74 * flat) * (1.0 - _wob), 0.05)) * lerpf(1.0, 1.62, flat)
	if size < 0.6 and state == PUMP:                     # a ball without air is no ball
		x = lerpf(0.75, size, size / 0.6)
	_plume.visible = state == JET
	if state == JET:                                     # loose rubber flutters, more and more
		var f := (0.05 + 0.10 * _t / LONG) * sin(_t * 43.0)
		x *= 1.0 + f
		y *= 1.0 - f
		var back := -_way.normalized()
		_plume.transform = Transform3D(Basis(Quaternion(Vector3.UP, back)) if back.y > -0.99 else Basis.IDENTITY, back * r * 0.96)
	_press.scale = Vector3(x, y, x)
	_press.position.y = -r * _wob * 0.8
	_skin.quaternion = _q


func _hit(what: Object, at: Vector3, speed: float, normal: Vector3) -> void:
	var little := what is Prop and (what as Prop).mass < 1.5
	_wob_v += minf(speed, 5.0) * (0.35 if little else 0.9)
	_boing(clampf(speed * 4.0 - 15.0, -16.0, 2.0) - (8.0 if little else 0.0), clampf(1.25 - speed * 0.05, 0.85, 1.25))
	if what is Prop:
		(what as Prop).touch(&"cat")
		if (what as Prop).mass < 1.0 and _was.length() > 1.0: (what as Prop).apply_central_impulse((_was * 0.5 + Vector3.UP * 0.9) * (what as Prop).mass)          # skittles
	elif what is CollisionObject3D and (what as CollisionObject3D).collision_layer & World.L_HUMAN:
		if speed > 1.1 and World.human.has_method(&"slip"):
			var push := _was
			if not World.human.call(&"slip", &"ball", push): get_tree().create_timer(0.25, false).timeout.connect(func() -> void: if is_instance_valid(World.human): World.human.call(&"slip", &"ball", push))          # in the middle of a step: a moment later then
		return
	elif what.has_method(&"shove"): what.call(&"shove", at, _was * (1.8 if rider else 0.7))
	if rider == null or little or state == JET: return
	if rider.camera: rider.camera.kick(clampf(speed * 0.09, 0.0, 0.35))
	if speed < THROWS: return
	var n := Vector3(normal.x, 0, normal.z).normalized()
	_back.call_deferred(n, speed)


## The wall gives everything back.
func _back(n: Vector3, speed: float) -> void:
	if rider == null: return
	Toys.trick(&"ricochet", "Ricochet", 40, global_position)
	Bus.moment.emit(0.35, global_position)
	linear_velocity = n * speed * 0.55 + Vector3.UP * 1.4
	_drop(rider, n * clampf(speed * 1.45, 3.2, 6.2) + Vector3.UP * 4.6, &"ball", Vector2(9.0, 0.0))


# --- doors ---

## A leaf that stands half open is in the way: the ball pushes it wide open.
func _through_door() -> void:
	if World.house == null: return
	for d: Door in (World.house.get("doors") as Dictionary).values():
		if d.locked or d.speed > 0.5 or d.angle < 0.12 or d.angle > 1.5 or d._goal >= 0.0: continue
		var robin := World.human as Human
		if robin and robin.trip and robin.trip.holds_door(d): continue
		var at := d.pose_at(0.0) * Vector3(d.wide * 0.5, 0.0, 0.0)
		var to := Vector3(at.x - global_position.x, 0, at.z - global_position.z)
		if to.length() > (2.2 if state == JET else 1.25) or state != JET and to.dot(_flat_v) < -0.1: continue
		d.open_to(100.0, 7.0 if state == JET else 4.0)
		Sfx.play(&"door_bump", d.global_position + Vector3.UP, -6.0)


## A little help to the middle of a doorway, metres per second².
func _to_middle(wish: Vector3) -> Vector3:
	if wish.length() < 0.3: return Vector3.ZERO
	for o: Dictionary in Plan.OPENINGS.values():
		if o.kind == "window" or float(o.to - o.from) > 1.6: continue
		var p := global_position
		var x: bool = o.run == "x"
		var off := (p.z if x else p.x) - float(o.at)
		var aside := (p.x if x else p.z) - float(o.from + o.to) * 0.5
		var on := wish.z if x else wish.x
		if absf(off) > 1.0 or absf(aside) > 0.75 or absf(on) < 0.4 or absf(off) > 0.3 and off * on > 0.0: continue
		var fast := _flat_v.x if x else _flat_v.z
		var help := clampf(-aside * 26.0 - fast * 7.0, -13.0, 13.0)
		return Vector3(help, 0, 0) if x else Vector3(0, 0, help)
	return Vector3.ZERO

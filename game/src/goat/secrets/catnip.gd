class_name Catnip
extends Node
## Catnip. A tin stands on top of the kitchen cupboards, and once a day a small bag falls out of the drawer with the tea. Roll in it, and for 25 seconds the cat sees the world as it is: nothing in this room weighs
## anything. The things rise and turn, the cat swims (stick and view, jump = a stroke, paw = a push), and what is hit soon hangs still. Two seconds before the end a hum rises. Then everything comes down at once.
##   Catnip.now.begin()   is_on()   stop(crash)   things: what floats
## All of it ends with Bus.spells_end, and every thing gets its weight back wherever it is.

const LONG := 25.0
const WARN := 2.0                ## the hum before the end
const MOST := 40
const LOW := 0.75                ## metres: the things hang between these heights
const HIGH := 1.95
const WHO := &"catnip"
const TIN := Vector3(-2.62, 2.1315, -4.80)

static var now: Catnip

var things: Array[Prop] = []
var left := 0.0
var trips := 0
var crashed := 0                 ## things that came down the last time
var _high := {}                  ## thing -> its height
var _cat: Cat
var _veil: ColorRect
var _layer: CanvasLayer
var _mat := ShaderMaterial.new()
var _how := 0.0
var _hum := -1
var _hummed := false
var _bag_day := -1
var _tin_day := -1
var _stroke := 0.0
var _wash := -1.0
var _wait: Array[Prop] = []      ## these rise next, a few in every tick


static func steps() -> Array:
	return [{"at": 748, "name": "Hiding the catnip", "run": func() -> void:
		if World.cat == null or World.props == null or Secrets.me == null: return
		HumanMind.add_scene(&"catnip_after", _after)
		Secrets.me.add_child(Catnip.new())}]


const AFTER := [["surprised", "What HAPPENED in here?"], ["worried", "Was that an EARTHQUAKE?"], ["surprised", "I was gone for ONE minute."]]
const INNOCENT := [["calm", "And you have slept through all of it. Good."], ["sigh", "You did not see ANYTHING. Of course not."], ["worried", "Smokey? Why are your eyes so BIG?"]]

## Robin comes running, finds the kitchen on the floor, and a cat that washes a paw.
static func _after(s: MindScene) -> void:
	s.most = 32.0
	s.mood(&"oh")
	s.sound(&"gasp")
	var c := World.cat as Cat
	await s.near(c.global_position, 1.5, &"hurry")
	if s.over: return
	var line: Array = AFTER[now.trips % AFTER.size()] if now else AFTER[0]
	s.look(s.human.global_position + (-s.human.global_basis.z).rotated(Vector3.UP, 0.7) * 1.5)
	await s.wait(0.9)
	s.look(s.human.global_position + (-s.human.global_basis.z).rotated(Vector3.UP, -0.7) * 1.5)
	await s.wait(s.human.say(line[1], StringName(line[0])) + 0.3)
	if s.over: return
	s.look(c)
	await s.face(c.global_position)
	await s.wait(1.6)                            # they look at each other
	if s.over: return
	line = INNOCENT[now.trips % INNOCENT.size()] if now else INNOCENT[0]
	await s.wait(s.human.say(String(line[1]).replace("Smokey", str(Cfg.v("game/cat_name"))), StringName(line[0])) + 0.4)
	s.tell(&"notice")


## The place where it can be smelled.
class Roll extends Interact:
	var of: Prop
	var _purr := 0.0

	func _init(p: Prop) -> void:
		super()
		of = p
		verb = &"scratch"
		pose = &"knead"
		prompt = "Roll in the catnip"
		rank = 1.7
		put_on(p, Vector3(0, 0.03, 0), 0.13)

	func can(cat: Cat) -> bool:
		if Catnip.now == null or Catnip.now.is_on() or Catnip.now.is_empty(of) or of.is_broken or of.carried and cat.holding != of: return false
		var s: Variant = Interact.around(cat, of.global_position)
		if s == null: return false
		spot = s
		mouth = of.center()
		return true

	func begin(cat: Cat) -> void:
		super(cat)
		Sfx.play(&"sniff", cat.global_position, 6.0)
		Sfx.play(&"crinkle_bag", of.global_position)

	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		_purr -= dt
		if _purr < 0.0:
			_purr = 0.35
			Sfx.play([&"rustle", &"crinkle_bag", &"meow_trill"].pick_random(), cat.global_position, 4.0, 1.1)
			Grains.toss(&"needles", of.center(), Vector3(0, 0.9, 0), 6, 0.7, Color(1.6, 1.7, 1.3))
		if time < 1.3: return true
		Catnip.now.use_up(of)
		Catnip.now.begin.call_deferred()
		return false


func _init() -> void:
	name = "Catnip"
	now = self


func _ready() -> void:
	process_physics_priority = 23
	_layer = CanvasLayer.new()
	_layer.layer = -1
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = load("res://shaders/ui/catnip.gdshader")
	_veil.material = _mat
	_layer.add_child(_veil)
	add_child(_layer)
	_mat.set_shader_parameter("how", 0.0)            # drawn once now, so that the first time does not wait for its shader
	if World.is_booted: _layer.visible = false
	else: World.booted.connect(func() -> void: _layer.visible = false, CONNECT_ONE_SHOT)
	if World.house and World.house.get_node_or_null(^"Kitchen"):
		Roll.new(Props.make(&"catnip_tin", Transform3D(Basis(Vector3.UP, 0.5), TIN), {"title": "catnip tin"}))
		var drawer := World.house.find_child("DrawerMid", true, false) as Leaf
		if drawer: drawer.opened.connect(_bag_falls.bind(drawer))
	Bus.spells_end.connect(func(_why: StringName) -> void: stop(true))
	Secrets.keep("catnip", self)


func _exit_tree() -> void:
	if now == self: now = null
	things.clear()


func is_on() -> bool: return left > 0.0


func _day() -> int: return World.clock.day if World.clock else 1


func is_empty(p: Prop) -> bool: return p.has_meta("used") or p.kind == &"catnip_tin" and _tin_day == _day()


func use_up(p: Prop) -> void:
	if p.kind == &"catnip_tin": _tin_day = _day()
	else: p.set_meta("used", true)


func _bag_falls(drawer: Leaf) -> void:
	if _bag_day == _day() or World.state != &"playing": return
	_bag_day = _day()
	var id := drawer.get_instance_id()             # the drawer may be gone by then
	get_tree().create_timer(0.35, false).timeout.connect(func() -> void:
		var from := instance_from_id(id) as Leaf
		if from == null: return
		var at := from.global_transform * Vector3(0.02, 0.10, 0.075)
		var bag := Props.make(&"catnip_bag", Transform3D(Basis(Vector3.UP, 0.7), at), {"title": "catnip"}, false)
		bag.linear_velocity = from.global_basis.z * 0.5
		Roll.new(bag)
		Sfx.play(&"crinkle_bag", at))


# =====================================================================  the trip

func begin() -> void:
	var cat := World.cat as Cat
	if is_on() or cat == null or cat.mode == Cat.Mode.CARRIED or World.state != &"playing": return
	if not cat.float_on({"who": WHO, "kind": &"free", "speed": 2.5, "grip": 2.4, "on_key": _key, "on_end": _cat_falls}): return
	_cat = cat
	trips += 1
	left = LONG
	crashed = 0
	_hummed = false
	_wash = -1.0
	_stroke = 0.0
	cat.floating.v = Vector3.UP * 1.1
	cat.look(WHO, {"pupil": 1.0, "puff": 0.25})
	_layer.visible = true
	_hum = Sfx.loop(&"crowd_purr" if Sfx.find(&"crowd_purr") != &"" else &"purr_deep", cat, 0.0, 0.7)
	if World.light: World.light.mood(WHO, Color(1.0, 0.88, 1.0), 0.6, 0.0)
	Secrets.find("catnip", cat.global_position)
	Toys.trick(&"catnip", "You were there", 80, cat.global_position)
	var room := Plan.room_at(cat.global_position)
	_wait.clear()
	for p in Props.near(cat.global_position, 6.5):
		if _wait.size() >= MOST: break
		if Plan.room_at(p.global_position) == room and p.mass < 5.0 and not p.carried and not p.is_broken and p.claimed_by == &"" and not p.kind in [&"twig", &"bauble"] and _is_open(cat, p): _wait.append(p)


## What lies in a cupboard or in the refrigerator stays there.
static func _is_open(cat: Cat, p: Prop) -> bool:
	var h := cat.ray(cat.global_position + Vector3.UP * 0.9, p.center() + Vector3.UP * 0.05)
	return h.is_empty() or (h.position as Vector3).distance_to(p.center()) < 0.22 or cat.ray(cat.global_position + Vector3.UP * 0.12, p.center()).is_empty()


func _lift(p: Variant) -> void:
	if not is_instance_valid(p) or not (p as Prop).claim(WHO): return
	var q := p as Prop
	q.touch(&"cat")
	q.freeze = false
	q.gravity_scale = 0.0
	q.linear_damp = 1.1
	q.angular_damp = 0.25
	q.sleeping = false
	q.linear_velocity = Vector3(randf_range(-0.12, 0.12), randf_range(0.5, 0.9), randf_range(-0.12, 0.12))
	q.angular_velocity = Vector3(randf_range(-1.0, 1.0), randf_range(-1.4, 1.4), randf_range(-1.0, 1.0))
	things.append(q)
	_high[q] = randf_range(LOW, HIGH)


## jump: a stroke to where the player looks. flop: once round the long axis.
func _key(key: StringName) -> bool:
	if key == &"jump" and _cat:
		var d := _cat.view_dir()
		if _cat.stick.length() > 0.2: d = (d * _cat.stick.y + d.cross(Vector3.UP).normalized() * _cat.stick.x).normalized()
		_cat.floating.v += (d + Vector3.UP * 0.35) * 1.9
		Sfx.play(&"swat", _cat.global_position, 6.0, 0.7)
	elif key == &"flop": _stroke = 0.9
	return true


func _paw() -> void:
	var from := _cat.global_position + Vector3.UP * 0.12
	var d := _cat.view_dir()
	var hit := 0
	for p in things:
		if not is_instance_valid(p): continue
		var to := p.center() - from
		if to.length() > 0.62 or to.normalized().dot(d) < 0.25: continue
		p.apply_impulse((d * 3.2 + to.normalized()) * p.mass, Vector3(0, 0.01, 0))
		p.angular_velocity += Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
		hit += 1
	Sfx.play(&"swat", from)
	if hit: Sfx.play(&"paw", from + d * 0.3, 4.0)
	_cat.floating.v -= d * 0.5


func _physics_process(dt: float) -> void:
	if _wash >= 0.0: _wash_paw(dt)
	if left <= 0.0: return
	left -= dt
	for i in 2: if not _wait.is_empty(): _lift(_wait.pop_front())
	if _cat and _cat.listening() and Input.is_action_just_pressed(&"paw"): _paw()
	_stroke = maxf(_stroke - dt, 0.0)
	if _cat and not _cat.floating.how.is_empty(): _cat.floating.how.roll = 7.0 if _stroke > 0.0 else 0.0
	var t := Props.now()
	for p: Variant in things:
		if not is_instance_valid(p): continue
		var q := p as Prop
		if q.is_broken: continue
		var goal: float = _high[q] + 0.06 * sin(t * 0.9 + q.get_instance_id() % 7)
		q.apply_central_force(Vector3(0.05 * sin(t * 0.5 + q.global_position.z * 2.0), clampf((goal - q.global_position.y) * 1.6, -0.5, 0.8), 0.05 * cos(t * 0.45 + q.global_position.x * 2.0)) * q.mass)
		q.who_time = t                                   # whatever becomes of it: it was the cat
	if left < WARN and not _hummed:
		_hummed = true
		Sfx.play(&"wind_gust", _cat.global_position if _cat else Vector3.ZERO, 16.0, 1.3)
	if _hum >= 0: Sfx.tune(_hum, 2.0 if not _hummed else 6.0, 0.7 if not _hummed else 0.8 + (WARN - maxf(left, 0.0)) * 0.55)
	if left <= 0.0: stop(false)


func _process(dt: float) -> void:
	_how = move_toward(_how, 1.0 if left > 0.0 else 0.0, dt * (0.7 if left > 0.0 else 2.5))
	if not _layer.visible or not World.is_booted: return
	_mat.set_shader_parameter("how", smoothstep(0.0, 1.0, _how))
	_mat.set_shader_parameter("moves", clampf(float(Cfg.v("video/shake")), 0.0, 1.0))
	_mat.set_shader_parameter("rush", clampf((WARN - left) / WARN, 0.0, 1.0) if left > 0.0 else 0.0)
	if _how <= 0.0 and left <= 0.0: _layer.visible = false


## Something else has the cat now, or has thrown it.
func _cat_falls() -> void: if left > 0.0: stop(true)


## The weight is back. early: broken off, nobody claps for that.
func stop(early: bool) -> void:
	if _cat == null and things.is_empty() and _wait.is_empty(): return
	left = 0.0
	_wait.clear()
	Sfx.stop(_hum, 0.15)
	_hum = -1
	var middle := Vector3.ZERO
	for p: Variant in things:
		if not is_instance_valid(p): continue
		var q := p as Prop
		q.unclaim(WHO)
		q.freeze = false
		q.start_again()
		q.touch(&"cat")
		q.linear_velocity = q.linear_velocity * 0.6 + Vector3.DOWN * 0.8
		crashed += 1
		middle += q.global_position
	if crashed > 0: middle /= crashed
	things.clear()
	_high.clear()
	if World.light: World.light.mood(WHO, Color.WHITE, 0.0, 0.0)
	var cat := _cat
	_cat = null
	if cat == null: return
	cat.look(WHO, {})
	if not cat.floating.how.is_empty() and cat.floating.how.get("who") == WHO: cat.float_off()
	if early: return
	Bus.moment.emit(1.0, middle if crashed > 0 else cat.global_position)
	World.noise(cat.global_position, 0.9, &"crash", cat)
	_wash = 0.0
	var r := World.human as Human
	if crashed > 4 and r and r.mind and not r.motion.face.asleep and r.global_position.distance_to(cat.global_position) < 13.0: r.mind.want(&"catnip_after", HumanMind.STERN, cat, 10.0)


## And what is this cat doing? It washes a paw. Unless the player wants something else.
func _wash_paw(dt: float) -> void:
	var cat := World.cat as Cat
	_wash += dt
	if _wash > 5.0 or cat.wish != Vector3.ZERO or cat.mode == Cat.Mode.FLOP or cat.mode == Cat.Mode.CARRIED: _wash = -1.0
	elif _wash > 1.0 and cat.mode == Cat.Mode.GROUND and not cat.is_busy():
		_wash = -1.0
		cat.acts.groom()


func pack() -> Dictionary: return {"bag": _bag_day, "tin": _tin_day}


func unpack(d: Dictionary) -> void:
	stop(true)
	_wash = -1.0
	_bag_day = int(d.get("bag", -1))
	_tin_day = int(d.get("tin", -1))

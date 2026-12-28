extends Node3D
## The first ten seconds in the hall: whoever slides out of the sleeve sees at once what one can do here. Everything on the cushion answers: the velvet keeps strokes and gives way under paws, a landing runs through it
## as a wave that lets small things hop and the great ball of yarn sway, one tap sends the ball off, and a dust bunny shows the way.
##   thump(at, how_much)       something has come down on the cushion
## Asleep with the place, it costs nothing in the house. It begins again at each visit.

const Ball := preload("res://src/under/welcome/ball.gd")
const Hello := preload("res://src/under/welcome/hello.gd")
const Velvet := preload("res://src/under/welcome/velvet.gd")
const Giant := preload("res://src/under/giant.gd")
const Cloud := preload("res://src/under/sneeze/cloud.gd")

const TOP := 2.4
const DECK := Rect2(18.05, -3.5, 7.45, 7.0)
const LANDS := 23.42                 ## x where the slide ends and the cat comes down on the cushion
const WAVE := 5.0                    ## metres per second: so fast a landing runs through the cushion
const FAR := 2.6                     ## and so far
## The button lies where the fingers of above/ get to (Fingers.LAND). They found nothing on the cushion any more.
const SMALL := [[&"coin", 2.4, Vector3(24.62, TOP, -0.52), 0.5], [&"button", 2.2, Vector3(23.90, TOP, -1.02), 1.2], [&"hair_tie", 1.6, Vector3(24.66, TOP, 0.26), 0.0]]
const PAW := 0.019                   ## the radius of a paw in the velvet
const LINT := Color(0.66, 0.66, 0.58)

var ball: Ball
var hello := Hello.new()
var velvet: Velvet
var small: Array[Prop] = []
var cost_usec := 0

var _under: Node3D
var _begins := false
var _slides := false                 ## the cat is on its way down the slide
var _tips := PackedVector3Array()
var _down := PackedByteArray()       ## which paws stand
var _was_here := false
var _last := Vector3.ZERO            ## the end of the last stroke of a belly
var _knead := 0.0
var _side := 1
var _waves: Array[Dictionary] = []   ## {at, much, far}


func _init() -> void:
	name = "Welcome"
	_tips.resize(4)
	_down.resize(4)
	process_priority = 6             # after the body of the cat, whose paws press into the velvet
	set_process(false)
	set_physics_process(false)


func build(under: Node3D, on: Velvet) -> void:
	_under = under
	velvet = on
	ball = Ball.new()
	add_child(ball)
	await ball.build(under, velvet)
	for a: Array in SMALL:
		small.append(Giant.thing(a[0], Transform3D(Basis(Vector3.UP, a[3]), a[2]), {"times": a[1]}))
		await under.call(&"breath")
	(World.cat as Cat).landed.connect(_landed)
	set_process(true)
	set_physics_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENABLED: _begins = true
	if what == NOTIFICATION_DISABLED:          # a cloud that hangs in the air now would hang there until the next visit
		for from: Node in [self, ball]:
			if from: for c in from.get_children(): if c is MeshInstance3D and (c as MeshInstance3D).mesh == Cloud._balls: c.queue_free()


## A new visit. The other parts have been woken by now, the herd sits at home.
func _begin() -> void:
	_begins = false
	_waves.clear()
	_slides = _under.is_travelling
	ball.home_again()
	for i in small.size():
		var p := small[i]
		if not is_instance_valid(p) or p.carried or not DECK.grow(40.0).has_point(Vector2(p.global_position.x, p.global_position.z)): continue          # it was carried home
		p.global_transform = Transform3D(Basis(Vector3.UP, SMALL[i][3]), SMALL[i][2])
		p.linear_velocity = Vector3.ZERO
		p.angular_velocity = Vector3.ZERO
		p.reset_physics_interpolation()
		p.start_again()
		p.sleeping = true
	hello.begin(_under)
	if not _slides: hello.startle((World.cat as Cat).global_position)


func _physics_process(dt: float) -> void:
	if not _under.inside: return
	var t0 := Time.get_ticks_usec()
	if _begins: _begin()
	var cat := World.cat as Cat
	if _slides and (cat.global_position.x > LANDS or not _under.is_travelling):
		_slides = false
		thump(cat.global_position, 1.0)
		hello.startle(cat.global_position)
	hello.tick(dt)
	_run_on(dt)
	if on_cushion(cat.global_position): _traces(cat, dt)
	cost_usec = Time.get_ticks_usec() - t0


static func on_cushion(p: Vector3) -> bool: return p.y > 2.2 and p.y < 4.2 and DECK.has_point(Vector2(p.x, p.z))


# --- a landing ---

func _landed(fall: float, _high: float) -> void:
	var at := (World.cat as Cat).global_position
	if _under.inside and is_physics_processing() and fall > 1.2 and on_cushion(at) and at.y < 2.6: thump(at, clampf(fall / 5.0, 0.25, 1.0))


func thump(at: Vector3, much: float) -> void:
	_waves.append({"at": at, "much": much, "far": 0.0})
	Cloud.puff(self, at + Vector3.UP * 0.04, 0.16 + 0.20 * much)
	Grains.burst(&"fluff", at + Vector3.UP * 0.05, int(6 + 14 * much), 0.7 + 0.5 * much, LINT)
	for i in 9:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0 + randf() * 0.4)
		velvet.stroke(at + way * randf_range(0.10, 0.17), way, 0.13, 0.55 * much)


## The wave reaches one thing after the other.
func _run_on(dt: float) -> void:
	for w: Dictionary in _waves:
		var before: float = w.far
		w.far += WAVE * dt
		for p in small:
			if not is_instance_valid(p) or p.carried or not on_cushion(p.global_position): continue
			var d: float = p.global_position.distance_to(w.at)
			if d >= before and d < w.far: _hop(p, w.much * (1.0 - d / FAR), w.at)
		var to_ball: float = ball.middle().distance_to(w.at)
		if to_ball >= before and to_ball < w.far: ball.rock((ball.middle() - w.at).normalized() * 0.34 * w.much)
	for i in range(_waves.size() - 1, -1, -1): if _waves[i].far > FAR: _waves.remove_at(i)


func _hop(p: Prop, much: float, from: Vector3) -> void:
	if much <= 0.05: return
	var way := p.global_position - from
	way.y = 0.0
	p.sleeping = false
	p.apply_central_impulse((Vector3.UP * lerpf(0.9, 2.1, much) + way.normalized() * 0.22 * much) * p.mass)
	p.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * 13.0 * much
	Sfx.play(&"soot_trickle", p.global_position, -8.0, randf_range(1.6, 2.0))


# --- what the cat leaves in the velvet ---

func _traces(cat: Cat, dt: float) -> void:
	var at := cat.global_position
	var flat := cat.pose in [&"slide", &"flop", &"roll"] or cat.mode == Cat.Mode.SQUEEZE or _slides
	if flat:
		if at.distance_to(_last) > 0.035:
			for off: float in [-0.055, 0.0, 0.055]: velvet.stroke(at + cat.global_basis.x * off, at - _last, 0.115, 0.7)
			_last = at
		return
	_last = at
	if cat.pose == &"knead": _dough(cat, dt)


## It treads, one paw after the other, and each time it pulls the pile towards itself.
func _dough(cat: Cat, dt: float) -> void:
	_knead += dt
	if _knead < 0.42: return
	_knead = 0.0
	_side = -_side
	var m := Toys.motion()
	if m == null: return
	var p := m.paw_at(_side)
	velvet.stroke(p, cat.global_basis.z, 0.075, 0.9)
	velvet.stroke(p + cat.global_basis.z * 0.03, cat.global_basis.z, 0.06, 0.8)
	if randf() < 0.5: Grains.toss(&"fluff", p, Vector3.UP * 0.35, 2, 0.25, LINT)


## Paws sink in as long as they stand there, and turn the pile over when they come down.
func _process(_dt: float) -> void:
	if not _under.inside: return
	velvet.detail(get_viewport().get_camera_3d())
	var cat := World.cat as Cat
	var here := on_cushion(cat.global_position)
	if here:
		_paws(cat)
	elif _was_here:
		_down.fill(0)
		for i in 7: velvet.lift(i)
	_was_here = here
	# The ball can roll off and loose things can land after the cat leaves.
	# Send the final release to both materials, then skip unchanged frames.
	for k in small.size():
		var p := small[k]
		if is_instance_valid(p) and not p.carried and on_cushion(p.global_position) and p.global_position.y < TOP + 0.03: velvet.press(8 + k, p.global_position + Vector3.DOWN * 0.003, p.look.box.size.x * 0.5)
		else: velvet.lift(8 + k)
	velvet.show_dents()


func _paws(cat: Cat) -> void:
	var m := Toys.motion()
	var x := cat.get_global_transform_interpolated()
	for i in 4:
		var tip := x * m.rig.tip[i] if m else x.origin
		var stands := tip.y < TOP + 0.024 and on_cushion(tip) and cat.mode == Cat.Mode.GROUND
		if stands:
			velvet.press(i, tip + Vector3.DOWN * 0.004, PAW)
			if _down[i] == 0 and tip.distance_to(_tips[i]) > 0.03: velvet.stroke(tip, -cat.velocity if cat.velocity.length() > 0.15 else cat.ahead(), 0.062, 0.55)
			_tips[i] = tip
		else: velvet.lift(i)
		_down[i] = int(stands)
	var lies := cat.acts.rest in [&"loaf", &"curl", &"flop", &"sleep"] or cat.pose in [&"slide", &"flop", &"roll", &"loaf", &"curl"]
	for k in 3:
		if lies and on_cushion(x.origin): velvet.press(4 + k, x * Vector3(0.0, -0.004, -0.11 + 0.11 * k), 0.055)
		else: velvet.lift(4 + k)

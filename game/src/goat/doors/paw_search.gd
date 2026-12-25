class_name PawSearch
extends Node
## One paw. Hold "paw" before a shut door: the cat lies down before it, rump up, and an arm comes out on the other side. It gets longer as long as the key is held (how long IS this arm?),
## the stick leads it, and it pats by itself, because it is blind. Small things get hooked and come back below the door, bigger ones are pushed, and so is a foot of Robin.
## When Robin sees the arm for a while, they come and shake hands with it.
##   PawSearch.now    on  far (metres beyond the leaf)  hooked  tip()   search(door)  back() (as if the key was let go)   shakes, finds: for the tests
## The bones of the leg only reach the leaf, the rest is drawn by the shaders, see CatSqueeze and shaders/cat/flow.gdshaderinc.

const FROM_LEAF := 0.42          ## where the cat lies
const LONGEST := 1.0             ## metres that the arm gets longer
const OUT := 0.62                ## metres per second
const HOME := 1.9
const WAIT := 0.15               ## seconds that the key is down before it begins. A tap is a swat, as everywhere
const SMALL := 0.055             ## the smallest side of a thing that fits below a door
const WHO := &"one_paw"
const ARM := 0.335               ## where the paw of the bones lies, ahead of the cat
## What the house has lost behind its doors: the first search of a day at every door finds something.
const LOST := {&"bath": [&"toothbrush", &"lip_balm", &"hair_tie"], &"bedroom": [&"sock", &"glove", &"hair_tie"], &"office": [&"pen", &"clothes_peg", &"sticky_notes"], &"utility": [&"clothes_peg", &"sock"],
	&"kitchen": [&"sock", &"hair_tie", &"coin"]}
const ANYWHERE: Array = [&"keys", &"coin", &"glove", &"hair_tie"]
const SEES := ["There is an ARM below the door.", "%s, I can see your ARM.", "That arm is LONGER than yesterday."]
const HELLO := ["Pleased to meet you.", "How do you do.", "A firm shake. Very good."]
const TOUCHED := ["SOMETHING TOUCHED ME!", "NOT the ankle!", "WHAT was that?!"]

const P := preload("res://src/cat/cat_motion_poses.gd")

static var now: PawSearch

var on := false
var far := 0.0
var hooked: Prop
var _lost: Prop                  ## something small lies there
var spot := Transform3D.IDENTITY         ## for CatActs: here the cat lies
var pose: StringName = &"reach"
var finds := 0
var shakes := 0
var touches := 0

var _cat: Cat
var _door: Door
var _way := Vector3.FORWARD
var _lane := 0.0
var _side := 0.0
var _lift := 0.0
var _time := 0.0
var _down := 0.0
var _up := 0.0                   ## seconds that the key is up
var _home := false
var _tick := 0.0                 ## the clock of the patting
var _was_up := false
var _hand := 0.0                 ## seconds that Robin still holds the paw
var _told := false
var _foot := 0.0
var _shook := -99.0
var _guest := false              ## Robin comes to shake hands
var _mark: Node3D
var _ball: AnimatableBody3D
var _given := {}                 ## door -> day


static func steps() -> Array:
	return [{"at": 743, "name": "Losing small things", "run": func() -> void: World.stage.add_child(PawSearch.new())}]


static func _play(s: MindScene) -> void:
	if now == null: return
	now._guest = true
	await now._shake(s)
	if now: now._guest = false


func _init() -> void:
	name = "PawSearch"
	now = self
	process_priority = -5        # before CatSqueeze draws it


func _ready() -> void:
	_cat = World.cat as Cat
	HumanMind.add_scene(&"paw_shake", PawSearch._play)
	_mark = Node3D.new()
	_mark.top_level = true
	add_child(_mark)
	_ball = AnimatableBody3D.new()
	_ball.top_level = true
	_ball.collision_layer = 0
	_ball.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.018
	c.shape = s
	_ball.add_child(c)
	add_child(_ball)
	Bus.spells_end.connect(func(_why: StringName) -> void: _stop())


func _exit_tree() -> void: if now == self: now = null


## Where the paw is, in the world.
func tip() -> Vector3:
	var m := _cat.get_node_or_null(^"Motion") as CatMotion
	return m.paw_at(1) if m else _cat.global_transform * Vector3(0.04 + _side, _lift, -ARM - far)


func beyond() -> float: return far - (FROM_LEAF - ARM)


# =====================================================================  the key

func _physics_process(dt: float) -> void:
	if _cat == null: return
	if on: return
	if not Input.is_action_pressed(&"paw") or not _cat.listening():
		_down = 0.0
		return
	if _down < 0.0: return                               # this press has done its work
	_down += dt
	if _down < WAIT: return
	_down = -1.0
	var paw := _cat.get_node_or_null(^"Paw") as CatPaw
	if _cat.mode != Cat.Mode.GROUND or _cat.is_busy() or _cat.sneaking or absf(_cat.speed) > 0.6 or paw and (paw.is_working() or is_instance_valid(paw.target)) or _cat.driver.is_valid(): return
	var d := _cat.squeeze.before(0.50)
	if d and d.title != &"front": search(d)


func search(d: Door) -> bool:
	var p := d.beside(_cat.global_position)
	_door = d
	_way = d.into() * -signf(p.y)
	_lane = clampf(p.x, 0.17, d.wide - 0.17)
	var at := d.place(_lane, 0.0) - _way * FROM_LEAF
	spot = Transform3D(Basis(Vector3.UP, atan2(-_way.x, -_way.z)), Vector3(at.x, _cat.global_position.y, at.z))
	if not P.has(&"reach"):
		P._pose(&"reach", &"stretch", {"hips": [0, 196, 118], "turn": [-32, 0, 0], "neck": [-30, -34, 0], "head": [10, 0, 0], "hind": [44, 0, 140], "fl": [58, 0, -214], "fr": [30, 0, -335],
			"lay_front": [52, 4, 1], "tail_up": [40, 66, 96], "ears": [0.4, 0.1, 0.9], "face": [0.25, 0, 0], "look": [0.25, 0.2, 0]})
	if not _cat.do_verb(&"feel", self): return false
	_cat.acts._settle()
	on = true
	far = 0.0
	_side = 0.0
	_lift = 0.0
	_time = 0.0
	_tick = 0.0
	_home = false
	_told = false
	_hand = 0.0
	_up = 0.0
	hooked = null
	_cat.driver = _hold_still
	_cat.squeeze.reacher = _shape
	d.hold(WHO)
	_lose_something()
	Bus.cat_did.emit(&"feel", d)
	return true


func back() -> void: _home = true


## The stick leads the arm now, and not the cat.
func _hold_still(c: Cat) -> void:
	c.wish = Vector3.ZERO
	c.running = false
	c.sneaking = false


## From CatActs, in every tick, as soon as the cat lies there.
func tick(_c: Cat, dt: float) -> bool:
	_time += dt
	_foot -= dt
	if not is_instance_valid(_door) or not _door.is_shut(): return false
	if _hand > 0.0: _hand -= dt
	elif Input.is_action_pressed(&"paw") and not _cat.locked: _up = 0.0
	else: _up += dt
	if _up > 0.05: _home = true
	if _door.wants_open() and _time > 0.2 and _hand <= 0.0: _home = true
	var s := _cat.stick if _cat.listening() else Vector2.ZERO
	if _home:
		far = move_toward(far, 0.0, HOME * dt)
		_side = move_toward(_side, 0.0, HOME * 0.5 * dt)
		if far <= 0.001:
			_bring()
			return false
	elif _hand <= 0.0 and _time > 0.12:
		far = clampf(far + (OUT * lerpf(1.0, 0.45, far / LONGEST) + s.y * 0.5) * dt, 0.0, LONGEST)
		var room := maxf(beyond(), 0.0)
		if absf(s.x) < 0.2 and is_instance_valid(_lost) and not _lost.carried:                  # a blind paw is a lucky paw
			_side = move_toward(_side, (_cat.global_transform.affine_inverse() * _lost.center()).x - 0.035, 0.22 * smoothstep(0.05, 0.3, room) * dt)
		_side = clampf(_side + s.x * 0.75 * dt, -room * 0.8, room * 0.8)
		if far >= LONGEST - 0.005 and not _told:
			_told = true
			Bus.trick.emit(&"long_arm", "How long IS this arm", 15, tip())
	_pat(dt)
	return true


## It is blind: down, up, a little ahead, down again.
func _pat(dt: float) -> void:
	_tick += dt * (7.5 if not _home else 0.0)
	var up := 0.0
	if _hand > 0.0: up = 0.085 + 0.030 * sin(_hand * 15.0)
	elif not _home and beyond() > 0.10: up = maxf(sin(_tick), 0.0) * 0.050
	_lift = lerpf(_lift, up, 1.0 - exp(-dt * 30.0))
	var t := tip()
	_mark.global_position = t + Vector3.UP * 0.035
	var is_up := _lift > 0.016
	var lands := _was_up and not is_up
	_was_up = is_up
	var small := _thing_at(t, 0.13)
	_ball.global_position = t + Vector3.UP * 0.014
	_ball.collision_layer = World.L_PAW if beyond() > 0.06 and small == null and hooked == null and _hand <= 0.0 and not _home else 0
	if is_instance_valid(hooked): hooked.global_position = hooked.global_position.lerp(t + Vector3.UP * 0.008 - _middle(hooked), 1.0 - exp(-dt * 40.0))
	if lands and _hand <= 0.0:
		Sfx.play(&"paw", t, 2.0, randf_range(0.9, 1.15))
		World.noise(t, 0.12, &"paw", _cat)
		if hooked == null and small and _thing_at(t, 0.085): _hook(small)
	_feel_foot(t)


func _middle(p: Prop) -> Vector3: return p.global_basis * p.look.box.get_center()


func _thing_at(t: Vector3, reach: float) -> Prop:
	if beyond() < 0.05: return null
	for p: Prop in Props.near(t, reach + 0.12):
		if p.carried or p.is_broken: continue
		var b := p.look.box
		if minf(b.size.x, minf(b.size.y, b.size.z)) > SMALL or p.mass > 0.5: continue
		var q := p.global_transform.affine_inverse() * t
		if (q.clamp(b.position, b.end) - q).length() < reach * 0.6 + 0.012: return p
	return null


func _hook(p: Prop) -> void:
	if not p.claim(WHO): return
	hooked = p
	p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	p.freeze = true
	p.collision_layer = 0
	p.collision_mask = 0
	_home = true
	Sfx.play(&"swat", tip(), 2.0, 1.2)


## The arm is home again. What hangs on it lies before the door now.
func _bring() -> void:
	var p := hooked
	hooked = null
	if not is_instance_valid(p): return
	var at := _door.place(_lane, 0.0) - _way * 0.15 + Vector3.UP * (maxf(p.look.box.size.y, 0.02) + 0.01)
	p.global_position = at - _middle(p)
	p.unclaim(WHO)
	p.touch(&"cat")
	p.linear_velocity = -_way * 0.35 + Vector3.UP * 0.4
	finds += 1
	Sfx.play(&"cork_plop", at, -12.0, 1.5)
	Bus.trick.emit(&"one_paw", "Room search", 25, at)
	Bus.moment.emit(0.45, at)


## The first search of the day finds something at every door.
func _lose_something() -> void:
	var day: int = World.clock.day if World.clock else 0
	_lost = null
	if World.props == null: return
	for p: Prop in Props.near(_door.place(_lane, 0.0) + _way * 0.6, 0.6):
		if not p.carried and (p.center() - _door.place(_lane, 0.0)).dot(_way) > 0.15 and minf(p.look.box.size.x, minf(p.look.box.size.y, p.look.box.size.z)) < SMALL and p.mass < 0.5:
			_lost = p
			return
	if _given.get(_door.title, -1) == day: return
	var room := Plan.room_at(_door.place(_lane, 0.0) + _way * 0.5)
	var list: Array = LOST.get(room, ANYWHERE)
	for i in 6:
		var at := _door.place(_lane + randf_range(-0.10, 0.10), 0.0) + _way * randf_range(0.42, 0.66)
		var h := _cat.ray(at + Vector3.UP * 0.25, at + Vector3.DOWN * 0.05)
		if h.is_empty() or (h.position as Vector3).y > _door.global_position.y + 0.03: continue
		_given[_door.title] = day
		_lost = Props.make(list[randi() % list.size()], Transform3D(Basis(Vector3.UP, randf() * TAU), (h.position as Vector3) + Vector3.UP * 0.02))
		return


# =====================================================================  Robin

func _feel_foot(t: Vector3) -> void:
	var r := World.human as Human
	if r == null or _foot > 0.0 or beyond() < 0.05 or _hand > 0.0 or r.motion.posture == &"lie": return
	for i in 2:
		var f: Vector3 = r.motion.feet.at[i]
		if Vector2(f.x - t.x, f.z - t.z).length() > 0.14 or absf(f.y - t.y) > 0.12: continue
		_foot = 4.0
		touches += 1
		Sfx.play(&"gasp", r.motion.head_at(), 2.0)
		r.say(TOUCHED[randi() % TOUCHED.size()], &"surprised")
		if r.way and randf() < 0.4: r.slip(&"cat")
		elif r.motion.posture == &"stand": r.play(&"flinch")
		Bus.trick.emit(&"one_paw", "It got Robin", 25, t)
		Bus.moment.emit(0.6, t)
		return


func _process(_dt: float) -> void:
	if not on: return
	if DoorView.now:
		var k := smoothstep(0.0, 0.9, beyond())
		if _guest: DoorView.now.lead(_door, _lane, _way, 0.42, 72.0)          # Robin is in the picture too
		else: DoorView.now.lead(_door, _lane, _way, lerpf(-0.20, 0.05, k), lerpf(50.0, 66.0, k))
	var q := _cat.squeeze
	var x := _cat.get_global_transform_interpolated()
	q.gap_at = -(_door.place(_lane, 0.0) - x.origin).dot(-x.basis.z)
	q.press = smoothstep(0.02, 0.10, far)
	q.behind = 0.0
	q.beyond = 0.0
	q.longer = 0.0
	q.arch = 0.055 * smoothstep(0.15, 0.7, far)
	q.arm = Vector4(_side, _lift, -far, 1.0)
	q.sill_from(_door, x, _way)
	q.sill *= Vector3(q.press, 1.0, 1.0)
	q._shown = true
	_invite()


## Pose "reach": it works with the whole body.
func _shape(goal: PackedVector3Array, _free: PackedByteArray, _d: float) -> void:

	var hard := smoothstep(0.1, 0.8, far) if not _home else 0.3
	var w := sin(_time * 6.0)
	goal[P.HIPS] += Vector3(0.010 * sin(_time * 3.1), 0.006 * w, -0.012 * hard)
	goal[P.TURN].z += 0.10 * sin(_time * 3.1) * hard
	goal[P.HEAD] += Vector3(0.05 * w * hard, 0.30 * sin(_time * 1.3), 0.35 * hard)          # the cheek is at the door, the eyes look nowhere
	goal[P.TAIL_SIDE] += Vector3(0.25, 0.55, 0.8) * sin(_time * 5.2)
	goal[P.FACE].x = lerpf(goal[P.FACE].x, 0.62, hard)
	goal[P.EARS].x += 0.4 * sin(_time * 2.3)


## Robin has looked at this arm long enough.
func _invite() -> void:
	var r := World.human as Human
	if r == null or r.mind == null or _time < 1.4 or beyond() < 0.35 or _home or hooked or _hand > 0.0: return
	if r.motion.posture != &"stand" or Plan.room_at(tip()) != Plan.room_at(r.global_position) or r.global_position.distance_to(tip()) > 3.5: return
	if r.mind.scene and r.mind.scene.id == &"paw_shake" or r.mind.time - _shook < 45.0: return
	r.mind.want(&"paw_shake", HumanMind.REACT, null, 3.0)


func _shake(s: MindScene) -> void:
	s.most = 14.0
	var r := s.human
	var there := func() -> bool: return on and not _home and beyond() > 0.2
	if not there.call(): return
	_shook = s.mind.time
	r.look(_mark)
	var line: String = SEES[randi() % SEES.size()]
	r.say(line % s.mind.cat_name if line.contains("%") else line, &"surprised")
	await s.near(tip(), 0.62)
	if s.over or not there.call(): return
	await s.order(r.crouch.bind(32.0, 0.62), 3.0)
	if s.over or not there.call():
		if not s.over: r.crouch(0.0, 0.0)
		return
	r.reach("r", _mark, &"side")
	_hand = 2.6
	await s.wait(0.55)
	if on and not s.over:
		shakes += 1
		r.grip("r", 0.7)
		r.say(HELLO[randi() % HELLO.size()], &"happy")
		Bus.trick.emit(&"paw_shake", "Pleased to meet you", 45, tip())
		Bus.moment.emit(0.8, tip())
		s.mind.gain(0.05)
	await s.wait(1.7)
	_hand = minf(_hand, 0.0)
	if s.over: return
	r.let_go("r")
	r.look(null)
	await s.order(r.crouch.bind(0.0, 0.0), 3.0)


# =====================================================================  the end

## From CatActs: it lies there no more, whatever the reason was.
func end(_c: Cat) -> void: _over()
func cancel(_c: Cat) -> void: _over()


func _stop() -> void: if on: _cat.acts.stop()


func _over() -> void:
	if not on: return
	on = false
	if is_instance_valid(hooked):                        # broken off: it stays where the paw has lost it, but not inside of the door
		if absf(_door.beside(hooked.global_position).y) < 0.10: hooked.global_position += _way * 0.14
		hooked.unclaim(WHO)
	hooked = null
	_hand = 0.0
	_ball.collision_layer = 0
	if _cat.driver == _hold_still: _cat.driver = Callable()
	_cat.squeeze.reacher = Callable()
	if is_instance_valid(_door): _door.release(WHO)

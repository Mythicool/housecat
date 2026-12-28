class_name Labels
extends Node
## FRAGILE. A label from a parcel, a yellow note or a strip of tape sticks to the paw that touches it. For as long as it is there the cat walks like all cats with tape on a paw: every third step the paw shoots up and shakes, and what stands near
## is kicked through the room. It goes on by touch: from the paw to whatever the paw hits (a mug, the robot, the visitor), to Robin's sock (a dance on one leg), to the back of Robin, who then walks through the day with it and finds it in the evening.
## Shaken five times it flies to the tail, and a cat that has nothing else to do goes round and round after it. Washing takes it off, or passes it to the tongue. At most three at once.
##   Labels.now.list   of(host)   stick(kind, host, on, side)   pass_on(sticker, host, ...)       hosts: paw tail tongue sock back robot thing floor
## The scenes: label_sock (the dance) and label_found (the evening).

const MOST := 3
const EACH := 2                  ## steps of this paw from one kick to the next
const SHAKE := 0.52
const SHAKES := 5
const NEAR := 0.42
const KICK := 5.0                ## metres per second
const CHASE := [1.0, 2.7, 3.2]   ## seconds until the cat goes after its tail, how long, and the rest before the next time
const EVENING := 19.85
const SOURCES := {&"tape": &"tape", &"sticky_notes": &"note", &"parcel": &"fragile"}
const WHO := &"label"
const DANCE := ["What is... it is on my SOCK.", "Get off. Get OFF.", "Who left tape on the floor?", "It is stuck. I am stuck. Everything is stuck."]
const FOUND := [["surprised", "Has this been on my back..."], ["sigh", "...the WHOLE day?"]]
const FAIR := ["Fragile. Well. Fair.", "Handle with care. If only somebody would.", "I was in a video call with this."]
const NOTE := ["A note. On my back. It says: milk.", "Tape. Of course."]

static var now: Labels

class Stuck extends Node3D:
	var kind: StringName
	var host: StringName
	var on: Node3D               ## a thing, the robot, a person: only when it is not the cat
	var local := Transform3D.IDENTITY
	var side := 1                ## of the paw or of the foot, 1 right
	var born := 0.0
	var owners := {}
	var from := Transform3D.IDENTITY
	var way := 1.0               ## 0 .. 1 on its way to the new place


var list: Array[Stuck] = []
var shakes := 0
var kicked := 0
var passed := 0
var _steps := 0
var _shake := -1.0
var _idle := 0.0
var _chase := -1.0
var _rest := 0.0
var _turned := 1.0
var _wash := 0.0
var _tongue := 0.0
var _scan := 0.0
var _dance := -1.0               ## seconds of the dance on one leg
var _foot := 1
var _loose := 0.0                ## seconds in which nothing sticks again
var _meshes := {}
var _driving := false


static func steps() -> Array:
	return [{"at": 746, "name": "Licking a label", "run": func() -> void:
		if World.cat == null or World.props == null or Gadgets.me == null: return
		HumanMind.add_scene(&"label_sock", sock_scene)
		HumanMind.add_scene(&"label_found", found_scene)
		Gadgets.me.add_child(Labels.new())}]


func _init() -> void:
	name = "Labels"
	now = self
	process_physics_priority = 5
	process_priority = 5


func _ready() -> void:
	for kind: StringName in [&"fragile", &"note", &"tape"]:
		var k := Kit.new()
		match kind:
			&"fragile": PropShapesGadgets.label(k)
			&"note": PropShapesGadgets.note(k)
			_: PropShapesGadgets.tape(k)
		_meshes[kind] = k.mesh()
	var paw := World.cat.get_node_or_null(^"Paw") as CatPaw
	if paw:
		paw.swatted.connect(_swatted)
		paw.pushing.connect(func(what: Node, seconds: float) -> void: if seconds < 0.1: _take_from(what))
	(World.cat as Cat).stepped.connect(_stepped)
	Bus.spells_end.connect(_spell)
	Bus.morning.connect(func(_d: int) -> void: for s in list.duplicate(): if s.host in [&"floor", &"thing", &"robot"]: _away(s))
	Gadgets.keep("labels", self)


func _exit_tree() -> void:
	if now == self: now = null


# =====================================================================  where it is

func of(host: StringName) -> Stuck:
	for s in list: if s.host == host: return s
	return null


## The label that the cat has on itself.
func mine() -> Stuck:
	for s in list: if s.host in [&"paw", &"tail", &"tongue"]: return s
	return null


func stick(kind: StringName, host: StringName, on: Node3D = null, side := 1, local := Transform3D.IDENTITY) -> Stuck:
	if list.size() >= MOST:
		for s in list:
			if s.host in [&"floor", &"thing", &"robot"]:
				_away(s)
				break
		if list.size() >= MOST: return null
	var s := Stuck.new()
	s.name = "Label"
	s.kind = kind
	s.born = Props.now()
	var m := MeshInstance3D.new()
	m.mesh = _meshes[kind]
	m.visibility_range_end = 14.0
	s.add_child(m)
	World.stage.add_child(s)
	list.append(s)
	_put(s, host, on, side, local)
	s.way = 1.0
	s.global_transform = _place(s)
	return s


func _put(s: Stuck, host: StringName, on: Node3D, side: int, local: Transform3D) -> void:
	s.from = s.global_transform if s.is_inside_tree() else Transform3D.IDENTITY
	s.way = 0.0
	s.host = host
	s.on = on
	s.side = side
	s.local = local
	if host == &"paw":
		shakes = 0
		_steps = 1                                   # the second step is the first kick: quick to understand
		_idle = 0.0
	if host == &"tail": _rest = CHASE[0]
	if host == &"tongue": _tongue = 1.7
	_wash = 0.0
	var cat := World.cat as Cat
	cat.pace_by(WHO, 0.86 if of(&"paw") else 1.0)
	if not of(&"tail"): _stop_chase()


## A new owner.
func pass_on(s: Stuck, host: StringName, on: Node3D = null, side := 1, local := Transform3D.IDENTITY) -> void:
	_put(s, host, on, side, local)
	passed += 1
	Sfx.play(&"label_stick", s.global_position, 4.0)
	if host == &"floor": return
	var key := on.get_instance_id() if on and host != &"back" and host != &"sock" else hash(host)
	if s.owners.has(key): return
	s.owners[key] = true
	if host == &"back":
		if s.kind == &"fragile": Toys.trick(&"fragile", "Handle with care", 60, s.global_position)
		else: Toys.trick(WHO, "Not mine", 25, s.global_position)
		Bus.moment.emit(0.6, s.global_position)
	elif host != &"paw" and host != &"tongue": Toys.trick(WHO, "Not mine", 25, s.global_position)


func _away(s: Stuck) -> void:
	list.erase(s)
	if is_instance_valid(s): s.queue_free()
	(World.cat as Cat).pace_by(WHO, 0.86 if of(&"paw") else 1.0)
	if not of(&"tail"): _stop_chase()


## Lets go of everything and lies on the floor below, where the next paw finds it.
func _fall(s: Stuck) -> void:
	var p := s.global_position
	var h := World.ray(p + Vector3.UP * 0.05, p + Vector3.DOWN * 3.0, World.SOLID)
	if h.is_empty():
		_away(s)
		return
	_put(s, &"floor", null, 1, Transform3D(Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), h.position + Vector3.UP * 0.002))
	_loose = 1.0


static func _folded(z: Vector3, y: Vector3) -> Basis: return Basis.looking_at(z, y)


func _place(s: Stuck) -> Transform3D:
	var r := World.human as Human
	match s.host:
		&"paw": return Gadgets.bone("toes_r" if s.side > 0 else "toes_l") * Transform3D(Basis(Vector3.UP, 2.3 * s.side) * Basis(Vector3.BACK, 0.12), Vector3(0.012 * s.side, 0.014, -0.004))
		&"tail": return Gadgets.bone("tail6") * Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.BACK) * Basis(Vector3.BACK, 0.2), Vector3(0.0, -0.022, 0.0))
		&"tongue": return Toys.motion().mouth() * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, -0.018, -0.006))
		&"sock": if r: return _bone_of(r, "foot_r" if s.side > 0 else "foot_l") * Transform3D(Basis(Vector3.RIGHT, 1.15) * Basis(Vector3.BACK, 0.2), Vector3(0, 0.014, -0.105))
		&"back": if r: return _bone_of(r, "chest") * Transform3D(Basis.looking_at(Vector3(0, 0.10, 1.0), Vector3.UP) * Basis(Vector3.BACK, 0.12), Vector3(0.02, 0.055, 0.142))
		&"floor": return s.local
	if is_instance_valid(s.on): return s.on.global_transform * s.local
	return s.global_transform


static func _bone_of(r: Human, called: String) -> Transform3D:
	var k: Skeleton3D = r.motion.body.skel
	return (k.global_transform * k.get_bone_global_pose(k.find_bone(called))).orthonormalized()


## On the side of a thing that looks to the cat.
static func _on_side(what: Node3D, cat: Cat) -> Transform3D:
	var x := what.global_transform
	if what is RobotVac: return Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.03, RobotVac.HIGH + 0.003, -0.085))
	var box: AABB = (what as Prop).look.box if what is Prop else AABB(Vector3(-0.15, 0.3, -0.15), Vector3(0.3, 0.6, 0.3))
	var to := x.affine_inverse() * (cat.global_position + Vector3.UP * 0.2) - box.get_center()
	var h := box.size * 0.5
	var axis := 0
	var best := -INF
	for i in 3:
		var far := absf(to[i]) - h[i]
		if far > best:
			best = far
			axis = i
	var out := Vector3.ZERO
	out[axis] = signf(to[axis]) if to[axis] != 0.0 else 1.0
	return Transform3D(Basis.looking_at(out, Vector3.UP if axis != 1 else Vector3.FORWARD) * Basis(Vector3.BACK, 0.15), box.get_center() + out * (h[axis] + 0.002))


# =====================================================================  the paw

func _side_of_paw() -> int:
	var m := Toys.motion()
	return m.paw_side if m and m.paw_side != 0 else 1


## The paw touches something sticky.
func _take_from(what: Node) -> void:
	if _loose > 0.0 or mine() or not what is Prop or not SOURCES.has((what as Prop).kind): return
	var p := what as Prop
	if p.kind == &"parcel":
		var l := p.get_node_or_null(^"Fragile")
		if l == null: return                         # somebody else has it already
		l.free()
		p.set_meta("peeled", true)
	var s := stick(SOURCES[p.kind], &"paw", null, _side_of_paw())
	if s == null: return
	Sfx.play(&"label_peel", s.global_position, 4.0)
	Bus.cat_did.emit(&"label", p)


func _swatted(what: Node, at: Vector3) -> void:
	var s := of(&"paw")
	if s == null:
		_take_from(what)
		if what == null or what is StaticBody3D: _step_on(at)
		return
	if s.way < 1.0 or what == null: return
	var r := World.human as Human
	var cat := World.cat as Cat
	if r and (what == r or r.is_ancestor_of(what)): _on_robin(s, at.y - r.global_position.y > 0.42)
	elif what is RobotVac: pass_on(s, &"robot", what, 1, _on_side(what, cat))
	elif what is Prop:
		if not (what as Prop).is_broken: pass_on(s, &"thing", what, 1, _on_side(what, cat))
	elif what is CharacterBody3D or what is RigidBody3D: pass_on(s, &"thing", what, 1, _on_side(what, cat))


func _on_robin(s: Stuck, high: bool) -> void:
	var r := World.human as Human
	if of(&"back"): high = false
	if of(&"sock") or _dance >= 0.0: high = true
	if high and of(&"back"): return
	if high: pass_on(s, &"back", r)
	else:
		pass_on(s, &"sock", r, 1 if randf() < 0.5 else -1)
		if r.mind and not r.motion.face.asleep: r.mind.want(&"label_sock", HumanMind.REACT, World.cat, 12.0)


## One that lies on the floor sticks to the next paw.
func _step_on(at: Vector3) -> bool:
	if _loose > 0.0 or mine(): return false
	for s in list:
		if s.host == &"floor" and s.global_position.distance_to(at) < 0.09:
			pass_on(s, &"paw", null, _side_of_paw())
			return true
	return false


func _stepped(beat: int, _strength: float) -> void:
	if list.is_empty(): return
	var s := of(&"paw")
	if s == null:
		var m := Toys.motion()
		if m and beat % 2 == 1:
			for side: int in [1, -1]: if _step_on(m.paw_at(side)): of(&"paw").side = side
		return
	if beat != (1 if s.side > 0 else 3) or _shake >= 0.0: return
	_steps += 1
	if _steps % EACH == 0: _kick(s)


## Up with it, and away with what stands there.
func _kick(s: Stuck) -> void:
	var cat := World.cat as Cat
	if cat.mode != Cat.Mode.GROUND or cat.is_busy() or PaperBag.now and PaperBag.now.on: return
	_shake = 0.0
	_idle = 0.0
	shakes += 1
	Sfx.play(&"label_peel", s.global_position, 2.0, 1.25)
	var ahead := cat.ahead()
	for p in Props.near(cat.global_position + ahead * 0.16 + Vector3.UP * 0.12, NEAR):
		if p.carried or p.is_broken or p.mass > 3.0 or p.options.get("hanging", false) or absf(p.center().y - cat.global_position.y - 0.1) > 0.3: continue
		var to := p.center() - cat.global_position
		to.y = 0.0
		if to.normalized().dot(ahead) < -0.1 or not _open(cat, p): continue
		var d := (ahead * 0.8 + to.normalized() * 0.6 + Vector3.UP * 0.5).normalized()
		p.shove(p.center(), d * KICK * p.mass / (1.0 + p.mass / 1.2))
		p.angular_velocity += Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
		Sfx.impact(&"skin", p.surf, 2.5, p.center(), 0.15)
		kicked += 1
	Bus.cat_did.emit(&"shake_paw", s)


static func _open(cat: Cat, p: Prop) -> bool: return cat.ray(cat.global_position + Vector3.UP * 0.15, p.center()).is_empty()


# =====================================================================  the tick

func _physics_process(dt: float) -> void:
	_scan -= dt
	_loose -= dt
	if _scan <= 0.0:
		_scan = 1.0
		_mark_parcels()
	if _dance >= 0.0: _dance += dt
	if list.is_empty(): return
	for s in list.duplicate():
		if s.host in [&"thing", &"robot"] and (not is_instance_valid(s.on) or s.on is Prop and (s.on as Prop).is_broken): _fall(s) if s.is_inside_tree() else _away(s)
		elif s.host in [&"sock", &"back"] and World.human == null: _away(s)
	var cat := World.cat as Cat
	if World.state != &"playing": return
	var paw := of(&"paw")
	if paw: _on_paw(cat, paw, dt)
	var tail := of(&"tail")
	if tail: _on_tail(cat, tail, dt)
	var tongue := of(&"tongue")
	if tongue: _on_tongue(cat, tongue, dt)
	_evening()


func _washes(cat: Cat, s: Stuck, dt: float) -> bool:
	_wash = _wash + dt if cat.acts.pose() == &"groom" else 0.0
	if _wash < 1.1: return false
	_wash = 0.0
	if randf() < 0.5:
		pass_on(s, &"tongue")
		Sfx.play(&"label_peel", s.global_position, 0.0, 0.9)
		cat.acts.stop()
	else:
		Sfx.play(&"label_peel", s.global_position)
		_fall(s)
	return true


func _on_paw(cat: Cat, s: Stuck, dt: float) -> void:
	if _washes(cat, s, dt): return
	var r := World.human as Human
	if r and cat.mode == Cat.Mode.RIDE and r.rodeo and r.rodeo.on or r and cat.mode == Cat.Mode.CARRIED and r.hands.cat_on_arm:
		_on_robin(s, true)                           # a paw on a shoulder. How kind
		return
	if cat.mode != Cat.Mode.GROUND:
		_shake = -1.0
		return
	if _shake >= 0.0:
		_shake += dt
		if _shake > SHAKE:
			_shake = -1.0
			if shakes >= SHAKES and s.way >= 1.0:
				pass_on(s, &"tail")
				return
	elif absf(cat.speed) < 0.1 and not cat.is_busy():
		_idle += dt
		if _idle > 1.7: _kick(s)


func _process(dt: float) -> void:
	for s in list:
		if not is_instance_valid(s): continue
		s.way = minf(s.way + dt / 0.18, 1.0)
		var goal := _place(s)
		s.global_transform = goal if s.way >= 1.0 else Transform3D(Basis(s.from.basis.orthonormalized().get_rotation_quaternion().slerp(goal.basis.orthonormalized().get_rotation_quaternion(), s.way)), s.from.origin.lerp(goal.origin, s.way) + Vector3.UP * 0.12 * sin(s.way * PI))
	if _shake < 0.0: return
	var paw := of(&"paw")
	var m := Toys.motion()
	var cat := World.cat as Cat
	if paw == null or m == null or cat.mode != Cat.Mode.GROUND: return
	# up in no time, then it shakes nine times a second
	var fast := sin(_shake * TAU * 9.0)
	var high := 0.25 + 0.03 * sin(_shake * TAU * 4.5)
	m._bat_side = paw.side
	m._bat_to = cat.get_global_transform_interpolated() * Vector3((0.045 + 0.055 * fast) * paw.side, high, -0.235)
	m._bat_t = minf(_shake, 0.09) if _shake < SHAKE - 0.16 else 0.14 + (_shake - SHAKE + 0.16)


## Round and round. Whoever moves the stick is a serious cat again at once.
func _on_tail(cat: Cat, s: Stuck, dt: float) -> void:
	if _washes(cat, s, dt): return
	var r := World.human as Human
	if r and r.motion.posture == &"stand" and _loose <= 0.0 and s.way >= 1.0:
		var d := s.global_position - r.global_position
		if d.y < 0.6 and Vector2(d.x, d.z).length() < 0.24:
			_on_robin(s, false)
			return
	var calm := cat.mode == Cat.Mode.GROUND and cat.stick.length() < 0.15 and not cat.is_busy() and not cat.locked
	if not calm:
		_stop_chase()
		_rest = CHASE[0]
		return
	if _chase < 0.0:
		_rest -= dt
		if _rest > 0.0 or cat.driver.is_valid(): return
		_chase = 0.0
		cat.acts.stop()                            # it may sit there and wait
		cat.acts.stir()
		_turned = -1.0 if randf() < 0.5 else 1.0
		cat.driver = _round
		_driving = true
		Bus.cat_did.emit(&"tail_chase", s)
		return
	_chase += dt
	if _chase > CHASE[1]:
		_stop_chase()
		_rest = CHASE[2]
		s.owners["rounds"] = int(s.owners.get("rounds", 0)) + 1
		if s.owners["rounds"] >= 3: _fall(s)


func _round(cat: Cat) -> void:
	if _chase < 0.0 or cat.stick.length() > 0.15: return
	if cat.acts.rest != &"":                          # the player wants to sit or wash: the legs do not run on
		_stop_chase()
		_rest = CHASE[0]
		return
	cat.acts.stir()                                # only the player ends it, not boredom
	var hurry := 0.55 + 0.45 * absf(sin(_chase * 2.1))
	cat.wish = cat.ahead().rotated(Vector3.UP, _turned * 1.25) * hurry
	cat.running = false


func _stop_chase() -> void:
	_chase = -1.0
	if not _driving: return
	_driving = false
	var cat := World.cat as Cat
	if cat.driver == _round: cat.driver = Callable()


func _on_tongue(cat: Cat, s: Stuck, dt: float) -> void:
	var was := _tongue
	_tongue -= dt
	if int(was * 5.0) != int(_tongue * 5.0): Sfx.play(&"label_peel", s.global_position, -4.0, randf_range(1.2, 1.5))
	cat.attention = cat.global_position + cat.ahead().rotated(Vector3.UP, 0.7 * sin(_tongue * 14.0)) + Vector3.UP * 0.12       # it shakes its head
	if _tongue <= 0.0 or cat.mode == Cat.Mode.CARRIED:
		cat.attention = null
		_fall(s)


func _spell(why: StringName) -> void:
	var s := mine()
	if s and s.host == &"tongue":
		(World.cat as Cat).attention = null
		_fall(s)
	_stop_chase()
	_rest = CHASE[0]                             # or it begins again in the next tick
	_shake = -1.0
	if why in [&"bath_day", &"vet"] and mine(): _away(mine())


## Every parcel has one.
func _mark_parcels() -> void:
	for p in Props.all:
		if not is_instance_valid(p) or p.kind != &"parcel" or p.has_meta("peeled") or p.has_meta("fragile"): continue
		p.set_meta("fragile", true)
		var b := p.look.box
		for i in 1:
			var n := Node3D.new()
			n.name = "Fragile"
			var m := MeshInstance3D.new()
			m.mesh = _meshes[&"fragile"]
			m.visibility_range_end = 14.0
			if World.house and World.house.shadows: World.house.shadows.stirs.attach(p, m)
			n.add_child(m)
			p.add_child(n)
			n.transform = Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(b.get_center().x + b.size.x * 0.12, b.end.y + 0.002, b.get_center().z - b.size.z * 0.22))


# =====================================================================  Robin

func _evening() -> void:
	var s := of(&"back")
	if s == null: return
	var r := World.human as Human
	if r == null or r.mind == null or World.clock.hour < EVENING and World.clock.hour > 5.0 or r.motion.face.asleep or r.mind.scene and r.mind.scene.id == &"label_found": return
	if r.mind.cool(&"label_found", 20.0): r.mind.want(&"label_found", HumanMind.REACT, World.cat, 15.0)


## One leg up, and it does not come off.
func _one_leg(p: PackedVector3Array, _dt: float) -> void:
	var up := smoothstep(0.0, 0.30, _dance) * (1.0 - smoothstep(2.7, 3.1, _dance))
	if up <= 0.0: return
	var i := 1 if _foot > 0 else 0
	var s := 1.0 if _foot > 0 else -1.0
	var fast := sin(_dance * TAU * 4.2) * smoothstep(0.3, 0.6, _dance)
	p[HumanMotionPoses.FREE][i] = up
	p[HumanMotionPoses.LEG + i] = Vector3(0.95 + 0.20 * fast, 0.16 + 0.05 * fast, 0.0)
	p[HumanMotionPoses.KNEE + i].x = 1.05 - 0.45 * fast
	p[HumanMotionPoses.HIPS].x -= 0.075 * s * up
	p[HumanMotionPoses.LOW].z += (0.16 + 0.05 * sin(_dance * 5.0)) * s * up
	p[HumanMotionPoses.LOW].x -= 0.22 * up
	p[HumanMotionPoses.HEAD].x -= 0.35 * up


static func sock_scene(s: MindScene) -> void:
	s.most = 9.0
	var me := now
	var r := s.human
	if me == null or me.of(&"sock") == null or r.motion.posture != &"stand": return
	r.stop()
	await s.until(r.still, 1.2)
	var st := me.of(&"sock")
	if s.over or st == null: return
	me._foot = st.side
	me._dance = 0.0
	r.motion.extra = me._one_leg
	r.play(&"claws")
	s.mood(&"oh")
	s.look(st)
	s.tell(&"rodeo")
	r.say(DANCE[randi() % DANCE.size()], &"surprised")
	var end := func() -> void:
		me._dance = -1.0
		r.motion.extra = Callable()
		if is_instance_valid(st) and st.host == &"sock": me._fall(st)
	await s.wait(2.75)
	if s.over:
		end.call()
		return
	r.stop_play()
	if is_instance_valid(st) and st.host == &"sock":         # it comes off, and where does it go?
		var cat := World.cat as Cat
		if me.mine() == null and cat.global_position.distance_to(r.global_position) < 1.6 and cat.mode == Cat.Mode.GROUND: me.pass_on(st, &"paw", null, 1)
		else: me._fall(st)
	await s.wait(0.45)
	end.call()
	if not s.over: await s.wait(0.5)


## In the evening a hand goes to the back, and there it is.
static func found_scene(s: MindScene) -> void:
	s.most = 14.0
	var me := now
	var st := me.of(&"back") if me else null
	if st == null: return
	var r := s.human
	await s.wait(0.6)
	if s.over: return
	if r.motion.posture == &"stand": r.play(&"ouch")
	await s.wait(r.say(FOUND[0][1], FOUND[0][0]) + 0.2)
	if s.over or not is_instance_valid(st) or st.host != &"back": return
	Sfx.play(&"label_peel", st.global_position, 6.0)
	me._away(st)
	r.stop_play()
	await s.wait(r.say(FOUND[1][1], FOUND[1][0]) + 0.3)
	if s.over: return
	s.look(World.cat)
	s.tell(&"laugh")
	await s.wait(r.say((FAIR if st == null or not is_instance_valid(st) or st.kind == &"fragile" else NOTE).pick_random(), &"sigh") + 0.4)


# =====================================================================  the saved life

func pack() -> Dictionary:
	var out := []
	for s in list:
		var x := s.global_transform
		if s.host in [&"back", &"paw", &"tail"]: out.append({"kind": String(s.kind), "host": String(s.host), "side": s.side})
		elif s.host == &"floor": out.append({"kind": String(s.kind), "host": "floor", "at": [x.origin.x, x.origin.y, x.origin.z]})
	return {"list": out}


func unpack(d: Dictionary) -> void:
	(World.cat as Cat).attention = null if of(&"tongue") else (World.cat as Cat).attention
	for s in list.duplicate(): _away(s)
	_shake = -1.0
	_dance = -1.0
	for e: Dictionary in d.get("list", []):
		var kind := StringName(e.get("kind", ""))
		var host := StringName(e.get("host", ""))
		if not _meshes.has(kind) or host == &"back" and World.human == null: continue
		var at: Array = e.get("at", [])
		var x := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(at[0], at[1], at[2])) if at.size() == 3 else Transform3D.IDENTITY
		stick(kind, host, World.human if host == &"back" else null, int(e.get("side", 1)), x)

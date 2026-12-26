class_name PaperBag
extends Node
## The brown paper bag from the shop. In the morning at about 7:20, between coffee and breakfast, and again before dinner, Robin takes it from the counter and lets it fall beside the arch: "Stay out of the bag." Whoever walks in or presses `use` has it on the
## head and shoulders, and is a blind brown torpedo for 5.5 seconds: a zigzag that the stick bends, everything flies aside, Robin's ankles too. Two walls only dent it, the third one tears it, and a ruff of paper stays on the neck.
## flop or use: out of it at once. The bag is a Prop, and while it is worn it belongs to "bag" (Prop.claim).
##   PaperBag.now.bag  on  time  dents  hits  ruff     wear()  strip(v)  tear()  bring()

const LONG := 5.5                ## seconds
const FAST := 6.8                ## metres per second
const PULL := 0.2                ## seconds until it sits
const STUN := 0.16               ## and so long the world stands still after a wall
const HARD := 3.5                ## a wall that is hit faster than this counts
const RUFF := 20.0
const REACH := 0.36              ## what the bag knocks aside
const HOURS := [7.25, 17.30]     ## Robin has been to the shop. In the morning they stand beside the counter with their coffee then. Later they would get up from the breakfast, miss it, and feed the cat too late
const UNTIL := [8.35, 18.6]
const COUNTER := Vector3(-3.335, 0.0, -4.690)
const FALLS := Vector3(-2.62, 0.0, -0.62)          ## beside the arch, on the side of the living room
const STAND := Vector3(-2.62, 0.0, -1.42)          ## where Robin lets it go
const WHO := &"bag"
const LINES := ["Stay out of the bag.", "Not the bag. We talked about the bag.", "It is a bag. It is not a house.", "I am putting this down. It is not for you."]
const YELLS := ["%s! THE BAG!", "NOT the bag!", "%s! Brakes! BRAKES!", "Oh no. It is loose."]
const AFTERWARDS := ["You look like a very small king.", "And? Was it worth it?", "That is a nice collar.", "I said ONE thing about the bag."]

static var now: PaperBag

var bag: Prop
var on := false
var time := 0.0
var dents := 0
var hits := 0
var trips := 0                   ## how often it was worn, for the tests
var stage: StringName = &"none"  ## none, counter, carried, floor
var brought := -1                ## which of the two trips of this day was the last: day * 2 + 0 or 1
var ruff := 0.0                  ## seconds that the paper stays on the neck

var _worn: Node3D
var _collar: BoneAttachment3D
var _from := Transform3D.IDENTITY
var _yaw := 0.0
var _stun := 0.0
var _off := -1.0                 ## seconds that the cat still stands there with it, -1 = not yet
var _struck := {}
var _robin := false              ## has had it already this time
var _use: InBag
var _sleep := 0.0
var _rock := 3.0
var _crackle := 0.0
var _squash := 0.0
var _new := 0.0                  ## seconds that it cannot be put on again by walking
var _q := PhysicsShapeQueryParameters3D.new()
var _wait := 0.0


## With the key. The cat does not walk there, it is in.
class InBag extends Interact:
	var of: PaperBag
	func can(cat: Cat) -> bool:
		prompt = "Into the bag"
		if not of.may_wear() or cat.mode != Cat.Mode.GROUND or cat.global_position.distance_to(of.bag.center()) > 0.62 or absf(of.bag.center().y - cat.global_position.y) > 0.4: return false
		spot = cat.global_transform
		return true
	func tick(_cat: Cat, _dt: float) -> bool: return false
	func end(_cat: Cat) -> void: of.wear()


static func steps() -> Array:
	return [{"at": 746, "name": "Going to the shop", "run": func() -> void:
		if World.cat == null or World.props == null or Gadgets.me == null: return
		HumanMind.add_scene(&"drop_bag", drop_scene)
		HumanMind.add_scene(&"bag_loose", loose_scene)
		HumanMind.add_scene(&"bag_after", after_scene)
		Gadgets.me.add_child(PaperBag.new())}]


func _init() -> void:
	name = "Bag"
	now = self
	process_physics_priority = 5          # after the cat
	process_priority = 5
	var s := SphereShape3D.new()
	s.radius = REACH
	_q.shape = s
	_q.collision_mask = World.L_PROPS


func _ready() -> void:
	_worn = Node3D.new()
	_worn.name = "WornBag"
	var k := Kit.new()
	PropShapesGadgets.bag(k, 0.25)
	k.build(_worn, "Paper")
	World.stage.add_child(_worn)
	_worn.visible = false
	var skel := Gadgets.skel()
	if skel:
		_collar = BoneAttachment3D.new()
		skel.add_child(_collar)
		_collar.bone_name = "neck1"
		var r := Kit.new()
		PropShapesGadgets.ruff(r)
		r.build(_collar, "Ruff", Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(0, 0.010, -0.012)))
		_collar.visible = false
	(World.cat as Cat).bumped.connect(_bumped)
	Bus.spells_end.connect(func(_why: StringName) -> void: _spell())
	Bus.morning.connect(func(_day: int) -> void: _shopping())
	Gadgets.keep("bag", self)


func _exit_tree() -> void:
	if now == self: now = null


# =====================================================================  where it comes from

func _day() -> int: return World.clock.day if World.clock else 1


## The trip to the shop that belongs to this hour, or -1.
func _trip() -> int:
	if World.clock == null: return -1
	for i in 2: if World.clock.hour >= HOURS[i] - (0.9 if i == 0 else 0.4) and World.clock.hour < UNTIL[i]: return _day() * 2 + i
	return -1


func _has_kitchen() -> bool: return World.house != null and World.house.get_node_or_null(^"Kitchen") != null


## A full bag stands on the counter, with the bread that is too long for it.
func _shopping() -> void:
	if not _has_kitchen() or on or stage == &"counter" or stage == &"carried": return
	if Toys.is_seen(COUNTER + Vector3.UP * KitchenParts.TOP) or World.cat.global_position.distance_to(COUNTER + Vector3.UP * KitchenParts.TOP) < 0.8: return
	if is_instance_valid(bag):
		if Toys.is_seen(bag.global_position): return
		Secrets.away(bag)
	for p in Props.near(COUNTER + Vector3.UP * (KitchenParts.TOP + 0.1), 0.30): if absf(p.center().x - COUNTER.x) < 0.10 and absf(p.center().z - COUNTER.z) < 0.18: return          # something else stands there. The cucumber lies in front of it, that is no reason
	_make(Kit.put(COUNTER.x, KitchenParts.TOP + 0.001, COUNTER.z, 90.0))
	bag.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	bag.freeze = true
	stage = &"counter"
	if Baguette.now: Baguette.now.pack_in(bag)


func _make(at: Transform3D) -> void:
	bag = Props.make(&"paper_bag", at, {"title": "paper bag"})
	_use = InBag.new()
	_use.of = self
	_use.verb = &"sit"
	_use.rank = 1.5
	_use.put_on(bag, Vector3(0, PropShapesGadgets.BAG.y * 0.55, 0), 0.22)


## Somebody lets a new bag fall here, for the tests and for whoever has no Robin.
func bring(at := FALLS + Vector3.UP * 0.35) -> Prop:
	if on: strip(Vector3.ZERO)
	Secrets.away(bag)
	_make(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 1.35), at))
	_lies()
	return bag


func _lies() -> void:
	stage = &"floor"
	brought = maxi(brought, _trip())
	bag.freeze = false
	bag.sleeping = false
	bag.angular_velocity = Vector3(-2.5, 0.8, 0.6)
	Sfx.play(&"crinkle_bag", bag.global_position, 2.0)
	if Baguette.now: Baguette.now.falls_out(bag)
	_rock = 1.6


func _look_at_clock() -> void:
	var t := _trip()
	if t < 0 or brought >= t: return
	if stage != &"counter": _shopping()
	if stage != &"counter" or World.clock.hour < HOURS[t % 2]: return
	if RobotVac.now and RobotVac.now.state == RobotVac.RAGE: return          # nobody carries the shopping past red eyes
	var r := World.human as Human
	if r and r.mind and r.mind.has_day and r.mind.reached.get(r.mind.row, false) and not r.motion.face.asleep and not (r.mind.scene and r.mind.scene.id in HumanMind.FIRM): r.mind.want(&"drop_bag", HumanMind.REACT, bag, 4.0)          # the bowl of the cat comes first, and nobody turns round on the way to breakfast


static func drop_scene(s: MindScene) -> void:
	s.most = 40.0
	var me := now
	if me == null or me.stage != &"counter" or not is_instance_valid(me.bag): return
	var r := s.human
	var b := me.bag
	if not await s.near(b.center(), 0.52) or s.over: return
	if r.held("r") and r.held("l") or s.mind.row < 0 or MindDay.ROWS[s.mind.row][2] != &"coffee": await s.empty_hands()          # the mug goes along to the breakfast. Later nobody puts it down any more: it fell on the floor and broke
	if s.over or not is_instance_valid(b): return
	if not await s.order(r.pick_up.bind(b), 9.0) or s.over: return
	var side := "r" if r.held("r") == b else "l"
	if r.held(side) != b: return
	me.stage = &"carried"
	Sfx.play(&"crinkle_bag", b.global_position)
	await s.go(Transform3D(Basis(Vector3.UP, PI), STAND))          # looks into the living room, or the bag flies back into the kitchen
	if s.over: return                                # whoever interrupts Robin makes it fall right here: see _physics_process
	s.look(FALLS)
	await s.wait(0.25)
	if s.over or r.held(side) != b: return
	r.drop(side)
	me._lies()
	b.linear_velocity = r.global_basis * Vector3(0, 0.4, -1.5)
	s.look(World.cat)
	await s.wait(r.say(LINES[(me.brought + LINES.size() * 9 - 2) % LINES.size()], &"calm") + 0.4)


static func loose_scene(s: MindScene) -> void:
	s.most = 6.0
	s.human.stop()
	s.look(World.cat)
	var line: String = YELLS[randi() % YELLS.size()]
	await s.wait(s.human.say(line % s.mind.cat_name.to_upper() if line.contains("%") else line, &"surprised") * 0.7)


static func after_scene(s: MindScene) -> void:
	s.most = 12.0
	await s.wait(0.6)
	s.look(World.cat)
	await s.face(World.cat.global_position)
	if s.over: return
	s.tell(&"notice")
	await s.wait(s.human.say(AFTERWARDS[randi() % AFTERWARDS.size()], &"happy" if s.mind.love > 0.45 else &"sigh") + 0.3)


# =====================================================================  on the head

func may_wear() -> bool:
	return not on and is_instance_valid(bag) and not bag.carried and not bag.is_queued_for_deletion() and stage != &"carried" and Gadgets.plays()


func wear() -> bool:
	var cat := World.cat as Cat
	if not may_wear() or cat.mode != Cat.Mode.GROUND or not bag.claim(WHO): return false
	if cat.holding: (cat.get_node(^"Mouth") as CatMouth).drop()
	cat.bite.let_go(&"other")
	cat.acts.stop()
	cat.acts.stir()
	on = true
	trips += 1
	time = 0.0
	dents = 0
	hits = 0
	_struck.clear()
	_robin = false
	_off = -1.0
	_stun = 0.0
	_squash = 0.0
	if stage == &"counter" and Baguette.now: Baguette.now.falls_out(bag)
	stage = &"floor"
	brought = maxi(brought, _trip())
	_from = bag.global_transform
	bag.touch(&"cat")
	bag.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	bag.freeze = true
	bag.collision_layer = 0
	bag.collision_mask = 0
	bag.visible = false
	_end_ruff(false)
	_worn.visible = true
	_worn.global_transform = _from
	_yaw = cat.yaw
	cat.driver = _drive
	cat.look(WHO, {"puff": 0.35, "pupil": 1.0})
	cat.pace_by(WHO, FAST / CatGround.RUN)
	Sfx.play(&"crinkle_bag", cat.global_position, 5.0)
	Bus.cat_did.emit(&"bag", bag)
	return true


## The legs know only one thing: ahead. The stick bends the way, the paper does the rest.
func _drive(cat: Cat) -> void:
	if not on: return
	if cat.acts.rest != &"":                          # who lies down or washes takes it off first
		strip(cat.ahead() * 0.9 + Vector3.UP * 1.1)
		return
	cat.acts.stir()                                    # it does not sit down out of boredom in there
	if time < PULL or _stun > 0.0 or _off >= 0.0:
		cat.wish = Vector3.ZERO
		return
	var dt := get_physics_process_delta_time()
	if cat.stick.length() > 0.2:
		_yaw = rotate_toward(_yaw, atan2(-cat.wish.x, -cat.wish.z), 3.0 * cat.stick.length() * dt)
	var t := time - PULL
	var zig := 0.55 * sin(t * TAU * 1.25) + 0.22 * sin(t * TAU * 2.9 + 1.0)
	var w := cat.ground_move.wall
	if w != Vector3.ZERO:                            # along a wall it scrapes, but it does not stay there
		var d := Vector3(-sin(_yaw), 0, -cos(_yaw))
		if d.dot(w) < 0.25: _yaw = rotate_toward(_yaw, atan2(-(d + w * 1.2).x, -(d + w * 1.2).z), 5.0 * dt)
	cat.wish = Vector3(-sin(_yaw + zig), 0, -cos(_yaw + zig))
	cat.running = true
	cat.sneaking = false


func _bumped(body: Object, at: Vector3, speed: float) -> void:
	if not on or body != null or speed < HARD or _stun > 0.0 or time < PULL: return
	_wall.call_deferred(at, speed)


## Bonk.
func _wall(at: Vector3, speed: float) -> void:
	var cat := World.cat as Cat
	if not on or cat.mode != Cat.Mode.GROUND: return
	var n := cat.ground_move.wall
	if n == Vector3.ZERO: n = cat.global_position - at
	n = Vector3(n.x, 0, n.z).normalized()
	dents += 1
	_squash = 1.0
	_stun = STUN
	var d := Vector3(-sin(_yaw), 0, -cos(_yaw))
	d = (d.bounce(n) + n * 0.5).normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
	_yaw = atan2(-d.x, -d.z)
	Sfx.play(&"bonk", at + Vector3.UP * 0.15, 4.0, randf_range(0.8, 1.0))
	Sfx.play(&"crinkle_bag", at, 6.0)
	World.noise(at, 0.6, &"bump", cat)
	if cat.camera: cat.camera.kick(0.35)
	if dents >= 3: tear(n * speed * 0.35)
	else: cat.ground_move.start_with(n * 1.9, true)


## It has given up. Scraps everywhere, and a ruff for a very small king.
func tear(v := Vector3.ZERO) -> void:
	if not on: return
	var cat := World.cat as Cat
	var at := _worn.global_position + _worn.global_basis.y * 0.2
	_end()
	Secrets.away(bag)
	bag = null
	stage = &"none"
	Sfx.play(&"tear_paper", at, 9.0, 0.85)
	for i in 2: Grains.burst(&"confetti", at, 34, 1.5 + i, Color(0.73, 0.52, 0.33))
	ruff = RUFF
	if _collar: _collar.visible = true
	if cat.mode == Cat.Mode.GROUND: cat.ground_move.start_with(v, true)
	cat.recover = 0.4
	Bus.moment.emit(0.6 + minf(hits * 0.05, 0.4), at)
	Bus.mischief.emit(&"bag", cat, 4, at)
	_tell_robin(&"bag_after")


## Off in one piece. The bag lies there again.
func strip(v: Vector3) -> void:
	if not on: return
	var x := _worn.global_transform
	_end()
	if not is_instance_valid(bag): return
	bag.global_transform = x.orthonormalized()
	bag.unclaim(WHO)
	bag.visible = true
	bag.freeze = false
	bag.touch(&"cat")
	bag.start_again()
	bag.linear_velocity = v
	bag.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4))
	bag.add_collision_exception_with(World.cat)
	var id := bag.get_instance_id()
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		var b := instance_from_id(id) as Prop
		if b and World.cat: b.remove_collision_exception_with(World.cat))
	Sfx.play(&"crinkle_bag", x.origin, 3.0)
	_new = 1.5


func _end() -> void:
	var cat := World.cat as Cat
	on = false
	_worn.visible = false
	cat.driver = Callable()
	cat.look(WHO, {})
	cat.pace_by(WHO, 1.0)
	if hits >= 4 and World.state == &"playing": Bus.moment.emit(0.5, cat.global_position)


## Pause, sleep, somebody's arms: it falls off within this picture.
func _spell() -> void:
	if on: strip(Vector3.UP * 0.6)
	_end_ruff(false)


func _end_ruff(shows: bool) -> void:
	if ruff <= 0.0: return
	ruff = 0.0
	if _collar:
		if shows:
			Grains.burst(&"confetti", _collar.global_position, 12, 0.6, Color(0.73, 0.52, 0.33))
			Sfx.play(&"tear_paper", _collar.global_position, 2.0, 1.2)
		_collar.visible = false


func _tell_robin(what: StringName) -> void:
	var r := World.human as Human
	if r == null or r.mind == null or r.motion.face.asleep or r.global_position.distance_to(World.cat.global_position) > 7.0 or not r.sees(World.cat): return
	r.mind.want(what, HumanMind.REACT, World.cat, 6.0)


# =====================================================================  the tick

func _physics_process(dt: float) -> void:
	_wait -= dt
	_new -= dt
	if _wait <= 0.0 and not on and World.is_booted and World.state == &"playing":
		_wait = 0.5
		_look_at_clock()
		if stage == &"carried" and is_instance_valid(bag) and not bag.carried:       # Robin was interrupted, and has let it fall
			_lies()
	if ruff > 0.0:
		if ruff <= dt or (World.cat as Cat).acts.pose() == &"groom": _end_ruff(true)
		else: ruff -= dt
	if on: _torpedo(dt)
	elif may_wear(): _lies_there(dt)


func _lies_there(dt: float) -> void:
	var cat := World.cat as Cat
	var c := bag.center()
	var far := cat.global_position.distance_to(c)
	if far > 6.0: return
	_rock -= dt
	if _rock <= 0.0 and stage == &"floor" and trips == 0 and bag.linear_velocity.length() < 0.1:       # nobody has touched it. It does that by itself
		_rock = randf_range(2.6, 5.5)
		bag.sleeping = false
		bag.apply_torque_impulse(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.010)
		bag.apply_central_impulse(Vector3.UP * 0.03)
		Sfx.play(&"crinkle_bag", c, -2.0)
	if _new > 0.0 or cat.mode != Cat.Mode.GROUND or cat.is_busy() or cat.wish.length() < 0.3 or absf(cat.speed) < 0.25: return
	# walks in: nose at the opening, and the way leads to the bottom
	var up := bag.global_basis.y
	if absf(up.y) > 0.6: return
	var rim := bag.global_transform * Vector3(0, PropShapesGadgets.BAG.y, 0)
	var nose := cat.global_position + cat.ahead() * 0.2
	if Vector2(rim.x - nose.x, rim.z - nose.z).length() < 0.24 and cat.wish.normalized().dot(-Vector3(up.x, 0, up.z).normalized()) > 0.45: wear()


func _torpedo(dt: float) -> void:
	var cat := World.cat as Cat
	time += dt
	_stun -= dt
	if not is_instance_valid(bag):                   # somebody has taken it out of the world
		_end()
		return
	bag.global_position = _worn.global_position      # so everybody finds it where it is
	var free := cat.mode in [Cat.Mode.GROUND, Cat.Mode.LEAP, Cat.Mode.FALL]
	if not free or cat.holding != null or cat.bite.on or time > 0.3 and cat.acts.is_busy() or time > 0.35 and cat.listening() and Input.is_action_just_pressed(&"use"):
		strip(cat.velocity * 0.5 + Vector3.UP * 1.6 + cat.ahead() * 0.8)
		return
	if _off >= 0.0:                                  # out of breath, still a bag
		_off += dt
		if _off > 1.1 or cat.stick.length() > 0.3 and _off > 0.35: strip(cat.ahead() * 0.9 + Vector3.UP * 1.1)
		return
	if time > PULL + LONG:
		_off = 0.0
		return
	if time < PULL: return
	_crackle -= dt
	if _crackle <= 0.0:
		_crackle = randf_range(0.10, 0.19)
		Sfx.play(&"crinkle_bag", cat.global_position, -1.0, randf_range(0.9, 1.25))
		World.noise(cat.global_position, 0.3, &"bag", cat)
	var v := cat.ground_move.vel if cat.mode == Cat.Mode.GROUND else cat.velocity
	v.y = 0.0
	if v.length() < 2.5: return
	_knock(cat, v)
	_ankles(cat, v)
	if time - dt <= PULL + 0.5 and time > PULL + 0.5: _tell_robin(&"bag_loose")


func _knock(cat: Cat, v: Vector3) -> void:
	_q.transform.origin = cat.global_position + v.normalized() * 0.16 + Vector3.UP * 0.18
	for h: Dictionary in cat.space.intersect_shape(_q, 12):
		var p := h.collider as Prop
		if p == null or p == bag or p.carried or p.is_broken or _struck.has(p.get_instance_id()) or p.mass > 6.0 or p.options.get("hanging", false): continue
		var to := p.center() - cat.global_position
		if to.y < -0.05: continue
		to.y = 0.0
		if to.normalized().dot(v.normalized()) < -0.2: continue
		_struck[p.get_instance_id()] = true
		var heavy := 1.0 / (1.0 + p.mass / 1.6)
		p.shove(p.center() + Vector3.UP * 0.01, (v * 0.55 + to.normalized() * 2.2 + Vector3.UP * randf_range(1.2, 2.4)) * p.mass * heavy)
		p.angular_velocity += Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)) * heavy
		hits += 1
		Sfx.impact(&"paper", p.surf, 2.5, p.center(), 0.2)
		if p.mass > 0.01: Toys.trick(WHO, "Paper torpedo", 15, p.center())


func _ankles(cat: Cat, v: Vector3) -> void:
	var r := World.human as Human
	if _robin or r == null: return
	var to := r.global_position - cat.global_position
	if absf(to.y) > 0.6 or Vector2(to.x, to.z).length() > 0.46 or v.length() < 3.5: return
	_robin = true
	hits += 1
	Toys.trick(WHO, "Paper torpedo", 15, cat.global_position)
	if not r.slip(&"cat", v * 0.5) and r.motion.posture == &"stand": _tell_robin(&"bag_loose")


# =====================================================================  the looks

## It sits between shoulders and nose, whatever the neck does inside.
func _fits() -> Transform3D:
	var back := Gadgets.bone("spine3")
	var head := Gadgets.bone("head")
	var axis := (head.origin - back.origin).normalized()
	var up := (back.basis.y - axis * back.basis.y.dot(axis)).normalized()
	var right := axis.cross(up)
	# in the bag: -y goes to the nose, -x up, z to the side
	var b := Basis(-up, -axis, (-up).cross(-axis))
	return Transform3D(b, head.origin + axis * 0.120 - up * 0.020 + right * 0.0)


func _process(dt: float) -> void:
	if not on or not _worn.visible: return
	var goal := _fits()
	var k := smoothstep(0.0, 1.0, clampf(time / PULL, 0.0, 1.0))
	_squash = move_toward(_squash, 0.0, dt / 0.35)
	var t := time * TAU
	var run := clampf(absf((World.cat as Cat).speed) / FAST, 0.0, 1.0)
	var dent := sin(_squash * PI * 0.5) * 0.42 + 0.10 * dents
	var s := Vector3(1.0 + 0.045 * run * sin(t * 6.1) + dent * 0.35, 1.0 - dent + 0.03 * run * sin(t * 9.7), 1.0 + 0.055 * run * sin(t * 7.3 + 1.0) + dent * 0.35)
	if _off >= 0.0: s *= 1.0 + 0.03 * sin(_off * TAU * 2.0)               # it breathes
	var x := _from.interpolate_with(goal, k) if k < 1.0 else goal
	x.basis = x.basis.orthonormalized() * Basis(Vector3.BACK, 0.06 * run * sin(t * 4.3)) * Basis(Vector3.RIGHT, 0.05 * run * sin(t * 5.7)) * Basis.from_scale(s)
	_worn.global_transform = x


# =====================================================================  the saved life

func pack() -> Dictionary:
	var at := Gadgets.place(bag)
	if on:                                           # it lies beside the cat when the life goes on
		var q := Quaternion(Vector3.UP, _yaw) * Quaternion(Vector3.RIGHT, PI * 0.5)
		var p: Vector3 = World.cat.global_position + Vector3.UP * (PropShapesGadgets.BAG.z * 0.5 + 0.005)
		at = [p.x, p.y, p.z, q.x, q.y, q.z, q.w]
	return {"brought": brought, "stage": String(stage), "at": at}


func unpack(d: Dictionary) -> void:
	if on: strip(Vector3.ZERO)
	_end_ruff(false)
	brought = int(d.get("brought", -1))
	trips = 0
	Secrets.away(bag)
	bag = null
	stage = &"none"
	var at: Array = d.get("at", [])
	if d.get("stage", "none") == "floor" and at.size() == 7:
		_make(Gadgets.to_place(at))
		stage = &"floor"
	_wait = 0.0

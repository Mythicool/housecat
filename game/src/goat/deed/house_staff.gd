class_name HouseStaff
extends Node
## The chair, the sofa, the bed, the refrigerator and the coffee table belong to the cat: the house is signed over. For LONG seconds Robin is staff.
##   on tiptoe near the cat    a bow when they meet    a treat on a saucer    shut doors open before anybody asks    thanks for each broken glass    WE, when they mean the cat
## Then the telephone rings, Robin blinks, and life goes on.
## The time is kept here, because no scene of Robin lasts longer than 75 seconds. Robin's day goes on below all this. What Robin says instead of scolding is put before their own scenes (World.scenes) and taken away again.
##   left    seconds, 0 = nobody is staff       begin()     off()  everything is given back at once

const LONG := 240.0
const WORTH := 150
const SOFT := 0.60               ## metres in a second on tiptoe
const NEAR := 3.6
const TREATS := [212.0, 104.0]   ## seconds left, when Robin brings something
const BOWS := 17.0               ## seconds between two bows
const LAST := 9.0                ## so many seconds before the end Robin comes for the last bow, or the cat would miss the best of it
const WAITS := 40.0              ## and the telephone waits at most so long for that bow
const ENDS: Array[StringName] = [&"title", &"quit", &"vet", &"bath_day"]
## Robin's own scenes, and what is played instead
const INSTEAD := {&"scold": &"_praise", &"find": &"_praise", &"chase": &"_keep_it", &"stare": &"_nearer", &"off": &"_cushion"}
## Only the words in capitals can be read
const MEET := ["How are WE TODAY?", "WE look very GRAY today. Very GOOD.", "At your SERVICE.", "Do WE need ANYTHING?", "Shall I carry the TAIL?", "WE have the BEST whiskers.", "The HOUSE is YOURS. I only DUST it."]
const TALK := ["Do WE want the WINDOW open?", "WE have not EATEN for TEN MINUTES.", "Are WE COMFORTABLE?", "WE do NOT like the VACUUM. I will TELL it.", "I sit on the FLOOR. I LIKE the FLOOR."]
const THANKS := ["THANK YOU. It was UGLY.", "THANK YOU. One LESS to WASH.", "WE never LIKED that one. THANK YOU.", "What a SOUND. THANK YOU.", "THANK YOU. There is so much ROOM now."]
const PRAISE := ["WE did that very WELL.", "WE are an ARTIST.", "It looks BETTER so. WE have TASTE.", "I will leave it EXACTLY like that."]
const PUSH := ["Shall I put it NEARER to the EDGE?", "A little to the LEFT. YES.", "WE push so WELL."]
const TABLE := ["The TABLE. Of COURSE. A CUSHION?", "WE are on the COUNTER. How NICE."]
const KEEP := ["KEEP it. It SUITS us.", "That was MINE. It is OURS."]
const SERVED := ["Dinner is SERVED.", "With COMPLIMENTS from the KITCHEN."]

static var now: HouseStaff

var deed: Deed
var left := 0.0
var thanked := 0                 ## glasses that Robin has given thanks for
var bows := 0
var served := 0
var cost_usec := 0
var _robin: Human
var _owed := 0
var _where := Vector3.ZERO       ## of the last broken thing
var _thanked_at := -99.0
var _bow_wait := 0.0
var _treats := 0
var _at_door := 0.0
var _slow := false
var _saucer: Node3D
var _saucer_target: Variant = null
var _tick := 0
var _said := 0
var _leaves := false             ## the last bow has been ordered
var _late := 0.0


func _init(of: Deed) -> void:
	deed = of
	name = "HouseStaff"
	now = self
	process_physics_priority = 2                 # after Human has chosen a gait
	process_priority = -3                        # after the motion, as everything in a hand


func _ready() -> void:
	set_process(false)
	_robin = World.human as Human                # their mind wakes up later than this
	if _robin == null: return
	HumanMind.add_scene(&"staff_begin", _hand_over)
	HumanMind.add_scene(&"staff_bow", _meet)
	HumanMind.add_scene(&"staff_treat", _serve)
	HumanMind.add_scene(&"staff_thanks", _thank)
	HumanMind.add_scene(&"staff_end", _wake_up)
	HumanMind.add_scene(&"staff_door", _open_door)
	deed.taken.connect(func(id: StringName, first: bool) -> void: if first and id in Belongings.BIG and deed.big() == Belongings.BIG.size(): begin())
	Bus.spells_end.connect(func(why: StringName) -> void: if why in ENDS: off())
	Bus.prop_broke.connect(_on_broke)
	Bus.morning.connect(func(_d: int) -> void:
		for p in get_tree().get_nodes_in_group(&"staff_saucer"): p.queue_free())          # washed up


func _exit_tree() -> void:
	off()
	if now == self: now = null


func cat() -> Cat: return World.cat as Cat


# =====================================================================  the four minutes

func begin() -> void:
	if left > 0.0 or _robin == null or _robin.mind == null: return
	left = LONG
	thanked = 0
	bows = 0
	served = 0
	_owed = 0
	_treats = 0
	_bow_wait = BOWS * 0.7
	_leaves = false
	_late = 0.0
	for id: StringName in INSTEAD: World.scenes[id] = Callable(self, INSTEAD[id])
	if not _robin.mind.company.is_valid(): _robin.mind.company = _politely
	var at := cat().global_position + Vector3.UP * 0.2
	Bus.trick.emit(&"staff", "Household staff", WORTH, at)
	Bus.moment.emit(0.9, at)
	DeedPaper.show_now(_robin.mind.cat_name)
	_robin.mind.want(&"staff_begin", HumanMind.STARE, cat(), 60.0)


func off() -> void:
	left = 0.0
	_owed = 0
	if is_instance_valid(_saucer) and is_instance_valid(_robin): _put_away(_robin)
	for id: StringName in INSTEAD: if World.scenes.get(id) == Callable(self, INSTEAD[id]): World.scenes.erase(id)
	if not is_instance_valid(_robin): return
	if _robin.mind and _robin.mind.company == _politely: _robin.mind.company = Callable()
	_gait(false)


func _process(_dt: float) -> void:
	if not is_instance_valid(_saucer) or not is_instance_valid(_robin):
		set_process(false)
		return
	_saucer.global_transform = Transform3D(Basis(Vector3.UP, _robin.yaw), _robin.motion.palm(1).origin - Vector3.UP * LawThings.ON_HAND - _robin.global_basis.z * 0.015)


func _physics_process(dt: float) -> void:
	if left <= 0.0: return
	var t0 := Time.get_ticks_usec()
	left -= dt
	var m := _robin.mind
	m.patience = maxf(m.patience, 0.85)
	var far := _robin.global_position.distance_to(cat().global_position)
	_gait(far < NEAR + (0.5 if _slow else 0.0) and not _robin.rodeo.on)          # with the cat on the head the cat says how fast
	_bow_wait -= dt
	_tick += 1
	if left < LAST and not _leaves:
		_leaves = true
		m.want(&"staff_end", HumanMind.STARE, cat(), 30.0)
	if left <= 0.0:                              # the scene ends it. This is for a Robin who has slipped, or who does not come out of the shower
		_late += dt
		left = 0.001
		if _late > WAITS or not (m.scene and m.scene.id == &"staff_end") and _late > 5.0:
			Sfx.play(&"phone", _robin.global_position + Vector3.UP * 0.9, 3.0)
			off()
	elif _tick % 12 == 0 and not _leaves:
		if _owed > 0: m.want(&"staff_thanks", HumanMind.STERN, cat(), 3.0)
		if _treats < TREATS.size() and left < TREATS[_treats] and not _robin.motion.face.asleep:
			_treats += 1
			m.want(&"staff_treat", HumanMind.REACT, cat(), 40.0)
		if _bow_wait <= 0.0 and far < NEAR and _robin.motion.posture == &"stand" and m.senses.seen: m.want(&"staff_bow", HumanMind.SMALL, cat(), 2.0)
		_look_for_doors()
	cost_usec = Time.get_ticks_usec() - t0


## Soft feet near the cat. Only the feet and the speed of now are changed: the order that Robin follows keeps its own.
func _gait(soft: bool) -> void:
	var r := _robin
	if soft and r.trip == null and r.way == null and not _slow: return
	if soft:
		r.motion.feet.style = &"tiptoe"
		r.pace = minf(SOFT / float(Human.SPEEDS[r.style]), 1.0)
	elif _slow:
		r.motion.feet.style = r.style
		r.pace = 1.0
	_slow = soft


## A cat that waits before a shut door does not have to ask.
func _look_for_doors() -> void:
	var c := cat()
	var d: Door = DoorService.now.door_at(c.global_position) if DoorService.now and absf(c.speed) < 0.3 and c.mode == Cat.Mode.GROUND else null
	_at_door = _at_door + 0.2 if d else 0.0
	if _at_door < 0.9 or d.locked or not _robin.mind.cool(&"staff_door", 20.0): return
	if _robin.motion.face.asleep or _robin.motion.posture == &"lie" or _robin.mind.scene and _robin.mind.scene.id in DoorService.NOT_NOW: return
	# An unasked opening must not enter the door service's teasing scene.
	_robin.mind.want(&"staff_door", HumanMind.REACT, d, 25.0)


func _open_door(s: MindScene) -> void:
	var d := s.thing() as Door
	if left <= 0.0 or not is_instance_valid(d) or d.locked or not d.is_shut(): return
	var r := s.human
	var inside := Plan.room_at(r.global_position) == StringName(Plan.OPENINGS[d.title].into)
	var to := d.place(d.wide * 0.5, -0.65 if inside else 0.65)
	# The usual trip opens the door and releases its own hand when stopped.
	await s.order(r.go_to.bind(to), 45.0, func() -> void:
		if left <= 0.0 or not is_instance_valid(d) or d.angle > 1.3: r.stop())


func _on_broke(_prop: Node, pos: Vector3, by_cat: bool) -> void:
	if left <= 0.0 or not by_cat: return
	_owed += 1
	_where = pos


## Whatever Robin wanted to say to the cat, now they say WE. Every other line stays as it is.
func _politely(situation: StringName, l: Array) -> Array:
	if not situation in [&"greet", &"quiet", &"cute", &"answer", &"pet", &"name", &"innocent", &"laugh"]: return l
	_said += 1
	return [&"calm", TALK[_said % TALK.size()]]


# =====================================================================  scenes

func _bow(s: MindScene, deep := 50.0) -> void:
	bows += 1
	_bow_wait = BOWS
	if _robin.motion.posture == &"stand": await HouseLaw.bow(s, deep)
	else: await s.wait(0.6)


## The last of the five was signed.
func _hand_over(s: MindScene) -> void:
	var r := s.human
	s.most = 45.0
	s.look(cat())
	s.mood(&"oh")
	s.sound(&"gasp")
	await s.wait(0.8)
	if r.motion.posture != &"stand": await s.order(r.stand, 7.0)
	if s.over: return
	if r.global_position.distance_to(cat().global_position) > 2.6: await s.near(cat().global_position, 1.3, &"hurry")
	else: await s.face(cat().global_position)
	if s.over: return
	s.look(cat())
	await s.wait(r.say("The CHAIR. The SOFA. The BED. The FRIDGE. The TABLE.", &"surprised") + 0.2)
	if s.over: return
	s.mood(&"happy")
	r.say("It is YOUR HOUSE. I am the STAFF.", &"calm")
	await _bow(s, 58.0)


func _meet(s: MindScene) -> void:
	var r := s.human
	s.look(cat())
	await s.face(cat().global_position)
	if s.over: return
	s.mood(&"happy")
	r.say(MEET[bows % MEET.size()], &"calm")
	await _bow(s)


## Something of glass is gone. One word of thanks for each.
func _thank(s: MindScene) -> void:
	if _owed == 0: return
	var n := _owed
	var r := s.human
	_owed = 0
	s.most = 25.0
	s.look(_where)
	s.mood(&"oh")
	await s.wait(0.5)
	if s.over:
		_owed += n
		return
	s.look(cat())
	s.mood(&"happy")
	await s.face(cat().global_position)
	if s.over: return
	var line: String = THANKS[thanked % THANKS.size()]
	for i in mini(n - 1, 3): line = "THANK YOU. " + line
	thanked += n
	_thanked_at = s.mind.time
	s.tell(&"thanks")
	r.say(line, &"happy")
	await _bow(s, 44.0)
	if not s.over: await s.mind.slapstick._clap(s, 1.2)
	s.mind.gain(0.02)


## Instead of a scolding.
func _praise(s: MindScene) -> void:
	if _owed > 0:
		await _thank(s)
		return
	if s.mind.time - _thanked_at < 5.0: return
	s.look(s.about.pos)
	await s.wait(0.5)
	s.look(cat())
	s.mood(&"happy")
	_said += 1
	if not s.over: await s.wait(s.human.say(PRAISE[_said % PRAISE.size()], &"calm") + 0.2)


## The cat pushes something to the edge, slowly. Robin would help.
func _nearer(s: MindScene) -> void:
	var p := s.thing() as Prop
	if p == null: return
	var high := p.global_position.y
	s.most = 14.0
	s.look(p)
	s.mood(&"happy")
	_said += 1
	s.human.say(PUSH[_said % PUSH.size()], &"calm")
	await s.until(func() -> bool: return not is_instance_valid(p) or p.is_broken or p.global_position.y < high - 0.22, 6.0)


func _cushion(s: MindScene) -> void:
	s.look(cat())
	s.mood(&"happy")
	_said += 1
	s.human.say(TABLE[_said % TABLE.size()], &"calm")
	await _bow(s, 30.0)


func _keep_it(s: MindScene) -> void:
	s.look(cat())
	s.mood(&"happy")
	_said += 1
	s.human.say(KEEP[_said % KEEP.size()], &"calm")
	await _bow(s, 30.0)


## A treat, on a saucer, on tiptoe.
func _serve(s: MindScene) -> void:
	var r := s.human
	s.most = 70.0
	await s.empty_hands()
	if s.over or not await s.use(&"treats") or s.over: return
	s.sound(&"treats", null, 2.0)
	await s.wait(0.7)
	if s.over: return
	_saucer = _make_saucer()
	_saucer_target = HouseLaw.now.things.before("r")
	r.reach("r", _saucer_target, &"up")
	r.grip("r", 0.06)
	r.look(cat())
	var there := await s.near(cat().global_position, 0.75)
	if s.over or not there: return _put_away(r)
	var at := r.global_transform * Vector3(0.08, 0.0, -0.46)
	# The saucer stays before furniture instead of sliding under it.
	var from := r.global_position + Vector3.UP * 0.4
	var hit := World.ray(from, at + Vector3.UP * 0.4, World.SOLID)
	if not hit.is_empty(): at = Vector3(hit.position.x, at.y, hit.position.z) - (at - r.global_position).normalized() * 0.15
	# The blanket overhangs the frame above the ray. Leave room for the saucer's rim.
	var low: Vector3 = Belongings.ROWS[&"bed"][1]
	var high: Vector3 = Belongings.ROWS[&"bed"][2]
	const CLEARANCE := 0.085
	var bed := Rect2(Vector2(low.x, low.z), Vector2(high.x - low.x, high.z - low.z)).grow(CLEARANCE)
	if bed.has_point(Vector2(at.x, at.z)):
		if r.global_position.x >= high.x: at.x = bed.end.x
		elif r.global_position.x <= low.x: at.x = bed.position.x
		elif r.global_position.z >= high.z: at.z = bed.end.y
		elif r.global_position.z <= low.z: at.z = bed.position.y
	_saucer_target = at + Vector3.UP * 0.05
	r.reach("r", _saucer_target, &"up")            # the hand goes down with the knees
	await s.order(r.crouch.bind(34.0, 0.92), 3.0)
	await s.wait(0.5)
	if s.over: return _put_away(r)
	_put_away(r)
	var p := Props.make(&"plate", Transform3D(Basis(), at + Vector3.UP * 0.006), {"size": 0.13, "title": "saucer"}, false)
	p.add_to_group(&"staff_saucer")
	Grains.heap(&"kibble", at + Vector3.UP * 0.07, 12, 0.028)
	s.sound(&"kibble", at, -6.0)
	served += 1
	s.tell(&"feed")
	await s.order(r.crouch.bind(0.0, 0.0), 3.0)
	if s.over: return
	r.say(SERVED[served % SERVED.size()], &"calm")
	await _bow(s)


func _put_away(r: Human) -> void:
	if is_instance_valid(_saucer): _saucer.queue_free()
	_saucer = null
	set_process(false)
	# A replacement scene keeps any hand it has already taken.
	var arms := r.motion.arms
	var ours := arms.job[1] == HumanMotionArms.REACH and is_same(arms.target[1], _saucer_target)
	if ours: r.let_go("r")
	if not is_same(_saucer_target, null) and not r.hands.holds(1) and is_equal_approx(arms.grip[1], 0.06): r.grip("r", -1.0)
	_saucer_target = null


func _make_saucer() -> Node3D:
	set_process(true)
	var n := Node3D.new()
	n.top_level = true
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF           # it is placed with every picture, as everything in a hand
	add_child(n)
	var look := PropLooks.of(&"plate", {"size": 0.13})
	var m := MeshInstance3D.new()
	m.mesh = look.mesh
	m.scale = look.fit
	n.add_child(m)
	var k := Kit.new()
	for i in 7: k.sphere(Vector3(0.007, 0.005, 0.006), Vector3(cos(i * 2.4) * 0.0065 * sqrt(i), 0.014 + 0.002 * (i % 2), sin(i * 2.4) * 0.0065 * sqrt(i)), Mats.of("plastic", Color(0.50, 0.30, 0.16)), 8)
	k.build(n, "Treats", Transform3D.IDENTITY, false)
	return n


## The last bow. In the middle of it the telephone rings, and Robin is Robin again.
func _wake_up(s: MindScene) -> void:
	var r := s.human
	var c := cat()
	s.most = WAITS + 25.0
	if r.held("r"): await s.empty_hands()
	if s.over: return
	var stands := r.motion.posture != &"lie"
	if stands:
		if r.global_position.distance_to(c.global_position) > 2.0 or not s.mind.senses.seen: await s.near(c.global_position, 1.3)
		await s.face(c.global_position)
		if s.over: return
		s.look(c)
		r.say("Will that be ALL, your MAJESTY?", &"calm")
		await s.order(r.crouch.bind(50.0, 0.05), 2.5)
		await s.wait(0.9)
	if s.over: return
	off()
	var pocket := func() -> Vector3: return r.global_position + Vector3.UP * 0.9
	s.sound(&"phone", pocket.call(), 3.0)
	await s.wait(1.3)
	s.look(null)
	s.mood(&"oh")
	if r.hands.broom: r.hands.throw_broom(r.global_basis * Vector3(0.5, 0.4, -0.7))
	for i in 3:                                  # that is all. Three times
		if s.over: return
		r.motion.face._blink = 0.17
		await s.wait(0.34)
	if stands: await s.order(r.crouch.bind(0.0, 0.0), 2.0)
	s.sound(&"phone", pocket.call(), 3.0)
	await s.wait(0.8)
	if s.over: return
	s.mind.things.give(&"phone", 1)
	s.play(&"phone")
	await s.wait(r.say("HELLO? Yes. This is ROBIN. I LIVE here.", &"phone") + 0.3)
	if s.over: return
	s.look(cat())
	await s.wait(0.7)
	if s.over: return
	await s.wait(r.say("WHY was I BOWING?", &"worried") + 0.4)
	if s.over: return
	r.stop_play()
	s.mind.things.give(&"", 1)

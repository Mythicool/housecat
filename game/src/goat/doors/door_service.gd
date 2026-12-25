class_name DoorService
extends Node
## The door service. Two meows at a shut door within 6 seconds, and Robin comes from anywhere, opens it and waits. A cat that looks into the other room and walks away again was "Just looking",
## and brings Robin one step nearer to despair: kind, puzzled, a lecture about rooms, a shoe before the door, a butler, and at last Robin is the door. For the player it is a way to call Robin to any door.
## Who walks through is welcome, and nothing gets worse. Push the shoe away and the door falls shut again. A new day begins kindly (keeper "door_service").
## Robin also says something about a cat that comes out below a shut door (CatSqueeze).
##   DoorService.now    stage (0 .. 6)  served  looked  shoe    call(door)

const TWICE := 6.0               ## seconds between the two meows
const NEAR := 1.2                ## metres from the cat to the door
const DECIDES := 7.0             ## seconds that Robin waits for the cat
const WORTH := [20, 30, 45, 70, 70, 70]
const COMES := ["Coming, COMING.", "Yes yes. On my WAY.", "The door. OF COURSE.", "Again. I am coming AGAIN.", "At your SERVICE.", "Hm."]
const OPENS := ["There you GO, sweetheart.", "Here. It is OPEN.", "OPEN. In you go.", "This time it STAYS open.", "Your DOOR.", "I am the DOOR now."]
const LOOKED := ["NO? All right. Take your TIME.", "But you ASKED.", "It is a ROOM. With a FLOOR.", "That is my SHOE. This door stays OPEN.", "Very good. The DOOR will be here.", "Doors do not ask WHY."]
const THANKS := ["You are WELCOME.", "THROUGH! You went THROUGH!", "See? That is what a door is FOR."]
const HOW := ["%s?! HOW?!", "That door was SHUT.", "I shut that. I SHUT that.", "You are not a cat. You are a PUDDLE."]
const WET := ["%s?! HOW?!", "I am in the SHOWER! How did you get IN?!"]
const HALF := ["Is that ALL of you?", "There is HALF a cat in here.", "Where is the REST?"]
const NOT_NOW := {&"shower": "I am in the SHOWER!", &"bath_day": "NOT now!"}
const WHO := &"shoe"

static var now: DoorService

var stage := 0
var served := 0
var looked := 0
var shoe: Prop

var _last := -99.0
var _last_door: Door
var _shoe_door: Door
var _shoe_at := Vector3.ZERO
var _shoe_side := 1.0
var _hand: Node3D
var _on := Vector3.ZERO
var _leaf: Door                  ## the hand of Robin is on this one
var _words := -99.0
var _seen_door: Door             ## Robin has opened it, and the cat makes up its mind
var _sill := 0.0                 ## seconds that it was on the sill


static func steps() -> Array:
	return [{"at": 744, "name": "Hiring a butler", "run": func() -> void: World.stage.add_child(DoorService.new())}]


static func _play(s: MindScene) -> void: if now: await now._serve(s)


func _init() -> void:
	name = "DoorService"
	now = self


func _ready() -> void:
	HumanMind.add_scene(&"door_service", DoorService._play)
	_hand = Node3D.new()
	_hand.top_level = true
	add_child(_hand)
	if World.sim: (World.sim as Sim).keepers["door_service"] = self
	Bus.cat_meowed.connect(_on_meow)
	Bus.morning.connect(func(_d: int) -> void:
		stage = 0
		_take_shoe(false))
	var c := World.cat as Cat
	if c == null: return
	c.squeeze.ended.connect(func(d: Door, through: bool) -> void: if through and d: _see.call_deferred(d, HOW))
	c.squeeze.halfway.connect(func(d: Door) -> void: _see(d, HALF))


func _exit_tree() -> void: if now == self: now = null


func pack() -> Dictionary: return {"stage": stage}
func unpack(d: Dictionary) -> void:
	stage = clampi(int(d.get("stage", 0)), 0, 6)
	_take_shoe(false)


# =====================================================================  the cat asks

func _on_meow(_kind: StringName, pos: Vector3) -> void:
	if World.state != &"playing": return
	var d := door_at(pos)
	if d == null: return
	var t := World._time
	var again := d == _last_door and t - _last < TWICE
	_last_door = d
	_last = -99.0 if again else t
	if again: call_robin(d)


## The shut inner door before which this place is.
func door_at(pos: Vector3) -> Door:
	var h := World.house as House
	if h == null or pos.y > 0.9: return null
	var best: Door = null
	var least := NEAR
	for d: Door in h.doors.values():
		if d.title == &"front" or d.angle > 0.15: continue
		var p := d.beside(pos)
		var off := Vector2(maxf(maxf(-p.x, p.x - d.wide), 0.0), p.y).length()
		if off >= least or Plan.room_at(pos) != Plan.room_at(d.place(d.wide * 0.5, signf(p.y) * 0.4)): continue
		least = off
		best = d
	return best


func call_robin(d: Door) -> bool:
	var r := World.human as Human
	if r == null or r.mind == null: return false
	if r.motion.face.asleep or r.motion.posture == &"lie": return false
	var id: StringName = r.mind.scene.id if r.mind.scene else &""
	if NOT_NOW.has(id):
		r.say(NOT_NOW[id], &"annoyed")
		return false
	r.mind.want(&"door_service", HumanMind.REACT, d, 25.0)
	return true


# =====================================================================  Robin

func _serve(s: MindScene) -> void:
	var d := s.about as Door
	if not is_instance_valid(d) or not d.is_shut(): return
	s.most = 75.0
	var n := mini(stage, 5)
	var r := s.human
	var acts := s.mind.acts
	r.say(COMES[n], &"calm" if n < 2 else &"sigh")
	var inside := Plan.room_at(r.global_position) == StringName(Plan.OPENINGS[d.title].into)
	var place := d.place(d.wide * 0.58, -0.50)
	if inside:
		var trip := HumanTrip.new(r, r.global_position)
		place = trip.pull_place(d, 0.0)
		trip.end()
	place.y = r.global_position.y
	var handle := d.place(d.wide * 0.7, 0.0)
	if not await s.go(Transform3D(Basis(Vector3.UP, atan2(place.x - handle.x, place.z - handle.z)), place), &"hurry" if n < 3 else &"tired" if n == 3 else &"walk"):
		if s.over: return
		if r.global_position.distance_to(Vector3(handle.x, r.global_position.y, handle.z)) > 1.3:
			await s.play(&"hips", 1.5)
			return
	if World.args.has("trace"): print("    at the door: over %s, %.2f, %s" % [s.over, d.angle, d.beside(r.global_position)])
	if s.over or d.angle > 0.5: return
	await s.face(handle)
	if s.over: return
	if acts.door == d: acts._unlock(false)
	d.locked = false
	var c := World.cat as Cat
	var from := signf(d.beside(c.global_position).y)
	# the hand on the lever, and the leaf goes
	_leaf = d
	_on = Vector3(d.wide - 0.112, HumanTrip.LEVER, HumanTrip._face(d, inside, 0.045))
	_follow()
	r.look(_hand)
	r.reach("r", _hand, &"ahead")
	r.grip("r", 0.6)
	await s.wait(0.6)
	if s.over: return _let_go(r)
	s.sound(&"door_latch", _hand.global_position, -6.0)
	var trip2 := HumanTrip.new(r, r.global_position)
	if trip2.cat_in_leaf(d, deg_to_rad(88.0)):
		r.say("Mind your PAWS.", &"calm")
		await s.until(func() -> bool: return not trip2.cat_in_leaf(d, deg_to_rad(88.0)), 3.5)
	trip2.end()
	if s.over: return _let_go(r)
	d.open_to(92.0, 1.3)
	_sill = 0.0
	_seen_door = d
	await s.until(func() -> bool: return d.angle > (1.15 if inside else 0.75), 3.0)
	_let_go(r)
	if s.over: return
	served += 1
	r.say(OPENS[n], &"happy" if n == 0 else &"calm")
	if not inside: await _step_aside(s, d)
	if s.over: return
	r.look(c)
	if n == 4: await _bow(s)
	# the cat thinks about it
	var end := s.mind.time + DECIDES
	var went := func() -> bool: return d.beside(c.global_position).y * from < -0.42 and absf(d.beside(c.global_position).x - d.wide * 0.5) < 1.6
	var decided := func() -> bool:
		var p := d.beside(c.global_position)
		return _sill > 0.5 and p.y * from > 0.7 or went.call()
	while not s.over and s.mind.time < end and not decided.call(): await s.wait(0.05)
	_seen_door = null
	if s.over: return
	if went.call():
		s.mind.gain(0.05)
		await s.wait(r.say(THANKS[served % THANKS.size()], &"happy"))
		return
	looked += 1
	stage = mini(stage + 1, 6)
	Bus.trick.emit(&"butler", "Just looking", WORTH[n], d.place(d.wide * 0.5, 0.0) + Vector3.UP * 0.2)
	Bus.moment.emit(0.4 + 0.08 * n, c.global_position)
	await _despair(s, d, n)


func _despair(s: MindScene, d: Door, n: int) -> void:
	var r := s.human
	match n:
		0: await s.wait(r.say(LOOKED[0], &"calm"))
		1:
			r.play(&"hips")
			await s.wait(r.say(LOOKED[1], &"sad") + 0.4)
			r.stop_play()
		2:
			r.play(&"point", d.place(d.wide * 0.5, 0.9) + Vector3.UP * 0.05)
			await s.wait(r.say(LOOKED[2], &"annoyed") + 0.6)
			r.stop_play()
		3:
			_put_shoe(d, signf(d.beside(r.global_position).y))
			await s.wait(r.say(LOOKED[3], &"annoyed"))
			if s.over: return
			r.motion.falls.sit_down(true)
			Sfx.play(&"sigh", r.motion.head_at())
			await s.wait(3.0)
			if not s.over: await s.wait(r.say("I have a DEGREE.", &"sad") + 3.0)
			if not s.over: await s.order(r.stand, 6.0)
			return                               # the door stays open, the shoe says so
		4: await s.wait(r.say(LOOKED[4], &"calm"))
		_:
			r.play(&"hips")
			await s.wait(r.say(LOOKED[5], &"sigh") + 2.0)
			r.stop_play()
	if s.over: return
	r.look(null)
	await _shut(s, d)


## With a sigh, or without one. The hand goes along as far as it reaches.
func _shut(s: MindScene, d: Door) -> void:
	var r := s.human
	var inside := d.beside(r.global_position).y > 0.0
	if not inside:
		var p := d.place(d.wide * 0.45, -0.34)
		await s.go(Vector3(p.x, r.global_position.y, p.z))
	if s.over: return
	await s.face(d.pose_at(d.angle) * Vector3(d.wide * 0.8, 0.0, 0.0))
	if s.over: return
	_leaf = d
	_on = Vector3(d.wide - 0.05, 1.05, HumanTrip._face(d, true, 0.03) if inside else HumanTrip._face(d, false, 0.03))
	_follow()
	r.reach("r", _hand, &"ahead")
	await s.wait(0.5)
	if s.over: return _let_go(r)
	var trip := HumanTrip.new(r, r.global_position)
	var free := func() -> bool: return not trip.cat_in_leaf(d, 0.0)
	if not free.call():
		r.say("In, or OUT?", &"calm")
		await s.until(free, 5.0)
	var may: bool = free.call()
	trip.end()
	if s.over or not may: return _let_go(r)          # it stays open then. Robin has given up
	d.open_to(0.0, 1.3)
	await s.until(func() -> bool: return d.angle < 0.5, 3.0)
	_let_go(r)
	await s.until(d.is_shut, 2.0)


## Out of the doorway, beside its frame.
func _step_aside(s: MindScene, d: Door) -> void:
	var best := Vector3.INF
	var least := INF
	for x: float in [-0.42, -0.55, d.wide + 0.42, d.wide + 0.55]:
		for y: float in [-0.45, -0.62]:
			var p := d.place(x, y)
			p.y = s.human.global_position.y
			if s.human.map and not s.human.map.can_stand(p): continue
			var far := p.distance_to(s.human.global_position)
			if far < least:
				least = far
				best = p
	if best == Vector3.INF: return
	await s.go(best)
	if not s.over: await s.face(d.place(d.wide * 0.5, -0.4))


func _bow(s: MindScene) -> void:
	await s.order(s.human.crouch.bind(52.0, 0.05), 3.0)
	await s.wait(0.9)
	if not s.over: await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)


func _follow() -> void: if is_instance_valid(_leaf): _hand.global_position = _leaf.pose_at(_leaf.angle) * _on


func _let_go(r: Human) -> void:
	_leaf = null
	r.let_go("r")


# =====================================================================  the shoe

func _put_shoe(d: Door, side: float) -> void:
	_take_shoe(false)
	if World.props == null: return
	var p := d.pose_at(d.angle) * Vector3(d.wide - 0.12, 0.0, 0.0)
	var out := d.pose_at(d.angle).basis.z
	# on the side to which the leaf would fall shut
	var shut_ := d.place(d.wide * 0.6, 0.0) - p
	out = Vector3(out.x, 0.0, out.z).normalized() * signf(out.dot(shut_))
	_shoe_at = Vector3(p.x, d.global_position.y + 0.03, p.z) + out * 0.10
	shoe = Props.make(&"slipper", Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), _shoe_at), {"title": "shoe", "size": Vector3(0.095, 0.075, 0.27), "color": Color(0.16, 0.12, 0.10)}, false)
	_shoe_door = d
	_shoe_side = side
	d.hold(WHO)
	Sfx.impact(&"wood", &"wood", 1.0, _shoe_at, 0.2)


func _take_shoe(falls_shut: bool) -> void:
	var d := _shoe_door
	_shoe_door = null
	if is_instance_valid(d):
		d.release(WHO)
		if falls_shut: d.open_to(0.0, 0.8)
	if not falls_shut and is_instance_valid(shoe) and not shoe.carried: shoe.queue_free()
	shoe = null


func _physics_process(dt: float) -> void:
	_follow()
	if is_instance_valid(_seen_door) and World.cat:
		var q := _seen_door.beside(World.cat.global_position)
		if absf(q.y) < 0.55 and q.x > -0.1 and q.x < _seen_door.wide + 0.1: _sill += dt
	if _shoe_door == null: return
	if not is_instance_valid(shoe) or not is_instance_valid(_shoe_door):
		_take_shoe(true)
		return
	if shoe.carried or Vector2(shoe.global_position.x - _shoe_at.x, shoe.global_position.z - _shoe_at.z).length() > 0.16:
		var at := shoe.global_position
		_take_shoe(true)
		Bus.trick.emit(&"shoe", "Nobody needs a shoe", 35, at)
		Bus.moment.emit(0.6, at)


# =====================================================================  a cat below the door

func _see(d: Door, list: Array) -> void:
	var r := World.human as Human
	var c := World.cat as Cat
	if r == null or c == null or d == null or r.motion.face.asleep or World._time - _words < 14.0: return
	var room := Plan.room_at(c.squeeze.door.place(0.4, 0.0) + c.squeeze.way * 0.5) if c.squeeze.door else Plan.room_at(c.global_position)
	if room != Plan.room_at(r.global_position): return
	var wet := r.mind != null and r.mind.scene != null and r.mind.scene.id == &"shower"
	if not wet and not r.sees(c, 5.0): return
	_words = World._time
	if wet and list == HOW: list = WET
	var line: String = list[randi() % list.size()]
	if list == HOW and r.mind and r.mind.acts.door == d: line = "I carried you OUT. I LOCKED that."
	if r.mind and r.mind.acts.door == d: r.mind.acts._unlock(false)
	if line.contains("%"): line = line % (r.mind.cat_name if r.mind else "Smokey").to_upper()
	if not wet and r.motion.posture == &"stand": r.play(&"flinch")
	Sfx.play(&"gasp", r.motion.head_at())
	r.say(line, &"surprised")
	if list != HALF: Bus.trick.emit(&"how", "How?!", 25, c.global_position)

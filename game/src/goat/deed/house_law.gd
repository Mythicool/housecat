class_name HouseLaw
extends Node
## The law of the house. What belongs to the cat is not used by anybody else while the cat is near, and Robin knows it by heart.
## MindScene.use() asks here before Robin goes to one of their places (World.scenes["house_law"]), so every scene keeps the law, also those of other modules.
##   a seat         Robin nearly sits down, remembers, and works on the floor beside the own chair, reads before the own armchair, eats standing, sleeps on the edge of the bed
##   anything else  a small bow: "May I use YOUR STOVE?"
##   nobody there   Robin sits down in secret, and jumps up when the cat comes in
## However it is done, Robin gets there, the hands find their work, and the day goes on.

## station -> how: floor stand or edge, to: where on the floor, look: what Robin looks at from there. The nearest free place counts, furniture moves now and then
const SEATS := {
	&"desk": {"how": &"floor", "to": Vector3(5.92, 0.0, -3.42), "look": Vector3(4.98, 0.0, -4.20)},
	&"sofa": {"how": &"floor", "to": Vector3(-2.80, 0.0, 1.98), "look": Vector3(-1.05, 0.0, -0.50)},
	&"armchair": {"how": &"floor", "to": Vector3(-5.30, 0.0, 2.86), "look": Vector3(-6.30, 0.0, 3.14)},
	&"table": {"how": &"stand", "to": Vector3(-6.15, 0.0, -2.09), "look": Vector3(-5.80, 0.0, -2.80)},
	&"window": {"how": &"stand", "to": Vector3(-1.95, 0.0, 3.86), "look": Vector3(-1.95, 0.0, 6.00)},
	&"piano": {"how": &"stand", "to": Vector3(-5.24, 0.0, 0.06), "look": Vector3(-5.24, 0.0, -1.00)},
	&"bed": {"how": &"edge"},
}
## For a scene that is no part of the day (a letter, an order that has to be stopped) Robin does not make themselves at home on the floor
const QUICK := {&"desk": {"how": &"stand", "to": Vector3(5.66, 0.0, -3.88), "look": Vector3(5.02, 0.0, -4.70)}}
const MINE := {                  ## what Robin says when they see whose it is. Only the words in capitals can be read
	&"desk": ["Of course. YOUR CHAIR.", "I WORK on the FLOOR now. The FLOOR is GOOD.", "My BACK? My back is FINE."],
	&"sofa": ["YOUR SOFA. I have a RUG.", "The FLOOR has the better VIEW.", "Who NEEDS a SOFA?"],
	&"armchair": ["No no. You WERE here first.", "I READ on the FLOOR. Like a STUDENT."],
	&"table": ["I EAT STANDING. STANDING is HEALTHY.", "A CHAIR? For ME? Oh no."],
	&"window": ["I can SEE from HERE.", "YOUR WINDOW. YOUR BIRDS."],
	&"piano": ["YOUR STOOL. MY TWO KEYS.", "I only need the HIGH ones."],
	&"bed": ["I only need the EDGE.", "ONE LEG. There is room for ONE LEG."],
}
const MAY := ["May I use %s?", "With your PERMISSION. %s.", "Only ONE minute at %s.", "Is %s FREE?"]
const SECRET := ["It is AWAY. QUICK.", "Nobody SAW that.", "ONE minute. ONE."]
const CAUGHT := ["I was only WARMING it!", "I did NOT SIT. I FELL.", "I was TESTING it. For YOU.", "It is CLEAN now. I SAT it clean."]
const SINCE := ["Oh. It is YOURS now? Since WHEN?", "YOURS. Yes. SORRY. I am going.", "But I am SITTING... I am NOT sitting."]
const FAR := 7.0
const CAUGHT_WORTH := 25

static var now: HouseLaw

var deed: Deed
var always := false              ## tests: the law counts wherever the cat is
var things: LawThings
var told := {}                   ## what was said today: a name of a thing or a place -> how often
var evicted := {}                ## who had to get up today
var _robin: Human
var _at: StringName = &""        ## the place that Robin has asked for last
var _sits: StringName = &""      ## Robin sits on this thing of the cat in secret
var _for: MindScene              ## the scene that sits on the floor or eats standing now
var _tick := 0


func _init(of: Deed) -> void:
	deed = of
	name = "HouseLaw"
	now = self


func _ready() -> void:
	_robin = World.human as Human                # their mind wakes up later than this
	if _robin == null:
		set_physics_process(false)
		return
	things = LawThings.new(_robin)
	add_child(things)
	World.scenes[&"house_law"] = ask
	HumanMind.add_scene(&"deed_up", _up)
	deed.taken.connect(_on_taken)
	Bus.morning.connect(func(_d: int) -> void: new_day())


func _exit_tree() -> void:
	if now != self: return
	now = null
	if World.scenes.get(&"house_law") == ask: World.scenes.erase(&"house_law")


## Nobody has said anything yet, and the laptop is back in its drawer. Also when another life is opened.
func new_day() -> void:
	told.clear()
	evicted.clear()
	_sits = &""
	if things: things.tidy()


func cat() -> Cat: return World.cat as Cat


## Is the cat there, so that it would see who uses the thing? from: the middle of that thing or place.
func is_near(from: Vector3) -> bool:
	var c := cat()
	if always: return true
	if c == null: return false
	var far := Vector2(c.global_position.x - from.x, c.global_position.z - from.z).length()
	return far < 2.2 or far < FAR and Plan.room_at(c.global_position) == Plan.room_at(from)


static func place_of(station: StringName) -> Vector3: return (Plan.stations[station].at as Transform3D).origin


# =====================================================================  the law

## Called by MindScene.use(). null: nobody objects, Robin uses the place as always. Else: did Robin get there in another way?
func ask(s: MindScene, station: StringName, how: StringName) -> Variant:
	_at = station
	_sits = &""
	# Escaping the vacuum needs a seat above the floor.
	if s.id == &"robot_rage": return null
	var id := deed.owner_of(station)
	if id == &"": return null
	if not SEATS.has(station): return await _with_a_bow(s, id, station, how)
	if not is_near(place_of(station)): return await _in_secret(s, id, station, how)
	var way: Dictionary = QUICK[station] if s.level != HumanMind.DAY and QUICK.has(station) else SEATS[station]
	s.other = way.how
	if World.args.has("trace"): print("    the law: %s belongs to the cat, %s" % [id, way.how])
	match way.how:
		&"floor": return await _on_the_floor(s, station, way, how)
		&"edge": return await _on_the_edge(s, how)
	return await _on_two_feet(s, station, way, how)


## Robin has nearly sat down, and then they remember. Once a day at each place, then they know it.
func _nearly(s: MindScene, station: StringName, how: StringName) -> void:
	var known := StringName("nearly:" + station)
	if s.again or told.has(known) or not await s.go(station, how) or s.over: return
	told[known] = 1
	var r := s.human
	await s.order(r.crouch.bind(16.0, 0.42), 1.4)
	if s.over: return
	s.look(cat())
	s.mood(&"oh")
	await s.wait(0.45)
	if s.over: return
	r.say(_line(station, MINE[station]), &"calm")
	await s.order(r.crouch.bind(0.0, 0.0), 2.0)
	s.mood(&"happy")
	await s.wait(0.5)


func _on_the_floor(s: MindScene, station: StringName, way: Dictionary, how: StringName) -> bool:
	var r := s.human
	var at := free_place(way)
	if not (r.motion.posture == &"floor" and r.global_position.distance_to(at.origin) < FloorSeat.NEAR):
		await _nearly(s, station, how)
		if s.over: return false
		if station == &"desk" and not things.lies_at(at.origin): await _take_laptop(s)
		if s.over: return false
		if not await s.order(FloorSeat.sit.bind(r, at, how), 45.0):
			return not s.over and await s.go(at.origin, how)          # then Robin stands there. It goes on
	_for = s
	s.arrived()
	if station == &"desk": things.laptop(LawThings.LAP)
	s.look(cat())
	await s.wait(0.6)
	s.look(null)
	return not s.over


## The old one lies on the desk, behind the new one.
func _take_laptop(s: MindScene) -> void:
	var r := s.human
	r.reach("l", r.global_transform * Vector3(-0.30, 0.86, 0.30), &"side")
	await s.wait(0.55)
	if s.over: return
	r.let_go("l")
	_for = s                                     # whoever is called away now puts it down
	things.laptop(LawThings.ARM)


func _on_two_feet(s: MindScene, station: StringName, way: Dictionary, how: StringName) -> bool:
	await _nearly(s, station, how)
	if s.over or not await s.go(free_place(way), how) or s.over: return false
	_for = s
	s.arrived()
	match station:
		&"table":
			things.dinner(true)
			s.instead = _eat
			s.human.reach("l", things.before("l"), &"up")
			await s.wait(0.6)
		&"piano": await s.order(s.human.crouch.bind(27.0, 0.12), 2.0)
		&"desk": await s.order(s.human.crouch.bind(20.0, 0.10), 2.0)
	return not s.over


## The edge is free. It is always free.
func _on_the_edge(s: MindScene, how: StringName) -> bool:
	var r := s.human
	if not await s.order(r.use.bind(&"bed_edge", how), 55.0) or s.over: return false
	if not s.again:
		s.look(cat())
		await s.wait(r.say(_line(&"bed", MINE[&"bed"]), &"sleepy") + 0.2)
		if s.over: return false
	return await s.order(r.lie.bind(edge(), INF), 14.0)


## Where the hips are of somebody who only gets the edge.
static func edge() -> Transform3D:
	var bed := (Plan.stations[&"bed"].at as Transform3D).orthonormalized()
	var side := signf((bed.affine_inverse() * place_of(&"bed_edge")).x)
	return Transform3D(bed.basis, bed * Vector3(0.54 * side, 0.0, 0.0))


## A stove is a stove. But one asks.
func _with_a_bow(s: MindScene, id: StringName, station: StringName, how: StringName) -> bool:
	var r := s.human
	if not await s.order(r.use.bind(station, how), 55.0) or s.over: return false
	s.arrived()
	if s.again or told.has(id) or not is_near(place_of(station)) or r.motion.posture != &"stand" or not s.mind.cool(&"deed_bow", 45.0): return true
	told[id] = 1
	s.look(cat())
	r.say(MAY[told.size() % MAY.size()] % ("YOUR " + Belongings.title(id).trim_prefix("the ").to_upper()), &"calm")
	await bow(s, 34.0)
	return not s.over


static func bow(s: MindScene, deep := 44.0) -> void:
	await s.order(s.human.crouch.bind(deep, 0.05), 2.5)
	await s.wait(0.55)
	if not s.over: await s.order(s.human.crouch.bind(0.0, 0.0), 2.5)


## The cat is not here. Robin looks round, and sits down.
func _in_secret(s: MindScene, id: StringName, station: StringName, how: StringName) -> bool:
	var r := s.human
	if not s.again and s.level == HumanMind.DAY and SEATS[station].how != &"edge" and not told.has(StringName("secret:" + station)) and await s.go(station, how):
		told[StringName("secret:" + station)] = 1
		var x := r.global_transform
		s.look(x * Vector3(-2.0, 1.5, -0.8))
		await s.wait(0.65)
		s.look(x * Vector3(2.0, 1.5, -0.8))
		await s.wait(0.65)
		if s.over: return false
		s.look(null)
		r.say(_line(&"secret", SECRET), &"whisper")
	if not await s.order(r.use.bind(station, how), 55.0): return false
	_sits = id
	return true


## The lines of one place take turns.
func _line(of: StringName, list: Array) -> String:
	var n := int(told.get(StringName("line:" + of), randi() % list.size() if not always else 0))
	told[StringName("line:" + of)] = n + 1
	return list[n % list.size()]


# =====================================================================  up again

## The cat has just rubbed its cheek on what Robin sits on.
func _on_taken(id: StringName, _first: bool) -> void:
	if _robin.mind == null or _robin.motion.posture != &"sit" or not Belongings.of_station(_at).has(id) or not SEATS.has(_at): return
	_sits = &""
	_robin.mind.want(&"deed_up", HumanMind.REACT, {"what": cat(), "why": &"taken", "id": id}, 4.0)


func _physics_process(_dt: float) -> void:
	var r := _robin
	if _for and _for.over:                       # whatever ended it: the plate is gone, and the laptop stays on the floor
		_for = null
		things.clear()
	if r.motion.posture == &"floor" and _for: r.fall._idle = 0.0              # nobody gets up by themselves here
	_tick += 1
	if _tick % 12 != 0 or _sits == &"": return
	if r.motion.posture != &"sit" or not deed.owns(_sits):
		_sits = &""
		return
	if r.busy() or not is_near(r.global_position) or not r.sees(cat(), 6.0): return
	var id := _sits
	_sits = &""
	r.mind.want(&"deed_up", HumanMind.REACT, {"what": cat(), "why": &"caught", "id": id}, 4.0)


## Up, as if the seat were hot.
func _up(s: MindScene) -> void:
	var r := s.human
	var caught: bool = s.about.why == &"caught"
	var id: StringName = s.about.id
	s.most = 14.0
	s.look(cat())
	s.mood(&"oh")
	s.sound(&"gasp")
	r.say(_line(s.about.why, CAUGHT if caught else SINCE), &"surprised")
	await s.order(r.stand, 5.0)
	if s.over: return
	if not evicted.has(id):
		evicted[id] = 1
		Bus.trick.emit(&"evict", "Eviction notice", CAUGHT_WORTH, r.global_position + Vector3.UP * 0.6)
	s.look(cat())
	await bow(s)
	s.mind.gain(0.03)


# =====================================================================  a dinner on two feet

## One bite. Called again and again by MindDay.eat().
func _eat(s: MindScene) -> void:
	var r := s.human
	if things.plate == null: things.dinner(true)
	r.reach("l", things.before("l"), &"up")
	s.look(things.plate_at())
	r.reach("r", things.plate_at() + r.global_basis * Vector3(0.09, 0.07, 0.06), &"down")
	await s.wait(0.75)
	if s.over: return
	s.sound(&"cutlery", things.plate_at(), -10.0)
	things.bite()
	await s.wait(0.2)
	if s.over: return
	var chin := r.motion.head_at() + r.global_basis * Vector3(0.10, -0.10, -0.20)
	r.reach("r", chin, &"side")
	s.look(cat() if randf() < 0.5 else null)
	await s.wait(0.8)
	s.sound(&"chew", null, -8.0)
	await s.wait(0.9)


# =====================================================================  where there is room

## The nearest place to the one that was meant on which Robin can stand, looking the right way.
func free_place(way: Dictionary) -> Transform3D:
	var to: Vector3 = way.to
	var at: Vector3 = to
	if _robin.map:
		var best := _robin.map.near(to, 1.0)
		if best != Vector3.INF: at = best
	var d: Vector3 = way.look - at
	return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), Vector3(at.x, 0.0, at.z))

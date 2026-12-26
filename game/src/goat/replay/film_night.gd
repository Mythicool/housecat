class_name FilmNight
extends Node
## The evening: Robin sits down on the sofa with a slice of toast and looks at what the cameras have seen (Television, the other channel). First it is funny. Then it stops being funny, and the head turns to the cat.
## The cat can sit down before the picture, switch it off (once Robin takes it for an accident), or have turned the cameras to the wall in the afternoon.
##   FilmNight.me.over     signal: the evening is over, how: watched, given_up, empty        FilmNight.me.seen_tonight     films that Robin has seen, and reactions in the order in which they came (for the tests)

signal over(how: StringName)

const HALF := 0.5                ## evidence: that much of the points of the crime once more

static var me: FilmNight

var seen_tonight: Array[StringName] = []
var given_up := 0                ## how often the cat has switched it off this evening
var _tries := 0
var _day := 0
var _next := 0.0
var _in_front := false
var _bites := 0


static func steps() -> Array:
	return [{"at": 764, "name": "Keeping the evening free", "run": func() -> void:
			if PetCams.me == null or Television.now == null: return
			HumanMind.add_scene(&"film_night", _scene)
			World.stage.add_child(FilmNight.new())}]


static func _scene(s: MindScene) -> void: if is_instance_valid(me): await me.run(s)


func _init() -> void:
	name = "FilmNight"
	me = self


func _exit_tree() -> void:
	if me == self: me = null


func _ready() -> void:
	Bus.spells_end.connect(func(why: StringName) -> void:
		if why in [&"title", &"sleep", &"quit"] and Television.now: Television.now.stop_films())


func _mind() -> HumanMind: return World.human.get("mind") as HumanMind if World.human else null


## Twice a second: Robin sits before the television, and there is something that they have not seen.
func _process(dt: float) -> void:
	_next -= dt
	if _next > 0.0: return
	_next = 0.5
	var c := PetCams.me
	var mind := _mind()
	if c == null or mind == null or World.state != &"playing" or World.clock == null: return
	var day: int = World.clock.day
	if _day != day:
		_day = day
		_tries = 0
		given_up = 0
		seen_tonight.clear()
	if c.shown_day == day or World.clock.speed > 2.5 or mind.scene == null or mind.scene.id != &"watch" or not mind.human.motion.posture in [&"sit", &"floor"]: return          # on the floor when the sofa belongs to the cat
	if Television.now.film: return                 # the cat looks at them itself
	mind.want(&"film_night", HumanMind.SMALL, World.cat, 4.0)


func _new_ones() -> Array: return PetCams.me.reel().filter(func(f: Film) -> bool: return not f.seen and f.day == World.clock.day)


## Robin says something. Only the words in capitals are for the cat.
func _tell(s: MindScene, line: String, how: StringName, wait_for := true) -> void:
	if s.over: return
	var long := s.human.say(line, how)
	if wait_for: await s.wait(long + 0.15)


func run(s: MindScene) -> void:
	var tv := Television.now
	s.most = 170.0
	_tries += 1
	await s.use(&"sofa")
	if s.over or tv == null: return
	var list := _new_ones()
	if list.is_empty():
		var some := PetCams.me.films.any(func(f: Film) -> bool: return f.seen)      # broken off after the last one
		if not some: await _nothing(s)
		if not s.over: _done(&"watched" if some else &"empty")
		return
	s.mind.things.give(&"toast", 1)
	_bites = 0
	_in_front = false
	s.look(tv.global_position)
	s.mood(&"happy")
	if _tries == 1: await _tell(s, "So. What did you do ALL DAY?", &"happy")
	if s.over: return
	var how := &"watched"
	tv.show_films(list, &"human")
	var last: Film
	while not s.over:
		if tv.film == null:
			if last != null and last == list.back() and last.seen: break
			how = await _switched_off(s, tv)       # somebody has a paw on the remote control
			if how != &"watched" or s.over: break
			var rest := _new_ones()
			if rest.is_empty(): break
			list = rest
			tv.show_films(list, &"human")
			continue
		if tv.film == last:
			await s.wait(0.1)
			continue
		last = tv.film
		await _watch(s, tv, last, list.size() > 1 and last == list.back())
	if tv.film and tv.viewer == &"human": tv.stop_films()          # also when the scene was broken off
	if s.over: return
	_done(how)
	s.mind.things.give(&"", 1)
	if how == &"watched":
		tv.switch(true, &"human")
		s.mood(&"happy")
		s.look(World.cat)
		await s.wait(1.4)
		s.sound(&"sigh")
		s.mind.gain(0.04)


func _done(how: StringName) -> void:
	PetCams.me.shown_day = World.clock.day
	over.emit(how)


## One film from its first picture to the word about it.
func _watch(s: MindScene, tv: Television, f: Film, greatest: bool) -> void:
	tv.hold = true
	s.look(tv.global_position)
	if f.kind != &"slip": _bite(s)
	await s.until(func() -> bool:
		_block(s, tv)
		return tv.film != f or tv.stage == &"still" and tv.still_for > 0.75, 8.0)
	if s.over or tv.film != f: return
	if _in_front: await s.until(func() -> bool: return not tv.hidden_by_cat() or tv.film != f, 6.0)
	if s.over or tv.film != f: return
	f.seen = true
	if f.kind == &"slip": await _own_fall(s)
	elif not f.secret().is_empty(): await _evidence(s, f)
	else:
		match f.kind:
			&"nose": await _nose(s)
			&"wall": await _wall(s)
			&"fall": await _last_flight(s)
			_: await _funny(s, greatest)
	if is_instance_valid(tv) and tv.film == f: tv.hold = false
	if not s.over: s.look(tv.global_position)


func _note(what: StringName) -> void: seen_tonight.append(what)


## The head turns to the cat, slowly, and stays there.
func _slowly_to_cat(s: MindScene, seconds: float) -> void:
	s.human.stop_play()
	s.mood(&"rest")
	await s.wait(0.55)
	s.look(World.cat)
	await s.wait(seconds)


func _bite(s: MindScene) -> void:
	if s.over or s.mind.things.holds(1) != &"toast": return
	s.play(&"drink")
	await s.wait(2.1)
	if s.over or s.mind.things.holds(1) != &"toast": return
	_bites += 1
	s.sound(&"chew", null, -6.0)
	var m := s.mind.things._hand[1] as MeshInstance3D
	if _bites >= 5: s.mind.things.give(&"", 1)
	elif is_instance_valid(m): m.scale *= Vector3(0.86, 1.0, 0.80)


func _funny(s: MindScene, greatest: bool) -> void:
	_note(&"laugh")
	s.play(&"laugh")
	s.sound(&"laugh")
	await s.wait(1.9)
	if s.over: return
	await _slowly_to_cat(s, 1.5 if greatest else 0.9)
	if greatest: await _tell(s, "How?", &"calm")
	s.mind.gain(0.02)


func _nose(s: MindScene) -> void:
	_note(&"nose")
	s.mood(&"laugh")
	await _tell(s, "Hello, NOSE.", &"happy")
	s.mind.gain(0.05)


func _wall(s: MindScene) -> void:
	_note(&"wall")
	await s.wait(1.2)
	await _tell(s, "That is a wall.", &"calm")
	await _slowly_to_cat(s, 1.0)
	await _tell(s, "WHY is that a wall?", &"calm")


func _last_flight(s: MindScene) -> void:
	_note(&"fall")
	s.mood(&"oh")
	await s.wait(0.9)
	await _slowly_to_cat(s, 1.2)
	await _tell(s, "That was the CAMERA.", &"sigh")


## The film that nobody was to see.
func _own_fall(s: MindScene) -> void:
	_note(&"own_fall")
	s.human.stop_play()
	s.mood(&"oh")
	await s.wait(0.8)
	await _tell(s, "Delete that.", &"calm")
	s.look(World.cat)
	await s.wait(0.7)
	if s.over: return
	s.play(&"facepalm")
	await _tell(s, "DELETE that!", &"scold")
	s.human.stop_play()


## Until now nobody knew who it was.
func _evidence(s: MindScene, f: Film) -> void:
	_note(&"evidence")
	s.human.stop_play()
	s.mood(&"oh")
	Bus.moment.emit(0.45, Television.now.global_position)
	await s.wait(0.9)
	if s.over: return
	var sum := 0
	for x: Dictionary in f.crimes: if not x.seen:
		x.seen = true
		sum += int(x.points)
	Bus.trick.emit(&"evidence", "Evidence", maxi(roundi(sum * HALF), 5), Television.now.global_position)
	s.mind.lose(0.06)
	await _slowly_to_cat(s, 1.3)
	s.mood(&"angry")
	await _tell(s, "It was YOU!", &"scold")
	s.tell(&"scold")


## The cat sits in the picture.
func _block(s: MindScene, tv: Television) -> void:
	var now := tv.hidden_by_cat()
	if now == _in_front: return
	_in_front = now
	if not now or s.over: return
	s.look(World.cat)
	if seen_tonight.has(&"down_in_front"): return
	_note(&"down_in_front")
	_tell(s, "I can not see through a CAT.", &"sigh", false)
	Bus.trick.emit(&"in_the_way", "In the picture", 20, World.cat.global_position)


## The first time Robin takes it for an accident.
func _switched_off(s: MindScene, tv: Television) -> StringName:
	given_up += 1
	s.human.stop_play()
	s.mood(&"oh" if given_up == 1 else &"rest")
	await s.wait(0.7)
	await _slowly_to_cat(s, 1.1)
	if s.over: return &"watched"
	if given_up == 1:
		_note(&"again")
		await _tell(s, "No. Again.", &"calm")
		if not tv.is_on and not s.over: Sfx.play(&"switch", s.human.motion.hand_at(1), -4.0)
		return &"watched"
	_note(&"given_up")
	Bus.trick.emit(&"no_evidence", "Nothing to see here", 40, tv.global_position)
	await _tell(s, "FINE. I do not want to know.", &"sigh")
	return &"given_up"


## Three cameras, and not one picture.
func _nothing(s: MindScene) -> void:
	_note(&"nothing")
	s.mind.things.give(&"phone", 1)
	s.play(&"phone")
	await s.wait(3.0)
	s.human.stop_play()
	await _slowly_to_cat(s, 1.0)
	await _tell(s, "Nothing? ALL DAY?", &"surprised")
	if not s.over: s.mind.things.give(&"", 1)

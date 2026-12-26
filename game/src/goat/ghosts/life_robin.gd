class_name LifeRobin
extends RefCounted
## Robin sees two cats. There is one cat in this house. So the glasses are dirty: they come off, are wiped, and for a quarter of a minute Robin sees nothing at all (Human.sees_nothing), whatever happens there.

const ID := &"ghosts_two"
const LONG := 15.0
const REST := 90.0
const SOON := 4.0                ## seconds: one cat here and one cat there, and nobody walks that fast
const TWO := ["SMOKEY. And... SMOKEY?", "ONE cat. TWO... no.", "Why are there TWO of you?"]
const SLEEP := ["I need more SLEEP.", "I need more SLEEP. And COFFEE."]
const BETTER := ["There. ONE cat. ONE.", "Better. ONE cat."]

static var _left := 0.0          ## seconds without glasses
static var _rest := 0.0
static var _wait := 0.0
static var _saw := [99.0, 99.0]          ## seconds since Robin has seen the cat, and one that is not it


static func add() -> void: HumanMind.add_scene(ID, _play)


static func _robin() -> Human: return World.human as Human if is_instance_valid(World.human) else null


## Five times a second: has Robin seen the cat just now, and one that is not it?
static func tick(dt: float, spares: Array[SpareCat]) -> void:
	_rest = maxf(_rest - dt, 0.0)
	if _left > 0.0:
		_left -= dt
		if _left <= 0.0: _better()
	_wait -= dt
	if _wait > 0.0 or spares.is_empty() or _rest > 0.0 or _left > 0.0: return
	_wait = 0.2
	var r := _robin()
	if r == null or r.mind == null or r.motion.face.asleep or r.motion.posture == &"lie": return
	for i in 2: _saw[i] += 0.2
	if r.sees(World.cat, 7.0): _saw[0] = 0.0
	var other: SpareCat = null
	for s in spares: if not s.is_gone and r.sees_point(s.body.at + Vector3.UP * 0.12, 7.0): other = s
	if other: _saw[1] = 0.0
	if other == null or _saw[0] > SOON or _saw[1] > SOON: return
	_rest = REST
	_saw = [99.0, 99.0]
	r.mind.want(ID, HumanMind.REACT, other.body, 5.0)


static func _say(s: MindScene, all: Array, mood: StringName) -> void:
	if not s.over: await s.wait(s.human.say(String(all[randi() % all.size()]).replace("SMOKEY", str(Cfg.v("game/cat_name")).to_upper()), mood) + 0.15)


static func _play(s: MindScene) -> void:
	var h := s.human
	var other := s.thing()
	s.most = 30.0
	s.tell(&"notice")
	s.mood(&"oh")
	for i in 2:                                  # that one, this one, that one again
		s.look((other as SecondCat).body if is_instance_valid(other) else null)
		await s.wait(0.75 - 0.2 * i)
		s.look(World.cat)
		await s.wait(0.75 - 0.2 * i)
	await _say(s, TWO, &"surprised")
	if s.over: return
	if h.hands.broom or h.hands.held[1]: await s.empty_hands()
	if s.over: return
	s.look(null)
	var head := h.motion.head_at()
	h.reach("r", head + h.global_basis * Vector3(0.09, -0.02, -0.12), &"side")
	await s.wait(0.55)
	if s.over: return
	take_glasses()
	h.let_go("r")
	s.mood(&"sleepy")
	await s.play(&"wipe", 2.2, h.global_transform * Vector3(0.0, 1.12, -0.30))
	await _say(s, SLEEP, &"sigh")


static func take_glasses() -> void:
	var h := _robin()
	if h == null: return
	h.body.glasses = false
	h.sees_nothing = true
	_left = LONG
	Ghosts.me.think("blind", ["Robin sees NOTHING now. Whatever you do."])


static func _better() -> void:
	var h := _robin()
	give_eyes_back()
	if h and h.mind and not h.motion.face.asleep and (h.mind.scene == null or h.mind.scene.level < HumanMind.REACT): _speak_later(h)


static func _speak_later(h: Human) -> void: h.say(BETTER[randi() % BETTER.size()], &"calm")


static func give_eyes_back() -> void:
	var h := _robin()
	_left = 0.0
	_saw = [99.0, 99.0]
	if h == null or not h.sees_nothing: return
	h.sees_nothing = false
	h.body.glasses = h.body.outfit != "pyjama"

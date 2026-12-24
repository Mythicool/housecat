class_name CharmScenes
extends RefCounted
## What Robin does about the charms. Every scene can be broken off at each of its steps.

const DUCK := ["WHAT is IN you?", "My ears.", "I felt that in my TEETH.", "That was not a meow. That was weather.", "The neighbours heard that. In Norway."]
const OW := ["OW! STATIC!", "Ow! You did that on purpose.", "OW! Do you live in a socket?"]
const FAR := ["Why does it smell of thunder?", "Is that my sock?", "You look like a dandelion."]
const SEES := ["Oh.", "Oh! There!", "What is... come here.", "Mine."]
const TRIES := ["I have it! I have it.", "Got you. No.", "Hold still!", "Where did it... ha!", "It is SO fast."]
const WHY := ["Why did I do that.", "These are my hands. I did that.", "I do not know what came over me.", "It was there. You saw it."]
const AFTER := ["We will not talk about this.", "That did not happen.", "I am a grown person. With a tax number.", "Nobody saw that. Except you.", "...it was very red.", "I was looking for my keys. On the wall.", "Is that what it is like? All day?", "If you tell anyone, there is no dinner."]
const HEAVY := ["What did you EAT?", "Are you... bolted down?", "Oof. No. You live here now.", "Forty kilograms. I KNEW it."]
const DIZZY := ["The room. Is turning.", "I need to sit. I am sitting."]


static func add_all() -> void:
	HumanMind.add_scene(&"thunder", thunder)
	HumanMind.add_scene(&"shocked", shocked)
	HumanMind.add_scene(&"shocked_far", shocked_far)
	HumanMind.add_scene(&"red_dot", dot)
	HumanMind.add_scene(&"dot_over", dot_over)
	HumanMind.add_scene(&"lift_forty", lift_forty)


static func _tell(s: MindScene, list: Array, mood: StringName, wait_for := true) -> void:
	if s.over: return
	var long := s.human.say(list[randi() % list.size()], mood)
	if wait_for: await s.wait(long + 0.15)


static func thunder(s: MindScene) -> void:
	s.most = 6.0
	s.human.stop()
	s.mood(&"oh")
	s.play(&"flinch")
	s.human.crouch(26.0, 0.45)                   # down behind their own arms
	await s.wait(0.75)
	await s.order(s.human.crouch.bind(0.0, 0.0), 2.0)
	s.look(World.cat)
	await s.wait(0.35)
	s.tell(&"notice")
	await _tell(s, DUCK, &"surprised")


static func shocked(s: MindScene) -> void:
	s.most = 6.0
	s.human.stop()
	s.mood(&"oh")
	s.sound(&"gasp")
	s.play(&"flinch")
	s.look(World.cat)
	await _tell(s, OW, &"surprised")
	await s.play(&"ouch", 0.8)


static func shocked_far(s: MindScene) -> void:
	s.most = 6.0
	s.look(World.cat)
	s.mood(&"oh")
	await s.wait(0.4)
	await _tell(s, FAR, &"surprised")


# =====================================================================  the red dot

## Small quick steps after it, hands ready, and a pounce as soon as it lies still. Round and round makes dizzy.
static func dot(s: MindScene) -> void:
	var d := s.about as Object
	var h := s.human
	s.most = 24.0
	h.stop()
	s.mood(&"oh")
	s.look(d.spot)
	s.tell(&"notice")
	_tell(s, SEES, &"surprised", false)
	await s.wait(0.55)
	var next := 0.0
	var talk := s.mind.time + 3.5
	var turned := 0.0
	var yaw := h.yaw
	var goal := Vector3.INF
	while not s.over and is_instance_valid(d) and d.on:
		var at: Vector3 = d.spot
		s.look(at)
		turned = turned * 0.985 + angle_difference(yaw, h.yaw)
		yaw = h.yaw
		if absf(turned) > TAU * 1.9:
			turned = 0.0
			_tell(s, DIZZY, &"surprised", false)
			Bus.trick.emit(&"charm", "Robin sees stars", 50, h.global_position)
			if h.slip(&"soap", -h.global_basis.x * 0.6): return              # the fall has a scene of its own
		var way := Vector3(at.x - h.global_position.x, 0.0, at.z - h.global_position.z)
		var far := way.length()
		if far < 0.82 and d.still > 0.30 and at.y < 2.2:
			await _pounce(s, d)
			goal = Vector3.INF
			yaw = h.yaw
			continue
		if far > 0.62 and s.mind.time > next:
			next = s.mind.time + 0.3
			var to := h.map.near(Vector3(at.x, 0.0, at.z) - way.normalized() * 0.48, 1.3) if h.map else Vector3.INF
			if to != Vector3.INF and to.distance_to(h.global_position) > 0.12 and (goal == Vector3.INF or to.distance_to(goal) > 0.16 or not h.busy()):
				goal = to
				h.go_to(to, &"chase" if far > 1.6 else &"hurry")
			elif to != Vector3.INF and not h.busy(): h.face(way)
		elif far <= 0.62 and not h.busy() and way.length() > 0.05: h.face(way)
		if s.mind.time > talk:
			talk = s.mind.time + randf_range(3.0, 4.5)
			_tell(s, TRIES, &"happy", false)
		await s.mind.beat
	if s.over: return
	h.stop()


static func _pounce(s: MindScene, d: Object) -> void:
	var h := s.human
	h.stop()
	var at: Vector3 = d.spot
	await s.face(at)
	if s.over or not is_instance_valid(d) or not d.on or (d.spot as Vector3).distance_to(at) > 0.35: return
	at = d.spot
	for side: String in ["l", "r"]: if h.held(side): h.drop(side)           # whatever it was, this is more important
	var right := h.global_basis.x * 0.055
	var palm: StringName = &"ahead" if absf((d.normal as Vector3).y) < 0.5 else &"down"
	h.reach("l", at - right, palm)
	h.reach("r", at + right, palm)
	await s.wait(0.42)
	if s.over or not is_instance_valid(d): return
	var hands := (h.motion.hand_at(0) + h.motion.hand_at(1)) * 0.5
	var before := Props.fell_count
	var got: bool = d.on and hands.distance_to(d.spot) < 0.45
	if got: d.slapped(at)
	await s.wait(0.45)
	if s.over: return
	if got and (d.caught == 1 or Props.fell_count > before):                 # two hands that did something
		var c := h.global_transform
		h.reach("l", c * Vector3(-0.11, 1.12, -0.32), &"up")
		h.reach("r", c * Vector3(0.11, 1.12, -0.32), &"up")
		s.look(c * Vector3(0.0, 1.10, -0.36))
		s.mood(&"rest")
		_tell(s, WHY, &"calm", false)
		await s.wait(1.5)
	if s.over: return
	h.let_go("l")
	h.let_go("r")
	s.mood(&"oh")


## The dot is gone. Robin stands there.
static func dot_over(s: MindScene) -> void:
	var h := s.human
	s.most = 12.0
	h.stop()
	h.let_go("l")
	h.let_go("r")
	s.mood(&"rest")
	s.look(h.global_transform * Vector3(0.0, 0.1, -1.0))
	await s.wait(0.9)
	s.look(h.global_transform * Vector3(-1.2, 1.2, -1.0))
	await s.wait(0.5)
	s.look(World.cat)
	await s.wait(0.9)
	await _tell(s, AFTER, &"calm")
	await s.wait(0.6)


# =====================================================================  forty kilograms

## Both hands under the belly, one and a half seconds of work, and nothing moves.
static func lift_forty(s: MindScene) -> void:
	var c := World.cat as Cat
	var h := s.human
	s.most = 12.0
	s.look(c)
	if h.held("l") or h.held("r"): await s.empty_hands()
	if not await s.near(c.global_position, 0.52): return
	await s.face(c.global_position)
	if s.over or c.mode == Cat.Mode.CARRIED: return
	var x := c.global_transform
	h.reach("l", x * Vector3(-0.06, 0.09, 0.09), &"up")
	h.reach("r", x * Vector3(0.06, 0.09, -0.09), &"up")
	s.mood(&"strain")
	await s.wait(0.9)
	s.sound(&"sigh")
	await s.wait(1.5)
	h.let_go("l")
	h.let_go("r")
	if s.over: return
	s.mood(&"oh")
	if c.heaviness() < 3.0:
		await s.wait(0.4)
		return
	Bus.trick.emit(&"charm", "Robin gives up", 40, h.global_position)
	await _tell(s, HEAVY, &"surprised")
	await s.play(&"ouch", 1.6)

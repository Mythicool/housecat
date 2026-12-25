class_name MumCalls
extends Node
## Somebody calls. Once a day, while Robin stands under the shower, the telephone on a table begins to hum and hums itself towards the edge. A paw on it (or the key, or the floor) answers, and it is Robin's mother.
## Every meow is an answer for her. A second paw hangs up. Nobody has to: without a cat she gives up after a while.
##   MumCalls.now.ring(phone)     state     answers     HOURS: when it happens

enum { IDLE, RINGS, TALKS }
const HOURS := [8.50, 8.75]                ## Robin is in the bathroom
const RINGS_FOR := 26.0                    ## seconds
const EACH := 2.0                          ## seconds from hum to hum
const PATIENCE := 6.5                      ## seconds that she waits for an answer
const VOICE := {"size": 0.98, "base": 236.0, "room": 0.0, "throat": {"vib": 0.02}}
const HELLO := ["Robin? It is your MOTHER.", "Robin! You picked up! It is Mum.", "Hello, darling. Only a quick question."]
const REPLIES := [
	["You sound terrible. Are you eating?", "Is that a cold? Put on a scarf.", "Exactly what your father said.", "And this is what I tell everybody."],
	["Do not take that tone with me.", "Well. If you say so.", "That is the most sensible thing you have said all year.", "I know. I KNOW. The neighbours, too."],
	["Again? But you have just eaten.", "You should see somebody about that.", "Your cousin says the same, and look at him.", "No, no. Go on. I am listening."],
]
const SILENCE := ["I can hear you breathing.", "You never call.", "Fine. I will ring your brother."]
const BYE := ["I am so glad that we talked. Same time tomorrow!", "What a lovely talk. You have grown up.", "You were always a good listener. Bye bye!"]
const BANG := "WHAT was that? Robin?"
const ROBIN := [["busy", "Can somebody get that?"], ["busy", "PHONE! Anyone?"], ["busy", "I am in the SHOWER!"]]
const AFTER := [["surprised", "Mum says that we had a lovely talk. WHEN?"], ["worried", "Mum wants to know if my throat is better. What throat?"], ["surprised", "Mum has called the CAT a good listener. No. She means me. Does she?"]]
const RUDE := [["worried", "Mum writes: how DARE you. What did I do?"], ["surprised", "I have hung up on my MOTHER? When?"]]

static var now: MumCalls

var state := IDLE
var phone: Prop
var answers := 0                 ## meows of this talk
var talks := 0                   ## in this life
var _day := 0                    ## the last day on which she called
var _at := 8.6
var _t := 0.0
var _next := 0.0
var _hums := 0
var _edge := Vector3.ZERO        ## the way to the nearest edge
var _wait := 0.0
var _said := 0                   ## silences
var _goes := false               ## she says good-bye
var _found := false              ## Robin stands there and has heard it
var _shine: MeshInstance3D
var _bang := -9.0
var _later := 0.0                ## seconds until Robin reads what she has written
var _how := "after"


static func steps() -> Array:
	return [{"at": 749, "name": "Giving the number to Mum", "run": func() -> void:
		if World.cat == null or World.props == null or Secrets.me == null: return
		HumanMind.add_scene(&"mum_wrote", _scene)
		HumanMind.add_scene(&"mum_caught", _caught)
		Secrets.me.add_child(MumCalls.new())}]


class Answer extends Interact:
	func _init(p: Prop) -> void:
		super()
		verb = &"push"
		prompt = "Answer the phone"
		rank = 2.4
		put_on(p, Vector3(0, 0.02, 0), 0.12)

	func can(cat: Cat) -> bool:
		var p := get_parent() as Prop
		if MumCalls.now == null or MumCalls.now.state != RINGS or MumCalls.now.phone != p or p.carried: return false
		var s: Variant = Interact.around(cat, p.global_position)
		if s == null: return false
		spot = s
		mouth = p.center()
		return true

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		if time < 0.35: return true
		if MumCalls.now == null or MumCalls.now.phone != get_parent(): return false
		MumCalls.now.pick_up()
		return time < 0.6


func _init() -> void:
	name = "Mum"
	now = self


func _ready() -> void:
	var paw := World.cat.get_node_or_null(^"Paw") as CatPaw
	if paw: paw.swatted.connect(_on_paw)
	Bus.cat_meowed.connect(_on_meow)
	Bus.spells_end.connect(func(_why: StringName) -> void: _off())
	Secrets.keep("mum", self)


func _exit_tree() -> void:
	if now == self: now = null


func _today() -> int: return World.clock.day if World.clock else 1


## A telephone that lies on something high and that nobody has in the hand: the one on the bar of the kitchen, else another one.
func _find() -> Prop:
	var best: Prop = null
	for p: Variant in Props.all:
		if not is_instance_valid(p) or (p as Prop).kind != &"phone" or (p as Prop).carried or (p as Prop).is_broken or (p as Prop).global_position.y < 0.3: continue
		if best == null or Plan.room_at((p as Prop).global_position) == &"kitchen": best = p
	return best


func ring(p: Prop) -> void:
	if p == null or state != IDLE: return
	phone = p
	state = RINGS
	_t = 0.0
	_next = 0.0
	_hums = 0
	answers = 0
	_said = 0
	_goes = false
	_found = false
	if not p.has_node(^"Answer"):
		var a := Answer.new(p)
		a.name = "Answer"
	var k := Kit.new()
	k.box(Vector3(p.look.box.size.x * 0.84, 0.0008, p.look.box.size.z * 0.88), Vector3(0, p.look.box.end.y + 0.0006, 0), Fixtures.glow_mat(Color(0.55, 0.86, 1.0)))
	_shine = k.build(p, "Shine", Kit.HERE, false)
	_find_edge()


## Where does it go down soonest?
func _find_edge() -> void:
	_edge = Vector3.ZERO
	var from := phone.center() + Vector3.UP * 0.05
	var least := 0.7
	for k in 12:
		var way := Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0))
		for i in range(2, 30):
			var far := i * 0.024
			if far >= least: break
			if not World.ray(from, from + way * (far + 0.04), World.SOLID).is_empty(): break
			var h := World.ray(from + way * far, from + way * far + Vector3.DOWN * 0.4, World.SOLID)
			if h.is_empty():
				least = far
				_edge = way
				break


func _physics_process(dt: float) -> void:
	if _later > 0.0: _tell_robin(dt)
	if state == IDLE:
		_look(dt)
		return
	if not is_instance_valid(phone) or phone.is_queued_for_deletion() or phone.is_broken or World.state != &"playing":
		_off()
		return
	_t += dt
	if state == RINGS: _hum(dt)
	else: _talk(dt)


func _look(dt: float) -> void:
	_next -= dt
	if _next > 0.0 or World.clock == null or World.state != &"playing": return
	_next = 0.5
	var h: float = World.clock.hour
	if _day == _today() or h < HOURS[0] or h > HOURS[1] + 0.2 or World.clock.speed > 2.5: return
	_day = _today()
	ring(_find())


## It hums, shines, and wanders.
func _hum(dt: float) -> void:
	var beat := fmod(_t, EACH)
	var on := beat < 0.55 or beat > 0.85 and beat < 1.40
	_shine.set_instance_shader_parameter(&"on", 1.1 if on else 0.45)
	_next -= dt
	if _next <= 0.0:
		_next = EACH
		_hums += 1
		Sfx.play(&"phone_buzz", phone.center(), 7.0)
		if _hums % 2 == 1: Sfx.play(&"phone", phone.center(), 0.0)
		World.noise(phone.center(), 0.4, &"phone", phone)
		if _hums == 2 and talks < 3 and World.cat.global_position.distance_to(phone.center()) > 1.5: Bus.thought.emit("Something hums in the %s. It sounds pushable." % String(Plan.room_at(phone.center())).replace("living", "living room"), 6.0)
		var r := World.human as Human
		if _hums == 4 and r and not r.motion.face.asleep and (r.mind == null or r.mind.scene == null or r.mind.scene.level == HumanMind.DAY):
			var l: Array = ROBIN[_day % ROBIN.size()]
			r.say(l[1], StringName(l[0]))
	if on and not phone.carried and _edge != Vector3.ZERO and phone.linear_velocity.y > -0.3:
		phone.freeze = false
		phone.sleeping = false
		phone.linear_velocity = Vector3(0, phone.linear_velocity.y, 0) + _edge * 0.034 + _edge.cross(Vector3.UP) * 0.06 * sin(_t * 90.0)
		phone.angular_velocity.y = 1.6 * sin(_t * 70.0) + 0.35
	if phone.worst_hit > 1.8 and phone.global_position.y < 0.25: pick_up()          # the floor has answered
	elif _t > RINGS_FOR: _off()


func _on_paw(on: Node, _where: Vector3) -> void:
	if on != phone: return
	if state == RINGS: pick_up()
	elif state == TALKS and _t > 1.6: _hang_up()


func pick_up() -> void:
	if state != RINGS: return
	state = TALKS
	_t = 0.0
	talks += 1
	_bang = 0.0
	Sfx.play(&"ui_tick", phone.center())
	_shine.set_instance_shader_parameter(&"on", 0.7)
	_say(HELLO[(talks - 1) % HELLO.size()], &"happy")


func _say(words: String, mood: StringName) -> void:
	Bus.human_said.emit(words, &"calm", phone.global_position)
	_wait = Voice.say(words, mood, phone, 3.0, VOICE) + PATIENCE


## Every meow is an answer. Two at once are one.
func _on_meow(_kind: StringName, at: Vector3) -> void:
	if state != TALKS or _goes or at.distance_to(phone.center()) > 3.0 or _wait > PATIENCE - 0.2: return
	answers += 1
	var list: Array = REPLIES[(talks - 1) % REPLIES.size()]
	if answers <= list.size():
		_say(list[answers - 1], [&"worried", &"calm", &"happy", &"calm"][answers - 1])
		return
	_goes = true
	_say(BYE[(talks - 1) % BYE.size()], &"happy")
	Bus.trick.emit(&"mum", "A good talk with Mum", 60, phone.center())


func _talk(dt: float) -> void:
	_wait -= dt
	_bang -= dt
	var r := World.human as Human
	if not _found and answers > 0 and _wait < PATIENCE and r and r.mind and not r.motion.face.asleep and r.global_position.distance_to(phone.center()) < 3.2 and r.sees(World.cat):
		_found = true
		_goes = true
		_wait = 9.0
		r.mind.want(&"mum_caught", HumanMind.STERN, phone, 3.0)
		return
	if _found:
		if _wait > 0.0 or r.mind.scene and r.mind.scene.id == &"mum_caught": return
		_off(true)
		return
	if _wait < PATIENCE - 0.1 and _goes:
		_how = "after"
		_later = 4.0
		_off(true)
		return
	if phone.linear_velocity.length() > 2.0 and _bang < -4.0 and not _goes:
		_bang = 0.0
		_say(BANG, &"surprised")
	if _wait > 0.0: return
	if _said >= SILENCE.size():
		_off(true)
		return
	_say(SILENCE[_said], &"sigh")
	_said += 1


func _hang_up() -> void:
	Bus.trick.emit(&"mum", "Hung up on Mum", 30, phone.center())
	_how = "rude"
	_later = 4.0
	_off(true)


func _off(sound := false) -> void:
	if state == IDLE: return
	state = IDLE
	_next = 0.5
	if is_instance_valid(_shine): _shine.queue_free()
	_shine = null
	if is_instance_valid(phone):
		Voice.hush(phone)
		if sound: Sfx.play(&"robot_beep", phone.center(), -4.0, 0.7)
	phone = null


# =====================================================================  Robin, a moment later

func _tell_robin(dt: float) -> void:
	_later -= dt
	if _later > 0.0: return
	var r := World.human as Human
	if r == null or r.mind == null or r.motion.face.asleep: return
	if r.mind.activity == &"shower" and r.mind.scene and r.mind.scene.level == HumanMind.DAY:          # first the towel
		_later = 5.0
		return
	r.mind.want(&"mum_wrote", HumanMind.REACT, null, 20.0)


## Robin comes in, and hears who talks to whom.
static func _caught(s: MindScene) -> void:
	s.most = 20.0
	var m := now
	if m == null: return
	s.human.stop()
	s.look(m.phone)
	s.mood(&"oh")
	s.sound(&"gasp")
	await s.wait(0.7)
	await s.wait(s.human.say("Is that... MUM?", &"whisper") + 0.5)
	if s.over or m.state != TALKS: return
	m._say("Robin? But then WHO is this?", &"surprised")
	await s.wait(1.9)
	s.look(World.cat)
	await s.wait(2.2)
	if s.over or m.state != TALKS: return
	Bus.trick.emit(&"mum", "Caught on the phone", 60, m.phone.center())
	m._off(true)
	await s.wait(0.6)
	await s.play(&"facepalm", 2.2)


static func _scene(s: MindScene) -> void:
	s.most = 14.0
	if s.human.motion.posture == &"stand" and not s.human.hands.holds(1): s.play(&"phone")
	s.sound(&"phone_buzz", s.human.global_position + Vector3.UP * 0.9, 2.0)
	await s.wait(1.3)
	if s.over or now == null: return
	var list: Array = AFTER if now._how == "after" else RUDE
	var l: Array = list[now.talks % list.size()]
	s.mood(&"oh")
	await s.wait(s.human.say(l[1], StringName(l[0])) + 0.5)
	if s.over: return
	s.human.stop_play()
	s.look(World.cat)
	await s.wait(1.4)


func pack() -> Dictionary: return {"day": _day, "talks": talks}


func unpack(d: Dictionary) -> void:
	_off()
	_later = 0.0
	_day = int(d.get("day", 0))
	talks = int(d.get("talks", 0))

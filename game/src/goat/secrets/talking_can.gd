class_name TalkingCan
extends Node
## Two small loudspeakers that listen, one in the living room and one in the kitchen. A meow closer than two metres: a chime, a ring of light, and a polite voice that has misunderstood, and does it. The other one has
## heard that, and answers. Every four seconds one more, five at most, until Robin has said stop often enough. Then the house is itself again.
##   TalkingCan.now.hear(can)     say(can, id)     quiet()     is_on()     ORDERS: what they can do
## Everything that is switched on has its end with it: after some seconds, at STOP, and with Bus.spells_end.

const REACH := 2.0
const FIRST := 1.5               ## seconds until the other one answers
const NEXT := 4.0
const MOST := 5
const REST := 14.0               ## seconds in which they do not listen after a chain
## id -> what it says
const ORDERS := {
	&"metal": "Playing: METAL.", &"party": "Lights: PARTY.", &"heat": "Heating: thirty degrees.", &"mum": "Calling: MUM.", &"vacuum": "Vacuum: REVENGE.", &"night": "Good night.",
	&"curtains": "Curtains.", &"timer": "Timer: one second.", &"cucumbers": "I have ordered: cucumbers.", &"birds": "Television: birds. All of them.", &"toast": "Toast: ready.", &"bath": "Running you a bath.",
}
const ON_LIST := ["I have put stop on your list.", "Stop is already on your list.", "Now playing: Stop, stop, stop, by Robin.", "Did you mean: more?"]
const ASKED := [["What time is it?", "It is Tuesday."], ["Will it snow today?", "Yes. No. Seven."], ["Add milk to my list.", "I have deleted your list."], ["Tell me a joke.", "Your calendar."], ["Good morning!", "Good night."]]
const STOPS := [["scold", "STOP!"], ["scold", "Stop. STOP!"], ["angry", "STOP. Stop. STOP IT."]]
const COLORS: Array[Color] = [Color(1.0, 0.32, 0.72), Color(0.32, 0.75, 1.0), Color(0.55, 1.0, 0.40), Color(1.0, 0.72, 0.25), Color(0.72, 0.42, 1.0)]
const RIFF := [28, 28, 40, 28, 28, 39, 28, 28, 38, 28, 28, 36, 28, 35, 34, 31]

static var now: TalkingCan

var cans: Array[Can] = []
var chain := 0                   ## messages of the chain that goes on, 0 = quiet
var done: Array[StringName] = [] ## the last ones, none comes twice in a row
var chains := 0
var stopped := 0                 ## how often Robin has said stop in this chain
var forced: Array = []           ## for tests: these orders and no others
var _wait := 0.0
var _turn: Can
var _rest := 0.0
var _ends := {}                  ## id -> [seconds left, Callable that ends it]
var _until := 5
var _riff := -1.0
var _step := 0
var _from: Node3D
var _color := 0.0
var _asked := 90.0
var _listed := 0


static func steps() -> Array:
	return [{"at": 408, "name": "Teaching the loudspeaker to listen", "run": func() -> void:
			if World.house == null or World.props == null: return
			for p: Array in PLACES:
				if World.house.get_node_or_null(NodePath(p[0])): Props.make(&"talking_can", Kit.put(p[1].x, p[1].y, p[1].z), {"title": "talking can", "color": p[2]}).add_to_group(&"talking_can")},
		{"at": 746, "name": "Misunderstanding the cat", "run": func() -> void:
			if World.cat == null or Secrets.me == null or World.get_tree().get_nodes_in_group(&"talking_can").is_empty(): return
			HumanMind.add_scene(&"can_stop", stop_scene)
			HumanMind.add_scene(&"can_ask", ask_scene)
			Secrets.me.add_child(TalkingCan.new())}]

## room, place, colour of the cloth
const PLACES := [["Living", Vector3(-0.45, 0.501, -0.39), Color(0.62, 0.60, 0.56)], ["Kitchen", Vector3(-4.27, 1.0645, -0.98), Color(0.27, 0.29, 0.31)]]


## The ring of light and the voice of one of them.
class Can extends Node:
	var prop: Prop
	var glow := 0.0
	var wants := 0.0             ## 0 dark .. 1 it listens or speaks
	var _ring: MeshInstance3D
	var _shown := -1.0
	var _fell := 0.0

	func _init(p: Prop) -> void:
		prop = p
		name = "Can"

	func _ready() -> void:
		var k := Kit.new()
		var ring := []
		for i in 33: ring.append(Vector3(cos(i * TAU / 32.0) * 0.0385, 0.1163, sin(i * TAU / 32.0) * 0.0385))
		k.tube(ring, 0.0021, Kit.HERE, Fixtures.glow_mat(Color(0.35, 0.80, 1.0)), true, 0, 6)
		_ring = k.build(prop, "Ring", Kit.HERE, false)
		_ring.visibility_range_end = 9.0
		_show()

	func speaks() -> bool: return Voice.speaks(prop)

	func _process(dt: float) -> void:
		_fell -= dt
		var to := wants * (0.45 + 0.75 * Voice.mouth(prop) if speaks() else 0.55 + 0.25 * sin(World._time * 5.0))
		glow = lerpf(glow, to, 1.0 - exp(-dt * 14.0))
		if absf(glow - _shown) > 0.01: _show()

	func _show() -> void:
		_shown = glow
		_ring.set_instance_shader_parameter(&"on", glow * 1.6)

	func say(words: String, mood: StringName = &"calm", how := Voice.CAN) -> float:
		wants = 1.0
		Bus.human_said.emit(words, &"calm", prop.global_position)
		return Voice.say(words.to_upper(), mood, prop, 2.0, how)


func _init() -> void:
	name = "TalkingCan"
	now = self


func _ready() -> void:
	for p: Node in get_tree().get_nodes_in_group(&"talking_can"):
		var c := Can.new(p as Prop)
		p.add_child(c)
		cans.append(c)
	Bus.cat_meowed.connect(_on_meow)
	Bus.prop_fell.connect(_on_fell)
	Bus.spells_end.connect(func(_why: StringName) -> void: quiet())


func _exit_tree() -> void:
	if now == self: now = null
	quiet()


func is_on() -> bool: return chain > 0


func _good() -> Array[Can]:
	return cans.filter(func(c: Variant) -> bool: return is_instance_valid(c) and is_instance_valid((c as Can).prop) and not (c as Can).prop.is_broken)


func _on_meow(_kind: StringName, at: Vector3) -> void:
	if World.state != &"playing" or chain > 0 or _rest > 0.0: return
	for c in _good():
		if c.prop.center().distance_to(at) < REACH and Plan.room_at(c.prop.global_position) == Plan.room_at(at):
			hear(c)
			return


func _on_fell(p: Node, speed: float, _by_cat: bool) -> void:
	for c in _good():
		if c.prop != p or c._fell > 0.0 or speed < 1.5: continue
		c._fell = 6.0
		_later(0.5, func() -> void: if is_instance_valid(c): c.say(["Ouch. Calling: a lawyer.", "I have fallen, and I am playing: jazz.", "You have arrived."].pick_random()))


## The first one has heard a meow.
func hear(c: Can) -> void:
	chain = 0
	stopped = 0
	_until = randi_range(3, MOST)
	_turn = c
	c.wants = 1.0
	Toys.sound(&"can_chime", &"ui_wish", c.prop.center(), 4.0)
	chain = 1
	chains += 1
	_wait = 0.8
	Secrets.find("can", c.prop.global_position)
	Toys.trick(&"can", "It understood you", 30, c.prop.global_position)


func pick() -> StringName:
	if not forced.is_empty(): return forced.pop_front()
	var list: Array = ORDERS.keys().filter(func(id: StringName) -> bool: return not done.has(id) and not _ends.has(id) and _can(id))
	if _ends.has(&"party"): list.erase(&"night")
	return list.pick_random() if not list.is_empty() else &"timer"


func _can(id: StringName) -> bool:
	match id:
		&"vacuum": return RobotVac.now != null
		&"curtains": return not Curtain.all.is_empty()
		&"birds": return Television.now != null and not Television.now.is_on
		&"cucumbers": return OrderShop.now != null and not OrderShop.now.is_full()
		&"toast": return Toaster.now != null
		&"bath": return RunningTap.all.any(func(t: RunningTap) -> bool: return not t.is_on)
		&"party", &"night", &"heat": return World.light != null
	return true


func say(c: Can, id: StringName) -> void:
	done.append(id)
	if done.size() > 7: done.pop_front()
	c.say(ORDERS[id])
	_later(0.9, _do.bind(id, c.prop))


## It really does it.
func _do(id: StringName, from: Variant) -> void:
	if not is_instance_valid(from) or World.state != &"playing": return
	var can := from as Prop
	var at := can.center()
	var l := World.light as HouseLight
	match id:
		&"metal":
			_from = can
			_riff = 0.0
			_step = 0
			if l and not _ends.has(&"party"): l.mood(&"can_metal", Color(1.0, 0.42, 0.34), 0.55, 0.0)
			_hold(id, 11.0, func() -> void:
				_riff = -1.0
				if World.light: World.light.mood(&"can_metal", Color.WHITE, 0.0, 0.0))
		&"party":
			_color = 0.0
			_hold(id, 22.0, func() -> void: if World.light: World.light.mood(&"can_party", Color.WHITE, 0.0, 0.0))
		&"heat":
			l.mood(&"can_heat", Color(1.0, 0.74, 0.46), 0.75, 0.0)
			for i in 5: _later(i * 0.35, func() -> void: Sfx.play(&"radiator_tick", can.global_position if is_instance_valid(can) else at, 12.0))
			Sfx.play(&"radiator_gurgle", at, 14.0)
			_hold(id, 24.0, func() -> void: if World.light: World.light.mood(&"can_heat", Color.WHITE, 0.0, 0.0))
		&"mum":
			for i in 2: _later(i * 1.5, func() -> void: if is_instance_valid(can): Sfx.play(&"phone", can.global_position, 2.0))
			_later(3.2, func() -> void: if is_instance_valid(can) and _ends.has(&"mum"): _mum(can))
			_hold(id, 8.0, func() -> void: pass)
		&"vacuum":
			RobotVac.now.rage()
			_hold(id, 16.0, func() -> void: if RobotVac.now: RobotVac.now.calm())
		&"night": _night(l, at)
		&"curtains":
			for c in Curtain.all:
				if not is_instance_valid(c): continue
				var mid := c.global_transform * Vector3(0, -c.high * 0.5, 0)
				for i in 3: _later(i * 0.45, func() -> void: if is_instance_valid(c): c.shove(mid + c.global_basis.x * randf_range(-0.15, 0.15), c.global_basis.z * [2.6, -2.8, 3.0][i]))
			Sfx.play(&"curtain", at, 10.0)
			var victim: Curtain = null                                # and one of them takes it to heart
			for c in Curtain.all: if is_instance_valid(c) and not c.is_down() and Plan.room_at(c.global_position + c.global_basis.z * 0.3) == Plan.room_at(at): victim = c
			if victim:
				_later(1.3, func() -> void: if is_instance_valid(victim) and not victim.is_down(): victim._come_down())
				_hold(id, 26.0, func() -> void: if is_instance_valid(victim) and victim.is_down(): victim.hang_up())
		&"timer":
			_later(1.0, func() -> void:
				if not is_instance_valid(can): return
				var h := Sfx.loop(&"alarm", can, 2.0)
				World.noise(can.global_position, 0.9, &"alarm", can)
				_hold(id, 4.5, func() -> void: Sfx.stop(h, 0.05)))
		&"cucumbers": OrderShop.now.order(&"cucumbers", at, false)
		&"birds":
			Television.now.switch(true, &"can")
			for i in 14: _later(i * 0.5, func() -> void: if Television.now and Television.now.is_on: Sfx.play([&"bird_crow", &"bird_sparrow", &"bird_owl", &"bird_tit"][i % 4], Television.now.global_position, 18.0))
			_hold(id, 24.0, func() -> void: if Television.now: Television.now.switch(false, &"can"))
		&"toast": Toaster.now.push()
		&"bath":
			var taps := RunningTap.all.filter(func(t: RunningTap) -> bool: return not t.is_on)
			for t: RunningTap in taps: t.open(&"can")
			_hold(id, 15.0, func() -> void: for t: Variant in taps: if is_instance_valid(t): t.shut())


## Every lamp goes out. Afterwards the lamps that follow the clock follow it again, the others burn as before.
func _night(l: HouseLight, at: Vector3) -> void:
	var burned := {}
	for id: StringName in l.lamps: if l.lamps[id].on and not HouseLight.HOURS.has(id) and id != &"fridge": burned[id] = l.lamps[id].bright
	var was := l.automatic
	l.automatic = false
	for id: StringName in l.lamps: if not l.lamps[id].has("street") and id != &"fridge": l.switch(id, false)
	Sfx.play(&"switch", at, 6.0)
	l.mood(&"can_night", Color(0.16, 0.18, 0.32), 0.85, 0.0)
	_hold(&"night", 14.0, func() -> void:
		if not is_instance_valid(l): return
		l.mood(&"can_night", Color.WHITE, 0.0, 0.0)
		if World.sim and (World.sim as Sim).director.is_on(&"power_cut"): return          # somebody else has them now
		l.automatic = was
		l._lamp_hours()
		for id: StringName in burned: if not l.is_on(id): l.switch(id, true, burned[id]))


func _mum(can: Prop) -> void:
	Bus.human_said.emit("Hello? Hello? Is that the CAT again?", &"calm", can.global_position)
	Voice.say("Hello? Hello? Is that the CAT again?", &"surprised", can, 2.0, {"size": 1.12, "base": 232.0, "room": 0.0})


func _hold(id: StringName, seconds: float, end: Callable) -> void:
	if _ends.has(id): (_ends[id][1] as Callable).call()
	_ends[id] = [seconds, end]


var _todo: Array = []            ## [seconds, Callable, number of the chain]

func _later(seconds: float, what: Callable) -> void: _todo.append([seconds, what])


## All of it is over, now.
func quiet() -> void:
	chain = 0
	_riff = -1.0
	_todo.clear()
	var list := _ends.duplicate()
	_ends.clear()
	for id: StringName in list: (list[id][1] as Callable).call()
	for c in _good():
		c.wants = 0.0
		Voice.hush(c.prop)
	_rest = REST


func _process(dt: float) -> void:
	if World.state != &"playing": return
	_rest -= dt
	for i in range(_todo.size() - 1, -1, -1):
		if i >= _todo.size(): continue
		_todo[i][0] -= dt
		if _todo[i][0] > 0.0: continue
		var what: Callable = _todo[i][1]
		_todo.remove_at(i)
		what.call()
	for id: StringName in _ends.keys():
		if not _ends.has(id): continue
		_ends[id][0] -= dt
		if _ends[id][0] > 0.0: continue
		var end: Callable = _ends[id][1]
		_ends.erase(id)
		end.call()
	if _riff >= 0.0: _chug(dt)
	if _ends.has(&"party"):                          # the colour changes calmly, nothing flickers
		_color += dt
		var k := int(_color / 1.3)
		World.light.mood(&"can_party", COLORS[k % COLORS.size()], 0.70, 0.0)
	if chain > 0: _go_on(dt)
	elif World.human: _small_talk(dt)


func _go_on(dt: float) -> void:
	for c in _good(): if c.wants > 0.0 and c != _turn and not c.speaks(): c.wants = 0.0
	_wait -= dt
	if _wait > 0.0: return
	var list := _good()
	if chain > _until or list.is_empty() or not is_instance_valid(_turn):
		if _ends.is_empty() or chain > _until + 1:   # said everything. What they have done ends by itself
			chain = 0
			_rest = REST
			for c in list: c.wants = 0.0
		else:
			chain = _until + 2
			_wait = 3.0
		return
	say(_turn, pick())
	chain += 1
	_wait = (FIRST if chain == 2 else NEXT) + 1.2
	if list.size() > 1: _turn = list[(list.find(_turn) + 1) % list.size()]
	var r := World.human as Human
	if chain >= 3 and stopped == 0 and r and r.mind and not r.motion.face.asleep: r.mind.want(&"can_stop", HumanMind.STERN, _nearest(r), 8.0)


func _nearest(r: Human) -> Prop:
	var best: Prop = null
	for c in _good(): if best == null or c.prop.global_position.distance_to(r.global_position) < best.global_position.distance_to(r.global_position): best = c.prop
	return best


## Metal out of a loudspeaker the size of a mug.
func _chug(dt: float) -> void:
	_riff -= dt
	if _riff > 0.0: return
	_riff += 0.108
	if not is_instance_valid(_from): return
	var at := _from.global_position + Vector3.UP * 0.06
	var k := _step % 16
	Sfx.note("bass", RIFF[k], at, 10.0)
	if k in [0, 3, 6, 8, 11, 14]: Sfx.note("piano", 29 if k < 8 else 33, at, 2.0)
	Sfx.play(&"drum_kick", at, 4.0)
	if k in [4, 12]: Sfx.play(&"drum_snare", at, 9.0)
	if k == 0: Sfx.play(&"drum_crash", at, 4.0)
	_step += 1


## Sometimes Robin talks to it, of their own free will.
func _small_talk(dt: float) -> void:
	_asked -= dt
	if _asked > 0.0: return
	_asked = 5.0
	var r := World.human as Human
	if r.mind == null or r.mind.scene == null or r.mind.scene.level != HumanMind.DAY or r.motion.face.asleep or r.mind.scene.id in HumanMind.FIRM or r.busy(): return
	var c := _nearest(r)
	if c == null or c.global_position.distance_to(r.global_position + Vector3.UP) > 2.4 or c.global_position.y < 0.3: return
	_asked = randf_range(200.0, 320.0)
	r.mind.want(&"can_ask", HumanMind.SMALL, c, 3.0)


func can_of(p: Variant) -> Can:
	for c in _good(): if c.prop == p: return c
	return null


# =====================================================================  Robin

static func ask_scene(s: MindScene) -> void:
	s.most = 16.0
	var c := now.can_of(s.thing()) if now else null
	if c == null: return
	s.look(c.prop)
	var row: Array = ASKED[now.chains % ASKED.size() if randf() < 0.3 else randi() % ASKED.size()]
	await s.wait(s.human.say(row[0], &"happy") + 0.3)
	if s.over or not is_instance_valid(c): return
	Toys.sound(&"can_chime", &"ui_wish", c.prop.center(), 0.0)
	c.wants = 1.0
	await s.wait(0.6)
	if not s.over and is_instance_valid(c): await s.wait(c.say(row[1]) + 0.3)
	if is_instance_valid(c) and now and not now.is_on(): c.wants = 0.0
	if s.over: return
	s.mood(&"oh")
	s.sound(&"sigh")
	await s.wait(1.2)


## From one to the other. The first two stops go onto the list.
static func stop_scene(s: MindScene) -> void:
	s.most = 45.0
	if now == null: return
	s.mood(&"angry")
	s.sound(&"gasp")
	var at := s.thing()
	for i in 3:
		if s.over or now == null or not is_instance_valid(at): return
		if not now.is_on() and now._ends.is_empty(): return
		var c := now.can_of(at)
		if c == null: return
		s.look(c.prop)
		await s.near(c.prop.global_position, 0.75, &"hurry")
		if s.over or now == null or not is_instance_valid(c): return
		s.human.play(&"point", c.prop.global_position)
		var long := s.human.say(STOPS[i][1], StringName(STOPS[i][0]))
		await s.wait(long + 0.1)
		if s.over or now == null or not is_instance_valid(c): return
		s.human.stop_play()
		now.stopped = i + 1
		if i == 2:
			now.quiet()
			c.say("Good night.")
			break
		now._listed += 1
		now._wait = maxf(now._wait, 3.2)
		await s.wait(c.say(ON_LIST[now._listed % ON_LIST.size()]))
		if s.over or now == null: return
		var list := now._good()
		if list.size() > 1: at = list[(list.find(c) + 1) % list.size()].prop
	await s.wait(1.2)
	if s.over: return
	if now: for c in now._good(): c.wants = 0.0
	s.mood(&"sad")
	s.sound(&"sigh")
	await s.wait(1.4)

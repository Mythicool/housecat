class_name HourScenes
extends RefCounted
## What Robin does about it: opens a can, finds the cat beside it, and is not sure about the time. Every scene can be broken off at each of its steps.

## The words that the cat understands are in capitals, everything else is blah.
const ROOMS := {&"living": "LIVING ROOM", &"kitchen": "KITCHEN", &"hall": "HALL", &"entry": "HALL", &"bath": "BATHROOM", &"bathroom": "BATHROOM", &"bedroom": "BEDROOM", &"office": "OFFICE", &"utility": "UTILITY ROOM"}
const TUNA := ["TUNA for me. ONLY for me.", "Quietly now. QUIETLY.", "Nobody has HEARD that."]
const THERE := ["You were in the %s.", "You were JUST in the %s!", "NO. The %s. I SAW you."]
const SHUT := ["I will eat TOAST.", "There is no CAN. There was NEVER a can.", "Fine. LATER. Maybe."]
const NIGHT := ["It is THREE in the... no. NO, it is %s.", "THREE in the... is it? It is %s!", "Go to SLEEP, it is THR... why is it %s."]
const REAL := ["It is THREE in the morning. It is REALLY THREE in the morning.", "THREE. It is THREE. I have WORK."]


static func add_all() -> void:
	HumanMind.add_scene(&"hours_can", open_can)
	HumanMind.add_scene(&"hours_there", there)
	HumanMind.add_scene(&"hours_three", three)


static func _tell(s: MindScene, line: String, mood: StringName, wait_for := true) -> void:
	if s.over: return
	var long := s.human.say(line, mood)
	if wait_for: await s.wait(long + 0.15)


## At the counter: a can, the ring, the sound that every cat knows.
static func open_can(s: MindScene) -> void:
	s.most = 22.0
	await s.use(&"counter")
	if s.over: return
	var f := FoodCan.on_counter()
	if f == null: f = FoodCan.make(FoodCan.top_at(FoodCan.SPOT))          # the last one lies under some table. There are more in the cupboard
	var p := f.prop.global_position
	s.look(p)
	s.human.reach("r", p + Vector3.UP * 0.07, &"down")
	if randf() < 0.6: _tell(s, TUNA[randi() % TUNA.size()], &"calm", false)
	await s.wait(1.1)
	if s.over or not is_instance_valid(f): return
	f.swing(1.0, 0.5)
	if Hours.me: Hours.me.can.opened(f.prop, &"human")
	await s.wait(0.6)
	if not s.over: s.human.let_go("r")
	await s.wait(4.2)                            # time enough for a cat
	if not s.over and is_instance_valid(f): f.swing(0.0, 0.8)


## The empty hall. The cat. The lid, very slowly.
static func there(s: MindScene) -> void:
	s.most = 16.0
	var h := s.human
	h.stop()
	s.mood(&"oh")
	s.sound(&"gasp")
	s.look(World.cat)
	s.play(&"flinch")
	s.tell(&"notice")
	await s.wait(0.8)
	if s.over: return
	s.look(Vector3(-0.9, 1.3, -1.0))             # through the arch into the hall. Nobody
	await s.wait(1.1)
	s.look(World.cat)
	await s.wait(0.4)
	var was: StringName = Hours.me.can.last_from if Hours.me else &"hall"
	await _tell(s, THERE[randi() % THERE.size()] % ROOMS.get(was, String(was).to_upper()), &"surprised")
	var f := FoodCan.of(s.thing())
	if s.over or f == null or f.how_open < 0.05: return
	var p := f.prop.global_position
	if Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() > 0.75: return
	h.reach("r", p + Vector3.UP * 0.08, &"down")
	await s.wait(0.7)
	if s.over or not is_instance_valid(f): return
	f.swing(0.0, 2.2)                            # and never look away from it
	Sfx.play(&"can_open", p, -9.0, 0.45)
	await s.wait(2.4)
	if s.over: return
	h.let_go("r")
	await _tell(s, SHUT[randi() % SHUT.size()], &"calm")


## In pyjamas, with a pillow, whatever the hour is.
static func three(s: MindScene) -> void:
	s.most = 30.0
	var t := Hours.me.three if Hours.me else null
	if t == null or not t.on: return
	t.give_pillow(true)
	s.mood(&"sleepy")
	await s.near(World.cat.global_position, 1.5, &"tired")
	if s.over: return
	s.look(World.cat)
	t.came = true
	s.tell(&"notice")
	s.sound(&"yawn")
	await s.wait(1.0)
	var hour := World.clock.hour if World.clock else 12.0
	if hour > 2.4 and hour < 4.6: await _tell(s, REAL[randi() % REAL.size()], &"sleepy")
	else: await _tell(s, NIGHT[randi() % NIGHT.size()] % word_for(hour), &"sleepy")
	await s.wait(0.8)


static func word_for(hour: float) -> String:
	if hour < 5.0: return "STILL NIGHT"
	if hour < 11.5: return "MORNING"
	if hour < 14.0: return "LUNCH"
	if hour < 17.5: return "the AFTERNOON"
	return "DINNER" if hour < 20.0 else "the EVENING"

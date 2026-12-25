class_name CallScenes
extends RefCounted
## Robin and the call. At ten o'clock it is Robin's own (MindDay.meeting asks VideoCall.now first), at any other time the cat has taken it and Robin hears voices out of the office.

const HI := ["GOOD morning, everybody.", "Hello, hello. Can you SEE me?"]
const CAT := ["That is my CAT. SORRY.", "This is SMOKEY. SMOKEY works here.", "No, that is... yes. That is a CAT."]
const TAIL := ["SMOKEY, your TAIL. I can not SEE.", "Sorry, there is a TAIL."]
const BEHIND := ["NO. SMOKEY. TURN ROUND. TURN ROUND!", "That is NOT my FACE. Sorry."]
const EYE := ["Not so NEAR, SMOKEY.", "SMOKEY, they can see your DINNER."]
const DUCKS := ["NO. No no. Those are NOT my DUCKS.", "I can EXPLAIN the DUCKS."]
const MUTED := ["And that is why I think,", "Hello? HELLO? Why do you all look like that?", "I SAID: that is WHY,"]
const OH := ["Oh. OH. Who has done THAT.", "MUTE. SMOKEY!"]
const COMES := ["WHO is talking in there?", "Is that... my MEETING?"]
const SORRY := ["Oh NO. The CAMERA is ON.", "SORRY. SORRY, everybody. The CAT did it."]
const PROMOTED := ["The CAT? The CAT is my BOSS?", "But I have been here for NINE YEARS."]
const LEAVES := ["BYE. BYE, everybody.", "Thank you. Sorry. BYE."]
const MUG := ["Oh. That is the BOSS'S mug. SORRY, BOSS."]


static func steps() -> Array:
	return [{"at": 748, "name": "Combing the upper half of Robin", "run": func() -> void:
		if VideoCall.now == null: return
		HumanMind.add_scene(&"call_rescue", _rescue)
		HumanMind.add_scene(&"video_call", meeting)
		VideoCall.now.began.connect(func(by_cat: bool) -> void:
			if by_cat: _hears(VideoCall.now._nr))}]


## Voices in the office, and Robin is somewhere else. It takes a while until that is strange.
static func _hears(nr: int) -> void:
	var c := VideoCall.now
	while is_instance_valid(c) and c.on and c._nr == nr:
		await c.get_tree().create_timer(4.0, false, true).timeout
		if not is_instance_valid(c) or not c.on or c._nr != nr or c.age < 26.0: continue
		var r := Office.robin()
		if r == null or r.motion.face.asleep or r.mind.activity in [&"shower", &"call", &"away", &"sleep"] or r.global_position.distance_to(CallView.LENS) > 14.0: continue
		if r.mind.scene and r.mind.scene.id == &"call_rescue": return
		r.mind.want(&"call_rescue", HumanMind.REACT, null, 3.5)


static func _table() -> Vector3: return Vector3(5.04, 0.79, -4.33)


static func _rescue(s: MindScene) -> void:
	s.most = 60.0
	var c := VideoCall.now
	s.mood(&"oh")
	await s.wait(Office.line(s, COMES, &"surprised") * 0.7)
	if not await s.near(Vector3(5.04, 0.8, -4.50), 0.92, &"hurry") or s.over or c == null or not c.on: return
	s.look(CallView.LENS)
	await s.order(s.human.crouch.bind(26.0, 0.28), 2.0)          # until the face is in the picture
	if s.over: return
	await s.wait(Office.line(s, SORRY, &"worried") + 0.3)
	if s.over: return
	s.mood(&"happy")
	s.human.play(&"wave")
	c.all(VideoCall.LAUGH, 2.0)
	await s.wait(1.6)
	if s.over: return
	s.human.stop_play()
	var end := s.mind.time + 13.0
	while not s.over and c.on and s.mind.time < end:
		await _answer(s, c)
		await s.wait(0.4)
	if s.over: return
	if not c.on:
		await s.order(s.human.crouch.bind(0.0, 0.0), 2.0)
		return
	await s.wait(Office.line(s, LEAVES, &"happy") * 0.6)
	if s.over or not c.on: return
	s.human.reach("r", _table() + Vector3(0.12, 0.04, 0), &"down")
	await s.wait(0.6)
	if s.over: return
	c.finish()
	s.human.let_go("r")
	await s.order(s.human.crouch.bind(0.0, 0.0), 2.0)
	await s.play(&"facepalm", 2.4)


## Ten o'clock. Called by MindDay.meeting instead of its own talk. s.lasts until the next part of the day.
static func meeting(s: MindScene) -> void:
	await s.use(&"desk")
	var c := VideoCall.now
	if s.over or c == null: return
	s.mood(&"happy")
	if not c.on: c.join(false)
	s.look(CallView.LENS)
	await s.wait(1.2)
	if not s.again: await s.wait(Office.line(s, HI, &"phone") + 0.6)
	await _wrong_mug(s, c)
	var next := s.mind.time + 2.0
	while s.mind.stays(s):
		if not c.on: c.join(false)               # somebody has shut something. It goes on
		s.look(Vector3(5.04, 1.19, -4.73))
		if await _answer(s, c): next = s.mind.time + 3.0
		elif s.mind.time > next and not c._speaks():
			next = s.mind.time + randf_range(7.0, 12.0)
			await s.say(&"call")
			if c.view.what == &"" and randf() < 0.15: await s.play(&"laugh", 2.0)
		await s.wait(0.35)
	if c.on and not s.over: c.finish()          # broken off: Robin comes back, and the six wait


## Robin is thirsty, and there is a mug. Six people hold their breath.
static func _wrong_mug(s: MindScene, c: VideoCall) -> void:
	var m := CatBoss.me.mug if CatBoss.is_boss() else null
	if s.over or not is_instance_valid(m) or m.is_broken or m.carried or m.global_position.distance_to(CatBoss.PLACE) > 0.35: return
	s.look(m)
	s.human.reach("r", m.global_position + Vector3(0, 0.10, 0.02), &"side")
	await s.wait(0.9)
	if s.over or not c.on: return
	c.all(VideoCall.SHOCK, 2.2)
	Sfx.play(&"call_ooh", c.heads[0].global_position)
	s.mood(&"oh")
	await s.wait(1.5)
	if s.over: return
	s.human.let_go("r")
	await s.wait(Office.line(s, MUG, &"worried") + 0.3)


## Robin says something about the last thing that has happened. True: something had happened.
static func _answer(s: MindScene, c: VideoCall) -> bool:
	if c.muted and c.age - c._again.get(0, 0.0) > 0.6:
		await _talks_to_nobody(s, c)
		return true
	if c.for_robin.is_empty() or c._speaks(): return false
	var what: StringName = &"promoted" if c.for_robin.has(&"promoted") else c.for_robin.back()
	c.for_robin.clear()
	var words: Array = {&"promoted": PROMOTED, &"share": DUCKS, &"tail": TAIL, &"behind": BEHIND, &"eye": EYE, &"cat": CAT}.get(what, [])
	if words.is_empty(): return false
	s.look(World.cat if what != &"share" else Vector3(5.04, 1.19, -4.73))
	s.mood(&"oh" if what in [&"promoted", &"share", &"behind"] else &"happy")
	await s.wait(0.5)
	await s.wait(Office.line(s, words, &"surprised" if what in [&"promoted", &"share", &"behind"] else &"laugh") + 0.2)
	if what == &"promoted" and not s.over: await s.play(&"facepalm", 2.6)
	return true


## Nobody hears Robin. It gets louder, and then there is a small red sign.
static func _talks_to_nobody(s: MindScene, c: VideoCall) -> void:
	for i in 3:
		if s.over or not c.muted or not c.on: return
		s.look(CallView.LENS)
		await s.wait(s.human.say(MUTED[i], [&"phone", &"worried", &"scold"][i]) + 1.7)
	if s.over or not c.muted or not c.on: return
	s.look(_table())
	s.mood(&"oh")
	await s.wait(0.7)
	if s.over: return
	s.human.reach("r", _table() + Vector3(-0.12, 0.03, 0), &"down")
	await s.wait(0.5)
	if s.over: return
	if c.on and c.muted: c.press(0)
	s.human.let_go("r")
	await s.wait(Office.line(s, OH, &"sigh") + 0.2)

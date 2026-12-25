class_name VisitorRobin
extends RefCounted
## What Robin does in the night of the man in the chimney: puts out milk and a biscuit, goes to bed early, wakes up when it was too loud, looks at the wrong things, and stands before the presents in the morning.
## wake: too loud, set by VisitorNight.   done: Robin sleeps again   turn_to: the cat has made a noise, Robin looks there

static var wake := false
static var done := false
static var leaves := false       ## on the way back to bed: does not look round any more
static var turn_to: Variant = null


static func _night() -> VisitorNight: return VisitorNight.now


## SMOKEY in a line is the name that the player has given to the cat.
static func _say(s: MindScene, line: String, how: StringName) -> float: return s.human.say(line.replace("SMOKEY", str(Cfg.v("game/cat_name")).to_upper()), how)


## The whole night is one scene, or every small noise would get Robin out of bed.
static func night(s: MindScene) -> void:
	s.most = 1200.0
	wake = false
	done = false
	leaves = false
	if not s.human.motion.face.asleep:
		await s.empty_hands()                    # a cat on the arm would keep him away the whole night
		if s.over: return
		if s.human.hands.cat_on_arm: s.human.hands.free_cat()
		if _night() and not _night().is_on(): await _evening(s)
		if s.over: return
		await s.use(&"bed", &"tired")
		if s.over: return
		s.mind.acts.bed_lamp(s, false)
	s.human.sleep(true)
	var snore := 3.0
	while not s.over:
		await s.wait(0.25)
		snore -= 0.25
		if snore < 0.0:
			snore = randf_range(5.0, 8.0)
			s.sound(&"snore", null, -5.0)
		var n := _night()
		if n == null: break
		if wake:
			wake = false
			done = false
			await _search(s)
			done = true
		var h := s.mind.hour()
		if not n.is_on() and (h > 6.4 and h < 20.0 or not n.due() and (h > 23.0 or h < 12.0)): break          # also when he never came
	if not s.over: s.mind._wear = "pyjama"


static func _evening(s: MindScene) -> void:
	s.human.stop()
	await s.wait(_say(s, "Early to bed. It is that night, SMOKEY.", &"happy"))
	if s.over: return
	if Television.now and Television.now.is_on: Television.now.switch(false, &"human")
	if RecordPlayer.now and RecordPlayer.now.is_on: RecordPlayer.now.stop()
	if await s.near(VisitorSnack.TABLE, 0.62) or not s.over:
		VisitorSnack.serve()
		s.human.play(&"point", VisitorSnack.TABLE + Vector3.UP * 0.45)
		await s.wait(0.6)
		if s.over: return
		await s.wait(_say(s, "This is for HIM. Not for you. NO.", &"calm") + 0.3)
		s.human.stop_play()
	if s.over: return
	if World.light:                              # whoever goes to bed puts out the lamps
		for id: StringName in [&"floor_lamp", &"hood", &"bar_left", &"bar_right", &"entry_table"]: if World.light.is_on(id): World.light.switch(id, false)
		s.sound(&"switch", s.human.global_position + Vector3.UP)
	s.mind._wear = "pyjama"
	s.mind.wear_now()


## A light in the bedroom, slippers, a yawn. Robin looks at everything but the right thing.
static func _search(s: MindScene) -> void:
	var n := _night()
	s.human.sleep(false)
	s.mood(&"sleepy")
	s.mind.acts.bed_lamp(s, true)
	s.sound(&"yawn", null, 2.0)
	await s.wait(1.0)
	if s.over: return
	await s.wait(1.2)
	if s.over: return
	var up := false
	if s.mind.unseen(s.human.global_position):       # nobody sees how long it takes to get out of a bed
		for q: Vector3 in [Vector3(1.1, 0.0, 1.9), Vector3(1.8, 0.0, 0.7), Vector3(3.1, 0.0, 0.75)]:
			if not s.mind.unseen(q): continue
			s.human.teleport(q, PI * 0.5)
			up = true
			break
	if not up: await s.use(&"bed_edge")
	if s.over: return
	if n and n.is_on(): n.searching = true
	turn_to = null
	await s.go(Vector3(-0.75, 0.0, 1.75), &"walk")
	if s.over: return
	for k in 2:                                  # right, left, and right before him
		var p: Vector3 = VisitorNight.PLACES[n.hidden][0] if n and n.hidden != &"" else Vector3(-2.5, 0.0, 2.6)
		if k == 0:
			for a: Vector3 in [Vector3(-3.0, 1.0, -0.6), Vector3(-5.5, 1.2, 2.5)]:
				s.look(a)
				if await _heard(s): break
				await s.wait(0.9)
		else:
			await s.near(p, 0.95, &"tired")
			if s.over: return
			s.look(p + Vector3.UP * 1.2)
			for i in 9:
				if await _heard(s): break
				await s.wait(0.3)
		if s.over: return
	var c := World.cat
	if c:
		s.look(c)
		await s.face(c.global_position)
	if s.over: return
	await s.wait(_say(s, "SMOKEY. It is three in the morning.", &"sleepy") + 0.2)
	if s.over: return
	if VisitorSnack.biscuit() and await s.near(VisitorSnack.TABLE, 0.62, &"tired"):
		if s.over: return
		s.human.reach("r", VisitorSnack.biscuit_at(), &"down")
		await s.wait(0.8)
		if s.over: return
		VisitorSnack.eat_one()
		s.human.reach("r", s.human.mouth, &"up")
		await s.wait(0.6)
		s.sound(&"crunch", null, 0.0)
		s.human.let_go("r")
	s.look(null)
	await s.play(&"yawn", 3.0)
	if n: n.searching = false
	leaves = true
	done = true
	await s.use(&"bed", &"tired")
	leaves = false
	if s.over: return
	s.mind.acts.bed_lamp(s, false)
	s.human.sleep(true)


## Was that the cat? Robin turns to it.
static func _heard(s: MindScene) -> bool:
	if turn_to == null: return false
	var at: Vector3 = turn_to
	turn_to = null
	s.look(at)
	await s.face(at)
	if s.over: return true
	await s.wait(_say(s, String(["What is it, SMOKEY?", "What? There is nothing there.", "It is a lamp, SMOKEY."].pick_random()), &"sleepy") + 0.5)
	return true


# =====================================================================  the morning

## Presents. Prints of boots, and beside them prints of paws. And one boot.
static func morning(s: MindScene) -> void:
	s.most = 90.0
	s.human.sleep(false)
	s.mood(&"sleepy")
	await s.wait(1.0)
	var tree := Vector3(-0.95, 0.0, 3.45)
	if not await s.near(tree, 1.0): return
	s.look(tree + Vector3.UP * 0.1)
	s.mood(&"oh")
	Sfx.play(&"gasp", s.human.motion.head_at(), 0.0)
	await s.wait(1.6)
	if s.over: return
	await s.wait(_say(s, "I did not buy these.", &"surprised") + 0.4)
	if s.over: return
	var boots := World.get_tree().get_nodes_in_group(&"one_boot")
	if boots.is_empty(): return
	var b := boots[0] as Node3D
	if not await s.near(b.global_position, 0.75): return
	s.look(b)
	await s.order(s.human.crouch.bind(38.0, 0.55), 3.0)
	if s.over: return
	await s.wait(1.8)
	await s.order(s.human.crouch.bind(0.0, 0.0), 3.0)
	if s.over: return
	if World.cat:
		s.look(World.cat)
		await s.face(World.cat.global_position)
	await s.wait(_say(s, "...SMOKEY?", &"worried") + 1.0)
	if s.over: return
	var sim := World.sim as Sim
	if sim and sim.wear.head == "hat" and _night() and _night().jokes.dressed:          # a red cap with a white bobble, and nobody has bought one
		_night().jokes.dressed = false
		s.mood(&"oh")
		await s.wait(0.8)
		if s.over: return
		await s.wait(_say(s, "And WHO gave you that?", &"surprised") + 0.8)
	s.look(null)

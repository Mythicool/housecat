extends Node
## Robin reads the big carton. The little parcel stays the cat's to open.
const SCENES := [&"depot_parcel", &"depot_bell"]
var shelf: Node
var carton: Node3D


func setup(home: Node, box: Node3D) -> void:
	shelf = home
	carton = box
	HumanMind.add_scene(&"depot_parcel", _read)
	HumanMind.add_scene(&"depot_bell", _answer)


func _available() -> HumanMind:
	var h := World.human as Human
	if not h or not h.visible or not h.mind or h.motion.face.asleep: return null
	if h.activity in [&"sleep", &"away", &"bath", &"shower", &"call"]: return null
	if h.mind.scene and h.mind.scene.level >= HumanMind.CHORE: return null
	if h.hands.cat_on_arm or h.hands.broom or h.held("l") or h.held("r"): return null
	return h.mind


func arrive(label: StringName, thing: Prop) -> void:
	var mind := _available()
	if not mind: return
	var i := int(thing.get_meta(&"surprise", -1)) if is_instance_valid(thing) else -1
	mind.want(&"depot_parcel", HumanMind.SMALL, {"label": label, "slot": i}, 4.0)


func ring(n: int) -> void:
	var mind := _available()
	if mind: mind.want(&"depot_bell", HumanMind.SMALL, n, 4.0)


func cancel() -> void:
	# The house clock stops on a trip. Don't finish yesterday's delivery
	# when Robin wakes after the next trip, even if it was still queued.
	var h := World.human as Human
	if not h or not h.mind: return
	for w: Dictionary in h.mind._wants.duplicate():
		if w.id in SCENES: h.mind._wants.erase(w)
	if not h.mind.scene or h.mind.scene.id not in SCENES: return
	h.mind._cancel()
	h.stop_play()
	h.look(null)
	h.let_go("r")
	h.let_go("l")
	h.mind.things.clear()
	if h.way or h.trip: h.stop()
	else: h.stand()


func _answer(s: MindScene) -> void:
	var n := int(s.about)
	var door := carton.global_position
	s.look(door)
	if not await s.wait(minf(3.0, 0.36 * (n - 1))): return
	if not await s.near(door, 0.85, &"hurry" if n == 1 else (&"walk" if n == 2 else &"tired")): return
	if not await s.face(door): return
	s.human.say(["Coming!", "Hello?", "Nobody.", "I know it's you."][mini(n, 4) - 1])
	await s.play(&"facepalm" if n >= 3 else &"point", 1.3, door)


func _read(s: MindScene) -> void:
	var box := carton.global_position
	var how: StringName = s.about.label
	s.look(box + Vector3.UP * 0.25)
	var style: StringName = &"hurry" if how == &"express" else (&"tiptoe" if how == &"fragile" else &"walk")
	if not await s.near(box, 1.28 if how == &"dangerous" else 0.82, style): return
	if not await s.face(box): return
	if not await s.wait(0.12 if how == &"express" else 0.38): return
	var h := s.human
	var rim := box + Vector3.UP * 0.36 + h.global_basis.z * 0.23
	match how:
		&"fragile", &"heavy":
			var heavy := how == &"heavy"
			h.say("HEAVY. Really?" if heavy else "Careful. FRAGILE.")
			await s.order(h.crouch.bind(34.0 if heavy else 24.0, 0.80 if heavy else 0.58), 3.0)
			if s.over: return
			h.reach("r", rim + h.global_basis.x * 0.14, &"down")
			if heavy: h.reach("l", rim - h.global_basis.x * 0.14, &"down")
			if not await s.wait(0.65 if heavy else 1.2): return
			h.let_go("r")
			if heavy: h.let_go("l")
			s.sound(&"crinkle_box", rim, -6.0 if heavy else -13.0)
			await s.order(h.crouch.bind(0.0, 0.0), 3.0)
			if heavy: await s.play(&"flinch", 1.1)
		&"dangerous":
			h.say("Oh. DANGEROUS.")
			s.look(h.global_position + h.global_basis.x * 2.0 + Vector3.UP)
			await s.play(&"point", 1.6, rim)
		&"express":
			h.say("EXPRESS!", &"happy")
			await s.play(&"pant", 1.4)
		&"cat":
			h.say("One CAT.", &"happy")
			await s.order(FloorSeat.sit.bind(h, h.global_transform), 7.0)
			s.look(World.cat)
			await s.play(&"laugh", 2.4)
			await s.order(h.stand, 4.0)
		_:
			s.sound(&"sigh")
			h.say("AGAIN?")
			await s.play(&"facepalm", 1.65)
	if s.over: return
	await _peek(s, int(s.about.slot))
	if not s.over and shelf._bow: await s.mind.acts.photo(s)


func _peek(s: MindScene, i: int) -> void:
	# Every tear replaces the Prop. Follow the slot for a few beats, even
	# if the cat drops the parcel or STOP freezes Robin in mid-sentence.
	if i < 0: return
	for beat in 12:
		var p: Prop = shelf.gifts.get(i)
		if not is_instance_valid(p) or s.human.global_position.distance_to(p.global_position) > 3.0: return
		s.look(p.center())
		if p.has_meta(&"depth"):
			match i:
				0:
					s.human.say("Where was I?")
					await s.play(&"flinch", 1.1)
				1: await _at_door(s)
				2:
					s.look(p)
					await s.play(&"point", 1.3, p.center())
				3:
					s.human.say("It's snowing.")
					await s.play(&"facepalm", 1.5)
				4:
					s.human.say("Another BOX?", &"happy")
					await s.play(&"laugh", 1.6)
			return
		if beat == 0: s.human.say("For me?", &"happy")
		if not await s.wait(0.18): return


func _at_door(s: MindScene) -> void:
	var door := carton.global_position + Vector3(-0.4, 1.4, 0.8)
	s.look(door)
	if not await s.face(door): return
	s.human.say("Hello?")
	await s.play(&"point", 1.1, door)

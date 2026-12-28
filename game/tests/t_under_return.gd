extends "res://tests/under_bench.gd"
## What the house knows of a visit, and what the hall keeps of one (docs/under/REVIEW.md: home2 to home6, life6, stalls10). Every part stands alone:
## BLIND=1 .. --auto=t_under_return --mods=core,gen,house,props,cat,human,sim,ui,goat --ui --mind --only=keys,wish,mug,applause,mess,pause,slide,vacuum

const PARTS := [&"keys", &"wish", &"mug", &"applause", &"mess", &"pause", &"slide", &"vacuum"]


func go() -> void:
	var sim := World.sim as Sim
	sim.begin_life()
	sim.wake_up()
	await there()
	await home()
	for part: StringName in PARTS:
		if not wants(part): continue
		print("  --- ", part)
		await call("_" + part)
		if World.state == &"paused": World.ui.go_on()
		if under.inside: await home()
		await secs(0.5)


## Waits until the test is true, at most so many seconds.
func _until(what: Callable, most := 8.0) -> bool:
	var t0 := Engine.get_physics_frames()
	while not what.call():
		if Engine.get_physics_frames() - t0 > most * 60.0: return false
		await get_tree().process_frame
	return true


## As if the cat had pushed it over an edge up there.
func _let_fall(p: Prop, from: Vector3) -> void:
	p.global_position = from
	p.reset_physics_interpolation()
	p.start_again()
	p.touch(&"cat")


## A wish that comes true in the hall is told at home (home2).
func _wish() -> void:
	var hud: Node = World.ui.hud
	var sim := World.sim as Sim
	var wish := {}
	for w: Dictionary in sim.wishes.today:
		if not w.done and not ["tag", "room", "activity", "hours"].any(func(k: String) -> bool: return (w.when as Dictionary).has(k)): wish = w
	if not expect(not wish.is_empty(), "there is a wish that can come true anywhere"): return
	hud._busy_note = false
	hud._show_wish(wish)
	var counted: int = sim.stats.wishes
	await under.enter(&"test")
	hud._news.clear()
	wish.have = int(wish.n) - 1
	sim.wishes.hear(wish.event)
	expect(wish.done and sim.stats.wishes == counted + 1, "'%s' comes true in the hall, and it counts" % wish.words)
	await wait(5)
	expect(not hud._note.visible, "the note of the house is not to be seen meanwhile")
	await under.leave(&"test")
	expect(hud._news.has(["A wish came true", wish.words]), "at home it is told: %s" % [hud._news])
	await wait(5)
	var now: Dictionary = hud.wish_now()
	expect(hud._note.visible and now.get("id") != wish.id and not now.get("done", true), "and the note asks for an open wish at once: '%s'" % now.get("words"))


## What falls down there leaves no trace in the house (home3).
func _mug() -> void:
	var memory := HouseMemory.me
	var staff := HouseStaff.now
	await under.enter(&"test")
	memory.today.clear()
	staff.left = 30.0
	var owed: int = staff._owed
	var thing: Prop
	for p: Object in under.part(&"cliffs").pieces.all: if p.kind == &"mug": thing = p.thing
	var fell := []
	var hear := func(p: Node, _speed: float, by_cat: bool) -> void: if p == thing: fell.append(by_cat)
	Bus.prop_fell.connect(hear)
	_let_fall(thing, Vector3(30.0, 7.0, 12.5))
	expect(await _until(func() -> bool: return not is_instance_valid(thing) or thing.is_broken), "a mug breaks in the hall")
	Bus.prop_fell.disconnect(hear)
	expect(fell.has(true), "and everybody hears that the cat has done it: %s" % [fell])
	expect(memory.today.is_empty(), "Robin does not remember it tomorrow: %s" % memory.today)
	expect(staff._owed == owed, "and the staff does not thank for it")
	expect(not Bus.run_banked.is_connected(PetCams.me._on_run), "no film gets its words from a run down here")
	staff.left = 0.0
	await under.leave(&"test")
	expect(Bus.prop_fell.is_connected(memory._on_fell) and Bus.prop_broke.is_connected(staff._on_broke) and Bus.run_banked.is_connected(PetCams.me._on_run) and Bus.trick.is_connected(PetCams.me._on_trick), "at home all of them listen again")


## Robin has seen the cat crawl below the sofa, but not the run in the hall (home4).
func _applause() -> void:
	var mind: Object = World.human.get("mind")
	var wants_it := func() -> bool: return mind._wants.any(func(w: Dictionary) -> bool: return w.id == &"stunt")
	mind.senses.seen = true
	mind.senses.unseen_for = 0.4
	await under.enter(&"test")
	Bus.run_banked.emit(900, ["Fly", "Slide", "Land"], &"under")
	expect(not wants_it.call(), "nobody applauds a run in the hall")
	await under.leave(&"test")
	expect(is_equal_approx(mind.senses.unseen_for, 0.4), "and Robin knows as before when they have seen the cat last: %.2f" % mind.senses.unseen_for)
	mind.senses.seen = true
	if not World.human.motion.face.asleep:
		Bus.run_banked.emit(900, ["Fly", "Slide", "Land"], &"living")
		expect(wants_it.call(), "the same run at home is applauded")
		mind._wants.clear()


func _litter() -> Array:
	return (get_tree().get_nodes_in_group(&"mess") + get_tree().get_nodes_in_group(&"shard")).filter(func(n: Node) -> bool: return Under.is_in((n as Node3D).global_position) and not n.is_queued_for_deletion())


## The buttons of a broken jar move with the pan, and at the next visit the hall is clean (home5).
func _mess() -> void:
	await under.enter(&"test")
	expect(_litter().is_empty(), "the hall is clean")
	var cliffs: Node = under.part(&"cliffs")
	var pan: Node3D = cliffs.scale_._pans[0]
	var jar: Object
	for p: Object in cliffs.pieces.all: if p.kind == &"jar" and p.o.get("holds") == "buttons": jar = p
	var thing := jar.thing as Prop
	_let_fall(thing, pan.global_position + Vector3(0.05, 6.0, 0.05))
	var heap := []
	expect(await _until(func() -> bool:
		heap.assign(_litter().filter(func(n: Node) -> bool: return n is Grains and (n as Grains).kind == &"buttons"))
		return not heap.is_empty()), "a jar of buttons breaks in a pan of the scale")
	if heap.is_empty(): return
	var buttons := heap[0] as Node3D
	await wait()
	var above := buttons.global_position.y - pan.global_position.y
	var least := pan.global_position.y
	var most := least
	var worst := 0.0
	for i in 300:
		await get_tree().physics_frame
		least = minf(least, pan.global_position.y)
		most = maxf(most, pan.global_position.y)
		worst = maxf(worst, absf(buttons.global_position.y - pan.global_position.y - above))
	expect(most - least > 0.10 and worst < 0.005, "the pan goes %.2f m up and down, and the buttons go with it (at most %.1f mm beside)" % [most - least, worst * 1000.0])
	print("  litter: ", _litter().size())
	await home()
	expect(_litter().is_empty(), "swept after the visit: %s" % [_litter()])
	await under.enter(&"test")
	expect(_litter().is_empty() and cliffs.pieces.is_home(jar), "at the next visit the jar stands there again, and nothing else")


## The pause page can be seen also when the eyes are shut, and a trip that is broken off leaves nobody in the dark (home6).
func _pause() -> void:
	var lids: Eyelids = under.way_in.travel.eyes
	for down: bool in [true, false]:
		if down: under.enter(&"sofa")
		else: under.leave(&"bellows")
		var way := "down" if down else "home"
		if not expect(await _until(func() -> bool: return lids.amount > 0.9), "it gets dark on the way " + way): return
		World.ui.pause()
		await wait(5)
		expect(World.state == &"paused" and not lids.is_visible_in_tree(), "the pause page can be seen in the dark")
		World.ui.go_on()
		await wait()
		expect(lids.is_visible_in_tree(), "then it is dark again")
		await _until(func() -> bool: return not under.is_travelling)
		await secs(0.4)
		expect(under.inside == down and lids.amount < 0.01 and not (World.cat as Cat).locked, "and the way %s goes on to its end" % way)
	under.enter(&"sofa")
	expect(await _until(func() -> bool: return lids.amount > 0.1 and lids.amount < 0.9), "the lids are closing")
	Bus.spells_end.emit(&"vet")
	await secs(1.5)
	expect(lids.amount < 0.01 and not under.inside and not under.is_travelling and not (World.cat as Cat).locked, "the vet comes: the cat is at home and sees, %.2f" % lids.amount)


## The first pictures of the house take long. Nobody sees them, the eyes are still shut (stalls10).
func _slide() -> void:
	var lids: Eyelids = under.way_in.travel.eyes
	await under.enter(&"test")
	under.leave(&"bellows")
	if not expect(await _until(func() -> bool: return not under.inside), "the bellows bring the cat home"): return
	var dark := 0
	while under.is_travelling and lids.amount > 0.99:
		await get_tree().process_frame
		dark += 1
	expect(dark >= 3, "the first %d pictures of the house are drawn behind shut eyes" % dark)
	await _until(func() -> bool: return not under.is_travelling)
	await secs(0.4)
	expect(lids.amount < 0.01 and not (World.cat as Cat).locked, "then the eyes open, and the cat has its keys")


## The robot vacuum eats coins and buttons, but no keepsake (life6).
func _vacuum() -> void:
	var robot := RobotVac.now
	if not expect(robot != null, "there is a robot"): return
	await under.enter(&"test")
	var relics: Dictionary = under.part(&"lost").relics
	var cat := World.cat as Cat
	var mouth := cat.get_node(^"Mouth") as CatMouth
	for id: String in ["ring", "puzzle"]:
		if not under.inside: await under.enter(&"test")
		var p := relics[id] as Prop
		cat.teleport(p.global_position + Vector3(0, 0.018, 0.24), 0.0)
		await wait(3)
		mouth._grab(p)
		if not expect(cat.holding == p, "the cat takes '%s'" % p.title): return
		await under.leave(&"test")
		cat.teleport(Vector3(-3.31, 0.02, 1.59), 0.0)          # beside the rug: on it the keepsake would be a gift
		await wait(5)
		mouth.drop()
		await wait(5)
		if not expect(is_instance_valid(p) and p in Props.all, "'%s' lies on the bare floor" % p.title): return
		p.global_position = robot.global_position + Vector3.UP * 0.01
		var coin := Props.make(&"coin", p.global_transform, {}, false)
		robot._eat()
		expect(coin.is_queued_for_deletion() and is_instance_valid(p) and not p.is_queued_for_deletion() and p in Props.all, "the robot eats a coin and leaves the keepsake '%s' alone" % p.title)
		p.global_position = Vector3(-2.2, 0.03, 0.9)
		p.reset_physics_interpolation()


func _keys() -> void:
	await there()
	var cat := World.cat as Cat
	await secs(0.6)
	print("state ",World.state, " cat ",cat.global_position," parts ",under._order)
	if World.ui and World.ui.hud:
		var h: Node = World.ui.hud
		for i in 2:
			hold("sense")
			await secs(0.45)
			print("sense #",i+1," amount=",h.scents.amount," cooldown=",h.scents._again," marks=",h.scents.marks.size())
			expect(h.scents.marks.is_empty(),"no house marks on use %d" % (i+1))
			release("sense")
			await secs(0.45)
	var can := Hours.me.can
	var f := FoodCan.on_counter()
	print("can input ",can.is_processing_input()," physics ",can.is_physics_processing()," tin ",f)
	if f:
		var tin := f.prop
		tin.touch(&"cat")
		World.noise(tin.global_position,0.5,&"fall",tin)
		print("house can left ",can.left," jump available ",can.takes(&"jump")," valid destination ",can.place_by(tin)!=null)
		expect(can.left <= 0.0, "late house can offers no warp")
		await press("meow",0.05)
		await press("jump",0.05)
		await secs(0.6)
		print("warp ",can.going," ticking ",cat.is_physics_processing()," body visible ",cat.get_meta("body").visible," state ", World.state)
		expect(cat.is_physics_processing() and can.going < 0.0,"a late house can does not take control")
		can.stop()
		await secs(0.4)
	cat.teleport(Under.HERE,Under.EAST)
	await secs(0.35)
	var p := Props.make(&"button", Transform3D(Basis.IDENTITY,cat.global_transform * Vector3(0.14,0.02,-0.21)), {},false)
	await wait(6)
	var charm: Node = Charms.me.all[&"static"]
	charm.use()
	await secs(0.45)
	print("claimed ",p.claimed_by," prop ",p.global_position, " home ",p.home.origin)
	expect(p.claimed_by == &"static","Static Fur picked up the Under button")
	await under.leave(&"test")
	expect(can.is_processing_input() and can.is_physics_processing() and can.left <= 0.0, "house controls restored without a queued offer")
	print("now ",p.global_position," claimed ",p.claimed_by," active ",p in Props.all," visible ",p.visible," mode ",p.process_mode)
	expect(not p in Props.all and not p.visible,"non-mouth prop is asleep, not in house")
	await secs(0.35)
	var dust: Node = under.part(&"sneeze").home
	var tracks := World.props.get_node_or_null(^"Prints") as Prints
	if tracks:
		dust.start(0.6)
		tracks.soak(&"milk")
		var before := tracks.count
		tracks._step(0,cat.global_position)
		var n := before % Prints.MOST
		var rgb := tracks.multimesh.get_instance_custom_data(n)
		dust._paws()
		var after := tracks.multimesh.get_instance_custom_data(n)
		print("milk print ",tracks.count-before," kind ",tracks._kind[0]," color ",rgb," -> ",after)
		expect(before+1==tracks.count and rgb.is_equal_approx(after),"milk print retains its color")



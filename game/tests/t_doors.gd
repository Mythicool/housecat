extends CatBench
## Doors (docs/briefs/G10.md): under them like a liquid, one paw, the door service.
##   BLIND=1 TAG=x bash tools/gd.sh 200 -- --auto=t_doors --mods=core,gen,house,props,cat --only=under,locked,half --rounds=2
##   under   every inner door from both sides, --rounds times: through it, on the paws, never inside of the leaf        locked  the same with a lock
##   paw     one arm below every door from both sides: it finds a hair tie and brings it back; walls still stop the usual paw    foot  a foot and a hand of Robin (--mind)
##   service two meows, and Robin opens the door six times, a little nearer to despair each time (--mind)    how  a cat below a shut door, and Robin on the other side (--mind)
##   save    the stage of the service is kept, a new day begins kindly; the view of the doll's house gives everything back
##   speed   pictures per second with the house cut open, half a cat in each room (QUIET=1, not in the usual list)
##   half    it lies still in the middle, longer than the rescue of a lost cat takes, and every way out of there

var cat: Cat


func go() -> void:
	cat = World.cat as Cat
	World.set_state(&"playing")
	if DoorView.now == null: World.stage.add_child(DoorView.new())          # without the module "goat"
	if PawSearch.now == null: World.stage.add_child(PawSearch.new())
	if DoorService.now == null: World.stage.add_child(DoorService.new())
	await ticks(30)
	for part in World.arg("only", "under,locked,half,paw").split(","):
		print("--- ", part)
		await call("_part_" + part)
		_let_go()


func ticks(n := 1) -> void: for i in n: await get_tree().physics_frame


func _let_go() -> void: for a: String in _down.keys(): release(a)


func inner() -> Array: return (World.house as House).doors.values().filter(func(d: Door) -> bool: return d.title != &"front")


func shut(d: Door) -> void:
	d.angle = 0.0
	d.speed = 0.0
	d._goal = -1.0
	d._apply()


## Before a shut door. side: 1 in the room into which it opens, -1 outside of it.
func stand(d: Door, side: float, along := 0.5) -> void:
	_let_go()
	shut(d)
	var p := d.place(d.wide * along, side * 0.36)
	var to := d.into() * -side
	cat.teleport(Vector3(p.x, 0.02, p.z), atan2(-to.x, -to.z))
	await ticks(10)
	shut(d)
	(World.cam as CatCamera).yaw = atan2(-to.x, -to.z)


## How deep the round body of the cat is inside of something solid.
func is_stuck() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.055
	q.shape = s
	q.collision_mask = World.SOLID
	q.transform.origin = cat.global_position + Vector3.UP * 0.085
	return not cat.space.intersect_shape(q, 1).is_empty()


## Holds the keys until the cat is out again. [seconds, on the other side?, what is wrong]
func through(d: Door, side: float, along := 0.5) -> Array:
	await stand(d, side, along)
	var rescued := cat.rescues
	hold("sneak")
	hold("forward")
	var n := 0
	while cat.squeeze.door == null and n < 90:
		await ticks()
		n += 1
	if cat.squeeze.door == null: return [0.0, false, "it did not begin, wish %s, at %s" % [cat.wish.snappedf(0.1), d.beside(cat.global_position).snappedf(0.01)]]
	n = 0
	while cat.squeeze.door and n < 300:
		await ticks()
		n += 1
	_let_go()
	await ticks(12)
	var p := d.beside(cat.global_position)
	var wrong := ""
	if cat.mode != Cat.Mode.GROUND: wrong = "mode %d" % cat.mode
	elif is_stuck(): wrong = "it is stuck at %s" % cat.global_position.snappedf(0.01)
	elif not d.is_shut(): wrong = "the door stands open, %.2f" % d.angle
	elif d.is_held(): wrong = "the door is still held"
	elif cat.rescues != rescued: wrong = "it had to be rescued"
	return [n / 60.0, p.y * side < -0.2, wrong]


func _every_door(rounds: int, locked: bool) -> void:
	for d: Door in inner():
		var was := d.locked
		d.locked = locked
		for side: float in [1.0, -1.0]:
			var good := 0
			var bad: Array[String] = []
			var longest := 0.0
			for i in rounds:
				var r := await through(d, side, lerpf(0.2, 0.8, fposmod(i * 0.618 + 0.5, 1.0)))
				longest = maxf(longest, r[0])
				if r[1] and r[2] == "": good += 1
				else: bad.append("round %d: %s" % [i, r[2] if r[2] != "" else "it is not on the other side"])
			expect(good == rounds and longest < 1.6, "%s, %s: %d of %d, at most %.2f s %s" % [d.title, "out of the room" if side > 0.0 else "into the room", good, rounds, longest, "  ".join(bad.slice(0, 3))])
		d.locked = was


func _part_under() -> void: await _every_door(int(World.arg("rounds", "2")), false)
func _part_locked() -> void: await _every_door(int(World.arg("rounds", "1")), true)


## Into the middle, and there the hand lets go.
func _into_the_middle(d: Door, side: float) -> bool:
	await stand(d, side)
	hold("sneak")
	hold("forward")
	for i in 200:
		await ticks()
		if cat.squeeze.door and cat.squeeze.at > -0.03: break
	_let_go()
	await ticks(40)
	return cat.squeeze.is_half()


func _part_half() -> void:
	var d: Door = (World.house as House).doors[&"hall_bath"]
	var rescued := cat.rescues
	if not expect(await _into_the_middle(d, -1.0), "it lies still in the middle, %.2f m" % cat.squeeze.at): return
	await ticks(240)
	expect(cat.squeeze.is_half() and cat.rescues == rescued, "and four seconds later it still does, nobody has rescued it")
	expect(cat.squeeze.high_at(cat.squeeze.gap_at) < 0.09 or DisplayServer.get_name() == "headless", "in the gap it is as thin as the gap: %.3f" % cat.squeeze.high_at(cat.squeeze.gap_at))
	press("jump")
	await ticks(60)
	expect(cat.mode == Cat.Mode.GROUND and d.beside(cat.global_position).y > 0.2 and not is_stuck(), "jump: out on the side of the head, %s" % d.beside(cat.global_position).snappedf(0.01))
	await _into_the_middle(d, -1.0)
	hold("back")
	await ticks(70)
	_let_go()
	expect(cat.mode == Cat.Mode.GROUND and d.beside(cat.global_position).y < -0.2 and not is_stuck(), "back: out where it came from, %s" % d.beside(cat.global_position).snappedf(0.01))
	await _into_the_middle(d, 1.0)
	press("flop")
	await ticks(60)
	expect(cat.mode == Cat.Mode.FLOP and absf(d.beside(cat.global_position).y) > 0.15, "flop: limp beside the door, %s" % d.beside(cat.global_position).snappedf(0.01))
	press("jump")
	await ticks(50)
	await _into_the_middle(d, 1.0)
	cat.launch(Vector3(0, 3, 0), &"test")
	await ticks(90)
	expect(cat.mode == Cat.Mode.GROUND and not is_stuck() and not d.is_held(), "thrown out of the middle: %s" % d.beside(cat.global_position).snappedf(0.01))
	await _into_the_middle(d, -1.0)
	Bus.spells_end.emit(&"paused")
	await ticks(5)
	expect(cat.mode == Cat.Mode.GROUND and not is_stuck() and not d.is_held(), "the end of all spells: %s" % d.beside(cat.global_position).snappedf(0.01))
	await _into_the_middle(d, -1.0)
	d.open_to(80.0)
	await ticks(110)
	expect(cat.mode == Cat.Mode.GROUND and d.angle > 0.8 and not is_stuck(), "somebody opens the door: the cat is out, the door is open %.2f" % d.angle)
	expect(cat.rescues == rescued, "never rescued")


func _part_paw() -> void:
	var me := PawSearch.now
	var tricks: Array[StringName] = []
	var listen := func(id: StringName, _w: String, _n: int, _p: Vector3) -> void: tricks.append(id)
	Bus.trick.connect(listen)
	for d: Door in inner():
		for side: float in [1.0, -1.0]:
			await stand(d, side)
			for p: Prop in Props.near(d.place(d.wide * 0.5, 0.0), 1.3): if minf(p.look.box.size.x, minf(p.look.box.size.y, p.look.box.size.z)) < 0.06 and p.global_position.y < 0.2: p.queue_free()
			await ticks(3)
			var at := d.place(d.wide * 0.5, -side * 0.55)
			var tie := Props.make(&"hair_tie", Transform3D(Basis.IDENTITY, Vector3(at.x, 0.02, at.z)), {}, false)
			await ticks(20)
			tricks.clear()
			hold("paw")
			await ticks(30)
			var began := me.on and cat.pose == &"reach"
			var n := 0
			var most := 0.0
			while me.on and n < 260:
				await ticks()
				most = maxf(most, me.beyond())
				if n == 200: release("paw")
				n += 1
			_let_go()
			await ticks(20)
			var back := d.beside(tie.global_position).y * side if is_instance_valid(tie) else 0.0
			expect(began and back > 0.02 and tricks.has(&"one_paw") and not me.on and cat.mode == Cat.Mode.GROUND and not d.is_held() and not is_stuck() and not cat.driver.is_valid() and not cat.is_busy() and tie.claimed_by == &"",
				"%s %+.0f: began %s, %.2f m beyond the door, the hair tie lies at %+.2f, tricks %s" % [d.title, side, began, most, back, tricks])
			if is_instance_valid(tie): tie.queue_free()
	# the usual paw finds nothing behind a door
	var d: Door = inner()[0]
	await stand(d, 1.0)
	var at := d.place(d.wide * 0.5, -0.12)
	var tie := Props.make(&"hair_tie", Transform3D(Basis.IDENTITY, Vector3(at.x, 0.02, at.z)), {}, false)
	cat.teleport(d.place(d.wide * 0.5, 0.20), cat.yaw)
	await ticks(20)
	expect((cat.get_node(^"Paw") as CatPaw).target != tie, "the usual paw does not reach through the door")
	press("paw", 0.08)
	await ticks(30)
	expect(not me.on, "a tap is no search")
	tie.queue_free()
	# broken off in the middle
	await stand(d, 1.0)
	hold("paw")
	await ticks(70)
	expect(me.on and me.beyond() > 0.2, "the arm is out, %.2f m" % me.beyond())
	cat.launch(Vector3(0, 3, 0), &"test")
	await ticks(90)
	_let_go()
	expect(not me.on and not cat.driver.is_valid() and not d.is_held() and cat.squeeze.arm.length() < 1.2 and not cat.squeeze._shown, "thrown away: the arm is gone, arm %s" % cat.squeeze.arm)
	await ticks(60)
	await stand(d, 1.0)
	hold("paw")
	await ticks(60)
	d.open_to(80.0)
	await ticks(100)
	_let_go()
	expect(not me.on and d.angle > 0.8, "somebody opens the door: %.2f" % d.angle)
	Bus.trick.disconnect(listen)


## With Robin behind the door: a foot in the way, and a handshake. Needs --mind.
func _part_foot() -> void:
	var me := PawSearch.now
	var r := World.human as Human
	var d: Door = (World.house as House).doors[&"entry_bedroom"]
	var side := -1.0 if Plan.OPENINGS[&"entry_bedroom"].into == &"bedroom" else 1.0
	r.mind._cancel()
	r.mind.has_day = false
	await stand(d, side)
	var at := d.place(d.wide * 0.5, -side * 0.62)
	r.teleport(Vector3(at.x, 0.0, at.z), 0.0)
	await ticks(30)
	hold("paw")
	for i in 240:
		await ticks()
		if me.touches > 0: break
	expect(me.touches > 0, "the paw finds a foot, %.2f m beyond" % me.beyond())
	_let_go()
	await ticks(200)
	at = d.place(d.wide * 0.5, -side * 2.0)
	for p: Prop in Props.near(d.place(d.wide * 0.5, 0.0), 1.6): if minf(p.look.box.size.x, minf(p.look.box.size.y, p.look.box.size.z)) < 0.06 and p.global_position.y < 0.2: p.queue_free()
	r.stop()
	r.teleport(Vector3(at.x, 0.0, at.z), 0.0)
	r.mind._last.clear()
	r.mind._cancel()
	me._given[d.title] = World.clock.day
	await stand(d, side)
	await ticks(30)
	hold("paw")
	await ticks(20)
	var list: Array[Image] = []
	for i in 720:
		await ticks()
		if World.arg("shots", "") != "" and (me._hand > 0.0 and i % 20 == 0) and me.on: list.append(await picture(480))
		if me.shakes > 0 and me._hand <= 0.0 or not me.on: break
	if not list.is_empty(): paste("doors_shake", list, 3)
	expect(me.shakes > 0, "Robin shakes hands with it: %s, %.2f m beyond, %.1f s, finds %d, hooked %s, Robin %.1f m away, %s, scene %s, rooms %s %s" % [me.on, me.beyond(), me._time, me.finds, me.hooked, r.global_position.distance_to(me.tip()), r.motion.posture, r.mind.scene.id if r.mind.scene else &"", Plan.room_at(me.tip()), Plan.room_at(r.global_position)])
	_let_go()
	await ticks(240)
	expect(not me.on and cat.mode == Cat.Mode.GROUND and not d.is_held(), "and everybody goes on, Robin does %s" % r.activity)


func _part_speed() -> void:
	var d: Door = (World.house as House).doors[&"hall_bath"]
	await stand(d, -1.0)
	await wait(120)
	await perf("before the door", 3.0)
	await _into_the_middle(d, -1.0)
	await wait(60)
	await perf("cut open", 3.0)


func _quiet_robin(at: Vector3) -> Human:
	var r := World.human as Human
	r.mind.has_day = false
	r.mind._cancel()
	r.mind._last.clear()
	r.mind._wants.clear()
	r.stop()
	r.teleport(at, 0.0)
	await ticks(20)
	return r


## Meow, meow. Walks onto the sill, looks, and goes back (or through). Returns what Robin has said.
func _call(d: Door, side: float, goes_in: bool, film := "") -> Array:
	var me := DoorService.now
	var said: Array = []
	var hear := func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w)
	Bus.human_said.connect(hear)
	var list: Array[Image] = []
	await stand(d, side)
	var there := cat.global_position
	var was := me.served
	var looked := me.looked
	press("meow", 0.05)
	await ticks(50)
	press("meow", 0.05)
	var t := 0
	var state := 0
	while t < 60 * 48:
		await ticks()
		t += 1
		if film != "" and t % 90 == 0 and list.size() < 15:
			look(d.place(d.wide * 0.5 + 1.75, side * 1.45) + Vector3.UP * 0.95, d.place(d.wide * 0.5, side * 0.3) + Vector3.UP * 0.75, 72.0)
			list.append(await picture(480))
		if state == 0 and me.served > was:
			state = t
			var to := d.place(d.wide * 0.5, -side * (0.9 if goes_in else 0.1))
			cat.teleport(Vector3(to.x, there.y, to.z), cat.yaw)
		if state > 0 and not goes_in and t == state + 90: cat.teleport(there + d.into() * side * 0.75, cat.yaw)
		if state > 0 and t > state + 60 and (World.human as Human).mind.scene == null: break
	Bus.human_said.disconnect(hear)
	if not list.is_empty(): paste(film, list, 3)
	print("  said  ", t / 60.0, " s  ", said)
	return [me.served - was, me.looked - looked, t / 60.0]


func _part_service() -> void:
	var me := DoorService.now
	var tricks := []
	Bus.trick.connect(func(id: StringName, _w: String, n: int, _p: Vector3) -> void: if id in [&"butler", &"shoe"]: tricks.append(n))
	var d: Door = (World.house as House).doors[&"entry_bedroom"]
	var r := await _quiet_robin(Vector3(1.4, 0.0, 3.2))
	me.unpack({})
	if World.arg("shots", "") != "":                     # pictures of two stages only
		for n: int in [int(World.arg("stage", "3"))]:
			me.unpack({"stage": n})
			await _quiet_robin(Vector3(1.4, 0.0, 3.2))
			await _call(d, -1.0, false, "doors_service%d" % n)
		return
	var a := await _call(d, -1.0, true)
	expect(a[0] == 1 and a[1] == 0 and me.stage == 0, "the cat goes in: served, and nothing gets worse %s" % [a])
	for n in 6:
		if n == 4:                                       # there lies the shoe
			expect(d.is_held() and is_instance_valid(me.shoe) and d.angle > 1.2, "a shoe holds the door open, %.2f" % d.angle)
			me.shoe.touch(&"cat")
			me.shoe.linear_velocity = Vector3.ZERO
			me.shoe.global_position += d.into() * 0.35
			await ticks(150)
			expect(not d.is_held() and d.is_shut(), "the shoe is pushed away: the door falls shut, %.2f" % d.angle)
		r = await _quiet_robin(Vector3(1.4, 0.0, 3.2))
		a = await _call(d, -1.0, false)
		expect(a[0] == 1 and a[1] == 1 and me.stage == n + 1 and (n == 3 or d.angle < 0.15), "just looking %d: %s, stage %d, Robin %s, door %.2f" % [n + 1, a, me.stage, r.motion.posture, d.angle])
	expect(tricks == [20, 30, 45, 70, 35, 70, 70], "tricks %s" % [tricks])
	# from inside, and at every other door
	for x: Array in [[&"entry_bedroom", 1.0, Vector3(4.4, 0.0, 1.6)], [&"hall_bath", -1.0, Vector3(1.4, 0.0, 2.0)], [&"hall_office", -1.0, Vector3(1.4, 0.0, 2.0)], [&"utility_hall", -1.0, Vector3(1.4, 0.0, 2.0)], [&"kitchen_utility", -1.0, Vector3(-3.4, 0.0, -1.6)], [&"hall_office", 1.0, Vector3(1.4, 0.0, 2.0)]]:
		me.unpack({})
		for q: Door in inner(): if q.title != x[0]: q.open_to(85.0)
		await _quiet_robin(x[2])
		a = await _call((World.house as House).doors[x[0]], x[1], false)
		expect(a[0] == 1 and a[1] == 1, "%s, cat at %+.0f, Robin from %s: %s" % [x[0], x[1], Plan.room_at(x[2]), a])
	(World.human as Human).mind.scene = null


func _part_how() -> void:
	var d: Door = (World.house as House).doors[&"entry_bedroom"]
	var r := await _quiet_robin(Vector3(4.2, 0.0, 0.9))
	var said := []
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	var to := d.place(0.4, 0.0)
	r.teleport(Vector3(4.2, 0.0, 0.9), atan2(4.2 - to.x, 0.9 - to.z))
	var a := await through(d, -1.0)
	await ticks(40)
	expect(a[1] and not said.is_empty(), "Robin has something to say: %s" % [said])


func _part_save() -> void:
	var me := DoorService.now
	me.stage = 3
	var kept := me.pack()
	me.unpack({})
	expect(me.stage == 0, "a new life begins kindly")
	me.unpack(kept)
	expect(me.stage == 3, "the stage is kept")
	Bus.morning.emit(2)
	expect(me.stage == 0, "a new day too")
	var d: Door = (World.house as House).doors[&"hall_bath"]
	await _into_the_middle(d, -1.0)
	var v := (World.house as House).view
	expect(DoorView.now.much > 0.9 and v.also.has(&"bath") and v.also.has(&"hall") and (World.cam as Camera3D).near > 0.3, "cut open: %.2f, rooms %s, near %.2f" % [DoorView.now.much, v.also, (World.cam as Camera3D).near])
	expect(DoorView.now.cost_usec < 1500, "the view costs %d microseconds" % DoorView.now.cost_usec)
	press("jump")
	await ticks(90)
	expect(DoorView.now.much <= 0.0 and v.also.is_empty() and is_equal_approx((World.cam as Camera3D).near, CatCamera.NEAR) and not DoorView.now._sheet.visible, "and shut again: rooms %s, near %.3f" % [v.also, (World.cam as Camera3D).near])


# --- pictures: WIN=1 SIZE=960x540 .. --only=film --views=side,behind --every=8 ---

## The eye beside the cat in the line of the wall, or behind it on the floor.
func _film_eye(view: String, d: Door, side: float) -> void:
	var lane := cat.squeeze._lane if cat.squeeze.door else d.beside(cat.global_position).x
	match view:
		"side":
			var left := -1.0 if lane > d.wide * 0.5 else 1.0
			look(d.place(lane + 0.85 * left, 0.0) + Vector3.UP * 0.17, d.place(lane, 0.0) + Vector3.UP * 0.07, 62.0)
			eye.near = 0.60
		"behind": look(d.place(lane + 0.12, side * 0.95) + Vector3.UP * 0.30, d.place(lane, 0.0) + Vector3.UP * 0.05, 52.0)
		"before": look(d.place(lane + 0.35, -side * 0.85) + Vector3.UP * 0.16, d.place(lane, -side * 0.1) + Vector3.UP * 0.06, 52.0)


func _part_film() -> void:
	var d: Door = (World.house as House).doors[StringName(World.arg("door", "hall_bath"))]
	var side := float(World.arg("side", "-1"))
	var every := int(World.arg("every", "8"))
	(World.house as House).view.on = false
	for view in World.arg("views", "side").split(","):
		await stand(d, side)
		if World.arg("act", "under") == "paw":
			PawSearch.now._given.clear()
			hold("paw")
		else:
			hold("sneak")
			hold("forward")
		var list: Array[Image] = []
		await wait(int(World.arg("skip", "0")))
		for i in int(World.arg("shots", "12")):
			for k in every: await wait(1)
			if view != "game": _film_eye(view, d, side)
			if World.arg("still", "") != "" and cat.squeeze.door and cat.squeeze.at > float(World.arg("still", "")): _let_go()
			await wait(1)
			list.append(await picture(int(World.arg("wide", "480"))))
		_let_go()
		paste("doors_%s_%s" % [d.title, view], list, int(World.arg("columns", "3")))
		game_view()
		if eye: eye.near = 0.02
		await ticks(40)

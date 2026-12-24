extends CatBench
## The set pieces, played with real keys.   TAG=set bash tools/gd.sh 90 --audio-driver Dummy --resolution 640x360 -- --auto=t_set --mods=core,gen,house,props,cat --only=tree
## --only=tree,robot,curtain,paper,tap ...   --look: only pictures of the piece (sheet set_<name>)   --film: pictures while it is played   --hour=13

var cat: Cat
var bot: CatBot
var points := {}                 ## kind of mischief -> points
var film: CatFilm


func go() -> void:
	cat = World.cat
	bot = CatBot.new(self)
	film = CatFilm.new(self)
	World.set_state(&"playing")
	Bus.mischief.connect(func(kind: StringName, _w: Node, p: int, _at: Vector3) -> void: points[kind] = points.get(kind, 0) + p)
	await ticks(20)
	for part in World.arg("only", "tree").split(","): await call(("_look_" if World.args.has("look") else "_") + part)


func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


func stand(at: Vector3, look_at_: Vector3) -> void:
	var d := look_at_ - at
	cat.teleport(at, atan2(-d.x, -d.z))
	World.cam.yaw = cat.yaw
	World.cam.pitch = -0.2
	await ticks(16)


## Script time of one object while it works, milliseconds per tick.
func cost(what: Node, delta := 1.0 / 60.0, count := 60) -> float:
	var t := Time.get_ticks_usec()
	for i in count: what._physics_process(delta * 0.001)
	return (Time.get_ticks_usec() - t) / 1000.0 / count


# =====================================================================  fir tree

func _look_tree() -> void:
	var t := FirTree.now.global_position
	cat.teleport(t + Vector3(-1.1, 0.02, -0.5), 1.2)
	await sheet("set_tree", [
		[t + Vector3(-2.3, 0.45, -0.35), t + Vector3(0, 0.95, 0), 62.0], [t + Vector3(-0.95, 0.30, -0.45), t + Vector3(0, 0.75, 0), 62.0],
		[t + Vector3(-0.62, 0.55, -0.42), t + Vector3(-0.1, 0.60, 0), 45.0], [t + Vector3(-0.7, 0.16, 0.1), t + Vector3(0, 0.12, 0), 55.0],
	], 2, 960)
	print("  twigs %d, balls %d, lights %d" % [(FirTree.now.find_child("Shade", true, false) as MultiMeshInstance3D).multimesh.instance_count, FirTree.now.hooks.size(), (FirTree.now.find_child("Bulbs", true, false) as MultiMeshInstance3D).multimesh.instance_count])


func _tree() -> void:
	var tree := FirTree.now
	if not expect(tree != null, "there is a tree"): return
	var at := tree.global_position
	await ticks(60)
	expect(not tree._awake, "nobody near: it sleeps")
	# a ball in reach of the paw
	var low: Prop = null
	for h in tree.hooks:
		if FirTree._hangs(h) and (h.ball as Prop).global_position.y < 0.47 and (low == null or (h.ball as Prop).global_position.x < low.global_position.x): low = h.ball
	if expect(low != null, "a ball hangs low enough for the paw"):
		var out := (low.global_position - at) * Vector3(1, 0, 1)
		await stand(low.global_position * Vector3(1, 0, 1) + out.normalized() * 0.22, at)
		await ticks(10)
		print("        the paw would take: ", cat.get_node("Paw").target)
		await press("paw", 0.06)
		await ticks(70)
		expect(not low.freeze, "one swat takes it off")
	# the first climb only shakes it, the stand gets loose, and after some climbs it falls
	points.clear()
	expect(tree.loose == 0.0, "the stand is firm")
	var falls := 0
	for climb in range(1, 6):
		if await _climb_tree(tree, 8.0):
			falls = climb
			break
	expect(falls >= 2 and falls <= 5, "it falls in climb %d, loose %.1f, near misses %d" % [falls, tree.loose, int(points.get(&"tree_shake", 0)) / 6])
	if falls == 0: return
	var t0 := Engine.get_physics_frames()
	for i in 600:
		await ticks(1)
		if World.args.has("film") and i % 14 == 0 and _shots.size() < 24: _shots.append(await picture(480))
		if tree.is_down(): break
	expect(tree.is_down(), "it lies after %.1f s, lean %.2f, direction %.0f degrees" % [(Engine.get_physics_frames() - t0) / 60.0, tree._far, rad_to_deg(tree._way)])
	expect(points.get(&"tree_down", 0) == 100, "100 points, all: %s" % points)
	await ticks(150)
	expect(tree.loose_balls().size() > 8, "%d balls lie around whole" % tree.loose_balls().size())
	expect(cat.global_position.y > -0.05 and cat.mode == Cat.Mode.GROUND, "the cat is on its feet at %s" % cat.global_position)
	print("  cost %.3f ms per tick while it works" % cost(tree))
	tree.raise(1.5)
	await ticks(120)
	expect(tree.state == FirTree.STAND and tree.loose == 0.0, "it stands again, and firmly")
	var b: Prop = tree.loose_balls()[0]
	expect(tree.hang(b) and b.freeze, "a ball hangs again")
	if not _shots.is_empty(): paste("set_tree_film", _shots, 4)


## One climb with real keys. True when the tree falls.
func _climb_tree(tree: FirTree, seconds: float) -> bool:
	var at := tree.global_position
	tree._shook = -100.0                     # as if more time had gone by
	await stand(at + Vector3(-0.95, 0.0, -0.1), at)
	await bot.look_at(at + Vector3(0, 0.75, 0))
	hold("forward")
	await ticks(8)
	hold("jump")
	await ticks(20)
	release("jump")
	var up := 0.0
	var most := 0.0
	var was := tree._top.global_transform * Vector3(0, 1.9, 0)
	var usual := 0.0
	var fell := false
	var t := 0.0
	for i in int(seconds * 60.0):
		await ticks(1)
		t = i / 60.0
		if tree.climber(): up = maxf(up, cat.global_position.y)
		if World.args.has("film") and i % 60 == 0: _shots.append(await picture(480))
		most = maxf(most, tree.lean.length())
		var tip := tree._top.global_transform * Vector3(0, 1.9, 0)
		if tree.state == FirTree.FALL:
			expect(tip.distance_to(was) < maxf(usual * 2.0, 0.02), "the fall begins without a jump: the top moves %.1f mm, %.1f before" % [tip.distance_to(was) * 1000.0, usual * 1000.0])
			fell = true
			break
		usual = tip.distance_to(was)
		was = tip
	release("forward")
	expect(up > 0.3, "the cat climbs it, %.2f m high" % up)
	print("        %.1f s, lean %.3f, loose %.1f, %s" % [t, most, tree.loose, "it falls" if fell else "it holds"])
	if not fell:
		cat.teleport(at + Vector3(-1.2, 0.02, -0.4), 0.0)
		await ticks(150)
	return fell


# =====================================================================  robot vacuum

func _look_robot() -> void:
	var r := RobotVac.now
	cat.teleport(Vector3(-0.9, 0.0, -3.3), 1.2)
	await ticks(30)
	var p := r.global_position
	await sheet("set_robot", [[p + Vector3(-0.55, 0.30, 0.28), p + Vector3(0, 0.06, 0), 45.0], [p + Vector3(-0.30, 0.22, 0.05), p + Vector3(0, 0.08, 0), 45.0]], 2, 960)


func _robot() -> void:
	var r := RobotVac.now
	if not expect(r != null and r.state == RobotVac.DOCK, "the robot sleeps in its dock"): return
	# the cat steps onto it by itself
	var p := r.global_position
	await stand(p + Vector3(-0.48, 0, 0.0), p)
	var seat: Interact = r.find_children("*", "Area3D", true, false)[0]
	var d := seat.spot.origin - cat.global_position
	print("        offered: ", (cat.get_node("Use") as CatUse).words(), ", can: ", seat.can(cat), ", room: ", cat.finder._room_at(seat.spot.origin), ", on top: ", cat.finder.on_top(cat.global_position, seat.spot.origin, null, d.normalized(), false, true) != null)
	await press("use", 0.06)
	for i in 150:
		await ticks(1)
		if r._rider: break
	expect(r._rider, "the cat gets on")
	await ticks(60)
	expect(r.state != RobotVac.DOCK, "its step starts it")
	var from := r.global_position
	var rode := 0
	for i in 420:
		await ticks(1)
		if cat.global_position.distance_to(r.global_position) < 0.16: rode += 1
		if World.args.has("film") and i % 30 == 0: _shots.append(await picture(480))
	expect(rode > 240 and r.ridden > 2.0, "the cat rides: %d of 420 ticks, the robot came %.2f m far" % [rode, r.global_position.distance_to(from)])
	cat.acts.stop()
	# a heap, a sock and a puddle in the hall, right before it
	cat.teleport(Vector3(2.2, 0, 3.0), 0.0)
	r.global_position = Vector3(-0.9, 0.0, -1.7)
	r._yaw = -PI * 0.5
	r.state = RobotVac.DRIVE
	r._goals = [Vector3(1.6, 0, -1.7)] as Array[Vector3]
	r._fresh_goal()
	r._going_home = false
	Spills.pour(&"milk", Vector3(-0.45, 0.1, -1.7), 0.15, Vector3.ZERO, false)
	Spills.pour(&"cereal", Vector3(0.35, 0.1, -1.7), 0.2, Vector3.ZERO, false)
	var sock := Props.make(&"sock", Kit.put(1.05, 0.002, -1.7), {}, false)
	sock.touch(&"cat")
	for i in 60 * 20:
		await ticks(1)
		if World.args.has("film") and i % 90 == 0:
			look(r.global_position + Vector3(-0.8, 0.55, 0.55), r.global_position, 50.0)
			await wait(2)
			_shots.append(await picture(480))
		if r.is_stuck(): break
	expect(r.eaten > 0.1, "it eats cereal: %.2f" % r.eaten)
	expect(get_tree().get_nodes_in_group(&"mess").any(func(n: Node) -> bool: return n is RobotVac.Smear), "it draws the milk along")
	expect(r.is_stuck() and points.get(&"robot_sock", 0) == 25, "the sock stops it: %s, %s" % [r.is_stuck(), points])
	r.shove(r.global_position, Vector3.RIGHT)
	expect(not r.is_stuck() and sock.visible and sock.global_position.distance_to(r.global_position) < 0.5, "a paw frees it, the sock is back")
	print("  cost %.3f ms per tick while it drives" % cost(r))
	if not _shots.is_empty(): paste("set_robot_film", _shots, 5)


## The whole round, at eight times the speed: does it come home?
func _round() -> void:
	var r := RobotVac.now
	cat.teleport(Vector3(4.5, 0.0, 4.0), 0.0)
	r.stay = 7.0
	Engine.physics_ticks_per_second = 360
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = 6.0
	Bus.hour_passed.emit(11, 1)
	var rooms := {}
	var n := 0
	while r.state != RobotVac.DOCK and n < 60 * 330:
		await get_tree().physics_frame
		if n % 1800 == 0: print("        %d s: %s, leg %d, goals %d, state %d" % [n / 60, r.global_position, r._leg, r._goals.size(), r.state])
		n += 1
		rooms[Plan.room_at(r.global_position)] = rooms.get(Plan.room_at(r.global_position), 0) + 1
		if r.is_stuck(): r.help()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	for k: StringName in rooms: rooms[k] = roundi(rooms[k] / 60.0)
	expect(r.state == RobotVac.DOCK, "home after %.0f s, seconds in the rooms: %s, at %s, goals %s" % [n / 60.0, rooms, r.global_position, r._goals])
	expect(rooms.size() >= 4, "it was in %d rooms" % rooms.size())


# =====================================================================  curtains

func _look_curtain() -> void:
	cat.teleport(Vector3(-2.4, 0.0, 3.4), 0.0)
	await sheet("set_curtain", [
		[Vector3(-3.3, 0.45, 1.6), Vector3(-4.3, 1.15, 5.0), 72.0], [Vector3(-2.2, 0.35, 3.2), Vector3(-3.0, 1.0, 5.0), 62.0],
		[Vector3(-3.2, 0.40, 4.1), Vector3(-3.05, 0.55, 4.95), 50.0], [Vector3(3.6, 0.45, 2.0), Vector3(5.3, 1.1, 4.6), 72.0],
	], 2, 960)


func _nearest_curtain(p: Vector3) -> Curtain:
	var best: Curtain = null
	for c in Curtain.all:
		if best == null or c.global_position.distance_to(p) < best.global_position.distance_to(p): best = c
	return best


func _curtain() -> void:
	if not expect(Curtain.all.size() >= 6, "%d curtains hang" % Curtain.all.size()): return
	var c := _nearest_curtain(Vector3(-3.1, 2.3, 4.9))
	var foot := c.global_position + Vector3.DOWN * c.high
	expect(absf(foot.y) < 0.05, "it reaches the floor: %.3f m" % foot.y)
	cat.teleport(Vector3(-1.0, 0, 0.6), 0.0)
	await ticks(90)
	expect(not c._awake, "nobody near: it sleeps")
	# running past
	var side := foot + Vector3(-1.5, 0, -0.30)       # on the other side stands the plant
	await stand(side, side + Vector3.RIGHT)
	hold("run")
	hold("forward")
	var most := 0.0
	for i in 70:
		await ticks(1)
		for x in c._x: most = maxf(most, x.length())
	release("forward")
	release("run")
	expect(most > 0.02, "a cat runs past, the hem moves %.3f m" % most)
	# up
	points.clear()
	var before := foot + Vector3(0.05, 0, -0.75)
	await stand(before, foot)
	await bot.look_at(foot + Vector3.UP * 0.9)
	hold("forward")
	await ticks(6)
	hold("jump")
	await ticks(20)
	release("jump")
	var up := 0.0
	var held := 0
	var t := 0
	for i in 60 * 24:
		await ticks(1)
		t = i
		if c.climber():
			held += 1
			up = maxf(up, cat.global_position.y)
			if cat.global_position.y > 1.75: release("forward")
			elif cat.global_position.y < 1.5: hold("forward")
		if World.args.has("film") and i % 120 == 0: _shots.append(await picture(480))
		if c.is_down(): break
	release("forward")
	expect(held > 60 and up > 1.2, "it climbs: %d ticks, %.2f m high" % [held, up])
	expect(c.scratches > 3, "%d marks of claws" % c.scratches)
	expect(c.is_down(), "it comes down after %.1f s, %d rings off, %s" % [t / 60.0, c.rings_off, points])
	for i in 9:
		await ticks(14)
		if World.args.has("film"): _shots.append(await picture(480))
	expect(cat.mode == Cat.Mode.GROUND and cat.global_position.y < 0.3, "the cat is on the floor, %s" % cat.global_position)
	print("  cost %.3f ms per tick while it moves" % cost(c))
	c.hang_up()
	await ticks(30)
	expect(not c.is_down() and c._area.is_in_group(&"climbable"), "it hangs again")
	if not _shots.is_empty(): paste("set_curtain_film", _shots, 5)


# =====================================================================  toilet paper and taps

func _look_paper() -> void:
	var r := PaperRoll.now
	var x := r.global_transform
	cat.teleport(x * Vector3(0.0, r._floor, 1.6), 1.6)
	var list: Array[Image] = []
	for how: float in [0.05, 3.0, 17.9]:
		r.left = PaperRoll.LONG - how
		r._awake = true
		await wait(20)
		look(x * Vector3(0.55, -0.32, 1.0), x * Vector3(0, -0.38, 0.12), 50.0)
		await wait(20)
		list.append(await picture(960))
	look(x * Vector3(0.25, -0.40, 0.75), x * Vector3(0, -0.60, 0.2), 45.0)
	await wait(20)
	list.append(await picture(960))
	paste("set_paper", list, 2)


func _paper() -> void:
	var r := PaperRoll.now
	if not expect(r != null, "a roll hangs in the bath"): return
	var x := r.global_transform
	await ticks(60)
	expect(not r._awake, "it rests")
	await stand(x * Vector3(0, r._floor, 0.42), x * Vector3(0, r._floor, 0))
	await press("paw", 0.06)
	await ticks(100)
	var one := PaperRoll.LONG - r.left
	expect(one > 0.15 and one < 2.0, "one stroke unrolls %.2f m" % one)
	points.clear()
	for i in 24:
		await press("paw", 0.05)
		await ticks(22)
		if World.args.has("film") and i % 3 == 0: _shots.append(await picture(480))
		if r.left <= 0.0: break
	await ticks(200)
	expect(r.left <= 0.0, "wild strokes unroll all of it, %.1f m left, %s" % [r.left, points])
	expect(r.heap.is_in_group(&"mess"), "the heap is a mess for Robin")
	r.replace()
	await ticks(20)
	var use: CatUse = cat.get_node("Use")
	await stand(x * Vector3(0.05, r._floor, 0.45), x * Vector3(0, r._floor, 0))
	print("        offered: ", use.words())
	press("use", 0.06)
	for i in 10:
		await ticks(30)
		if World.args.has("film"): _shots.append(await picture(480))
	expect(PaperRoll.LONG - r.left > 1.0, "the key use unrolls %.2f m" % (PaperRoll.LONG - r.left))
	r._awake = true
	var t := Time.get_ticks_usec()
	for i in 60: r._process(0.00001)
	print("  cost %.3f ms per picture while it turns" % ((Time.get_ticks_usec() - t) / 60000.0))
	if not _shots.is_empty(): paste("set_paper_film", _shots, 5)


func _look_tap() -> void:
	var list: Array[Image] = []
	for t in RunningTap.all: t.open(&"test")
	cat.teleport(Vector3(-3.0, 0, -3.0), 0.0)
	var k := RunningTap.all[0].global_transform
	var b := RunningTap.all[1].global_transform
	await sheet("set_tap", [[k * Vector3(0.42, 0.16, 0.62), k * Vector3(0, -0.12, 0.03), 50.0], [k * Vector3(0.20, 0.02, 0.28), k * Vector3(0, -0.17, 0), 50.0],
		[b * Vector3(0.40, 0.25, 0.55), b * Vector3(0, -0.10, 0), 50.0], [b * Vector3(0.17, 0.05, 0.24), b * Vector3(0, -0.12, 0), 50.0]], 2, 960, 40)


func _tap() -> void:
	expect(RunningTap.all.size() == 2, "%d taps" % RunningTap.all.size())
	var use: CatUse = cat.get_node("Use")
	for t in RunningTap.all:
		var p := t.global_position - Vector3.UP * t.bottom
		var from := t.global_transform * (Vector3(0.26, -t.bottom + 0.01, 0.10) if t.half.x > 0.3 else Vector3(0.0, 0.0, 0.0))
		if t.half.x < 0.3: from = Vector3(t.global_position.x, 0.86, t.global_position.z) + t.global_basis.x * 0.29 + t.global_basis.z * 0.03
		await stand(from, Vector3(p.x, from.y, p.z))
		await bot.look_at(t.global_position)
		await ticks(20)
		var words := use.words()
		await press("use", 0.06)
		await ticks(110)
		if not expect(t.is_on, "%s: the key opens it (offered \"%s\", cat at %s)" % [t.title, words, cat.global_position]): t.open()
		await ticks(20)
		words = use.words()
		await press("use", 0.06)
		var drank := false
		for i in 200:
			await ticks(1)
			if cat.pose == &"drink": drank = true
			if World.args.has("film") and i % 50 == 49:
				look(t.global_transform * Vector3(0.45, 0.16, 0.65), p + Vector3.UP * 0.15, 50.0)
				await wait(2)
				_shots.append(await picture(480))
		game_view()
		expect(drank, "%s: the cat drinks (offered \"%s\")" % [t.title, words])
		cat.acts.stop()
		await ticks(20)
	# a sponge on the drain
	var t := RunningTap.all[0]
	cat.teleport(Vector3(-3.2, 0, -2.6), 0.0)
	points.clear()
	Props.make(&"sponge", Transform3D(Basis.IDENTITY, t.global_transform * Vector3(t.drain.x, -t.bottom + 0.012, t.drain.y)), {}, false)
	await ticks(60)
	t.level = 0.9
	await ticks(60 * 5)
	expect(points.get(&"flood", 0) == 40, "a sponge on the drain: it runs over at level %.2f, %s" % [t.level, points])
	if World.args.has("film"):
		for v: Array in [[Vector3(-3.4, 0.45, -3.2), Vector3(-4.2, 0.45, -4.5), 60.0], [Vector3(-3.75, 1.25, -4.1), Vector3(-4.2, 0.85, -4.6), 50.0]]:
			look(v[0], v[1], v[2])
			await wait(20)
			_shots.append(await picture(480))
	print("  cost %.3f ms per tick while it runs" % cost(t))
	for q in RunningTap.all: q.shut()
	await ticks(40)
	expect(not t.is_on and not t._stream.visible, "shut() ends it")
	if not _shots.is_empty(): paste("set_tap_film", _shots, 5)


# =====================================================================  piano, television, record player, keyboard

func _machines() -> void:
	points.clear()
	# piano: walk along the keys
	var piano := (World.house.find_child("LivingPiano", true, false) as LivingPiano)
	var pc := piano.get_node("PianoCat") as PianoCat
	await stand(piano.global_transform * Vector3(-0.42, 0.722, -0.475), piano.global_transform * Vector3(0.5, 0.722, -0.475))
	await _walk(1.1)
	expect(pc.notes >= 6, "the cat plays %d notes on the piano, at %s" % [pc.notes, cat.global_position])
	_shots.clear()
	if World.args.has("film"): await _shoot(piano.global_transform * Vector3(0.35, 1.25, -1.3), piano.global_transform * Vector3(0.0, 0.8, -0.4))
	cat.teleport(Vector3(-3.0, 0, 0.4), 0.0)
	await ticks(20)
	var held := 0
	for h: Array in pc._held: held += h.size()
	expect(held == 0, "no key stays down")
	# keyboard
	var kb := TypingCat.now
	var k := kb._keys.global_transform
	await stand(k * Vector3(-0.05, 0.03, 0.0), k * Vector3(0.6, 0.03, 0.0))
	await ticks(100)
	expect(kb.typed > 12, "a cat on the keyboard types %d letters" % kb.typed)
	kb._fresh = 200
	for i in 600:
		await ticks(1)
		if World.args.has("film") and i == 10: await _shoot(k * Vector3(0.03, 0.30, 0.45), k * Vector3(0.03, 0.27, -0.42))
		if kb.sent > 0: break
	expect(kb.sent == 1, "the letter goes out, %s" % points)
	await ticks(60)
	if World.args.has("film"): await _shoot(k * Vector3(0.03, 0.30, 0.45), k * Vector3(0.03, 0.27, -0.42))
	# television
	var tv := Television.now
	expect(tv._remotes.size() > 0, "%d remote controls" % tv._remotes.size())
	if not tv._remotes.is_empty():
		var r := tv._remotes[0].global_position
		cat.teleport(r + Vector3(0.0, 0.03, 0.09), 0.0)
		await ticks(40)
		print("        the remote lies at ", r, ", the cat stands at ", cat.global_position)
		if not expect(tv.is_on, "a paw on the remote switches it on"): tv.switch(true)
	var x := tv.global_transform
	cat.teleport(x * Vector3(-0.2, -0.40, 0.11), atan2(x.basis.z.x, x.basis.z.z))
	await ticks(70)
	if World.args.has("film"): await _shoot(x * Vector3(0.35, -0.20, 1.5), x * Vector3(0, -0.05, 0))
	points.erase(&"tv_paw")
	print("        offered at the television: ", (cat.get_node("Use") as CatUse).words())
	await press("use", 0.06)
	await ticks(60)
	expect(points.get(&"tv_paw", 0) > 0, "a paw on the glass scares the birds")
	if World.args.has("film"): await _shoot(x * Vector3(0.35, -0.20, 1.5), x * Vector3(0, -0.05, 0))
	tv.switch(false)
	# record player
	var rp := RecordPlayer.now
	var y := rp.global_transform
	var from := y * Vector3(0.52, -0.07, 0.0)
	await stand(from, rp.global_position)
	print("        offered at the record player: ", (cat.get_node("Use") as CatUse).words(), ", cat at ", cat.global_position)
	await press("use", 0.06)
	await ticks(60)
	expect(rp.is_on, "a paw starts the record")
	await ticks(150)
	for i in 5:
		await press("use", 0.06)
		await ticks(70)
	expect(rp.is_hanging(), "after five scratches it hangs: %d, %s" % [rp.scratches, points])
	if World.args.has("film"): await _shoot(y * Vector3(0.35, 0.40, -0.55), y * Vector3(0.05, 0.02, 0))
	rp.stop()
	if not _shots.is_empty(): paste("set_machines_film", _shots, 3)


## Under the duvet of the bed and out again, and a cat on the laptop.
func _blanket() -> void:
	points.clear()
	var b := BlanketCat.now
	if not expect(b != null and b._mats.size() > 0, "there is a duvet that can be lifted"): return
	var x := b.global_transform
	var body: Node3D = cat.get_meta("body")
	_shots.clear()
	await stand(x * Vector3(0.12, BlanketCat.TOP + 0.02, -0.15), x * Vector3(0.12, 0.6, -1.0))
	await ticks(20)
	print("        offered on the bed: ", (cat.get_node("Use") as CatUse).words(), ", cat at ", b.to_local(cat.global_position))
	var film_it := World.args.has("film")
	await press("use", 0.06)
	for i in 200:
		await ticks(1)
		if b.state == BlanketCat.ENTER: break
	if film_it:
		await ticks(14)
		await _shoot(x * Vector3(-1.15, 1.15, 0.35), x * Vector3(0.05, 0.6, -0.1))
	await ticks(60)
	expect(b.state == BlanketCat.UNDER and not body.visible and cat.is_hidden(), "the cat is under the blanket, state %d, seen %s, roof %.2f" % [b.state, body.visible, cat.roof])
	if film_it: await _shoot(x * Vector3(-1.15, 1.15, 0.35), x * Vector3(0.05, 0.6, 0.0))
	var from := b.at
	World.cam.yaw = PI                       # the eye at the pillows, forward is the foot of the bed
	var least := 0.0
	for k: String in ["left", "forward", "right", "forward", "left"]:
		hold(k, 1.0)
		await ticks(45)
		if film_it and k == "right": await _shoot(x * Vector3(-0.9, 0.78, 0.9), x * Vector3(0.0, 0.62, 0.05), 45.0)
		release(k)
		least = maxf(least, b.at.distance_to(from))
		if b.state != BlanketCat.UNDER: break
	expect(least > 0.15 and cat.global_position.distance_to(b.to_global(Vector3(b.at.x, BlanketCat.TOP, b.at.y))) < 0.12, "the bump walks %.2f m, the cat goes with it" % least)
	print("  cost %.3f ms per tick while it walks" % cost(b))
	var lay := x * Vector3(b.at.x + 0.05, BlanketCat.TOP + 0.10, b.at.y)
	var thing := Props.make(&"mug", Transform3D(Basis.IDENTITY, lay), {}, false)
	await ticks(60)
	expect(not is_instance_valid(thing) or Vector2(thing.global_position.x - lay.x, thing.global_position.z - lay.z).length() > 0.10, "a mug on the bump rolls off")
	if b.state == BlanketCat.UNDER: await press("use", 0.06)
	for i in 200:
		await ticks(1)
		if b.state == BlanketCat.OUTSIDE: break
	await ticks(30)
	expect(b.state == BlanketCat.OUTSIDE and body.visible and not cat.locked and cat.is_on_floor() and not cat.is_busy() and b.to_local(cat.global_position).z < -0.3, "it comes out at the open end and is free, at %s" % b.to_local(cat.global_position))
	if film_it: await _shoot(x * Vector3(-1.15, 1.15, 0.35), x * Vector3(0.05, 0.6, -0.2))
	# somebody lifts it out of the bed
	await ticks(20)
	b.enter(cat)
	await ticks(70)
	cat.teleport(Vector3(0.2, 0.02, -1.7), 0.0)
	await ticks(10)
	expect(b.state == BlanketCat.OUTSIDE and body.visible and not cat.locked, "carried off from under the blanket it is a free cat again")
	# the laptop
	var l := TypingCat.laptop
	if not expect(l != null and TypingCat.now != l, "there is a laptop and another keyboard"): return
	var y := l._keys.global_transform
	await stand(y * Vector3(-0.04, 0.03, 0.02), y * Vector3(0.6, 0.03, 0.02))
	await ticks(120)
	expect(l.typed > 5, "a cat on the laptop types %d letters, lid %.2f" % [l.typed, l._lid.amount])
	expect(cat.is_warm(), "and it is warm there")
	if film_it:
		await _shoot(y * Vector3(0.10, 0.28, 0.42), y * Vector3(0.0, 0.07, -0.08), 40.0)
		cat.teleport(Vector3(0.2, 0.02, -1.7), 0.0)
		await _shoot(y * Vector3(0.02, 0.18, 0.28), y * Vector3(0.0, 0.08, -0.12), 45.0)
	if not _shots.is_empty(): paste("set_blanket_film", _shots, 3)


## Can a loose thing get through a wall? Thrown at it faster and faster, squeezed by a running cat, and struck by things that move.  --ccd: with continuous_cd for all of them
func _walls() -> void:
	const KINDS: Array[StringName] = [&"yarn_ball", &"twig", &"bauble", &"pen", &"mug", &"book"]
	var out := {}
	for wall: Array in [["outside, z", Vector3(-3.0, 0.30, 4.2), Vector3(0, 0, 1)], ["outside, x", Vector3(5.6, 0.30, 0.6), Vector3(1, 0, 0)], ["inside", Vector3(2.8, 0.30, 0.6), Vector3(1, 0, 0)]]:
		var hit := World.ray(wall[1], (wall[1] as Vector3) + (wall[2] as Vector3) * 3.0, World.L_WORLD)
		if hit.is_empty():
			print("        no wall: ", wall[0])
			continue
		for v: float in [3.0, 8.0, 15.0, 30.0]:
			var list: Array[Prop] = []
			for i in KINDS.size():
				var side := (wall[2] as Vector3).cross(Vector3.UP) * (i - 2.5) * 0.02
				var p := Props.make(KINDS[i], Transform3D(Basis.IDENTITY, hit.position - (wall[2] as Vector3) * (0.20 + 0.09 * i) + side + Vector3.UP * 0.12 * (i % 3)), {}, false)
				p.breaks_at = 0.0
				if World.args.has("ccd"): p.continuous_cd = true
				p.touch(&"cat")
				p.linear_velocity = (wall[2] as Vector3) * v
				list.append(p)
			await ticks(25)
			for p in list:
				var past: float = (p.global_position - hit.position).dot(wall[2])
				if past > 0.03: out["%s at %.0f m/s through %s" % [p.kind, v, wall[0]]] = "%.2f m" % past
				p.queue_free()
			await ticks(1)
	expect(out.is_empty(), "nothing flies through a wall: %s" % out)
	out.clear()
	# a cat runs against a thing that lies at the wall
	for kind in KINDS:
		for r in 2:
			var from := Vector3(-3.0, 0.02, 2.6)
			var hit := World.ray(from + Vector3.UP * 0.05, from + Vector3(0.0, 0.05, 4.0), World.L_WORLD)
			if hit.is_empty(): break
			cat.teleport(from, PI)
			World.cam.yaw = PI
			var p := Props.make(kind, Transform3D(Basis(Vector3.UP, r * PI * 0.5), Vector3(from.x + 0.02 * r, 0.05, (hit.position as Vector3).z - 0.06)), {}, false)
			p.breaks_at = 0.0
			hold("run")
			hold("forward")
			var least := 9.0
			for i in 80:
				await ticks(1)
				least = minf(least, (hit.position as Vector3).z - p.global_position.z)
			release("run")
			release("forward")
			if least < 0.0: out["%s %d" % [kind, r]] = "%.2f m" % -least
			p.queue_free()
			await ticks(2)
	expect(out.is_empty(), "a running cat presses nothing through a wall: %s" % out)


func _walk(seconds: float) -> void:
	hold("forward", 0.6)
	await ticks(int(seconds * 60.0))
	release("forward")
	await ticks(10)


func _shoot(from: Vector3, to: Vector3, fov := 50.0) -> void:
	look(from, to, fov)
	await wait(24)
	_shots.append(await picture(640))
	game_view()


var _shots: Array[Image] = []

extends CatBench
## The people who ring the bell (src/goat/visitors): a plumber, and a guest who is no cat person. Parts, --only=bell,plumber,...:
##   check    loads only the scripts of this part, for a quick look at mistakes: --mods=none
##   body     both of them in the studio (sheets callers_pat, callers_alex, callers_coat): --mods=core,gen
##   bell     the bell, Robin opens, hello, the cat stays inside, the door shuts, the cap on the hook      leave    they go again by themselves, nothing is left
##   plumber  he lies down, looks for his wrench, works, gets up      tools    what he takes instead of a wrench      water    the wrench is gone, and comes back      belly   somebody lands on him
##   guest    sits stiffly, looks away, drinks      lap     chosen, the tea comes (--mind), and the cat goes      fur      more each time
##   robin    manners before a guest, a crime counts double (--mind)
##   broken   ended in every stage by everything      save     a life remembers      cost     nothing while nobody is there
## BLIND=1 bash tools/gd.sh 90 --headless --fixed-fps 60 -- --auto=t_visitors --only=tools --mods=core,gen,house,props,cat,human,sim,goat --mind       --film makes sheets, with a window

const F := preload("res://tests/toy_film.gd")
const OWN := ["RagOfPat", "LampOfPat", "OnTheHook", "HandOfPat0", "HandOfPat1", "HandOfAlex", "GoldenTap"]

var cat: Cat
var v: Visits
var said := PackedStringArray()
var tricks := {}
var tags := {}


func go() -> void:
	var only := World.arg("only", "check").split(",", false)
	if "check" in only:
		for f in DirAccess.get_files_at("res://src/goat/visitors"):
			if not f.ends_with(".gd"): continue
			var g := load("res://src/goat/visitors/" + f) as GDScript
			expect(g != null and g.can_instantiate(), f)
		return
	if "body" in only:
		await _body()
		return
	cat = World.cat as Cat
	v = Visits.now
	if not expect(v != null and cat != null, "the part is in the game"): return
	World.set_state(&"playing")
	_listen()
	if World.sim: (World.sim as Sim).begin_life()
	World.clock.set_time(9.6)
	await secs(0.3)
	for part in only:
		tricks.clear()
		tags.clear()
		said.clear()
		print(" ", part)
		await call(StringName("_" + part))
		v.go_away(&"test")
		await ticks(5)
		_clean("after " + part)


func _listen() -> void:
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks[id] = int(tricks.get(id, 0)) + 1)
	if World.sim: (World.sim as Sim).mischief.scored.connect(func(_w: String, _p: int, _k: StringName, t: Array) -> void: for x: String in t: tags[x] = int(tags.get(x, 0)) + 1)
	Bus.human_said.connect(func(w: String, _m: StringName, _at: Vector3) -> void:
		said.append(w)
		if World.args.has("trace"): print("      %5.1f says: %s" % [v.time, w]))


func ticks(count: int) -> void: for i in count: await get_tree().physics_frame


func until(test: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


func stand(at: Vector3, to: Vector3) -> void:
	var yaw := atan2(at.x - to.x, at.z - to.z)
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	await ticks(8)


func heard(words: Array) -> bool:
	for l in said: for w: String in words: if l.contains(w): return true
	return false


func pat() -> Plumber: return v.job as Plumber
func alex() -> Guest: return v.job as Guest


## Nothing of a visit is left in the house.
func _clean(when: String) -> bool:
	var left := PackedStringArray()
	for n: String in OWN: if World.stage.find_child(n, false, false) and not World.stage.find_child(n, false, false).is_queued_for_deletion(): left.append(n)
	if is_instance_valid(v.he): left.append("the visitor")
	if v._wall: left.append("the wall in the door")
	if not Mischief.witnesses.is_empty(): left.append("a witness")
	var h := World.human as Human
	if h and h.mind and h.mind.company.is_valid(): left.append("manners")
	if v.is_physics_processing(): left.append("ticks")
	return expect(left.is_empty(), "%s: nothing is left%s" % [when, "" if left.is_empty() else " but " + ", ".join(left)])


## Below the sink, without the way there.
func below() -> bool:
	v.begin(&"plumber", &"stay")
	return expect(await until(func() -> bool: return pat() != null and pat().under, 40.0), "he lies below the sink after %.0f s" % v.time)


func thing(kind: StringName, at: Vector3, o := {}) -> Prop:
	var p := Props.make(kind, Transform3D(Basis(Vector3.UP, 0.4), at), o, false)
	p.touch(&"cat")
	return p


# =====================================================================  the visitor as such

func _bell() -> void:
	await stand(Vector3(1.3, 0.02, 1.2), Vector3(1.4, 0.3, 5.0))
	v.begin(&"plumber")
	expect(v.he.hands.held[0] != null, "the red box is in his hand")
	if expect(await until(func() -> bool: return v.greeted, 45.0), "the door opens after %.0f s" % v.time) and World.args.has("mind"):
		expect(heard(["PLUMBER", "BELL"]), "Robin has heard the bell")
	expect(await until(func() -> bool: return v.door.angle > 1.2, 6.0) and v._wall != null, "it stands open, and the cat stays inside")
	await until(func() -> bool: return v.stage == &"hook", 14.0)
	expect(v.he.global_position.z < 3.9, "he is in the house, z %.1f" % v.he.global_position.z)
	expect(await until(func() -> bool: return v.on_hook != null, 18.0), "the cap hangs on the hook")
	expect(not v.he.looks().capped, "and not on his head")
	expect(await until(func() -> bool: return v._wall == null, 12.0) and v.door.angle < 0.1, "the door is shut again")
	expect(await until(func() -> bool: return v.stage == &"stay", 6.0), "he goes to work, %.0f s after the bell" % v.time)
	expect(await until(func() -> bool: return pat().under, 60.0), "and lies below the sink after %.0f s" % v.time)


func _leave() -> void:
	for k: StringName in [&"plumber", &"guest"]:
		v.begin(k, &"stay")
		await ticks(60)
		var t0 := v.time
		if k == &"plumber":
			await until(func() -> bool: return pat().under, 40.0)
			pat()._to(&"done")
		else:
			await until(func() -> bool: return alex().sits, 40.0)
			v.leave()
		expect(await until(func() -> bool: return v.stage == &"leave", 45.0), "%s: time to go" % k)
		await until(func() -> bool: return v.door.angle > 1.0, 45.0)
		expect(not is_instance_valid(v.on_hook), "%s: has taken coat and cap" % k)
		expect(await until(func() -> bool: return not v.is_on(), 40.0), "%s: is gone, after %.0f s" % [k, v.time - t0])
		await ticks(5)
		expect(v.door.angle < 0.1, "%s: the door is shut" % k)
		_clean(String(k))


# =====================================================================  the plumber

func _plumber() -> void:
	await stand(Vector3(-2.6, 0.02, -2.6), Vector3(-4.2, 0.2, -4.2))
	if not await below(): return
	var h := v.he.motion.head_at()
	expect(h.z < -4.45 and h.y > 0.18 and h.y < 0.52, "his head is in the cupboard, at %s" % h.snappedf(0.01))
	var foot: Vector3 = v.he.global_transform * v.he.motion.rig.ankle[1]
	expect(foot.z > -3.9 and foot.y < 0.2 and foot.y > 0.04, "and his feet are not, at %s" % foot.snappedf(0.01))
	expect(is_instance_valid(pat().wrench), "there is a wrench")
	expect(await until(func() -> bool: return pat().phase == &"work", 45.0), "nobody helps: he finds it by himself after %.0f s" % v.time)
	expect(await until(func() -> bool: return pat().phase == &"hold", 12.0), "the pipe is open, he holds it")
	expect(pat()._has_wrench_near(), "and the wrench lies on its cloth")
	expect(await until(func() -> bool: return pat().phase == &"work", 40.0), "he takes it again")
	expect(await until(func() -> bool: return pat().turns == 1, 12.0), "one joint is done, %.0f s" % v.time)
	expect(not tricks.has(&"right_tool") and not tricks.has(&"wrench"), "nobody gets points for looking on")


func _tools() -> void:
	await stand(Vector3(-3.4, 0.02, -2.9), Vector3(-4.6, 0.1, -4.0))
	if not await below(): return
	var n := 0
	for k: StringName in [&"spoon", &"sock", &"rubber_duck"]:
		await until(func() -> bool: return pat().phase == &"feel", 8.0)
		pat().t = 0.0
		var p := thing(k, Plumber.SPOT + Vector3(-0.06, 0.03, 0.05))
		expect(await until(func() -> bool: return pat().thing == p, 5.0), "%s: he takes it" % k)
		expect(await until(func() -> bool: return pat().phase == &"try", 8.0), "%s: he tries it" % k)
		expect(await until(func() -> bool: return pat().phase == &"feel", 8.0) and not p.carried and not p.is_broken, "%s: and puts it back" % k)
		n += 1
		expect(int(tricks.get(&"assistant", 0)) == n, "%s: \"The wrong tool\", %d" % [k, n])
		p.queue_free()
		await ticks(3)
	expect(heard(["HIRED"]), "three wrong ones: hired")
	pat().t = 0.0
	var again := thing(&"spoon", Plumber.SPOT + Vector3(-0.05, 0.03, 0.04))
	await until(func() -> bool: return pat().phase == &"back", 14.0)
	expect(int(tricks.get(&"assistant", 0)) == 3, "the same kind again gives no points")
	await until(func() -> bool: return pat().phase == &"feel", 5.0)
	again.queue_free()
	pat().t = 0.0
	pat().wrench.global_position = Plumber.SPOT + Vector3(-0.05, 0.05, 0.05)
	pat().wrench.touch(&"cat")
	expect(await until(func() -> bool: return pat().phase == &"work", 6.0) and pat().right, "the wrench from the cat: the right tool")
	expect(int(tricks.get(&"right_tool", 0)) == 1, "and that counts")


func _water() -> void:
	await stand(Vector3(-3.4, 0.02, -2.9), Vector3(-4.6, 0.1, -4.0))
	if not await below(): return
	pat()._grab_wrench(false)
	expect(await until(func() -> bool: return pat().phase == &"hold", 14.0), "both hands hold the pipe")
	await ticks(50)
	var w := pat().wrench
	w.touch(&"cat")
	w.global_position = Vector3(-2.7, 0.06, -2.9)
	expect(await until(func() -> bool: return pat().phase == &"water", Plumber.HOLDS + 12.0), "no wrench: water")
	expect(int(tricks.get(&"wrench", 0)) == 1, "\"Union break\"")
	await ticks(240)
	expect(v.he.looks().wet > 0.4, "he is wet, %.1f" % v.he.looks().wet)
	expect(heard(["WATER", "COLD"]), "and says so, calmly")
	w.global_position = Plumber.SPOT + Vector3(0.0, 0.05, 0.03)
	w.touch(&"cat")
	expect(await until(func() -> bool: return pat().phase == &"work", 6.0), "the wrench is back: he goes on")
	expect(await until(func() -> bool: return pat().turns == 1, 12.0), "the pipe is tight")
	pat()._to(&"done")
	expect(await until(func() -> bool: return pat().golden, 40.0), "and the tap runs golden")
	expect(int(tricks.get(&"golden", 0)) == 1, "for one cat")


func _belly() -> void:
	if not await below(): return
	await until(func() -> bool: return not v.he.motion.poses.moving, 3.0)
	var on := (v.he.global_transform * v.he.motion.rig.hips_at).lerp(v.he.motion.chest_at(), 0.30)
	await stand(Vector3(on.x, 0.60, on.z), Vector3(on.x, 0.5, -5.0))
	expect(await until(func() -> bool: return pat()._on, 4.0), "the cat stands on him, at %s" % cat.global_position.snappedf(0.01))
	expect(await until(func() -> bool: return int(tricks.get(&"belly", 0)) == 1, 2.0), "bonk")
	expect(cat.is_warm(), "his belly is warm")
	expect(await until(func() -> bool: return heard(["WARM", "FINE", "BREATHE"]), 9.0), "he works around it")
	expect(pat()._on, "and the cat is still there")
	pat()._to(&"done")
	expect(await until(func() -> bool: return not pat() or not pat()._on, 16.0), "he has to get up, and the cat hops off")
	expect(cat.global_position.y < 0.7, "onto the floor, %.2f" % cat.global_position.y)


# =====================================================================  the guest

func sitting() -> bool:
	v.begin(&"guest", &"stay")
	return expect(await until(func() -> bool: return alex() != null and alex().sits, 30.0), "Alex sits after %.0f s" % v.time)


func on_the_lap() -> bool:
	var l := v.he.lap.get_child(0) as CollisionShape3D
	await stand(l.global_position + Vector3.UP * 0.20, l.global_position - v.he.global_basis.z)
	return await until(func() -> bool: return alex().on_lap, 4.0)


func _guest() -> void:
	await stand(Vector3(-3.0, 0.02, 0.4), Vector3(-4.7, 0.6, 2.1))
	if not await sitting(): return
	var g := alex()
	expect(is_instance_valid(g.mug) and g.mug.global_position.y > 0.4, "tea on the small table, %.2f m high" % (g.mug.global_position.y if is_instance_valid(g.mug) else -1.0))
	await ticks(120)
	expect(v.he.moves()._stiff > 0.9, "sits like on a chair that belongs to somebody else")
	var bad := 0
	for i in 20:
		await ticks(20)
		var to: Variant = v.he.motion.face.target
		if to is Vector3 and v.he.motion.head_at().direction_to(to).dot(v.he.motion.head_at().direction_to(cat.global_position)) > 0.96: bad += 1
	expect(bad == 0, "looks away from the cat (%d of 20 times not)" % bad)
	expect(heard(["CAT", "LOOK", "CEILING", "PLANT", "FEAR", "THERE"]), "and says why")
	g._next_sip = 0.0
	expect(await until(func() -> bool: return v.he.held("r") == g.mug, 8.0), "drinks")
	expect(await until(func() -> bool: return v.he.held("r") == null, 8.0) and g.mug.global_position.distance_to(g._table.origin) < 0.12, "and puts it back")


func _lap() -> void:
	if not await sitting(): return
	expect(await on_the_lap(), "the cat has chosen this lap")
	expect(int(tricks.get(&"lap", 0)) == 1, "\"Chosen\"")
	await ticks(60)
	expect(minf(v.he.motion.rig.wrist[0].y, v.he.motion.rig.wrist[1].y) > 1.0, "both hands in the air, %.2f m" % v.he.motion.rig.wrist[0].y)
	expect(await until(func() -> bool: return heard(["MOVE.", "ALLOWED"]), 8.0), "\"Could you bring me my tea? I can't move.\"")
	expect(cat.is_warm(), "a warm lap")
	if World.args.has("mind"):
		expect(await until(func() -> bool: return alex().tea_came > 0.0, 40.0), "Robin comes with the tea, %.0f s" % v.time)
		await ticks(40)
	else: alex().served()
	expect(alex().on_lap, "the cat is still there")
	cat.launch(-v.he.global_basis.z * 1.6 + Vector3.UP * 2.0, &"test")
	expect(await until(func() -> bool: return not alex().on_lap, 3.0), "and now it goes")
	expect(int(tricks.get(&"timing", 0)) == 1, "\"Perfect timing\"")


func _fur() -> void:
	v.hairs = 0
	if not await sitting(): return
	expect(v.he.looks().furs.is_empty(), "black trousers, not one hair")
	expect(await on_the_lap(), "the cat lies down")
	await ticks(60 * 17)
	var g := alex()
	expect(g.tufts >= 5 and v.he.looks().furs.size() >= 3, "%d tufts in 17 s" % g.tufts)
	expect(int(tricks.get(&"fur", 0)) == mini(g.tufts, Guest.MOST_POINTS), "each one counts, at most %d" % Guest.MOST_POINTS)
	for i in 30: g._fur(cat, 1)
	expect(v.he.looks().furs.size() <= CallerBody.MOST_FUR and int(tricks.get(&"fur", 0)) == Guest.MOST_POINTS, "never more than %d places, %d on the trousers" % [CallerBody.MOST_FUR, v.he.looks().furs.size()])
	await stand(Vector3(-2.0, 0.02, 0.2), Vector3(-4.7, 0.6, 2.1))
	v.stay_left = 0.0
	expect(await until(func() -> bool: return v.stage == &"leave", 60.0), "Alex gets up")
	expect(v.hairs > 0, "and takes %d of them home" % v.hairs)
	expect(heard(["LIKED"]), "with one question")
	v.go_away(&"test")
	await ticks(4)
	v.begin(&"guest", &"stay")
	await ticks(3)
	expect(v.he.looks().furs.size() > 0, "some of them are still there next time: %d" % v.he.looks().furs.size())


# =====================================================================  Robin

func _robin() -> void:
	var h := World.human as Human
	if not expect(h != null and h.mind != null, "needs --mind"): return
	if not await sitting(): return
	h.teleport(Vector3(-3.0, 0.0, 0.6), 2.4)
	await stand(Vector3(-2.2, 0.02, 1.6), Vector3(-4.7, 0.6, 2.1))
	expect(h.mind.company.is_valid(), "Robin has company")
	said.clear()
	var before := v._smiles
	for i in 3:
		h.mind.speak(&"broke")
		await ticks(4)
	expect(v._smiles == before + 3, "three times through the teeth")
	expect(heard(["SMOKEY", "GUEST", "HA HA", "COMPANY", "PEOPLE"]), "with a smile: %s" % " / ".join(said))
	var m := thing(&"mug", Vector3(-3.6, 0.05, 1.2))
	await ticks(20)
	Bus.mischief.emit(&"broke", m, 12, m.global_position)
	await ticks(40)
	expect(int(tags.get("guest", 0)) == 1, "the guest has seen it, that counts double: %s" % [tags])
	v.go_away(&"test")
	await ticks(3)
	tags.clear()
	Bus.mischief.emit(&"broke", m, 12, m.global_position)
	await ticks(40)
	expect(not tags.has("guest"), "without a guest it does not")
	expect(not h.mind.company.is_valid(), "and Robin talks as always")


# =====================================================================  seams

func _broken() -> void:
	for k: StringName in [&"plumber", &"guest"]:
		for s: StringName in [&"bell", &"door", &"hook", &"stay", &"deep", &"leave"]:
			v.begin(k, &"bell" if s in [&"bell", &"door", &"hook"] else &"stay")
			match s:
				&"bell": await ticks(90)
				&"door", &"hook": await until(func() -> bool: return v.stage == s, 60.0)
				&"stay": await ticks(200)
				&"deep":
					if k == &"plumber":
						await until(func() -> bool: return pat().under, 40.0)
						pat()._grab_wrench(false)
						await ticks(30)
					else:
						await until(func() -> bool: return alex().sits, 30.0)
						await on_the_lap()
						await ticks(30)
				&"leave":
					if k == &"plumber":
						await until(func() -> bool: return pat().under, 40.0)
						pat()._to(&"done")
					else:
						await until(func() -> bool: return alex().sits, 30.0)
						v.leave()
					await until(func() -> bool: return v.stage == &"leave", 50.0)
					await ticks(60)
			var was := v.stage
			if s == &"deep": v.unpack(v.pack())
			else: v.go_away(&"title")
			await ticks(12)
			_clean("%s broken off in %s (%s)" % [k, s, was])
			expect(not v.door or v.door.angle < 0.2 or await until(func() -> bool: return v.door.angle < 0.1, 6.0), "the door shuts")


func _save() -> void:
	v.unpack({})
	expect(v.visits.is_empty() and v.hairs == 0, "a new life knows nobody")
	v.begin(&"guest", &"stay")
	v.hairs = 7
	var d: Dictionary = JSON.parse_string(JSON.stringify(v.pack()))
	v.unpack({})
	expect(not v.is_on(), "opening a life ends the visit")
	v.unpack(d)
	expect(int(v.visits.get(&"guest", 0)) == 1 and v.hairs == 7 and v.last_day.has(&"guest"), "the saved one remembers the guest and %d hairs" % v.hairs)
	expect(not v.is_on(), "and nobody stands in the room")
	if World.sim:
		var dir := (World.sim as Sim).director
		expect(dir.can.get(&"plumber", false) and dir.can.get(&"guest", false), "both are in the plan of the days")
		dir.start(&"plumber", 1.0)
		await ticks(4)
		expect(v.is_on() and v.kind == &"plumber", "an event of the day rings the bell")


func _cost() -> void:
	expect(not v.is_physics_processing(), "no tick while nobody is there")
	if not await below(): return
	var all := 0
	var worst := 0
	for i in 240:
		await get_tree().physics_frame
		all += v.cost_usec
		worst = maxi(worst, v.cost_usec)
	expect(all / 240.0 < 250.0, "%.0f us in a tick with the plumber, worst %d" % [all / 240.0, worst])
	if DisplayServer.get_name() == "headless": return
	look(Vector3(-3.0, 0.3, -2.5), Vector3(-4.2, 0.4, -3.9), 65.0)          # QUIET=1: the whole kitchen, with him and without him
	await perf("with the plumber")
	v.go_away(&"test")
	await wait(30)
	await perf("without him")


# =====================================================================  the looks

func _body() -> void:
	(load("res://tests/t_cat_studio.gd") as GDScript).call("studio", World.stage)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var t0 := Time.get_ticks_usec()
	var p := CallerBody.meshes()
	print("  %d meshes in %.2f s %s" % [p.size(), (Time.get_ticks_usec() - t0) / 1e6, CallerMake.log_text])
	expect(p.size() == 14, "%d of 14 meshes" % p.size())
	if p.size() < 14: return
	for k: String in p: print("  %s %d triangles" % [k, (p[k] as ArrayMesh).surface_get_array_index_len(0) / 3])
	var he: CallerBody
	for w in World.arg("who", "pat,alex").split(",", false):
		he = CallerBody.new()
		he.who = StringName(w)
		World.stage.add_child(he)
		if World.args.has("furry"): for i in 14: he.put_fur(Vector3((-1.0 if i % 2 else 1.0) * randf_range(70.0, 150.0), randf_range(520.0, 860.0), randf_range(-105.0, -60.0)), randf_range(34.0, 56.0))
		await sheet("callers_" + w, [[Vector3(-2.2, 1.2, -4.4), Vector3(0, 0.95, 0), 24.0], [Vector3(4.6, 0.9, -1.2), Vector3(0, 0.95, 0), 24.0], [Vector3(1.0, 1.4, 5), Vector3(0, 0.95, 0), 24.0],
			[Vector3(-0.35, 1.52, -1.35), Vector3(0, 1.58, -0.05), 18.0], [Vector3(1.0, 1.7, -0.8), Vector3(0, 1.58, 0.0), 20.0], [Vector3(-0.5, 0.30, -1.6), Vector3(0, 0.75, 0.0), 40.0]], 3, 400)
		if w == "alex":
			he.coated = true
			await sheet("callers_coat", [[Vector3(-2.2, 1.2, -4.4), Vector3(0, 0.95, 0), 24.0], [Vector3(-0.9, 1.3, -1.3), Vector3(0, 1.2, 0.0), 40.0]], 2, 400)
		he.queue_free()
		await wait(2)

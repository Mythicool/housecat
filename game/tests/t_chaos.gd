extends CatBench
## Nothing breaks: a bot that presses everything at once, and every state begun in the middle of every other one.
##   seeds  FPS=60 bash tools/side.sh <<< "ch1 500 --auto=t_chaos --ui --mind --only=seeds --seed=1 --minutes=3"
##   pairs  FPS=60 bash tools/side.sh <<< "cp1 500 --auto=t_chaos --ui --mind --only=pairs --first=limp,thrown,chair"          (without --first all of them, --then=... only these in the middle)
## A fault is printed when it happens, with what was pressed before it. --log tells every aim.
## After every storm of keys the hand is still, like a player who wants his cat back: jump gets it off a thing or gives the bones back, the charm key ends a charm.

const MASH := ["forward", "forward", "forward", "back", "left", "right", "run", "jump", "jump", "jump", "stalk", "sneak", "use", "paw", "paw", "mouth", "meow", "flop", "flop", "charm", "charm", "charm", "groom", "rest", "zoomies", "sense", "view"]
const PAIRS := ["limp", "thrown", "chair", "sled", "bowl", "lamp", "rodeo", "bite", "thunder", "static", "toast", "dot", "heavy", "rubber", "catnip", "council", "can", "chicken", "rage", "bath_day", "vet", "carried", "asleep", "diary", "title", "pause", "save", "warp", "three", "bag", "bread", "label", "visitor", "ball", "jet", "stare", "geyser", "films", "again", "call", "copies", "plumber", "guest", "under", "paw", "butler"]
const CHARMS := ["thunder", "static", "toast", "dot", "heavy", "rubber"]

var cat: Cat
var robin: Human
var sim: Sim
var bot: WholeBot
var charms: Charms
var faults: Array[String] = []
var now := 0.0
var last: Array[String] = []     ## the last keys and aims
var _rescues := 0
var _outside := 0.0
var _deep := 0.0
var _watching := false
var _scene := ""
var _scene_t := 0.0
var _scenes := {}
var _core := PhysicsShapeQueryParameters3D.new()
var _made: Array[Prop] = []


func go() -> void:
	cat = World.cat as Cat
	robin = World.human as Human
	sim = World.sim as Sim
	charms = Charms.me
	bot = WholeBot.new(self, int(World.arg("seed", "1")))
	bot.ends = 1e9
	var s := SphereShape3D.new()
	s.radius = 0.035
	_core.shape = s
	_core.collision_mask = World.SOLID
	seed(int(World.arg("seed", "1")))
	World.set_state(&"playing")
	sim.begin_life()
	sim.wake_up()
	World.clock.set_time(float(World.arg("hour", "11")))
	sim.hints.merge({"walk": 1, "jump": 1, "sense": 1, "paw": 1, "notes": 1, "flop": 1, "flip": 1}, true)
	if World.args.has("dark"): get_viewport().disable_3d = true
	await secs(1.0)
	_rescues = cat.rescues
	for part in World.arg("only", "seeds,pairs").split(","):
		print("--- ", part)
		faults.clear()
		await call("_part_" + part)


func _physics_process(dt: float) -> void:
	super(dt)
	if bot == null: return
	now += dt
	bot.now = now
	if not _watching: return
	var p := cat.global_position
	if not p.is_finite() or not cat.global_basis.x.is_finite(): fault("the cat is nowhere: %s" % p)
	_outside = _outside + dt if not Props.INSIDE.has_point(p + Vector3.UP * 0.1) else 0.0
	if _outside > 0.5:
		_outside = -20.0
		fault("the cat is outside: %s" % p.snappedf(0.01))
	if cat.rescues != _rescues:
		_rescues = cat.rescues
		fault("the cat was lost and has come back to %s" % p.snappedf(0.01))
	if cat.mode == Cat.Mode.GROUND or cat.mode == Cat.Mode.FLOP:
		_core.transform.origin = cat.global_position + Vector3.UP * (0.12 if cat.mode == Cat.Mode.GROUND else 0.05)
		_deep = _deep + dt if not cat.space.intersect_shape(_core, 1).is_empty() else 0.0
		if _deep > 2.0:
			_deep = -20.0
			fault("the cat is inside of something at %s" % p.snappedf(0.01))
	else: _deep = 0.0
	if robin and robin.mind:
		var id := String(robin.mind.scene.id) if robin.mind.scene else ""
		if id != _scene:
			_scene = id
			_scene_t = now
			if id != "": _scenes[id] = int(_scenes.get(id, 0)) + 1
		elif id != "" and now - _scene_t > 120.0:
			fault("Robin is in the scene %s for %.0f s at %s, %s" % [id, now - _scene_t, robin.global_position.snappedf(0.1), robin.mind.activity])
			_scene_t = now + 1e6


func fault(words: String) -> void:
	faults.append(words)
	print("  FAULT %5.1f  %s   [%s]" % [now, words, " ".join(last)])


func did(what: String) -> void:
	last.append(what)
	if last.size() > 14: last.pop_front()


func _let_go() -> void: for a: String in _down.keys(): release(a)


func own(n: int, wear: Array = []) -> void:
	charms.unpack({"bells": LostBells.LIST.slice(0, n).map(func(l: Array) -> String: return l[0]), "worn": wear})


## A place on the floor beside something where a cat has room.
func beside(p: Vector3, far := 0.55) -> Vector3:
	for i in 14:
		var a := bot.r.randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * (far + 0.05 * i)
		var h := cat.ray(Vector3(q.x, maxf(p.y, 0.3) + 0.3, q.z), Vector3(q.x, -0.1, q.z))
		if h.is_empty() or (h.normal as Vector3).y < 0.9 or not Props.INSIDE.has_point(h.position + Vector3.UP * 0.1): continue
		_core.transform.origin = (h.position as Vector3) + Vector3.UP * 0.2
		var s := _core.shape as SphereShape3D
		s.radius = 0.15
		var free := cat.space.intersect_shape(_core, 1).is_empty()
		s.radius = 0.035
		if free: return h.position + Vector3.UP * 0.02
	return Vector3(-2.2, 0.02, 1.6)


# =====================================================================  seeds

func _targets() -> Array:
	var l := [["toaster", Toaster.now], ["chair", SwivelChair.now], ["robot", RobotVac.now], ["tree", FirTree.now], ["Robin", robin], ["Robin", robin], ["television", Television.now], ["roll", PaperRoll.now], ["cloth", TableCloth.now]]
	for s in Sled.all: l.append(["sled", s])
	for s in SaladBowl.all: l.append(["bowl", s])
	for s in RugSurf.all: l.append(["rug", s])
	for s: Node in LampSwing.all.values(): l.append(["lamp", s])
	for c in Curtain.all: l.append(["curtain", c])
	for p in Props.all: if is_instance_valid(p) and p.kind in [&"cucumber", &"soap", &"catnip_tin", &"cushion", &"ball", &"vase"] and not p.carried: l.append([String(p.kind), p])
	for b: Node in World.stage.find_children("*", "StaticBody3D", true, false): if b.has_meta("bounce"): l.append(["soft", b])
	return l.filter(func(a: Array) -> bool: return is_instance_valid(a[1]))


func _part_seeds() -> void:
	var first := int(World.arg("seed", "1"))
	for n in range(first, first + int(World.arg("seeds", "1"))):
		faults.clear()
		_scenes.clear()
		bot.r.seed = n
		seed(n)
		own(9)
		await secs(1.0)
		var nodes := _nodes()
		var loops := _loops()
		var end := now + float(World.arg("minutes", "3")) * 60.0
		var storms := 0
		var slow := 0.0
		_watching = true
		while now < end:
			await _storm()
			storms += 1
			var t := await _calm()
			slow = maxf(slow, t)
			if t > 12.0: fault("%.0f s until it stood again: mode %d %s" % [t, cat.mode, _where()])
		_watching = false
		charms.wear([])
		await secs(4.0)
		await _calm()
		await secs(26.0)                                  # whatever ends by itself has ended
		if RobotVac.now and RobotVac.now.cat_on():        # the angry robot has fetched the cat meanwhile. That is its own idea, and not left over from the storms
			await bot.until(func() -> bool: return RobotVac.now.raging <= 0.0, 25.0)
			await _calm()
		var more := _grown(nodes)
		expect(faults.is_empty(), "seed %d: %d storms, longest way back to the paws %.1f s, %d faults" % [n, storms, slow, faults.size()])
		expect(is_equal_approx(Engine.time_scale, 1.0), "time runs as always")
		var left := _left()
		expect(left.is_empty(), "nothing is left over: %s" % [left])
		expect(_loops() <= loops + 1, "nothing goes on humming at the cat: %d, before %d" % [_loops(), loops])
		var total: int = more.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		expect(total < 500, "%d nodes more: %s" % [total, more])
		expect(_scenes.size() >= 3, "Robin has a life: %s" % [_scenes])
		var lost := []
		for p in Props.all: if is_instance_valid(p) and not p.is_queued_for_deletion() and not p.carried and not Props.INSIDE.has_point(p.global_position) and not Props.also.has_point(p.global_position): lost.append("%s %s" % [p.kind, p.global_position.snappedf(0.1)])
		expect(lost.size() <= _lost_before, "all things are in the house: %s" % [lost])
		var life: Dictionary = JSON.parse_string(JSON.stringify((World.sim as Sim)._pack()))
		var odd := []
		for k: String in life.more: if not Save.valid({"day": 1, "more": {k: life.more[k]}}): odd.append(k + Save.fault(life.more[k], Save.MORE.get(k, Save.MORE["*"])))
		expect(Save.valid(life), "all of this life can be saved: %s" % [odd])


var _lost_before := 0


## To a thing, there everything is pressed for some seconds, by a hand that has no plan.
func _storm() -> void:
	var l := _targets()
	var t: Array = l[bot.r.randi() % l.size()]
	var p := (t[1] as Node3D).global_position
	if t[0] == "lamp": p = (t[1] as LampSwing).middle()
	did("<%s>" % t[0])
	if World.args.has("log"): print("    %5.1f  %s %s" % [now, t[0], p.snappedf(0.1)])
	if cat.mode == Cat.Mode.CARRIED: await secs(1.0)
	elif bot.r.randf() < 0.75 or not is_instance_valid(t[1]): cat.teleport(beside(p), bot.r.randf() * TAU)
	else:
		bot.ends = now + 9.0
		await bot.walk_to(p, 0.4, bot.r.randf() < 0.5)
		bot.ends = 1e9
	await bot.ticks(6)
	if t[0] == "lamp" and cat.mode == Cat.Mode.GROUND: cat.launch(Vector3(p.x - cat.global_position.x, 5.6, p.z - cat.global_position.z), &"")
	elif t[0] == "soft" and cat.mode == Cat.Mode.GROUND: cat.teleport(p + Vector3.UP * 0.8)
	# what a player holds in the hand now
	var x := bot.r.randf()
	if x < 0.62:
		var ids := CHARMS.duplicate()
		var a: String = ids.pop_at(bot.r.randi() % ids.size())
		charms.wear([a, ids[bot.r.randi() % ids.size()]] if x < 0.32 else [a])
		did("+".join(charms.worn))
	if bot.r.randf() < 0.06 and Catnip.now:
		Catnip.now.begin()
		did("catnip")
	if bot.r.randf() < 0.06 and TalkingCan.now and not TalkingCan.now._good().is_empty():
		var c: TalkingCan.Can = TalkingCan.now._good()[0]
		var id: StringName = TalkingCan.ORDERS.keys()[bot.r.randi() % TalkingCan.ORDERS.size()]
		TalkingCan.now.say(c, id)
		did("can:" + id)
	await _mash(bot.r.randf_range(2.5, 8.0))


func _mash(seconds: float) -> void:
	var end := now + seconds
	while now < end:
		var a: String = MASH[bot.r.randi() % MASH.size()]
		match bot.r.randi() % 5:
			0, 1:
				did(a)
				press(a, bot.r.randf_range(0.04, 0.2))
			2, 3:
				if _down.has(a): release(a)
				else:
					did("[" + a)
					hold(a)
			4: mouse(Vector2(bot.r.randf_range(-260, 260), bot.r.randf_range(-70, 70)))
		if _down.size() > 5: release(_down.keys()[bot.r.randi() % _down.size()])
		if bot.r.randf() < 0.012:
			did("notes")
			press("notes")
			await secs(0.4)
			if World.state == &"paused": (World.ui as Ui).go_on()
		await bot.ticks(bot.r.randi_range(1, 16))
	_let_go()


## Hands off. How many seconds until the cat stands on its paws?
func _calm() -> float:
	_let_go()
	var from := now
	var next := now + 1.0
	var bagged := now
	while now - from < 60.0:
		if World.state != &"playing": (World.ui as Ui).go_on()
		if cat.mode == Cat.Mode.GROUND and not PaperBag.now.on and not CHARMS.any(func(c: String) -> bool: return c != "heavy" and charms.all[StringName(c)].on): break          # the weight goes by itself after ten seconds
		if World.args.has("log") and now - from > 6.0 and int(now * 60.0) % 20 == 0: print("        waits: mode %d %s, keys %s" % [cat.mode, _where(), _down.keys()])
		if now > next and cat.mode != Cat.Mode.CARRIED:
			next = now + 1.0
			if cat.mode in [Cat.Mode.FLOP, Cat.Mode.RIDE, Cat.Mode.CLIMB]: press("jump", 0.06)
			elif cat.mode != Cat.Mode.FALL and charms.is_on() and not charms.all[&"rubber"].on: press("charm", 0.06)
		if cat.mode == Cat.Mode.CARRIED or Catnip.now.is_on() or Council.now.is_on(): from += get_physics_process_delta_time()
		if PaperBag.now.on and now - bagged < 12.0: from += get_physics_process_delta_time()          # a bag runs for up to seven seconds
		await bot.ticks()
	return now - from


func _where() -> String: return "%s at %s, %s m/s, by %s, row %d, floor %s" % [cat.pose, cat.global_position.snappedf(0.01), cat.velocity.snappedf(0.1), cat.stunt.by, cat.stunt.row, cat.floor_body.get_path() if is_instance_valid(cat.floor_body) else NodePath()]


# =====================================================================  what is left over

func _nodes() -> Dictionary:
	var d := {}
	for root: Node in [World.stage, World.main]:
		for c in root.get_children(): if c != World.stage and c != World.props: d[String(c.name)] = _count(c)
	for c in World.props.get_children():                      # things by their kind, heaps and puddles by their name
		var k: String = String((c as Prop).kind) if c is Prop else (c.get_script() as Script).get_global_name() if c.get_script() else String(c.name).rstrip("0123456789@")
		d["props " + k] = int(d.get("props " + k, 0)) + _count(c)
	return d


func _count(n: Node) -> int:
	var k := 1
	for c in n.get_children(): k += _count(c)
	return k


func _grown(before: Dictionary) -> Dictionary:
	var after := _nodes()
	var d := {}
	for k: String in after:
		var by := int(after[k]) - int(before.get(k, 0))
		if by > 12 and k != "props @RigidBody3D": d[k] = by          # shards have a limit of their own (PropShards)
	return d


## Loops of sound that hang on the cat or on a thing of the test.
func _loops() -> int:
	var n := 0
	for l: Variant in Sfx._loops.values(): n += int(l.on == cat and l.up >= 0.0)
	return n


## Only the current pieces held in place by Snowman._take belong here.
func _on_snowman(p: Prop) -> bool:
	if p.claimed_by != &"snowman" or not is_instance_valid(Porch.now): return false
	var man := Porch.now.snowman
	if not is_instance_valid(man) or not man.is_inside_tree() or man.is_queued_for_deletion(): return false
	if not is_instance_valid(man.head) or man.head.is_queued_for_deletion(): return false
	if not p.carried or not p.freeze or p.freeze_mode != RigidBody3D.FREEZE_MODE_KINEMATIC or p.collision_layer != 0 or p.collision_mask != 0: return false
	var at: Transform3D
	if p == man.head and man.has_head():
		at = man._head_at()
	elif p == man.hat and man.has_head():
		at = man._hat_at()
	elif p == man.nose:
		# The carrot stays in the face even when the head rolls away.
		at = man.head.global_transform * man._head_at().affine_inverse() * man._nose_at()
	else:
		return false
	# The last small wobble can stop short of the exact resting pose.
	return p.global_position.distance_to(at.origin) < 0.001 and p.global_basis.get_rotation_quaternion().angle_to(at.basis.get_rotation_quaternion()) < 0.003


func _left_claims() -> Array:
	var l := []
	for p in Props.all:
		if not is_instance_valid(p) or p.is_queued_for_deletion() or p.claimed_by == &"": continue
		if not _on_snowman(p): l.append("%s holds %s" % [p.claimed_by, p.kind])
	return l


## Everything that has to be as it was.
func _left() -> Array:
	var l := []
	if charms.is_on() or charms.pairs.on != "": l.append("a charm works")
	if not is_equal_approx(cat.weight, Cat.MASS): l.append("weight %.1f" % cat.weight)
	if cat.rubber != 0.0: l.append("rubber")
	if cat.slick > 0.0 and not BathFlood.now._cat_in and not (SoapSlide.now and SoapSlide.now.is_physics_processing()): l.append("slick %.1f" % cat.slick)
	var faces := cat._looks.duplicate()
	if Hours.me and Hours.me.can and Hours.me.can.left > 0.0: faces.erase(&"can")          # a can that a fall has opened: the cat smells it for some seconds, that is nothing left over
	if not faces.is_empty(): l.append("face %s" % [faces])
	var paces := cat._paces.keys().filter(func(k: Variant) -> bool: return not is_equal_approx(cat._paces[k], 1.0))
	if not paces.is_empty(): l.append("pace %s" % [paces])
	if cat.mode != Cat.Mode.GROUND: l.append("mode %d %s on %s" % [cat.mode, cat.pose, cat.stunt.on.name if is_instance_valid(cat.stunt.on) else &"nothing"])
	if not cat.floating.how.is_empty(): l.append("floats")
	if absf(cat.global_basis.y.y - 1.0) > 0.01 and cat.mode == Cat.Mode.GROUND: l.append("not upright")
	if not cat.visible: l.append("not to be seen")
	if cat.bite.on: l.append("bites")
	l.append_array(_left_claims())
	if charms.all[&"dot"]._dot.visible: l.append("dot")
	if charms.all[&"toast"]._slice and charms.all[&"toast"]._slice.visible: l.append("toast on the back")
	if SwivelChair.now.rider: l.append("rides the chair")
	for s in Sled.all: if s.rider or absf(s.mass - s.light) > 0.01: l.append("sled %s %.1f kg of %.1f" % [s.rider, s.mass, s.light])
	for s in SaladBowl.all: if s.rider or absf(s.mass - 1.1) > 0.01: l.append("bowl %s %.1f kg" % [s.rider, s.mass])
	for s: LampSwing in LampSwing.all.values(): if s.rider: l.append("hangs on the lamp")
	if robin and robin.rodeo.on: l.append("rides Robin")
	if robin and robin.hands.cat_on_arm: l.append("on the arm")
	if Catnip.now.is_on() or not Catnip.now.things.is_empty(): l.append("catnip")
	if Council.now.is_on(): l.append("council")
	if PaperBag.now.on or PaperBag.now._worn.visible or cat.driver.is_valid(): l.append("the bag or something else drives the cat")
	if robin and robin.motion.extra.is_valid() and Labels.now._dance < 0.0 and BubbleWrap.now._froze < 0.0: l.append("Robin stands on one leg")
	if Hours.me.can.going >= 0.0 or not cat.is_physics_processing(): l.append("still on the way to a can")
	if not (cat.get_meta("body") as Node3D).visible and World.cam.global_position.distance_to(cat.global_position) > 0.7: l.append("the cat is not to be seen")          # nearer than that the camera hides it
	if Hours.me.three.on or robin.fall.lucky or LivingClock.pretend >= 0.0 and Hours.me.three._back < 0.0 or Hours.me.three._pillow.visible: l.append("three in the morning")
	if RoastChicken.now and RoastChicken.now.held: l.append("chicken")
	if Television.now.film: l.append("a film runs, seen by %s" % Television.now.viewer)
	if OnceMore.me.on or (cat.get_meta("body") as Node3D).top_level: l.append("once more")
	if not World.cam.current: l.append("another eye")
	if YogaBall.now.rider != null and cat.mode != Cat.Mode.RIDE or YogaBall.now.state == YogaBall.JET and YogaBall.now._t > YogaBall.LONG + 0.3 or YogaBall.now._air >= 0 and YogaBall.now.state != YogaBall.JET or YogaBall.now.state == YogaBall.FULL and YogaBall.now.flat > 0.05: l.append("the ball, state %d" % YogaBall.now.state)
	if ToiletJoke.now.state != ToiletJoke.STILL and ToiletJoke.now.time > ToiletJoke.TURNS + 0.5 or cat.attention is Vector3 or ToiletJoke.now._jet.visible and ToiletJoke.now.state != ToiletJoke.BLAST: l.append("the toilet, state %d, the cat looks at %s" % [ToiletJoke.now.state, cat.attention])          # the water may turn to its end
	if VideoCall.now.on or cat.has_meta(&"taste") or Copier.now.storm > 0 or Copier.now._bar.visible: l.append("the office: call %s, storm %d" % [VideoCall.now.on, Copier.now.storm])
	if VisitorNight.now and (VisitorNight.now.is_on() or VisitorNight.now.he != null or VisitorNight.now.sack != null or not VisitorNight.now.fire.automatic or World.stage.get_node_or_null(^"Visitor") != null): l.append("the man in the chimney, %s" % VisitorNight.now.stage)
	if Visits.now and (Visits.now.is_on() or is_instance_valid(Visits.now.he) or Visits.now._wall != null or is_instance_valid(Visits.now.on_hook) or not Mischief.witnesses.is_empty() or robin.mind.company.is_valid()): l.append("somebody who rang the bell")
	var moods: Array = (World.light as HouseLight)._moods.keys().filter(func(k: Variant) -> bool: return (World.light as HouseLight)._moods[k].strength > 0.0)
	if not moods.is_empty(): l.append("light %s" % [moods])
	if cat.squeeze.door or cat.squeeze._shown or cat.squeeze.reacher.is_valid() or PawSearch.now.on: l.append("a flat cat or a long arm, %s" % cat.squeeze.arm)
	if DoorView.now.much > 0.0 or DoorView.now._sheet.visible: l.append("the house is cut open")
	for d: Door in (World.house as House).doors.values(): if d.is_held() and d != DoorService.now._shoe_door: l.append("%s is held by %s" % [d.title, d._holds.keys()])
	if World.state != &"playing": l.append("state %s" % World.state)
	if get_tree().paused: l.append("the tree is paused")
	if not is_equal_approx(Engine.time_scale, 1.0): l.append("time %.2f" % Engine.time_scale)
	var mates := cat.get_collision_exceptions().filter(func(b: Node) -> bool: return is_instance_valid(b) and b.has_method(&"mount"))
	if not mates.is_empty(): l.append("walks through %s" % [mates.map(func(b: Node) -> String: return b.name)])
	return l


# =====================================================================  gaps

## The cat falls onto edges and into gaps between furniture, 250 times, with a push to some side. It has to stand after 2.5 seconds.
func _part_gaps() -> void:
	charms.wear([])
	robin.mind.has_day = false
	var bad := {}
	var n := 0
	var longest := 0.0
	for i in 6000:
		if n >= int(World.arg("drops", "250")): break
		var p := Vector3(bot.r.randf_range(-6.4, 6.4), 0.0, bot.r.randf_range(-4.9, 4.9))
		if World.args.has("near"):
			var q := World.arg("near").split_floats(",")
			p = Vector3(q[0] + bot.r.randf_range(-1.2, 1.2), 0.0, q[1] + bot.r.randf_range(-1.2, 1.2))
		var a := _low(p)
		var b := _low(p + Vector3(0.18, 0, 0).rotated(Vector3.UP, bot.r.randf() * TAU))
		if absf(a - b) < 0.2 or maxf(a, b) > 1.9: continue
		_core.transform.origin = Vector3(p.x, maxf(a, b) + 0.3, p.z)
		(_core.shape as SphereShape3D).radius = 0.14
		var free := cat.space.intersect_shape(_core, 1).is_empty()
		(_core.shape as SphereShape3D).radius = 0.035
		if not free: continue
		n += 1
		cat.teleport(Vector3(p.x, maxf(a, b) + 0.2, p.z), bot.r.randf() * TAU)
		_rescues = cat.rescues
		var push := Vector3(bot.r.randf_range(-1.5, 1.5), 0.0, bot.r.randf_range(-1.5, 1.5)) if n % 2 else Vector3.ZERO
		cat.leap.fall(push, 0.0)
		var t := 0.0
		while cat.mode != Cat.Mode.GROUND and cat.mode != Cat.Mode.RIDE and t < 5.0:          # or it sits in a box
			await bot.ticks()
			t += 1.0 / 60.0
		longest = maxf(longest, t)
		if t > 2.5: bad["(%.1f, %.1f)" % [p.x, p.z]] = "%.1f s, %s" % [t, _where()]
		await bot.ticks(40)                               # and it is not lost afterwards
		if cat.rescues != _rescues: bad["(%.1f, %.1f)" % [p.x, p.z]] = "lost, now %s" % _where()
	var w := _thing(&"yarn_ball", Vector3(-2.2, 0.1, 1.2))                # the wool lies on the floor however it turns
	var low := 1.0
	for i in 60:
		if i % 20 == 0: w.apply_central_impulse(Vector3(0.09, 0.0, 0.06 * (i / 20 - 1)))
		await bot.ticks(4)
		low = minf(low, (w.global_transform * Vector3(0, 0.038, 0)).y)
	expect(low > 0.028, "a ball of wool rolls on the floor, its middle at least %.3f m high" % low)
	expect(bad.is_empty(), "%d falls into gaps, the longest %.1f s, %d bad" % [n, longest, bad.size()])
	for k: String in bad: print("        %s: %s" % [k, bad[k]])


# =====================================================================  shots

## The cat flies at full speed through the house, limp, on its paws, as a drill and as a rubber ball. No wall lets it out.
func _part_shots() -> void:
	robin.mind.has_day = false
	var bad := []
	var n := {"limp": 0, "thrown": 0, "drill": 0, "rubber": 0}
	for i in int(World.arg("shots", "160")):
		var how: String = n.keys()[i % 4]
		var p := beside(Vector3(bot.r.randf_range(-6.2, 6.2), 0.1, bot.r.randf_range(-4.7, 4.7)), 0.1)
		own(9, ["toast"] if how == "drill" else ["rubber"] if how == "rubber" else [])
		cat.teleport(p + Vector3.UP * 0.1, bot.r.randf() * TAU)
		World.cam.yaw = cat.yaw
		_rescues = cat.rescues
		await bot.ticks(3)
		n[how] += 1
		var a := bot.r.randf() * TAU
		var v := Vector3(cos(a), bot.r.randf_range(0.0, 0.5), sin(a)) * 11.0
		match how:
			"limp":
				cat.flop()
				cat.launch(v, &"bed")
			"thrown": cat.launch(v, &"bed")
			"drill":
				charms.all[&"toast"].rest = 0.0
				charms.use()
				await bot.ticks(12)
				press("flop", 0.05)
			"rubber":
				charms.all[&"rubber"].rest = 0.0
				charms.use()
				charms.all[&"rubber"]._fast = 10.4
				cat.stunt.limp.linear_velocity = v
		var was := cat.global_position
		for k in 100:
			await bot.ticks()
			var c := cat.global_position
			if absf(c.x) > 6.7 or absf(c.z) > 5.1 or c.y < -0.12 or c.y > 2.7 or cat.rescues != _rescues:
				bad.append("%s from %s with %s: %s, before %s, tick %d" % [how, p.snappedf(0.1), v.snappedf(0.1), c.snappedf(0.01), was.snappedf(0.01), k])
				break
			was = c
	expect(bad.is_empty(), "shots %s, %d go through a wall" % [n, bad.size()])
	for w: String in bad: print("        ", w)


func _low(p: Vector3) -> float:
	var h := cat.ray(Vector3(p.x, 2.3, p.z), Vector3(p.x, -0.1, p.z))
	return h.position.y if not h.is_empty() else 0.0


# =====================================================================  pairs

func _thing(kind: StringName, at: Vector3) -> Prop:
	var p := Props.make(kind, Transform3D(Basis.IDENTITY, at), {}, false)
	_made.append(p)
	return p


## Begins one state, as the game itself does it. True when it goes on now.
func _begin(id: String) -> bool:
	match id:
		"limp":
			cat.flop()
			return cat.mode == Cat.Mode.FLOP
		"thrown":
			cat.launch(Vector3(1.2, 4.2, -1.2), &"bed", Vector2(5, 0))
			return cat.mode == Cat.Mode.FALL or cat.mode == Cat.Mode.FLOP
		"chair":
			SwivelChair.now.mount(cat)
			return SwivelChair.now.rider == cat
		"sled":
			var c := cat.global_position                 # the box comes to the cat, or it would have to be put into it
			Sled.all[0]._put(Transform3D(Sled.all[0].home.basis, Vector3(c.x, maxf(c.y - 0.05, 0.0), c.z)))
			Sled.all[0].mount(cat)
			return Sled.all[0].rider == cat
		"bowl":
			SaladBowl.all[0].mount(cat)
			return SaladBowl.all[0].rider == cat
		"lamp":
			var l: LampSwing = LampSwing.all[&"living"]
			l._grab(cat)
			return l.rider == cat
		"rodeo":
			robin.rodeo._mount(cat)
			return robin.rodeo.on
		"bite":
			if cat.mode == Cat.Mode.GROUND: cat.teleport(Vector3(-3.4, 0.02, 0.05), 0.0)          # the ankle of Robin
			await bot.ticks(3)
			var g := cat.bite.find(0.6)
			return g != null and cat.bite.seize(g)
		"thunder", "static", "toast", "dot", "heavy", "rubber":
			charms.wear([id])
			return charms.use()
		"catnip":
			Catnip.now.begin()
			return Catnip.now.is_on()
		"council":
			World.clock.set_time(23.2)
			Council.now._day_of = -1
			Council.now.convene()
			return Council.now.is_on()
		"can":
			var c := TalkingCan.now._good()
			if c.is_empty(): return false
			TalkingCan.now._do([&"metal", &"party", &"heat", &"night"][randi() % 4], c[0].prop)
			return TalkingCan.now._ends.size() > 0
		"chicken":
			if RoastChicken.now == null: return false
			RoastChicken.now._run_off(cat)
			return true
		"warp":                                  # a can opens in the kitchen (G11)
			var way := Hours.me.can
			way.rest = 0.0
			way.opened(FoodCan.all[0].prop, &"cat")
			return way.takes(&"meow") and way.go()
		"three":
			Hours.me.three.start(&"test")
			await bot.ticks(45)
			return Hours.me.three.on
		"call":                                  # the office (H8)
			VideoCall.now.leave(&"off")
			VideoCall.now.join(true)
			VideoCall.now.press(3)
			return VideoCall.now.on
		"copies":
			var c := Copier.now
			if c.last == null:
				c.last = CatCopy.new()
				c.last.develop(c)
			c._start_storm()
			return c.storm > 0
		"bag":                                   # small things, big trouble (H3)
			if not PaperBag.now.may_wear(): PaperBag.now.bring(cat.global_position + Vector3(0.0, 0.1, 0.4))
			return PaperBag.now.wear()
		"ball", "jet":                           # round things (H9)
			var b := YogaBall.now
			if cat.global_position.y > 1.5: return false            # no room for a ball below the ceiling
			if cat.mode == Cat.Mode.RIDE: return false              # nobody climbs from one ride onto another, the key is not offered there
			b.fill()
			b._put(Transform3D(Basis.IDENTITY, cat.global_position + Vector3(0.0, 0.33, 0.0)))
			cat.global_position += Vector3.UP * 0.34
			b.mount(cat)
			if id == "jet" and b.rider == cat: b.jet()
			return b.rider == cat
		"stare", "geyser":                       # and water (H9)
			var j := ToiletJoke.now
			if not cat.mode in [Cat.Mode.GROUND, Cat.Mode.FALL]: return false
			j.calm()
			j._lid_up()
			if j.lid and j.lid.amount < 0.95: await bot.ticks(40)          # the first time it is shut, and it would press the cat against the tank
			cat.teleport(j._place_of(Vector3(0, 0.4, 0)).origin, 0.0)
			if id == "stare": j.flush(&"cat")
			else:
				j.clog()
				j._what = "sock"
				j.time = ToiletJoke.WARN - 0.1
			return j.state != ToiletJoke.STILL
		"films":                                 # the cat looks at the films of the pet cameras (H7)
			if not cat.mode in [Cat.Mode.GROUND, Cat.Mode.FALL]: return false
			var f := Film.new()
			f.tex = ImageTexture.create_from_image(Image.create_empty(Film.SIZE.x * Film.GRID.x, Film.SIZE.y * Film.GRID.y, false, Image.FORMAT_RGB8))
			PetCams.me.films.assign([f])
			var tv := Television.now._screen.global_transform.origin
			cat.teleport(Vector3(tv.x, 0.02, tv.z + 0.8), 0.0)
			await bot.ticks(6)
			for v in Television.now._screen.find_children("*", "Area3D", true, false):
				if v is Television.Viewing and v.can(cat): cat.do_verb(&"sit", v)
			for i in 120:                         # it goes to its place first, and that takes from 0.3 to 1.5 seconds
				if Television.now.film != null: break
				await bot.ticks(1)
			return Television.now.film != null
		"again":                                 # the end of a great run once more (H7)
			if World.state != &"playing": return false
			for i in 3:
				Bus.trick.emit(&"flip", "Flip", 120, cat.global_position)
				await bot.ticks(45)
			OnceMore.me._on_run(400, [], &"living")
			OnceMore.me.play()
			await bot.ticks(20)
			return OnceMore.me.on
		"visitor":                               # the man in the chimney at his work (H1)
			VisitorNight.now.begin(&"work")
			return VisitorNight.now.is_on()
		"plumber", "guest":                      # below the sink, on the armchair (H5)
			var v := Visits.now
			v.begin(StringName(id), &"there")
			for i in 600:
				if not v.is_on() or v.stage == &"leave" or (v.job.under if v.job is Plumber else v.job.sits): break
				await bot.ticks()
			return v.is_on()
		"bread":
			if cat.roof < 0.4: cat.teleport(Vector3(-3.0, 0.02, 0.5), 0.0)          # below the shelf of the coffee table there is no way to the bread
			await bot.ticks(2)
			Baguette.now.bring(cat.global_position + Vector3(0.0, 0.15, -0.2))
			(cat.get_node(^"Mouth") as CatMouth)._grab(Baguette.now.bread)
			return cat.holding == Baguette.now.bread
		"label":
			Labels.now.unpack({})
			Labels.now.stick(&"fragile", &"tail")
			Labels.now._rest = 0.0
			return Labels.now.of(&"tail") != null
		"rage":
			RobotVac.now.rage()
			return true
		"bath_day", "vet":
			sim.director.start(StringName(id), 1.0)
			await bot.ticks(20)
			return true
		"carried":
			if robin.hands.cat_on_arm: return true
			robin.hands.lift_cat()
			return cat.mode == Cat.Mode.CARRIED
		"asleep":
			cat.acts.rest = &"sleep"
			return cat.mode == Cat.Mode.GROUND
		"diary":
			(World.ui as Ui).show_diary(Diary.write(sim))
			return World.state == &"paused"
		"title":
			World.set_state(&"title")
			return true
		"pause":
			(World.ui as Ui).pause()
			return World.state == &"paused"
		"save":
			var text := JSON.stringify(sim._pack())
			sim._unpack(JSON.parse_string(text))
			return true
		"under":
			if cat.mode != Cat.Mode.GROUND: return false
			var d := _shut_door()
			cat.teleport(d.place(d.wide * 0.5, -0.36), cat.yaw)
			cat.squeeze.start(d)
			return cat.mode == Cat.Mode.SQUEEZE
		"paw":
			if cat.mode != Cat.Mode.GROUND: return false
			var d := _shut_door()
			cat.teleport(d.place(d.wide * 0.5, -0.36), cat.yaw)
			if not PawSearch.now.search(d): return false
			PawSearch.now._hand = 0.8            # nobody holds the key here
			PawSearch.now.far = 0.4
			return PawSearch.now.on
		"butler": return DoorService.now.call_robin(_shut_door())
	return false


func _shut_door() -> Door:
	var d: Door = (World.house as House).doors[&"hall_bath"]
	if not d.is_held():
		d._goal = -1.0
		d.angle = 0.0
		d.speed = 0.0
		d._apply()
	return d


## What gets the player out of it. The rest has to end by itself.
func _undo(id: String) -> void:
	match id:
		"title": World.set_state(&"playing")
		"diary", "pause": (World.ui as Ui).go_on()
		"bath_day", "vet":
			sim.director.running.erase(StringName(id))
			Bus.event_ended.emit(StringName(id))
			robin.mind._cancel()
			robin.stop()
			robin.hands.free_cat()
		"carried": robin.hands.free_cat()
		"rage": RobotVac.now.calm()
		"bread": if cat.holding: (cat.get_node(^"Mouth") as CatMouth).drop()
		"label": Labels.now.unpack({})
		"three": Hours.me.three.stop()
		"stare": ToiletJoke.now.calm()           # the flush runs for longer than this test waits, and it stands still while the game is paused
		"again": OnceMore.me.stop()
		"films": cat.acts.stop()                 # the player walks away
		"geyser":
			ToiletJoke.now.calm()                # or it breaks out only after the pause of the first one
			BathFlood.now.dry()
		"asleep": cat.acts.stir()
		"call": VideoCall.now.leave()
		"copies": Copier.now.stop()              # it ends by itself after five to eight seconds, longer than this test waits
		"visitor":
			VisitorNight.now.go_away(&"test")
			VisitorNight.now.unpack({})
		"plumber", "guest":
			Visits.now.go_away(&"test")
			Visits.now.unpack({})
		"butler":
			robin.mind._cancel()
			robin.mind._wants.clear()
			robin.stop()
			DoorService.now.unpack({})


func _part_pairs() -> void:
	var firsts := World.arg("first", ",".join(PAIRS)).split(",")
	var thens := World.arg("then", ",".join(PAIRS)).split(",")
	robin.mind.has_day = false
	World.clock.running = false
	var rug: Vector3 = Council.now._rug.global_position
	for a: String in firsts:
		var bad := []
		var dead := []
		var not_now := []                                 # refused in the middle of the first, and that is the answer to it
		for b: String in thens:
			if a == b: continue
			await _fresh(rug)
			last = [a, b]
			var loops := _loops()
			var ok := await _begin(a)
			if not ok:
				dead.append(a)
				break
			await bot.ticks(24)
			var second := await _begin(b)
			if not second: not_now.append(b)
			await bot.ticks(30)
			_undo(b)
			_undo(a)
			await bot.ticks(3)
			var t := await _calm_pair()
			var left := _left()
			if not left.is_empty():
				await bot.ticks(90)
				left = _left()
			if cat.rescues != _rescues:
				_rescues = cat.rescues
				left.append("was lost")
			if _loops() > loops: left.append("hums on (%d)" % (_loops() - loops))
			if t > 4.0: left.append("%.0f s until it stood" % t)
			if not left.is_empty(): bad.append("%s%s: %s" % [b, "" if second else " (did not begin)", left])
		expect(dead.is_empty(), "%s begins" % a)
		expect(bad.is_empty(), "%s, and in the middle of it the %d others. %d began, refused were %s" % [a, thens.size() - 1, thens.size() - 1 - not_now.size(), not_now])
		for w: String in bad: print("        %s + %s" % [a, w])


## Like _calm, but catnip, council and the hand of Robin are ended here: they take too long.
func _calm_pair() -> float:
	Catnip.now.stop(true)
	if Council.now.is_on(): Council.now._break_off()
	World.clock.set_time(11.0)                            # the gifts still lie there, and at night the council would come again
	TalkingCan.now.quiet()
	if RoastChicken.now and RoastChicken.now.held: RoastChicken.now._let_go(cat)
	var t := await _calm()
	charms.wear([])
	if cat.bite.on: cat.bite.let_go(&"key")
	await bot.ticks(20)
	return t


func _fresh(rug: Vector3) -> void:
	for p in _made: if is_instance_valid(p): p.queue_free()
	_made.clear()
	if World.state != &"playing": (World.ui as Ui).go_on()
	for s: StringName in sim.director.running.keys(): sim.director.running.erase(s)
	Bus.spells_end.emit(&"test")
	robin.mind._cancel()
	robin.stop()
	robin.hands.free_cat()
	robin.stand()
	robin.teleport(Vector3(-3.4, 0, -0.4), 0.0)
	robin.rodeo._free_at = -1000.0
	World.clock.set_time(11.0)
	sim.needs.frozen = true
	own(9)
	if PaperBag.now: PaperBag.now.unpack({"brought": 1000})          # or the bag of the pair before lies between the cat and the bread
	Sled.all[0]._put(Sled.all[0].home)
	SaladBowl.all[0]._put(SaladBowl.all[0].home)
	SwivelChair.now._put(SwivelChair.now.home)
	cat.teleport(rug + Vector3(0.2, 0.03, 0.75), 0.0)
	var k := 0
	for g: StringName in [&"coin", &"toy_mouse", &"letter", &"ball", &"bread"]:
		_thing(g, rug + Vector3(-0.5 + 0.25 * k, 0.05, -0.3))
		k += 1
	await bot.ticks(20)
	var v := RobotVac.now                                 # it is eleven, so it drives out. A cat that falls on it three times makes it angry, and then it fetches the cat again in the pairs that follow
	if v and v.state != RobotVac.DOCK:
		if cat.mode == Cat.Mode.RIDE and cat.stunt.on == v: cat.teleport(rug + Vector3(0.2, 0.03, 0.75), 0.0)
		v.calm()
		v.global_transform = v._home
		v._yaw = v._home.basis.get_euler().y
		v._y = v._home.origin.y
		v._close()
	_rescues = cat.rescues

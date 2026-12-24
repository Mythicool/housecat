class_name MindActs
extends RefCounted
## The reactions of Robin. The upper half decides what a thing that was seen or heard is worth, the lower half are the scenes. Each scene is a function that gets its MindScene and can be broken off at every step.
## Never the same answer twice in a row: HumanMind.one_of() leaves out the last two.

## What Robin says to a kind of mischief (situations of MindWords).
const SAYS := {&"broke": &"broke", &"spilled": &"spilled", &"fell": &"fell", &"tree_down": &"tree_down", &"tree_shake": &"tree_shake", &"flood": &"flood", &"tap_on": &"tap", &"tv_on": &"tv", &"tv_paw": &"tv", &"record_on": &"record",
	&"record_hangs": &"record", &"scratch": &"record", &"piano": &"piano", &"typing": &"typing", &"letter_sent": &"letter", &"scratched": &"scratch", &"curtain_ring": &"curtain", &"curtain_claws": &"curtain", &"curtain_down": &"curtain",
	&"paper": &"paper", &"paper_all": &"paper", &"opened": &"opened", &"drank": &"drank", &"robot_sock": &"robot"}
const BODY_NOISE := {&"land": true, &"bump": true, &"claws": true, &"kick": true, &"scratch": true, &"paper": true, &"rattle": true}
const QUIET_FOR := 55.0          ## seconds without seeing the cat, then Robin gets suspicious
const ALONE: Array[StringName] = [&"call", &"shower", &"sleep", &"waking"]
const QUIET: Array[StringName] = [&"watch", &"read", &"dream", &"eat", &"tree"]              ## parts of the day in which there is time for a cat

const BED_LAMP := &"bed_right"

var mind: HumanMind
var human: Human
var door: Door                   ## the one behind which the cat is shut out
var door_time := 0.0

var _paw: CatPaw
var _pushed := {}                ## thing -> time of the last slow push
var _on_top := 0.0               ## seconds that the cat is where food is made
var _told_off := 0
var _at_lap := 0.0
var _close := 0.0
var _meows := PackedFloat32Array()
var _checked := 0.0              ## how loud the last noise was that Robin went to look for
var _glance := 0.0
var _heard := {}                 ## kind of a noise -> [when Robin heard it last, how loud it was]


func _init(of: HumanMind) -> void:
	mind = of
	human = of.human


func cat() -> Cat: return World.cat as Cat


func asleep() -> bool: return human.motion.face.asleep


# =====================================================================  what is it worth?

## Five times a second, after the senses.
func watch(dt: float) -> void:
	var c := cat()
	if c == null: return
	if _paw == null or not is_instance_valid(_paw):
		_paw = c.get_node_or_null(^"Paw") as CatPaw
		if _paw: _paw.pushing.connect(_on_push)
	_watch_door(dt)
	if asleep(): return
	_at_lap = _at_lap + dt if c.mode == Cat.Mode.GROUND and c.floor_body == human.lap else 0.0
	if _at_lap > 0.8: mind.want(&"lap", mind.REACT, c)
	var busy: bool = mind.scene != null and mind.scene.level > mind.DAY
	if _glance > 0.0:
		_glance -= dt
		if _glance <= 0.0 and not busy: human.look(null)
	if mind.senses.unseen_for > QUIET_FOR and mind.time > 30.0 and World.clock.speed < 2.5 and not busy and not mind.activity in ALONE and not (mind.scene and mind.scene.id in mind.FIRM) and door == null and mind.free_for() > 0.4 and mind.cool(&"quiet", 170.0): mind.want(&"quiet", mind.SMALL, c)
	if not mind.senses.seen or c.mode == Cat.Mode.CARRIED: return
	var far := c.global_position.distance_to(human.global_position)
	var y := c.global_position.y
	var room := Plan.room_at(c.global_position)
	var up := room == &"kitchen" and y > 0.55 and y < 1.06 and c.mode == Cat.Mode.GROUND
	_on_top = _on_top + dt if up else 0.0
	if _on_top > 1.6 and mind.cool(&"off", 14.0): mind.want(&"off", mind.REACT, c)
	if busy or up: return
	if mind.activity == &"call" and far < 1.3 and y > 0.5 and mind.cool(&"call_cat", 25.0):
		mind.want(&"call_cat", mind.SMALL, c)
		return
	if absf(c.speed) > 0.3 and far < 5.0 and mind.cool(&"glance", 8.0):
		human.look(c)
		_glance = 1.8
	var rests := c.pose in [&"sleep", &"loaf", &"lie", &"sit"]
	_close = _close + dt if far < 1.5 and absf(c.speed) < 0.1 else 0.0
	if _close > 2.5 and randf() < 0.05 + 0.10 * mind.love and mind.cool(&"pet", 50.0): mind.want(&"pet", mind.SMALL, c)
	elif rests and mind.senses.seen_for > 2.0 and randf() < 0.010 + 0.012 * mind.love and mind.cool(&"pose", 80.0):
		mind.want(mind.one_of([[&"photo", 1.0], [&"cute", 0.7], [&"pet", 0.6]]), mind.SMALL, c)
	elif mind.row >= 0 and MindDay.ROWS[mind.row][2] in QUIET and far < 4.5 and mind.love > 0.5 and mind.patience > 0.5 and randf() < 0.008 and mind.cool(&"play", 200.0): mind.want(&"play", mind.SMALL, c)


func on_cat_seen(after: float) -> void:
	if after > 45.0 and mind.activity != &"call" and mind.cool(&"greet", 50.0): mind.want(&"greet", mind.SMALL, cat())


func on_noise(pos: Vector3, loud: float, kind: StringName, source: Node) -> void:
	mind.senses.noises += 1
	if asleep():
		if loud > 0.42 or mind.senses.noises >= 5:
			mind.senses.noises = 0
			mind.want(&"night", mind.REACT, {"what": null, "pos": pos})
		elif loud > 0.10 and mind.cool(&"stir", 7.0): _stir()
		return
	var known := false
	for f in mind.senses.findings:
		if f.seen and f.pos.distance_to(pos) < 1.2: known = true
	var sees := human.sees_point(pos + Vector3.UP * 0.1, 8.0)
	if sees: mind.senses.notice(pos, 1.0)
	if known or sees or kind == &"robot": return
	var most := 0.42 if BODY_NOISE.has(kind) else 0.20
	var before: Array = _heard.get(kind, [-100.0, 0.0])
	if mind.time - float(before[0]) < 60.0 and loud < float(before[1]) * 1.4: most *= 2.0           # one gets used to a noise that comes again and again, but not to a louder one
	if mind.scene and mind.scene.level == mind.CHORE: most = maxf(most, 0.38)
	if loud > 0.10: _heard[kind] = [mind.time, loud]
	if World.args.has("trace"): print("    %6.1f  hears %s, %.2f, %s from %s" % [mind.time, kind, loud, pos.snappedf(0.1), source.name if is_instance_valid(source) else &"-"])
	var again := 20.0 if loud < _checked * 1.4 else 3.0                          # a bang after a small noise is something new
	if mind.activity == &"call":
		again = 45.0                                                             # "One moment, please. The cat."
		most = maxf(most, 0.17)
	if loud > most and mind.cool(&"check", again):
		_checked = loud
		if mind.activity == &"call": mind.speak(&"call_noise")
		mind.want(&"check", mind.REACT, {"what": null, "pos": pos, "kind": kind})
	elif loud > 0.10 and (mind.scene == null or mind.scene.level < mind.CHORE) and mind.cool(&"look_up", 15.0): mind.want(&"look_up", mind.SMALL, {"what": null, "pos": pos, "kind": kind})


## A sleeping Robin turns and talks, and goes on sleeping.
func _stir() -> void:
	mind.played[&"stir"] = int(mind.played.get(&"stir", 0)) + 1
	mind.speak(&"night_stir")
	if randf() < 0.5: human.turn_over([1.0, 0.0, -1.0].pick_random())


func on_meow(kind: StringName, pos: Vector3, loud: float) -> void:
	if loud < 0.05: return
	_meows.append(mind.time)
	while _meows.size() > 0 and mind.time - _meows[0] > 20.0: _meows.remove_at(0)
	if door and pos.distance_to(door.global_position) < 1.6 and mind.time - door_time > 12.0:
		mind.want(&"let_in", mind.REACT, null)
		return
	if asleep():
		mind.senses.noises += 1
		if mind.hour() > 4.8 and mind.hour() < 6.5 and _meows.size() >= 3 and mind.cool(&"early", 400.0): mind.want(&"early", mind.REACT, cat())
		elif _meows.size() >= 5: on_noise(pos, 0.5, &"meow", cat())
		elif mind.cool(&"stir", 6.0): _stir()
		return
	var bowl := mind.bowl(&"eat")
	if bowl and bowl.left < 0.12 and kind in [&"food", &"demand", &"ask"] and _meows.size() >= 2 and mind.cool(&"extra", 180.0):
		mind.want(&"treat", mind.SMALL, cat())
		return
	if _meows.size() >= 4 and mind.cool(&"play", 90.0):
		_meows.clear()
		mind.want(mind.one_of([[&"play", 1.0], [&"pet", 1.0], [&"treat", 0.6]]), mind.SMALL, cat())
	elif mind.cool(&"answer", 7.0): mind.want(&"answer", mind.SMALL, cat())


func on_mischief(kind: StringName, what: Node, points: int, pos: Vector3, known: bool, saw_it: bool) -> void:
	if asleep() or not known: return
	mind.lose(minf(points * 0.0065, 0.28) * (1.0 if saw_it else 0.5))
	if mind.scene and mind.scene.id in [&"stare", &"two_hands"]: return              # that scene sees for itself how it ends
	if not SAYS.has(kind): return
	if points < 5 and not mind.cool(&"trifle", 12.0) or points < 20 and not mind.cool(&"scold", 6.0): return
	mind.want(&"scold", mind.STERN if points >= 20 else mind.REACT, {"what": what, "kind": kind, "pos": pos, "points": points, "saw": saw_it})


## Robin comes into a room and sees what has happened there.
func on_found(f: Dictionary) -> void:
	if mind.blames.is_valid() and mind.blames.call(f): return
	mind.lose(minf(f.points * 0.0045, 0.2))
	if f.points < 6 and not mind.cool(&"find_small", 30.0): return
	mind.want(&"find", mind.STERN, f)


func on_cute(kind: StringName, _amount: float) -> void:
	match kind:
		&"gift": mind.want(&"gift", mind.REACT, cat())
		&"ride", &"watch_tv", &"tap_drink": if mind.senses.seen and mind.cool(&"pose", 60.0): mind.want(mind.one_of([[&"photo", 1.0], [&"laugh", 0.8]]), mind.SMALL, cat())
		&"purr", &"knead", &"scratch_post": if mind.senses.seen and mind.cool(&"cute", 30.0): mind.want(mind.one_of([[&"cute", 1.0], [&"pet", 0.8]]), mind.SMALL, cat())


func on_cat_did(_verb: StringName, _what: Node) -> void: pass


func _on_push(what: Node, seconds: float) -> void:
	_pushed[what] = mind.time
	if _pushed.size() > 6: _pushed.erase(_pushed.keys()[0])
	if asleep() or seconds < 0.30 or not mind.senses.seen or not what is Prop: return
	var p := what as Prop
	if p.global_position.y < 0.30 or p.is_toy or p.global_position.distance_to(human.global_position) > 6.0 or mind.scene and mind.scene.id == &"stare": return
	if mind.takes_push.is_valid() and mind.takes_push.call(p): return
	mind.want(&"stare", mind.STARE, p, 1.0)


# =====================================================================  small reactions

func look_up(s: MindScene) -> void:
	s.look(s.about.pos)
	await s.wait(1.3)
	if mind.cross() > 0.5: s.sound(&"sigh")
	elif randf() < 0.4: await s.say(&"name")
	await s.wait(0.5)


func greet(s: MindScene) -> void:
	s.look(cat())
	s.mood(&"happy" if mind.cross() < 0.5 else &"rest")
	await s.say(&"greet")
	if mind.senses.near_cat(1.8) and mind.love > 0.45 and mind.cool(&"pet", 40.0): await pet(s)


## Nothing was heard and nothing was seen for a while. That is never good: Robin goes to look what the cat is doing.
func quiet(s: MindScene) -> void:
	var c := cat()
	await s.say(&"quiet", false)
	await s.wait(0.8)
	s.tell(&"notice")
	if not await s.near(c.global_position, 1.7) or s.over: return
	s.look(c)
	if not mind.senses.seen:
		await _look_round(s, c.global_position)
		if not mind.senses.seen:
			if not s.over: await s.say(&"name")
			return
	await s.wait(1.6)
	if s.over: return
	if c.pose in [&"sleep", &"loaf", &"lie", &"sit"] and randf() < 0.4 + 0.4 * mind.love: await mind.acts.call(mind.one_of([[&"cute", 1.0], [&"photo", 1.0], [&"pet", 1.0]]), s)
	else:
		await s.say(&"quiet_seen")
		await s.wait(1.5)


func answer(s: MindScene) -> void:
	s.look(cat())
	await s.wait(0.3)
	await s.say(&"answer")
	await s.wait(0.6)


func cute(s: MindScene) -> void:
	s.look(cat())
	s.mood(&"happy")
	await s.wait(0.5)
	await s.say(&"cute")
	await s.wait(1.0)


func zoom(s: MindScene) -> void:
	s.look(cat())
	s.mood(&"oh")
	await s.wait(1.0)
	await s.say(&"zoom")
	await s.wait(1.5)


func call_cat(s: MindScene) -> void:
	s.look(cat())
	await s.say(&"call_cat")
	mind.gain(0.02)
	await s.play(&"laugh", 2.2)


func gift(s: MindScene) -> void:
	s.look(cat())
	s.mood(&"oh")
	await s.wait(0.5)
	await s.say(&"gift")
	mind.gain(0.06)
	await pet(s)


## The cat is stroked where it is.
func pet(s: MindScene) -> void:
	var c := cat()
	if s.over or c == null: return
	s.tell(&"pet")
	s.mood(&"happy")
	if human.motion.posture != &"stand" and not mind.senses.near_cat(0.75): await s.order(human.stand, 5.0)
	if not s.over: s.say(&"pet", false)
	if await s.order(human.stroke_cat.bind(5.5), 16.0):
		mind.gain(0.04)
		await s.wait(0.5)
	elif not s.over: await s.say(&"name")


func photo(s: MindScene) -> void:
	var c := cat()
	if c == null: return
	s.tell(&"photo")
	s.look(c)
	s.mood(&"happy")
	if human.motion.posture == &"stand": await s.near(c.global_position, 1.25, &"tiptoe")
	if not s.over: mind.things.give(&"phone", 1)
	if human.motion.posture == &"stand": await s.order(human.crouch.bind(12.0, 0.45), 3.0)
	await s.play(&"phone")
	s.say(&"photo", false)
	for i in 2:
		await s.wait(1.3)
		s.sound(&"camera", human.motion.hand_at(1), 6.0)
		if not s.over: mind.things.flash()
	mind.gain(0.03)
	await s.wait(1.2)
	if s.over: return
	human.stop_play()
	mind.things.give(&"", 1)
	await s.order(human.crouch.bind(0.0, 0.0), 3.0)


## A feather on a string. It ends when the cat has caught it some times, or does not want to.
func play(s: MindScene) -> void:
	var c := cat()
	if c == null: return
	s.look(c)
	s.mood(&"happy")
	s.tell(&"play")
	await s.say(&"play", false)
	await s.near(c.global_position, 1.35)
	if s.over: return
	mind.things.give(&"wand", 1)
	human.reach("r", mind.things.rubber, &"ahead")
	c.attention = mind.things.feather
	var end := mind.time + 16.0
	var hits := 0
	while not s.over and mind.time < end:
		await s.wait(0.4)
		if s.over or not is_instance_valid(mind.things.feather): break
		if mind.things.feather.hits > hits:
			hits = mind.things.feather.hits
			mind.gain(0.02)
			s.sound(&"laugh" if hits % 3 == 1 else &"giggle", null, -4.0)
			end = maxf(end, mind.time + 6.0) if hits < 6 else mind.time
		var to := c.global_position - human.global_position
		if to.length() > 3.6: break
		if to.length() > 0.4 and absf(angle_difference(human.yaw, atan2(-to.x, -to.z))) > 0.7: human.yaw_goal = atan2(-to.x, -to.z)
	if s.over: return
	mind.things.give(&"", 1)
	human.let_go("r")
	await s.say(&"play_end")


func treat(s: MindScene) -> void:
	await s.empty_hands()
	s.say(&"treat", false)
	await s.use(&"treats")
	var leaf := human.get_tree().get_first_node_in_group(&"treat_cupboard")
	if leaf is Leaf: await s.order(human.open.bind(leaf, 0.9), 14.0)
	s.sound(&"treats", null, 3.0)
	await s.wait(1.0)
	if leaf is Leaf: await s.order(human.close.bind(leaf), 14.0)
	s.tell(&"feed")
	var c := cat()
	if c == null: return
	s.look(c)
	s.sound(&"pspsps")
	if not await s.near(c.global_position, 0.75) or s.over: return
	var at := human.global_transform * Vector3(0.10, 0.02, -0.46)
	await s.order(human.crouch.bind(32.0, 0.9), 3.0)
	if s.over: return
	human.reach("r", at + Vector3.UP * 0.06, &"down")
	await s.wait(1.0)
	if s.over: return
	Grains.heap(&"kibble", at + Vector3.UP * 0.05, 12, 0.05)
	s.sound(&"kibble", at, -6.0)
	mind.gain(0.03)
	await s.wait(0.5)
	if not s.over: human.let_go("r")
	await s.order(human.crouch.bind(0.0, 0.0), 3.0)


## Nobody moves while there is a cat on the lap.
func lap(s: MindScene) -> void:
	s.most = 170.0
	var c := cat()
	s.look(c)
	s.mood(&"happy")
	s.tell(&"pet")
	s.say(&"lap", false)
	var on := func() -> bool: return c.mode == Cat.Mode.GROUND and human.motion.posture == &"sit" and c.global_position.distance_to(human.lap.to_global(human._lap_shape.position)) < 0.40
	while not s.over and on.call():
		await s.order(human.stroke_cat.bind(7.0), 10.0)
		mind.gain(0.02)
		await s.until(func() -> bool: return not on.call(), 6.0)
		if s.age() > 60.0 and not mind.stays_now(): break
		if randf() < 0.3: await s.say(&"pet")
	if s.over or not on.call(): return
	await s.say(&"lap_end")
	await s.wait(1.5)
	await s.order(human.stand, 6.0)


func tripped(s: MindScene) -> void:
	s.look(cat())
	await s.wait(0.8)
	await s.say(&"tripped")
	if mind.cross() < 0.5 and mind.senses.near_cat(1.5): await pet(s)


# =====================================================================  something is wrong

## A noise from somewhere. What Robin finds there is a scene of its own.
func check(s: MindScene) -> void:
	var p: Vector3 = s.about.pos
	s.look(p)
	s.mood(&"oh")
	await s.wait(0.9)
	s.tell(&"notice")
	await s.say(&"name", false)
	await s.near(Vector3(p.x, 0.0, p.z), 1.2)
	await _look_round(s, p)
	if not s.over: mind.senses.notice(p, 2.0)
	if not s.over: await s.say(&"guilty" if mind.senses.seen and mind.cross() > 0.4 else &"innocent")


## Left, right, and down: where is it?
func _look_round(s: MindScene, p: Vector3) -> void:
	s.look(p)
	await s.wait(1.0)
	for turn: float in [0.9, -0.9]:
		if mind.senses.seen: break
		if not s.over: s.look(human.global_position + (-human.global_basis.z).rotated(Vector3.UP, turn) * 2.0 + Vector3.UP * 0.3)
		await s.wait(0.9)
	if mind.senses.seen: s.look(cat())


## It has happened some time ago, and now Robin sees it. Who was it?
func find(s: MindScene) -> void:
	var f: Dictionary = s.about
	s.look(f.pos)
	s.mood(&"oh")
	s.sound(&"gasp")
	s.tell(&"notice")
	await s.wait(1.0)
	await s.say(SAYS[f.kind] if f.points >= 20 and SAYS.has(f.kind) and randf() < 0.5 else &"found")
	await _look_round(s, f.pos)
	if mind.senses.seen:
		mind.lose(minf(f.points * 0.002, 0.1))
		s.mood(&"angry" if mind.cross() > 0.5 else &"rest")
		await s.wait(0.8)
		await s.say(&"guilty")
		if f.points >= 10: await _tone(s, f.points)
	else: await s.say(&"innocent" if randf() < 0.6 else &"name")


## Robin has seen it happen.
func scold(s: MindScene) -> void:
	var a: Dictionary = s.about
	s.look(cat() if a.saw else a.pos)
	s.mood(&"oh")
	if a.points >= 15: s.sound(&"gasp")
	await s.wait(0.5 if a.points < 20 else 1.0)
	s.tell(&"scold")
	s.mood(&"angry" if mind.cross() > 0.45 else &"rest")
	await s.say(SAYS[a.kind])
	if a.points >= 4: await _tone(s, a.points)


## One answer out of many. A cross Robin carries the cat out, one who loves it laughs.
func _tone(s: MindScene, points: int) -> void:
	if s.over: return
	var x := mind.cross()
	var big := clampf(points / 30.0, 0.0, 1.0)
	var near := mind.senses.seen and mind.senses.near_cat(5.0)
	var what := mind.one_of([[&"no", 1.0 if near else 0.0], [&"shoo", 0.5 + x if near else 0.0], [&"carry_out", maxf(x * 2.4 - 0.9, 0.0) * (0.5 + big) if near else 0.0], [&"laugh", maxf(1.1 - x * 1.8, 0.0)], [&"sigh", 0.7],
		[&"facepalm", 0.3 + big], [&"photo", maxf(mind.love - x, 0.0) * 0.8 if near else 0.0], [&"resign", 0.25 + 0.5 * big]])
	mind.played[what] = int(mind.played.get(what, 0)) + 1
	await call(what, s)


func no(s: MindScene) -> void:
	var c := cat()
	s.tell(&"scold")
	s.look(c)
	if c: await s.face(c.global_position)
	await s.play(&"hips", 1.0)                   # from the front a pointing arm alone looks like a laugh
	await s.play(&"point", 0.0, c.global_position + Vector3.UP * 0.15 if c else null)
	await s.wait(0.4)
	await s.say(&"no")
	await s.wait(0.8)
	if not s.over: human.stop_play()


func shoo(s: MindScene) -> void:
	var c := cat()
	if c == null: return
	s.tell(&"shoo")
	s.look(c)
	s.mood(&"angry" if mind.cross() > 0.5 else &"rest")
	await s.near(c.global_position, 0.95, &"hurry")
	s.say(&"shoo", false)
	for i in 3:
		s.sound(&"clap", human.motion.chest_at())
		await s.play(&"point", 0.0, c.global_position + Vector3.UP * 0.1)
		await s.wait(0.55)
	if not s.over: human.stop_play()
	await s.wait(0.8)


func laugh(s: MindScene) -> void:
	s.tell(&"laugh")
	s.look(cat())
	s.sound(&"laugh")
	await s.play(&"laugh", 3.0)
	mind.gain(0.02)


func sigh(s: MindScene) -> void:
	s.sound(&"sigh")
	await s.play(&"hips", 1.4)
	await s.say(&"sigh")


func facepalm(s: MindScene) -> void:
	await s.play(&"facepalm", 3.2)
	s.sound(&"sigh")
	await s.wait(0.6)


func resign(s: MindScene) -> void:
	s.tell(&"laugh")
	await s.play(&"facepalm", 2.2)
	s.sound(&"giggle")
	await s.say(&"resign")
	await s.play(&"laugh", 2.4)


## The cat walks where food is made. The third time it is lifted down.
func off(s: MindScene) -> void:
	var c := cat()
	_told_off += 1
	s.tell(&"scold")
	s.look(c)
	if human.motion.posture == &"stand": await s.near(c.global_position, 1.0)
	await s.play(&"point", 0.0, c.global_position + Vector3.UP * 0.1)
	await s.say(&"off")
	s.sound(&"clap", human.motion.chest_at())
	await s.until(func() -> bool: return c.global_position.y < 0.5, 2.5)
	if not s.over: human.stop_play()
	if s.over or c.global_position.y < 0.5: return
	mind.lose(0.05)
	if _told_off % 3 != 0 and mind.cross() < 0.5: return
	if await _take(s):
		s.tell(&"put_down")
		await s.order(human.put_cat, 9.0)
		await s.say(&"carry_put")


## Lifts the cat, which may run away.
func _take(s: MindScene) -> bool:
	await s.empty_hands()
	if s.over: return false
	s.tell(&"pick_up")
	s.say(&"carry", false)
	for i in 2:
		if await s.order(human.take_cat, 16.0) and human.hands.cat_on_arm: return true
		if s.over: return false
		await s.wait(0.6)
	return false


## Out of the room, and the door is shut. From a room without a door the cat goes to the bedroom, to think about it.
func carry_out(s: MindScene) -> void:
	s.most = 100.0
	var room := Plan.room_at(human.global_position)
	if not await _take(s):
		if not s.over: await resign(s)
		return
	var own := {&"office": &"hall_office", &"bath": &"hall_bath", &"bedroom": &"entry_bedroom"}
	if own.has(room):
		await s.go(Vector3(0.9, 0.0, -1.7) if room != &"bedroom" else Vector3(1.4, 0.0, 0.0))
		s.tell(&"put_down")
		await s.order(human.put_cat, 9.0)
		await s.say(&"carry_put")
		var d: Door = human.doors.get(own[room])
		await s.go({&"office": Vector3(4.4, 0.0, -2.0), &"bath": Vector3(1.7, 0.0, -3.3), &"bedroom": Vector3(3.6, 0.0, 1.2)}[room])
		await _shut_out(s, d)
	elif mind.cross() > 0.6:
		await s.go(Vector3(3.5, 0.0, 1.5))
		s.tell(&"put_down")
		await s.order(human.put_cat, 9.0)
		await s.say(&"carry_put")
		await s.go(Vector3(1.3, 0.0, 1.2))
		await _shut_out(s, human.doors.get(&"entry_bedroom"))
	else:
		await s.use(&"cat_bed")
		s.tell(&"put_down")
		await s.order(human.put_cat, 9.0)
		await s.say(&"carry_put")


func _shut_out(s: MindScene, d: Door) -> void:
	if s.over or d == null or cat() == null: return
	var same := Plan.room_at(cat().global_position) == Plan.room_at(human.global_position)
	if same: return                              # it was faster
	await s.order(human.shut.bind(d), 14.0)
	if s.over: return
	if d.angle > 0.03: d.close()
	await s.until(func() -> bool: return d.angle < 0.03, 3.0)
	if d.angle > 0.03: return
	d.locked = true
	door = d
	door_time = mind.time
	mind.told[&"shut_out"] = int(mind.told.get(&"shut_out", 0)) + 1
	mind.patience = maxf(mind.patience, 0.45)


## Nobody stays locked away for longer than a minute and a half.
func _watch_door(_dt: float) -> void:
	if door == null: return
	var age := mind.time - door_time
	var c := cat()
	var begs := age > 25.0 and c.global_position.distance_to(door.global_position) < 1.2
	if (age > 70.0 or begs) and not asleep() and mind.cool(&"let_in", 30.0): mind.want(&"let_in", mind.REACT, null)
	if age > 120.0: _unlock(true)


func _unlock(wide: bool) -> void:
	if door == null: return
	door.locked = false
	if wide: door.open_to(75.0)
	door = null


func let_in(s: MindScene) -> void:
	if door == null: return
	var d := door
	var here := Plan.room_at(human.global_position)
	var inside := here == (Plan.OPENINGS[d.title].into as StringName)
	d.locked = false
	var a := d.pose_at(0.0)
	var into := d.pose_at(PI * 0.5).basis.x
	await s.go(a.origin + a.basis.x * d.wide * 0.5 + into * (-1.0 if inside else 1.0))
	if s.over: return
	if d.angle < 0.9: d.open_to(80.0)
	door = null
	s.look(cat())
	await s.say(&"let_in")
	if mind.senses.near_cat(1.6): await pet(s)


# =====================================================================  the signature moment

## The cat pushes a thing slowly to the edge and looks at Robin. Robin freezes, lifts a finger, says the name very slowly, and takes one step. The cat decides.
func stare(s: MindScene) -> void:
	s.most = 60.0
	var p := s.thing() as Prop
	var c := cat()
	if p == null or c == null: return
	var high := p.global_position.y
	var fell := func() -> bool: return not is_instance_valid(p) or p.is_broken or p.global_position.y < high - 0.22
	var calm := func() -> bool: return mind.time - float(_pushed.get(p, -99.0)) > 2.6
	var ends := func() -> bool: return fell.call() or calm.call()
	if human.way or human.trip: human.stop()
	s.look(c)
	s.mood(&"oh")
	s.tell(&"notice")
	await s.until(ends, 0.8)
	if not fell.call():
		await s.play(&"point", 0.0, c.global_position + Vector3.UP * 0.15)
		s.say(&"stare", false)
		await s.until(ends, 2.2)
	if not ends.call() and human.motion.posture == &"stand": await _one_step(s, c)
	var steps := 0
	while not s.over and not ends.call() and steps < 5:
		s.mood(&"angry" if steps % 2 else &"oh")
		s.say(&"stare_more", false)
		await s.until(ends, 2.6)
		if not ends.call() and human.motion.posture == &"stand": await _one_step(s, c)
		steps += 1
	if s.over: return
	if fell.call():
		mind.lose(0.08)
		s.mood(&"oh")
		await s.wait(1.3)                        # nobody says anything. That is the joke
		human.stop_play()
		mind.told[&"beaten"] = int(mind.told.get(&"beaten", 0)) + 1
		await _tone(s, 20)
	elif calm.call():
		human.stop_play()
		mind.told[&"spared"] = int(mind.told.get(&"spared", 0)) + 1
		mind.gain(0.04)
		s.mood(&"happy")
		s.sound(&"sigh")
		await s.wait(0.5)
		await s.say(&"spared")
		if randf() < 0.4 and mind.senses.near_cat(2.5): await pet(s)
	else:                                        # enough: Robin takes it away
		human.stop_play()
		if await s.order(human.pick_up.bind(p), 14.0): await s.order(human.put_back.bind("r" if human.held("r") == p else "l"), 20.0)
		await s.say(&"put_back")


func _one_step(s: MindScene, c: Cat) -> void:
	if s.over: return
	var to := c.global_position - human.global_position
	to.y = 0.0
	if to.length() < 1.0: return
	var at := human.global_position + to.normalized() * 0.42
	if human.map and not human.map.can_stand(at): return
	await s.order(human.walk.bind([at], &"tiptoe"), 3.0)
	if not s.over: human.play(&"point", c.global_position + Vector3.UP * 0.15)


# =====================================================================  the cat in the way, and the night

func in_way(s: MindScene) -> void:
	var c := cat()
	if c == null: return
	s.look(c)
	await s.play(&"hips", 1.2)
	await s.say(&"in_way")
	var from := c.global_position
	if await s.until(func() -> bool: return c.global_position.distance_to(from) > 0.5, 4.0): return
	if mind.love > 0.6 and randf() < 0.4: await pet(s)
	if s.over or c.global_position.distance_to(from) > 0.5: return
	if await _take(s):
		await s.wait(0.5)
		s.tell(&"put_down")
		var at: Variant = mind.place_before(from, 1.0)
		if at != null: await s.order(human.put_cat.bind((at as Transform3D).origin), 12.0)
		if not s.over and human.hands.cat_on_arm: await s.order(human.put_cat, 9.0)


func night(s: MindScene) -> void:
	s.most = 90.0
	var p: Vector3 = s.about.pos
	s.mood(&"sleepy")
	await s.wait(1.0)
	s.sound(&"sigh")
	await s.use(&"bed_edge")
	bed_lamp(s, true)
	await s.say(&"night_up")
	s.mood(&"sleepy")
	await s.near(Vector3(p.x, 0.0, p.z), 1.3, &"tired")
	await _look_round(s, p)
	if mind.senses.seen: await s.say(&"night_up")
	else: await s.say(&"innocent")
	await s.play(&"yawn", 3.4)
	mind.senses.noises = 0


func bed_lamp(s: MindScene, on: bool) -> void:
	if s.over or World.light == null or not World.light.lamps.has(BED_LAMP): return
	if human.bed_lamp != on: s.sound(&"switch", World.light.lamps[BED_LAMP].node.global_position)
	human.bed_lamp = on
	World.light.switch(BED_LAMP, on)


## Too early, but the bowl is empty, and somebody sits on the pillow.
func early(s: MindScene) -> void:
	s.most = 100.0
	s.mood(&"sleepy")
	await s.wait(0.8)
	await s.use(&"bed_edge")
	bed_lamp(s, true)
	await s.say(&"early")
	await s.play(&"yawn", 3.4)
	await s.use(&"bowl", &"tired")
	await s.order(human.crouch.bind(38.0, 0.55), 3.0)
	if s.over: return
	s.tell(&"feed")
	for what: StringName in [&"eat", &"drink"]:
		var b := mind.bowl(what)
		if b: b.fill()
	await s.wait(1.0)
	await s.order(human.crouch.bind(0.0, 0.0), 3.0)
	await s.play(&"yawn", 3.4)

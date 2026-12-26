extends CatBench
## H8, no pictures or sound required. --auto=t_office --only=copy,poses,queue,call,mute,share,hand,tricks,boss,end,cost
## robin needs --mind; save needs --mind or mods including sim. Every part starts a new office life.
## Do not substitute sound, exposure, viewport visibility or elapsed sleeps for the events below.

const KEYS := Vector3(5.01, 0.79, -4.33)
const AWAY := Vector3(-3.4, 0.02, 2.0)
const PARTS := "copy,poses,queue,hang,robin,call,mute,share,hand,tricks,boss,end,save,cost"

var cat: Cat
var bot: CatBot
var c: VideoCall
var cp: Copier
var tricks: Array = []
var copies: Array = []
var buttons: Array = []
var falls: Array = []
var peak := 0
var _budget := 0.0
var _mind_on := false
var _clock_on := false
var _hour := 11.0


func go() -> void:
	cat = World.cat as Cat
	if not expect(cat != null and Office.me != null and Copier.now != null and VideoCall.now != null, "H8 boot supplied cat, office, copier and call"): return
	bot = CatBot.new(self)
	cp = Copier.now
	c = VideoCall.now
	if World.sim: (World.sim as Sim).begin_life()
	_clock_on = World.clock.running
	_hour = World.clock.hour
	World.clock.running = false
	World.clock.hour = 11.0
	var r := Office.robin()
	if r: _mind_on = r.mind.is_physics_processing()
	Bus.trick.connect(func(id: StringName, _words: String, points: int, _at: Vector3) -> void: tricks.append([id, points]))
	cp.copied.connect(func(copy_: CatCopy) -> void: copies.append([copy_, cp._clock]))
	c.pressed.connect(func(button_: StringName) -> void: buttons.append(button_))
	Bus.human_slipped.connect(func(cause: StringName, _things: Array, at: Vector3) -> void: falls.append([cause, at]))
	for part: String in World.arg("only", PARTS).split(","):
		_budget = 0.0
		await clean()
		tricks.clear()
		copies.clear()
		buttons.clear()
		falls.clear()
		peak = 0
		print(" ", part)
		if expect(has_method("_" + part), "known office part: %s" % part): await call(StringName("_" + part))
		_budget = 0.0 # teardown must still yield after a timed-out part
		await clean()
	World.clock.hour = _hour
	World.clock.running = _clock_on
	if r: r.mind.set_physics_process(_mind_on)


## A bounded event wait; reserve ten seconds of each minute for keys and teardown.
func until(test: Callable, limit := 3.0) -> bool:
	var used := 0.0
	while used < limit and _budget < 110.0:
		peak = maxi(peak, live_sheets().size())
		if test.call(): return true
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		used += dt
		_budget += dt
	return test.call()


func live_sheets() -> Array:
	return cp.sheets.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.is_queued_for_deletion())


func count_trick(id: StringName, points: int) -> int:
	return tricks.filter(func(t: Array) -> bool: return t == [id, points]).size()


func quiet() -> void:
	var r := Office.robin()
	if r:
		r.mind._cancel() # fixture teardown, never a substitute for a player action
		r.mind._wants.clear()
		r.mind.set_physics_process(false)
		r.stop()
		r.stop_play()
		r.look(null)
		r.mood(&"rest")


func clean() -> void:
	bot.let_go_all()
	Engine.time_scale = 1.0
	World.set_state(&"playing")
	quiet()
	Office.me.unpack({})
	if cat.mode == Cat.Mode.CARRIED: cat.release()
	cat.teleport(AWAY, 0.0)
	World.cam.yaw = 0.0
	if TypingCat.laptop: TypingCat.laptop._lid.place(1.0)
	var r := Office.robin()
	if r:
		await until(func() -> bool: return not r.fall.holds(), 4.2)
		for i in 2:
			if r.hands.held[i]: r.hands.let_fall(i)
		r.teleport(Vector3(-4.5, 0.02, 3.8), 0.0)
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND and cat.is_on_floor(), 1.0)


func put(at: Vector3, yaw := 0.0) -> bool:
	bot.let_go_all()
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	var frame := Engine.get_physics_frames()
	return await until(func() -> bool: return Engine.get_physics_frames() > frame + 1 and cat.is_on_floor() and cat.mode == Cat.Mode.GROUND and cat.speed < 0.1, 1.2)


func glass() -> void:
	expect(await put(cp.to_global(Vector3(0, 0.24, 0))), "cat settles on copier glass at %s" % cat.global_position)
	expect(cp.has_cat(), "copier detects cat on glass at %s" % cp.to_local(cat.global_position))


func scan() -> bool:
	var n := copies.size()
	var use := cat.get_node(^"Use") as CatUse
	await until(func() -> bool: return is_same(use.best, cp._use), 0.5)          # the cat looks for a thing to do ten times a second. After a jump through the room by the test it still had something from the other place
	await press("use", 0.06)
	var got := await until(func() -> bool: return copies.size() > n, 2.5)
	if not got: print("    no copy: storm %d, at work %.2f, %d wait, on the glass %s, the cat %s, locked %s, holds %s, the key would do: %s" % [cp.storm, cp._t, cp._queue, cp.has_cat(), Cat.Mode.keys()[cat.mode], cat.locked, cat.holding, "%s %s" % [(cat.get_node(^"Use") as CatUse).best.verb, (cat.get_node(^"Use") as CatUse).words()] if is_instance_valid((cat.get_node(^"Use") as CatUse).best) else "nothing"])
	return got


## Place a real front paw, then take a step with the bot. PawPlaces/TypingCat dispatch it.
## Facing across the keys puts both front paws in the same button quarter.
func step_key(local: Vector3, event: Callable) -> bool:
	var stood := await put(AWAY, PI * 0.5)
	var motion := cat.get_node(^"Motion") as CatMotion
	var offset := Vector3.INF
	var still := 0
	for i in 90:                                     # the paws come to rest after the body, by up to 3 cm, and the green key is 2 cm wide
		var o: Vector3 = motion.paws.at[1] - cat.global_position
		still = still + 1 if o.distance_to(offset) < 0.0005 else 0
		offset = o
		if still > 14: break
		await get_tree().physics_frame
	var at := TypingCat.now._keys.to_global(local)
	cat.teleport(at - offset + Vector3.UP * 0.015, PI * 0.5)
	World.cam.yaw = PI * 0.5
	hold("forward", 0.15)
	var got := await until(event, 1.8)
	release("forward")
	if not got: print("    no step on the key %s: paw %s from the key, state %d, the cat %s, %s, on the floor %s, offset %s, away it stood %s, call %s" % [local, (TypingCat.now._keys.to_local(motion.paws.at[1]) - local).snappedf(0.001), motion.paws.state[1], cat.global_position.snappedf(0.01), Cat.Mode.keys()[cat.mode], cat.is_on_floor(), offset.snappedf(0.001), stood, c.on])
	return got


func button(i: int) -> bool:
	await until(func() -> bool: return c.age >= 0.8 and c.age >= float(c._again.get(i, 0.0)), 1.6)
	var n := buttons.size()
	var got := await step_key(Vector3((i + 0.5) * 0.0875 - 0.175, 0.02, 0.025), func() -> bool: return buttons.size() > n)
	return got and buttons[n] == VideoCall.BUTTONS[i]


func join_here() -> void:
	await put(KEYS, 0.0)
	c.join(true) # public call fixture, explicitly exercised separately from paw joining
	expect(c.on, "join(true) starts a call")


func storm_keys() -> bool:
	await glass()
	var at := cp._clock
	for i in 3: await press("use", 0.06)
	var got := await until(func() -> bool: return cp.storm > 0, 3.0)
	expect(cp._clock - at < Copier.AGAIN, "three use presses reach storm in %.3f s (< %.1f)" % [cp._clock - at, Copier.AGAIN])
	return got


func _copy() -> void:
	await glass()
	var started := cp._clock
	expect(await scan(), "one use press emits copied (events %d)" % copies.size())
	expect(cp.made == 1, "one use press produces exactly %d sheet (wanted 1)" % cp.made)
	if not copies.is_empty():
		var elapsed: float = copies[0][1] - started
		expect(elapsed >= Copier.TIME + Copier.OUT - 0.034 and elapsed <= Copier.TIME + Copier.OUT + 0.1, "first sheet takes %.3f s (scan %.2f + output %.2f, -2/+6 tick tolerance)" % [elapsed, Copier.TIME, Copier.OUT])
	var sheets := live_sheets()
	expect(sheets.size() == 1, "live Prop sheet count is %d (wanted 1)" % sheets.size())
	if sheets.size() == 1:
		expect(sheets[0].has_meta(&"slips"), "printed Prop has slips metadata")
		expect(sheets[0].get_meta(&"cat_copy", null) == cp.last, "printed Prop cat_copy is the emitted CatCopy")
	expect(count_trick(&"copy", 25) == 1, "Photocopy 25 emitted %d times" % count_trick(&"copy", 25))
	expect(cp.last != null and cp.poses.has(String(cp.last.pose)), "copier poses records the produced pose: %s" % cp.poses)
	await until(func() -> bool: return cp._t < 0.0 and cp._coming.is_empty() and cp._queue == 0, 1.0)
	expect(cp.made == 1, "copier idle after one press still has made=%d" % cp.made)
	await put(AWAY)
	tricks.clear()
	var n := copies.size()
	cp.press() # required public negative case: nobody on glass
	expect(await until(func() -> bool: return copies.size() > n, 2.5), "empty-glass press still emits a sheet")
	expect(cp.last != null and cp.last.pose == &"nothing", "empty-glass pose is %s (wanted nothing)" % (cp.last.pose if cp.last else &"missing"))
	expect(tricks.is_empty(), "empty-glass press awards %d tricks (wanted 0)" % tricks.size())


func _poses() -> void:
	for pose: StringName in [&"sit", &"loaf", &"lie"]:
		cp.unpack({})
		await glass()
		for i in CatActs.CYCLE.find(pose) + 1: await press("rest", 0.06)
		expect(await until(func() -> bool: return cat.pose == pose, 1.0), "rest key reaches %s; measured pose %s" % [pose, cat.pose])
		expect(await scan(), "%s use press emits a sheet" % pose)
		expect(cp.last != null and cp.last.pose == pose, "copied pose %s is %s" % [cp.last.pose if cp.last else &"missing", pose])
		if cp.last: round_trip(cp.last)
	cp.unpack({})
	await glass()
	await press("flop", 0.06)
	expect(await until(func() -> bool: return cp.made == 1, 3.0), "limp cat automatically prints one sheet without use")
	expect(cp.last != null and cp.last.pose == &"limp", "automatic limp scan pose is %s" % (cp.last.pose if cp.last else &"missing"))
	cp.unpack({})
	await glass()
	await press("use", 0.06)
	expect(await until(func() -> bool: return cp._t >= Copier.TIME * 0.5, 1.0), "scan reaches its halfway point before cat leaves")
	cat.teleport(AWAY)
	expect(await until(func() -> bool: return cp.made == 1, 2.0), "departed cat's scan emits its sheet")
	expect(cp.last != null and cp.last.pose == &"half", "cat leaving mid-scan produces pose %s (wanted half)" % (cp.last.pose if cp.last else &"missing"))
	if cp.last: round_trip(cp.last)


func round_trip(copy_: CatCopy) -> void:
	var packed := copy_.pack()
	var restored := CatCopy.from(packed)
	expect(not packed.is_empty(), "copied %s contains %d captured bone records" % [copy_.pose, packed.size()])
	expect(restored.pack() == packed, "CatCopy.from(pack) preserves all %d packed bone records" % packed.size())
	expect(restored.pose == copy_.pose, "CatCopy round trip pose %s equals original %s" % [restored.pose, copy_.pose])


func _queue() -> void:
	for run_ in 2:
		var made := cp.made
		var normal := copies.size()
		expect(await storm_keys(), "storm %d starts from three real use presses" % run_)
		expect(await until(func() -> bool: return cp.storm == 0 and cp._coming.is_empty(), 9.0), "storm %d exhausts its pending sheets" % run_)
		var wild := cp.made - made - (copies.size() - normal)
		expect(wild == 20, "storm %d ejects %d extra sheets (wanted 20)" % [run_, wild])
		expect(count_trick(&"queue", 60) == run_ + 1, "Paper jam 60 count is %d after storm %d" % [count_trick(&"queue", 60), run_])
	expect(peak <= Copier.MOST, "peak live sheets %d <= MOST %d across two storms" % [peak, Copier.MOST])
	Bus.morning.emit(2)
	expect(await until(func() -> bool: return live_sheets().is_empty(), 1.0), "morning removes all copier sheets; live=%d" % live_sheets().size())
	expect(await storm_keys(), "third storm starts before title interruption")
	var made := cp.made
	World.set_state(&"title")
	expect(cp.storm == 0 and cp._queue == 0 and cp._coming.is_empty() and cp._t < 0.0, "title clears storm, queue, pending output and scan")
	expect(cp._box.position.is_equal_approx(cp._home), "title returns printer to its home position %s" % cp._box.position)
	World.set_state(&"playing")
	var deadline := cp._clock + Copier.TIME + Copier.OUT + Copier.EACH
	await until(func() -> bool: return cp.made != made or cp._clock >= deadline, 1.6)
	expect(cp.made == made, "returning from title creates %d additional sheets (wanted 0)" % (cp.made - made))


## Robin sees the copy, turns it round and carries it to the refrigerator.
func _hang() -> void:
	var r := Office.robin()
	if not expect(r != null, "hang part has HumanMind (--mind)"): return
	quiet()
	cp.unpack({})
	CopyScenes.me.unpack({})
	await glass()
	expect(await scan(), "cat makes the copy Robin will find")
	cat.teleport(AWAY)
	if not live_sheets().is_empty():
		var p: Prop = live_sheets()[0]
		p.global_position = Vector3(4.5, 0.02, -2.9)
		p.linear_velocity = Vector3.ZERO
		p.angular_velocity = Vector3.ZERO
	r.teleport(Vector3(4.5, 0.02, -2.0), 0.0)
	var found_before: int = r.mind.played.get(&"copy_found", 0)
	r.mind.has_day = false                       # it is eleven: they went to the desk at once, and by chance never saw the floor on the way
	r.mind.set_physics_process(true)
	var found := await until(func() -> bool: return int(r.mind.played.get(&"copy_found", 0)) > found_before, 12.0)
	if not found: print("    not found: Robin at %s, looks %.1f, %s, activity %s, scene %s, wants %s, again %.1f, %d sheets %s, nearest %s" % [r.global_position.snappedf(0.1), r.yaw, r.motion.posture, r.mind.activity, r.mind.scene.id if r.mind.scene else &"-", r.mind._wants, CopyScenes.me._again, live_sheets().size(), live_sheets().map(func(p: Prop) -> Vector3: return p.global_position.snappedf(0.1)), CopyScenes._nearest(r, 5.0)])
	r.mind.has_day = true
	expect(found, "Robin's sight naturally starts scene copy_found")
	expect(await until(func() -> bool: return CopyScenes.me.gallery.size() == 1, 60.0), "Robin hangs exactly one copy; gallery=%d" % CopyScenes.me.gallery.size())


func _robin() -> void:
	var r := Office.robin()
	if not expect(r != null, "robin part has HumanMind (--mind)"): return
	r.teleport(Vector3(4.5, 0.02, -2.7), 0.0)
	r.mind.set_physics_process(true)
	var storm_before: int = r.mind.played.get(&"copy_storm", 0)
	expect(await storm_keys(), "three use presses start Robin's paper storm")
	cat.teleport(AWAY)
	expect(await until(func() -> bool: return int(r.mind.played.get(&"copy_storm", 0)) > storm_before, 5.0), "storm naturally starts scene copy_storm")
	# Let that scene finish before presenting a separate, naturally discovered copy.
	expect(await until(func() -> bool: return r.mind.scene == null or r.mind.scene.id != &"copy_storm", 70.0), "Robin finishes the storm scene")          # with a sheet that they take to the refrigerator it takes half a minute
	quiet()
	# A fresh sheet, on Robin's walking route: exercise HumanFall.on_foot, never slip().
	await glass()
	expect(await scan(), "a new real photocopy supplies the slipping hazard")
	cat.teleport(AWAY)
	if not live_sheets().is_empty():
		var p: Prop = live_sheets()[-1]
		p.global_position = Vector3(4.4, 0.01, -2.8)
		p.linear_velocity = Vector3.ZERO
		p.angular_velocity = Vector3.ZERO
		expect(p.has_meta(&"slips"), "walk-route photocopy has slips metadata")
		var more := live_sheets().filter(func(q: Prop) -> bool: return q != p and not q.carried).slice(-2)          # Robin in a hurry takes 70 cm with a step and may well pass over a single sheet
		for i in more.size():
			more[i].global_position = Vector3(4.4, 0.01, -2.5 - 0.6 * i)
			more[i].linear_velocity = Vector3.ZERO
			more[i].angular_velocity = Vector3.ZERO
	r.teleport(Vector3(4.4, 0.02, -2.1), 0.0)
	r.go_to(Vector3(4.4, 0.02, -3.5), &"hurry")
	expect(await until(func() -> bool: return falls.any(func(f: Array) -> bool: return f[0] == &"paper"), 7.0), "Robin walking over photocopy emits human_slipped cause paper: %s" % [falls])


func _call() -> void:
	await join_here()
	for row: Array in [[PI * 0.5, &"cat"], [0.0, &"eye"], [PI, &"behind"]]:
		await put(KEYS if row[1] != &"behind" else Vector3(5.04, 0.79, -4.28), row[0])          # any nearer, and it is the tail that fills the picture
		expect(await until(func() -> bool: return c.view.what == row[1], 2.0), "lens classifies yaw %.2f as %s; measured %s" % [row[0], row[1], c.view.what])
	var seen := c.seen_for
	expect(await until(func() -> bool: return c.seen_for > seen + 0.25, 1.0), "seen_for grows from %.3f to %.3f" % [seen, c.seen_for])
	expect(await until(func() -> bool: return c.counted, 16.0), "visible cat qualifies this call; seen_for=%.3f age=%.3f" % [c.seen_for, c.age])
	expect(c.present == 1, "first qualifying call makes present=%d (wanted 1)" % c.present)
	expect(count_trick(&"call", 50) == 1, "Hostile takeover 50 count=%d (wanted 1)" % count_trick(&"call", 50))
	var nr := c._nr
	var age := c.age
	c.join(true)
	expect(c._nr == nr and c.age == age and c.present == 1, "second Join keeps generation %d, age %.3f and present %d" % [c._nr, c.age, c.present])
	await until(func() -> bool: return c.present != 1 or c.age >= age + 1.0, 1.2)
	expect(c.present == 1, "another second of visible cat keeps present=%d (wanted 1)" % c.present)
	expect(count_trick(&"call", 50) == 1, "continued visible cat keeps call 50 count=%d (wanted 1)" % count_trick(&"call", 50))
	c.leave()
	expect(await step_key(Vector3(0.1538, 0.02, -0.046), func() -> bool: return c.on), "front paw on green key joins through PawPlaces")
	c.leave()
	await put(AWAY)
	c.ring()
	expect(await step_key(Vector3(0, 0.02, 0), func() -> bool: return c.on), "front paw in keyboard middle answers ringing call")
	c.leave()
	await put(AWAY)
	if TypingCat.now.page: TypingCat.now.page.shut()
	var typed := TypingCat.now.typed
	expect(await step_key(Vector3(0, 0.02, 0), func() -> bool: return TypingCat.now.typed > typed), "middle paw without ringing types letters: %d -> %d" % [typed, TypingCat.now.typed])
	expect(not c.on, "middle paw without ringing leaves call off")


func _mute() -> void:
	var r := World.human as Human
	if not expect(r != null, "mute part has a real Human (mods include human)"): return
	await join_here()
	r.teleport(Vector3(4.1, 0.02, -3.1), 0.0)
	expect(await button(0), "real front paw dispatches mute button 0")
	expect(c.muted, "mute button sets muted=true")
	expect(count_trick(&"mute", 30) == 0, "before Robin's line, mute 30 count=%d (wanted 0)" % count_trick(&"mute", 30))
	# human_said is the logical speech event; Voice.say is deliberately inert in BLIND.
	Bus.human_said.emit("the quarterly figures", &"calm", r.mouth.global_position)
	expect(count_trick(&"mute", 30) == 1, "office speech while muted awards mute 30 once: %d" % count_trick(&"mute", 30))
	Bus.human_said.emit("can you hear me", &"calm", r.mouth.global_position)
	expect(count_trick(&"mute", 30) == 1, "second muted line keeps mute 30 count=%d" % count_trick(&"mute", 30))
	expect(await button(0), "a new front-paw step dispatches mute button 0 again")
	expect(not c.muted, "second mute press restores muted=false")


func _share() -> void:
	if not expect(OrderShop.now != null, "share part has OrderShop"): return
	await join_here()
	var used := OrderShop.now.used.duplicate(true)
	var pending := OrderShop.now.coming.map(func(o: Dictionary) -> Variant: return o.what)
	expect(await button(2), "real front paw dispatches share button 2")
	expect(c.sharing > 0.0, "sharing starts with %.3f s remaining" % c.sharing)
	expect(await until(func() -> bool: return c.sharing == 0.0, 8.0), "screen share ends by itself within eight seconds")
	expect(OrderShop.now.used == used, "screen share leaves purchased-goods map unchanged: %s" % OrderShop.now.used)
	expect(OrderShop.now.coming.map(func(o: Dictionary) -> Variant: return o.what) == pending, "screen share leaves pending order kinds unchanged: %s" % [pending])


func _hand() -> void:
	await join_here()
	expect(await button(3), "real front paw dispatches raise-hand button 3")
	expect(c.hand > 0.0, "raise hand has %.3f s remaining before meow" % c.hand)
	await press("meow", 0.06)
	expect(await until(func() -> bool: return c.hand == 0.0, 1.0), "meow key lowers hand to %.3f" % c.hand)
	expect(c._clap > 0.0, "raised-hand meow starts logical applause %.3f" % c._clap)


func _tricks() -> void:
	await join_here()
	Bus.trick.emit(&"office_test", "Test", 25, KEYS)
	expect(c._clap > 0.0, "trick in office starts logical applause %.3f" % c._clap)
	expect(await until(func() -> bool: return c._clap == 0.0, 4.0), "office applause expires")
	Bus.trick.emit(&"outside_test", "Test", 25, AWAY)
	expect(c._clap == 0.0, "trick outside office leaves applause at %.3f" % c._clap)
	Bus.trick.emit(&"office_big", "Test", 60, KEYS)
	expect(await until(func() -> bool: return c._clap > 0.0, 2.0), "large office trick starts delayed applause")
	Bus.human_slipped.emit(&"paper", [], Vector3(4.4, 0, -2.8))
	expect(c._clap == 0.0, "human_slipped in office clears applause to %.3f" % c._clap)
	expect(await until(func() -> bool: return c.moods.all(func(m: int) -> bool: return m == VideoCall.SHOCK), 0.6), "all six moods become SHOCK after office slip: %s" % [c.moods])


func _boss() -> void:
	await put(AWAY)
	c.join(true)
	var nr := c._nr
	while c.on and c.age < 14.5 and _budget < 16.0:
		c.join(true)
		var next_age := minf(14.5, c.age + 0.25)
		await until(func() -> bool: return c.age >= next_age, 0.3)
	expect(c.age >= 14.5 and c._nr == nr, "repeated empty Join preserves generation %d through age %.3f" % [c._nr, c.age])
	expect(c.present == 0, "repeated Join without visible cat leaves present=%d" % c.present)
	expect(not CatBoss.is_boss(), "repeated empty-picture Join does not promote cat")
	c.leave()
	c.present = 2 # seed two prior qualifying calls, then earn the third in real time
	await join_here()
	expect(await until(func() -> bool: return CatBoss.is_boss(), 16.0), "third visible counted call elects cat boss; present=%d" % c.present)
	expect(c.present == 3, "third qualifying call makes present=%d" % c.present)
	expect(await until(func() -> bool: return count_trick(&"promoted", 120) == 1, 4.0), "promotion awards promoted 120 exactly once")
	var tie := CatBoss.me.tie
	expect(is_instance_valid(tie) and tie.get_parent() == Office.skel(), "promotion tie is attached to cat Skeleton3D")
	c.join(true)
	expect(count_trick(&"promoted", 120) == 1, "joining again keeps promoted 120 count at one")
	c.leave()
	await put(AWAY)
	expect(await until(func() -> bool: return is_instance_valid(CatBoss.me.mug), 2.0), "after call, unseen desk receives boss mug")
	expect(is_instance_valid(CatBoss.me.mug) and CatBoss.me.mug.has_meta(&"boss"), "created mug carries boss metadata")
	await join_here()
	expect(await until(func() -> bool: return c.counted, 16.0), "a fourth visible call also qualifies")
	expect(c.present == 4, "four qualifying calls make present=%d" % c.present)
	expect(count_trick(&"promoted", 120) == 1, "fourth qualifying call keeps promoted 120 count=%d (wanted 1)" % count_trick(&"promoted", 120))


func _end() -> void:
	for why: String in ["lid", "lonely", "title", "bath_day"]:
		await put(KEYS)
		c.join(true)
		expect(await until(func() -> bool: return cat.has_meta(&"taste"), 1.0), "%s setup gives cat call taste metadata" % why)
		# Queue the real delayed applause path just before ending this generation.
		Bus.trick.emit(&"old_call", "Test", 60, KEYS)
		match why:
			"lid": TypingCat.laptop._lid.close()
			"lonely": cat.teleport(AWAY)
			"title": World.set_state(&"title")
			"bath_day": Bus.spells_end.emit(&"bath_day")
		expect(await until(func() -> bool: return not c.on, VideoCall.LONELY + 4.0 if why == "lonely" else 3.0), "%s ends call; on=%s last_end=%s" % [why, c.on, c.last_end])
		expect(not cat.has_meta(&"taste"), "%s leave removes cat taste metadata" % why)
		if why == "lid": expect(TypingCat.laptop._lid.amount == 0.0, "laptop lid really shut; amount=%.3f" % TypingCat.laptop._lid.amount)
		World.set_state(&"playing")
		if TypingCat.laptop: TypingCat.laptop._lid.place(1.0)
		cat.teleport(AWAY)
		var nr := c._nr
		c.join(true) # immediate rejoin; do not drain old timers before creating the new call
		expect(c.on and c._nr == nr + 1, "%s immediately starts new call generation %d" % [why, c._nr])
		var leaked := [false]
		var start := c.age
		await until(func() -> bool:
			leaked[0] = leaked[0] or c._clap > 0.0 or c.hand != 0.0 or not c.moods.all(func(m: int) -> bool: return m == VideoCall.BORED)
			return c.age > start + 4.5, 5.0)
		expect(not leaked[0], "%s old timers do not change new-call clap, hand or BORED moods" % why)
		c.leave()


func _save() -> void:
	if not expect(World.sim != null, "office save part has Sim (--mind or mods with sim)"): return
	expect((World.sim as Sim).keepers.get("office") == Office.me, "Sim registers Office as office keeper")
	await glass()
	await press("rest", 0.06)
	expect(await scan(), "save fixture earns an actual copier pose")
	if cp.last: CopyScenes.me.hang(cp.last) # seed decoration; robin part proves human hanging
	c.present = 2
	await join_here()
	expect(await until(func() -> bool: return count_trick(&"promoted", 120) == 1, 20.0), "save fixture earns boss and tie in third counted call")
	c.leave()
	await put(AWAY)
	expect(await until(func() -> bool: return is_instance_valid(CatBoss.me.mug), 2.0), "save fixture has boss mug")
	var saved := Office.me.pack().duplicate(true)
	Office.me.unpack({})
	Office.me.unpack(saved)
	expect(c.present == 3, "office unpack restores present=%d" % c.present)
	expect(CatBoss.is_boss(), "office unpack restores boss=true")
	expect(CopyScenes.me.gallery.size() == 1, "office unpack restores gallery count=%d" % CopyScenes.me.gallery.size())
	expect(cp.pack() == saved.get("copier", {}), "office unpack restores copier count and pose set: %s" % cp.pack())
	expect(Office.me.pack() == saved, "full Office pack/unpack data equals original saved dictionary")
	expect(is_instance_valid(CatBoss.me.tie), "loaded boss has a tie")
	await until(func() -> bool: return is_instance_valid(CatBoss.me.mug), 1.0)
	var old_tie := CatBoss.me.tie
	var old_mug := CatBoss.me.mug
	var old_art: Array = CopyScenes.me.gallery.map(func(g: Array) -> Node: return g[1])
	Office.me.unpack({})
	expect(c.present == 0, "new office life resets present=%d" % c.present)
	expect(not CatBoss.is_boss(), "new office life resets boss=false")
	expect(CatBoss.me.tie == null, "new office life has no tie reference")
	expect(CatBoss.me.mug == null, "new office life has no boss mug reference")
	expect(CopyScenes.me.gallery.is_empty(), "new office life has empty gallery")
	expect(cp.poses.is_empty(), "new office life has no copier poses")
	expect(await until(func() -> bool: return not is_instance_valid(old_tie) and not is_instance_valid(old_mug), 1.0), "new life frees old tie and mug nodes")
	expect(old_art.all(func(n: Variant) -> bool: return not is_instance_valid(n)), "new life frees all former gallery nodes")
	# Promotion's ended callback must not furnish a subsequent, unpromoted life.
	c.join(false)
	c.leave()
	await until(func() -> bool: return is_instance_valid(CatBoss.me.mug) or not CatBoss.me.is_physics_processing(), 1.5)
	expect(CatBoss.me.mug == null, "ending an unpromoted new-life call does not resurrect the boss mug")


func physics_cost() -> float:
	var all: Array[int] = []
	var nodes: Array[Node] = [cp, CopyScenes.me, CatBoss.me, TypingCat.now]
	# TypingCat owns VideoCall.tick; measuring it separately would count the call twice.
	for batch in 12:
		await get_tree().physics_frame
		var t0 := Time.get_ticks_usec()
		for i in 20:
			for node: Node in nodes:
				if node and node.is_physics_processing(): node.call(&"_physics_process", 1.0 / 60.0)
		all.append(Time.get_ticks_usec() - t0)
	all.sort()                                   # the middle one: other programs on this computer push single ones up
	return all[all.size() / 2] / 20000.0


func _cost() -> void:
	await put(AWAY)
	var idle := await physics_cost()
	expect(idle < 0.05, "office idle physics callback sum averages %.4f ms (< 0.05, 240 samples)" % idle)
	await join_here()
	var active := await physics_cost()
	expect(active < 0.4, "office in-call physics callback sum averages %.4f ms (< 0.4, 240 samples)" % active)

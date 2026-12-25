class_name VisitorNight
extends Node
## The night of the man in the chimney, from the first bell to the last. He is stuck, the cat pulls him out, he works on tiptoe, and he must not wake Robin.
## --evening: also in a test he comes when the clock says so.
## When: on 24, 25 and 26 December (the real date) in the first night of play, once for each evening. Else in the third night of a life and in every tenth one after it. --visitor: at once.
##   VisitorNight.now.stage   &"" nobody is here, sky, stuck, out, shh, work, chase, hide, away, cork
##   begin()   go_away(why)   is_on()   bang(how, at)   pull_out(at_once)   he: Visitor, null when nobody is here
##   noise: how loud it was lately, 1.0 wakes Robin
## Everything he does is a function that waits for its own steps (step, till, order). A step returns false as soon as the night was broken off or something more important has come, and then the function ends.

signal beat

const FROM := 21.5
const GLOW := 0.55
const EMBERS := 0.13             ## of the fire that he has put out: a little light for his boots
const MOST := 290.0              ## seconds from his first boot to his last crawl
const LAST := 365.0              ## whatever happens: then he is gone
const PATIENCE := 180.0          ## he hangs there. Then he falls out by himself
const PULLS := 3
const TREATS := 5
const LOUD := 0.26               ## a noise that counts
const BIG := 0.68                ## one of these is enough
const MEMORY := 20.0             ## seconds until a bang is forgotten
const WHO := &"visitor"
const NIGHT := Color(0.52, 0.57, 0.80)          ## the eye does not get used to it: the house sleeps
const ROOF_LAMP := &"ceiling_hall"
const NAMES := ["Shh!", "SHH!", "Shhhhh!", "He is begging you"]

static var now: VisitorNight

var stage: StringName = &""
var he: Visitor
var t := 0.0                     ## seconds in this stage
var age := 0.0                   ## seconds since his boots came down
var noise := 0.0
var pulls := 0
var shushed := 0                 ## how often he had to say it
var treats := 0
var alarm := false               ## Robin wakes up
var searching := false           ## Robin is on the way, or stands there
var hidden: StringName = &""     ## where he hides: lamp parcel curtain
var gave: Array[Prop] = []       ## the presents
var todo: Array[StringName] = []
var night := -1                  ## the game day of the last visit
var date := ""                   ## the real day of the last visit in December
var visits := 0
var boot_at: Variant = null      ## Transform3D of the boot that he lost
var morning_due := false
var tells := false               ## the diary of this evening knows about him

var fire: LivingFire
var soot: Soot
var jokes: VisitorJokes
var sack: Node3D
var _on_back := false
var _run := 0
var _look := 0.0
var _boots: Array[Node3D] = []
var _glow: OmniLight3D
var _dress: Node3D               ## what he hides under
var _rng := RandomNumberGenerator.new()
var _bells := -1
var _catch: Dictionary = {}
var _bangs: Array[Vector2] = []  ## [time, how much]
var _time := 0.0
var _pocket := 0.0
var _whispers := 0.0
var _seen_cat := 0.0
var _music := 0.0
var _note := 0
var _pushed := false
var _sofa_way := 0


static func steps() -> Array:
	return [{"at": 752, "name": "Somebody checks his list", "run": func() -> void:
		if World.cat == null or World.props == null or World.house == null: return
		var f := World.house.find_child("Fireplace", true, false) as LivingFire
		if f == null: return
		VisitorBody.meshes()
		HumanMind.add_scene(&"visitor_night", VisitorRobin.night)
		HumanMind.add_scene(&"visitor_morning", VisitorRobin.morning)
		CatBite.finders.append(find)
		var n := VisitorNight.new()
		n.fire = f
		World.stage.add_child(n)},
		{"at": 797, "name": "Polishing two boots", "run": func() -> void: if now: await now.warm_up()}]


func _init() -> void:
	name = "VisitorNight"
	now = self


func _ready() -> void:
	process_physics_priority = 26
	soot = Soot.new()
	World.stage.add_child(soot)
	jokes = VisitorJokes.new(self)
	if World.sim: (World.sim as Sim).keepers["visitor"] = self
	Bus.noise.connect(_on_noise)
	Bus.cat_meowed.connect(_on_meow)
	Bus.spells_end.connect(_on_end)
	Bus.morning.connect(_on_morning)


func _exit_tree() -> void:
	if now == self: now = null
	_run += 1
	beat.emit()


## Everything of him is drawn once behind the loading screen.
func warm_up() -> void:
	if World.cam == null: return
	var b := VisitorBody.new()
	World.stage.add_child(b)
	b.global_transform = World.cam.global_transform * Transform3D(Basis(), Vector3(0.0, -1.2, -2.6))
	var c := Soot.puff(World.cam.global_transform * Vector3(0, 0, -1.5), 0.2)
	soot.dirty = 1
	soot.step(World.cam.global_transform * Vector3(0, -0.4, -1.5), 0.0)
	var s := VisitorThings.sack()
	World.stage.add_child(s)
	s.global_position = World.cam.global_transform * Vector3(0.4, -0.3, -2.0)
	for i in 3: await get_tree().process_frame
	c.queue_free()
	Soot.no_clouds()
	b.queue_free()
	s.queue_free()
	soot.dirty = 0
	soot.clean_floor()


func is_on() -> bool: return stage != &""


# =====================================================================  when

func _clock_night() -> int: return (World.clock.day - (1 if World.clock.hour < 12.0 else 0)) if World.clock else 0


static func _today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%d-%d-%d" % [d.year, d.month, d.day] if int(d.month) == 12 and int(d.day) in [24, 25, 26] else ""


## Is this a night on which he comes, and has he not been here yet?
func due() -> bool:
	if World.clock == null: return false
	var n := _clock_night()
	if n == night: return false
	var d := _today()
	if d != "": return date != d
	return n == 3 or n > 3 and (n - 3) % 10 == 0


## From nine o'clock on Robin puts out milk and a biscuit and goes to bed. In a test nobody comes who was not asked.
func _watch_clock() -> void:
	if World.state != &"playing" or World.is_test and not World.args.has("visitor") and not World.args.has("evening") or not due(): return
	var h: float = World.clock.hour
	if h > 3.0 and h < 6.0 and h < FROM and night != _clock_night() and not World.args.has("visitor"):          # he did not come after all (a power cut, a council): the evening gets its page without him
		if (World.sim as Sim) and (World.sim as Sim)._told_day != _clock_night(): _write_diary(_clock_night())
		return
	if h < 21.0 and h > 4.0 and not World.args.has("visitor"): return
	if World.clock.speed > 2.5: _wake_cat()          # asleep the whole night would be over in twenty seconds
	var r := World.human as Human
	if r and r.mind:
		if r.mind.scene == null or r.mind.scene.id != &"visitor_night": r.mind.want(&"visitor_night", HumanMind.PRATFALL, null, 6.0)
		if not r.motion.face.asleep and Plan.room_at(r.global_position) != &"bedroom" and h >= 6.0 and h < 23.2: return
	if (h >= FROM or h < 3.0 or World.args.has("visitor")) and _sim_free(): begin()


## Is Robin in the scene that belongs to this night?
func _robin_plays() -> bool:
	var r := World.human as Human
	return r != null and r.mind != null and r.mind.scene != null and r.mind.scene.id == &"visitor_night"


func _sim_free() -> bool:
	if Council.now and Council.now.is_on(): return false
	var c := World.cat as Cat
	return c.mode != Cat.Mode.CARRIED and not (World.sim and (World.sim as Sim).director.is_on(&"power_cut"))


# =====================================================================  the steps of a function

## Waits. False: end now.
func step(seconds: float, r: int) -> bool:
	var end := _time + seconds
	while _time < end:
		await beat
		if not _may(r): return false
	return _may(r)


func till(test: Callable, longest: float, r: int) -> bool:
	var end := _time + longest
	while _may(r):
		if test.call(): return true
		if _time > end: return false
		await beat
	return false


## Gives him an order and waits until it is done. False: broken off, or it could not be done (then _may is still true).
func order(give: Callable, r: int, longest := 25.0) -> bool:
	if not _may(r): return false
	var lost := [false]
	var on_lost := func(_o: StringName) -> void: lost[0] = true
	he.lost.connect(on_lost)
	give.call()
	await beat
	var body := he
	var ok: bool = await till(func() -> bool: return lost[0] or not he.busy(), longest, r)
	if is_instance_valid(body): body.lost.disconnect(on_lost)
	return ok and not lost[0]


func _may(r: int) -> bool: return r == _run and is_instance_valid(he) and not (stage == &"work" and (alarm or _cap_gone()))


## Hands that hold nothing hang down again. A hand that still reaches for something low keeps him bent.
func free_hands() -> void:
	for i in 2: if he.hands.held[i] == null and not (i == 1 and _on_back): he.let_go("l" if i == 0 else "r")


func _go(to: StringName) -> void:
	stage = to
	t = 0.0
	if World.is_test and World.args.has("trace"): print("      stage %s at %.1f s" % [to, age])


func _physics_process(dt: float) -> void:
	_time += dt
	if jokes: jokes.idle()
	if stage == &"":
		_look -= dt
		if _look > 0.0: return
		_look = 0.5
		_watch_clock()
		return
	t += dt
	if Engine.get_physics_frames() % 50 == 0:
		_small_lamps()
		if Council.now and Council.now.is_on() or World.sim and (World.sim as Sim).director.is_on(&"power_cut"):
			go_away(&"others")
			return
	if stage != &"sky": age += dt
	if age > LAST:
		go_away(&"late")
		return
	while not _bangs.is_empty() and _time - _bangs[0].x > MEMORY: _bangs.pop_front()
	noise = 0.0
	for b in _bangs: noise += b.y
	_pocket -= dt
	_whispers -= dt
	if is_instance_valid(he):
		_follow_boots()
		_follow_sack()
		if stage in [&"work", &"shh"]: _catch_things(dt)
		_make_way()
	_eye(dt)
	_sing(dt)
	jokes.tick(dt)
	beat.emit()


## Somebody who sits still and does not touch the mouse wants to watch. The camera turns slowly to where it happens, and any touch ends that.
func _eye(dt: float) -> void:
	var c := World.cat as Cat
	var eye := c.camera
	if eye == null or eye._quiet < 2.0 or c.speed > 0.1 or c.mode != Cat.Mode.GROUND or not is_instance_valid(he): return
	var to := he.global_position if stage in [&"shh", &"work", &"away", &"hide", &"chase"] else _flue(0.0)
	var way := to - c.global_position
	if stage == &"out" or Vector2(way.x, way.z).length() < 0.6 or Vector2(way.x, way.z).length() > 9.0: return
	var off := wrapf(atan2(-way.x, -way.z) - eye.yaw, -PI, PI)
	if eye.pitch > 0.22: eye.pitch = lerpf(eye.pitch, 0.16, 1.0 - exp(-1.1 * dt * smoothstep(2.0, 3.0, eye._quiet)))          # he is tall: from above one sees only his boots
	if stage in [&"stuck", &"cork"]:             # beside the cat and not behind it: it would sit before the only thing that there is to see
		off -= 0.34 * (signf(off) if off != 0.0 else 1.0)
		eye.yaw += clampf(off * 0.9, -0.6, 0.6) * dt * smoothstep(2.0, 3.0, eye._quiet)
	elif absf(off) > 0.35: eye.yaw += clampf((off - signf(off) * 0.30) * 0.9, -0.8, 0.8) * dt * smoothstep(2.0, 3.0, eye._quiet)


# =====================================================================  he comes

## from = &"work": he is already out of the chimney and at work (tests).
func begin(from := &"sky") -> void:
	if is_on(): return
	_run += 1
	night = _clock_night()
	date = _today() if _today() != "" else date
	visits += 1
	pulls = 0
	shushed = 0
	treats = 0
	age = 0.0
	alarm = false
	searching = false
	_pushed = false
	_bangs.clear()
	gave.clear()
	var robin := World.human as Human
	if robin and robin.mind and not _robin_plays(): robin.mind.want(&"visitor_night", HumanMind.PRATFALL, null, 30.0)
	todo = [&"sack", &"present_0", &"present_1", &"snack", &"present_2", &"list", &"gift"]
	jokes.begin()
	_go(&"sky")
	if from == &"work": _at_work(_run)
	else: _night(_run)


func _at_work(r: int) -> void:
	fire.automatic = false
	fire.strength = EMBERS
	_night_light(true)
	_he_in_chimney()
	he.motion.posture = &"stand"
	he.motion._fresh = true
	he.my().up_there = 0.0
	he.visible = true
	he.teleport(_hearth(0.0, 1.4), he.yaw)
	he.solid_on(true)
	_sack_lands()
	_working(r)


func _night(r: int) -> void:
	await _sky(r)
	if r != _run: return
	_go(&"stuck")
	await _stuck(r)
	if r != _run: return
	_go(&"out")
	await _out(r)
	if r != _run: return
	_go(&"shh")
	await _meet(r)
	if r == _run: _working(r)


func _working(r: int) -> void:
	while r == _run and age < MOST:
		if alarm:
			_go(&"hide")
			await _hide(r)
			alarm = false
			continue
		_go(&"work")
		if _cap_gone():
			await jokes.chase(r)
			continue
		if jokes.wants_dot():
			await jokes.dot(r)
			continue
		if todo.is_empty(): break
		free_hands()
		var job: StringName = todo[0]
		var n := String(job)
		var done := false
		if n.begins_with("present"): done = await _present(r, int(n.get_slice("_", 1)))
		else: done = await call(&"_do_" + n, r)
		if r != _run: return
		if done or not (alarm or _cap_gone()): todo.pop_front()          # what could not be done is left out
	if r != _run: return
	_go(&"away")
	await _away(r)
	if r != _run: return
	_all_presents()                              # somebody kept him from his work. He has done it all the same
	_go(&"cork")
	await _cork(r)
	if r != _run: return
	_finish()
	_write_diary()


## Bells far away, nearer, a bump, and four pairs of hooves over the ceiling.
func _sky(r: int) -> void:
	fire.automatic = false
	_night_light(true)
	var from := fire.strength
	var cat := World.cat as Cat
	var roof := Vector3(-3.6, 3.6, 2.6)
	var ring := func(k: float) -> void: Sfx.play(&"sleigh_bells", roof + Vector3(14.0, 7.0, -12.0) * (1.0 - k), lerpf(-12.0, 5.0, k), 1.0)
	_he_in_chimney()
	for i in 4:
		ring.call(i / 3.0)
		if i == 1 and cat.acts.rest != &"": _wake_cat()
		fire.strength = maxf(from * (1.0 - (i + 1) / 4.0), EMBERS)
		if not await step(1.55, r): return
	Sfx.play(&"roof_bump", roof, 3.0)
	if cat.camera: cat.camera.kick(0.10)
	_wake_cat()
	_dust(Vector3(-3.1, 2.55, 2.0), 1.0)
	cat.attention = roof + Vector3.DOWN
	if not await step(1.1, r): return
	for i in 15:                                 # from the tree to the chimney
		var k := i / 14.0
		var at := Vector3(lerpf(-1.0, -6.0, k), 2.9, lerpf(1.6, 3.0, k) + (0.35 if i % 2 == 0 else -0.35))
		Sfx.play(&"hoof_roof", at, 4.0, _rng.randf_range(0.9, 1.1))
		if i % 3 == 0: _dust(at * Vector3(1, 0, 1) + Vector3.UP * 2.6, 0.35)
		cat.attention = at
		if not await step(0.20 + 0.10 * float(i % 4 == 3), r): return
	cat.attention = null
	if not await step(0.7, r): return
	Sfx.play(&"leather_creak", _flue(1.6), 4.0)
	Sfx.play(&"soot_trickle", _flue(0.6), 6.0)
	if not await step(1.0, r): return
	Sfx.play(&"soot_trickle", _flue(0.6), 8.0)
	_grit(26)
	if not await step(0.8, r): return
	Sfx.play(&"soot_puff", _flue(0.5), 4.0)
	Soot.puff(_flue(0.45), 0.55, -_out_way() * -0.7)
	Bus.moment.emit(0.6, _flue(0.4))


## Everybody sleeps: the lamps are out, only a small one beside the armchair and the candles of the tree burn, and the snow outside is bright.
func _night_light(on: bool) -> void:
	var l := World.light as HouseLight
	if l == null: return
	Secrets.dark(WHO, on)
	if on:
		_small_lamps()
	if not on: l.mood(WHO, Color.WHITE, 0.0, 0.0)


## The clock puts them out at eleven, but tonight they stay.
func _small_lamps() -> void:
	var l := World.light as HouseLight
	if l and not l.has_mood(WHO): l.mood(WHO, NIGHT, 0.62, 0.0)          # the end of a charm or a page takes it away with all the others
	if l and not (World.sim and (World.sim as Sim).director.is_on(&"power_cut")):
		for id: Array in [[&"fir", 1.0], [&"table_lamp", 0.5], [&"floor_lamp", 0.20], [ROOF_LAMP, 0.06]]: if l.lamps.has(id[0]) and not l.is_on(id[0]): l.switch(id[0], true, id[1])


## A cat that sleeps hears bells before everybody else.
func _wake_cat() -> void:
	var c := World.cat as Cat
	if c.acts.rest == &"" and c.pose != &"sleep": return
	c.acts.stop()
	c.look(WHO, {"pupil": 1.0})
	get_tree().create_timer(2.0, false).timeout.connect(func() -> void: if is_instance_valid(c): c.look(WHO, {}))


func _he_in_chimney() -> void:
	if is_instance_valid(he): return
	he = Visitor.new()
	World.stage.add_child(he)
	var r := World.human as Human
	if r and r.map: he.map = r.map
	else: he.learn_house()
	he.put_in_chimney(_flue_place())
	he.my().up_there = 1.1
	he.visible = false
	he.look_of().soot = 0.35
	he.look_of().cap_tilt = 1.0
	he.stepped.connect(func(_i: int, at: Vector3) -> void: soot.step(at, he.yaw))
	MoverLamps.add(he.body, World.SEE_HUMAN, 0.9)
	_boots.clear()
	_glow = OmniLight3D.new()                    # black boots in a black hole: the embers below them have to show what kicks there
	_glow.light_color = Color(1.0, 0.66, 0.40)
	_glow.omni_range = 1.15
	_glow.shadow_enabled = false
	_glow.light_energy = 0.0
	World.stage.add_child(_glow)
	_glow.global_position = _hearth(0.10, 0.62, 0.20)
	for i in 2:
		var n := Node3D.new()
		n.name = "Boot%d" % i
		n.set_meta("surf", &"skin")
		World.stage.add_child(n)
		_boots.append(n)


func _flue_place() -> Transform3D: return fire.global_transform * Kit.put(0, 0.0, -0.245)
func _flue(high: float) -> Vector3: return fire.global_transform * Vector3(0, high, -0.245)
func _out_way() -> Vector3: return -fire.global_basis.z.normalized()
func _hearth(side := 0.0, ahead := 1.0, high := 0.0) -> Vector3: return fire.global_transform * Vector3(side, high, -ahead)


# =====================================================================  stuck

func _stuck(r: int) -> void:
	he.visible = true
	_only_legs(true)
	var m := he.my()
	var tw := he.create_tween()
	tw.tween_property(m, ^"up_there", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await step(0.55, r): return
	m.jerk()
	Sfx.play(&"boot_tug", _flue(0.9), 4.0, 0.8)
	Sfx.play(&"soot_puff", _flue(0.5), 2.0)
	Soot.puff(_flue(0.35), 0.5, _out_way() * 0.6)
	_grit(40)
	if World.cam and (World.cat as Cat).global_position.distance_to(_flue(0.0)) < 7.0: Bus.moment.emit(0.8, _flue(0.4))
	if not await step(0.8, r): return
	_mumble("Hm?")
	if not await step(0.9, r): return
	m.kick(0)
	_kick_sounds(r, 1.5)
	if not await step(1.4, r): return
	_mumble("Hmmm!")
	var next := 5.0
	while r == _run and pulls < PULLS and t < PATIENCE:
		if not await step(0.1, r): return
		next -= 0.1
		if next > 0.0: continue
		next = 6.0
		var how: int = [0, 2, 1, 0][_note % 4]
		_note += 1
		m.kick(how)
		_kick_sounds(r, 1.5 if how == 0 else 0.7)
		if how == 2: Sfx.play(&"leather_creak", _flue(0.4), 6.0)
		if how != 2: _mumble(["Hm. Hm!", "Hmmm...", "Hm?!", "Ho... hmpf."].pick_random())


func _mumble(words: String) -> void:
	if is_instance_valid(he): Voice.say(words, &"worried", _flue(1.0), -1.0, {"size": 0.74, "base": 82.0, "room": 0.9, "throat": {"vib": 0.0}})


func _kick_sounds(r: int, long: float) -> void:
	var end := _time + long
	while _time < end:
		await beat
		if r != _run: return
		if randf() < 0.13:
			Sfx.play(&"boot_kick", _flue(0.45), -3.0, _rng.randf_range(0.85, 1.15))
			if randf() < 0.4: _grit(7)


func _grit(many: int) -> void:
	Grains.toss(&"soil", _flue(0.62), Vector3.DOWN * 0.4 + _out_way() * 0.25, many, 0.35, Color(0.10, 0.10, 0.10))


func _dust(at: Vector3, how: float) -> void:
	Grains.toss(&"sugar", at, Vector3.DOWN * 0.2, int(60 * how), 0.35, Color(0.75, 0.73, 0.70))


## In the chimney only boots and trousers can be seen: the bricks hide the rest, and where the chimney is too narrow for him, a trick does.
func _only_legs(on: bool) -> void:
	var b := he.look_of()
	for m: MeshInstance3D in [b.skin, b.eyes, b.hair, b.fuzz, b.extras, b.glass]: m.visible = not on
	b.cap_node.visible = not on and b.capped
	b.shade.visible = not on
	b._give(b.clothes, {"hidden_above": LivingFire.OPEN.y + 0.03 if on else 99.0})


## The places of the toes, for the teeth.
func _follow_boots() -> void:
	if _boots.is_empty() or not stage in [&"sky", &"stuck", &"cork"]: return
	var m := he.my()
	for i in 2:
		_boots[i].global_transform = m._x * Transform3D(Basis(m.rig.foot[i]), m.rig.ankle[i]) * Transform3D(Basis(), Vector3(0.0, -0.045, -0.15))


# ---- the teeth

static func find(bite: CatBite, nose: Vector3, reach: float) -> Array:
	var n := now
	if n and n.stage in [&"work", &"shh"]: return n.jokes.find(bite, nose, reach)
	if n == null or not n.stage in [&"stuck", &"cork"] or n._boots.is_empty() or not is_instance_valid(n.he): return []
	var out := []
	for i in 2:
		var b := n._boots[i]
		var d := minf(b.global_position.distance_to(nose), (b.global_transform * Vector3(0, 0.03, 0.14)).distance_to(nose))
		if d > reach + 0.16 + 0.03 * clampf(bite.cat.velocity.length(), 0.0, 6.0): continue
		var g := BootGrip.new()
		g.body = b
		out.append([g, clampf(d - 0.16, 0.0, reach - 0.02) * 0.5])
	return out


class BootGrip extends CatGrips.Grip:
	var _wait := 0.0
	func begin(b: CatBite) -> void:
		super(b)
		_wait = 0.0
		if VisitorNight.now: VisitorNight.now.tug.call_deferred(b.cat.velocity.length() > 2.3)
	func tick(dt: float) -> void:
		super(dt)
		_wait += dt
		var c := bite.cat
		var back := c.wish.length() > 0.3 and c.wish.dot(VisitorNight.now._out_way()) > -0.2 if VisitorNight.now else false
		if _wait > 0.75 and (back or bite.strain > 0.55):
			_wait = 0.0
			VisitorNight.now.tug(false)
	func give(_n: Vector3) -> float: return 0.002
	func is_heavy() -> bool: return true
	func minds_walls() -> bool: return false
	func far() -> float: return 0.75
	func words() -> String: return "Boot"
	func surf() -> StringName: return &"fabric"


## One pull at a boot. In the last act a pull brings him down again, and that is not what he wanted.
func tug(hard: bool) -> void:
	if not is_instance_valid(he): return
	if stage == &"cork":
		he.my().jerk()
		Sfx.play(&"boot_tug", _flue(0.8), 4.0, 0.85)
		_mumble("Hm! No. UP.")
		return
	if stage != &"stuck" or t < 1.4: return
	pulls += PULLS if hard else 1
	var m := he.my()
	m.deep = pulls * 0.45
	m.jerk()
	m.kick(1)
	Sfx.play(&"boot_tug", _flue(0.8), 7.0, 1.0 + pulls * 0.07)
	Sfx.play(&"soot_trickle", _flue(0.6), 6.0)
	Soot.puff(_flue(0.42), 0.40 + 0.12 * pulls, _out_way() * 0.9)
	_grit(30)
	soot.cat = minf(soot.cat + 0.28, 0.8)
	var c := World.cat as Cat
	if c.camera: c.camera.kick(0.07)
	World.noise(_flue(0.5), 0.2, &"boot", he)
	if pulls < PULLS: _mumble(["Hm! HMMM!", "Ho... ho... HNNG!"][clampi(pulls - 1, 0, 1)])


## Other ways to get him out: a paw in the zoomies, a cat of forty kilograms, a meow like thunder.
func _hits() -> void:
	var c := World.cat as Cat
	var near := c.global_position.distance_to(_flue(0.0)) < 1.0
	if near and c.gesture == &"swat" and _seen_cat <= 0.0:
		_seen_cat = 0.5
		tug(c.zooming or c.heaviness() > 4.0)


# =====================================================================  he falls out

func _out(r: int) -> void:
	var c := World.cat as Cat
	var m := he.my()
	Bus.moment.emit(1.0, _hearth(0, 0.8, 0.4))
	Sfx.play(&"cork_plop", _flue(0.6), 4.0, 0.8)
	Sfx.play(&"soot_puff", _flue(0.4), 10.0, 0.8)
	Soot.puff(_flue(0.40), 1.15, _out_way() * 2.4, 4.2)
	Soot.puff(_hearth(0, 0.7, 0.35), 0.9, _out_way() * 1.2, 3.8)
	_grit(120)
	World.noise(_flue(0.3), 0.24, &"boot", he)
	if c.camera: c.camera.kick(0.22)
	var near := c.global_position.distance_to(_hearth(0, 0.9)) < 1.9
	if near:
		soot.cat = 1.0
		c.bite.let_go(&"gone")
		var away := (c.global_position - _flue(0.0)) * Vector3(1, 0, 1)
		if c.mode in [Cat.Mode.GROUND, Cat.Mode.FALL, Cat.Mode.LEAP, Cat.Mode.FLOP]: c.launch(away.normalized() * 2.5 + Vector3.UP * 2.6, &"boots")
		Toys.trick(&"boots", "Chimney service", 60, _hearth(0, 0.8, 0.6))
	for p in Props.near(_hearth(0, 1.0), 2.3):
		if p.carried or p.freeze and not p.rests() or p.mass > 3.0: continue
		p.touch(&"")
		p.apply_central_impulse(Vector3.UP * p.mass * (_rng.randf_range(1.0, 1.7) if p.global_position.y < 0.9 else 0.55))          # what stands on the mantelpiece only hops
	m.jerk()
	if not await step(0.10, r): return
	he.climb_out(_hearth(0.0, 0.52, LivingFire.HEARTH), he.yaw)
	m.seat()
	_only_legs(false)
	he.look_of().soot = 0.62
	he.create_tween().tween_property(he.look_of(), ^"soot", 0.16, 30.0).set_delay(5.0)
	he.look_of().cap_tilt = 1.0
	soot.dirty = 46
	var tw := he.create_tween()
	tw.tween_method(func(k: float) -> void:
		he.global_position = _hearth(0.0, lerpf(0.52, 0.98, k), LivingFire.HEARTH + 0.10 * sin(k * PI)), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not await step(0.32, r): return
	Sfx.play(&"sack_drop", he.global_position, 6.0)
	_sack_lands()
	if not await step(1.3, r): return
	Secrets.find("visitor", he.global_position)
	Sfx.play(&"cough", he.mouth.global_position, -2.0, 0.75)
	Soot.puff(he.mouth.global_position, 0.22, _out_way() * 0.8, 1.6)
	if not await step(1.6, r): return


func _sack_lands() -> void:
	if not is_instance_valid(sack):
		sack = VisitorThings.sack()
		World.stage.add_child(sack)
	_on_back = false
	sack.global_transform = Transform3D(Basis(Vector3.UP, 0.8), _hearth(0.52, 0.72, LivingFire.HEARTH))
	sack.reset_physics_interpolation()
	var y := sack.scale
	var tw := sack.create_tween()
	sack.scale = Vector3(y.x * 1.15, y.y * 0.7, y.z * 1.15)
	tw.tween_property(sack, ^"scale", y, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# =====================================================================  Shh

## He lifts the cap with one finger, sees a cat, and forgets to breathe.
func _meet(r: int) -> void:
	var c := World.cat as Cat
	var b := he.look_of()
	he.reach("r", he.lips, &"ahead", true)
	var up := Node3D.new()                       # goes with him
	he.add_child(up)
	up.global_position = he.motion.head_at() + he.global_basis * Vector3(0.05, 0.06, -0.16)
	he.reach("r", up, &"ahead", true)
	if not await step(0.7, r): return
	var tw := he.create_tween()
	tw.tween_property(b, ^"cap_tilt", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.position.y += 0.05
	he.look(c)
	he.mood(&"oh")
	if not await step(0.5, r): return
	if not await step(1.0, r): return
	if not await _shh("Ho... no. Shh.", r, 1.5): return
	he.mood(&"rest")
	if he.motion.posture == &"floor":
		he.motion.falls.get_up()
		await till(func() -> bool: return not he.motion.poses.moving, 4.0, r)
		if r != _run: return
		var tw2 := he.create_tween()
		tw2.tween_property(he, ^"global_position:y", 0.0, 0.3)
		await step(0.35, r)
	if r != _run: return
	he.solid_on(true)
	he.my().stunt = &"back"
	he.play(&"stretch")
	Sfx.play(&"leather_creak", he.global_position, 0.0)
	if not await step(1.6, r): return
	he.stop_play()


## Finger to the lips.
func _shh(words: String, r: int, long := 1.1) -> bool:
	if r != _run or not is_instance_valid(he): return false
	var side := _hand()
	if side != "": he.finger_to_lips(true, side)
	_quiet_music(2.2)
	await step(0.28, r)
	if r != _run or not is_instance_valid(he): return false
	he.say(words, &"whisper")
	await step(long, r)
	if r != _run or not is_instance_valid(he): return false
	if side != "" and he.motion.arms.target[0 if side == "l" else 1] is Node3D and he.motion.arms.target[0 if side == "l" else 1] == he.lips: he.finger_to_lips(false, side)
	return true


## A hand that carries nothing. "" = both are full.
func _hand() -> String:
	if he.held("r") == null and not _on_back: return "r"
	return "l" if he.held("l") == null else ""


# =====================================================================  noise

func _on_noise(pos: Vector3, loud: float, kind: StringName, source: Node) -> void:
	if stage == &"" or not is_instance_valid(he): return
	if stage == &"stuck":
		if kind == &"thunder" or loud > 1.2: tug(true)
		return
	if source == he or loud < LOUD or kind in [&"meow", &"steps", &"growl", &"boot", &"sniff"]: return
	var here := Plan.room_at(pos) in [&"living", &"hall", &"entry", &"kitchen"]
	if source is Prop and not (source as Prop).by_cat(): loud = minf(loud, BIG - 0.1)          # that was himself. He is startled, but he does not wake Robin alone
	bang(loud if here else loud * 0.6, pos)


## Something went bang. He pulls his head in and looks to the bedroom. Too much of it, and a light goes on.
func bang(how: float, at: Vector3) -> void:
	if stage in [&"", &"sky", &"stuck", &"out", &"cork"] or not is_instance_valid(he): return
	if searching:
		_give_away(at)
		return
	if not _bangs.is_empty() and _time - _bangs[-1].x < 0.5 and how < BIG: return
	if World.is_test and World.args.has("trace"): print("      bang %.2f at %s, stage %s" % [how, at.snappedf(0.1), stage])
	_bangs.append(Vector2(_time, 1.0 if how >= BIG else 0.34))
	he.my().fear = 1.0
	he.hold_up(0.8)
	_quiet_music(1.6)
	var all := 0.0
	for b in _bangs: all += b.y
	if all >= 1.0 and stage in [&"work", &"shh", &"chase"]:
		alarm = true
		_bangs.clear()
		return
	if _whispers > 0.0: return
	_whispers = 3.2
	shushed += 1
	Toys.trick(&"shh", NAMES[mini((shushed - 1) / 2, NAMES.size() - 1)], mini(shushed * 10, 50), he.global_position + Vector3.UP * 1.6)
	_startle(_run)


## He listens to the bedroom, and tells the cat with one finger what he thinks.
func _startle(r: int) -> void:
	he.look(Plan.center(&"bedroom") + Vector3.UP * 1.2)
	he.mood(&"oh")
	if not await step(0.55, r):
		_calm(r)
		return
	he.look(World.cat)
	if _hand() != "": await _shh(["Shh!", "SHH! Please.", "Ho. No. Shh.", "Shhh. Good KITTY."][shushed % 4], r, 0.8)
	else: he.say("Shh!")
	_calm(r)


func _calm(r: int) -> void:
	if r != _run or not is_instance_valid(he): return
	he.look(null)
	he.mood(&"rest")


func _on_meow(kind: StringName, at: Vector3) -> void:
	if stage == &"" or not is_instance_valid(he): return
	if stage == &"stuck" and kind == &"thunder" and at.distance_to(_flue(0.3)) < 6.0:
		tug(true)
		return
	if kind == &"thunder":
		bang(1.0, at)
		return
	if stage == &"stuck" and at.distance_to(_flue(0.3)) < 2.5: _mumble(["Hm? KITTY?", "Hm! Hm hm!"].pick_random())
	if stage == &"cork" and at.distance_to(_flue(0.3)) < 2.5: return
	if not stage in [&"work", &"shh", &"hide", &"chase"]: return
	if searching:
		_give_away(at)
		return
	if stage == &"hide" or kind == &"purr": return
	if treats >= TREATS or _pocket > 0.0:
		bang(0.4, at)
		return
	_treat(_run)


## Out of the pocket, for a quiet cat. Each time faster and more desperate.
func _treat(r: int) -> void:
	treats += 1
	_pocket = 3.0
	var haste := lerpf(1.0, 0.45, (treats - 1) / float(TREATS - 1))
	he.my().fear = 0.6
	he.hold_up(1.6 * haste)
	he.look(World.cat)
	var side := _hand()
	var i := 0 if side == "l" else 1
	var pocket := he.global_transform * Vector3(0.24 * (i * 2 - 1), 0.92, -0.20)
	var free := side != ""
	if free: he.reach(side, pocket, &"side")
	if not await step(0.42 * haste, r): return
	he.say(["Here. Quiet.", "Good KITTY. Here.", "Shh! Here! HERE!", "Take it. Take it!", "That was the last one. PLEASE."][treats - 1], &"whisper")
	var c := World.cat as Cat
	var hand := he.motion.hand_at(i) if free else pocket
	var way := c.global_position + c.ahead() * 0.22 - hand
	var long := 0.42
	VisitorThings.treat(hand, Vector3(way.x / long, way.y / long + 4.9 * long, way.z / long))
	if free: he.reach(side, hand + (way * Vector3(1, 0, 1)).normalized() * 0.3, &"up")
	Interact.give(&"food", 0.03)
	if await step(0.5 * haste, r) and free: he.let_go(side)
	_calm(r)


# ---- he catches what falls

func _catch_things(dt: float) -> void:
	if not _catch.is_empty():
		_hold_catch(dt)
		return
	if stage != &"work" or alarm: return
	for p in Props.near(he.global_position + Vector3.UP * 0.8, 1.6):
		if p.carried or p.freeze or p.mass > 2.5 or p.linear_velocity.y > -0.7 or not p.by_cat() or p.kind == &"button": continue
		if p.global_position.y < 0.12: continue
		if not p.claim(WHO): continue
		var side := _hand()
		_catch = {"p": p, "t": 0.0, "from": p.global_transform, "side": side, "home": p.home}
		p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		p.freeze = true
		he.hold_up(3.2)
		he.my().fear = 1.0
		he.mood(&"oh")
		he.look(p)
		if side != "": he.reach(side, p.global_position, &"up")
		Sfx.play(&"gasp", he.mouth.global_position, -4.0, 0.72)
		Toys.trick(&"shh", "He caught it", 15, p.global_position)
		return


## Caught, held for a moment without a breath, and put back as if it were asleep.
func _hold_catch(dt: float) -> void:
	var p: Variant = _catch.p
	if not is_instance_valid(p) or p.is_broken or p.claimed_by != WHO:
		_catch = {}
		return
	_catch.t += dt
	var c: float = _catch.t
	var side: String = _catch.side
	var hand := he.motion.hand_at(0 if side == "l" else 1) + Vector3.UP * 0.03 if side != "" else he.global_transform * Vector3(0, 1.0, -0.42)
	var f: Transform3D = _catch.from
	var home: Transform3D = _catch.home
	if home.origin.distance_to(he.global_position) > 2.2 or home.origin.y < 0.05: home = Transform3D(Basis(Vector3.UP, f.basis.get_euler().y), World.ray(f.origin, f.origin + Vector3.DOWN * 3.0).get("position", f.origin * Vector3(1, 0, 1)))
	if c < 1.3:
		var k := smoothstep(0.0, 0.16, c)
		p.global_transform = Transform3D(f.basis.slerp(home.basis.orthonormalized(), smoothstep(0.2, 1.0, c)), f.origin.lerp(hand, k))
		if c > 0.5 and side != "": he.reach(side, he.global_transform * Vector3(0.12 if side == "r" else -0.12, 1.05, -0.40), &"up")
	else:
		if c - dt < 1.3: _catch.mid = p.global_transform
		var k := smoothstep(1.3, 2.5, c)
		var mid: Transform3D = _catch.mid
		p.global_transform = Transform3D(home.basis.orthonormalized(), mid.origin.lerp(home.origin, k) + Vector3.UP * 0.14 * sin(k * PI))
		if side != "": he.reach(side, p.global_position + Vector3.UP * 0.05, &"")
	if c > 2.6: _let_catch_go()


func _let_catch_go() -> void:
	if _catch.is_empty(): return
	var p: Variant = _catch.p
	var side: String = _catch.side
	_catch = {}
	if is_instance_valid(p) and p.claimed_by == WHO:
		p.unclaim(WHO)
		p.linear_velocity = Vector3.ZERO
		p.angular_velocity = Vector3.ZERO
		p.start_again()
	if is_instance_valid(he):
		if side != "": he.let_go(side)
		he.mood(&"rest")
		he.look(null)


# =====================================================================  Robin wakes up

const PLACES := {
	&"lamp": [Vector3(-5.05, 0.0, 1.02), -60.0],
	&"parcel": [Vector3(-1.62, 0.0, 4.28), -160.0],
	&"curtain": [Vector3(-3.42, 0.0, 4.60), 0.0]}


## Two seconds. The nearest place that nobody expects.
func _hide(r: int) -> void:
	_let_catch_go()
	he.stop_play()
	free_hands()
	he.my().fear = 1.0
	he.look(Plan.center(&"bedroom") + Vector3.UP * 1.2)
	he.mood(&"oh")
	searching = false
	var comes := _robin_plays()
	if comes: VisitorRobin.wake = true
	if World.light and not comes: World.light.switch(MindActs.BED_LAMP, true)
	he.say("Oh no. Oh no no.", &"whisper")
	if not await step(0.7, r): return
	_put_sack_down(true)
	var best: StringName = &"lamp"
	for k: StringName in PLACES: if (PLACES[k][0] as Vector3).distance_to(he.global_position) < (PLACES[best][0] as Vector3).distance_to(he.global_position): best = k
	await _dash(best, r)
	if r != _run: return
	var born := _time
	if comes: await till(func() -> bool: return VisitorRobin.done, 75.0, r)
	else: await step(6.0, r)
	searching = false
	if r != _run: return
	if comes: await till(func() -> bool: return not Plan.room_at((World.human as Human).global_position) == &"living", 14.0, r)          # first the slippers have to be far away
	if r != _run: return
	if World.light and not comes: World.light.switch(MindActs.BED_LAMP, false)
	if not await step(1.2, r): return
	_undress()
	he.my().stunt = &"back"
	he.solid_on(true)
	he.say("Hoooh...", &"sigh")
	Bus.moment.emit(0.3, he.global_position)
	if _time - born > 3.0: Toys.trick(&"shh", "Nobody was here", 30, he.global_position + Vector3.UP)
	await order(he.crouch.bind(0.0, 0.0), r, 3.0)
	he.mood(&"rest")
	he.look(null)


## So fast that it is not a walk, and still on tiptoe.
func _dash(to: StringName, r: int) -> void:
	_undress()
	hidden = to
	var at: Vector3 = PLACES[to][0]
	he.my().stunt = &"reach_out"
	he.solid_on(false)
	he.pace = 7.0
	he.walk([at], &"chase")
	await till(func() -> bool: return he.global_position.distance_to(at) < 0.12, 1.6, r)
	if r != _run or not is_instance_valid(he): return
	he.pace = 1.0
	he.teleport(at, deg_to_rad(PLACES[to][1]))
	he.solid_on(false)
	match to:
		&"lamp":
			he.my().stunt = &"rack"
			_dress = VisitorThings.lampshade()
			he.add_child(_dress)
		&"parcel":
			he.my().stunt = &""
			he.motion.crouch = Vector2(0.75, 1.0)
			_dress = VisitorThings.box_dress()
			World.stage.add_child(_dress)
			_dress.global_transform = Transform3D(Basis(Vector3.UP, he.yaw + 0.12), at + Vector3.UP * 0.75)
			var tw := _dress.create_tween()
			tw.tween_property(_dress, ^"global_position:y", 0.085, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		&"curtain":
			he.my().stunt = &""
			_pull_curtain(true)
	Sfx.play(&"whoosh_flip", at + Vector3.UP, -6.0, 0.7)


var _curtain: Curtain
var _curtain_was := Transform3D.IDENTITY


## The curtain hangs before him instead of behind him.
func _pull_curtain(on: bool) -> void:
	if on:
		var near := INF
		for c in Curtain.all:
			var d := Vector2(c.global_position.x - he.global_position.x, c.global_position.z - he.global_position.z).length()
			if d < near and not c.is_down():
				near = d
				_curtain = c
		if _curtain == null or near > 1.2:
			_curtain = null
			return
		_curtain_was = _curtain.global_transform
		var w := _curtain_was
		w.origin.x = he.global_position.x
		w.origin.z = he.global_position.z - 0.33
		_curtain.global_transform = w
	elif is_instance_valid(_curtain):
		_curtain.global_transform = _curtain_was
		_curtain = null


func _undress() -> void:
	hidden = &""
	if is_instance_valid(_dress): _dress.queue_free()
	_dress = null
	_pull_curtain(false)
	if is_instance_valid(he):
		he.my().stunt = &""
		he.motion.crouch = Vector2.ZERO


func _process(dt: float) -> void:
	if is_instance_valid(_glow):
		var on := stage in [&"stuck", &"out", &"cork"]
		_glow.light_energy = lerpf(_glow.light_energy, GLOW * (0.88 + 0.12 * sin(_time * 7.0 + 2.0 * sin(_time * 2.3))) if on else 0.0, 1.0 - exp(-dt * 3.0))
		_glow.visible = _glow.light_energy > 0.01
	if hidden == &"lamp" and is_instance_valid(_dress) and is_instance_valid(he):
		_dress.transform = Transform3D(Basis(he.motion.rig.head), he.motion.rig.head_at + Vector3.UP * 0.05)


## A meow while Robin stands there. Robin turns round, and when they look again he is somewhere else.
func _give_away(at: Vector3) -> void:
	if not searching or _pocket > 0.0 or not is_instance_valid(he): return
	_pocket = 2.5
	VisitorRobin.turn_to = at
	Toys.trick(&"shh", "Look! LOOK!", 20, at)
	var list: Array = PLACES.keys().filter(func(k: StringName) -> bool: return k != hidden)
	var robin := World.human as Human
	if robin: list.sort_custom(func(a: StringName, b: StringName) -> bool: return (PLACES[a][0] as Vector3).distance_to(robin.global_position) > (PLACES[b][0] as Vector3).distance_to(robin.global_position))
	_later_dash(list[0], _run)


func _later_dash(to: StringName, r: int) -> void:
	await step(0.75, r)
	if r == _run and searching: await _dash(to, r)


# =====================================================================  work

const TREE := Vector3(-0.36, 0.0, 3.90)
const SACK_SPOT := Vector3(-1.50, 0.0, 3.92)
const SPOTS := [Vector3(-1.16, 0.0, 4.36), Vector3(-1.05, 0.0, 3.42), Vector3(-0.62, 0.0, 3.06)]


func _follow_sack() -> void:
	if not _on_back or not is_instance_valid(sack): return
	var m := he.my()
	var chest := m._x * Transform3D(Basis(m.rig.chest), m.rig.chest_at)
	var hang := chest * Transform3D(Basis(Vector3.RIGHT, -0.42 + 0.05 * sin(he.gone * 6.0)) * Basis(Vector3.UP, 0.4), Vector3(0.10, -0.50, 0.47))
	sack.global_transform = sack.global_transform.interpolate_with(hang, 0.30 if t < 0.0 or sack.global_position.distance_to(hang.origin) > 0.15 else 0.8)


func _take_sack() -> void:
	_on_back = true
	var hold := Node3D.new()
	hold.name = "SackHand"
	hold.position = Vector3(0.20, 1.36, -0.16)
	he.add_child(hold)
	he.reach("r", hold, &"side")
	he.grip("r", 0.8)
	he.my().stunt = &""


func _put_sack_down(fast := false) -> void:
	if not _on_back or not is_instance_valid(sack): return
	_on_back = false
	var hold := he.get_node_or_null(^"SackHand")
	if hold: hold.queue_free()
	he.let_go("r")
	he.grip("r", -1.0)
	var at := he.global_transform * Vector3(0.42, 0.0, 0.15)
	at.y = 0.0
	if at.distance_to(SACK_SPOT) < 0.9: at = SACK_SPOT
	var tw := sack.create_tween()
	tw.tween_property(sack, ^"global_transform", Transform3D(Basis(Vector3.UP, he.yaw), at), 0.18 if fast else 0.4)
	Sfx.play(&"sack_drop", at, -3.0 if fast else -9.0)


func _do_sack(r: int) -> bool:
	if not is_instance_valid(sack): return true
	he.my().stunt = &"back"
	if not _on_back:
		var from := sack.global_position
		if not await order(he.go_to.bind(_beside(from, 0.55), &"tiptoe"), r, 20.0) and not _may(r): return false
		he.look(sack)
		if not await order(he.crouch.bind(42.0, 0.35), r, 3.0) and not _may(r): return false
		he.reach("r", sack.global_position + Vector3.UP * 0.56, &"down")
		if not await step(0.6, r): return false
		_take_sack()
		Sfx.play(&"sack_drag", sack.global_position, 2.0)
		he.say("Hnng.", &"sigh")
		if not await order(he.crouch.bind(0.0, 0.0), r, 3.0) and not _may(r): return false
		he.look(null)
	if not await order(he.go_to.bind(_beside(SACK_SPOT, 0.55), &"tiptoe"), r, 45.0) and not _may(r): return false
	_put_sack_down()
	return await step(0.6, r)


## A place on free floor near a point, and the look to the point.
func _beside(p: Vector3, gap: float) -> Transform3D:
	var best := Transform3D(Basis(), he.global_position)
	var least := INF
	for ring in 4:
		for k in 16:
			var q := Vector3(p.x, 0.0, p.z) + Vector3(gap + 0.12 * ring, 0.0, 0.0).rotated(Vector3.UP, TAU * k / 16.0)
			if he.map and not he.map.can_stand(q): continue
			var score := q.distance_to(he.global_position) * 0.3 + ring * 0.25
			if score >= least: continue
			least = score
			best = Transform3D(Basis(Vector3.UP, atan2(q.x - p.x, q.z - p.z)), q)
	return best


func _present(r: int, nr: int) -> bool:
	if is_instance_valid(sack) and sack.global_position.distance_to(SACK_SPOT) > 0.6:
		if not await _do_sack(r): return false
	he.my().stunt = &""
	if not await order(he.go_to.bind(_beside(SACK_SPOT, 0.55), &"tiptoe"), r, 20.0) and not _may(r): return false
	he.look(sack)
	if not await jokes.instead_of_present(r): return false
	he.crouch(46.0, 0.25)                        # he rummages, and his head with the cap comes down to where cats live
	he.reach("r", SACK_SPOT + Vector3.UP * 0.62, &"down")
	if not await step(0.9, r): return false
	Sfx.play(&"sack_drag", SACK_SPOT, -3.0, 1.1)
	if nr != 1: he.say(["Hm. No, that is Oslo.", "", "Last one. Last one..."][nr])
	if not await step(1.5, r): return false
	Sfx.play(&"sack_drag", SACK_SPOT, 0.0, 1.3)
	var p := VisitorThings.present(Transform3D(Basis(Vector3.UP, 0.3), SACK_SPOT + Vector3.UP * 0.62), nr)
	gave.append(p)
	p.set_meta(&"no_kick", true)
	p.add_collision_exception_with(he.solid)          # his big boots do not kick it through the room
	he.hands.grab(1, p)
	he.hands.take_up(1)
	he.crouch(0.0, 0.0)
	if not await step(0.7, r):
		_drop_present(p, nr)
		return true
	he.look(null)
	var ok: bool = await order(he.put_down.bind("r", Transform3D(Basis(Vector3.UP, 0.5 + nr * 1.1), SPOTS[nr])), r, 16.0)
	if not ok: _drop_present(p, nr)
	elif _may(r) and nr == 1: he.say("Ho. Ho. Very quiet.")
	if is_instance_valid(he): he.look(null)
	return true


## He was disturbed: the present stands where it belongs, however it came there.
func _drop_present(p: Prop, nr: int) -> void:
	if not is_instance_valid(p): return
	if is_instance_valid(he) and he.held("r") == p: he.hands.let_fall(1)
	p.touch(&"")
	p.global_transform = Transform3D(Basis(Vector3.UP, 0.5 + nr * 1.1), (SPOTS[nr] as Vector3) + Vector3.UP * 0.01)
	p.start_again()
	p.reset_physics_interpolation()


func _do_snack(r: int) -> bool: return await jokes.snack(r)
func _do_tidy(r: int) -> bool: return await jokes.tidy(r)
func _do_list(r: int) -> bool: return await jokes.read_list(r)
func _do_gift(r: int) -> bool: return await jokes.give(r)
func _cap_gone() -> bool: return jokes.thief


# =====================================================================  away

## Into the fireplace on his knees, and up.
func _away(r: int) -> void:
	he.my().stunt = &""
	if is_instance_valid(sack) and not _on_back:
		await order(he.go_to.bind(_beside(sack.global_position, 0.55), &"tiptoe"), r, 30.0)
		if r != _run: return
		_take_sack()
		await step(0.5, r)
	if r != _run: return
	var before := Transform3D(Basis(Vector3.UP, he._yaw_of(fire.global_transform) + PI), _hearth(0.0, 1.35))
	await order(he.go_to.bind(before, &"tiptoe"), r, 40.0)
	if r != _run: return
	if he.global_position.distance_to(before.origin) > 0.5: he.teleport(before.origin, he._yaw_of(before))
	he.look(World.cat)
	await step(0.8, r)
	if r != _run: return
	he.say("Good KITTY. Good night.", &"whisper")
	await step(1.7, r)
	if r != _run: return
	he.look(null)
	he.solid_on(false)
	he._quiet = 9000000
	he.my().stunt = &"crawl"
	_put_sack_away()
	await step(0.45, r)
	if r != _run: return
	var tw := he.create_tween()
	tw.tween_method(func(k: float) -> void: he.global_position = _hearth(0.0, lerpf(1.35, 0.50, k)), 0.0, 1.0, 1.1)
	Sfx.play(&"leather_creak", _hearth(0, 0.6, 0.3), 4.0)
	await step(1.0, r)


## The sack goes first, into the dark.
func _put_sack_away() -> void:
	if jokes.in_sack(): jokes._get_out(_out_way() * 1.8 + Vector3.UP * 2.6)          # no cat goes through bricks
	_on_back = false
	if is_instance_valid(he):
		var hold := he.get_node_or_null(^"SackHand")
		if hold: hold.queue_free()
		he.let_go("r")
	if not is_instance_valid(sack): return
	var s := sack
	sack = null
	Sfx.play(&"sack_drag", _hearth(0, 0.5, 0.3), 3.0)
	var tw := s.create_tween()
	tw.tween_property(s, ^"global_position", _flue(0.05), 0.35)
	tw.tween_property(s, ^"global_position", _flue(1.6), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)


## Stuck again. One push from below.
func _cork(r: int) -> void:
	Soot.puff(_flue(0.4), 0.6, _out_way() * 0.8)
	Sfx.play(&"soot_puff", _flue(0.4), 3.0)
	_only_legs(true)
	he.put_in_chimney(_flue_place())
	var m := he.my()
	m.up_there = -0.10
	var tw := he.create_tween()
	tw.tween_property(m, ^"up_there", 0.10, 0.5)
	if not await step(0.7, r): return
	m.jerk()
	Sfx.play(&"boot_tug", _flue(0.9), 5.0)
	_mumble("Hm.")
	if not await step(1.2, r): return
	_mumble("Hmmm... KITTY?")
	Bus.moment.emit(0.4, _flue(0.4))
	_pushed = false
	var next := 0.4
	while r == _run and not _pushed and t < 45.0:
		if not await step(0.05, r): return
		next -= 0.05
		_pushed = _pushed or _is_push()
		if next < 0.0:
			next = 5.0
			m.kick([0, 1, 0, 2].pick_random())
			_kick_sounds(r, 1.0)
			if t > 8.0: _mumble(["Hm! UP!", "Hmmm...", "Ho... please?"].pick_random())
	if r != _run: return
	_plop(_pushed)
	await step(3.4, r)
	if r != _run: return
	_boot_falls()
	await step(1.6, r)


## A jump, a head, a paw, a cat that flies: everything that comes from below.
func _is_push() -> bool:
	var c := World.cat as Cat
	var at := c.global_position
	var feet := (_boots[0].global_position + _boots[1].global_position) * 0.5
	var flat := Vector2(at.x - feet.x, at.z - feet.z).length()
	if c.gesture == &"swat" and flat < 0.75: return true
	if c.mode in [Cat.Mode.LEAP, Cat.Mode.FALL, Cat.Mode.FLOP, Cat.Mode.FLOAT, Cat.Mode.GLIDE] and flat < 0.72 and at.y > 0.10: return true
	return flat < 0.62 and c.speed > 1.6


func _plop(by_cat: bool) -> void:
	var c := World.cat as Cat
	Sfx.play(&"cork_plop", _flue(0.8), 9.0)
	Sfx.play(&"soot_puff", _flue(0.4), 8.0)
	Soot.puff(_flue(0.45), 1.0, _out_way() * 1.8, 3.6)
	_grit(90)
	if c.camera: c.camera.kick(0.16)
	Bus.moment.emit(0.9, _flue(0.5))
	if by_cat:
		Toys.trick(&"boots", "Pop", 60, _flue(0.7))
		if c.global_position.distance_to(_flue(0.0)) < 1.4: soot.cat = maxf(soot.cat, 0.8)
	var tw := he.create_tween()
	tw.tween_property(he.my(), ^"up_there", 3.2, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: if is_instance_valid(he): he.visible = false)
	var tree := get_tree()
	tree.create_timer(0.7, false).timeout.connect(func() -> void: Sfx.play(&"roof_bump", Vector3(-6.0, 3.4, 3.0), -2.0, 1.3))
	for i in 6: tree.create_timer(1.3 + i * 0.19, false).timeout.connect(func() -> void: Sfx.play(&"hoof_roof", Vector3(-5.0 + i * 0.9, 2.9, 2.6), 3.0))
	for i in 4: tree.create_timer(2.4 + i * 1.4, false).timeout.connect(func() -> void: Sfx.play(&"sleigh_bells", Vector3(-2.0 + i * 5.0, 4.5 + i * 2.5, 2.0 - i * 5.0), 2.0 - i * 5.0))


## One of them did not fit.
func _boot_falls() -> void:
	Sfx.play(&"boot_kick", _flue(0.6), 4.0, 0.8)
	get_tree().create_timer(0.35, false).timeout.connect(func() -> void:
		if not is_inside_tree(): return
		Sfx.play(&"boot_kick", _hearth(0.1, 0.7, 0.1), 7.0, 0.9)
		Soot.puff(_hearth(0.1, 0.65, 0.15), 0.35, _out_way() * 0.8, 2.2)
		lay_boot(Transform3D(Basis(Vector3.UP, fire.global_rotation.y + 0.5), _hearth(-0.30, 1.16))))


func lay_boot(at: Transform3D) -> void:
	boot_at = at
	for b in get_tree().get_nodes_in_group(&"one_boot"): b.queue_free()
	VisitorThings.boot(at)


## Everything of the night that was only for the night goes. What he brought stays.
func _finish() -> void:
	_run += 1
	tells = stage not in [&"sky", &"stuck"]
	_go(&"")
	_let_catch_go()
	jokes.finish()
	_undress()
	alarm = false
	searching = false
	VisitorRobin.wake = false
	VisitorRobin.leaves = false
	if is_instance_valid(sack): sack.queue_free()
	sack = null
	_on_back = false
	if is_instance_valid(_glow): _glow.queue_free()
	_glow = null
	for b in _boots: if is_instance_valid(b): b.queue_free()
	_boots.clear()
	if is_instance_valid(he):
		for i in 2: if he.hands.held[i]: he.hands.let_fall(i)
		he.hush_up()
		he.queue_free()
	he = null
	if fire: fire.automatic = true
	_night_light(false)
	Music.tension = -1.0
	morning_due = tells
	var c := World.cat as Cat
	if c:
		c.attention = null
		if c.bite.on and c.bite.grip is BootGrip: c.bite.let_go(&"gone")
	beat.emit()


func _all_presents() -> void: for nr in range(gave.size(), 3): gave.append(VisitorThings.present(Transform3D(Basis(Vector3.UP, 0.5 + nr * 1.1), SPOTS[nr]), nr))


## Broken off in the middle: he is up the chimney, however he did it, and the presents lie there.
func go_away(why: StringName) -> void:
	if not is_on(): return
	var was := stage
	var at := he.global_position + Vector3.UP * 0.7 if is_instance_valid(he) else _flue(0.4)
	var seen := why != &"unpack"
	var what := jokes.what_gift()
	_finish()
	if was in [&"shh", &"work", &"hide", &"away", &"cork", &"chase"] or why in [&"morning", &"late"]:
		_all_presents()
		morning_due = seen
		if not jokes.gift_done and seen: jokes.lay_gift(what, VisitorJokes.GIFT_SPOT)
	elif seen:                                   # he was not really here yet: he comes again
		night = -1
		date = ""
		morning_due = false
		tells = false
	if was in [&"shh", &"work", &"hide", &"away", &"chase"] and seen:
		Soot.puff(at, 0.9)
		Sfx.play(&"soot_puff", at, 4.0)
		Sfx.play(&"cork_plop", _flue(0.8), 2.0)
	if not was in [&"sky", &"stuck", &"out"] and boot_at == null: lay_boot(Transform3D(Basis(Vector3.UP, fire.global_rotation.y + 0.5), _hearth(-0.30, 1.16)))
	if night >= 0 and why in [&"late", &"others", &"morning", &"sleep"]: _write_diary()


func _on_end(why: StringName) -> void:
	if why == &"paused" or not is_on(): return               # a pause is only a pause: he holds his breath
	if why == &"sleep" and stage in [&"sky", &"stuck"]:              # the bells wake it, or two boots against the bricks
		_wake_cat.call_deferred()
		return
	if why == &"carried": return
	go_away(why)


## He was here: Robin gets up and finds what he left.
func _on_morning(_day: int) -> void:
	if is_on(): go_away(&"morning")
	tells = false
	if not morning_due: return
	morning_due = false
	var robin := World.human as Human
	if robin and robin.mind: robin.mind.want(&"visitor_morning", HumanMind.PRATFALL, null, 40.0)


# ---- the diary waits until he is gone

## Sim asks this before the cat writes its diary at half past ten.
static func keeps_diary() -> bool: return now != null and (now.is_on() or not (World.is_test and not World.args.has("visitor") and not World.args.has("evening")) and now.due())


static func hint() -> String:
	if now == null or not now.tells: return ""
	return "Two boots hung in the fireplace. I pulled. A man fell out. Nobody will believe me." if now.pulls > 0 else "A man fell out of the fireplace. He says shh. Nobody will believe me."


func _write_diary(of := night) -> void:
	var sim := World.sim as Sim
	if sim == null or not sim.alive or sim._told_day == of or not (World.clock.hour >= 22.5 or World.clock.hour < 12.0): return
	var today: int = World.clock.day
	World.clock.day = of                             # the page belongs to the evening, not to the hour
	sim._evening()
	World.clock.day = today
	sim.keep()


## Never in the way of Robin, never in a door.
func _make_way() -> void:
	var robin := World.human as Human
	if robin == null or stage in [&"sky", &"stuck", &"out", &"cork"] or hidden != &"": return
	if robin.mind and robin.motion.posture == &"stand" and robin.global_position.distance_to(he.global_position) < 3.0 and stage in [&"work", &"chase"] and not searching and not VisitorRobin.leaves and not robin.motion.face.asleep: alarm = true


# =====================================================================  music: a plucked bass on tiptoe and small bells

const TUNE := [38, 0, 45, 0, 41, 0, 45, 44, 43, 0, 38, 0, 40, 41, 0, 0]
const BELLS := [0, 0, 0, 74, 0, 0, 0, 0, 0, 0, 77, 0, 0, 0, 81, 0]
var _hush := 0.0

func _quiet_music(seconds: float) -> void: _hush = maxf(_hush, seconds)


func _sing(dt: float) -> void:
	_hits_wait(dt)
	if not stage in [&"work", &"shh", &"away", &"chase"] or not is_instance_valid(he): return
	Music.tension = 0.0
	_hush -= dt
	_music -= dt
	if _hush > 0.0 or _music > 0.0: return
	_music = 0.30
	_note += 1
	var at := he.global_position + Vector3.UP * 1.0
	var n: int = TUNE[_note % TUNE.size()]
	if n > 0: Sfx.note(&"bass", n, at, -7.0)
	var b: int = BELLS[_note % BELLS.size()]
	if b > 0 and (_note / 16) % 2 == 1: Sfx.note(&"vibes", b, at, -13.0)


func _hits_wait(dt: float) -> void:
	_seen_cat = maxf(_seen_cat - dt, 0.0)
	if stage == &"stuck": _hits()


# =====================================================================  in the life of the cat

func pack() -> Dictionary:
	var d := {"night": night, "date": date, "visits": visits, "boot": null, "prints": soot.laid, "presents": [], "due": morning_due or is_on(), "gift": jokes.pack()}
	if boot_at is Transform3D: d.boot = [boot_at.origin.x, boot_at.origin.y, boot_at.origin.z, boot_at.basis.get_euler().y]
	for p in gave: if is_instance_valid(p) and not p.is_broken: d.presents.append([p.global_position.x, p.global_position.y, p.global_position.z, p.global_basis.get_euler().y])
	if is_on() and stage not in [&"sky", &"stuck", &"out"]:
		for nr in range(gave.size(), 3): d.presents.append([SPOTS[nr].x, 0.0, SPOTS[nr].z, 0.5 + nr * 1.1])
		if d.boot == null:
			var at := _hearth(-0.30, 1.16)
			d.boot = [at.x, at.y, at.z, fire.global_rotation.y + 0.5]
	elif is_on():                                # he was not here yet: he comes again when this life goes on
		d.night = -1
		d.date = ""
		d.due = false
	return d


func unpack(d: Dictionary) -> void:
	if is_on(): go_away(&"unpack")
	Soot.no_clouds()
	soot.clean_cat()
	for p in gave: if is_instance_valid(p): Secrets.away(p)
	gave.clear()
	for b in get_tree().get_nodes_in_group(&"one_boot"): b.queue_free()
	night = int(d.get("night", -1))
	date = String(d.get("date", ""))
	visits = int(d.get("visits", 0))
	morning_due = bool(d.get("due", false))
	tells = false
	boot_at = null
	soot.lay_again(d.get("prints", []))
	jokes.unpack(d.get("gift"))
	var b: Variant = d.get("boot")
	if b is Array and b.size() == 4: lay_boot(Transform3D(Basis(Vector3.UP, b[3]), Vector3(b[0], b[1], b[2])))
	var list: Array = d.get("presents", [])
	for i in list.size():
		var q: Variant = list[i]
		if q is Array and q.size() == 4: gave.append(VisitorThings.present(Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1], q[2])), i))

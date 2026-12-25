class_name HumanMind
extends Node
## The mind of Robin (node "Mind" of Human). It thinks five times a second: looks and listens (MindSenses), then lets one scene play (MindScene) and breaks it off when something more important happens.
##   MindDay      the day as data and what Robin does at each place
##   MindActs     the reactions        MindChores  what puts things right again
##   MindEvents   the special days: bath, vet, baking
##   MindWords    what Robin says      MindThings  small things in the hand
## Two feelings steer everything: patience (falls with mischief that Robin notices, comes back in some minutes) and love (grows with cute things, never goes to zero). Both only show in what Robin does.
## Others read World.human.patience, love, activity, sees(node), and listen to Bus.human_said and Bus.human_reacted. In a test (--auto) Robin has a mind only with --mind.

signal beat                      ## scenes that wait look here if they can go on

enum { DAY, CHORE, SMALL, REACT, STERN, STARE, PRATFALL }              ## levels of scenes. A higher one breaks off a lower one
const EACH := 0.2
const FIRM: Array[StringName] = [&"feed", &"parcel", &"tv_on", &"tv_off"]                    ## parts of the day that nothing small breaks off
const MUST: Array[StringName] = [&"feed", &"parcel", &"clothes", &"tv_on", &"tv_off", &"wash"]          ## parts of the day that are done late rather than not at all
const RECOVER := 1.0 / 600.0     ## patience that comes back in a second

var human: Human
var senses: MindSenses
var things: MindThings
var day: MindDay
var acts: MindActs
var chores: MindChores
var events: MindEvents
var slapstick: MindSlapstick

var patience := 0.85
var love := 0.55
var scene: MindScene
var row := -1                    ## of MindDay.ROWS
var time := 0.0                  ## seconds that this mind has lived
var told := {}                   ## kind of Bus.human_reacted -> how often
var played := {}                 ## name of a scene -> how often it was played
var reached := {}                ## row -> true: Robin has begun to do what it is for, for the test
var skipped := 0                 ## parts of the day that were left out, because time flew
var boxes: Array = []            ## parcels of the last days
var activity: StringName = &"idle"
var asleep_since := 0.0
var cost_usec := 0               ## the last thought, for the tests
var worst_usec := 0
var cat_name: String:
	get: return str(Cfg.v("game/cat_name")).strip_edges() if Cfg.v("game/cat_name") else "Smokey"
var takes_push := Callable()     ## func(p: Prop) -> bool: somebody else answers a slow push (Robin catches it, see TwoHands), so nobody stares
var blames := Callable()         ## func(finding) -> bool: Robin finds something and somebody else gets the blame (see Blame)
var has_day := true              ## false: Robin only reacts, for tests

var _wake := false               ## think in the next tick
var _next := 0.0
var _wants: Array[Dictionary] = []
var _wear := ""
var _again := false
var _hour := 0.0
var _tries := 0                  ## how often this part of the day has begun
var _last := {}                  ## kind of reaction -> time
var _recent: Array[StringName] = []
var _stood := 0.0                ## seconds that a trip did not move Robin
var _stood_at := Vector3.ZERO
var _seat_done := false
var _hold := 0.0                 ## seconds until Robin goes back to the day after a scene
var company := Callable()        ## somebody else is here: func(situation, [how, line]) -> [how, line]. Before a guest Robin says things differently (src/goat/visitors)


func _init(of: Human) -> void:
	human = of
	name = "Mind"
	process_physics_priority = -6                # before Human moves


func _ready() -> void:
	MindWords.start()
	things = MindThings.new(human)
	human.add_child(things)
	senses = MindSenses.new(self)
	day = MindDay.new(self)
	acts = MindActs.new(self)
	chores = MindChores.new(self)
	events = MindEvents.new(self)
	slapstick = MindSlapstick.new(self)
	human.shuts_doors = false                    # Robin leaves the doors open for the cat
	human.finished.connect(func(_o: StringName) -> void: _wake = true)
	human.lost.connect(func(_o: StringName) -> void:
		if scene: scene.lost = true
		if human.trip_lost_by_cat and cool(&"moved", 12.0): want(&"in_way", REACT, World.cat)
		_wake = true)
	human.wait_for_cat.connect(func() -> void: if cool(&"in_way", 7.0): speak(&"in_way"))
	human.tripped.connect(func(_c: Node3D) -> void: want(&"tripped", REACT, World.cat))
	Bus.cat_did.connect(func(verb: StringName, what: Node) -> void: acts.on_cat_did(verb, what))
	Bus.zoomies_changed.connect(func(on: bool) -> void: if on and senses.seen: want(&"zoom", SMALL, World.cat))
	Bus.day_started.connect(func(_d: int) -> void:
		MindWords.learn_next()
		patience = maxf(patience, 0.75))


func _exit_tree() -> void: _cancel()             # nobody waits for a signal of a mind that is gone


func _physics_process(dt: float) -> void:
	time += dt
	_clock_back()
	if not _wake and time < _next: return
	var t0 := Time.get_ticks_usec()
	_wake = false
	var long := EACH + time - _next if _next > 0.0 else EACH
	if time >= _next:
		_next = time + EACH
		_feel(long)
		senses.look(long)
		_watch(long)
		events.tick(long)
	_choose()
	beat.emit()
	cost_usec = Time.get_ticks_usec() - t0
	if cost_usec > 4000 and World.args.has("trace"): print("    %6.1f  a thought of %.1f ms, now %s" % [time, cost_usec / 1000.0, scene.id if scene else &"-"])
	worst_usec = maxi(worst_usec, cost_usec)


# =====================================================================  feelings

func _feel(dt: float) -> void:
	patience = minf(patience + RECOVER * dt * (0.6 + love), 1.0)
	love = move_toward(love, 0.5, dt * 0.0004)
	if patience < 0.35 and scene and scene.level == DAY and cool(&"sigh_alone", 38.0): Sfx.play(&"sigh", human.motion.head_at())


func gain(amount: float) -> void: love = clampf(love + amount, 0.15, 1.0)
func lose(amount: float) -> void: patience = clampf(patience - amount, 0.0, 1.0)


## 0 patient .. 1 cross. A lot of love makes it milder.
func cross() -> float: return clampf(1.0 - patience - (love - 0.5) * 0.4, 0.0, 1.0)


func walk_style() -> StringName:
	var h := hour()
	if scene and scene.level >= REACT and patience < 0.35: return &"hurry"
	if h < 6.6 or h > 22.2: return &"tired"
	return &"walk"


# =====================================================================  choosing

## A scene of another module, for want(name, level, about). run gets the MindScene and may wait: func lift(s: MindScene) -> void. It can be called before there is a Robin, best in a boot step.
## Every step of the MindScene ends at once when the scene is broken off. Before anything else that changes the world: if s.over: return. Own words: await s.wait(s.human.say("What did you EAT?", &"surprised")).
static func add_scene(called: StringName, run: Callable) -> void:
	var old: Callable = World.scenes.get(called, Callable())
	if old.is_valid() and old != run or _is_own(called):
		push_error("Robin has a scene %s already" % called)
		return
	World.scenes[called] = run


## Scenes that Robin has from birth are functions of these.
static func _is_own(called: StringName) -> bool:
	for s: Script in [MindSlapstick, MindEvents, MindActs, MindChores, MindDay]:
		for m: Dictionary in s.get_script_method_list(): if m.name == called: return true
	return false


## Asks for a scene. It plays as soon as nothing of the same or a higher level plays, and is forgotten after some seconds.
func want(what: StringName, level: int, about: Variant = null, seconds := 5.0) -> void:
	if scene and (scene.id == what and level <= scene.level or level <= SMALL and scene.id in FIRM): return
	for w in _wants:
		if w.id == what: return
	_wants.append({"id": what, "level": level, "about": about, "until": time + seconds})
	if scene == null or level > scene.level: _wake = true


func _choose() -> void:
	var best := {}
	for k in range(_wants.size() - 1, -1, -1):
		var w := _wants[k]
		if time > w.until: _wants.remove_at(k)
		elif best.is_empty() or w.level > best.level: best = w
	if not best.is_empty() and (scene == null or best.level > scene.level):
		_wants.erase(best)
		_start(best.id, best.level, best.about)
		return
	if scene and scene.level > DAY: return
	if not human.motion.face.asleep and time > _hold:
		var f := senses.next_finding()
		if not f.is_empty():
			_start(chores.name_of(f), CHORE, f)
			return
	if scene == null and has_day and time > _hold: _go_on()


func _start(what: StringName, level: int, about: Variant) -> void:
	_cancel()
	var s := MindScene.new(self, what, level, about)
	s.again = level == DAY and _again            # before it runs: a parcel that was delivered does not come twice
	scene = s
	if World.args.has("trace"): print("    %6.1f  %s, level %d, patience %.2f, love %.2f" % [time, what, level, patience, love])
	played[what] = int(played.get(what, 0)) + 1
	human.look(null)
	human.mood(&"rest")
	human.sleep(false)
	human.stop_play()
	things.clear()
	if not human.hands.cat_on_arm and human.hands.broom == null:
		for side: String in ["l", "r"]:
			if human.held(side) == null: human.let_go(side)
	if level > DAY: activity = what
	_run(s)


func _run(s: MindScene) -> void:
	var from: Object = slapstick if s.id in MindSlapstick.ALL else events if s.id in MindEvents.ALL else day if s.level == DAY else chores if s.level == CHORE else acts
	if World.scenes.has(s.id):
		var run: Callable = World.scenes[s.id]
		if run.is_valid(): await run.call(s)     # not valid: its module is gone
	else: await from.call(s.id, s)
	if scene != s: return
	if World.args.has("trace"): print("    %6.1f  %s ends%s" % [time, s.id, ", the last order was lost" if s.lost else ""])
	scene = null
	s.over = true
	if s.level > DAY:
		_hold = time + 0.4
		_again = true                            # back to where Robin was
	if s.level == CHORE and s.about is Dictionary:
		s.about.tries += 1
		s.about.later = time + 4.0
	if s.level == DAY: _seat_done = true
	_wake = true


func _cancel() -> void:
	if scene == null: return
	var s := scene
	scene = null
	s.over = true
	if s.level == DAY: _again = true
	beat.emit()                                  # everything that waits comes to its end now


## Robin never gets stuck: a scene that lasts too long ends, and a trip that does not move is given up.
func _watch(dt: float) -> void:
	if scene == null: return
	if scene.level > DAY and scene.age() > scene.most or World.scenes.has(scene.id) and not (World.scenes[scene.id] as Callable).is_valid():       # its module went away in the middle: nobody would end it
		_cancel()
		human.stop()
		return
	if human.global_position.distance_to(_stood_at) > 0.05 or human.trip == null:
		_stood_at = human.global_position
		_stood = 0.0
		return
	_stood += dt
	if _stood < 16.0: return
	_stood = 0.0
	print("mind: Robin was stuck at %s in %s" % [human.global_position.snappedf(0.01), scene.id])
	scene.lost = true
	human.stop()


# =====================================================================  the day

func hour() -> float: return World.clock.hour if World.clock else 12.0


## A new life or an old one was opened in the title, and the clock went back: the day of Robin begins again at its hour. Else they would hurry through all rows until it fits.
func _clock_back() -> void:
	var h := hour()
	var by := MindDay.ahead(_hour, h)
	_hour = h
	if by < 12.0 or by > 23.99 or row < 0: return
	_cancel()
	_wants.clear()
	human.stop()
	row = -1
	_again = false
	_seat_done = false
	_tries = 0
	_hold = 0.0
	_wear = "pyjama"                             # what they wear at this hour: the last change before it
	for r: Array in MindDay.ROWS: if r[3] != "" and r[0] <= h: _wear = r[3]
	wear_now()


## Goes on with the day: the same row again when it was broken off, else the next one when its hour has come.
func _go_on() -> void:
	var due := MindDay.wanted(hour())
	var fresh := row < 0
	if fresh: row = MindDay.due(hour())
	elif row == (due + 1) % MindDay.ROWS.size(): due = row          # they have set off already, and then the clock became slower
	if not fresh and row != due and (_seat_done or reached.get(row, false) or _tries > 1 or not MindDay.ROWS[row][2] in MUST or World.clock.speed > 2.5):          # food, the parcel and the like are not lost when they were broken off on the way
		var late := MindDay.ahead(MindDay.ROWS[(row + 1) % MindDay.ROWS.size()][0], hour())
		var next := (row + 1) % MindDay.ROWS.size()
		_again = false
		var flew := late > 0.75 and late < 23.4                          # a nap of the cat: Robin does not do everything that they missed
		if next != due:
			while next != due and (flew or not MindDay.ROWS[next][2] in MUST):          # and nobody walks to the sink to leave it again at once
				day.skip(next)
				if MindDay.ROWS[next][3] != "": _wear = MindDay.ROWS[next][3]
				skipped += 1
				next = (next + 1) % MindDay.ROWS.size()
		row = next
		_tries = 0
	elif _seat_done and row == due:
		if World.clock and World.clock.running: human.look(null)
		if not _again: return                    # done with this one, and the next one has not begun
	_seat_done = false
	_tries += 1
	var r: Array = MindDay.ROWS[row]
	if r[3] != "": _wear = r[3]
	activity = MindDay.NAMES.get(r[2], r[1])
	_jump(r[1], fresh)
	reached[row] = false
	_start(r[2], DAY, null)
	_again = false


## True as long as a row of the day goes on.
func stays(s: MindScene) -> bool:
	s.lasts = true
	return not s.over and stays_now()


## Hours until Robin has to set off for the next part of the day.
func free_for() -> float:
	if row < 0: return 0.0
	var left := MindDay.ahead(hour(), MindDay.ROWS[(row + 1) % MindDay.ROWS.size()][0]) - MindDay.lead(row)
	return left if left < 20.0 else 0.0


func stays_now() -> bool:
	var from: float = MindDay.ROWS[row][0]
	var next: float = MindDay.ROWS[(row + 1) % MindDay.ROWS.size()][0]
	var early := MindDay.ahead(hour(), from)     # they have set off in time, so the hour of this row may still come
	return early < 0.6 or MindDay.ahead(from, hour()) < MindDay.ahead(from, next) - MindDay.lead(row)


## When Robin is late and nobody looks, they are simply there already.
func _jump(station: StringName, at_start: bool) -> void:
	if not Plan.stations.has(station) or human.map == null: return
	var p := human.stand_place(station)
	var to := human.map.near(p[0])
	if to == Vector3.INF or human.global_position.distance_to(to) < 1.0: return
	var fast := World.clock != null and World.clock.speed > 2.5
	var late := MindDay.ahead(MindDay.ROWS[row][0], hour())
	if not at_start and not fast and (late < 0.35 or late > 12.0): return
	if human.hands.cat_on_arm or not unseen(human.global_position) or not unseen(to): return
	human.teleport(Vector3(p[0].x, 0.0, p[0].z) if human.map.can_stand(p[0]) or p[2] else to, p[1] if p[1] != INF else human.yaw)
	wear_now()


func wear_now() -> void:
	if _wear == "" or human.body.outfit == _wear: return
	human.body.wear(_wear)
	human.body.glasses = _wear != "pyjama"


## Nobody can see this place on the floor or a person who stands there.
func unseen(p: Vector3) -> bool:
	var cam := World.cam
	if cam == null or not cam.is_inside_tree(): return true
	var eye := cam.global_position
	for y: float in [0.2, 0.9, 1.6]:
		var q := Vector3(p.x, y, p.z)
		if eye.distance_to(q) < 1.5: return false
		if not cam.is_position_in_frustum(q): continue
		if World.ray(eye, q, World.L_WORLD | World.L_FURNITURE, [human.solid.get_rid()]).is_empty(): return false
	return true


# =====================================================================  what the senses tell

func on_cat_seen(after: float) -> void: acts.on_cat_seen(after)
func on_noise(pos: Vector3, loud: float, kind: StringName, source: Node) -> void: acts.on_noise(pos, loud, kind, source)
func on_meow(kind: StringName, pos: Vector3, loud: float) -> void: acts.on_meow(kind, pos, loud)
func on_mischief(kind: StringName, what: Node, points: int, pos: Vector3, known: bool, saw_it: bool) -> void: acts.on_mischief(kind, what, points, pos, known, saw_it)
func on_found(f: Dictionary) -> void: acts.on_found(f)


func on_cute(kind: StringName, _pos: Vector3, amount: float, noticed: bool) -> void:
	if not noticed: return
	gain(amount * 0.06)
	acts.on_cute(kind, amount)


# =====================================================================  helpers for the scenes

## True at most once in so many seconds.
func cool(what: StringName, seconds: float) -> bool:
	if time - float(_last.get(what, -1000.0)) < seconds: return false
	_last[what] = time
	return true


## Chooses one of [name, weight], but none of the last two.
func one_of(list: Array) -> StringName:
	var all := 0.0
	var free := list.filter(func(e: Array) -> bool: return e[1] > 0.0 and not _recent.has(e[0]))
	if free.is_empty(): free = list
	for e: Array in free: all += e[1]
	var r := randf() * all
	var got: StringName = free[-1][0]
	for e: Array in free:
		r -= e[1]
		if r <= 0.0:
			got = e[0]
			break
	_recent.append(got)
	if _recent.size() > 2: _recent.pop_front()
	return got


## Says a line that fits the situation and the feelings. Returns the seconds that it takes.
func speak(situation: StringName) -> float:
	var l := MindWords.pick(situation, cross(), love, cat_name)
	if company.is_valid(): l = company.call(situation, l)
	return human.say(l[1], l[0])


## The bowl of the cat: &"eat" or &"drink".
func bowl(what: StringName) -> Uses.Bowl:
	var n := get_tree().get_first_node_in_group(&"food_bowl" if what == &"eat" else &"water_bowl")
	return n.get_node_or_null(^"Use") as Uses.Bowl if n else null


## A free place on the floor at this distance from a point, looking at it, with a free line to it. Transform3D or null.
func place_before(point: Vector3, gap: float) -> Variant:
	if human.map == null: return null
	var best: Variant = null
	var least := INF
	var room := Plan.room_at(point)
	for ring in 4:
		for k in 16:
			var far := gap + 0.12 * ring
			var q := Vector3(point.x, 0.0, point.z) + Vector3(far, 0.0, 0.0).rotated(Vector3.UP, TAU * k / 16.0)
			if not human.map.can_stand(q): continue
			if Plan.room_at(q) != room and room != &"outside": continue
			var score := q.distance_to(human.global_position) * 0.3 + ring * 0.25 + maxf(0.28 - human.map.room(q), 0.0) * 2.0
			if score >= least: continue
			var hit := World.ray(q + Vector3.UP * 1.4, point + Vector3.UP * 0.12, World.L_WORLD)
			if not hit.is_empty() and hit.position.distance_to(point) > 0.4: continue
			least = score
			best = Transform3D(Basis(Vector3.UP, atan2(q.x - point.x, q.z - point.z)), q)
	return best


## A free place on a table or a counter near Robin where a thing can stand, near its edge. Vector3 or null.
func surface_near(p: Prop) -> Variant:
	var half := p.look.box.size * 0.5
	for far: float in [0.42, 0.52, 0.62]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4]:
			var way := (-human.global_basis.z).rotated(Vector3.UP, turn)
			var from := human.global_position + way * far + Vector3.UP * 1.25
			var hit := World.ray(from, from + Vector3.DOWN * 0.95, World.L_FURNITURE | World.L_PROPS | World.L_CAT)
			if hit.is_empty() or hit.collider is Prop or hit.collider is Cat or (hit.normal as Vector3).y < 0.95: continue
			var free := true
			for other in Props.near(hit.position, maxf(half.x, half.z) + 0.07):
				if other != p: free = false
			if free: return hit.position
	return null

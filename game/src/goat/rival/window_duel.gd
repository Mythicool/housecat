class_name WindowDuel
extends Node
## The duel at the windows. Once a day Maple comes through the snow, sits on a window box and thinks that this is its house. Three meows at one of the five windows call it at any time.
## Nose to nose (StareDown) whoever looks away has lost the window. Then Maple runs round the house to the next one, and Smokey has to be on the sill there first. Three windows of five are the house.
##   flop            peace. It sits down and looks pleased
##   thunder meow    the snow of the window falls on its head, and that window is won
## When Smokey goes out, Maple is needed on the lawn (GardenDuel), so it leaves the window at once: there is only one of it.
##   WindowDuel.now   visit(window)   end()   is_on()   phase   mine   theirs   stare   by_itself (false: it comes only when it is called, as in the old tests)

enum { NONE, COMES, WAITS, CONTEST, BREAK, RACE, TRUCE, SINGS, LEAVES }

const FIRST_TO := 3
const CALLS := 3                 ## meows
const WITHIN := 6.0              ## seconds
const PATIENCE := 80.0           ## it looks in for so long when nobody comes
const CLAIM := 8.0               ## seconds at a window until it is its own
## Seconds that Maple takes from this window to the next one of the list. A bot with the keys needs 10.4, 9.7, 10.0, 8.6 and 6.1 inside of the house (t_rival, race), and it may start a second earlier.
const RUN := {&"living_south": 9.6, &"bedroom_south": 9.2, &"office_east": 10.0, &"kitchen_west": 7.4, &"living_west": 6.4}
const CALLED := {&"living_south": "living room window", &"bedroom_south": "bedroom window", &"office_east": "office window", &"kitchen_west": "kitchen window", &"living_west": "window over the radiator"}

static var now: WindowDuel

var cat: Cat
var maple := WindowCat.new()
var stare := StareDown.new(self)
var phase := NONE
var mine := 0                    ## windows of today
var theirs := 0
var by_itself := true
var day := 0                     ## the last day that has had its duel
var won := false                 ## and the house was mine
var wins := 0
var losses := 0
var truces := 0
var cost_usec := 0
var _cue := DuelCue.new()
var _t := 0.0                    ## seconds of this phase
var _here := 0.0
var _away := 0.0
var _tap := 0.0
var _hour := 11
var _asked: StringName = &""     ## a window from where it was called
var _calls: Array[float] = []
var _last := false               ## the last window was mine
var _bold := -9.0                ## when the player has hissed or slapped, for the one that lands
var _robin := false              ## has been asked
var _helped := false             ## and has won a window
var _told := false               ## how one greets somebody who comes too late
var _lump: MeshInstance3D


func _init() -> void:
	name = "WindowDuel"
	now = self
	process_physics_priority = -20                   # before the cat and its paw read the keys
	process_priority = -13                           # before WindowCat
	by_itself = not World.is_test or World.args.has("rival")


func _ready() -> void:
	cat = World.cat
	add_child(maple)
	maple.there.connect(_there)
	maple.gone.connect(_over)
	maple.up_again.connect(_onward)
	(cat.get_node("Paw") as CatPaw).swatted.connect(func(what: Node, _at: Vector3) -> void: if phase == CONTEST: stare.swatted(what))
	Bus.cat_meowed.connect(_meow)
	Bus.spells_end.connect(func(why: StringName) -> void:
		# A visible neighbour walks home while Smokey's eyelids close.
		if why == &"sleep" and maple.shown and phase in [WAITS, CONTEST, BREAK, TRUCE, SINGS]: _leave()
		elif why != &"paused": end())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": end())
	Bus.morning.connect(func(_d: int) -> void: _hour = randi_range(9, 14))
	Bus.hour_passed.connect(_hours)
	if World.sim: (World.sim as Sim).keepers["rival"] = self
	_run(false)


func _exit_tree() -> void:
	_cue.clear()
	if now == self: now = null


# --- the saved life ---

func pack() -> Dictionary: return {"day": day, "won": won, "wins": wins, "losses": losses, "truces": truces, "sung": Choir.now.sung if Choir.now else 0}


func unpack(d: Dictionary) -> void:
	end()
	day = int(d.get("day", 0))
	won = bool(d.get("won", false))
	wins = int(d.get("wins", 0))
	losses = int(d.get("losses", 0))
	truces = int(d.get("truces", 0))
	if Choir.now:
		Choir.now.end()
		Choir.now.sung = int(d.get("sung", 0))


# =====================================================================  when it comes

func is_on() -> bool: return phase != NONE
func today() -> int: return World.clock.day if World.clock else 1
func is_at() -> bool: return cat.mode != Cat.Mode.CARRIED and RivalWay.is_at(maple.window, cat.global_position)


## Smokey is out on the snow. Then Maple belongs to the lawn.
func is_out() -> bool:
	var p := cat.global_position
	return p.z > Porch.Z0 - 0.12 or not Plan.BOUNDS.grow(0.3).has_point(Vector2(p.x, p.z))


static func lawn() -> GardenDuel: return World.stage.get_node_or_null(^"GardenDuel") as GardenDuel


func may_come() -> bool:
	var g := lawn()
	return phase == NONE and World.state == &"playing" and not is_out() and (g == null or g.rival == null) and cat.pose != &"sleep"


func _hours(h: int, _d: int) -> void:
	if by_itself and h >= _hour and h <= 17 and day != today() and may_come(): visit(nearest())


## The window of the room where the cat is, else the big one of the living room.
func nearest() -> StringName:
	var p := Vector2(cat.global_position.x, cat.global_position.z)
	for w: StringName in [&"living_south", &"bedroom_south", &"office_east", &"kitchen_west"]:
		var in_room := RivalWay.before(w, -0.5, 0.0)
		for r: Rect2 in Plan.ROOMS.values(): if r.has_point(p) and r.has_point(Vector2(in_room.x, in_room.z)): return w
	return &"living_south"


func visit(w: StringName, seconds := 8.0) -> void:
	if phase != NONE: return
	mine = 0
	theirs = 0
	_robin = false
	_helped = false
	_asked = &""
	_calls.clear()
	_to(COMES)
	maple.come(w, seconds)
	_run(true)


## It is over in this picture, and nothing of it stays.
func end() -> void:
	_cue.clear()
	if is_instance_valid(_lump): _lump.queue_free()
	_calls.clear()
	_asked = &""
	if phase == NONE: return
	stare.stop()
	phase = NONE
	stare.view.drop()
	maple.vanish()
	_run(false)


# --- the choir (Choir) ---

## Four meows: it comes to sing, not to fight.
func sing(w: StringName) -> void:
	_asked = &""
	if phase in [WAITS, TRUCE]:
		stare.stop()
		_cue.clear()
		_to(SINGS)
		maple.c.motion.purring = 0.0
		maple.c.act(&"sit")
		maple.c.mood(0.8, 0.0, 0.0)
	elif phase == NONE and w in RivalWay.WINDOWS and may_come(): visit(w, 9.0)


func sings() -> bool: return phase == SINGS


func sing_note(tones: float, long: float) -> void:
	maple.c.look_to(maple.at() - maple.into() * 0.4 + Vector3.UP * 1.1)          # one sings to the sky
	maple.c.speak(clampf(long, 0.5, 1.8))
	Sfx.play(&"choir_long" if long > 1.2 else &"choir_note", maple.pane() - maple.into() * 0.12, 5.0, pow(2.0, tones / 12.0))
	if long > 1.5: maple.fog(maple.pane_at(maple.c.nose() - Vector3.UP * 0.05, -0.02), 0.45, 0.06)


func sung() -> void: if phase in [SINGS, COMES]: _leave()


func _over() -> void:
	phase = NONE
	_cue.clear()
	_run(_asked != &"")


func _meow(kind: StringName, _at: Vector3) -> void:
	_bold = World._time
	if kind == &"thunder" and phase in [WAITS, CONTEST, TRUCE] and is_at():
		_snow_falls()
		return
	if phase != NONE or not may_come() or not Input.is_action_pressed(&"meow"): return         # a hungry Smokey meows by itself, that is no call
	var w := RivalWay.at_any(cat.global_position)
	if w == &"": return
	_calls.append(World._time)
	while World._time - _calls[0] > WITHIN: _calls.pop_front()
	if _calls.size() != CALLS: return
	var far := RivalWay.before(w, 5.5, 0.4)          # behind the fence somebody has heard it
	if won and day == today():
		Sfx.play(&"meow_protest", far, 4.0, 0.84)
		Bus.thought.emit("It does not come. Today this house is mine.", 3.0)
		return
	Sfx.play(&"meow_question", far, 6.0, 0.86)
	_asked = w
	_t = 0.0
	_run(true)


## Three meows, and no fourth after them: that would be a choir.
func _called() -> void:
	if _asked != &"" and _t < 2.2: return
	var w := _asked
	_asked = &""
	if w != &"" and may_come(): visit(w, 7.0)
	else: _run(false)


# =====================================================================  every tick

func _to(what: int) -> void:
	phase = what
	_t = 0.0
	_here = 0.0
	_away = 0.0


func score() -> String: return "Me  %d  -  %d  Maple" % [mine, theirs]
func say(words: String, action := "") -> void: _cue.show(words, action, score())


func _run(on: bool) -> void:
	set_physics_process(on)
	set_process(on)


## The cats of the lawn appear in a tick of the physics. No picture may show Maple twice.
func _process(_dt: float) -> void:
	if phase != NONE and is_out(): _to_the_lawn()


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_t += dt
	if phase == NONE: _called()
	elif not is_out():
		if Input.is_action_just_pressed(&"paw"): _bold = World._time
		match phase:
			WAITS: _wait(dt)
			CONTEST:
				if _flopped(): pass
				else:
					var how := stare.tick(dt)
					if how != 0: _decide(how > 0, stare.words)
			BREAK: if _t > (1.0 if _last else 1.5): _onward()
			TRUCE: _peace(dt)
			SINGS: if is_at() and maple.is_settled(): maple.sit_beside(cat)
			COMES, RACE:
				if is_at():
					maple.sit_beside(cat)
					if phase == RACE and not _told and maple.doing == WindowCat.RUNS:
						_told = true
						say("First! Hiss when it lands.", "meow")
				if _t > 40.0: end()                      # it has got lost. That must not happen
	cost_usec = Time.get_ticks_usec() - t0


func _there(w: StringName) -> void:
	Sfx.play(&"land_snow", RivalWay.before(w, 0.3, RivalWay.sill(w)), 6.0, 0.9)
	maple.c.look_to(cat)
	if phase == RACE and is_at():
		_first()
		return
	if Choir.now and Choir.now.is_on():
		_to(SINGS)
		maple.c.mood(0.8, 0.0, 0.0)
		return
	_to(WAITS)
	_tap = 1.6
	if mine + theirs > 0:
		maple.c.mood(0.8, 0.0, 0.1)
		say("It sits at the %s!" % CALLED[w])
	else:
		maple.c.mood(0.2, 0.0, 0.5)
		if not is_at(): Bus.thought.emit("Somebody sits at the %s. At MY window." % CALLED[w], 4.0)


## It looks in, and it knocks, so that one knows where it is.
func _wait(dt: float) -> void:
	var late := mine + theirs > 0
	_tap -= dt
	if _tap <= 0.0:
		_tap = randf_range(3.6, 6.5)
		maple.knock()
		if randf() < 0.6: maple.voice(&"meow_demand", 0.8)
	if is_at():
		if _flopped(): return
		_here += dt
		if maple.is_settled(): maple.sit_beside(cat)
		if _here > 0.5 and maple.is_settled() and stare._faces() and cat.listening():
			_to(CONTEST)
			stare.begin(0.75 if late else 1.0, not late)
			if not _robin: _call_robin()
		# Turning away on the sill cannot keep the visit alive forever.
		if _here < CLAIM: return
	else: _here = 0.0
	if late and _t > CLAIM:
		theirs += 1
		_last = false
		maple.c.mood(1.0, 0.0, 0.0)
		maple.voice(&"meow_happy", 0.7)
		if theirs >= FIRST_TO: _finish(false)
		else:
			say("Now the %s is its own." % CALLED[maple.window])
			_to(BREAK)
	elif not late and _t > PATIENCE:
		day = today()
		won = false
		_leave("It has looked in for a long time.")


# =====================================================================  won and lost

func _decide(me: bool, words: String) -> void:
	_last = me
	stare.stop()
	var aside := maple.into().cross(Vector3.UP) * 2.0
	if me:
		mine += 1
		maple.c.act(&"")
		maple.c.mood(0.0, 1.0, 0.0)
		maple.c.look_to(maple.at() + aside + Vector3.UP * 0.1)
		maple.voice(&"meow_protest", 0.6)
	else:
		theirs += 1
		maple.c.act(&"groom")
		maple.c.mood(1.0, 0.0, 0.0)
		maple.c.look_to(null)
		maple.voice(&"meow_trill", 0.4)
		if is_at() and cat.attention == null:        # Smokey looks aside, for a moment
			var there := cat.global_position + aside + Vector3.UP * 0.15
			cat.attention = there
			get_tree().create_timer(1.3, false).timeout.connect(func() -> void: if cat.attention is Vector3 and cat.attention == there: cat.attention = null)
	if mine >= FIRST_TO: _finish(true)
	elif theirs >= FIRST_TO: _finish(false)
	else:
		say(words)
		_to(BREAK)


## The next window. The way there is as long for it as it is for Smokey inside of the house, a little longer when Smokey is behind.
func _onward() -> void:
	if phase == LEAVES: maple.leave(9.0)
	if not phase in [BREAK, RACE]: return
	var from := maple.window
	var w := RivalWay.WINDOWS[(RivalWay.WINDOWS.find(from) + 1) % RivalWay.WINDOWS.size()]
	_to(RACE)
	_told = false
	maple.voice(&"meow_chirp", 0.3)
	maple.c.mood(0.3, 0.2, 0.2)
	maple.run(w, float(RUN[from]) * clampf(1.0 + 0.06 * (theirs - mine) - 0.012 * mini(wins, 6), 0.82, 1.15))
	say("Quick! To the %s!" % CALLED[w])


## Smokey is there already. It lands, looks up, and wishes it had not come.
func _first() -> void:
	mine += 1
	_last = true
	_to(RACE)
	maple.c.act(&"arch")
	maple.c.mood(0.0, 1.0, 0.0)
	maple.c.hiss(0.5)
	Sfx.play(&"meow_yowl", maple.pane(), 3.0, 1.05)
	var boo := World._time - _bold < 0.8
	Toys.trick(&"occupied", "Occupied! Boo!" if boo else "Occupied!", 25 if boo else 15, cat.global_position)
	get_tree().create_timer(0.38, false).timeout.connect(_falls)
	if mine >= FIRST_TO: _finish(true)
	else: say("First! It did not expect that.")


func _falls() -> void:
	if phase == NONE: return
	maple.tumble(true)
	Sfx.play(&"snow_burst", RivalWay.foot(maple.window), 5.0, 0.9)


func _finish(me: bool) -> void:
	day = today()
	won = me
	stare.stop()
	if me:
		wins += 1
		Toys.trick(&"duel", "Property line", 60, cat.global_position)
		Bus.thought.emit("Mine.", 4.0)
		say("The house is mine for today.")
	else:
		losses += 1
		Bus.thought.emit("It may have the windows. I have the heating.", 4.0)
		say("Today it has won.")
	var falls := me and phase == RACE                # this window was taken without a fight: it lies in the snow in a moment, and goes home from there
	_to(LEAVES)
	get_tree().create_timer(3.2, false).timeout.connect(func() -> void: if phase in [LEAVES, NONE]: _cue.clear())
	if not falls: get_tree().create_timer(1.4 if me else 3.0, false).timeout.connect(func() -> void: if phase == LEAVES: maple.leave(9.0))


func _leave(words := "") -> void:
	stare.stop()
	_cue.clear()
	if words != "": Bus.thought.emit(words, 3.5)
	_to(LEAVES)
	maple.leave(10.0)


## Smokey goes out: it is wanted there. The Maple of the lawn begins where this one ends.
func _to_the_lawn() -> void:
	var g := lawn()
	if g == null or g.rival == null:
		if phase != LEAVES: _leave()
		return
	var at := maple.at()
	var yaw := maple.c.yaw
	var seen := maple.shown
	end()
	for one: SecondCat in [g.rival, g.watcher]:
		# Only a cat south of the fences and porch can join this lawn directly.
		if at.z < Porch.Z0 or at.x < Porch.X1 and at.z < Porch.Z1: continue
		if not is_instance_valid(one): continue
		if not seen or not String(one.name).begins_with(GardenRivals.NAMES[0]): continue
		var to := one.at
		var walk := func(_p: Vector3) -> void:
			if is_instance_valid(one): one.go([to] if at.x < Porch.X1 else [RivalWay.on_snow(Vector2(one.at.x, 7.75)), to], 3.4)
		one.put(at, yaw)
		if at.y > RivalWay.snow(at.x, at.z) + 0.3:
			one.landed.connect(walk, CONNECT_ONE_SHOT)
			one.jump_to(RivalWay.on_snow(Vector2(at.x, 6.9)), 0.1, 0.1)
		else: walk.call(at)


# =====================================================================  peace, snow from above, and Robin

func _flopped() -> bool:
	if cat.mode != Cat.Mode.FLOP: return false
	stare.stop()
	truces += 1
	day = today()
	won = false
	_to(TRUCE)
	maple.c.mood(1.0, 0.0, 0.0)
	maple.c.act(&"sit")
	maple.c.look_to(cat)
	maple.c.motion.purring = 1.0
	maple.voice(&"meow_trill", 0.4)
	Toys.trick(&"truce", "Peace talks", 20, cat.global_position)
	Bus.cute.emit(&"truce", cat.global_position, 0.5)
	_cue.show("It sits down. It looks pleased.")
	return true


func _peace(dt: float) -> void:
	if _t > 3.0 and _t - dt <= 3.0: _cue.clear()
	if _t > 4.0 and _t - dt <= 4.0: maple.c.act(&"loaf")
	_away = 0.0 if is_at() else _away + dt
	if _away > 7.0 or _t > 70.0: _leave("Same time tomorrow." if _t > 12.0 else "")


func _snow_falls() -> void:
	stare.stop()
	var head := maple.c.nose() + Vector3.UP * 0.05 if maple.shown else maple.pane()
	var from := Vector3(head.x, float(Plan.OPENINGS[maple.window].head) - 0.1, head.z)
	if is_instance_valid(_lump): _lump.queue_free()
	_lump = MeshInstance3D.new()
	var k := Kit.new()
	for p: Vector4 in [Vector4(0, 0, 0, 0.13), Vector4(0.09, -0.01, 0.02, 0.09), Vector4(-0.10, 0.0, -0.02, 0.10)]:
		k.sphere(Vector3(p.w, p.w * 0.6, p.w * 0.8), Vector3(p.x, p.y, p.z), PorchMake.snow(), 12)
	_lump.mesh = k.mesh()
	add_child(_lump)
	_lump.global_position = from
	Sfx.play(&"snow_slide", from, 14.0, 1.2)
	mine += 1
	_last = true
	_to(RACE)
	var fall := create_tween()
	fall.tween_property(_lump, "global_position", head, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(func() -> void:
		_lump.queue_free()
		if phase == NONE: return
		maple.c.body.powder = 1.0
		if World.props: Grains.burst(&"snow", head, 70, 1.0)
		Sfx.play(&"snow_burst", head, 6.0, 0.85)
		Toys.trick(&"avalanche", "Snow from above", 30, head)
		_falls())
	if mine >= FIRST_TO: _finish(true)
	else: say("The snow was on my side.")


## Robin comes to the window, too, and leaves the table alone (RivalScenes).
func _call_robin() -> void:
	_robin = true
	var h := World.human as Human
	if h == null or h.mind == null or h.motion.face.asleep: return
	h.mind.want(&"rival_shoo", HumanMind.REACT, self, 5.0)


## Robin has clapped at this window. In a contest it winces, and the contest goes on. Where Smokey is missing it runs once, and that window counts. After that it is not impressed any more.
func shooed() -> bool:
	if maple.doing != WindowCat.SITS: return false
	if phase == CONTEST:
		stare.hers -= 0.30
		stare._winces()
		say("Robin claps. It winces.")
		return true
	if phase != WAITS or _helped: return false
	_helped = true
	_decide(true, "Robin has chased it away. That counts.")
	return true

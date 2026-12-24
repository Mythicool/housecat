class_name Needs
extends Node
## What the cat wants: every need goes from 0 (fine) to 1 (unbearable) in some hours of the game. Nothing kills, but a cat that is ignored gets odd, and that is the joke.
## take(need, amount) comes from the things to use, see Interact.give: food water claws litter comfort. A sleeping cat makes time fly.

const RATE := {&"hunger": 0.10, &"thirst": 0.12, &"sleep": 0.075, &"litter": 0.05, &"coat": 0.055, &"claws": 0.07, &"play": 0.10, &"warmth": 0.06}         ## per hour of the game
const FAST := 24.0               ## the clock runs this much faster while the cat sleeps
const WORDS := {
	&"hunger": ["The bowl has a hole in the middle. You can see the bottom.", "You have not eaten since lunch. Or before lunch. Who knows.", "Starving. It has been two hours.", "Robin forgets the important things."],
	&"thirst": ["The water in the bowl is from today. You want the water in the glass.", "Somewhere a tap is dripping. For you.", "Dry nose. Dry humour."],
	&"sleep": ["You have been awake for almost an hour.", "Everything soft looks at you.", "One eye is already asleep."],
	&"litter": ["You have to go to your office.", "It is time to dig.", "Think of deserts."],
	&"coat": ["There is a hair out of place. All of them.", "You look like the sofa.", "A cat washes when it does not know what to do. Or now."],
	&"claws": ["Your claws itch. The sofa is looking at you.", "Something needs to be scratched. Anything.", "The post is allowed. The sofa is better."],
	&"play": ["Everything that does not move is boring. Make it move.", "Too much energy, too little chaos.", "Your bottom begins to wiggle by itself."],
	&"warmth": ["Your paws are cold. The laptop is warm.", "The sun has moved. Without asking.", "Somewhere in this house is a warm towel."],
}

var cat: Cat
var value := {&"hunger": 0.35, &"thirst": 0.30, &"sleep": 0.15, &"litter": 0.30, &"coat": 0.25, &"claws": 0.35, &"play": 0.40, &"warmth": 0.20}
var napping := false
var nap_hours := 0.0             ## how long this nap is
var frozen := false              ## nothing changes (tests)
var _told := {}
var _odd := {}                   ## seconds until an ignored need does something again
var _wait := 0.0
var _speed := 1.0


func _ready() -> void:
	cat = World.cat as Cat
	Bus.cat_did.connect(_did)
	Bus.spilled.connect(func(_k: StringName, at: Vector3, _l: float, _c: bool) -> void:
		if cat and at.distance_to(cat.global_position) < 0.7: add(&"coat", 0.15))


func add(need: StringName, by: float) -> void:
	var was: float = value[need]
	value[need] = clampf(was + by, 0.0, 1.0)
	if int(was * 20.0) != int(float(value[need]) * 20.0): Bus.need_changed.emit(need, value[need])
	if value[need] < 0.45: _told.erase(need)


func take(what: StringName, amount: float) -> void:
	match what:
		&"food":
			add(&"hunger", -amount)
			add(&"litter", amount * 0.18)
		&"water":
			add(&"thirst", -amount * 1.4)
			add(&"litter", amount * 0.18)
		&"claws": add(&"claws", -amount)
		&"litter": add(&"litter", -amount)
		&"comfort":
			add(&"warmth", -amount * 1.5)
			add(&"sleep", -amount * 0.2)


func _did(verb: StringName, _what: Node) -> void:
	match verb:
		&"pounce_hit": add(&"play", -0.22)
		&"pounce", &"wall_kick", &"ride", &"piano": add(&"play", -0.08)
		&"climb", &"carry": add(&"play", -0.05)
		&"scratch": add(&"play", -0.03)


func _physics_process(dt: float) -> void:
	if cat == null or World.state != &"playing": return
	_nap(dt)
	_wait -= dt
	if _wait > 0.0 or frozen: return
	_wait += 0.25
	_live(0.25)


## Every quarter of a second.
func _live(dt: float) -> void:
	var hours: float = dt / 60.0 * (World.clock.speed if World.clock else 1.0)
	var asleep := cat.pose == &"sleep"
	for n: StringName in RATE:
		var by: float = RATE[n] * hours
		if asleep: by *= {&"sleep": -5.5, &"play": 0.3, &"hunger": 0.7, &"thirst": 0.7, &"warmth": -2.0, &"coat": 0.3}.get(n, 0.6)
		add(n, by)
	if cat.pose == &"groom" and cat.pose_time > 1.0: add(&"coat", -0.045 * dt)
	if cat.is_warm(): add(&"warmth", -0.03 * dt)
	if cat.zooming: add(&"play", -0.03 * dt)
	elif absf(cat.speed) > 3.0: add(&"play", -0.006 * dt)
	if not cat.zooming:
		var still := cat.acts.is_still()
		cat.energy_burst = minf(cat.energy_burst + dt * ((1.0 / 40.0 if still else 1.0 / 170.0) * (1.0 + float(value[&"play"])) + (hours * 0.25 if asleep else 0.0)), 1.0)
	_feel(dt)
	_tell()
	_ignored(dt)


func _feel(dt: float) -> void:
	var worst := 0.0
	var sum := 0.0
	for n: StringName in value:
		worst = maxf(worst, value[n])
		sum += value[n]
	cat.pace = 1.0 - 0.20 * smoothstep(0.75, 1.0, value[&"sleep"])
	var m := cat.get_node_or_null("Motion") as CatMotion
	if m == null: return
	var ease := 1.0 - exp(-dt * 0.8)
	m.mood_happy = lerpf(m.mood_happy, clampf(0.85 - sum / value.size() * 1.1, 0.05, 0.8), ease)
	m.mood_playful = lerpf(m.mood_playful, smoothstep(0.5, 1.0, value[&"play"]) * (0.9 if value[&"sleep"] < 0.7 else 0.2), ease)
	m.mood_annoyed = lerpf(m.mood_annoyed, smoothstep(0.82, 1.0, worst) * 0.55, ease)


## A thought when a need begins to matter, one at a time.
func _tell() -> void:
	for n: StringName in value:
		if value[n] < 0.62 or _told.has(n): continue
		_told[n] = true
		var list: Array = WORDS[n]
		Bus.thought.emit(list[randi() % list.size()], 5.0)
		if n == &"hunger" or n == &"thirst": cat.meow(&"ask")
		return


## What happens when nobody listens to the body.
func _ignored(dt: float) -> void:
	if cat.pose == &"sleep": return
	for n: StringName in value:
		if value[n] < 0.995:
			_odd[n] = 12.0
			continue
		_odd[n] = float(_odd.get(n, 12.0)) - dt
		if _odd[n] > 0.0 or cat.is_busy() or cat.zooming or absf(cat.speed) > 1.5: continue
		_odd[n] = 75.0
		_go_odd(n)
		return


func _go_odd(n: StringName) -> void:
	match n:
		&"coat":
			_cough()
		&"litter":
			Spills.pour(&"tea", cat.global_transform * Vector3(0, 0.05, 0.12), 0.05, Vector3.ZERO, false)
			Bus.mischief.emit(&"accident", cat, 12, cat.global_position)
			add(&"litter", -0.8)
		&"sleep":
			Bus.thought.emit("You only close your eyes for a mo", 4.0)
			cat.acts.rest = &"sleep"
			Bus.cat_did.emit(&"sleep", cat.floor_body)              # the wishes want to know where
		&"play":
			Bus.thought.emit("Something is behind you. RUN.", 3.0)
			cat.energy_burst = 1.0
			cat.start_zoomies()
		&"hunger":
			Bus.thought.emit(["You are only fur and sorrow.", "Tell the others that you were brave.", "Even the plant looks tasty."][randi() % 3], 5.0)
			cat.meow(&"demand")
		&"thirst": Bus.thought.emit("Every glass in this house is now yours.", 5.0)
		&"claws": Bus.thought.emit("You are stuck to the carpet. Do something.", 5.0)
		&"warmth": Bus.thought.emit("You are an ice cream with ears.", 5.0)


## A hairball. Never on the tiles.
func _cough() -> void:
	cat.acts.rest = &"loaf"
	for i in 4:
		await get_tree().create_timer(0.55).timeout
		if not is_instance_valid(cat): return
		Sfx.play(&"gulp", cat.global_position + Vector3.UP * 0.15)
	var at := cat.global_transform * Vector3(0, 0.05, -0.30)
	Grains.burst(&"fluff", at, 16, 0.25, Color(0.34, 0.35, 0.39))
	Bus.mischief.emit(&"hairball", cat, 14, at)
	add(&"coat", -0.45)


## Time flies while the cat sleeps, and the eyes of the player fall shut a little.
func _nap(dt: float) -> void:
	var asleep := cat.pose == &"sleep" and cat.pose_time > 1.6
	if asleep and not napping:
		napping = true
		nap_hours = 0.0
	elif napping and not asleep:
		napping = false
		_woke()
	var want := FAST if napping and not (World.sim and World.sim.director.is_on(&"vet")) else 1.0        # with the box of the vet in the hall time does not fly
	var mine := napping or _speed > 1.0                 # else somebody else may have set the clock
	_speed = move_toward(_speed, want, dt * (9.0 if napping else 60.0))
	if mine and World.clock and World.clock.running: World.clock.speed = _speed
	if napping: nap_hours += dt / 60.0 * _speed
	var eyes: Variant = World.ui.get("eyes") if World.ui else null
	if eyes and World.state == &"playing" and (napping or _lids > 0.0):
		_lids = move_toward(_lids, 0.46 if napping else 0.0, dt * (0.16 if napping else 0.5))
		(eyes as Eyelids).amount = _lids
var _lids := 0.0


func _woke() -> void:
	if nap_hours < 0.6: return
	Bus.thought.emit(["%s. You have earned it.", "%s. That was not enough.", "%s. What year is it.", "%s. Somebody has moved the sun."][randi() % 4] % ("You slept for %d hours" % roundi(nap_hours) if nap_hours >= 1.5 else "You slept for an hour"), 5.0)

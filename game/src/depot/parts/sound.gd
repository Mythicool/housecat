extends Node3D
## One set of machines per visit. The line and the nearest cart follow the
## cat's route. The arm and pneumatic post carry their own motors.
const ORDER := 8
const Depot := preload("res://src/depot/depot.gd")
const Foley := preload("res://src/depot/sound/foley.gd")
const VoiceBox := preload("res://src/depot/voice.gd")
const TAKES := {
	&"depot_lid_shut": [&"crinkle_box", -3], &"depot_lid_burst": [&"tear_paper", -4],
	&"depot_box_slide": [&"crinkle_paper", -4], &"depot_box_bump": [&"thud_paper", -5],
	&"depot_van_stops": [&"robot_sad", -8], &"depot_belt_starts": [&"switch", -1],
	&"depot_stop": [&"switch", 4], &"depot_chute": [&"whoosh_flip", -2],
	&"depot_pusher": [&"robot_bump", -3], &"depot_jam": [&"crinkle_bag", 3],
	&"depot_spit": [&"label_stick", -1], &"depot_counter": [&"switch", 1],
	&"depot_tube": [&"whoosh_flip", 3], &"depot_pop": [&"boing_soft", -1],
	&"depot_splash": [&"crinkle_bag", 4], &"depot_domino": [&"thud_paper", 0],
	&"depot_ding": [&"doorbell", -3], &"depot_foam": [&"crinkle_bag", 1],
	&"depot_meow": [&"switch", -2], &"depot_horn": [&"robot_beep", 1],
	&"depot_vacuum": [&"whoosh_flip", 1], &"depot_whistle": [&"squeak", -3]
}
const TICK := 0.05
const MUTE := -100.0
var _hall: Node3D
var _belt: Node
var _arm: Node
var _tube: Node
var _movers: Node
var _roller := Node3D.new()
var _wheel := Node3D.new()
var _bed: Array[int] = []
var _servo := 0
var _cart := 0
var _air := 0
var _pa := 0
var _reply := 0.0
var _meow: StringName = &"meow_ask"
var _sample: Array = []
var _arm_at := Vector3.ZERO
var _motor := 0.0
var _phase := 0.0
var _ticker := 0.0
var _duck := 0.0
var _awake := false
var _ready_to_play := false
var _quiet := false
var _music: Music
var _trim: AudioEffectAmplify
var _tension := -1.0
var _from_cache := false


func at_home(depot: Node3D) -> void:
	_hall = depot
	add_child(_roller)
	add_child(_wheel)
	# Sfx.filled can fire before the house bank has been saved by its worker.
	# Queue behind the save. Editing the bank while it iterates spoils both.
	if Sfx.bank: Sfx.work(Foley.prepare.bind(_install))


func _install(takes: Dictionary, cached: bool) -> void:
	if not is_inside_tree() or not Sfx.bank or _ready_to_play: return
	_from_cache = cached
	for key: StringName in TAKES:
		var base: StringName = TAKES[key][0]
		var row: Array = Sfx.bank.rows[base].duplicate()
		row[4] += TAKES[key][1]
		Sfx.bank.rows[key] = row
		Sfx.bank.takes[key] = Sfx.bank.takes[base]
		Sfx._known.erase(key)
	for key: StringName in Foley.LEVEL:
		var options := {"vary": 0.02}
		if key in Foley.LOOPS: options = {"loop": true, "kind": "ambience"}
		elif key == &"depot_scan": options = {"vary": 0.0}
		elif key in [&"depot_calm", &"depot_annoyed", &"depot_offended", &"depot_intercom"]:
			options = {"kind": "voice", "vary": 0.0}
		Sfx.bank.rows[key] = ["depot", "", "", 1, Foley.LEVEL[key], options]
		Sfx.bank.takes[key] = [takes[key]]
		Sfx._known.erase(key)
	_ready_to_play = true
	if _awake: _start()


func build(depot: Node3D) -> void:
	_belt = depot.part(&"belts")
	_arm = depot.part(&"arm")
	_tube = depot.part(&"tube")
	_movers = depot.part(&"movers")
	_music = World.main.get_node_or_null(^"Music") as Music
	depot._voice.spoke.connect(_speak)
	depot.pulse.stopped.connect(_stop)
	Bus.cat_meowed.connect(_remember)


func wake() -> void:
	if _awake: return
	_awake = true
	_tension = Music.tension
	if _ready_to_play: _start()


func _start() -> void:
	_motor = 0.0
	_phase = 0.0
	_ticker = 0.0
	_quiet = false
	# Leave the actual fader to Space.levels, including any menu changes
	# mid-visit. Only this temporary stage belongs to the hall.
	var bus := AudioServer.get_bus_index(&"Music")
	if _music and bus >= 0:
		_trim = AudioEffectAmplify.new()
		_trim.volume_db = -5.0
		AudioServer.add_bus_effect(bus, _trim)
	_roller.global_position = Depot.at(0, 2, 11)
	_bed.append(Sfx.loop(&"depot_hum"))
	_bed.append(Sfx.loop(&"roll_metal", _roller, -9.0, 0.7))
	_bed.append(Sfx.loop_at(&"wind", Depot.at(-14, 1, 21), 4.0, 0.76))
	if _arm:
		_arm_at = _arm.hand.global_position
		_servo = Sfx.loop(&"depot_servo", _arm.hand, MUTE)
		_bed.append(_servo)
	if _movers:
		_cart = Sfx.loop(&"depot_servo", _wheel, MUTE)
		_bed.append(_cart)
	if _tube:
		_air = Sfx.loop(&"depot_air", _tube, MUTE)
		_bed.append(_air)
	if _hall.pulse.is_stopped(): _stop(true)


func sleep() -> void:
	if not _awake: return
	_awake = false
	for id in _bed: Sfx.stop(id, 0.12)
	_bed.clear()
	_hush()
	_restore_mix()
	# Away restores the house's Music.on after all parts sleep.
	Music.tension = _tension


func _exit_tree() -> void:
	_restore_mix()


func _restore_mix() -> void:
	if not _trim: return
	var bus := AudioServer.get_bus_index(&"Music")
	if bus >= 0:
		for i in AudioServer.get_bus_effect_count(bus):
			if AudioServer.get_bus_effect(bus, i) == _trim:
				AudioServer.remove_bus_effect(bus, i)
				break
	_trim = null


func _hush() -> void:
	if _pa: Sfx.stop(_pa, 0.06)
	_pa = 0
	_reply = 0.0
	_duck = 0.0
	_sample = []
	Music.on = false
	for id in _bed: Sfx.tune(id, MUTE)


func _stop(on: bool) -> void:
	if _bed.is_empty(): return
	_quiet = on
	if on: _hush()
	else: _ticker = TICK


func _remember(kind: StringName, _at: Vector3) -> void:
	if _awake: _meow = StringName("meow_" + kind)


func _speak(words: String, mood: StringName) -> void:
	if _bed.is_empty() or _quiet: return
	if _pa: Sfx.stop(_pa, 0.06)
	var id := StringName("depot_" + mood)
	if not Foley.LEVEL.has(id): id = &"depot_calm"
	_reply = 0.0
	_sample = []
	if words == "MEOW":
		id = &"depot_intercom"
		_reply = 0.39
	var take: Array = Sfx.bank.takes[id][0]
	_broadcast(take, Foley.LEVEL[id])
	_duck = 1.53
	_ticker = TICK


func _broadcast(take: Array, db: float) -> void:
	# A distributed PA. A horn on the far wall needs more gain than the one
	# over the desk, but a little fall-off still locates it above the cat.
	var ears := Sfx.space.ears
	var speaker := VoiceBox.MOUTH
	for x: float in [-10, 10]:
		for z: float in [-12, 12]:
			var at := Depot.at(x, 7, z)
			if at.distance_squared_to(ears) < speaker.distance_squared_to(ears): speaker = at
	var loss := Space.FALL * log(maxf(1.0, ears.distance_to(speaker))) / log(10.0)
	_pa = Sfx.speak(take[0], take[1], db + 0.83 * loss, speaker)


func _physics_process(dt: float) -> void:
	if _bed.is_empty() or not _hall.inside: return
	var speed := absf(_hall.pulse.speed)
	var quiet: bool = _hall.pulse.is_stopped() or (_hall.pulse.step == &"sort" and speed < 0.01)
	if quiet != _quiet: _stop(quiet)
	if quiet: return
	_duck = maxf(0.0, _duck - dt)
	if _reply > 0.0:
		# Cat.meow emits the event just before Sfx chooses the actual take.
		# Read it on the following tick, before another meow can replace it.
		if _sample.is_empty():
			var id := _meow if Sfx.bank.takes.has(_meow) else &"meow_ask"
			_sample = Sfx.bank.takes[id][int(Sfx._last_take.get(id, 0))]
		_reply -= dt
		if _reply <= 0.0:
			_broadcast(_sample, -23.0)
			_sample = []
	_ticker += dt
	if _ticker >= TICK:
		_mix(speed, _ticker)
		_ticker = 0.0
	_phase += dt * speed
	if _phase >= 1.42:
		_phase -= 1.42
		Sfx.play(&"depot_seam", _roller.global_position, -4.0 if _duck > 0 else 0.0,
				0.83 if _hall.pulse.speed < 0 else 1.0)


func _mix(speed: float, dt: float) -> void:
	var step: StringName = _hall.pulse.step
	var busy := clampf((speed - 0.8) / 1.6, 0.0, 1.0)
	var pitch := clampf(0.52 + minf(speed, 1.2) * 0.6 + maxf(0.0, speed - 1.2) * 0.31, 0.52, 1.7)
	var lift := busy * 4.5 - 5.0 * smoothstep(0.0, 0.29, _duck)
	if step == &"tidy": lift -= 4.0
	var ears := Sfx.space.ears
	if _belt:
		var roller: Transform3D = _belt.point(_belt.near(ears))
		_roller.global_position = roller.origin - Vector3.UP * 0.12
	Sfx.tune(_bed[0], lift, pitch)
	Sfx.tune(_bed[1], lift - 9.0, 0.71 * pitch)
	Sfx.tune(_bed[2], 4.0, 0.76)
	if _arm: _gripper(dt, lift)
	if _cart:
		var near: Node3D = _movers.nearest(ears, false)
		if near:
			_wheel.global_position = near.global_position + Vector3.UP * 0.13
			var rolling := clampf(near.velocity.length() / 3.5, 0.0, 1.0)
			Sfx.tune(_cart, lift - 16.0 + rolling * 13.0, 0.55 + rolling * 0.36)
	if _air:
		if is_instance_valid(_tube.load_body) and not _tube.is_plugged and _tube._clock < _tube.TRIP:
			var trip := clampf(_tube._clock / _tube.TRIP, 0.0, 1.0)
			Sfx.tune(_air, lift - 2.0, 0.64 + 0.57 * sin(trip * PI) + 0.31 * trip)
		else: Sfx.tune(_air, MUTE)
	if _music:
		var play := step in [&"busy", &"wild", &"sort"]
		if play and not Music.on: _music.visit(15.0)
		Music.on = play
		Music.tension = (0.53 if step == &"busy" else 0.84) if play else _tension
		if _trim:
			var target := -2.0 if step == &"sort" else -5.0
			_trim.volume_db = move_toward(_trim.volume_db, target, dt * 10.0)


func _gripper(dt: float, lift: float) -> void:
	var next: Vector3 = _arm.hand.global_position
	var moving := clampf(next.distance_to(_arm_at) / (dt * 2.75), 0.0, 1.0)
	_arm_at = next
	_motor = lerpf(_motor, moving, 1.0 - exp(-dt * 13.0))
	var gain := lerpf(-18.0, -1.0, sqrt(_motor))
	var pitch := 0.82 + 0.77 * _motor
	if _hall.tags.of(_arm.hand) == &"cat":
		gain = -1.0
		pitch = 0.38
	elif _arm.mood in [&"gentle", &"tuck", &"sulk", &"admire"]:
		pitch *= 0.74
	elif _arm.mood in [&"startled", &"peek"]: pitch *= 1.3
	Sfx.tune(_servo, lift + gain, pitch)

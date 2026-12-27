extends Node3D
## Sound of the hall. Starts preparing while the scenery is built. The little
## fallback sounds of the machines stay on until the new takes are ready.
##   play(&"chain", at, db, pitch)
##   loop(&"draft", node) -> handle for Sfx.tune / Sfx.stop

const ORDER := 10
const Shop := preload("res://src/under/sound/shop.gd")
const Trio := preload("res://src/under/sound/trio.gd")
const Records := preload("res://src/under/sound/records.gd")
const CLOCK := Vector3(32.2, 4.6, 0.0)
const ABOVE := [&"far_radio", &"far_pipe", &"far_chair", &"far_fridge", &"far_door", &"far_dishes", &"far_marble"]
const HALL := [&"groan", &"settle", &"trickle", &"ting", &"coins"]
const NOTES := [0, 2, 4, 5, 7, 9, 11, 12]

var shop := Shop.new()
var trio := Trio.new()
var records: Records
var cost_usec := 0
var playing := false
var heard := 0
var _under: Node3D
var _clock: Node
var _pipes: Node
var _scale: Node
var _dunes: Node
var _sleeper: Node
var _storm: Node
var _above: Node
var _wires: Array[Array] = []
var _fallback := {}
var _loops: Array[int] = []
var _voices := {}                          # a pooled voice can be reused by the house
var _peal: Array[int] = []
var _time := 0.0
var _next := {}
var _heard_above := {}
var _gears := 0
var _breath := 0
var _howl := 0
var _squeal := 0
var _motor := 0.0
var _stuck := false
var _answer := 0.0


func build(under: Node3D) -> void:
	set_process(false)
	_under = under
	if Sfx.bank == null: return
	_clock = under.part(&"metronome")
	_dunes = under.part(&"dunes")
	_sleeper = under.part(&"sleeper")
	_storm = under.part(&"storm")
	_above = under.part(&"above")
	if _clock: trio.start(self)
	await shop.build(under)


func wake() -> void:
	if playing or Sfx.bank == null: return
	set_process(true)
	if shop.is_full and Sfx.ready_: _start()


func _start() -> void:
	playing = true
	_next = {&"wood": _time + 1.8, &"house": _time + 6.0, &"snore": _time + 2.4}
	loop(&"air")
	if _under.air:
		for crack: Dictionary in _under.air.cracks:
			if not crack.bright: continue
			var h := loop(&"draft", Vector3(crack.a).lerp(crack.b, 0.5))
			Sfx.tune(h, -5.0, randf_range(0.84, 1.16))
	if _clock:
		_take_over(_clock)
		_wire(_clock.ticked, _ticked)
		_gears = loop(&"clockwork", CLOCK)
		trio.wake()
	var vinyl: Node = _under.part(&"vinyl")
	if vinyl:
		if records == null:
			records = Records.new()
			records.setup(self, vinyl)
		records.wake(self)
		_wire(vinyl.scratched, _scratched)
	if _dunes:
		_pipes = _dunes.organ
		_wire(_pipes.turned, _turned)
		_breath = loop(&"breath", _pipes.work.horn)
		Sfx.tune(_breath, -60.0)
	var cliffs: Node = _under.part(&"cliffs")
	if cliffs:
		_scale = cliffs.scale_
		_wire(_scale.landed, _landed)
		_wire(_scale.threw, _threw)
	var bunnies: Node = _under.part(&"bunnies")
	if bunnies:
		for b: Node in bunnies.herd.list:
			_wire(b.burst_at, _burst)
			_wire(b.came_down, _hop)
	if _storm:
		_take_over(_storm.keys)
		_take_over(_storm.nozzle)
		_wire(_storm.keys.struck, _struck)
		_wire(_storm.phased, _phased)
		_howl = loop(&"howl", _storm.nozzle)
		_squeal = loop(&"squeal", _storm.nozzle)
		Sfx.tune(_howl, -80.0)
		Sfx.tune(_squeal, -80.0)
		_answer = _storm.answer.time
		_motor = 0.0
		_stuck = false
	_wire(Bus.cat_launched, _launched)
	_wire(Bus.noise, _noise)
	_wire(Bus.prop_fell, _fell)


func _take_over(n: Node) -> void:
	_fallback[n] = n.own_sound
	n.own_sound = false


func _wire(s: Signal, cb: Callable) -> void:
	s.connect(cb)
	_wires.append([s, cb])


func sleep() -> void:
	set_process(false)
	if not playing: return
	playing = false
	for link in _wires:
		if not link[0].is_null() and link[0].is_connected(link[1]): link[0].disconnect(link[1])
	_wires.clear()
	for n: Node in _fallback:
		if is_instance_valid(n): n.own_sound = _fallback[n]
	_fallback.clear()
	for h in _loops: Sfx.stop(h, 0.16)
	for h in _peal: Sfx.stop(h, 0.16)
	_loops.clear()
	_peal.clear()
	for p: AudioStreamPlayer3D in _voices:
		if is_instance_valid(p) and p.stream == _voices[p]: p.stop()
	_voices.clear()
	if records: records.stop()
	trio.stop()


func _exit_tree() -> void:
	sleep()
	shop.close()


## Short events use the game's bounded voice pool. Unknown names and calls
## outside a visit are silent and never reach the house's missing-name log.
func play(id: StringName, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not playing: return
	var take := shop.pick(id)
	if take.is_empty() or take[0].loop_mode != AudioStreamWAV.LOOP_DISABLED: return
	var row: Array = Shop.List.ROWS[id]
	var group := &"Ambience" if row[0] in ["hall", "above"] else &"Effects"
	var vary := float(row[5])
	var p := Sfx.play_stream(take[0], take[1], row[4] + db, at, clampf(pitch * randf_range(1.0 - vary, 1.0 + vary), 0.05, 4.0), group)
	if p:
		_voices[p] = take[0]
		heard += 1


## Sfx.speak follows a node or a position, and keeps a looped stream alive
## until Sfx.stop. No entries are added to the shared house bank.
func loop(id: StringName, on: Variant = Vector3.ZERO) -> int:
	if not playing: return 0
	var take := shop.pick(id)
	if take.is_empty() or take[0].loop_mode == AudioStreamWAV.LOOP_DISABLED: return 0
	var row: Array = Shop.List.ROWS[id]
	var group := &"Ambience" if row[0] == "hall" else &"Effects"
	var h := Sfx.speak(take[0], take[1], row[4], on, group)
	if h: _loops.append(h)
	return h


func _process(dt: float) -> void:
	if not playing:
		if not shop.is_full or not Sfx.ready_: return
		_start()
	if not is_instance_valid(World.cat): return
	var t0 := Time.get_ticks_usec()
	_time += dt
	var at := World.cat.global_position
	var hush: bool = _above != null and _above.now == &"stop"
	var quiet: bool = hush or (_dunes != null and at.distance_to(_dunes.sun_place()) < 1.4)
	if _storm:
		_motor_tick(dt)
		quiet = quiet or _storm.phase in [_storm.ANSWER, _storm.STORM, _storm.HANG]
	if not quiet: _ambience(at)
	if _clock:
		var beat: float = _clock.beat()
		var near := 1.0 - smoothstep(3.0, 8.0, at.distance_to(CLOCK))
		trio.tick(0.0 if quiet else near, beat, dt)
		Sfx.tune(_gears, -70.0 if beat == 0.0 or quiet else 0.0, clampf(beat, 0.75, 1.8))
	if records: records.tick(dt, quiet)
	if _pipes:
		var opened: int = _pipes.open.count(0)
		Sfx.tune(_breath, -65.0 if opened == 4 else -2.5 * opened, 0.95 + 0.08 * float(_pipes.swell))
	cost_usec = Time.get_ticks_usec() - t0


func _due(id: StringName, delay: float) -> bool:
	if _time < float(_next.get(id, 0.0)): return false
	_next[id] = _time + delay
	return true


func _ambience(at: Vector3) -> void:
	if _time >= _next.wood:
		_next.wood = _time + randf_range(3.6, 8.5)
		var what: StringName = HALL.pick_random()
		var offset := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(2.4, 9.0)
		var p := at + offset
		p.y = randf_range(12.0, 23.8) if what in [&"groan", &"settle"] else 0.8
		play(what, p, randf_range(-4.0, 0.0))
	if _time >= _next.house:
		_next.house = _time + randf_range(12.0, 20.0)
		var choices: Array[StringName] = []
		for n: StringName in ABOVE:
			if _time >= float(_heard_above.get(n, 0.0)): choices.append(n)
		if not choices.is_empty():
			var what: StringName = choices.pick_random()
			_heard_above[what] = _time + 60.0
			play(what, Vector3(randf_range(23.0, 47.0), 24.0, randf_range(-18.0, 18.0)), randf_range(-5.0, -1.0))
	if _sleeper and _sleeper.is_asleep() and _time >= _next.snore:
		_next.snore = _time + randf_range(4.2, 7.0)
		play(&"snore", _sleeper.where())


func _ticked(side: int) -> void:
	trio.beaten()
	play(&"tick" if side > 0 else &"tock", CLOCK + Vector3.BACK * (0.38 * side))


func _scratched(i: int, at: Vector3) -> void:
	play(&"scratch", at, -3.0, 1.0 + i * 0.12)


func _turned(i: int, quarters: int) -> void:
	play(&"chiff", _pipes.work.taps[i], -4.0 if quarters == 0 else 0.0, 0.8 + 0.1 * i + 0.03 * quarters)


func _landed(pan: int, push: float, _by: Node3D) -> void:
	if not _due(&"pan", 0.10): return
	var at: Vector3 = _scale.spot(pan)
	play(&"pan", at, clampf(push - 9.0, -10.0, 0.0))
	play(&"chain", at + Vector3.UP)


func _threw(pan: int, speed: float, _who: Array) -> void:
	if speed > 4.5 and _due(&"gong", 0.7): play(&"pan_gong", _scale.spot(pan), -4.0)


func _launched(by: StringName, _v: Vector3) -> void:
	if by == &"bellows": play(&"bellows", _under.way_out.global_position)


func _noise(at: Vector3, _loud: float, kind: StringName, source: Node) -> void:
	if kind == &"creak" and source and source.name == &"Bridge": play(&"peg", at)


func _fell(thing: Node, speed: float, _cat: bool) -> void:
	if speed < 1.2 or not thing is Prop or not thing.has_meta(&"giant") or not _due(&"fall", 0.10): return
	var what := &"fall_wood"
	match thing.surf:
		&"glass", &"ceramic": what = &"fall_china"
		&"metal": what = &"fall_metal"
		&"fabric", &"skin", &"carpet": what = &"fall_soft"
	play(what, thing.global_position, clampf(speed - 9.0, -9.0, -1.5))


func _burst(at: Vector3, big: float) -> void:
	if _due(&"pff", 0.11): play(&"pff", at, -4.0, clampf(1.5 - big * 0.4, 0.8, 1.4))


func _hop(b: Node3D, hard: float) -> void:
	if hard > 0.04 and b.global_position.distance_to(World.cat.global_position) < 5.0 and _due(&"hop", 0.11):
		play(&"hop", b.global_position)


## The keys ring faster than their tails die away. Fade the oldest twelve
## strokes independently of the common voice pool so none can steal a meow.
func _struck(no: int, loud: float) -> void:
	var keys: Node = _storm.keys
	var note := NOTES.find(keys.PEAL[no % keys.PEAL.size()])
	var take := shop.pick(StringName("key_%d" % note))
	if take.is_empty(): return
	var at: Vector3 = keys.HOOK + Vector3(cos(no * 2.4) * 1.7, -keys.DEEP - 0.5, sin(no * 2.4) * 1.7)
	var db := linear_to_db(maxf(loud, 0.02))
	if _peal.size() >= 12: Sfx.stop(_peal.pop_front(), 0.22)
	_peal.append(Sfx.speak(take[0], take[1], -15.0 + db, at, &"Effects"))
	if no % 8 == 0 and _due(&"clash", 0.3): play(&"clash", at, db - 4.0)


func _phased(phase: int) -> void:
	if phase == _storm.ANSWER: _answer = 0.0
	elif phase == _storm.HANG: _from_sky(&"click", _storm.nozzle.global_position, -4.0)


## The vacuum is as large as a house, so 20 m take less from it than from a coin. Right below the nozzle it is still no louder than the ears like.
func _way(at: Vector3) -> float: return 0.6 * Space.FALL * log(maxf(at.distance_to(Sfx.space.ears), 1.0)) / log(10.0)


func _from_sky(id: StringName, at: Vector3, db := 0.0) -> void: play(id, at, db + _way(at))


func _motor_tick(dt: float) -> void:
	if _storm.phase == _storm.ANSWER:
		var t: float = _storm.answer.time
		var p: Vector3 = _storm.answer.STANDS
		if _answer < 9.8 and t >= 9.8: _from_sky(&"rattle", p, -4.0)
		if _answer < 10.75 and t >= 10.75: _from_sky(&"plug", p + Vector3.LEFT * 3.0, -3.0)
		if _answer < 11.25 and t >= 11.25: _from_sky(&"click", p, -4.0)
		_answer = t
	var active: bool = _storm.nozzle.visible and _storm.phase in [_storm.ANSWER, _storm.STORM]
	var jam: bool = active and _storm.sock.state == _storm.sock.STUCK
	if active and _stuck and not jam: _from_sky(&"plop", _storm.nozzle.global_position)
	_stuck = jam
	_motor = move_toward(_motor, 1.0 if active else 0.0, dt * (0.48 if active else 1.5))
	var db := linear_to_db(maxf(_motor, 0.0001)) + _way(_storm.nozzle.global_position)
	Sfx.tune(_howl, db - (5.0 if jam else 0.0), (0.38 + 0.62 * _motor) * (1.26 if jam else 1.0))
	Sfx.tune(_squeal, db if jam else -80.0, 1.0 + 0.035 * sin(_time * 13.0))

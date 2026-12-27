extends Node3D
## The great suck. Forty lost keys hang below the sky: ring them, and the house above answers with the vacuum. For 25 seconds everything falls up, the cat too, then it rains things.
##   phase             REST, ANSWER (the house wakes up), STORM (things fall up), HANG (one breath), RAIN
##   now               seconds since things fall up, on the way of the nozzle (storm/way.gd)
##   keys              storm/keys.gd: rang, struck(number, loud), own_sound        nozzle: storm/nozzle.gd: own_sound, howl
##   begin(&"rung")    as if the keys were rung        begin(&"up")  at once, without the answer (tests)        over()  at once
## Signals: phased(phase). And Under.storm(true, nozzle) when things begin to fall up, (false, null) when the motor is off.

signal phased(phase: int)

const ORDER := 90
const Way := preload("res://src/under/storm/way.gd")
const Keys := preload("res://src/under/storm/keys.gd")
const Bits := preload("res://src/under/storm/bits.gd")
const Column := preload("res://src/under/storm/column.gd")
const Nozzle := preload("res://src/under/storm/nozzle.gd")
const Flock := preload("res://src/under/storm/flock.gd")
const Sock := preload("res://src/under/storm/sock.gd")
const CatAir := preload("res://src/under/storm/cat_air.gd")
const Others := preload("res://src/under/storm/others.gd")
const Answer := preload("res://src/under/storm/answer.gd")

enum { REST, ANSWER, STORM, HANG, RAIN }

const BREATH := 1.35             ## seconds in which everything hangs still
const AGAIN := 180.0             ## seconds until the keys may be rung again
const GATHERS := 23.0            ## second of the storm from which on the small things gather over the cat
const RAINS := 64.0              ## seconds until everything has found its way back

var phase := REST
var now := 0.0
var gone := 0.0                  ## seconds of the rain
var storms := 0
var keys: Keys
var bits: Bits
var column: Column
var nozzle: Nozzle
var flock: Flock
var sock: Sock
var cat_air: CatAir
var others: Others
var answer: Answer
var cost_usec := 0

var _under: Node3D
var _wait := 0.0
var _rise := 0.0
var _howl := 0.0
var _ready_bits := false
var _rumble := 0.0
var _later := 0
var _gathered := false


func _init() -> void: set_physics_process(false)


func build(under: Node3D) -> void:
	_under = under
	process_physics_priority = 13          # after the cat, whose flight it bends
	keys = Keys.new()
	add_child(keys)
	keys.set_physics_process(false)
	await keys.build(under)
	keys.rang.connect(func() -> void: begin(&"rung"))
	nozzle = Nozzle.new()
	add_child(nozzle)
	await nozzle.build(under)
	column = Column.new()
	add_child(column)
	await column.build(under)
	bits = Bits.new()
	add_child(bits)
	await bits.build(under)
	flock = Flock.new()
	add_child(flock)
	await flock.build(under)
	sock = Sock.new()
	add_child(sock)
	await sock.build(under)
	cat_air = CatAir.new()
	add_child(cat_air)
	cat_air.setup(flock)
	others = Others.new(under)
	var mouth := Node3D.new()
	mouth.position = Vector3(33.0, 23.8, -3.0)
	add_child(mouth)
	answer = Answer.new(under, mouth)


func wake() -> void:
	_wait = 0.0
	keys.wake()
	set_physics_process(true)


func sleep() -> void:
	over()
	keys.sleep()
	set_physics_process(false)


## Everything ends within this call. Nothing of it still acts on the cat.
func over() -> void:
	var was := phase
	phase = REST
	cat_air.stop()
	others.clear()
	flock.sleep()
	sock.home()
	nozzle.stop()
	answer.flat()
	column.thick = 0.0
	column.shine = 0.0
	column.show_at(0.0, 0.0)
	bits.visible = false
	keys.wind(0.0)
	_howl = 0.0
	var cat := World.cat as Cat
	if cat.attention is Node3D and cat.attention == nozzle: cat.attention = null
	if was == STORM: _under.emit_signal(&"storm", false, null)


func begin(how: StringName = &"rung") -> void:
	if phase == ANSWER or phase == STORM or phase == HANG: return
	keys.may_ring = false
	flock.again()
	sock.again()
	bits.scatter()
	_ready_bits = false
	_rise = 0.0
	_howl = 0.0
	gone = 0.0
	_gathered = false
	storms += 1
	if how == &"up":
		while not bits.prepare_some(get_world_3d().direct_space_state): pass
		_ready_bits = true
		nozzle.start()
		_go_up()
		return
	Bus.trick.emit(&"under_keys", "All forty keys", 60, keys.end())
	answer.start()
	_go(ANSWER)


func _go(p: int) -> void:
	phase = p
	phased.emit(p)


func _go_up() -> void:
	now = 0.0
	others.clear()
	bits.show_at(now, -1.0)
	cat_air.start()
	_go(STORM)
	_under.emit_signal(&"storm", true, nozzle)


# --- the tick ---

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	match phase:
		REST:
			if not keys.may_ring and storms > 0:
				_wait -= dt
				if _wait <= 0.0: keys.may_ring = true
		ANSWER: _answer(dt)
		STORM: _storm(dt)
		HANG: _hang(dt)
		RAIN: _rain(dt)
	cost_usec = Time.get_ticks_usec() - t0


func _answer(dt: float) -> void:
	answer.tick(dt, nozzle.own_sound)
	if not _ready_bits:
		_ready_bits = bits.prepare_some(get_world_3d().direct_space_state)
	var cat := World.cat as Cat
	if answer.time < Answer.MOTOR: return
	if not nozzle.visible:
		nozzle.start()
		cat.attention = nozzle
	now = answer.time - Answer.UP
	if _ready_bits and now >= -1.3: bits.show_at(now, -1.0)
	_blow_up(dt, clampf((answer.time - Answer.MOTOR) / (Answer.UP - Answer.MOTOR), 0.05, 1.0), 0.0)
	column.thick = maxf(column.thick, smoothstep(-0.8, 0.4, now) * 0.8)
	column.show_at(now, _rise)
	if answer.time >= Answer.UP: _go_up()


## Nozzle, boards and motor. much: how fast it runs.
func _blow_up(dt: float, much: float, squeal: float) -> void:
	_howl = lerpf(_howl, much, 1.0 - exp(-3.0 * dt))
	nozzle.go_to(now)
	nozzle.howl(_howl, squeal, dt)
	answer.bend(now)
	_rumble -= dt
	if _rumble > 0.0: return
	_rumble = 0.12
	var cat := World.cat as Cat
	var p := Way.at(now)
	var side := Vector2(p.x - cat.global_position.x, p.z - cat.global_position.z).length()
	if cat.camera: cat.camera.kick(0.035 * _howl * clampf(1.4 - side / 14.0, 0.1, 1.0))


func _storm(dt: float) -> void:
	now += dt
	answer.hush()
	var pull := Way.pulls(now)
	_rise += dt * pull
	_blow_up(dt, 1.0, 1.0 if pull < 0.3 and now > 2.0 else 0.0)
	column.thick = lerpf(column.thick, 1.0, 1.0 - exp(-2.0 * dt))
	column.show_at(now, _rise)
	bits.show_at(now, -1.0)
	flock.blow(now, pull, dt)
	sock.tick(now, nozzle.own_sound)
	cat_air.blow(now, pull, dt)
	others.blow(now, pull)
	var c := Way.lean(now, 20.0)
	var far := Vector2(c.x - Keys.HOOK.x, c.z - Keys.HOOK.z).length()
	keys.wind(smoothstep(7.5, 3.5, far) * maxf(pull, 0.0))
	if now > GATHERS: _gather()
	var cat := World.cat as Cat
	if now > 1.5 and cat.attention is Node3D and cat.attention == nozzle: cat.attention = null
	if now >= Way.LONG: _stop_motor()


## It has to rain where the cat is, and that is known only at the end.
func _gather() -> void:
	if _gathered: return
	var at := (World.cat as Cat).global_position
	if cat_air.floats() or cat_air.rides_now(): at += Way.at(Way.LONG) - Way.at(now)
	_gathered = bits.shower(at, get_world_3d().direct_space_state)


## Whoever does not hold the mouse sees what happens: from the floor the eye goes up, from the sky it goes down with everything. A touch of the mouse ends it.
func _show_it(dt: float) -> void:
	var cat := World.cat as Cat
	var c := cat.camera
	if c == null or c._quiet < 0.4: return
	c.pitch = lerpf(c.pitch, 0.42 if cat.global_position.y > 9.0 else -0.50, 1.0 - exp(-2.6 * dt))


## Click.
func _stop_motor() -> void:
	gone = 0.0
	keys.wind(0.0)
	answer.flat()
	if nozzle.own_sound: Answer.Loud.dull(&"switch", nozzle.global_position, 30.0, 0.55, 5000.0)
	Bus.moment.emit(0.95, World.cat.global_position)
	var air: Node = _under.get(&"air")
	if air: air.shine(2.1, BREATH + 2.2)
	_later = 0
	_go(HANG)
	_under.emit_signal(&"storm", false, null)


func _run_down(dt: float) -> void:
	if not nozzle.visible: return
	_howl = maxf(_howl - dt * 0.42, 0.0)
	nozzle.global_position.y += dt * 1.6          # somebody lifts it off
	nozzle.howl(_howl, 0.0, dt)
	if _howl <= 0.02: nozzle.stop(0.4)


func _hang(dt: float) -> void:
	gone += dt
	now = Way.LONG + minf(gone / BREATH, 1.0)
	_run_down(dt)
	answer.hush()
	column.thick = lerpf(column.thick, 0.0, 1.0 - exp(-2.2 * dt))
	column.shine = lerpf(column.shine, 1.0, 1.0 - exp(-4.0 * dt))
	column.show_at(now, _rise)
	bits.show_at(now, -1.0)
	flock.hang(dt)
	cat_air.hang(dt)
	others.hang()
	_gather()
	_show_it(dt)
	if gone < BREATH: return
	gone = 0.0
	now = Way.LONG + 1.0
	flock.fall()
	cat_air.fall()
	Bus.trick.emit(&"great_suck", "Spring cleaning", 100, World.cat.global_position)
	_go(RAIN)


func _rain(dt: float) -> void:
	gone += dt
	_run_down(dt)
	column.thick = 0.0
	column.shine = lerpf(column.shine, 0.0, 1.0 - exp(-0.9 * dt))
	column.show_at(now, _rise)
	bits.show_at(now, gone)
	bits.ring_down(gone, dt)
	cat_air.after(dt)
	others.snow(gone)
	sock.rain(gone, dt)
	if gone < 3.2: _show_it(dt)
	if gone < 26.0: answer.hush()
	if _later == 0 and gone > 4.4:
		_later = 1
		answer.grumble()
	elif _later == 1 and gone > 9.0:
		_later = 2
		answer.go()
	var tidy := bits.tidy(gone)
	var home := flock.home_again(gone)
	if tidy and home or gone > RAINS + 30.0:
		bits.visible = false
		_wait = maxf(AGAIN - gone, 0.0)
		_go(REST)

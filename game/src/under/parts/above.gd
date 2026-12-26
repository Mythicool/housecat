extends Node3D
## The house above hears what the cat does below, and answers. A ladder from 0 to 1: noise and great tricks climb it, quiet goes down again.
##   0.15 steps over the sky        0.40 they stop, right overhead        0.60 an eye looks through the crack        0.80 two fingers feel around
##   Under.now.part(&"above").level()          where the ladder stands
##   Under.now.part(&"above").raise(0.2)       somebody has heard something (T11: before the vacuum), a negative number calms
##   Under.now.part(&"above").came             signal: &"steps" &"stop" &"eye" &"fingers" when they come, &"gone" when it is quiet again
##   Under.now.part(&"above").now              what is going on, &"" = nothing
##   Under.now.part(&"above").say("WHAT is that.", &"scold")      the voice of the house, from where Robin stands
## Whoever wants to stand still when the steps stop (bunnies, a sleeper) joins the group "under_hush" and has hush(seconds).
## The rest is in src/under/above/: walk.gd the steps, hush.gd the stop, look.gd and eye.gd the eye, feel.gd and fingers.gd the fingers, boards.gd what bends, veil.gd the dust.

signal came(what: StringName)
signal took(thing: Prop)                   ## the fingers were glad about it and have carried it off. It lies in its old place again when this is sent

const ORDER := 70
const Boards := preload("res://src/under/above/boards.gd")
const Walk := preload("res://src/under/above/walk.gd")
const Hush := preload("res://src/under/above/hush.gd")
const Eye := preload("res://src/under/above/eye.gd")
const Look := preload("res://src/under/above/look.gd")
const Tear := preload("res://src/under/above/tear.gd")
const Fingers := preload("res://src/under/above/fingers.gd")
const Feel := preload("res://src/under/above/feel.gd")
const Loud := preload("res://src/under/above/loud.gd")
const Veil := preload("res://src/under/above/veil.gd")

const STEPS := 0.15
const STOP := 0.40
const EYE := 0.60
const FINGERS := 0.80
const SINKS := 0.02              ## a second
const RESTS := 0.05              ## when the cat sits or lies
const DEAF := 0.10               ## paws are not heard up there
const FIRST_WAIT := 7.0          ## seconds after the arrival: the hall comes first
const PAUSE := 16.0              ## seconds between two visits
## What is heard better or worse than it is loud. A jar more than a bell.
const EARS := {&"break": 1.5, &"broken": 1.5, &"crash": 1.4, &"sneeze": 0.9, &"bell": 0.6, &"meow": 0.7, &"land": 0.5}

var under: Node3D
var air: Node
var boards := Boards.new()
var walk: Walk
var hush: Hush
var eye: Eye
var look: Look
var tear: Tear
var fingers: Fingers
var feel: Feel
var mouth: Node3D                ## the voice comes from here
var now: StringName = &""
var visits := 0                  ## how often somebody came, for the tests
var cost_usec := 0

var _level := 0.0
var _wait := FIRST_WAIT
var _storm := false


func _init() -> void: set_physics_process(false)


func build(of: Node3D) -> void:
	under = of
	air = under.get("air")
	mouth = Node3D.new()
	mouth.name = "Mouth"
	mouth.position = Vector3(36.0, 23.8, 0.0)
	add_child(mouth)
	await boards.build(under.get("shell"), under)
	walk = Walk.new(self)
	hush = Hush.new(self)
	eye = Eye.new()
	add_child(eye)
	await eye.build(self, under)
	look = Look.new(self)
	tear = Tear.new()
	add_child(tear)
	tear.build(under)
	fingers = Fingers.new()
	add_child(fingers)
	await fingers.build(under)
	feel = Feel.new(self)
	for f in fingers.fingers: f.hit.connect(feel.batted)
	fingers.sneezed_at.connect(feel.blown)
	Bus.noise.connect(_on_noise)
	Bus.trick.connect(_on_trick)
	Bus.cat_did.connect(_on_cat)
	under.connect(&"storm", func(on: bool, _nozzle: Node3D) -> void: _on_storm(on))


func wake() -> void:
	_level = 0.0
	_wait = FIRST_WAIT
	_storm = false
	now = &""
	# out of sight and long over: only so that the graphics card has its programs before the first step
	Veil.fall(self, (World.cat as Cat).global_position + Vector3.DOWN * 3.0, 0.0)
	set_physics_process(true)


func sleep() -> void:
	stop()
	set_physics_process(false)


## Everything is over at once, nothing is paid.
func stop() -> void:
	now = &""
	look.stop()
	walk.stop()
	tear.stop()
	feel.stop()
	Voice.hush(mouth)


# --- the ladder ---

func level() -> float: return _level


func raise(by: float) -> void: _level = clampf(_level + by, 0.0, 1.0)


func say(line: String, mood: StringName = &"calm") -> float: return Loud.say(mouth, line, mood)


func _hears() -> bool: return is_physics_processing() and under.get("inside") and not under.get("is_travelling")


func _on_noise(at: Vector3, loudness: float, kind: StringName, _source: Node) -> void:
	if not _hears() or loudness < DEAF or not under.get("BOX").has_point(at): return
	var loud := loudness * float(EARS.get(kind, 1.0))
	raise(0.17 * pow(loud, 1.4) * (1.6 if now == &"stop" else 1.0))
	if now == &"stop": hush.heard()
	elif now == &"eye": look.heard(at)


## Whoever does great things up to the ceiling is noticed too.
func _on_trick(id: StringName, _words: String, points: int, _at: Vector3) -> void:
	if _hears() and points >= 40 and not String(id).begins_with("under_hide"): raise(0.0011 * points)


func _on_cat(verb: StringName, _what: Node) -> void:
	if verb != &"sneeze" or now != &"eye" or not _hears(): return
	var part: Node = under.call(&"part", &"sneeze")
	if part and not (part.get("last") as Dictionary).is_empty(): look.sneezed(part.last.way, (World.cat as Cat).global_position + Vector3.UP * 0.2)


## The key that washes is a cheek beside a fingertip.
func _input(e: InputEvent) -> void:
	if now == &"fingers" and e.is_action_pressed(&"groom") and (World.cat as Cat).listening() and feel.rub(World.cat): get_viewport().set_input_as_handled()


## The vacuum is louder than everything else.
func _on_storm(on: bool) -> void:
	_storm = on
	stop()
	_wait = PAUSE * 2.0
	if not on: _level = 0.0


# --- the tick ---

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	boards.tick(dt)
	tear.tick(dt)
	eye.tick(dt)
	fingers.tick(dt)
	if _storm or World.state != &"playing": return
	match now:
		&"":
			walk.tick(dt)
			_sink(cat, dt)
			_wait -= dt
			if _wait <= 0.0 and _level >= STEPS: come()
		&"steps": if not walk.tick(dt): _go(&"")
		&"arrives":
			walk.tick(dt)
			if not walk.walks():
				_go(&"stop")
				hush.start()
		&"stop":
			walk.tick(dt)
			if not hush.tick(dt): _go_on()
		&"eye":
			walk.tick(dt)
			if not look.tick(dt): _after_eye()
		&"kneels":
			walk.tick(dt)
			if not walk.walks():
				_go(&"fingers")
				feel.start()
		&"fingers":
			walk.tick(dt)
			if not feel.tick(dt): _leave(0.15 if feel.result in [&"stroke", &"glad"] else 0.32)
		&"leaves": if not walk.tick(dt): _go(&"")
	mouth.global_position = mouth.global_position.lerp(walk.place() + Vector3.DOWN * 0.2, 0.05) if now in [&"steps", &"arrives", &"stop", &"leaves"] else mouth.global_position
	cost_usec = Time.get_ticks_usec() - t0


func _sink(cat: Cat, dt: float) -> void:
	_level = maxf(_level - (RESTS if cat.acts.rest != &"" else SINKS) * dt, 0.0)


## Somebody comes, as far as the ladder says now. Also for the tests and for T12.
func come() -> void:
	visits += 1
	var at := (World.cat as Cat).global_position
	if _level < STOP:
		_go(&"steps")
		walk.go_past(at)
	else:
		_go(&"arrives")
		walk.go_to(at)


func _go(to: StringName) -> void:
	now = to
	match to:
		&"":
			_wait = PAUSE
			came.emit(&"gone")
		&"arrives": came.emit(&"steps")
		&"leaves", &"kneels": pass
		_: came.emit(to)


func _go_on() -> void:
	if hush.result == &"loud":
		_go(&"eye")
		look.start()
	else: _leave(0.10 if hush.result == &"quiet" else 0.30)


## Whoever has looked and still wants to know, puts a hand in.
func _after_eye() -> void:
	if _level >= FINGERS and look.result != &"dust":
		_go(&"kneels")
		walk.go_to(Vector3(19.5, 0, 3.0))
		walk._way = walk._way.slice(-4)
		return
	_leave(0.12 if look.result in [&"hidden", &"cushion", &"love"] else 0.34)


## And away they go. What is left on the ladder says how soon they come again.
func _leave(left: float) -> void:
	_level = minf(_level, left)
	_go(&"leaves")
	walk.go_off(1.15)

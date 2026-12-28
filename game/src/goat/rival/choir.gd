class_name Choir
extends Node
## The choir of the neighbourhood. Smokey sits on a sill and meows four times within six seconds. Behind the fence somebody answers. Then five of them sing a carol from the year 1818, terribly off key, and it takes two minutes.
## Every meow of the player is the beat: all voices come in together on the next note, and the glasses in the room ring. Without a conductor they drag, and nobody waits for the others.
## The windows of the neighbours light up one after the other. Maple comes to the pane and sings along. Robin comes with a pillow round the ears. A snowball ends it.
##   Choir.now   start(window)   end()   is_on()   beats (meows that were a beat)   i (the note)
## The voices are not meows of the game: Bus.cat_meowed is only for Smokey, so nobody answers to them.

enum { OFF, SINGS, STOPS }

const CALLS := 4
const WITHIN := 6.0
const BEAT := 0.84               ## seconds of a quarter note
const DRAG := 1.25               ## without a conductor
const NOTES := 64                ## one verse and a half. Then somebody has had enough, in the middle of a note
const LOST := 24.0               ## seconds without Smokey at the window, then they lose heart
## [midi, quarter notes]
const SONG := [[67, 1.5], [69, 0.5], [67, 1.0], [64, 3.0], [67, 1.5], [69, 0.5], [67, 1.0], [64, 3.0], [74, 2.0], [74, 1.0], [71, 3.0], [72, 2.0], [72, 1.0], [67, 3.0],
	[69, 2.0], [69, 1.0], [72, 1.5], [71, 0.5], [69, 1.0], [67, 1.5], [69, 0.5], [67, 1.0], [64, 3.0], [69, 2.0], [69, 1.0], [72, 1.5], [71, 0.5], [69, 1.0], [67, 1.5], [69, 0.5], [67, 1.0], [64, 3.0],
	[74, 2.0], [74, 1.0], [77, 1.5], [74, 0.5], [71, 1.0], [72, 3.0], [76, 3.0], [72, 1.5], [67, 0.5], [64, 1.0], [67, 1.5], [65, 0.5], [62, 1.0], [60, 4.0]]
## Who sings: half tones beside the tune, how wrong (cents), how late (seconds), from which note on, metres along the wall and away from it, dB
const VOICES := [
	{"tones": 0.0, "wrong": 22.0, "late": 0.0, "from": 0, "at": Vector2(1.5, 6.5), "db": 3.0},               # carries the tune
	{"tones": -8.0, "wrong": 45.0, "late": 0.16, "from": 4, "at": Vector2(-3.5, 8.0), "db": -3.0},           # the old one from the garage
	{"tones": -5.0, "wrong": 35.0, "late": 0.08, "from": 11, "at": Vector2(4.5, 8.5), "db": -4.0},
	{"tones": 12.0, "wrong": 60.0, "late": 0.24, "from": 19, "at": Vector2(-1.0, 9.5), "db": -8.0},          # somebody very small
	{"tones": 1.0, "wrong": 90.0, "late": 0.34, "from": 28, "at": Vector2(-6.0, 7.0), "db": -2.0}]           # has never heard the tune

static var now: Choir

var stage := OFF
var window: StringName = &""
var i := -1
var beats := 0
var by_itself := true            ## false: nobody but start() begins it
var sung := 0                    ## in this life
var cost_usec := 0
var _cat: Cat
var _calls: Array[float] = []
var _left := 0.0
var _t := 0.0
var _gone := 0.0
var _late: Array = []            ## [seconds, voice, half tones, long]
var _lights := 0.0
var _robin := false
var _rings := 0


func _init() -> void:
	name = "Choir"
	now = self


func _ready() -> void:
	_cat = World.cat
	Bus.cat_meowed.connect(_meow)
	Bus.spells_end.connect(func(why: StringName) -> void: if why != &"paused": end())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": end())
	Bus.hour_passed.connect(func(_h: int, _d: int) -> void: if _lights > 0.0: _shine.call_deferred())
	set_process(false)


func _exit_tree() -> void:
	if now == self: now = null


func is_on() -> bool: return stage != OFF


## The sill of any window of the house where a cat can sit and look out.
static func sill_at(p: Vector3) -> StringName:
	for w: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[w]
		if o.kind == "window" and RivalWay.is_at(w, p): return w
	return &""


func _meow(kind: StringName, _at: Vector3) -> void:
	if not Input.is_action_pressed(&"meow"): return         # only the key counts: a hungry Smokey meows by itself (Needs)
	if stage == SINGS:
		if _t > 1.2 and sill_at(_cat.global_position) != &"": _sing(true)
		return
	if stage != OFF or not by_itself or kind == &"thunder" or World.state != &"playing": return
	var duel := WindowDuel.now
	if duel and duel.phase in [WindowDuel.CONTEST, WindowDuel.BREAK, WindowDuel.RACE]: return         # that is a fight, not music
	var w := sill_at(_cat.global_position)
	if w == &"":
		_calls.clear()
		return
	_calls.append(World._time)
	while World._time - _calls[0] > WITHIN: _calls.pop_front()
	if _calls.size() >= CALLS: start(w)


func start(w: StringName) -> void:
	if stage != OFF: return
	_calls.clear()
	stage = SINGS
	window = w
	i = -1
	beats = 0
	_t = 0.0
	_left = 0.7
	_gone = 0.0
	_late.clear()
	_robin = false
	_rings = 0
	if WindowDuel.now: WindowDuel.now.sing(w)
	set_process(true)


## It is over in this picture. The windows of the neighbours show the hour again.
func end() -> void:
	_calls.clear()
	if stage == OFF: return
	stage = OFF
	_late.clear()
	_lights = 0.0
	if World.house and World.house.garden: World.house.garden._evening()
	if WindowDuel.now: WindowDuel.now.sung()
	set_process(false)


func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_t += dt
	_left -= dt
	for k in range(_late.size() - 1, -1, -1):
		_late[k][0] -= dt
		if _late[k][0] <= 0.0: _voice(_late.pop_at(k))
	if stage == SINGS:
		_gone = 0.0 if sill_at(_cat.global_position) != &"" else _gone + dt
		if _left <= 0.0: _sing(false)
		if not _robin and _t > 15.0: _call_robin()
		if _gone > LOST: _stop(false)
	elif _left <= 0.0: end()
	cost_usec = Time.get_ticks_usec() - t0


## The next note. in_time: the player has given the beat.
func _sing(in_time: bool) -> void:
	i += 1
	if i >= NOTES:
		_stop(true)
		return
	var note: Array = SONG[i % SONG.size()]
	var long: float = note[1] * BEAT
	_left = long * (1.0 if in_time else DRAG)
	if in_time:
		beats += 1
		_ring()
	for k in VOICES.size():
		var v: Dictionary = VOICES[k]
		if i < int(v.from): continue
		if i == int(v.from): _light(0.16 * (k + 1))
		var wait := randf() * 0.06 if in_time else float(v.late) + randf() * 0.3
		_late.append([wait, k, float(note[0]) - 69.0 + float(v.tones) + randf_range(-0.01, 0.01) * float(v.wrong), long > 1.2])
	var duel := WindowDuel.now
	if duel and duel.sings(): duel.sing_note(float(note[0]) - 69.0 - 0.4 + randf_range(-0.35, 0.35), long)


func _voice(what: Array) -> void:
	var v: Dictionary = VOICES[what[1]]
	Sfx.play(&"choir_long" if what[3] else &"choir_note", _place(v.at), 13.0 + float(v.db), pow(2.0, float(what[2]) / 12.0))


## x metres along the wall, y metres away from it, in the snow.
func _place(at: Vector2) -> Vector3:
	var f := Shell.frame(Plan.OPENINGS[window])
	var p := f * Vector3(at.x, 0.0, -at.y)
	return Vector3(p.x, 0.2, p.z)


## The windows of the neighbours: at least this share of them is lit, whatever the hour says.
func _light(share: float) -> void:
	_lights = maxf(_lights, share)
	_shine()


func _shine() -> void:
	if _lights <= 0.0 or World.house == null or World.house.garden == null: return
	World.house.garden._evening()
	var m: ShaderMaterial = World.house.garden._window_mat
	m.set_shader_parameter("lights", maxf(float(m.get_shader_parameter("lights")), _lights))


## Two glasses of the room answer. They hop a little.
func _ring() -> void:
	var n := 0
	for p in Props.near(_cat.global_position, 4.5):
		if p.surf != "glass" or p.carried or p.is_broken: continue
		Sfx.play(&"tick_glass", p.center(), 4.0, pow(2.0, (float(SONG[i % SONG.size()][0]) - 60.0) / 12.0))
		Sfx.play(&"ice_ring", p.center(), -2.0, pow(2.0, (float(SONG[i % SONG.size()][0]) - 66.0) / 12.0))
		p.sleeping = false
		p.apply_central_impulse(Vector3(randf_range(-0.05, 0.05), 0.42, randf_range(-0.05, 0.05)) * p.mass)
		_rings += 1
		n += 1
		if n == 2: return


func _call_robin() -> void:
	_robin = true
	var h := World.human as Human
	if h and h.mind: h.mind.want(&"choir_please", HumanMind.REACT, self, 12.0)


## Somebody has had enough and throws a snowball. Or the singers have lost their conductor.
func _stop(whole: bool) -> void:
	stage = STOPS
	_late.clear()
	_left = 3.0
	if not whole: return
	sung += 1
	var at := RivalWay.glass(window, 0.35)
	Sfx.play(&"thud_glass", at, 8.0, 0.8)
	Sfx.play(&"snow_burst", at, 6.0, 1.0)
	var duel := WindowDuel.now
	if duel:
		# The snowball belongs to the choir's pane even when Maple sings elsewhere.
		var was := duel.maple.window
		duel.maple.window = window
		duel.maple.fog(at - Shell.frame(Plan.OPENINGS[window]).basis.z * 0.02, 1.0, 0.16)
		if duel.maple.is_here(): duel.maple.window = was
	if World.props: Grains.burst(&"snow", at - Shell.frame(Plan.OPENINGS[window]).basis.z * 0.08, 60, 0.8)
	var cam := World.cam as CatCamera
	if cam: cam.kick(0.3)
	if beats >= 8: Toys.trick(&"choir", "Conductor", 40, _cat.global_position)
	else: Toys.trick(&"choir", "Voice in the choir", 15, _cat.global_position)
	Bus.thought.emit("They love me. All of them. It is a very big house." if beats >= 8 else "I would have sung it faster.", 4.0)
	_late.append([1.5, 3, 1.0, false])                # one has not noticed

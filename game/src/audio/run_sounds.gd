class_name RunSounds
extends Node
## What a run of tricks sounds like: a small tone for every word on the strip of paper, half a tone higher each time (so do the springs, "climbs" in names.gd), a drum roll while the cat hangs in the air for long,
## the stamp, and the three strokes of a drummer who has heard the joke. It also tells the trio how fast it has to play (Music.run). Without the part "tricks" nothing of it happens.

const MOST := 14                               ## half tones, then it stays up there
const LONG := 0.85                             ## seconds in the air from here on are worth a roll
const GAP := 0.052                             ## between two strokes of it

static var row := 0                            ## words since the run began

var rolls := 0                                 ## for the tests
var _roll := -1.0                              ## seconds that it lasts, below 0: none
var _next := 0.0
var _air := 0.0
var _hand := false
var _late: Array = []                          ## [seconds, sound, dB, pitch]
var _run: Node


func _init() -> void:
	name = "RunSounds"
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _ready() -> void:
	row = 0
	_run = Tricks.me.run if Tricks.me else null
	if _run == null:
		set_process(false)
		return
	_run.connect(&"added", _word)
	_run.connect(&"ended", _bank)
	Tricks.me.records.broken.connect(func(_r: StringName, _p: int, _b: int) -> void: _later(0.62, &"record"), CONNECT_DEFERRED)          # after _bank, which forgets what waits
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": forget())


func _exit_tree() -> void: forget()


## The pitch of everything that climbs.
static func lift() -> float: return pow(2.0, mini(row, MOST) / 12.0)


func forget() -> void:
	row = 0
	_roll = -1.0
	_late.clear()
	Music.run = 0.0


func _word(_item: Dictionary, _grew: bool) -> void:
	if _run.has_paper(): Sfx.ui(&"run_tick")
	row += 1
	if _run.has_paper(): Music.run = _run.factor()


## The run counts. Who has done nothing worth a piece of paper hears nothing.
func _bank(bill: Dictionary) -> void:
	forget()
	if not bill.paper: return
	_later(0.10, &"run_bank")
	if bill.points < 100: return
	var hot: float = clampf(bill.points / 600.0, 0.0, 1.0) * 5.0
	for s: Array in [[0.30, &"drum_snare", 1.0, 1.0], [0.42, &"drum_snare", -1.0, 0.72], [0.60, &"drum_crash", 1.0, 1.0], [0.605, &"drum_kick", 7.0, 1.0]]: _late.append([s[0], s[1], float(s[2]) + hot, s[3]])
	if bill.points >= 500: for i in 4: _late.append([0.14 + i * 0.04, &"drum_snare", -9.0 + i * 3.0, 1.25 - i * 0.05])


func _later(seconds: float, sound: StringName, db := 0.0) -> void: _late.append([seconds, sound, db, 1.0])


func _process(dt: float) -> void:
	for l: Array in _late:
		l[0] -= dt
		if l[0] > 0.0: continue
		if String(l[1]).begins_with("drum"): Sfx.play(l[1], Vector3.ZERO, l[2], l[3])
		else: Sfx.ui(l[1], l[2])
	_late = _late.filter(func(l: Array) -> bool: return l[0] > 0.0)
	_fly(dt)


## How long will it be until the paws touch something? The roll begins as soon as that is known, not when it is over.
func _fly(dt: float) -> void:
	var c := World.cat as Cat
	var up: bool = c != null and _run.is_on() and c.mode in [Cat.Mode.FALL, Cat.Mode.FLOAT, Cat.Mode.FLOP, Cat.Mode.LEAP] and (c.mode != Cat.Mode.FLOP or c.velocity.length() > 1.5 and not c.is_on_floor())
	if not up:
		if _roll > 0.25 and c != null: Sfx.play(&"drum_kick", Vector3.ZERO, 6.0)          # the landing
		if _roll > 0.6: Sfx.play(&"drum_crash", Vector3.ZERO, -5.0)
		_roll = -1.0
		_air = 0.0
		return
	_air += dt
	if _roll < 0.0:
		if _air < 0.08: return
		var left := 2.0 if c.mode == Cat.Mode.FLOAT else (c.velocity.y + sqrt(maxf(c.velocity.y * c.velocity.y + 2.0 * CatArc.G * maxf(_below(c), 0.0), 0.0))) / CatArc.G
		if _air + left < LONG: return
		_roll = 0.0
		_next = 0.0
		rolls += 1
	_roll += dt
	_next -= dt
	if _next > 0.0: return
	_next = GAP * randf_range(0.92, 1.08)
	_hand = not _hand
	var goes := clampf(_roll / 1.2, 0.0, 1.0)
	Sfx.play(&"drum_snare" if _hand else &"drum_tap", Vector3.ZERO, lerpf(-15.0, -5.0, goes) - 6.0 * clampf((_roll - 3.0) / 3.0, 0.0, 1.0), lerpf(0.98, 1.1, goes))


static func _below(c: Cat) -> float:
	var p := c.global_position
	var h := World.ray(p + Vector3.UP * 0.1, p + Vector3.DOWN * 4.0, World.L_WORLD)
	return p.y - (h.position.y if not h.is_empty() else 0.0)

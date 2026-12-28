class_name StareDown
extends RefCounted
## One contest at one pane, nose to nose with Maple. Whoever looks away has lost. WindowDuel begins it and asks tick() in every tick of the physics.
## Maple stares, and now and then it lifts a paw, takes a breath for a hiss, or looks aside. All of that can be seen in time.
##   begin(nerve)    nerve: of Smokey, less than 1 when Smokey comes late        tick(dt)   0 it goes on, 1 won, -1 lost. words says why        stop()

enum { STARE, SLAP, HISS, BLINK }

const TURN_AWAY := 1.3           ## seconds without looking that lose it
const STARES := 0.085            ## nerve that a stare costs Maple in a second
const BRAVE := 0.12              ## and what it wins when Smokey winces. So staring alone wins nothing
const LOOSE := 0.24              ## a slap may come so much later than its own
const SHARP := Vector2(-0.36, 0.08)          ## and this is a high five: seconds after its hit
const SOON := 0.05               ## faster than this is no answer, it is chance

var duel: WindowDuel
var view := StareView.new()
var act := STARE
var hers := 1.0                  ## the nerve of Maple
var mine := 1.0                  ## and of Smokey
var words := ""
var fives := 0
var _t := 0.0
var _a := 0.0                    ## seconds of this act
var _next := 0.0                 ## seconds until its next act
var _tell := 0.75                ## seconds that the paw is up
var _was := -1                   ## what the player did last. Twice the same frightens only half as much
var _pawed := -9.0               ## when the key was pressed
var _meowed := -9.0
var _hit := 0                    ## in this act: 1 the paw is on the way or it hisses, 2 the paw has hit
var _wrong := false              ## the player has answered with the wrong thing
var _away := 0.0
var _side := 1.0
var _again := 0.0                ## then the stalk key counts again
var _drop := 0.0                 ## then its paw comes down
var _fright := 0.0
var _focus: Node3D
var _paw: CatPaw


func _init(of: WindowDuel) -> void: duel = of


func begin(nerve := 1.0, first := true) -> void:
	act = STARE
	hers = 1.0
	mine = nerve
	words = ""
	_t = 0.0
	_a = 0.0
	_next = 2.4 if first else 1.5
	_tell = clampf(0.78 - 0.03 * mini(duel.wins, 5), 0.6, 0.78)
	_was = -1
	_pawed = -9.0
	_meowed = -9.0
	_away = 0.0
	_again = 0.0
	_drop = 0.0
	_paw = duel.cat.get_node("Paw") as CatPaw
	var c := duel.maple.c
	c.act(&"sit")
	c.mood(0.0, 0.1, 0.6)
	duel.maple.voice(&"meow_growl", 0.7)
	duel.say("Do not look away!", "stalk")
	if duel.cat.attention == null:
		_focus = c.body._eyes[0]
		duel.cat.attention = _focus


func stop() -> void:
	var cat := duel.cat
	if is_instance_valid(cat):
		# Releasing a stare after the contest must not release a pounce.
		if duel.phase == WindowDuel.CONTEST:
			cat.stalking = false
			cat.wiggle = 0.0
		if _focus and is_same(cat.attention, _focus): cat.attention = null
		cat.look(&"rival", {})
	_focus = null
	var c := duel.maple.c
	if is_instance_valid(c):
		c.cat.look(&"fright", {})
		c.paw(null)
		c.hiss(0.0)
	_fright = 0.0
	_drop = 0.0


func tick(dt: float) -> int:
	_t += dt
	_a += dt
	var stare := _keys(dt)
	view.lead(duel.maple.window, duel.cat, duel.maple.c)
	_away = 0.0 if duel.is_at() and _faces() else _away + dt
	if _away > TURN_AWAY: return _end(-1, "I looked away.")
	if stare:
		if act == STARE: hers -= STARES * dt
		mine = minf(mine + 0.02 * dt, 1.0)
	elif _t - maxf(_pawed, _meowed) > 2.5: mine -= 0.05 * dt
	if _drop > 0.0:
		_drop -= dt
		if _drop <= 0.0: duel.maple.c.paw(null)
	if _fright > 0.0:
		_fright -= dt
		if _fright <= 0.0: duel.maple.c.cat.look(&"fright", {})
	match act:
		STARE: _stares(dt)
		SLAP: _slaps()
		HISS: _hisses()
		BLINK: _blinks()
	_show_faces(stare)
	if hers <= 0.0: return _end(1, "It looked away!")
	if mine <= 0.0: return _end(-1, "I looked away first.")
	return 0


func _end(how: int, why: String) -> int:
	words = why
	stop()
	return how


## The nose or the eye of the player points to it.
func _faces() -> bool:
	var d := duel.maple.at() - duel.cat.global_position
	d.y = 0.0
	d = d.normalized()
	var v := duel.cat.view_dir()
	v.y = 0.0
	return duel.cat.ahead().dot(d) > 0.25 or v.normalized().dot(d) > 0.6


## True while Smokey stares. At a pane there is nowhere to pounce, so the stalk key only stares here.
func _keys(dt: float) -> bool:
	var cat := duel.cat
	if not cat.listening(): return false
	var stare := Input.is_action_pressed(&"stalk")
	var paw := Input.is_action_just_pressed(&"paw")
	if cat.stalking and (not stare or paw):
		cat.stalking = false
		cat.wiggle = 0.0
		if paw: _again = 0.5
	if _again > 0.0:
		_again -= dt
		if _again <= 0.0 and stare: cat.acts._stalk = 0.0            # back to the stare without a new press
	if paw: _pawed = _t
	if _paw.mode == CatPaw.SWAT and _paw.motion:                     # the glass is meant, not the flower pot beside it
		_paw.target = null
		_paw.motion.paw_target = duel.maple.mark(cat) + duel.maple.into() * 0.04
		_paw.motion.paw_side = _paw._side(_paw.motion.paw_target)
	if Input.is_action_just_pressed(&"meow"):
		_meowed = _t
		Sfx.play(&"meow_hiss", cat.global_position + Vector3.UP * 0.2, 0.0, 1.12)
		duel.maple.fog(duel.maple.pane_at(cat.global_position + Vector3.UP * 0.21, 0.02), 0.8, 0.07)
	return stare


## A key that was pressed in this tick.
func _just(at: float) -> bool: return at >= _t - 0.0001


# =====================================================================  what Maple does

func _start(what: int) -> void:
	act = what
	_a = 0.0
	_hit = 0
	_wrong = false
	_drop = 0.0
	var m := duel.maple
	match what:
		SLAP:
			m.lift_paw(duel.cat)
			duel.say("It lifts a paw. Hit back!", "paw")
		HISS:
			m.c.act(&"arch")
			m.c.mood(0.0, 0.3, 1.0)
			m.voice(&"meow_growl", 0.4)
			duel.say("It takes a breath. Hiss back!", "meow")
		BLINK:
			_side = -_side
			m.c.look_to(m.at() + m.into().cross(Vector3.UP) * 1.6 * _side + Vector3.UP * 0.6)
			duel.say("It looks aside. NOW!", "paw")


## It stares again. words: they are said now, else those of the last act stay for a while.
func _calm(seconds: float, says := true) -> void:
	act = STARE
	_a = 0.0
	_next = seconds
	_drop = 0.28
	duel.maple.c.hiss(0.0)
	duel.maple.c.look_to(duel.cat)
	if says: duel.say("Do not look away!", "stalk")


## Something that it did not expect: a little fright, and mostly it answers in the same way.
func _stares(dt: float) -> void:
	if not duel.maple.is_settled(): return
	_next -= dt
	if _a > 0.8 and _next > 0.4: duel.maple.sit_beside(duel.cat)
	for what: int in [SLAP, HISS]:
		if not _just(_pawed if what == SLAP else _meowed) or _next < 0.05: continue
		hers -= 0.035 if _was == what else 0.07
		_was = what
		if randf() < 0.75:
			_start(what)
			return
	if _next > 0.0: return
	var r := randf()
	_start(SLAP if r < 0.42 else (HISS if r < 0.74 else BLINK))


func _slaps() -> void:
	var m := duel.maple
	if _just(_meowed): _miss()
	if _a >= _tell and _hit == 0:
		_hit = 1
		m.c.paw(m.mark(duel.cat), true)
	var ago := _a - _tell - WindowCat.HIT             # so long ago it has hit
	if ago < 0.0: return
	if _hit == 1:
		_hit = 2
		bang(m.mark(duel.cat), 1.0)
	if _t - _pawed < _a - SOON:                       # the player has slapped since the paw went up
		var off := ago - (_t - _pawed)
		hers -= 0.27
		_was = SLAP
		_winces()
		if off > SHARP.x and off < SHARP.y:
			hers -= 0.08
			fives += 1
			var at := m.mark(duel.cat)
			bang(at, 1.3)
			Toys.trick(&"high_five", "High five through glass", 15, at)
			Bus.moment.emit(0.45, at)
			duel.say("High five!")
		else: duel.say("Paw against paw.")
		_calm(1.6, false)
	elif ago > LOOSE:
		mine -= 0.24
		_shock()
		_calm(randf_range(1.3, 2.2))


func _hisses() -> void:
	var m := duel.maple
	if _just(_pawed): _miss()
	if _a >= 0.42 and _hit == 0:
		_hit = 1
		m.c.hiss(0.9)
		Sfx.play(&"meow_hiss", m.pane(), 6.0, 0.84)
		m.fog(m.pane_at(m.c.nose() - Vector3.UP * 0.02, -0.02), 0.9, 0.085)
	if _hit == 1 and _t - _meowed < _a - SOON:
		hers -= 0.30
		_was = HISS
		_winces()
		duel.say("Mine was louder.")
		_calm(1.5, false)
	elif _a > 1.4:
		mine -= 0.20
		_shock()
		_calm(randf_range(1.3, 2.2))


func _blinks() -> void:
	if _just(_pawed) or _just(_meowed):
		hers -= 0.30
		_was = -1
		_winces()
		Sfx.play(&"meow_hurt", duel.maple.pane(), 0.0, 0.9)
		duel.say("It did not see that coming.")
		_calm(1.4, false)
	elif _a > 1.15:
		hers = minf(hers + 0.04, 1.0)
		_calm(randf_range(1.0, 1.8))


## A paw against a hiss, or the other way round. It counts once in each act.
func _miss() -> void:
	if _wrong: return
	_wrong = true
	mine -= 0.10
	_shock()


# =====================================================================  faces

## The paw of Smokey has met the glass.
func swatted(what: Variant) -> void:
	if what is Node and String((what as Node).name).begins_with("Glass"): bang(duel.maple.mark(duel.cat), 0.8)


func bang(at: Vector3, strong: float) -> void:
	duel.maple.bang(at, strong)
	var cam := World.cam as CatCamera
	if cam: cam.kick(0.16 * strong)


func _winces() -> void:
	duel.maple.c.hiss(0.0)
	duel.maple.c.act(&"arch")
	duel.maple.c.cat.look(&"fright", {"puff": 1.0, "pupil": 1.0})
	_fright = 0.7


func _shock() -> void:
	hers = minf(hers + BRAVE, 1.0)
	duel.cat.look(&"rival", {"puff": 0.75, "pupil": 1.0})
	var cam := World.cam as CatCamera
	if cam: cam.kick(0.3)


## One sees in both faces who is about to lose.
func _show_faces(stare: bool) -> void:
	var c := duel.maple.c
	var fear := clampf(1.0 - hers, 0.0, 1.0)
	if act != HISS: c.mood(0.0, fear * fear, clampf(1.1 - fear, 0.2, 0.7))
	if act == STARE and _a > 0.6 and c._act == &"arch": c.act(&"sit")
	var worry := clampf(1.0 - mine, 0.0, 1.0)
	duel.cat.look(&"rival", {"puff": worry * 0.7, "pupil": 0.35 if stare else 0.4 + worry * 0.5})

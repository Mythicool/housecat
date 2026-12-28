class_name GardenDuel
extends Node3D
## On the east lawn two cats settle which one owns the snow.
## No changes to movement, health or the camera. A meow takes up a challenge,
## and walking away always ends it. The first cat to win two exchanges wins.

enum Phase { IDLE, APPROACH, TELL, POUNCE, POINT, CHANGE }
enum Move { ARCH, PAW, STALK }

const LAWN := Rect2(3.8, 8.2, 6.7, 3.9)
const CENTRE := Vector3(6.55, 0.0, 10.25)
const BANK := Vector3(9.45, 0.0, 9.25)
const REACH := 2.65
const PATTERNS := [[Move.ARCH, Move.PAW, Move.STALK], [Move.STALK, Move.PAW, Move.ARCH]]

var phase := Phase.IDLE
var move := Move.ARCH
var rival: SecondCat
var watcher: SecondCat
var mine := 0
var theirs := 0
var wins := 0
var losses := 0
var escapes := 0
var _which := 0
var _cat: Cat
var _cue := DuelCue.new()
var _left := 0.0
var _step := 0.0
var _mark := Vector3.ZERO
var _start := Vector3.ZERO
var _bearing := Vector3.ZERO
var _greeted := false
var _focus: Node3D


func _init() -> void:
	name = "GardenDuel"
	process_priority = -8 # after both visitors move, before their skeletons


func _ready() -> void:
	_cat = World.cat
	var paw := _cat.get_node_or_null("Paw") as CatPaw
	if paw: paw.swatted.connect(_swatted)
	Bus.spells_end.connect(_sleep)


func _exit_tree() -> void:
	_look_away()
	_cue.clear()


static func _snow(p: Vector3) -> Vector3:
	p.x = clampf(p.x, LAWN.position.x + 0.22, LAWN.end.x - 0.22)
	p.z = clampf(p.z, LAWN.position.y + 0.22, LAWN.end.y - 0.22)
	p.y = GardenRivals.floor_at(p.x, p.z)
	return p


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _wake() -> void:
	rival = GardenRivals.make(self, _which, _snow(CENTRE))
	watcher = GardenRivals.make(self, 1 - _which, _snow(BANK))
	watcher.act(&"loaf")
	rival.act(&"sit")
	rival.look_to(_cat)
	watcher.look_to(rival.at)


func _sleep(why: StringName) -> void:
	# A pause stops the clock without retiring the neighbours or their score.
	if why == &"paused": return
	_look_away()
	_cue.clear()
	if is_instance_valid(rival): rival.queue_free()
	if is_instance_valid(watcher): watcher.queue_free()
	rival = null
	watcher = null
	phase = Phase.IDLE
	_greeted = false


func _look_away() -> void:
	if is_instance_valid(_cat) and _focus and is_same(_cat.attention, _focus):
		_cat.attention = null
	_focus = null


## Do less bone work only when both neighbours are resting far outside
## the picture. Their bodies, shadows and interaction checks stay live.
func _process(_dt: float) -> void:
	if not rival: return
	var distant := phase == Phase.IDLE and not rival.goes() and not watcher.goes() \
			and _resting_offscreen()
	rival.motion.idle_skip = 0 if distant else -1
	watcher.motion.idle_skip = 1 if distant else -1


func _resting_offscreen() -> bool:
	if not World.house.view or not World.house.view.also.is_empty(): return false
	var camera := get_viewport().get_camera_3d()
	if not camera: return false
	var planes := camera.get_frustum()
	for guest: SecondCat in [rival, watcher]:
		if guest.cat.pose not in [&"sit", &"loaf"] or guest.cat.pose_time < 0.5: return false
		if _cat.global_position.distance_squared_to(guest.at) < 25.0: return false
		var outside := false
		for plane: Plane in planes:
			if plane.distance_to(guest.at) > 1.0:
				outside = true
				break
		if not outside: return false
	return true


func _physics_process(dt: float) -> void:
	if not is_instance_valid(_cat) or World.state != &"playing": return
	var p := _cat.global_position
	# No rigs, prompts or ground queries in the house.
	if p.z < 5.28 or p.x < -1.5 or p.z > 16.0:
		if rival:
			if _playing(): escapes += 1
			_sleep(&"away")
		return
	if not rival: _wake()
	var delta := _flat(p - rival.at)
	var dist := delta.length()
	var inside := LAWN.has_point(Vector2(p.x, p.z))
	if inside and dist < 2.85 and phase != Phase.CHANGE and not _cat.is_busy() and not _cat.stalking:
		if _cat.attention == null:
			_focus = rival.body._eyes[0]
			_cat.attention = _focus
	else: _look_away()
	if _playing() and (not inside or not _cat.listening() or dist > 3.25 or _flat(p - _start).length() > 2.45 or _cat.mode in [Cat.Mode.CARRIED, Cat.Mode.RIDE, Cat.Mode.FLOAT]):
		_retire()
		return
	_left -= dt
	match phase:
		Phase.IDLE:
			_idle(inside, dist)
		Phase.APPROACH:
			_close(dt, dist)
		Phase.TELL:
			_answer()
		Phase.POUNCE:
			if not rival.goes():
				var missed := _flat(p - _mark).length() > 0.46 or p.y > _mark.y + 0.28
				_point(missed, "Missed!" if missed else "Tagged!")
		Phase.POINT:
			if _left <= 0.0 and not rival.goes():
				if mine == 2 or theirs == 2: _change()
				else: _approach()
		Phase.CHANGE:
			if not rival.goes() and not watcher.goes():
				phase = Phase.IDLE
				watcher.act(&"loaf")
				watcher.look_to(rival.at)
				rival.act(&"sit")
				rival.look_to(_cat)
				_greeted = false
				_cue.clear()


func _playing() -> bool:
	return phase in [Phase.APPROACH, Phase.TELL, Phase.POUNCE] or (phase == Phase.POINT and maxi(mine, theirs) < 2)


func _face() -> void:
	var d := rival.at - _cat.global_position
	rival.turn_to(atan2(d.x, d.z))


func _idle(inside: bool, dist: float) -> void:
	# Sidestep a cat that runs straight at either neighbour. Both are
	# visitors, so neither is a solid obstacle to jumps across the lawn.
	_yield_to_player(rival, &"sit")
	_yield_to_player(watcher, &"loaf")
	if dist < 4.2:
		if not rival.goes(): _face()
		if not _greeted:
			_greeted = true
			_call(&"meow_question")
	else: _greeted = false
	if not inside or dist > REACH or rival.goes() or not _cat.listening() or _cat.is_busy() or _cat.stalking:
		_cue.clear()
		return
	_cue.show("Challenge %s" % rival.name, "meow")
	if Input.is_action_just_pressed(&"meow"):
		mine = 0
		theirs = 0
		_start = _cat.global_position
		watcher.act(&"sit")
		_approach()


func _yield_to_player(guest: SecondCat, resting: StringName) -> void:
	if guest.goes(): return
	var d := _flat(guest.at - _cat.global_position)
	if d.length() > 0.57 and (d - _flat(_cat.velocity) * 0.25).length() > 0.42:
		guest.act(resting)
		return
	var side := _cat.global_basis.x
	if side.dot(d) < 0.0: side = -side
	var spot := _snow(guest.at + side * 0.88)
	if spot.distance_to(guest.at) < 0.55: spot = _snow(guest.at - side * 0.88)
	guest.jump_to(spot, 0.12, 0.09)


func _call(sound: StringName) -> void:
	rival.speak(0.54)
	Sfx.play(sound, rival.at + Vector3.UP * 0.22, 0.0, 0.91 if _which == 0 else 1.14)


func _score() -> String:
	return "Me  %d  -  %d  %s" % [mine, theirs, rival.name]


func _approach() -> void:
	phase = Phase.APPROACH
	move = PATTERNS[_which][(mine + theirs + (wins + losses) / 2) % 3]
	_left = 4.5
	_step = 0.0
	rival.stop()
	rival.mood(0.15, 0.05, 0.25)
	# Approach on a flank. A head-on bluff is invisible behind Smokey's
	# tail in the low chase camera. Hold this line even if the view turns.
	_bearing = _flat(rival.at - _cat.global_position).normalized()
	var eye := _flat(_cat.view_dir()).normalized()
	if _bearing.dot(eye) > 0.84:
		_bearing = eye.rotated(Vector3.UP, 0.69 if _which == 0 else -0.69)
	_cue.show("First to two. Walk away to quit." if mine + theirs == 0 else "Watch the paws...", "", _score())


func _close(dt: float, dist: float) -> void:
	if _left <= 0.0:
		_retire()
		return
	if rival.cat.mode == Cat.Mode.LEAP: return
	var reach := 0.66 if move == Move.PAW else (1.3 if move == Move.STALK else 1.0)
	var p := _cat.global_position
	var target := _snow(p + _bearing * reach)
	if _flat(target - p).length() < reach - 0.17:
		_bearing = _flat(CENTRE - p).normalized()
		target = _snow(p + _bearing * reach)
	_step -= dt
	if dist < reach - 0.17 and _step <= 0.0:
		rival.jump_to(target, 0.09, 0.14)
		_step = 0.3
		return
	if _flat(target - rival.at).length() > 0.08:
		if _step <= 0.0:
			rival.go([target], 1.45 + _which * 0.28)
			_step = 0.2
		return
	if rival.goes(): rival.stop()
	_face()
	var facing := Vector3.FORWARD.rotated(Vector3.UP, rival.yaw).dot(-_bearing)
	if _left < 3.45 and facing > 0.96 and absf(rival.cat.turn) < 0.5 and _cat.mode == Cat.Mode.GROUND:
		_tell()


func _tell() -> void:
	phase = Phase.TELL
	_mark = _cat.global_position
	_left = 2.05 if _which == 0 else 1.65
	match move:
		Move.ARCH:
			rival.act(&"arch")
			rival.mood(0.0, 0.6, 0.55)
			rival.hiss(_left)
			Sfx.play(&"meow_hiss", rival.at, -3.0)
			_cue.show("Meow back!", "meow", _score())
		Move.PAW:
			rival.paw(rival.at.lerp(_mark, 0.43) + Vector3.UP * 0.20)
			_call(&"meow_chirp")
			_cue.show("Face %s and tap paws!" % rival.name, "paw", _score())
		Move.STALK:
			rival.act(&"stalk")
			_call(&"meow_growl")
			_left -= 0.55
			_cue.show("Dodge the pounce!", "dodge", _score())


func _answer() -> void:
	if move == Move.STALK:
		if _left <= 0.0:
			# The take-off commits to the original spot. Even on a miss
			# the paws stop short, never through the other cat.
			phase = Phase.POUNCE
			var away := _flat(rival.at - _mark).normalized()
			rival.jump_to(_snow(_mark + away * 0.58), 0.10, 0.12)
		return
	if Input.is_action_just_pressed(&"meow"):
		_point(move == Move.ARCH, "My snow!" if move == Move.ARCH else "Too loud!")
	elif _left <= 0.0:
		_point(false, "Too slow!")


func _swatted(_what: Node, _at: Vector3) -> void:
	if phase != Phase.TELL or move == Move.STALK or not _cat.listening(): return
	if move == Move.ARCH:
		_point(false, "Bluffed!")
		return
	var d := _flat(rival.at - _cat.global_position)
	var close := d.length() < 0.88 and _cat.ahead().dot(d.normalized()) > 0.53
	_point(close, "Tap!" if close else "Out of reach!")


func _point(won: bool, words: String) -> void:
	phase = Phase.POINT
	rival.stop()
	rival.hiss(0.0)
	rival.mood(0.55, 0.0, 0.0)
	if won:
		mine += 1
		var away := _flat(rival.at - _cat.global_position).normalized()
		rival.jump_to(_snow(rival.at + away * 0.57), 0.10, 0.18)
		_call(&"meow_trill")
	else:
		theirs += 1
		if move == Move.ARCH: rival.act(&"sit")
		else: rival.paw(rival.at.lerp(_cat.global_position, 0.45) + Vector3.UP * 0.13, true)
		_call(&"meow_play")
	_left = 1.05
	if mine == 2:
		wins += 1
		words = "I won! This snow is mine."
		Bus.trick.emit(&"garden_duel", "King of the snow", 45 if theirs == 0 else 30, _cat.global_position)
	elif theirs == 2:
		losses += 1
		words = "%s wins. I was just warming up." % rival.name
	if maxi(mine, theirs) == 2: _left = 2.35
	_cue.show(words, "", _score())


func _retire() -> void:
	escapes += 1
	_cue.clear()
	Bus.thought.emit("It was only snow.", 2.0)
	_change()


func _change() -> void:
	_look_away()
	phase = Phase.CHANGE
	rival.stop()
	rival.hiss(0.0)
	rival.mood(0.55, 0.0, 0.0)
	rival.look_to(null)
	rival.go([_snow(Vector3(8.3, 0, 8.85)), _snow(BANK)], 2.15)
	watcher.look_to(_cat)
	watcher.go([_snow(Vector3(8.1, 0, 10.9)), _snow(CENTRE)], 1.55)
	var previous := rival
	rival = watcher
	watcher = previous
	_which = 1 - _which
	_cue.clear()

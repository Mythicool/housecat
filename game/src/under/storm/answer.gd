extends RefCounted
## The house above has heard forty keys. One breath of silence, a voice, steps, a plug, a click, and a howl that grows. A list of moments, and tick() plays them.
##   MOTOR  second in which the motor runs up        UP  second in which things begin to fall up
## The steps and the voice belong to the part "above". Without it (a test of this part alone) only the sounds come.

const Loud := preload("res://src/under/above/loud.gd")
const Way := preload("res://src/under/storm/way.gd")

const MOTOR := 11.4
const UP := 14.0
const STANDS := Vector3(33.0, 24.0, -3.2)          ## over the first crack
const CUES := [3.7, 4.9, 5.5, 9.8, 10.4, 10.75, 11.25]

var time := 0.0

var _under: Node3D
var _mouth: Node3D
var _next := 0
var _shaded := -1


func _init(under: Node3D, mouth: Node3D) -> void:
	_under = under
	_mouth = mouth


func above() -> Node: return _under.call(&"part", &"above")


func _say(line: String, mood: StringName) -> void:
	var a := above()
	if a: a.say(line, mood)
	else: Loud.say(_mouth, line, mood)


func _come() -> void:
	var a := above()
	if a == null: return
	a.walk.go_to(STANDS)
	a.walk._way = a.walk._way.slice(-6)
	a.walk._pace = 0.62


func start() -> void:
	time = 0.0
	_next = 0
	var a := above()
	if a: a.stop()


func tick(dt: float, own_sound := true) -> void:
	time += dt
	hush()
	# Keep only times, since a callback which captures this RefCounted keeps it alive.
	while _next < CUES.size() and time >= CUES[_next]:
		match _next:
			0: Bus.moment.emit(0.95, World.cat.global_position)
			1: _say("WHAT is that. WHAT. IS. THAT.", &"scold")
			2: _come()
			3: if own_sound: Loud.dull(&"drawer_open", STANDS + Vector3(4, 1, 2), 18.0, 0.45, 900.0)
			4: Loud.dull(&"thud_wood", STANDS, 20.0, 0.62, 700.0)
			5: if own_sound: Loud.dull(&"switch", STANDS + Vector3(-3, 0, 0), 26.0, 0.42, 2600.0)
			6: if own_sound: Loud.dull(&"switch", STANDS, 30.0, 0.60, 5000.0)
		_next += 1


## Nobody comes to look while this goes on, the keys were loud enough for a week.
func hush() -> void:
	var a := above()
	if a: a.raise(-1.0)


# --- afterwards ---

func grumble() -> void: _say("blah. blah. MICE. blah.", &"sigh")


func go() -> void:
	var a := above()
	if a == null: return
	a.walk.feet.append(Vector3(38.0, 24.0, -1.0))
	a.walk.go_off(0.9)


# --- the boards below the nozzle ---

## They gape where it sucks at a crack, and bend where it is dragged over them.
func bend(now: float) -> void:
	var crack := Way.crack(now)
	if _shaded >= 0 and crack != _shaded: _under.air.shade(_shaded, 0.0)
	_shaded = crack
	if crack >= 0: _under.air.shade(crack, 0.92)
	var a := above()
	if a == null: return
	var p := Way.at(now)
	var over := crack >= 0
	a.boards.gape(p.x, p.z, 0.40 + 0.05 * sin(now * 23.0) if over else 0.0)
	a.boards.press(0, Vector3(p.x, 24.0, p.z), 0.0 if over else 0.13 + 0.02 * sin(now * 31.0))


func flat() -> void:
	if _shaded >= 0: _under.air.shade(_shaded, 0.0)
	_shaded = -1
	var a := above()
	if a == null: return
	a.boards.gape(0.0, 0.0, 0.0)
	a.boards.press(0, Vector3.ZERO, 0.0)

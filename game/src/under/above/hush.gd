extends RefCounted
## The steps have stopped, right overhead. Silence, a creak. Who makes no noise for six seconds hears "blah blah nothing".
## Every noise begins the six seconds again, and from the level of the eye on somebody kneels down.
##   result: &"" as long as it goes on, &"quiet" nobody is here, &"loud" somebody is

const Loud := preload("res://src/under/above/loud.gd")

const QUIET := 6.0
const AT_MOST := 22.0
const STILL := 2.6               ## metres per second: who runs is heard
const LISTENS := ["blah?", "Hm?", "Hello?"]
const NOTHING := ["blah blah nothing.", "Hm. blah. The pipes.", "blah blah. MICE."]

var result: StringName = &""
var silence := 0.0
var time := 0.0

var _part: Node3D
var _creaks := 0


func _init(part: Node3D) -> void: _part = part


func start() -> void:
	result = &""
	silence = 0.0
	time = 0.0
	_creaks = 0
	_part.get_tree().call_group(&"under_hush", &"hush", QUIET)
	for id: StringName in [&"bunnies", &"sleeper"]:
		var p: Node = _part.under.part(id)
		if p and p.has_method(&"hush"): p.hush(QUIET)


func heard() -> void: silence = 0.0


func tick(dt: float) -> bool:
	time += dt
	silence += dt
	var cat := World.cat as Cat
	if cat.velocity.length() > STILL: silence = 0.0
	if _creaks == 0 and time > 1.1: _creak(0.10)
	if _creaks == 1 and time > 2.0:
		_creaks = 2
		Loud.say(_part.mouth, LISTENS.pick_random(), &"calm", true)
	if _creaks == 2 and time > 3.9: _creak(0.14)
	if time > 2.6 and _part.level() >= _part.EYE: result = &"loud"
	elif silence >= QUIET:
		result = &"quiet"
		Loud.say(_part.mouth, NOTHING.pick_random(), &"sigh", true)
		Bus.trick.emit(&"under_quiet", "Nobody here", 25, cat.global_position)
	elif time > AT_MOST: result = &"loud" if _part.level() >= _part.EYE * 0.8 else &"over"
	return result == &""


## Somebody shifts their weight.
func _creak(deep: float) -> void:
	_creaks += 1
	var at: Vector3 = _part.walk.place()
	_part.boards.press(_creaks % 2, at, deep)
	Loud.dull(&"floor_creak", at, 20.0, 0.45, 1500.0)
	_part.walk._let_fall(Vector3(at.x, 23.95, roundf(at.z / 3.2) * 3.2), 0.25)

class_name Dares
extends Node
## Thirty dares, from easy to mad. Three are open at a time, the next one of the list comes when one is done. note() hears everything that happens and asks the open ones.
## A row of LIST: [id, words, needs]. needs "human" = only with Robin in the house. The test for it stands in _is() under the same id.

signal won(id: String, words: String)

const OPEN := 3
const LIST := [
	# where a new player gets by chance
	["meow_air", "Meow in the air", ""],
	["splat", "Splat. From the height of a cupboard", ""],
	["sofa2", "Two flips off the sofa", ""],
	["sled5", "Five metres by box. No stamp needed", ""],
	["break_air", "Break something while you fly", ""],
	["puddle", "Robin finds the puddle that you made", "human"],
	["fridge", "From the toaster to the fridge", ""],
	["bowl5", "Bowl over five things", ""],
	["slide_room", "Arrive in another room on your belly", ""],
	["box", "End a run of 100 in a box", ""],
	# with a plan
	["cucumber", "Meet the green one far from the kitchen", ""],
	["robin2", "Make Robin sit down twice in a minute", "human"],
	["soup", "Be a soup. Fall off the table with the bowl", ""],
	["wash300", "Do something worth 300. Then wash a paw", ""],
	["cloth", "Pull the cloth. The plates stay", ""],
	["lamp", "Leave by the lamp", ""],
	["door", "Drive the tall one into a door", "human"],
	["tow2", "Let the robot drag you through two rooms", ""],
	["sock", "Take the sock. There is a foot in it", "human"],
	["eyes", "End a run of 200 and look Robin in the eye", "human"],
	["triple", "Turn three times before the floor comes", ""],
	["wall4", "Four walls, no floor", ""],
	["thrown3", "Be thrown by three different things in one run", ""],
	["rodeo", "Stay on the angry robot until it is over", ""],
	["bounce5", "Bounce five times. The floor is not invited", ""],
	# for a legend
	["clean300", "Ruin nothing for a whole run of 300", ""],
	["coffee", "Catch the coffee before the floor does", "human"],
	["night", "A run of 200 while everyone sleeps", ""],
	["chicken", "Dinner for one, under the furniture", ""],
	["run1000", "A run of 1000. Nobody will believe you", ""],
]
const PAYS := 100                ## points into the day

var open: Array = []             ## ids
var done := {}                   ## id -> day
var _log: Array = []             ## [clock, what, id]
var _clock := 0.0
var _launched: StringName = &""  ## what threw the cat in this flight
var _thrown := {}                ## in this run
var _flips := 0
var _bounces := 0
var _high := -1e9
var _up := false
var _lakes: Array = []           ## [clock, place] of what the cat has spilled in the last minutes
var _slid_in: StringName = &""   ## the room in which the belly slide began
var _towed := {}                 ## rooms of this ride behind the robot


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void:
		_launched = by
		_high = World.cat.global_position.y if World.cat else 0.0
		if by != &"": _thrown[by] = true
		note(&"launch", by))
	Bus.trick.connect(func(id: StringName, words: String, points: int, _p: Vector3) -> void:
		if id in [&"flip", &"roll", &"corkscrew"]: _flips += 1
		if id == &"bounce": _bounces += 1
		note(&"trick", id, {"words": words, "points": points, "pos": _p}))
	Bus.human_slipped.connect(func(c: StringName, _d: Array, p: Vector3) -> void: note(&"slip", c, {"pos": p}))
	Bus.spilled.connect(func(_k: StringName, at: Vector3, _l: float, by_cat: bool) -> void: if by_cat: _lakes.append([_clock, at]))
	Bus.cat_did.connect(func(verb: StringName, _w: Node) -> void: if verb == &"slide": _slid_in = _room())
	Bus.cat_meowed.connect(func(k: StringName, _p: Vector3) -> void: note(&"meow", k))
	Bus.prop_broke.connect(func(p: Node, _at: Vector3, by_cat: bool) -> void: if by_cat: note(&"broke", (p as Prop).kind if p is Prop else &""))
	fill()


static func row(id: String) -> Array:
	for r: Array in LIST: if r[0] == id: return r
	return []


## Up to three open ones.
func fill() -> void:
	for r: Array in LIST:
		if open.size() >= OPEN: return
		if done.has(r[0]) or open.has(r[0]) or r[2] == "human" and World.is_booted and World.human == null: continue
		open.append(r[0])


## Something has happened. what: launch trick slip meow broke land run wash
func note(what: StringName, id: StringName, more := {}) -> void:
	if World.state == &"title": return           # a run also ends when the player leaves the resting game
	_log.append([_clock, what, id])
	while not _log.is_empty() and _clock - float(_log[0][0]) > 60.0: _log.pop_front()
	for d: String in open.duplicate(): if _is(d, what, id, more): win(d)
	if what == &"run": _thrown.clear()


func win(d: String) -> void:
	if done.has(d): return
	open.erase(d)
	done[d] = World.clock.day if World.clock else 1
	fill()
	if World.sim: (World.sim as Sim).mischief.reward(PAYS)
	won.emit(d, row(d)[1])


func _times(what: StringName, seconds: float) -> int:
	return _log.filter(func(e: Array) -> bool: return e[1] == what and _clock - float(e[0]) <= seconds).size()


## more: of a trick {words, points}, of a landing {pos, fell}, of a run the bill, of washing {worth}
func _is(d: String, what: StringName, id: StringName, more: Dictionary) -> bool:
	match d:
		"meow_air": return what == &"meow" and flies()
		"sofa2": return what == &"trick" and _flips >= 2 and _launched == &"sofa"
		"robin2": return what == &"slip" and _times(&"slip", 60.0) >= 2
		"break_air": return what == &"broke" and flies()
		"bowl5": return id == &"bowling" and int(more.words) >= 5
		"clean300": return what == &"run" and more.points >= 300 and more.crimes == 0
		"fridge": return what == &"land" and _launched == &"toaster" and _on_fridge(more.pos)
		"wall4": return what == &"trick" and id == &"wall_kick" and more.points >= 90
		"box": return what == &"run" and more.points >= 100 and more.get("place", "") == "box"
		"splat": return what == &"splat" and more.fell > 1.2
		"eyes": return what == &"run" and more.points >= 200 and more.bonus.any(func(b: Array) -> bool: return b[0] == "Eye contact")
		"triple": return what == &"trick" and id in [&"flip", &"roll", &"corkscrew"] and more.points >= 85
		"wash300": return what == &"wash" and more.worth >= 300
		"thrown3": return what == &"launch" and _thrown.size() >= 3
		"night": return what == &"run" and more.points >= 200 and World.clock and (World.clock.hour >= 23.0 or World.clock.hour < 5.0)
		"bounce5": return what == &"trick" and _bounces >= 5
		"sled5": return what == &"trick" and id == &"sled" and int(String(more.words).get_slice(" sled ", 1)) >= 5
		"puddle":
			if what != &"slip" or id != &"puddle": return false
			return _lakes.any(func(l: Array) -> bool: return _clock - float(l[0]) < 180.0 and Vector2(l[1].x - more.pos.x, l[1].z - more.pos.z).length() < 1.6)
		"slide_room": return what == &"trick" and id == &"slide" and _slid_in != &"" and _room() != _slid_in
		"cucumber": return what == &"trick" and id == &"cucumber" and Plan.room_at(more.pos) != &"kitchen"
		"soup": return what == &"trick" and id == &"bowl" and more.words == "Rolled out"
		"cloth": return what == &"trick" and id == &"tablecloth"
		"lamp": return what == &"trick" and id == &"lamp" and more.words == "Off the chandelier"
		"door": return what == &"trick" and id == &"shoulder" and more.words == "Knock knock"
		"tow2": return what == &"trick" and id == &"tow" and _towed.size() >= 2
		"sock": return what == &"trick" and id == &"sock"
		"rodeo": return what == &"trick" and id == &"robot" and more.words == "Rage survived"
		"coffee": return what == &"trick" and id == &"midair_bat" and more.words == "Caught the coffee"
		"chicken": return what == &"trick" and id == &"chicken"
		"run1000": return what == &"run" and more.points >= 1000
	return false


static func _room() -> StringName:
	var r := Plan.room_at((World.cat as Cat).global_position) if World.cat else &""
	return &"hall" if r == &"entry" else r


static func flies() -> bool:
	var c := World.cat as Cat
	return c != null and (c.mode in [Cat.Mode.LEAP, Cat.Mode.FALL] or c.mode == Cat.Mode.FLOP and absf(c.velocity.y) > 0.8)


static func _on_fridge(p: Vector3) -> bool:
	var q := KitchenMachines.FRIDGE.affine_inverse() * p
	return absf(q.x) < KitchenMachines.FW * 0.5 + 0.08 and q.z > -0.1 and q.z < 0.75 and q.y > KitchenMachines.FH - 0.1


func _process(dt: float) -> void:
	_clock += dt
	var c := World.cat as Cat
	if c == null: return
	if c.bite.on and c.mode == Cat.Mode.FLOP: _towed[_room()] = true
	elif not _towed.is_empty(): _towed.clear()
	while not _lakes.is_empty() and _clock - float(_lakes[0][0]) > 180.0: _lakes.pop_front()
	var up := flies()
	if up: _high = maxf(_high, c.global_position.y) if _up else c.global_position.y
	elif _up:
		note(&"splat" if c.mode == Cat.Mode.FLOP else &"land", _launched, {"pos": c.global_position, "fell": _high - c.global_position.y})
		if c.mode != Cat.Mode.FLOP:
			_launched = &""
			_flips = 0
			_bounces = 0
	_up = up


func pack() -> Dictionary: return {"open": open, "done": done}


func unpack(d: Dictionary) -> void:
	for list: Variant in [_log, _lakes, _towed, _thrown]: list.clear()          # what the last life has begun does not count in this one
	_launched = &""
	_slid_in = &""
	_flips = 0
	_bounces = 0
	_high = -1e9
	_up = false
	done = d.get("done", {})
	for id: String in done.keys(): if row(id).is_empty(): done.erase(id)          # a dare of an older game
	open = (d.get("open", []) as Array).filter(func(id: String) -> bool: return not row(id).is_empty() and not done.has(id))
	fill()

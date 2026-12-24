class_name Social
extends Node
## Robin plays along and loses, and the house remembers. The parts are nodes below this one:
##   TwoHands     Robin catches what falls, twice          HouseMemory  what changes tomorrow because of today
##   Blame        it was the robot                         Photograph   one nice picture a day
##   Social.keep("memory", node)      a part that has something to remember: pack() -> Dictionary, unpack(Dictionary), {} = a new life (keeper "social")

static var me: Social

var _parts := {}                 ## name -> node


static func steps() -> Array:
	return [{"at": 702, "name": "Giving Robin two hands", "run": func() -> void: World.stage.add_child(Social.new())}]


func _init() -> void:
	name = "Social"
	me = self


func _ready() -> void:
	if World.sim: (World.sim as Sim).keepers["social"] = self


func _exit_tree() -> void:
	if me == self: me = null


static func keep(named: String, what: Object) -> void:
	if me: me._parts[named] = what


func pack() -> Dictionary:
	var d := {}
	for n: String in _parts: if is_instance_valid(_parts[n]): d[n] = _parts[n].pack()
	return d


func unpack(d: Dictionary) -> void:
	for n: String in _parts: if is_instance_valid(_parts[n]): _parts[n].unpack(d.get(n, {}))


## Robin says a line and the scene waits until it is said. Words in capitals are those that the cat understands.
static func tell(s: MindScene, line: String, mood: StringName, wait_for := true) -> void:
	if s.over: return
	var long := s.human.say(line, mood)
	if wait_for: await s.wait(long + 0.15)

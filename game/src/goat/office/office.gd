class_name Office
extends Node
## Robin works from home, and the cat works too (keeper "office" of the saved life). What the parts in this folder share.
##   Office.keep("copier", node)      it has something to remember: pack() -> Dictionary, unpack(Dictionary), {} = a new life
##   Office.can_play()                is this a time in which a cat can work?

static var me: Office

var _parts := {}


static func steps() -> Array:
	return [{"at": 706, "name": "Printing the agenda", "run": func() -> void:
		if World.cat and World.house: World.stage.add_child(Office.new())}]


func _init() -> void:
	name = "Office"
	me = self


func _ready() -> void:
	if World.sim: (World.sim as Sim).keepers["office"] = self


func _exit_tree() -> void:
	if me == self: me = null


static func keep(named: String, what: Object) -> void:
	if me: me._parts[named] = what


static func can_play() -> bool: return World.state == &"playing" and World.cat != null and not (World.cat as Cat).locked and (World.cat as Cat).mode != Cat.Mode.CARRIED


static func skel() -> Skeleton3D:
	var b: Variant = World.cat.get_meta("body") if World.cat and World.cat.has_meta("body") else null
	return (b as CatBody).skel if b is CatBody else null


static func robin() -> Human:
	var r := World.human as Human
	return r if r and r.mind else null


## Words over the head of Robin, in capitals what the cat understands.
static func line(s: MindScene, all: Array, mood: StringName) -> float:
	return s.human.say(String(all[randi() % all.size()]).replace("SMOKEY", str(Cfg.v("game/cat_name")).to_upper()), mood)


func pack() -> Dictionary:
	var d := {}
	for n: String in _parts: if is_instance_valid(_parts[n]): d[n] = _parts[n].pack()
	return d


func unpack(d: Dictionary) -> void:
	for n: String in _parts: if is_instance_valid(_parts[n]): _parts[n].unpack(d.get(n, {}))

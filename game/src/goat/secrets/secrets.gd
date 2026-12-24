class_name Secrets
extends Node
## What the house hides, and which of it was found (keeper "secrets" of the saved life). Every secret is a node of its own below this one.
##   Secrets.find(&"chicken", "The roast chicken", pos)      the first time it sends Bus.secret_found
##   Secrets.keep("order", node)                             a secret that has something to remember: pack() -> Dictionary, unpack(Dictionary), {} = a new life

const ALL := {"order": "The cat has an account", "chicken": "Dinner for one", "can": "It understood you", "catnip": "The world as it is", "council": "The council of cats"}

static var me: Secrets

var found := {}                  ## id -> true
var _parts := {}                 ## name -> node


static func steps() -> Array:
	return [{"at": 704, "name": "Hiding what must not be found", "run": func() -> void:
		World.stage.add_child(Secrets.new())}]


func _init() -> void:
	name = "Secrets"
	me = self


func _ready() -> void:
	if World.sim: (World.sim as Sim).keepers["secrets"] = self


func _exit_tree() -> void:
	if me == self: me = null


static func find(id: String, pos: Vector3) -> void:
	if me == null or me.found.has(id): return
	me.found[id] = true
	Bus.secret_found.emit(StringName(id), String(ALL.get(id, id)), pos)


static func keep(named: String, what: Object) -> void:
	if me: me._parts[named] = what


## [found, all], for the second leaf.
func count() -> Array: return [found.size(), ALL.size()]


func pack() -> Dictionary:
	var d := {"found": found.keys()}
	for n: String in _parts: if is_instance_valid(_parts[n]): d[n] = _parts[n].pack()
	return d


func unpack(d: Dictionary) -> void:
	found.clear()
	for id: Variant in d.get("found", []): found[String(id)] = true
	for n: String in _parts: if is_instance_valid(_parts[n]): _parts[n].unpack(d.get(n, {}))

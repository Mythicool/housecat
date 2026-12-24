class_name Secrets
extends Node
## What the house hides, and which of it was found (keeper "secrets" of the saved life). Every secret is a node of its own below this one.
##   Secrets.find(&"chicken", "The roast chicken", pos)      the first time it sends Bus.secret_found
##   Secrets.keep("order", node)                             a secret that has something to remember: pack() -> Dictionary, unpack(Dictionary), {} = a new life

const ALL := {"order": "The cat has an account", "chicken": "Dinner for one", "can": "It understood you", "catnip": "The world as it is", "council": "The council of cats", "visitor": "Nobody will believe you"}

static var me: Secrets

var found := {}                  ## id -> true
var _parts := {}                 ## name -> node
var _dark := {}                  ## who has put out the lamps
var _burned := {}                ## lamps without hours of their own that burned then -> how bright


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


## A thing is taken out of the world, also out of a mouth or a hand.
static func away(p: Variant) -> void:
	if not is_instance_valid(p) or (p as Node).is_queued_for_deletion(): return
	var cat := World.cat as Cat
	if cat and cat.holding == p: (cat.get_node(^"Mouth") as CatMouth).drop()
	var r := World.human as Human
	if r: for side: String in ["l", "r"]: if r.hands.held[Human._side(side)] == p: r.drop(side)
	(p as Node).queue_free()


## Puts out all lamps for somebody, or gives them back. Two can do it at once, the last one lights them again: those that follow the clock as the clock wants it now, the others as they burned before.
static func dark(who: StringName, on: bool) -> void:
	var l := World.light as HouseLight
	if me == null or l == null or on == me._dark.has(who): return
	var first := me._dark.is_empty()
	if on: me._dark[who] = true
	else: me._dark.erase(who)
	var cut: bool = World.sim != null and (World.sim as Sim).director.is_on(&"power_cut")
	if on and first:
		me._burned.clear()
		l.automatic = false
		for id: StringName in l.lamps:
			if not l.lamps[id].on or l.lamps[id].has("street") or id == &"fridge": continue
			if not HouseLight.HOURS.has(id): me._burned[id] = l.lamps[id].bright
			l.switch(id, false)
	elif not on and me._dark.is_empty():
		if cut:                                      # nobody has light now, but afterwards the lamps are free again
			(World.sim as Sim)._was_automatic = true
			for id: StringName in me._burned: (World.sim as Sim)._lamps[id] = me._burned[id]
			return
		l.automatic = true
		l._lamp_hours()
		for id: StringName in me._burned: if not l.is_on(id): l.switch(id, true, me._burned[id])


## The power is back, but somebody still wants it dark: these lamps burn again when they are done. False: nobody minds.
static func keep_dark(lamps: Dictionary) -> bool:
	if me == null or me._dark.is_empty(): return false
	for id: StringName in lamps: if not HouseLight.HOURS.has(id): me._burned[id] = lamps[id]
	return true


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

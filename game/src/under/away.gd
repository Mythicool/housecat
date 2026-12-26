extends RefCounted
## What sleeps in the house while the cat is in the Under. go() writes down whatever it changes, back() gives it back in the other order.
## The light belongs to air.gd, the loose things to things.gd. Why each line is needed: docs/under/gemini/AUDIT_GEMINI.md
## Nothing of the house leaves the physics: its floors carry 360 sleeping things.

const BOX := AABB(Vector3(14.5, -0.5, -30.0), Vector3(43.5, 29.5, 60.0))          ## the same as in under.gd, which needs this file first
const DOOR := Vector3(-1.2, 0.02, 1.88)        ## before the front edge of the sofa: here the cat comes out
const HALL := {"room_size": 0.86, "damping": 0.52, "wet": 0.24, "predelay_msec": 32.0}          ## a hall as high as a cathedral, full of wool
const ECHOES: Array[StringName] = [&"Effects_far", &"Voice_far", &"Ambience_far"]
const ROOM: StringName = &"under"              ## the name of the place in the records of the runs

var is_away := false
var _undo: Array[Callable] = []


func go() -> void:
	if is_away: return
	is_away = true
	if Tricks.me: Tricks.me.run.finish()
	Bus.spells_end.emit(&"under")
	_cat()
	_people()
	_time()
	_house()
	_modules()
	_sounds()
	_screen()


func back() -> void:
	if not is_away: return
	is_away = false
	Bus.spells_end.emit(&"under")
	while not _undo.is_empty(): _undo.pop_back().call()
	if World.house and World.house.view and World.cam: World.house.view.look(World.cam.global_position)


# --- the tools ---

## Sets one value and remembers the old one.
func _set_value(o: Object, what: StringName, value: Variant) -> void:
	if o == null: return
	var old: Variant = o.get(what)
	o.set(what, value)
	var it: WeakRef = weakref(o)
	_undo.append(func() -> void: if it.get_ref(): it.get_ref().set(what, old))


## Stops all work below this node. Its bodies stay in the physics, or whatever lies on them would fall.
func _stop(root: Node) -> void:
	var frames: Array[Node] = []
	var ticks: Array[Node] = []
	var clocks: Array[Timer] = []
	var todo: Array[Node] = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n.is_processing():
			frames.append(n)
			n.set_process(false)
		if n.is_physics_processing():
			ticks.append(n)
			n.set_physics_process(false)
		if n is Timer and not (n as Timer).paused:
			clocks.append(n)
			(n as Timer).paused = true
		todo.append_array(n.get_children())
	_undo.append(func() -> void:
		for n in frames: if is_instance_valid(n): n.set_process(true)
		for n in ticks: if is_instance_valid(n): n.set_physics_process(true)
		for n in clocks: if is_instance_valid(n): n.paused = false)


# --- who and what ---

## What the Under does to the cat stays in the Under, also when somebody forgets to take it back.
func _cat() -> void:
	var cat := World.cat as Cat
	cat.attention = null
	for what: StringName in [&"attention", &"driver", &"weight", &"slick", &"light_bones", &"rubber"]: _set_value(cat, what, cat.get(what))


## Robin stands still in the same step, sees nothing, hears nothing, and keeps the list of what they have found.
func _people() -> void:
	var robin := World.human
	if robin == null: return
	var had := robin.has_meta(&"covered")
	robin.set_meta(&"covered", true)
	_undo.append(func() -> void: if is_instance_valid(robin) and not had: robin.remove_meta(&"covered"))
	var mind: Object = robin.get("mind")
	if mind == null: return
	var senses: Object = mind.get("senses")
	if senses:
		var best: Dictionary = (senses.get("_best") as Dictionary).duplicate()
		var found: Array = (senses.get("findings") as Array).duplicate()
		_undo.append(func() -> void:
			senses.set("_best", best)
			(senses.get("findings") as Array).assign(found))
		_set_value(senses, &"seen", false)
	for what: StringName in [&"patience", &"love"]: _set_value(mind, what, mind.get(what))


func _time() -> void:
	_set_value(World.clock, &"running", false)
	if World.sim == null: return
	var needs: Object = World.sim.get("needs")
	_set_value(needs, &"frozen", true)
	_stop(needs)
	_stop(World.sim.get("wishes"))
	_stop(World.sim.get("director"))


func _house() -> void:
	var house := World.house
	if house:
		_stop(house)
		_set_value(house, &"visible", false)
		var view: Object = house.get("view")
		if view:          # a thing that wakes up here is counted to a room of the house, see Props.follow_room. So all rooms count as seen
			var before: Dictionary = (view.get("_left") as Dictionary).duplicate()
			var all := before.duplicate()
			for r: StringName in all: all[r] = 1.0
			view.set("_left", all)
			_undo.append(func() -> void: if is_instance_valid(view): view.set("_left", before))
	if World.light:
		var lamps := World.light.get_node_or_null(^"MoverLamps")
		if lamps: _stop(lamps)
	var seen: Array[Prop] = []          # the loose things are no children of the house
	for p in Props.all:
		if not is_instance_valid(p) or not p.visible or p.carried or BOX.has_point(p.global_position): continue
		p.visible = false
		seen.append(p)
	_undo.append(func() -> void: for p in seen: if is_instance_valid(p): p.visible = true)
	var also := Props.also
	Props.also = BOX if also.size == Vector3.ZERO else also.merge(BOX)
	_undo.append(func() -> void: Props.also = also)
	var prints: Node = World.props.get_node_or_null(^"Prints") if World.props else null
	if prints is MultiMeshInstance3D: _set_value((prints as MultiMeshInstance3D).multimesh, &"custom_aabb", (prints as MultiMeshInstance3D).multimesh.custom_aabb.merge(BOX))


## Everything that other modules have put beside the house. What is made while the cat is away is not touched, and neither is a second cat that waits to be borrowed.
func _modules() -> void:
	var stays: Array[Node] = [World.house, World.light, World.props, World.cat, World.cam, World.stage.get_node_or_null(^"Under"), World.stage.get_node_or_null(^"PawMark")]
	for n in World.stage.get_children():
		if n in stays or n is Camera3D or n is SecondCat and not (n as Node3D).visible: continue
		if n is ShockRing or n is ZapFlash: continue
		_stop(n)
		if n is Node3D: _set_value(n, &"visible", false)
		_deaf(n)
	if PetCams.me: _set_value(PetCams.me, &"_alert", 0.0)


## Keys must not reach them either: a tin can that opens would call the cat home.
func _deaf(n: Node) -> void:
	if n.is_processing_input():
		n.set_process_input(false)
		_undo.append(func() -> void: if is_instance_valid(n): n.set_process_input(true))
	if n.is_processing_unhandled_input():
		n.set_process_unhandled_input(false)
		_undo.append(func() -> void: if is_instance_valid(n): n.set_process_unhandled_input(true))


func _sounds() -> void:
	var ambience := Ambience.on
	var music := Music.on
	Ambience.on = false
	Music.on = false
	_undo.append(func() -> void:
		Ambience.on = ambience
		Music.on = music)
	for b in ECHOES:
		var i := AudioServer.get_bus_index(b)
		if i < 0: continue
		for k in AudioServer.get_bus_effect_count(i):
			var e := AudioServer.get_bus_effect(i, k) as AudioEffectReverb
			if e: for what: String in HALL: _set_value(e, what, HALL[what])


## The note with the wish and the nose know only the house.
func _screen() -> void:
	var hud: Object = World.ui.get("hud") if World.ui else null
	if hud == null: return
	var note: Variant = hud.get("_note")
	if is_instance_valid(note): _set_value(note, &"visible", false)
	var nose: Object = hud.get("scents")
	if nose: _set_value(nose, &"_again", 1e9)


# --- the records of the runs ---

## A run in this hall is no record of the garden: it gets a room of its own, "Under". The first one who hears of the end of a run writes the name in, so all others hear it too.
static func name_the_runs(is_inside: Callable) -> void:
	if Tricks.me == null: return
	var ended := Tricks.me.run.ended
	var others := ended.get_connections()
	for c: Dictionary in others: ended.disconnect(c.callable)
	ended.connect(func(bill: Dictionary) -> void: if is_inside.call(): bill.room = ROOM)
	for c: Dictionary in others: ended.connect(c.callable, c.flags)

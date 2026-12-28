extends RefCounted
## What sleeps in the house while the cat is in the Under. go() writes down whatever it changes, back() gives it back in the other order.
## The light belongs to air.gd, the loose things to things.gd. Why each line is needed: docs/under/gemini/AUDIT_GEMINI.md
## The floors and the furniture of the house stay in the physics: they carry 360 sleeping things.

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
		_deaf(n)
		if n is OpenCan:
			# A late noise or swat can still offer a warp while physics is stopped.
			_suspend(n, [Bus.noise, World.cat.get_node(^"Paw").swatted])
			_undo.append(n.stop)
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


## Disconnect only the house listener. The same events still pay tricks in the hall.
func _suspend(listener: Object, signals: Array) -> void:
	for event: Signal in signals:
		for link in event.get_connections():
			var callback: Callable = link.callable
			if callback.get_object() != listener: continue
			event.disconnect(callback)
			_undo.append(func() -> void:
				if callback.is_valid() and not event.is_connected(callback): event.connect(callback, link.flags))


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
		_set_value(senses, &"unseen_for", 60.0)          # the mind stands still, so it would remember the last look at the cat below the sofa, and applaud a run down here
	for what: StringName in [&"patience", &"love"]: _set_value(mind, what, mind.get(what))


func _time() -> void:
	_set_value(World.clock, &"running", false)
	if World.sim == null: return
	var needs: Object = World.sim.get("needs")
	_suspend(needs, [Bus.cat_did, Bus.spilled])
	_set_value(needs, &"value", needs.value.duplicate())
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
	_loose_things()
	var also := Props.also
	Props.also = BOX if also.size == Vector3.ZERO else also.merge(BOX)
	_undo.append(func() -> void: Props.also = also)
	var prints: Node = World.props.get_node_or_null(^"Prints") if World.props else null
	if prints is MultiMeshInstance3D: _set_value((prints as MultiMeshInstance3D).multimesh, &"custom_aabb", (prints as MultiMeshInstance3D).multimesh.custom_aabb.merge(BOX))


## The loose things are no children of the house. What falls or rolls just now waits where it is, like all the rest. It would land while Robin is deaf and nobody writes down who has broken it.
func _loose_things() -> void:
	var seen: Array[Prop] = []
	var falling: Array[Array] = []          # [thing, place, speed, spin]. The place too, because the physics is one step ahead of it
	for p in Props.all:
		if not is_instance_valid(p) or p.carried or BOX.has_point(p.global_position): continue
		if not p.sleeping and not p.freeze:
			falling.append([p, p.global_transform, p.linear_velocity, p.angular_velocity])
			p.freeze = true
		if not p.visible: continue
		p.visible = false
		seen.append(p)
	_undo.append(func() -> void:
		for p in seen: if is_instance_valid(p): p.visible = true
		for f in falling:
			if not is_instance_valid(f[0]): continue
			var p: Prop = f[0]
			p.global_transform = f[1]
			p.reset_physics_interpolation()
			p.freeze = false
			p.sleeping = false
			p.linear_velocity = f[2]
			p.angular_velocity = f[3])


## Everything that other modules have put beside the house. What is made while the cat is away is not touched, and neither is a second cat that waits to be borrowed.
func _modules() -> void:
	var stays: Array[Node] = [World.house, World.light, World.props, World.cat, World.cam, World.stage.get_node_or_null(^"Under"), World.stage.get_node_or_null(^"PawMark")]
	for n in World.stage.get_children():
		if n in stays or n is Camera3D or n is SecondCat and not (n as Node3D).visible: continue
		if n is ShockRing or n is ZapFlash: continue
		_stop(n)
		if n is Node3D: _set_value(n, &"visible", false)
	# Robin knows nothing of the hall. What falls and breaks there leaves no trace in the house, and no film of the pet cameras gets its words from a run down here.
	if HouseMemory.me: _suspend(HouseMemory.me, [Bus.prop_fell])
	if HouseStaff.now: _suspend(HouseStaff.now, [Bus.prop_broke])
	if PetCams.me:
		_suspend(PetCams.me, [Bus.run_banked, Bus.trick])
		_set_value(PetCams.me, &"_alert", 0.0)


## Keys must not reach them either: a tin can that opens would call the cat home.
func _deaf(n: Node) -> void:
	if n.is_processing_shortcut_input():
		n.set_process_shortcut_input(false)
		_undo.append(func() -> void: if is_instance_valid(n): n.set_process_shortcut_input(true))
	if n.is_processing_unhandled_key_input():
		n.set_process_unhandled_key_input(false)
		_undo.append(func() -> void: if is_instance_valid(n): n.set_process_unhandled_key_input(true))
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


## Keep the colour and hearing effects of Sense. Only its list of house targets changes.
class HallScents extends Scents:
	func _smell() -> void: pass


func _screen() -> void:
	var hud: Object = World.ui.get("hud") if World.ui else null
	if hud == null: return
	_wishes(hud)
	_suspend(hud, [Bus.wish_done])
	_set_value(hud, &"_note_time", -INF)
	var note: Variant = hud.get("_note")
	if is_instance_valid(note): _set_value(note, &"visible", false)
	# A wish may finish its animation or be replaced by another while away.
	var hide_note := func(child: Node) -> void:
		if child == hud.get("_note"): child.set("visible", false)
	hud.child_entered_tree.connect(hide_note)
	_undo.append(func() -> void:
		hud.child_entered_tree.disconnect(hide_note)
		if is_instance_valid(hud._note): hud._note.visible = true)
	var nose := hud.get("scents") as Scents
	if not nose: return
	nose._clear()
	var senses := HallScents.new()
	senses.hud = hud
	senses._eyes.free()
	senses._eyes = nose._eyes
	senses._mat = nose._mat
	senses.amount = nose.amount
	senses.held = nose.held
	hud.add_child(senses)
	hud.scents = senses
	_undo.append(func() -> void:
		nose.amount = senses.amount
		nose.held = senses.held
		nose._again = 0.0
		hud.scents = nose
		senses.queue_free())


## A wish can come true down here, but nobody writes on the note meanwhile. So it is told at home, and the note goes on with an open one. This is the last thing that back() does with the screen.
func _wishes(hud: Object) -> void:
	var news: Array[Array] = []
	var remember := func(id: StringName, words: String) -> void:
		news.append(["A big plan is done" if WishList.BIG.any(func(r: Array) -> bool: return r[0] == String(id)) else "A wish came true", words])
	Bus.wish_done.connect(remember)
	_undo.append(func() -> void:
		Bus.wish_done.disconnect(remember)
		for n in news: hud._news.append(n)
		if not news.is_empty(): hud._note_time = 100.0)


# --- the records of the runs ---

## A run in this hall is no record of the garden: it gets a room of its own, "Under". The first one who hears of the end of a run writes the name in, so all others hear it too.
static func name_the_runs(is_inside: Callable) -> void:
	if Tricks.me == null: return
	var ended := Tricks.me.run.ended
	var others := ended.get_connections()
	for c: Dictionary in others: ended.disconnect(c.callable)
	ended.connect(func(bill: Dictionary) -> void: if is_inside.call(): bill.room = ROOM)
	for c: Dictionary in others: ended.connect(c.callable, c.flags)

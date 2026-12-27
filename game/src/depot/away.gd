extends "res://src/under/away.gd"
## What sleeps in the house while the cat is in the Depot. The work is that of the Under, only the names of the place, its box and its echo are others.

const Things := preload("res://src/depot/things.gd")
const STEEL_HALL := {"room_size": 0.72, "damping": 0.28, "wet": 0.20, "predelay_msec": 22.0}          ## concrete and sheet steel: shorter than the Under, and hard
const OUR_ROOM: StringName = &"depot"          ## the name of the place in the records of the runs


func go() -> void:
	if is_away: return
	is_away = true
	if Tricks.me: Tricks.me.run.finish()
	Bus.spells_end.emit(OUR_ROOM)
	_cat()
	_people()
	_time()
	_house()
	_modules()
	_sounds()
	_screen()


## The list of the Under knows only its own box. Our things have left Props.all before, so nothing of ours is hidden here.
func _house() -> void:
	var also := Props.also
	super()
	Props.also = Things.BOX if also.size == Vector3.ZERO else also.merge(Things.BOX)
	var prints: Node = World.props.get_node_or_null(^"Prints") if World.props else null
	if prints is MultiMeshInstance3D:
		var m := (prints as MultiMeshInstance3D).multimesh
		m.custom_aabb = m.custom_aabb.merge(Things.BOX)


## As in the Under, but the Under itself is one of those who sleep, and the Depot stays awake.
func _modules() -> void:
	var stays: Array[Node] = [World.house, World.light, World.props, World.cat, World.cam, World.stage.get_node_or_null(^"Depot"), World.stage.get_node_or_null(^"PawMark")]
	for n in World.stage.get_children():
		if n in stays or n is Camera3D or n is SecondCat and not (n as Node3D).visible: continue
		if n is ShockRing or n is ZapFlash: continue
		_stop(n)
		if n is Node3D: _set_value(n, &"visible", false)
	if PetCams.me: _set_value(PetCams.me, &"_alert", 0.0)


func _sounds() -> void:
	super()
	for b in ECHOES:
		var i := AudioServer.get_bus_index(b)
		if i < 0: continue
		for k in AudioServer.get_bus_effect_count(i):
			var e := AudioServer.get_bus_effect(i, k) as AudioEffectReverb
			if e: for what: String in STEEL_HALL: _set_value(e, what, STEEL_HALL[what])


## A run in this hall is no record of the garden. The first one who hears of the end of a run writes the name in, so all others hear it too.
static func name_our_runs(is_inside: Callable) -> void:
	if Tricks.me == null: return
	var ended := Tricks.me.run.ended
	var others := ended.get_connections()
	for c: Dictionary in others: ended.disconnect(c.callable)
	ended.connect(func(bill: Dictionary) -> void: if is_inside.call(): bill.room = OUR_ROOM)
	for c: Dictionary in others: ended.connect(c.callable, c.flags)

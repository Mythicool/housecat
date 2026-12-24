class_name Spells
extends Node
## Knows when everything temporary has to be over, and sends Bus.spells_end(why) once for each reason. The cat itself sends "sleep" and "carried" (Cat._choose_pose, Cat.carry).

const DAYS: Array[StringName] = [&"bath_day", &"vet"]          ## events in which Robin takes the cat along

var _playing := false


func _init() -> void:
	name = "Spells"


func _ready() -> void:
	Bus.state_changed.connect(func(s: StringName) -> void:
		if _playing and s != &"playing": Bus.spells_end.emit(s)
		_playing = s == &"playing")
	Bus.event_started.connect(func(id: StringName) -> void: if id in DAYS: Bus.spells_end.emit(id))


## The window is closed in the middle of the game. This node stands before the ui in the tree, so the house is itself again before the life is saved.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _playing: Bus.spells_end.emit(&"quit")

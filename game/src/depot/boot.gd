extends RefCounted
## The boot step of the Depot. It builds nothing: the hall is built in the background, or while the cat sits in the dark box.

const Depot := preload("res://src/depot/depot.gd")


static func steps() -> Array:
	return [{"at": 770, "name": "Returning to sender", "run": func() -> void: _place([])}]


## The same in a game that has already started without the place: for tests and for the open bench. only: ids of the parts that are wanted, [] = all.
static func install(only: Array = []) -> void:
	if Depot.now: return
	_place(only)
	if Depot.now: await Depot.now.know_parts()


static func _place(only: Array) -> void:
	if World.cat == null or Depot.now: return
	var depot := Depot.new()
	depot.only.assign(only)
	World.stage.add_child(depot)

extends RefCounted
## The boot step of the second place, in the usual format (see src/core/boot.gd). It builds nothing: the place is built when the cat comes near the sofa.

const Under := preload("res://src/under/under.gd")


static func steps() -> Array:
	return [{"at": 760, "name": "Losing things under the sofa", "run": func() -> void: _place([])}]


## The same in a game that has already started without the place: for tests and for the open bench. only: ids of the parts that are wanted, [] = all.
static func install(only: Array = []) -> void:
	if Under.now: return
	_place(only)
	if Under.now: await Under.now.know_parts()


static func _place(only: Array) -> void:
	if World.cat == null or Under.now: return
	var under := Under.new()
	under.only.assign(only)
	World.stage.add_child(under)

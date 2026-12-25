extends RefCounted
## Boot steps of the doors. The cat that flows under a shut door is a part of the cat itself (src/cat/cat_squeeze.gd). Here:
##   door_view     the eye goes into the line of the wall and shows both rooms at once      paw_search    one long arm below the door
##   door_service  Robin comes and opens, for nothing

const FILES := ["door_view", "paw_search", "door_service"]


static func steps() -> Array:
	var list := []
	for f: String in FILES:
		var p := "res://src/goat/doors/%s.gd" % f
		if ResourceLoader.exists(p): list.append_array((load(p) as GDScript).steps())
	return list

extends RefCounted
## Boot steps of round things and water: the exercise ball that nobody uses, and the lever of the toilet. Every one is a file in here with a static steps(). A file that is missing is simply not there.

const FILES := ["yoga_ball", "flood", "shower", "toilet", "plunger"]


static func steps() -> Array:
	var list := []
	for f: String in FILES:
		var p := "res://src/goat/roll/%s.gd" % f
		if ResourceLoader.exists(p): list.append_array((load(p) as GDScript).steps())
	return list

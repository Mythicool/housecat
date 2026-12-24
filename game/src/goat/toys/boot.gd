extends RefCounted
## Boot steps of the toys: things that throw the cat, or carry it. Every toy is one file in here with a static steps() in the usual format, and its name in this list. A file that is missing is simply not there.

const FILES := ["toaster", "cucumber", "swivel_chair", "sled", "salad_bowl", "rug_surf", "lamp_swing", "soap", "cloth_trick", "bungee"]


static func steps() -> Array:
	var list := []
	for f: String in FILES:
		var p := "res://src/goat/toys/%s.gd" % f
		if ResourceLoader.exists(p): list.append_array((load(p) as GDScript).steps())
	return list

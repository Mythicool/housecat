extends RefCounted
## Boot steps of the small things that make big trouble. Every one is a file in here with a static steps(), and its name in this list. A file that is missing is simply not there.

const FILES := ["gadgets", "paper_bag", "baguette", "label", "bubble_wrap"]


static func steps() -> Array:
	var list := []
	for f: String in FILES:
		var p := "res://src/goat/gadgets/%s.gd" % f
		if ResourceLoader.exists(p): list.append_array((load(p) as GDScript).steps())
	return list

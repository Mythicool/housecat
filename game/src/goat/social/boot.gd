extends RefCounted
## Boot steps of the social part: Robin plays along and loses, and the house remembers. Every feature is one file in here with a static steps() in the usual format. A file that is missing is simply not there.

const FILES := ["social", "two_hands", "house_memory", "blame", "photograph"]


static func steps() -> Array:
	var list := []
	for f: String in FILES:
		var p := "res://src/goat/social/%s.gd" % f
		if ResourceLoader.exists(p): list.append_array((load(p) as GDScript).steps())
	return list

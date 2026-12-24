extends RefCounted
## Boot steps of the secrets: what the house hides. Every secret is one file in here with a static steps() in the usual format, and its name in this list. A file that is missing is simply not there.

const FILES := ["secrets", "goods", "shop", "chicken", "talking_can", "catnip", "council", "mum"]


static func steps() -> Array:
	var list := []
	for f: String in FILES:
		var p := "res://src/goat/secrets/%s.gd" % f
		if ResourceLoader.exists(p): list.append_array((load(p) as GDScript).steps())
	return list

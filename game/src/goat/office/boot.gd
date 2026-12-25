extends RefCounted
## Boot steps of the office. Every part is a file in here with a static steps(), and its name in this list. A file that is missing is simply not there.

const FILES := ["office", "copier", "copy_scenes", "video_call", "call_scenes", "boss"]


static func steps() -> Array:
	var list := []
	for f: String in FILES:
		var p := "res://src/goat/office/%s.gd" % f
		if ResourceLoader.exists(p): list.append_array((load(p) as GDScript).steps())
	return list

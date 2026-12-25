extends RefCounted
## Boot steps of the pet cameras. Every one is a file in here with a static steps(), and its name in this list.
##   film         one film: ten small pictures and what is to be seen on them        pet_eye   takes the pictures (one small view, drawn once for each picture)
##   pet_cams     the three cameras, when they record, the films of the day          album     the picture of the day, in the diary and on a page of its own
##   film_night   Robin on the sofa in the evening                                    once_more   the end of a great run again, in full, from a better place

const FILES := ["pet_cams", "album", "film_night", "once_more"]


static func steps() -> Array:
	var list := []
	for f: String in FILES:
		var p := "res://src/goat/replay/%s.gd" % f
		if ResourceLoader.exists(p): list.append_array((load(p) as GDScript).steps())
	return list

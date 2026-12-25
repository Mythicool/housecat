extends RefCounted
## Boot steps of the deed to the house: what a cat has rubbed its cheek on belongs to it, and Robin knows the law.
##   deed          the register: what belongs to the cat today, and the key       cheek_rub    the cheek along an edge
##   belongings    every piece of the house that can be owned, as data            deed_marks   what the key "sense" shows of it

static func steps() -> Array:
	return [{"at": 746, "name": "Reading the land register", "run": func() -> void:
		if World.cat and World.house: World.stage.add_child(Deed.new())}]

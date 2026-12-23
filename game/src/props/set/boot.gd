extends RefCounted
## Boot steps of the set pieces, the big things to do. src/props/boot.gd adds them to its own.
## Solid parts that stand on the floor must be there before step 600: Robin's map of the floor is made from them.
## Order: after step 400 (World.props is there), before 520 (Uses.place).

static func steps() -> Array:
	return [
		{"at": 410, "name": "Decorating the tree, against better knowledge", "run": func() -> void:
			var r := World.house.get_node_or_null("Living") as Node3D
			if r == null: return
			World.house.view.attach(&"living", FirTree.place(r, preload("res://src/house/rooms/living.gd").TREE))},
	]

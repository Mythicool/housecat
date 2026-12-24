extends RefCounted
## Boot steps of the hours: the cat that is there when a can opens (can), and three in the morning at any hour (three).
static func steps() -> Array:
	return [
		{"at": 560, "name": "Buying tuna", "run": func() -> void: FoodCan.put_out()},
		{"at": 710, "name": "Telling Robin what time it is", "run": HourScenes.add_all},
		{"at": 795, "name": "Bending time and space", "run": func() -> void: if World.cat and World.props: World.stage.add_child(Hours.new())},
		{"at": 796, "name": "Brushing the cat", "run": func() -> void: if Hours.me: await Hours.me.warm_up()},
	]

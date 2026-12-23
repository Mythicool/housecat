extends RefCounted
## Boot steps of the house: walls first, then light, then what hangs on the walls, then the garden. Furniture comes at 300, the bounce light is worked out when everything stands.
static func steps() -> Array:
	return [
		{"at": 200, "name": "Raising walls", "run": func() -> void:
			World.house = House.new()
			World.stage.add_child(World.house)
			World.house.build_shell()},
		{"at": 210, "name": "Waiting for the sun", "run": func() -> void:
			World.light = load("res://src/house/light.gd").new()
			World.stage.add_child(World.light)},
		{"at": 220, "name": "Screwing in bulbs", "run": func() -> void: World.house.build_fixtures()},
		{"at": 230, "name": "Letting it snow", "run": func() -> void: World.house.build_garden()},
		{"at": 390, "name": "Letting the light in", "run": func() -> void: World.light.refresh()},
	]

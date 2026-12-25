extends RefCounted
## Boot steps of the house: walls first, then light, then what hangs on the walls, then the garden, then the rooms. The bounce light is worked out when everything stands.
## A room is a file src/house/rooms/<room>.gd with `static func steps() -> Array` in the same format, "at" between 300 and 389. Add the room to ROOMS once, a missing file is skipped.
## --rooms=living,kitchen furnishes only these rooms (for tests), --rooms=none leaves the house empty. --shadows=old lets every piece throw its own shadow, to compare pictures and draws.
const ROOMS: Array[String] = ["living", "kitchen", "hall", "bedroom", "office", "bath", "utility"]


static func steps() -> Array:
	var list := [
		{"at": 200, "name": "Raising walls", "run": func() -> void:
			Kit.keep = World.arg("shadows") != "old" and not World.web          # browser: no light throws a shadow by drawing
			World.house = House.new()
			World.stage.add_child(World.house)
			World.house.build_shell()
			World.house.view = VisibleRooms.new()
			World.house.add_child(World.house.view)},
		{"at": 210, "name": "Waiting for the sun", "run": func() -> void:
			World.light = load("res://src/house/light.gd").new()
			World.stage.add_child(World.light)
			if not World.web: World.light.add_child(MoverLamps.new())},          # there no lamp has a shadow of the engine
		{"at": 220, "name": "Screwing in bulbs", "run": func() -> void: World.house.build_fixtures()},
		{"at": 230, "name": "Letting it snow", "run": func() -> void: World.house.build_garden()},
		{"at": 389, "name": "Gathering shadows", "run": func() -> void:
			if not Kit.keep: return
			World.house.shadows = RoomShadows.new()
			World.house.add_child(World.house.shadows)
			World.house.shadows.gather()},
		{"at": 390, "name": "Letting the light in", "run": func() -> void: World.light.refresh()},
	]
	var wanted := World.arg("rooms")
	for r in ROOMS:
		if wanted != "" and not wanted.split(",").has(r): continue
		var p := "res://src/house/rooms/%s.gd" % r
		if ResourceLoader.exists(p): list.append_array(load(p).steps())
	return list

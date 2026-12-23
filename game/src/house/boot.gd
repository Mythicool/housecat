extends RefCounted
## Boot steps of the house: walls first, then light, then what hangs on the walls, then the garden, then the rooms. The bounce light is worked out when everything stands.
## A room is a file src/house/rooms/<room>.gd with `static func steps() -> Array` in the same format, "at" between 300 and 389. Add the room to ROOMS once, a missing file is skipped.
## --rooms=living,kitchen furnishes only these rooms (for tests), --rooms=none leaves the house empty.
const ROOMS: Array[String] = ["living", "kitchen"]
## Rooms that are not checked yet. They are only built when --rooms= names them.
const DRAFTS: Array[String] = ["hall", "bedroom", "office", "bath", "utility"]


static func steps() -> Array:
	var list := [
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
	var wanted := World.arg("rooms")
	for r in ROOMS + DRAFTS:
		if wanted == "" and DRAFTS.has(r): continue
		if wanted != "" and not wanted.split(",").has(r): continue
		var p := "res://src/house/rooms/%s.gd" % r
		if ResourceLoader.exists(p): list.append_array(load(p).steps())
	return list

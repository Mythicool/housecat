class_name HallThings
extends RefCounted
## All movable clutter stays declarative so the props module owns its bodies and attachments.

const P := preload("res://src/house/furniture/hall_parts.gd")


static func stations() -> void:
	Plan.station(&"front_door", Kit.put(1.40, 0, 4.12, 180), &"stand")
	Plan.station(&"coats", Kit.put(1.42, 0, 2.10, -90), &"stand")
	Plan.station(&"console", Kit.put(1.25, 0, 3.80, 90), &"stand")


static func _on(kind: StringName, f: Transform3D, x: float, y: float, z: float, yaw := 0.0, options := {}) -> void:
	Plan.loose_thing(kind, f * Kit.put(x, y, z, yaw), options)


static func list() -> void:
	var c := P.CONSOLE
	_on(&"bowl", c, 0.04, P.TOP, 0.18, 0, {"size": 0.065, "color": Color("b6bfaf"), "inner_floor": 0.008, "title": "chipped key bowl"})
	_on(&"bell", c, -0.10, P.TOP, 0.11, 20, {"size": Vector3(0.045, 0.055, 0.045), "title": "brass hand bell"})
	_on(&"orange", c, -0.16, P.TOP, 0.24, 0, {"size": Vector3(0.068, 0.068, 0.068)})
	_on(&"glasses", c, 0.46, P.TOP, 0.17, 0, {"title": "sun glasses", "size": Vector3(0.13, 0.025, 0.06)})
	# Envelopes have their underside on the preceding envelope, including the small stack offsets.
	for i in 6:
		_on(&"letter", c, 0.285 + i * 0.002, P.TOP + i * 0.0006, 0.145, 2.0 - i * 0.7, {"size": Vector3(0.145, 0.0006, 0.18), "text": ["December electricity", "A letter from Mum", "Christmas post", "Water bill", "A neighbour's card", "Opened this morning"][i]})
	_on(&"magazine", c, -0.29, P.SHELF, 0.145, 0, {"size": Vector3(0.23, 0.008, 0.20), "title": "dog-eared walking magazine", "dog_eared": true})
	_on(&"magazine", c, -0.285, P.SHELF + 0.008, 0.147, 1.5, {"size": Vector3(0.23, 0.006, 0.20), "title": "last month's gardens"})
	_on(&"book", c, 0.16, P.SHELF, 0.145, 0, {"size": Vector3(0.18, 0.022, 0.19), "title": "Winter walks"})
	_on(&"book", c, 0.16, P.SHELF + 0.022, 0.145, -2, {"size": Vector3(0.17, 0.018, 0.18), "title": "Local birds"})
	_on(&"figure", c, 0.39, P.SHELF, 0.14, 195, {"size": Vector3(0.045, 0.085, 0.045), "title": "little wooden fox"})
	_on(&"figure", c, 0.31, P.SHELF, 0.19, 160, {"size": Vector3(0.04, 0.065, 0.035), "title": "wooden cub"})
	var h := P.CHEST
	_on(&"vase", h, 0.22, P.LID, 0.13, 0, {"size": Vector3(0.10, 0.18, 0.10), "holds": "fir twigs", "color": Color("657966")})
	_on(&"picture_frame", h, 0.03, P.LID, 0.10, 180, {"size": Vector3(0.13, 0.17, 0.07), "picture": "a cat in a snowy garden"})
	_on(&"candle", h, -0.13, P.LID, 0.20, 0, {"size": Vector3(0.055, 0.10, 0.055), "color": P.CREAM})
	_on(&"figure", h, -0.255, P.LID, 0.08, 195, {"size": Vector3(0.045, 0.09, 0.04), "title": "carved wooden hare"})
	_on(&"figure", h, -0.25, P.LID, 0.23, 150, {"size": Vector3(0.04, 0.07, 0.035), "title": "carved wooden bird"})
	_on(&"letter", c, 0.16, P.SHELF + 0.040, 0.145, 0, {"size": Vector3(0.17, 0.0006, 0.15), "title": "a Christmas card"})
	_on(&"pen", c, 0.16, P.SHELF + 0.0406, 0.145, 0, {"size": Vector3(0.10, 0.008, 0.008)})
	var rack := P.COATS
	_on(&"glove", rack, -0.43, 0.50, 0.16, -4, {"size": Vector3(0.09, 0.023, 0.19), "color": P.RUST})
	_on(&"glove", rack, -0.29, 0.50, 0.17, 3, {"size": Vector3(0.09, 0.023, 0.19), "color": P.RUST})
	_on(&"hat", rack, 0.29, 0.50, 0.16, 0, {"size": Vector3(0.20, 0.10, 0.21), "color": P.OLIVE, "title": "wool hat with turned cuff"})
	_on(&"book", rack, -0.34, 1.94, 0.12, 0, {"size": Vector3(0.19, 0.024, 0.20), "title": "Footpaths and bridleways"})
	_on(&"book", rack, -0.34, 1.964, 0.12, 0, {"size": Vector3(0.18, 0.018, 0.19), "title": "Street atlas"})
	_on(&"candle", rack, 0.31, 1.94, 0.12, 0, {"size": Vector3(0.05, 0.085, 0.05), "title": "unlit beeswax candle"})
	_on(&"figure", rack, 0.44, 1.94, 0.14, 0, {"size": Vector3(0.045, 0.07, 0.04), "title": "wooden house"})
	_on(&"figure", rack, 0.08, 1.94, 0.12, 10, {"size": Vector3(0.04, 0.08, 0.045), "title": "wooden deer"})
	# The umbrella rests on the crock's inner bottom, clear of the hollow rim.
	Plan.loose_thing(&"umbrella", Kit.put(2.18, 0.025, 3.22, 15), {"size": Vector3(0.055, 0.84, 0.055), "title": "folded navy umbrella"})
	Plan.loose_thing(&"parcel", Kit.put(2.16, 0, 4.72), {"size": Vector3(0.28, 0.32, 0.34), "title": "taped parcel with a curled delivery label"})
	# Two tiny floor objects tell the story of coming home without narrowing the walking route.
	Plan.loose_thing(&"hair_tie", Kit.put(2.29, 0, 3.55), {"size": Vector3(0.035, 0.003, 0.035)})
	Plan.loose_thing(&"toy_mouse", Kit.put(0.55, 0, 3.92, 25), {"size": Vector3(0.04, 0.03, 0.08), "title": "lost under the console"})
	# The origin of the keys is the ring. Leave space in front of it for
	# the blades, inside the shallow foot of the bowl.
	_on(&"keys", c, 0.031, P.TOP + 0.008, 0.170, 0, {"size": Vector3(0.032, 0.004, 0.04), "title": "front door keys in the bowl"})
	# Use the existing 4 mm collision thickness for the relief. The floor
	# of the glazed bowl rises slightly around the outside of the ring.
	var change := [Vector2(0.056, 0.165), Vector2(0.056, 0.1825), Vector2(0.048, 0.200), Vector2(0.030, 0.199)]
	for i in 4:
		_on(&"coin", c, change[i].x, P.TOP + 0.008, change[i].y, i * 90.0, {"size": Vector3(0.017, 0.004, 0.017), "title": "change inside the key bowl"})

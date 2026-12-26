class_name BedroomThings
extends RefCounted
## Underside heights are the actual shelf tops, not guessed object centre heights.

const P := preload("res://src/house/furniture/bedroom_parts.gd")


static func stations() -> void:
	Plan.nest(Kit.put(4.95, 0.62, 0.75, 70), "Curl up on the bed")
	Plan.station(&"bed", Kit.put(4.65, 0.59, 0.12), &"lie")
	Plan.station(&"bed_edge", Kit.put(5.39, 0.56, 0.45, -90), &"sit")
	Plan.station(&"wardrobe", Kit.put(3.67, 0, 2.55, 90))
	Plan.station(&"dresser", Kit.put(3.13, 0, 3.94, 180))


static func list() -> void:
	var put := func(kind: StringName, x: float, y: float, z: float, yaw := 0.0, options := {}) -> void:
		Plan.loose_thing(kind, Kit.put(x, y, z, yaw), options)
	# In the book mesh the spine faces -X. Turn the titles up and face
	# them into the room, keeping the bottom of each stack on its shelf.
	var book := func(x: float, y: float, z: float, angle: float, title: String, size: Vector3, cloth: Color) -> void:
		Plan.loose_thing(&"book", Kit.put(x, y + size.y, z, 90 + angle, 180), {"title": title, "size": size, "color": cloth})
	# Left: a water glass is just far enough from the edge to remain balanced.
	put.call(&"alarm_clock", 3.53, P.LEFT_TOP, -0.60, 170, {"size": Vector3(0.11, 0.085, 0.045)})
	put.call(&"glass", 3.49, P.LEFT_TOP, -0.365, 0, {"holds": "water", "size": 0.055})
	put.call(&"glasses", 3.27, P.LEFT_TOP, -0.36, -15, {"size": Vector3(0.115, 0.025, 0.045)})
	book.call(3.40, 0.184, -0.51, 4, "A Field Guide to Birds", Vector3(0.22, 0.028, 0.15), Color("365955"))
	book.call(3.40, 0.212, -0.51, -4, "Winter Stories", Vector3(0.20, 0.025, 0.14), Color("914c39"))
	# Right: phone and cream occupy different corners, away from the lamp base.
	put.call(&"phone", 5.86, P.RIGHT_TOP, -0.36, -8, {"post_id": 2, "size": Vector3(0.068, 0.009, 0.13)})
	put.call(&"hand_cream", 6.12, P.RIGHT_TOP, -0.35, 10, {"size": Vector3(0.038, 0.11, 0.026)})
	put.call(&"hair_tie", 5.89, P.RIGHT_TOP, -0.60, 0, {"braid": Color("30746c")})
	book.call(5.99, 0.245, -0.49, -2, "The Night Garden", Vector3(0.22, 0.03, 0.15), Color("ae783e"))
	book.call(5.98, 0.275, -0.49, 3, "Letters Home", Vector3(0.20, 0.022, 0.14), Color("3d5269"))
	# Dresser: a restrained row along the back leaves a broad clear landing at the front.
	put.call(&"picture_frame", 2.78, P.DRESSER_TOP, 4.78, -16, {"color": Color("593934"), "picture": "a summer at the lake", "size": Vector3(0.13, 0.17, 0.045)})
	put.call(&"perfume", 3.12, P.DRESSER_TOP, 4.78, 3, {"color": Color(0.69, 0.49, 0.25), "size": Vector3(0.06, 0.11, 0.04)})
	put.call(&"perfume", 3.24, P.DRESSER_TOP, 4.79, -8, {"color": Color(0.63, 0.71, 0.68), "size": Vector3(0.05, 0.085, 0.04)})
	put.call(&"bowl", 3.42, P.DRESSER_TOP, 4.70, 0, {"title": "jewellery bowl", "size": 0.105, "holds": "rings and earrings", "color": P.CREAM})
	put.call(&"candle", 2.77, P.DRESSER_TOP, 4.49, 0, {"size": 0.055, "color": P.WOOL})
	put.call(&"hairbrush", 3.08, P.DRESSER_TOP, 4.52, 75, {"size": Vector3(0.05, 0.026, 0.14)})
	put.call(&"hair_tie", 3.28, P.DRESSER_TOP, 4.50, 12, {"braid": Color("933650")})
	put.call(&"hair_tie", 3.44, P.DRESSER_TOP, 4.49, 25)
	put.call(&"lip_balm", 2.95, P.DRESSER_TOP, 4.77, 0)
	# Small shelf: each photo faces into the room. Books are individually pushable.
	put.call(&"picture_frame", 6.45, P.SHELF_TOP, 3.48, 90, {"picture": "the cat as a kitten", "size": Vector3(0.13, 0.16, 0.04)})
	put.call(&"vase", 6.44, P.SHELF_TOP, 3.91, 0, {"motif": 0, "size": 0.55, "holds": "dried lavender", "color": P.BLUE})
	for i: int in 3:
		put.call(&"book", 6.41, P.SHELF_TOP + i * 0.022, 3.70, 90 + i * 3, {"title": ["Poems", "Old Gardens", "Home"][i], "size": Vector3(0.16, 0.022, 0.12)})
	# The shell builds the sills at sill + 8 mm. Neither plant obstructs the radiator.
	put.call(&"plant_pot", 4.03, 0.608, 5.04, 0, {"plant": "pothos", "size": 0.075})
	put.call(&"picture_frame", 4.87, 0.608, 5.03, -8, {"color": Color("c2b7a2"), "picture": "two people in snow", "size": Vector3(0.12, 0.16, 0.04)})
	put.call(&"candle", 4.28, 0.608, 5.02, 0, {"size": 0.05, "color": P.CREAM})
	put.call(&"plant_pot", 6.64, 0.608, 2.82, 0, {"plant": "aloe", "size": 0.06})
	# Floor clutter is kept outside the entrance rectangle and the moving furniture sweeps.
	put.call(&"slipper", 5.72, 0.0, 0.68, -9, {"side": "left", "size": Vector3(0.09, 0.045, 0.24), "color": P.WOOL})
	put.call(&"slipper", 5.87, 0.0, 0.79, 13, {"side": "right", "size": Vector3(0.09, 0.045, 0.24), "color": P.WOOL})
	put.call(&"sock", 5.65, 0.0, 3.44, -24, {"side": "left", "color": P.CREAM})
	put.call(&"sock", 5.69, 0.0, 3.65, 18, {"side": "right", "color": P.CREAM})
	put.call(&"hair_tie", 5.28, 0.0, 1.64, 0)
	put.call(&"toy_mouse", 3.59, 0.0, 1.45, 80, {"coat": Color("be9a74")})
	put.call(&"sock", 4.04, 0.0, 0.10, 33, {"color": P.BLUE})
	# The open wardrobe's low shelf has shoes and a folded scarf, with a free perch beside them.
	put.call(&"shoe", 2.85, 0.424, 3.13, 90, {"size": Vector3(0.10, 0.11, 0.26)})
	put.call(&"shoe", 2.85, 0.424, 2.97, 90, {"size": Vector3(0.10, 0.11, 0.26)})
	put.call(&"scarf", 2.79, 0.424, 1.97, 90, {"size": Vector3(0.26, 0.035, 0.22), "color": P.WOOL})
	put.call(&"letter", 3.16, P.DRESSER_TOP, 4.64, -8, {"post_id": 10, "size": Vector3(0.12, 0.001, 0.08)})
	put.call(&"pen", 3.20, P.DRESSER_TOP + 0.001, 4.64, 65)

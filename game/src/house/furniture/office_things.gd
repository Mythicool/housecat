class_name OfficeThings
extends RefCounted
## Underside origins sit on actual board heights. Props owns every loose body and its looks.

const P := preload("res://src/house/furniture/office_parts.gd")


static func stations() -> void:
	Plan.station(&"desk", Kit.put(P.CHAIR.x, 0.499, P.CHAIR.z, -9), &"sit")
	Plan.station(&"printer", Kit.put(4.02, 0, -2.99, 90), &"stand")
	Plan.station(&"bookshelf", Kit.put(3.82, 0, -4.13, 90), &"stand")


static func list() -> void:
	_desk()
	_shelves()
	_cabinet()
	# A large floor fern stops short of both the desktop and the window/radiator bay.
	Plan.loose_thing(&"plant_pot", Kit.put(6.15, 0, -4.40), {"plant": "fern", "size": 0.13, "spread": 0.30, "height": 0.70, "title": "Boston fern"})
	Plan.loose_thing(&"headphones", Kit.put(5.755, 0.555, -4.415, 90, 90), {"hanging": true, "hook": Vector3(5.755, 0.68, -4.415), "title": "work headset on desk hook"})
	# Four crumples rest independently on the wastebasket's real nine-millimetre bottom.
	for i in 4:
		Plan.loose_thing(&"paper", Kit.put(3.88 + (-0.050 if i % 2 == 0 else 0.050), 0.009, -3.48 + (-0.050 if i < 2 else 0.050), i * 33.0), {"crumpled": true, "size": Vector3(0.064, 0.060, 0.064), "title": "discarded draft"})
	Plan.loose_thing(&"book", Kit.put(6.26, 0.34855, -1.36, -11), {"size": Vector3(0.20, 0.025, 0.25), "title": "unpacking inventory"})


static func _desk() -> void:
	Plan.loose_thing(&"mug", Kit.put(5.58, P.TOP, -4.27, 90), {"color": P.GREEN, "holds": "coffee", "title": "chipped work mug"})
	Plan.loose_thing(&"pen_cup", Kit.put(4.17, P.TOP, -4.81), {"color": P.CREAM, "holds": "pens", "count": 7, "size": Vector3(0.065, 0.11, 0.065)})
	Plan.loose_thing(&"stapler", Kit.put(4.18, P.TOP, -4.29, -8), {"size": Vector3(0.040, 0.035, 0.12), "color": P.INK})
	Plan.loose_thing(&"calculator", Kit.put(4.39, P.TOP, -4.31, 4), {"size": Vector3(0.080, 0.012, 0.13)})
	Plan.loose_thing(&"phone", Kit.put(4.72, P.TOP, -4.65, -7), {"post_id": 0})
	Plan.loose_thing(&"sticky_notes", Kit.put(5.37, P.TOP, -4.56, 7), {"size": Vector3(0.076, 0.009, 0.076), "color": Color("e2cc72")})
	Plan.loose_thing(&"figure", Kit.put(5.23, P.TOP, -4.835, 170), {"title": "little ceramic cat", "size": Vector3(0.05, 0.08, 0.04)})
	Plan.loose_thing(&"tape", Kit.put(5.40, P.TOP, -4.70, 20), {"size": Vector3(0.055, 0.020, 0.055)})
	# These ten are separate A4 sheets, not a single slab or the obsolete paper_sheet kind.
	# The last centimetres overhang the south edge; each underside rests on the previous sheet.
	for i in 10:
		Plan.loose_thing(&"paper", Kit.put(4.62 + i * 0.0008, P.TOP + i * 0.0004, -4.33 + i * 0.0007), {"size": Vector3(0.21, 0.0004, 0.297), "text": "office draft %d" % (i + 1)})


static func _shelves() -> void:
	for i in 6:
		Plan.loose_thing(&"binder", P.SHELF * Kit.put(-0.48 + i * 0.078, P.BOARDS[1], 0.174, 180), {"file_id": i, "size": Vector3(0.065, 0.29, 0.245), "color": [P.GREEN, Color("975348"), Color("aa8854"), P.GREEN, Color("647c89"), P.INK][i], "title": "house file %d" % (i + 1)})
	for i in 12:
		var upper := i >= 8
		var slot := i - 8 if upper else i
		var y := P.BOARDS[4] if upper else P.BOARDS[2]
		Plan.loose_thing(&"book", P.SHELF * Kit.put(-0.48 + slot * 0.043, y, 0.19, 180), {"upright": true, "size": Vector3(0.035, 0.23 + (i % 3) * 0.014, 0.20), "color": [P.RUST, P.GREEN, P.CREAM, Color("6b7c86")][i % 4], "title": "office reference %d" % (i + 1)})
	for i in 2:
		Plan.loose_thing(&"storage_box", P.SHELF * Kit.put(-0.29 + i * 0.53, P.BOARDS[0], 0.17, 180), {"file_id": 6 + i, "size": Vector3(0.40, 0.245, 0.25), "title": "archived cables" if i == 0 else "old notebooks", "color": P.CREAM if i == 0 else Color("98aca5")})
	Plan.loose_thing(&"paper", P.SHELF * Kit.put(-0.31, P.BOARDS[3], 0.17), {"size": Vector3(0.21, 0.032, 0.26), "sheets": 80, "title": "saved printouts"})
	Plan.loose_thing(&"headphones", P.SHELF * Kit.put(0.27, P.BOARDS[2], 0.21), {"title": "old studio headphones"})
	Plan.loose_thing(&"glass", P.SHELF * Kit.put(0.40, P.BOARDS[1], 0.269), {"holds": "coffee", "title": "forgotten coffee glass"})
	Plan.loose_thing(&"snow_globe", P.SHELF * Kit.put(0.40, P.BOARDS[5], 0.273), {"scene_id": 3, "title": "mountain holiday"})
	Plan.loose_thing(&"plant_pot", P.SHELF * Kit.put(-0.44, P.BOARDS[5], 0.17), {"size": 0.06, "plant": "ivy", "color": P.CREAM})
	Plan.loose_thing(&"scissors_case", P.SHELF * Kit.put(0.34, P.BOARDS[3], 0.17, 180), {"size": Vector3(0.09, 0.045, 0.20), "title": "leather scissors case"})
	Plan.loose_thing(&"book", P.SHELF * Kit.put(0.32, P.BOARDS[4], 0.18), {"size": Vector3(0.21, 0.025, 0.25), "title": "field notebook"})


static func _cabinet() -> void:
	var f := Kit.put(P.CABINET.x, 0, P.CABINET.z, 90)
	Plan.loose_thing(&"paper", f * Kit.put(-0.08, 0.344, 0), {"size": Vector3(0.21, 0.065, 0.297), "sheets": 160, "title": "printer paper"})
	Plan.loose_thing(&"storage_box", f * Kit.put(0.09, 0.117, 0, 180), {"file_id": 8, "size": Vector3(0.28, 0.15, 0.30), "title": "spare ink", "color": Color("c9ac88")})
	Plan.loose_thing(&"paper", f * Kit.put(0.015, 0.638, 0.25), {"size": Vector3(0.21, 0.0004, 0.14), "text": "half printed page"})

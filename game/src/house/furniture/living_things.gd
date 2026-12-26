class_name LivingThings
extends RefCounted
## Where people stand and sit in the living room, and the loose things that a cat can push down. The props module makes real bodies of the list (Plan.loose).

const COFFEE := LivingTables.COFFEE.y
const MANTEL := LivingFire.SHELF
const SILL_S := 0.458            ## window sills
const SILL_W := 0.758
const SEAT := 0.432              ## top of the cushion of the window seat
const SOFA := 0.462
const PIANO := 1.215
const TV := 0.50
const RECORDS := 0.70


## The numbers of the places come from the table AT of the room.
static func stations(place: Callable) -> void:
	Plan.nest((place.call(&"cat_bed") as Transform3D) * Kit.put(0, 0.05, 0), "Curl up in your bed")
	Plan.nest((place.call(&"window_seat") as Transform3D) * Kit.put(0.45, SEAT, -0.22, 90), "Curl up by the window")
	Plan.nest((place.call(&"armchair") as Transform3D) * Kit.put(0.0, 0.47, -0.06, 60), "Curl up in the armchair")
	var sofa: Transform3D = place.call(&"sofa")
	for s: Array in [[&"sofa", 0.0], [&"sofa_left", -0.61], [&"sofa_right", 0.61]]: Plan.station(s[0], sofa * Kit.put(s[1], 0.45, -0.10), &"sit")
	Plan.station(&"sofa_nap", sofa * Kit.put(0, 0.47, 0.02, -90), &"lie")
	Plan.station(&"armchair", (place.call(&"armchair") as Transform3D) * Kit.put(0, 0.45, -0.08), &"sit")
	Plan.station(&"window", (place.call(&"window_seat") as Transform3D) * Kit.put(0.45, 0.43, -0.20), &"sit")
	Plan.station(&"piano", (place.call(&"stool") as Transform3D) * Kit.put(0, 0.49, 0, 180), &"sit")
	Plan.station(&"tv", (place.call(&"tv") as Transform3D) * Kit.put(0.2, 0, -0.62, 180))
	Plan.station(&"records", (place.call(&"records") as Transform3D) * Kit.put(-0.20, 0, -0.55, 180))
	Plan.station(&"fireplace", (place.call(&"fire") as Transform3D) * Kit.put(0.25, 0, -1.25, 180))
	Plan.station(&"bookcase", (place.call(&"bookcase") as Transform3D) * Kit.put(-0.05, 0, -0.72, 180))
	Plan.station(&"tree", Kit.put(-1.12, 0, 3.42, -126))
	Plan.station(&"cat_bed", Kit.put(-5.42, 0, 0.95, 80))


static func list(place: Callable) -> void:
	var put := func(kind: StringName, at: Transform3D, options := {}) -> void: Plan.loose_thing(kind, at, options)
	# --- coffee table
	var t: Transform3D = place.call(&"coffee")
	put.call(&"mug", t * Kit.put(-0.36, COFFEE, 0.235, 30), {"color": Color(0.62, 0.74, 0.78), "holds": "tea", "title": "favourite mug", "worth": 25})
	put.call(&"glass", t * Kit.put(0.49, COFFEE, 0.18), {"holds": "water", "worth": 12})
	put.call(&"remote", t * Kit.put(0.02, COFFEE, 0.235, 78))
	put.call(&"magazine", t * Kit.put(-0.17, COFFEE, 0.09, 14), {"edition": "winter", "title": "winter issue"})
	put.call(&"glasses", t * Kit.put(-0.18, COFFEE + 0.0085, 0.07, 40))
	put.call(&"candle", t * Kit.put(-0.09, COFFEE, -0.16), {"color": Color(0.93, 0.89, 0.80)})
	put.call(&"bowl", t * Kit.put(0.13, COFFEE, -0.21), {"color": Color(0.84, 0.77, 0.62), "size": 0.085, "holds": "nuts"})
	put.call(&"book", t * Kit.put(-0.42, COFFEE, -0.12, 8), {"color": Color(0.45, 0.16, 0.13), "size": Vector3(0.155, 0.030, 0.225)})
	put.call(&"book", t * Kit.put(-0.415, COFFEE + 0.030, -0.12, -9), {"color": Color(0.14, 0.24, 0.30), "size": Vector3(0.140, 0.022, 0.205)})
	put.call(&"dice", t * Kit.put(0.41, COFFEE, -0.235, 20))
	put.call(&"dice", t * Kit.put(0.45, COFFEE, -0.215, 57), {"show_six": true})
	put.call(&"magazine", t * Kit.put(-0.26, 0.165, 0.02, 95), {"edition": "garden", "title": "garden"})
	# --- small table at the armchair
	t = place.call(&"side")
	put.call(&"mug", t * Kit.put(0.115, LivingTables.SIDE_H - 0.003, -0.115, 160), {"color": Color(0.80, 0.42, 0.30), "holds": "cocoa"})
	put.call(&"book", t * Kit.put(-0.05, LivingTables.SIDE_H - 0.003, 0.06, 25), {"color": Color(0.20, 0.34, 0.30), "size": Vector3(0.130, 0.026, 0.195), "title": "a novel, open since October"})
	# --- mantel shelf: everything precious stands at its edge
	t = place.call(&"fire")
	var z := -LivingFire.DEEP - LivingFire.SHELF_DEEP + 0.075
	put.call(&"vase", t * Kit.put(-0.67, MANTEL, z - 0.01), {"motif": 0, "color": Color(0.33, 0.45, 0.50), "holds": "twigs", "size": 1.15, "worth": 40, "title": "grandmother's vase"})
	put.call(&"picture_frame", t * Kit.put(-0.47, MANTEL, z + 0.045, 8), {"size": 0.20, "picture": "a holiday"})
	put.call(&"candle", t * Kit.put(-0.30, MANTEL, z), {"color": Color(0.94, 0.90, 0.82), "size": 1.3})
	put.call(&"candle", t * Kit.put(-0.198, MANTEL, z + 0.02), {"color": Color(0.94, 0.90, 0.82), "size": 0.9})
	put.call(&"snow_globe", t * Kit.put(-0.05, MANTEL, z - 0.02), {"scene_id": 0, "worth": 30})
	put.call(&"alarm_clock", t * Kit.put(0.13, MANTEL, z + 0.02, -6), {"title": "old travel clock"})
	put.call(&"figure", t * Kit.put(0.29, MANTEL, z - 0.02, -5), {"title": "china shepherd", "worth": 35})
	put.call(&"figure", t * Kit.put(0.38, MANTEL, z + 0.01, -20), {"title": "china sheep", "worth": 20})
	put.call(&"picture_frame", t * Kit.put(0.54, MANTEL, z + 0.045, -10), {"size": 0.16, "picture": "the cat, much younger"})
	put.call(&"wine_glass", t * Kit.put(0.68, MANTEL, z - 0.015), {"worth": 15})
	# --- bookcase
	t = place.call(&"bookcase")
	z = -LivingBooks.DEEP + 0.075
	put.call(&"jar", t * Kit.put(0.125, LivingBooks.shelf_y(1), z), {"holds": "buttons"})
	put.call(&"camera", t * Kit.put(0.385, LivingBooks.shelf_y(4), z, 12))
	put.call(&"vase", t * Kit.put(-0.42, LivingBooks.shelf_y(5), z), {"motif": 3, "color": Color(0.80, 0.50, 0.36), "size": 0.8})
	put.call(&"carving", t * Kit.put(-0.34, LivingBooks.shelf_y(5), z - 0.02, 15), {"title": "wooden duck"})
	put.call(&"snow_globe", t * Kit.put(0.41, LivingBooks.shelf_y(6), z), {"scene_id": 1})
	put.call(&"plant_pot", t * Kit.put(0.03, LivingBooks.piles.get(LivingBooks.shelf_y(3), LivingBooks.shelf_y(3)), z, 0), {"plant": "cactus", "size": 0.036})
	# --- piano
	t = place.call(&"piano")
	put.call(&"picture_frame", t * Kit.put(-0.56, PIANO, -0.20, 12), {"size": 0.21, "picture": "two people laughing"})
	put.call(&"picture_frame", t * Kit.put(-0.36, PIANO, -0.24, -6), {"size": 0.15, "picture": "a house by the sea"})
	put.call(&"metronome", t * Kit.put(0.40, PIANO, -0.22, 10))
	put.call(&"vase", t * Kit.put(0.60, PIANO, -0.25), {"motif": 1, "color": Color(0.86, 0.82, 0.72), "holds": "dry flowers"})
	put.call(&"candle", t * Kit.put(0.18, PIANO, -0.26), {"color": Color(0.62, 0.14, 0.11)})
	# The fallboard opens below the rail. Stand all three sheets on
	# the ledge in front of the crown, reading left to right from the seat.
	for i in 3:
		put.call(&"paper_sheet", t * Kit.put(-0.217 + i * 0.217, 1.142237, -0.381, 0, -84),
			{"text": "music", "page": 2 - i})
	# --- television cabinet and record cabinet
	t = place.call(&"tv")
	put.call(&"controller", t * Kit.put(-0.22, TV, -0.150, 25))
	put.call(&"plant_pot", t * Kit.put(0.63, TV, -0.140), {"plant": "succulent", "size": 0.040})
	put.call(&"carving", t * Kit.put(0.40, TV, -0.160, 10), {"title": "little robot"})
	t = place.call(&"records")
	put.call(&"record", t * Kit.put(0.144, RECORDS, -0.02, 3), {"title": "the record that is playing"})
	put.call(&"headphones", t * Kit.put(0.16, RECORDS + 0.00115, -0.03, 30))
	# --- shelf on the wall
	t = place.call(&"wall_shelf")
	put.call(&"jar", t * Kit.put(0.37, 0, -0.09), {"holds": "shells", "size": 0.9})
	# The upright mesh starts at the foot of the spine. Rotating the flat
	# version around its cover used to put half of each book under the shelf.
	for i in 4:
		put.call(&"book", t * Kit.put(0.20 - i * 0.031, 0, -0.114), {"color": LivingBooks.INKS[i * 3 + 1], "size": Vector3(0.028, 0.19, 0.13), "upright": true, "stands": true})
	put.call(&"vase", t * Kit.put(-0.02, 0, -0.12), {"motif": 2, "color": Color(0.58, 0.66, 0.60), "size": 0.75})
	# --- windows
	for i in 3: put.call(&"plant_pot", Kit.put(-2.32 + i * 0.56, SILL_S, 5.055, i * 60.0), {"plant": ["cactus", "succulent", "ivy"][i], "size": [0.050, 0.044, 0.052][i]})
	put.call(&"plant_pot", Kit.put(-6.655, SILL_W, 0.32, 20), {"plant": "ivy", "size": 0.052})
	put.call(&"figure", Kit.put(-6.640, SILL_W, 1.30, -70), {"title": "glass bird", "worth": 18})
	put.call(&"cushion", Kit.put(-2.04, SEAT + 0.182, 4.868, 7, 62, 2), {"cover": 0, "color": Color(0.44, 0.52, 0.42), "size": 0.42})        # both lean on the window
	put.call(&"cushion", Kit.put(-1.53, SEAT + 0.156, 4.860, -9, 58, -3), {"cover": 1, "color": Color(0.90, 0.85, 0.74), "size": 0.38})
	put.call(&"book", Kit.put(-1.25, SEAT, 4.74, 35), {"color": Color(0.70, 0.30, 0.18), "size": Vector3(0.135, 0.024, 0.20)})
	# --- sofa and floor
	t = place.call(&"sofa")
	# The front faces -Z. Set the lower edge into the seat, with the
	# upper corners leaning back against the upholstery.
	put.call(&"cushion", t * Kit.put(0.69, SOFA + 0.198, -0.041, -16, -62, 4), {"cover": 2, "color": Color(0.80, 0.47, 0.27), "size": 0.44, "cloth": "corduroy"})
	# Stagger the linen and smaller cord throw along their meeting seam.
	put.call(&"cushion", t * Kit.put(-0.642, SOFA + 0.204, -0.037, 11, -60, -7), {"cover": 3, "color": Color(0.93, 0.87, 0.75), "size": 0.44})
	put.call(&"cushion", t * Kit.put(-0.274, SOFA + 0.154, -0.176, 22, -51, 8), {"cover": 4, "color": Color(0.52, 0.30, 0.22), "size": 0.34, "cloth": "corduroy"})
	put.call(&"ball", t * Kit.put(0.42, 0, 0.10), {"title": "the lost ball"})
	put.call(&"sock", t * Kit.put(-0.20, 0, 0.22, 40), {"color": Color(0.72, 0.36, 0.22)})
	put.call(&"hair_tie", t * Kit.put(0.05, 0, 0.30), {"braid": Color("386965")})
	put.call(&"toy_mouse", Kit.put(-1.72, 0.018, 0.86, 140), {"coat": Color("af734d")})
	put.call(&"yarn_ball", Kit.put(-2.86, 0, 1.92), {"color": Color(0.72, 0.20, 0.16)})
	put.call(&"feather", Kit.put(-3.35, 0, 3.30, 25))
	t = place.call(&"armchair")
	put.call(&"slipper", t * Kit.put(-0.13, 0, -0.62, 12), {"color": Color(0.50, 0.40, 0.33), "side": "left"})
	put.call(&"slipper", t * Kit.put(0.05, 0, -0.68, -16), {"color": Color(0.50, 0.40, 0.33), "side": "right"})
	put.call(&"cushion", t * Kit.put(0.03, 0.455 + 0.170, 0.113, 7, -56, 4), {"cover": 5, "color": Color(0.88, 0.83, 0.74), "size": 0.36})
	for i in 3: put.call(&"book", Kit.put(-5.40 + 0.012 * i, i * 0.034, 2.02, 30.0 + [0, 14, -7][i]), {"color": LivingBooks.INKS[[4, 7, 1][i]], "size": Vector3(0.17, 0.034, 0.235)})
	t = place.call(&"toys")
	# Nest all five toys on the 12 mm lining. The wool end curls back
	# inside the rim, leaving a lane for the feather between the toys.
	put.call(&"ball", t * Kit.put(-0.09, 0.012, 0.02))
	put.call(&"toy_mouse", t * Kit.put(-0.026, 0.020, 0.071, 92), {"coat": Color("7791a6")})
	put.call(&"spring", t * Kit.put(-0.068, 0.0112, -0.044, 10))
	put.call(&"yarn_ball", t * Kit.put(0.042, 0.012, -0.055, 175), {"color": Color(0.24, 0.42, 0.52)})
	put.call(&"feather", t * Kit.put(0.024, 0.009, 0.009, 90))

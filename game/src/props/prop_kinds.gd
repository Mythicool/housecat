class_name PropKinds
extends RefCounted
## What every kind of loose thing weighs, how it feels, and what it is worth to a cat. Looks: shapes_*.gd. Walls of things that break: prop_walls.gd.
##
## Row: [kg, surface, form, breaks at, worth, friction, bounce, flags]
##   kg         below 0: kilograms per cubic metre of its box, for things of many sizes
##   form       box ball hull, round = standing cylinder, roll = rolls along its longest side, hollow = bowl with a wall, flat = thin sheet, soft = cushion
##   breaks at  speed of a hit on something hard, metres per second (0 = never). A fall of 45 cm gives 3.0, 90 cm gives 4.2
##   worth      points when the cat ruins it or throws it down
##   flags      c = the cat can carry it, s = sails like paper, t = a toy, nobody minds when the cat plays with it, o = open on top: pours out when it tips over

const LIST := {
	&"glass": [0.22, "glass", "round", 1.6, 8, 0.30, 0.12, "o"], &"wine_glass": [0.16, "glass", "hull", 1.2, 15, 0.30, 0.10, "o"],
	&"mug": [0.33, "ceramic", "hull", 2.6, 12, 0.40, 0.08, "o"], &"bowl": [-620.0, "ceramic", "hollow", 2.3, 14, 0.40, 0.08, "o"],
	&"plate": [0.42, "ceramic", "round", 1.9, 12, 0.40, 0.08, ""], &"vase": [0.75, "ceramic", "round", 1.9, 25, 0.45, 0.06, "o"],
	&"jar": [0.60, "glass", "round", 2.8, 14, 0.40, 0.08, ""], &"cotton_jar": [0.25, "glass", "round", 2.6, 8, 0.40, 0.08, ""],
	&"bottle": [0.90, "glass", "round", 3.2, 15, 0.35, 0.10, ""], &"perfume": [0.16, "glass", "box", 3.0, 16, 0.35, 0.10, ""],
	&"nail_polish": [0.04, "glass", "round", 0.0, 6, 0.40, 0.20, "c"], &"toothbrush_cup": [0.22, "ceramic", "hollow", 2.6, 9, 0.40, 0.08, ""],
	&"snow_globe": [0.45, "glass", "round", 2.2, 25, 0.45, 0.08, ""], &"figure": [0.18, "ceramic", "hull", 2.2, 18, 0.45, 0.10, ""],
	&"carving": [0.06, "wood", "hull", 0.0, 9, 0.45, 0.16, "c"],          # looks of both: shapes_figures.gd
	&"plant_pot": [-900.0, "ceramic", "round", 2.6, 20, 0.55, 0.05, "o"], &"picture_frame": [0.35, "wood", "box", 2.8, 15, 0.45, 0.08, ""],
	&"egg": [0.06, "ceramic", "ball", 1.1, 6, 0.35, 0.05, ""], &"candle": [0.14, "plastic", "round", 0.0, 6, 0.50, 0.08, ""],
	&"alarm_clock": [0.25, "metal", "box", 0.0, 10, 0.45, 0.12, ""], &"camera": [0.60, "plastic", "box", 0.0, 30, 0.50, 0.06, ""],
	&"phone": [0.18, "glass", "box", 0.0, 25, 0.25, 0.10, ""], &"glasses": [0.03, "plastic", "hull", 0.0, 15, 0.35, 0.20, "c"],
	&"remote": [0.11, "plastic", "box", 0.0, 8, 0.40, 0.12, ""], &"controller": [0.25, "plastic", "hull", 0.0, 12, 0.50, 0.12, ""],
	&"headphones": [0.25, "plastic", "hull", 0.0, 15, 0.50, 0.10, ""], &"record": [0.18, "plastic", "box", 0.0, 10, 0.35, 0.05, ""],
	&"metronome": [0.50, "wood", "hull", 0.0, 15, 0.45, 0.06, ""], &"calculator": [0.12, "plastic", "box", 0.0, 6, 0.40, 0.12, ""],
	&"stapler": [0.20, "metal", "box", 0.0, 5, 0.40, 0.08, ""], &"tape": [0.06, "plastic", "round", 0.0, 4, 0.50, 0.20, "c"],
	&"pen_cup": [0.20, "ceramic", "hollow", 2.8, 8, 0.45, 0.08, ""], &"scissors_case": [0.10, "fabric", "box", 0.0, 5, 0.50, 0.04, ""],
	&"book": [-620.0, "paper", "box", 0.0, 5, 0.50, 0.03, ""], &"binder": [-260.0, "paper", "box", 0.0, 5, 0.50, 0.03, ""],
	&"magazine": [0.18, "paper", "flat", 0.0, 3, 0.45, 0.0, ""], &"letter": [0.012, "paper", "flat", 0.0, 3, 0.40, 0.0, "cs"],
	&"paper": [0.005, "paper", "flat", 0.0, 2, 0.40, 0.0, "cs"], &"paper_sheet": [0.005, "paper", "flat", 0.0, 2, 0.40, 0.0, "cs"],
	&"sticky_notes": [0.04, "paper", "box", 0.0, 3, 0.60, 0.05, "c"], &"cereal_box": [0.35, "paper", "box", 0.0, 10, 0.45, 0.03, "o"],
	&"milk_carton": [0.90, "paper", "box", 0.0, 15, 0.45, 0.02, "o"], &"box": [-150.0, "paper", "box", 0.0, 6, 0.50, 0.04, ""],
	&"storage_box": [-45.0, "paper", "box", 0.0, 4, 0.50, 0.04, ""], &"parcel": [-70.0, "paper", "box", 0.0, 8, 0.50, 0.04, ""],
	&"light_bulb_box": [0.08, "paper", "box", 0.0, 6, 0.50, 0.04, ""], &"tin_can": [0.12, "metal", "round", 0.0, 5, 0.40, 0.15, ""],
	&"coin": [0.005, "metal", "round", 0.0, 1, 0.30, 0.25, "ct"], &"bell": [0.12, "metal", "hull", 0.0, 8, 0.40, 0.15, "c"],
	&"keys": [0.06, "metal", "hull", 0.0, 10, 0.35, 0.10, "c"], &"spoon": [0.045, "metal", "hull", 0.0, 2, 0.30, 0.15, "c"],
	&"knife": [0.06, "metal", "hull", 0.0, 3, 0.30, 0.12, ""], &"detergent_bottle": [0.90, "plastic", "hull", 0.0, 6, 0.45, 0.08, ""],
	&"spray_bottle": [0.50, "plastic", "hull", 0.0, 6, 0.45, 0.08, ""], &"shampoo": [0.40, "plastic", "hull", 0.0, 4, 0.40, 0.10, ""],
	&"brush": [0.12, "wood", "box", 0.0, 3, 0.50, 0.10, ""], &"button": [0.002, "plastic", "round", 0.0, 1, 0.35, 0.30, "ct"],
	&"clothes_peg": [0.008, "wood", "box", 0.0, 1, 0.45, 0.20, "ct"], &"dice": [0.004, "plastic", "box", 0.0, 1, 0.35, 0.40, "ct"],
	&"glove": [0.06, "fabric", "hull", 0.0, 4, 0.70, 0.0, "c"], &"hat": [0.12, "fabric", "hull", 0.0, 5, 0.70, 0.0, ""],
	&"scarf": [0.18, "fabric", "box", 0.0, 4, 0.80, 0.0, ""], &"shoe": [0.40, "fabric", "hull", 0.0, 5, 0.70, 0.02, ""],
	&"slipper": [0.18, "fabric", "hull", 0.0, 4, 0.70, 0.02, ""], &"sock": [0.03, "fabric", "box", 0.0, 4, 0.75, 0.0, "ct"],
	&"hand_towel": [0.15, "fabric", "box", 0.0, 3, 0.80, 0.0, ""], &"comb": [0.03, "plastic", "box", 0.0, 2, 0.35, 0.20, "c"],
	&"hairbrush": [0.09, "plastic", "hull", 0.0, 3, 0.45, 0.12, ""], &"hand_cream": [0.09, "plastic", "hull", 0.0, 3, 0.40, 0.08, "c"],
	&"lip_balm": [0.015, "plastic", "roll", 0.0, 3, 0.35, 0.25, "ct"], &"soap": [0.09, "plastic", "box", 0.0, 3, 0.12, 0.05, ""],
	&"toothbrush": [0.015, "plastic", "box", 0.0, 4, 0.35, 0.20, "c"], &"rubber_duck": [0.05, "plastic", "hull", 0.0, 6, 0.50, 0.40, "ct"],
	&"paper_roll": [0.11, "paper", "round", 0.0, 6, 0.55, 0.05, "t"], &"umbrella": [0.45, "fabric", "hull", 0.0, 5, 0.50, 0.03, ""],
	&"cushion": [0.50, "fabric", "soft", 0.0, 3, 0.80, 0.0, ""], &"yarn_ball": [0.06, "fabric", "ball", 0.0, 3, 0.70, 0.15, "ct"],
	&"feather": [0.0015, "fabric", "flat", 0.0, 1, 0.50, 0.0, "cst"], &"toy_mouse": [0.02, "fabric", "hull", 0.0, 1, 0.55, 0.10, "ct"],
	&"ball": [0.03, "plastic", "ball", 0.0, 1, 0.55, 0.65, "ct"], &"spring": [0.01, "metal", "hull", 0.0, 1, 0.40, 0.50, "ct"],
	&"hair_tie": [0.002, "fabric", "flat", 0.0, 2, 0.60, 0.05, "ct"], &"pen": [0.012, "plastic", "roll", 0.0, 3, 0.35, 0.15, "ct"],
	&"bread": [0.035, "fabric", "box", 0.0, 6, 0.60, 0.05, "c"], &"apple": [0.17, "plant", "ball", 0.0, 4, 0.50, 0.12, ""],
	&"cucumber": [0.30, "plant", "roll", 0.0, 3, 0.55, 0.10, "c"], &"orange": [0.19, "plant", "ball", 0.0, 4, 0.50, 0.15, ""], &"sponge": [0.015, "fabric", "box", 0.0, 2, 0.70, 0.10, "ct"],
	&"bauble": [0.028, "glass", "ball", 3.4, 5, 0.35, 0.35, "c"], &"tree_star": [0.09, "metal", "hull", 0.0, 20, 0.40, 0.15, "c"],
	&"twigs": [0.05, "plant", "hull", 0.0, 2, 0.60, 0.02, ""], &"twig": [0.012, "plant", "hull", 0.0, 1, 0.60, 0.02, "ct"], &"plant": [0.25, "plant", "hull", 0.0, 5, 0.80, 0.0, ""],
	# --- what the secrets bring (shapes_secrets.gd)
	&"open_parcel": [0.55, "paper", "crate", 0.0, 2, 0.60, 0.03, ""], &"bouncy_ball": [0.012, "plastic", "ball", 0.0, 1, 0.45, 0.93, "ct"], &"party_cannon": [0.30, "paper", "round", 0.0, 2, 0.60, 0.05, "t"],
	&"roast_chicken": [1.10, "skin", "soft", 0.0, 10, 0.60, 0.04, "c"], &"chicken_bones": [0.05, "wood", "hull", 0.0, 2, 0.50, 0.10, "ct"],
	&"talking_can": [0.55, "plastic", "round", 0.0, 12, 0.55, 0.06, ""], &"catnip_tin": [0.09, "metal", "round", 0.0, 4, 0.40, 0.15, "c"], &"catnip_bag": [0.02, "paper", "box", 0.0, 2, 0.60, 0.02, "c"],
	# --- small things, big trouble (shapes_gadgets.gd, src/goat/gadgets)
	&"paper_bag": [0.07, "paper", "box", 0.0, 2, 0.45, 0.04, ""], &"baguette": [0.24, "fabric", "roll", 0.0, 6, 0.65, 0.05, "c"],
	&"plunger": [0.34, "plastic", "hull", 0.0, 6, 0.70, 0.05, "c"],          # looks: src/goat/roll/plunger_shape.gd
	&"pet_cam": [0.13, "plastic", "hull", 0.0, 6, 0.42, 0.14, "c"],          # looks: src/goat/replay/cam_shape.gd
	&"pipe_wrench": [0.55, "metal", "hull", 0.0, 8, 0.45, 0.10, "c"], &"toolbox": [4.2, "metal", "box", 0.0, 10, 0.50, 0.04, ""],          # looks: src/goat/visitors/tools_shape.gd
	&"snow_head": [3.0, "snow", "ball", 0.0, 2, 0.45, 0.03, ""], &"carrot": [0.06, "plant", "roll", 0.0, 2, 0.55, 0.10, "c"],          # looks: src/goat/porch/snow_shapes.gd
}
const OTHER := [-300.0, "plastic", "box", 0.0, 2, 0.45, 0.10, ""]

## What a container pours out: [spill, litres]. Things that are not listed only disappear with it.
const HOLDS := {
	"water": [&"water", 0.20], "tea": [&"tea", 0.18], "coffee": [&"coffee", 0.18], "milk": [&"milk", 0.40], "cereal": [&"milk", 0.12], "corn flakes": [&"cereal", 0.25],
	"flour": [&"flour", 0.40], "sugar": [&"sugar", 0.40], "rice": [&"rice", 0.40], "oats": [&"oats", 0.40], "pasta": [&"pasta", 0.40], "beans": [&"beans", 0.40], "lentils": [&"lentils", 0.40],
	"honey": [&"honey", 0.25], "nuts": [&"nuts", 0.15], "corn": [&"corn", 0.30], "soil": [&"soil", 0.50], "shells": [&"shells", 0.10], "buttons": [&"buttons", 0.10], "soda crystals": [&"sugar", 0.25],
	"wine": [&"wine", 0.16], "perfume": [&"water", 0.03], "glitter": [&"water", 0.08], "egg": [&"egg", 0.05], "suds": [&"suds", 0.12],
}


static func of(kind: StringName) -> Array:
	return LIST.get(kind, OTHER)


static func has_flag(kind: StringName, flag: String) -> bool:
	return (of(kind)[7] as String).contains(flag)
